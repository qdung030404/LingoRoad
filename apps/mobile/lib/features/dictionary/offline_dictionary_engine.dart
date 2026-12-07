import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

import 'offline_dictionary_models.dart';

abstract class OfflineDictionaryEngine {
  bool get isOpen;
  Future<void> open(String dbPath);
  Future<void> close();
  Future<List<DictionarySearchHit>> search(
    String query, {
    DictionaryDirection direction = DictionaryDirection.auto,
    int limit = 20,
  });
  Future<DictionaryWordDetail?> lookupExact(String word);
}

/// Kiểm tra SHA-256 streaming, giải nén GZip streaming và xác thực SQLite trong Isolate nền.
Future<int> verifyAndExtractPackInIsolate({
  required String partPath,
  required String expectedSha256,
  required String tmpDbPath,
}) {
  return Isolate.run(() async {
    final partFile = File(partPath);
    if (!await partFile.exists()) {
      throw const FileSystemException('Không tìm thấy tệp gói từ điển đã tải.');
    }

    final digest = await sha256.bind(partFile.openRead()).first;
    final actualSha = digest.toString().toLowerCase();
    if (actualSha != expectedSha256.trim().toLowerCase()) {
      throw const FormatException(
        'Tệp từ điển tải xuống không khớp mã kiểm tra SHA-256.',
      );
    }

    final tmpFile = File(tmpDbPath);
    if (await tmpFile.exists()) {
      await tmpFile.delete();
    }
    final sink = tmpFile.openWrite();
    try {
      await partFile.openRead().transform(gzip.decoder).pipe(sink);
    } finally {
      await sink.close();
    }

    final db = sqlite3.open(tmpDbPath, mode: OpenMode.readOnly);
    try {
      final rows = db.select('SELECT COUNT(*) AS c FROM words LIMIT 1');
      final count = (rows.first['c'] as num?)?.toInt() ?? 0;
      if (count <= 0) {
        throw const FormatException('Cơ sở dữ liệu từ điển không chứa dữ liệu.');
      }
      return count;
    } finally {
      db.dispose();
    }
  });
}

/// Engine SQLite chạy trên 1 background Isolate duy nhất giữ kết nối read-only
/// để đạt độ trễ tìm kiếm song chiều ~1ms mà không làm nghẽn UI thread.
class SqliteOfflineDictionaryEngine implements OfflineDictionaryEngine {
  Isolate? _isolate;
  SendPort? _workerPort;
  ReceivePort? _responsePort;
  StreamSubscription<dynamic>? _responseSub;
  final Map<int, Completer<Object?>> _pending = <int, Completer<Object?>>{};
  int _nextReqId = 1;
  bool _open = false;

  @override
  bool get isOpen => _open;

  @override
  Future<void> open(String dbPath) async {
    await close();
    final initPort = ReceivePort();
    final isolate = await Isolate.spawn<List<Object?>>(
      _dictionaryWorkerMain,
      <Object?>[initPort.sendPort, dbPath],
    );
    final firstMsg = await initPort.first;
    initPort.close();

    if (firstMsg is Map && firstMsg['error'] != null) {
      isolate.kill(priority: Isolate.immediate);
      throw StateError(firstMsg['error'].toString());
    }
    if (firstMsg is! SendPort) {
      isolate.kill(priority: Isolate.immediate);
      throw StateError('Không thể khởi tạo worker từ điển cục bộ.');
    }

    final responsePort = ReceivePort();
    _isolate = isolate;
    _workerPort = firstMsg;
    _responsePort = responsePort;
    _open = true;

    _responseSub = responsePort.listen((dynamic message) {
      if (message is! Map) return;
      final id = message['id'];
      if (id is! int) return;
      final completer = _pending.remove(id);
      if (completer == null || completer.isCompleted) return;
      if (message['error'] != null) {
        completer.completeError(StateError(message['error'].toString()));
      } else {
        completer.complete(message['data']);
      }
    });
  }

