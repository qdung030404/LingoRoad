import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/dictionary/offline_dictionary_engine.dart';
import 'package:mobile/features/dictionary/offline_dictionary_models.dart';
import 'package:sqlite3/sqlite3.dart';

String _createFixtureDb(Directory dir) {
  final dbPath = '${dir.path}${Platform.pathSeparator}fixture.db';
  final db = sqlite3.open(dbPath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE words (
        id INTEGER PRIMARY KEY,
        word TEXT NOT NULL UNIQUE,
        ipa TEXT,
        pos TEXT,
        short_meaning TEXT,
        meaning_count INTEGER NOT NULL DEFAULT 0,
        source TEXT NOT NULL DEFAULT 'merged'
      );
      CREATE TABLE meanings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        word_id INTEGER NOT NULL,
        pos TEXT,
        definition TEXT NOT NULL,
        example_en TEXT,
        example_vi TEXT
      );
      CREATE TABLE aliases (
        form TEXT PRIMARY KEY,
        root_word TEXT NOT NULL
      );
      CREATE VIRTUAL TABLE meanings_fts USING fts5(
        def_fold,
        content='',
        tokenize='unicode61 remove_diacritics 0'
      );
    ''');

    void addWord({
      required String word,
      required String ipa,
      required String pos,
      required List<(String pos, String def, String? exEn, String? exVi)> senses,
      String source = 'merged',
    }) {
      db.execute(
        'INSERT INTO words (word, ipa, pos, short_meaning, meaning_count, source) VALUES (?, ?, ?, ?, ?, ?)',
        [word, ipa, pos, senses.first.$2, senses.length, source],
      );
      final wordId = db.lastInsertRowId;
      for (final s in senses) {
        db.execute(
          'INSERT INTO meanings (word_id, pos, definition, example_en, example_vi) VALUES (?, ?, ?, ?, ?)',
          [wordId, s.$1, s.$2, s.$3, s.$4],
        );
        final mId = db.lastInsertRowId;
        db.execute(
          'INSERT INTO meanings_fts (rowid, def_fold) VALUES (?, ?)',
          [mId, foldVietnamese(s.$2)],
        );
      }
    }

    addWord(
      word: 'passport',
      ipa: '/ˈpɑːspɔːt/',
      pos: 'Danh từ',
      senses: [
        ('Danh từ', 'Hộ chiếu.', 'Do not forget your passport.', 'Đừng quên hộ chiếu của bạn.'),
      ],
    );
    addWord(
      word: 'passerby',
      ipa: '/ˌpɑːsəˈbaɪ/',
      pos: 'Danh từ',
      senses: [('Danh từ', 'Người qua đường.', null, null)],
    );
    addWord(
      word: 'go',
      ipa: '/ɡoʊ/',
      pos: 'Động từ',
      senses: [
        ('Động từ', 'Đi, di chuyển.', 'We go to school.', 'Chúng tôi đi học.'),
      ],
    );
    addWord(
      word: 'description',
      ipa: '/dɪˈskrɪpʃən/',
      pos: 'Danh từ',
      senses: [
        ('Danh từ', 'Nghề nghiệp, công tác (ở hộ chiếu, giấy tờ).', null, null),
      ],
    );

    db.execute("INSERT INTO aliases (form, root_word) VALUES ('went', 'go')");
    db.execute("INSERT INTO meta (key, value) VALUES ('version', 'v1')");
  } finally {
    db.dispose();
  }
  return dbPath;
}

void main() {
  group('Vietnamese folding helpers', () {
    test('folds diacritics and đ/Đ accurately', () {
      expect(foldVietnamese('Hộ chiếu đi đường'), 'ho chieu di duong');
      expect(foldVietnamese('ĐẶC BIỆT'), 'dac biet');
      expect(hasVietnameseDiacritics('hộ chiếu'), isTrue);
      expect(hasVietnameseDiacritics('ho chieu'), isFalse);
      expect(hasVietnameseDiacritics('passport'), isFalse);
    });
  });

  group('SqliteOfflineDictionaryEngine', () {
    late Directory tempDir;
    late String dbPath;
    late SqliteOfflineDictionaryEngine engine;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('lingoroad_dict_engine_');
      dbPath = _createFixtureDb(tempDir);
      engine = SqliteOfflineDictionaryEngine();
      await engine.open(dbPath);
    });

    tearDown(() async {
      await engine.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('searches English to Vietnamese by exact, prefix, and alias', () async {
      final prefixHits = await engine.search(
        'pass',
        direction: DictionaryDirection.enToVi,
      );
      expect(prefixHits.map((h) => h.word), containsAll(['passport', 'passerby']));

      final aliasHits = await engine.search(
        'went',
        direction: DictionaryDirection.enToVi,
      );
      expect(aliasHits, isNotEmpty);
      expect(aliasHits.first.word, 'went');
      expect(aliasHits.first.lemma, 'go');
      expect(aliasHits.first.shortMeaning, contains('Đi'));

      final detail = await engine.lookupExact('went');
      expect(detail, isNotNull);
      expect(detail!.lemma, 'go');
      expect(detail.phonetic, '/ɡoʊ/');
      expect(detail.senses.first.definition, contains('Đi'));
    });

    test('searches Vietnamese to English with and without diacritics', () async {
      final withAccents = await engine.search(
        'hộ chiếu',
        direction: DictionaryDirection.viToEn,
      );
      expect(withAccents, isNotEmpty);
      expect(withAccents.first.word, 'passport');
      expect(withAccents.first.matchDirection, DictionaryDirection.viToEn);

      final withoutAccents = await engine.search(
        'ho chieu',
        direction: DictionaryDirection.auto,
      );
      expect(withoutAccents, isNotEmpty);
      expect(withoutAccents.first.word, 'passport');
    });

    test('handles FTS5 special operators safely without crashing', () async {
      final hits = await engine.search(
        'hộ "chiếu" OR NOT * (test)',
        direction: DictionaryDirection.viToEn,
      );
      expect(hits, isA<List<DictionarySearchHit>>());
    });

    test('verifies SHA-256 and extracts gzipped SQLite pack in isolate', () async {
      final rawBytes = await File(dbPath).readAsBytes();
      final gzBytes = gzip.encode(rawBytes);
      final partPath = '${tempDir.path}${Platform.pathSeparator}pack.db.gz.part';
      final tmpOut = '${tempDir.path}${Platform.pathSeparator}out.db.tmp';
      await File(partPath).writeAsBytes(gzBytes);
      final expectedSha = sha256.convert(gzBytes).toString();

      final count = await verifyAndExtractPackInIsolate(
        partPath: partPath,
        expectedSha256: expectedSha,
        tmpDbPath: tmpOut,
      );
      expect(count, 4);
      expect(await File(tmpOut).exists(), isTrue);

      await expectLater(
        verifyAndExtractPackInIsolate(
          partPath: partPath,
          expectedSha256: '0' * 64,
          tmpDbPath: '${tempDir.path}${Platform.pathSeparator}bad.db.tmp',
        ),
        throwsFormatException,
      );
    });
  });
}
