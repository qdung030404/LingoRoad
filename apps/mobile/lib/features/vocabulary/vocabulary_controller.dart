import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import 'vocabulary_models.dart';
import 'vocabulary_pending_store.dart';
import 'vocabulary_repository.dart';

class WordPlaybackTracker {
  String? _currentId;
  final Map<String, ValueNotifier<bool>> _listeners = {};

  String? get currentId => _currentId;

  ValueListenable<bool> listen(String id) =>
      _listeners.putIfAbsent(id, () => ValueNotifier<bool>(_currentId == id));

  void setPlaying(String? id) {
    if (_currentId == id) return;
    final prev = _currentId;
    _currentId = id;
    if (prev != null) _listeners[prev]?.value = false;
    if (id != null) _listeners[id]?.value = true;
  }

  void dispose() {
    for (final n in _listeners.values) {
      n.dispose();
    }
    _listeners.clear();
  }
}

class VocabularyController extends ChangeNotifier {
  VocabularyController({
    required this.repository,
    required this.accountId,
    required this.isCurrent,
    VocabularyPendingStore? store,
  }) : store = store ?? VocabularyPendingStore(accountId);
  final VocabularyRepository repository;
  final String accountId;
  final bool Function() isCurrent;
  final VocabularyPendingStore store;
  Json? summary;
  List<VocabularyDeck> decks = [];
  Map<String, String> _curatedDeckIds = {};
  List<Map<String, dynamic>> curatedTopics = [];
  bool loadingCuratedTopics = false;
  String? curatedTopicsError;
  String? nextCursor, error;
  bool loading = false, busy = false, stale = false, conflict = false;
  bool _disposed = false;
  int _epoch = 0;
  int _deckEpoch = 0;
  int _mutationVersion = 0;
  int _summaryRefreshVersion = 0;
  Future<void>? _refreshing;
  Future<List<Map<String, dynamic>>>? _curatedTopicsRequest;
  Json? pending;
  bool _preparing = false;
  final Map<String, List<Map<String, String>>> _suggestCache = {};
  final Map<String, Json> _lookupCache = {};
  static final Map<String, Json> _publicLookupCache = {};
  static const int _maxLookupCacheEntries = 150;
  bool get active => !_disposed && isCurrent();
  int get mutationVersion => _mutationVersion;
  int get summaryRefreshVersion => _summaryRefreshVersion;
  @override
  void notifyListeners() {
    if (active) super.notifyListeners();
  }

  String message(Object e) => e is ApiFailure ? e.message : e.toString();