  @override
  Future<void> close() async {
    _open = false;
    final port = _workerPort;
    _workerPort = null;
    if (port != null) {
      try {
        await _sendCommand(port, 'close', const <String, Object?>{})
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError(StateError('Dictionary engine closed'));
      }
    }
    _pending.clear();
    await _responseSub?.cancel();
    _responseSub = null;
    _responsePort?.close();
    _responsePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
  }

  @override
  Future<List<DictionarySearchHit>> search(
    String query, {
    DictionaryDirection direction = DictionaryDirection.auto,
    int limit = 20,
  }) async {
    final port = _workerPort;
    if (!_open || port == null || query.trim().isEmpty) return const [];
    final raw = await _sendCommand(port, 'search', {
      'query': query,
      'direction': direction.name,
      'limit': limit,
    });
    if (raw is! List) return const [];
    return raw
        .whereType<Map<Object?, Object?>>()
        .map(DictionarySearchHit.fromWireMap)
        .toList();
  }

  @override
  Future<DictionaryWordDetail?> lookupExact(String word) async {
    final port = _workerPort;
    if (!_open || port == null || word.trim().isEmpty) return null;
    final raw = await _sendCommand(port, 'lookup', {'word': word});
    if (raw is! Map<Object?, Object?>) return null;
    return DictionaryWordDetail.fromWireMap(raw);
  }

  Future<Object?> _sendCommand(
    SendPort port,
    String cmd,
    Map<String, Object?> payload,
  ) {
    final replyPort = _responsePort;
    if (replyPort == null) {
      return Future<Object?>.error(StateError('Engine chưa sẵn sàng.'));
    }
    final id = _nextReqId++;
    final completer = Completer<Object?>();
    _pending[id] = completer;
    port.send({
      'id': id,
      'cmd': cmd,
      'reply': replyPort.sendPort,
      ...payload,
    });
    return completer.future;
  }
}

void _dictionaryWorkerMain(List<Object?> args) {
  final initSendPort = args[0]! as SendPort;
  final dbPath = args[1]! as String;

  Database db;
  try {
    db = sqlite3.open(dbPath, mode: OpenMode.readOnly);
  } catch (e) {
    initSendPort.send({'error': e.toString()});
    return;
  }

  final inbox = ReceivePort();
  initSendPort.send(inbox.sendPort);

  inbox.listen((dynamic rawMsg) {
    if (rawMsg is! Map) return;
    final id = rawMsg['id'];
    final cmd = rawMsg['cmd']?.toString();
    final reply = rawMsg['reply'] as SendPort?;

    if (cmd == 'close') {
      try {
        db.dispose();
      } catch (_) {}
      reply?.send({'id': id, 'data': true});
      inbox.close();
      return;
    }

    try {
      if (cmd == 'search') {
        final query = rawMsg['query']?.toString() ?? '';
        final dirName = rawMsg['direction']?.toString() ?? 'auto';
        final limit = (rawMsg['limit'] as num?)?.toInt() ?? 20;
        final direction = switch (dirName) {
          'enToVi' => DictionaryDirection.enToVi,
          'viToEn' => DictionaryDirection.viToEn,
          _ => DictionaryDirection.auto,
        };
        final hits = _runSearch(db, query, direction, limit);
        reply?.send({
          'id': id,
          'data': hits.map((h) => h.toWireMap()).toList(),
        });
      } else if (cmd == 'lookup') {
        final word = rawMsg['word']?.toString() ?? '';
        final detail = _runLookupExact(db, word);
        reply?.send({'id': id, 'data': detail?.toWireMap()});
      } else {
        reply?.send({'id': id, 'data': null});
      }
    } catch (e) {
      reply?.send({'id': id, 'error': e.toString()});
    }
  });
}

String _normalizeEnglish(String raw) {
  return raw
      .trim()
      .replaceAll(RegExp(r'[‘’ʼʻ]'), "'")
      .replaceAll(RegExp(r'[‐‑]'), '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .toLowerCase();
}

String? _prefixUpperBound(String prefix) {
  final runes = prefix.runes.toList();
  if (runes.isEmpty) return null;
  final last = runes.last;
  if (last >= 0x10FFFF) return null;
  return '${String.fromCharCodes(runes.sublist(0, runes.length - 1))}${String.fromCharCode(last + 1)}';
}

List<DictionarySearchHit> _runSearch(
  Database db,
  String rawQuery,
  DictionaryDirection direction,
  int limit,
) {
  final trimmed = rawQuery.trim();
  if (trimmed.isEmpty || limit <= 0) return const [];

  if (direction == DictionaryDirection.enToVi) {
    return _searchEnToVi(db, trimmed, limit);
  }
  if (direction == DictionaryDirection.viToEn) {
    return _searchViToEn(db, trimmed, limit);
  }

  // Chế độ Tự động: có dấu tiếng Việt -> ưu tiên Việt -> Anh.
  if (hasVietnameseDiacritics(trimmed)) {
    return _searchViToEn(db, trimmed, limit);
  }

  final enHits = _searchEnToVi(db, trimmed, limit);
  final folded = foldVietnamese(trimmed);
  if (folded.length < 2) return enHits;

  final viLimit = enHits.isEmpty ? limit : (limit ~/ 2).clamp(4, 10);
  final viHits = _searchViToEn(db, trimmed, viLimit);
  if (enHits.isEmpty) return viHits;
  if (viHits.isEmpty) return enHits;

  final merged = <DictionarySearchHit>[];
  final seen = <String>{};
  for (final hit in enHits) {
    final key = '${hit.word.toLowerCase()}::${hit.matchDirection.name}';
    if (seen.add(key)) merged.add(hit);
    if (merged.length >= limit) return merged;
  }
  for (final hit in viHits) {
    final enKey = '${hit.word.toLowerCase()}::${DictionaryDirection.enToVi.name}';
    final viKey = '${hit.word.toLowerCase()}::${DictionaryDirection.viToEn.name}';
    if (seen.contains(enKey) || !seen.add(viKey)) continue;
    merged.add(hit);
    if (merged.length >= limit) break;
  }
  return merged;
}

List<DictionarySearchHit> _searchEnToVi(
  Database db,
  String rawQuery,
  int limit,
) {
  final clean = _normalizeEnglish(rawQuery);
  if (clean.isEmpty) return const [];

  final results = <DictionarySearchHit>[];
  final seenWords = <String>{};

  // 1. Kiểm tra alias biến thể (vd: went -> go, friends -> friend)
  final aliasRows = db.select(
    'SELECT root_word FROM aliases WHERE form = ? LIMIT 1',
    [clean],
  );
  if (aliasRows.isNotEmpty) {
    final rootWord = aliasRows.first['root_word']?.toString() ?? '';
    if (rootWord.isNotEmpty) {
      final rootRows = db.select(
        'SELECT word, ipa, pos, short_meaning FROM words WHERE word = ? LIMIT 1',
        [rootWord],
      );
      if (rootRows.isNotEmpty) {
        final r = rootRows.first;
        seenWords.add(clean);
        results.add(
          DictionarySearchHit(
            word: clean,
            lemma: r['word']?.toString(),
            phonetic: r['ipa']?.toString() ?? '',
            partOfSpeech: r['pos']?.toString() ?? 'Từ vựng',
            shortMeaning: r['short_meaning']?.toString() ?? '',
            matchDirection: DictionaryDirection.enToVi,
          ),
        );
      }
    }
  }

  // 2. Prefix range search tận dụng UNIQUE B-tree index trên words(word)
  final upper = _prefixUpperBound(clean);
  if (upper != null && results.length < limit) {
    final rows = db.select(
      '''
      SELECT word, ipa, pos, short_meaning
      FROM words
      WHERE word >= ? AND word < ?
      ORDER BY (word = ?) DESC, (ipa IS NOT NULL) DESC, length(word) ASC, meaning_count DESC, word ASC
      LIMIT ?
      ''',
      [clean, upper, clean, limit],
    );
    for (final r in rows) {
      final w = r['word']?.toString() ?? '';
      if (w.isEmpty || !seenWords.add(w)) continue;
      results.add(
        DictionarySearchHit(
          word: w,
          phonetic: r['ipa']?.toString() ?? '',
          partOfSpeech: r['pos']?.toString() ?? 'Từ vựng',
          shortMeaning: r['short_meaning']?.toString() ?? '',
          matchDirection: DictionaryDirection.enToVi,
        ),
      );
      if (results.length >= limit) break;
    }
  }
  return results;
}

List<DictionarySearchHit> _searchViToEn(
  Database db,
  String rawQuery,
  int limit,
) {
  final folded = foldVietnamese(rawQuery);
  final tokens = folded
      .split(RegExp(r'[^a-z0-9]+'))
      .where((t) => t.isNotEmpty)
      .take(6)
      .toList();
  if (tokens.isEmpty) return const [];

  // Xây dựng truy vấn FTS5 an toàn (escape bằng dấu ngoặc kép, không bị lỗi cú pháp)
  final ftsTerms = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    final tok = tokens[i];
    final isLast = i == tokens.length - 1;
    if (isLast && tok.length >= 2) {
      ftsTerms.add('"$tok"*');
    } else {
      ftsTerms.add('"$tok"');
    }
  }
  final ftsQuery = ftsTerms.join(' ');
  final rawLower = rawQuery.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final hasDiacritics = hasVietnameseDiacritics(rawLower);

  final rows = db.select(
    '''
    SELECT
      m.word_id,
      w.word,
      w.ipa,
      COALESCE(m.pos, w.pos, 'Từ vựng') AS pos,
      m.definition,
      bm25(meanings_fts) AS rank
    FROM meanings_fts
    JOIN meanings m ON m.id = meanings_fts.rowid
    JOIN words w ON w.id = m.word_id
    WHERE meanings_fts MATCH ?
    ORDER BY rank ASC
    LIMIT 60
    ''',
    [ftsQuery],
  );

  final scored = <({double score, int wordId, DictionarySearchHit hit})>[];
  for (final r in rows) {
    final wordId = (r['word_id'] as num?)?.toInt() ?? 0;
    final word = r['word']?.toString() ?? '';
    final def = r['definition']?.toString() ?? '';
    if (word.isEmpty || def.isEmpty) continue;

    final ipa = r['ipa']?.toString() ?? '';
    final pos = r['pos']?.toString() ?? 'Từ vựng';
    final bm25 = (r['rank'] as num?)?.toDouble() ?? 0.0;

    final defLower = def.toLowerCase();
    final defTrimmed = defLower.replaceAll(RegExp(r'[.;,!?]+$'), '').trim();
    final defFolded = foldVietnamese(defTrimmed);

    var score = bm25;
    if (defTrimmed == rawLower || defFolded == folded) {
      score -= 120;
    } else if (hasDiacritics && defLower.contains(rawLower)) {
      score -= 55;
    } else if (defFolded.contains(folded)) {
      score -= 25;
    }
    if (ipa.isNotEmpty) score -= 4;
    score += (def.length / 80.0).clamp(0.0, 10.0);
    score += (word.length / 25.0).clamp(0.0, 4.0);

    scored.add((
      score: score,
      wordId: wordId,
      hit: DictionarySearchHit(
        word: word,
        phonetic: ipa,
        partOfSpeech: pos,
        shortMeaning: def,
        matchDirection: DictionaryDirection.viToEn,
        matchedDefinition: def,
      ),
    ));
  }

  scored.sort((a, b) => a.score.compareTo(b.score));
  final deduped = <DictionarySearchHit>[];
  final seenWordIds = <int>{};
  for (final item in scored) {
    if (!seenWordIds.add(item.wordId)) continue;
    deduped.add(item.hit);
    if (deduped.length >= limit) break;
  }
  return deduped;
}