  Future<Json> read(String path) async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final key = 'cache.${Uri.encodeComponent(path)}';
    try {
      final result = await repository.request('GET', path);
      if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
      if (stale || error != null) {
        stale = false;
        error = null;
      }
      await store.write(key, result);
      return result;
    } on ApiFailure catch (e) {
      if (!active || e.status != null || e.code != 'NETWORK') rethrow;
      final cache = await store.read(key);
      if (!active || cache == null) rethrow;
      stale = true;
      error = AppLocalizations.current.tr('vocabulary.controller.staleOffline');
      notifyListeners();
      return cache;
    }
  }

  Future<void> refresh({bool force = false}) {
    if (!active) return Future.value();
    if (!force && _refreshing != null) return _refreshing!;
    final epoch = ++_epoch;
    final task = _performRefresh(epoch);
    _refreshing = task;
    return task.whenComplete(() {
      if (identical(_refreshing, task)) {
        _refreshing = null;
      }
    });
  }

  Future<void> _performRefresh(int epoch) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      pending ??= await store.read('library.pending');
      if (!active || epoch != _epoch) return;
      final cache = await store.read('summary');
      if (summary == null && cache != null && active && epoch == _epoch) {
        summary = cache;
        if (_curatedDeckIds.isEmpty) _readCuratedDeckIds(cache);
        stale = true;
        notifyListeners();
      }
      final result = await repository.request('GET', '/vocabulary/summary');
      if (!active || epoch != _epoch) return;
      if (result['totals'] is! Map || result['decks'] is! List) {
        throw ApiFailure(
          AppLocalizations.current.tr('vocabulary.controller.incompleteData'),
        );
      }
      summary = result;
      _readCuratedDeckIds(result);
      _summaryRefreshVersion++;
      stale = false;
      await store.write('summary', result);
    } catch (e) {
      if (active && epoch == _epoch) {
        error = message(e);
        stale = true;
      }
    } finally {
      if (active && epoch == _epoch) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<Json> loadDecks({String query = '', String? cursor}) async {
    final epoch = ++_deckEpoch;
    final result = await read(
      vocabularyQuery('/vocabulary/decks', {
        'query': query,
        'cursor': cursor,
        'limit': '100',
      }),
    );
    if (active && epoch == _deckEpoch) {
      final rows = vocabularyItems(
        result['items'],
      ).map(VocabularyDeck.new).toList();
      decks = cursor == null ? rows : [...decks, ...rows];
      nextCursor = result['nextCursor'] as String?;
      notifyListeners();
    }
    return result;
  }

  Future<VocabularyDeck> deck(String id) async => VocabularyDeck(
    vocabularyJson((await read('/vocabulary/decks/$id'))['deck']),
  );
  Future<Json> words(String id, {String query = '', String? cursor}) => read(
    vocabularyQuery('/vocabulary/decks/$id/words', {
      'query': query,
      'cursor': cursor,
      'limit': '100',
    }),
  );
  Future<Json> history({String? deckId, String? cursor}) => read(
    vocabularyQuery('/vocabulary/history', {
      'deckId': deckId,
      'cursor': cursor,
      'limit': '20',
    }),
  );
  Future<Json> createDeck(String name) =>
      mutate('POST', '/vocabulary/decks', {'name': name});
  Future<Json> updateDeck(VocabularyDeck deck, String name) => mutate(
    'PATCH',
    '/vocabulary/decks/${deck.id}',
    {'name': name, 'expectedVersion': deck.version},
  );
  Future<Json> updateDeckCover(VocabularyDeck deck, String? imageUrl) => mutate(
    'PATCH',
    '/vocabulary/decks/${deck.id}',
    {
      'name': deck.name,
      'coverImageUrl': imageUrl,
      'expectedVersion': deck.version,
    },
  );
  Future<Json> deleteDeck(VocabularyDeck deck) => mutate(
    'DELETE',
    '/vocabulary/decks/${deck.id}',
    {'expectedVersion': deck.version},
  );
  Future<Json> createWord(String deckId, Json body) =>
      mutate('POST', '/vocabulary/decks/$deckId/words', body);
  Future<Json> createBatchWords(String deckId, List<Json> words) =>
      mutate('POST', '/vocabulary/decks/$deckId/words/batch', {'words': words});
  Future<String?> uploadImage(String filePath) async {
    final res = await repository.uploadImage(filePath);
    return res['url'] as String?;
  }

  Future<List<Map<String, String>>> suggestWords(String query) async {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return const [];
    if (_suggestCache.containsKey(clean)) {
      return _suggestCache[clean]!;
    }
    try {
      final res = await repository.request(
        'GET',
        vocabularyQuery('/vocabulary/suggest', {'query': clean}),
      );
      if (res['suggestions'] is List) {
        final list = (res['suggestions'] as List)
            .map((e) {
              if (e is Map) {
                return {
                  'word': e['word']?.toString() ?? '',
                  'pos': e['pos']?.toString() ?? '',
                };
              }
              return {'word': e.toString(), 'pos': ''};
            })
            .where((m) => m['word']!.isNotEmpty)
            .toList();
        if (_suggestCache.length >= 100) {
          _suggestCache.remove(_suggestCache.keys.first);
        }
        _suggestCache[clean] = list;
        return list;
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  static String _lookupCacheKey(String word, String sentence) {
    final lowerWord = word.toLowerCase();
    if (word.contains(' ') && sentence.isNotEmpty) {
      return '$lowerWord::${sentence.toLowerCase()}';
    }
    return lowerWord;
  }

  Future<Json?> lookupWord(
    String word, {
    String? sentence,
    bool noAi = false,
  }) async {
    final clean = word.trim();
    if (clean.isEmpty) return null;
    final cleanSentence = (sentence ?? '').trim();
    final boundedSentence = cleanSentence.length > 400
        ? cleanSentence.substring(0, 400)
        : cleanSentence;
    final cacheKey = _lookupCacheKey(clean, boundedSentence);
    final cached = _lookupCache.remove(cacheKey);
    if (cached != null) {
      _lookupCache[cacheKey] = cached;
      return vocabularyCopy(cached);
    }
    try {
      final res = await repository.request(
        'GET',
        vocabularyQuery('/vocabulary/lookup', {
          'word': clean,
          if (boundedSentence.isNotEmpty) 'sentence': boundedSentence,
          if (noAi) 'noAi': 'true',
        }),
      );
      if (res.isNotEmpty) {
        if (_lookupCache.length >= _maxLookupCacheEntries) {
          _lookupCache.remove(_lookupCache.keys.first);
        }
        _lookupCache[cacheKey] = vocabularyCopy(res);
        return res;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<Json?> lookupWordPublic(
    ApiClient api,
    String word, {
    String? sentence,
    bool noAi = false,
  }) async {
    final clean = word.trim();
    if (clean.isEmpty) return null;
    final cleanSentence = (sentence ?? '').trim();
    final boundedSentence = cleanSentence.length > 400
        ? cleanSentence.substring(0, 400)
        : cleanSentence;
    final cacheKey = _lookupCacheKey(clean, boundedSentence);
    final cached = _publicLookupCache.remove(cacheKey);
    if (cached != null) {
      _publicLookupCache[cacheKey] = cached;
      return vocabularyCopy(cached);
    }
    try {
      final raw = await api.request(
        'GET',
        vocabularyQuery('/vocabulary/lookup', {
          'word': clean,
          if (boundedSentence.isNotEmpty) 'sentence': boundedSentence,
          if (noAi) 'noAi': 'true',
        }),
      );
      final res = raw['data'] is Map
          ? vocabularyJson(raw['data'])
          : (raw.containsKey('data') ? const <String, dynamic>{} : raw);
      if (res.isNotEmpty) {
        if (_publicLookupCache.length >= _maxLookupCacheEntries) {
          _publicLookupCache.remove(_publicLookupCache.keys.first);
        }
        _publicLookupCache[cacheKey] = vocabularyCopy(res);
        return res;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchCuratedTopics({bool force = false}) {
    if (curatedTopics.isNotEmpty && !force) return Future.value(curatedTopics);
    if (!force && _curatedTopicsRequest != null) {
      return _curatedTopicsRequest!;
    }
    final task = _fetchCuratedTopics();
    _curatedTopicsRequest = task;
    return task.whenComplete(() {
      if (identical(_curatedTopicsRequest, task)) {
        _curatedTopicsRequest = null;
      }
    });
  }

  Future<List<Map<String, dynamic>>> _fetchCuratedTopics() async {
    loadingCuratedTopics = true;
    curatedTopicsError = null;
    notifyListeners();
    try {
      final res = await repository.request('GET', '/vocabulary/curated-topics');
      if (res['topics'] is List) {
        curatedTopics = (res['topics'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return curatedTopics;
    } catch (e) {
      curatedTopicsError = message(e);
      return curatedTopics;
    } finally {
      loadingCuratedTopics = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> loadCuratedTopicWords(
    String slug, {
    int page = 1,
    int limit = 50,
    String? search,
  }) async {
    final query = <String, String?>{
      'page': page.toString(),
      'limit': limit.toString(),
      'search': search,
    };
    return await repository.request(
      'GET',
      vocabularyQuery('/vocabulary/curated-topics/$slug/words', query),
    );
  }

  Future<Map<String, dynamic>> cloneCuratedTopic(
    String slug, {
    required String topicId,
  }) async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final res = await repository.request(
      'POST',
      '/vocabulary/curated-topics/$slug/clone',
    );
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final deckId = res['deckId'];
    if (deckId is! String || deckId.isEmpty) {
      throw ApiFailure(
        AppLocalizations.current.tr('vocabulary.controller.deckNotConfirmed'),
      );
    }
    if (topicId.isNotEmpty) _curatedDeckIds[topicId] = deckId;
    _mutationVersion++;
    unawaited(refresh(force: true));
    return res;
  }

  String? getClonedDeckId(String topicId) => _curatedDeckIds[topicId];

  void _readCuratedDeckIds(Json data) {
    final saved = data['curatedDecks'];
    if (saved is! Map) return;
    _curatedDeckIds = {
      for (final entry in saved.entries)
        if (entry.key is String && entry.value is String)
          entry.key as String: entry.value as String,
    };
  }

  Future<Json> updateWord(VocabularyWord word, Json body) => mutate(
    'PATCH',
    '/vocabulary/words/${word.id}',
    {...body, 'expectedVersion': word.version},
  );
  Future<Json> deleteWord(VocabularyWord word) => mutate(
    'DELETE',
    '/vocabulary/words/${word.id}',
    {'expectedVersion': word.version},
  );
  Future<VocabularyReviewAttempt?> startReview(
    String deckId, {
    String scope = 'NEEDS_REVIEW',
  }) async {
    final result = await mutate('POST', '/vocabulary/decks/$deckId/reviews', {
      'scope': scope,
    });
    return result['attempt'] == null
        ? null
        : VocabularyReviewAttempt(vocabularyJson(result['attempt']));
  }

  Future<VocabularyReviewAttempt?> findActiveReview() async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final res = await repository.request('GET', '/vocabulary/reviews/active');
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final rawAttempt = res['attempt'];
    if (rawAttempt is Map) {
      return VocabularyReviewAttempt(vocabularyJson(rawAttempt));
    }
    return null;
  }

  Future<Json> mutate(String method, String path, Json body) async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    if (busy || _preparing) {
      throw ApiFailure(
        AppLocalizations.current.tr('vocabulary.controller.savingPrevious'),
      );
    }
    _preparing = true;
    try {
      pending ??= await store.read('library.pending');
      if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
      if (pending != null) {
        final old = vocabularyJson(pending!['body'])..remove('commandId');
        if (pending!['method'] != method ||
            pending!['path'] != path ||
            !mapEquals(old, body)) {
          throw ApiFailure(
            AppLocalizations.current.tr(
              'vocabulary.controller.unconfirmedPending',
            ),
          );
        }
      } else {
        pending = {
          'method': method,
          'path': path,
          'body': {...vocabularyCopy(body), 'commandId': vocabularyCommandId()},
        };
      }
      return await _retryPending();
    } finally {
      _preparing = false;
    }
  }

  Future<Json> retryPending() async {
    if (_preparing) {
      throw ApiFailure(
        AppLocalizations.current.tr('vocabulary.controller.preparingPrevious'),
      );
    }
    return _retryPending();
  }

  Future<Json> _retryPending() async {
    if (!active || busy) {
      throw ApiFailure(
        AppLocalizations.current.tr('vocabulary.controller.cannotSendNow'),
      );
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      pending ??= await store.read('library.pending');
      if (pending == null) {
        throw ApiFailure(
          AppLocalizations.current.tr('vocabulary.controller.noPendingAction'),
        );
      }
      await store.write('library.pending', pending);
      if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
      final result = await repository.request(
        pending!['method'] as String,
        pending!['path'] as String,
        body: vocabularyJson(pending!['body']),
      );
      if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
      if ((result['receipt'] as Map?)?['commandId'] !=
          (pending!['body'] as Map)['commandId']) {
        throw ApiFailure(
          AppLocalizations.current.tr(
            'vocabulary.controller.wrongActionConfirmed',
          ),
        );
      }
      await store.write('library.pending', null);
      pending = null;
      conflict = false;
      _mutationVersion++;
      unawaited(refresh(force: true).catchError((_) {}));
      return result;
    } catch (e) {
      if (active) {
        error = message(e);
        conflict =
            e is ApiFailure &&
            (e.status == 409 || e.status == 400 || e.status == 404);
      }
      rethrow;
    } finally {
      if (active) {
        busy = false;
        notifyListeners();
      }
    }
  }

  /// Explicit resolution only; keep rejected payload for recovering user input.
  Future<void> resolveConflict() async {
    if (!active || busy || _preparing || !conflict) return;
    busy = true;
    notifyListeners();
    try {
      await store.write('library.rejected', pending);
      await store.write('library.pending', null);
      if (!active) return;
      pending = null;
      conflict = false;
      error = null;
      await refresh();
    } catch (e) {
      if (active) error = message(e);
    } finally {
      if (active) {
        busy = false;
        notifyListeners();
      }
    }
  }

  /// Reads active reading-saved words so the UI reflects server deletions or edits.
  Future<Json> readingWords({String source = 'reading'}) async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    return repository.request('GET', _lessonWordsPath(source));
  }

  /// Atomically saves a reading word via commandId without blocking library.pending deck edits.
  Future<Json> saveReadingWord(Json body, {String source = 'reading'}) async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final result = await repository.request(
      'POST',
      _lessonWordsPath(source),
      body: {...vocabularyCopy(body), 'commandId': vocabularyCommandId()},
    );
    if (active) {
      _mutationVersion++;
      unawaited(refresh(force: true).catchError((_) {}));
    }
    return result;
  }

  /// Idempotently saves a contextual lookup word into a specific user deck.
  Future<Json> saveLookupWordToDeck(String deckId, Json body) async {
    if (!active) throw ApiFailure(AppLocalizations.current.tr('errors.api.sessionChanged'));
    final result = await repository.request(
      'POST',
      '/vocabulary/decks/$deckId/lookup-words',
      body: {...vocabularyCopy(body), 'commandId': vocabularyCommandId()},
    );
    if (active) {
      _mutationVersion++;
      unawaited(refresh(force: true).catchError((_) {}));
    }
    return result;
  }

  static String deckNameForSource(String source) => switch (source) {
    'reading' => 'Từ vựng Bài đọc',
    'listening' => 'Từ vựng Bài nghe',
    'speaking' => 'Từ vựng Bài nói',
    'grammar' => 'Từ vựng Ngữ pháp',
    'writing' => 'Từ vựng Luyện viết',
    'ai_tutor' => 'Từ vựng Trợ lý AI',
    'general' => 'Từ đã lưu',
    _ => 'Từ đã lưu',
  };

  String _lessonWordsPath(String source) => source == 'reading'
      ? '/vocabulary/reading-words'
      : '/vocabulary/lesson-words/$source';

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _suggestCache.clear();
    _lookupCache.clear();
    super.dispose();
  }
}