DictionaryWordDetail? _runLookupExact(Database db, String rawWord) {
  final clean = _normalizeEnglish(rawWord);
  if (clean.isEmpty) return null;

  var targetWord = clean;
  String? lemma;

  final aliasRows = db.select(
    'SELECT root_word FROM aliases WHERE form = ? LIMIT 1',
    [clean],
  );
  if (aliasRows.isNotEmpty) {
    final root = aliasRows.first['root_word']?.toString().trim() ?? '';
    if (root.isNotEmpty && root != clean) {
      lemma = root;
    }
  }

  var wordRows = db.select(
    'SELECT id, word, ipa, pos, source FROM words WHERE word = ? LIMIT 1',
    [targetWord],
  );
  if (wordRows.isEmpty && lemma != null) {
    targetWord = lemma;
    wordRows = db.select(
      'SELECT id, word, ipa, pos, source FROM words WHERE word = ? LIMIT 1',
      [targetWord],
    );
  }
  if (wordRows.isEmpty) return null;

  final wRow = wordRows.first;
  final wordId = (wRow['id'] as num).toInt();
  var ipa = wRow['ipa']?.toString() ?? '';
  var source = wRow['source']?.toString() ?? 'sqlite';

  final senses = <DictionarySense>[];
  final seen = <String>{};

  void appendMeaningsFor(int id, String defaultPos) {
    final mRows = db.select(
      'SELECT pos, definition, example_en, example_vi FROM meanings WHERE word_id = ? ORDER BY id ASC',
      [id],
    );
    for (final m in mRows) {
      final def = m['definition']?.toString().trim() ?? '';
      if (def.isEmpty) continue;
      final pos = (m['pos']?.toString().trim().isNotEmpty ?? false)
          ? m['pos']!.toString().trim()
          : defaultPos;
      final key = '${pos.toLowerCase()}::${def.toLowerCase()}';
      if (!seen.add(key)) continue;
      senses.add(
        DictionarySense(
          pos: pos,
          definition: def,
          exampleEn: m['example_en']?.toString().trim() ?? '',
          exampleVi: m['example_vi']?.toString().trim() ?? '',
        ),
      );
    }
  }

  // Nếu từ là biến thể có lemma gốc, ưu tiên hiển thị nghĩa của từ gốc để người học hiểu rõ ngay.
  if (lemma != null && targetWord != lemma) {
    final rootRows = db.select(
      'SELECT id, ipa, pos, source FROM words WHERE word = ? LIMIT 1',
      [lemma],
    );
    if (rootRows.isNotEmpty) {
      final rootRow = rootRows.first;
      if (ipa.isEmpty) ipa = rootRow['ipa']?.toString() ?? '';
      if (rootRow['source']?.toString() == 'wiktionary' ||
          rootRow['source']?.toString() == 'merged') {
        source = rootRow['source']!.toString();
      }
      appendMeaningsFor(
        (rootRow['id'] as num).toInt(),
        rootRow['pos']?.toString() ?? 'Từ vựng',
      );
    }
  }

  if (senses.isEmpty) {
    appendMeaningsFor(wordId, wRow['pos']?.toString() ?? 'Từ vựng');
  }
  if (senses.isEmpty) return null;

  final availablePos = <String>[];
  for (final s in senses) {
    if (!availablePos.contains(s.pos)) availablePos.add(s.pos);
  }

  return DictionaryWordDetail(
    word: clean,
    lemma: lemma,
    phonetic: ipa,
    partOfSpeech: availablePos.first,
    senses: senses,
    availablePos: availablePos,
    source: source,
  );
}
