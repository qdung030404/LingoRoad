part of 'dictionary_overlay_and_sheet_test.dart';

class _FakeAiTutorRepository implements AiTutorRepository {
  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      const TutorSuggestionsResult(
        currentCefr: 'A2',
        remainingDailyQuota: 18,
        dailyLimit: 20,
        suggestions: [],
      );

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async => const TutorChatResult(
    status: 'ok',
    replyVi: 'Xin chào',
    remainingDailyQuota: 17,
  );

  @override
  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => const {'overall': 90};
}

class _MemoryDictionaryEngine implements OfflineDictionaryEngine {
  bool opened = false;

  static const _appleDetail = DictionaryWordDetail(
    word: 'apple',
    phonetic: '/ˈæp.əl/',
    partOfSpeech: 'Danh từ',
    senses: [
      DictionarySense(
        pos: 'Danh từ',
        definition: 'quả táo',
        exampleEn: 'She eats an apple every day.',
        exampleVi: 'Cô ấy ăn một quả táo mỗi ngày.',
      ),
    ],
    availablePos: ['Danh từ'],
    source: 'wiktionary',
  );

  static const _appleHitEn = DictionarySearchHit(
    word: 'apple',
    phonetic: '/ˈæp.əl/',
    partOfSpeech: 'Danh từ',
    shortMeaning: 'quả táo',
    matchDirection: DictionaryDirection.enToVi,
  );

  static const _appleHitVi = DictionarySearchHit(
    word: 'apple',
    phonetic: '/ˈæp.əl/',
    partOfSpeech: 'Danh từ',
    shortMeaning: 'quả táo',
    matchDirection: DictionaryDirection.viToEn,
    matchedDefinition: 'quả táo',
  );

  @override
  bool get isOpen => opened;

  @override
  Future<void> open(String dbPath) async {
    opened = true;
  }

  @override
  Future<void> close() async {
    opened = false;
  }

  @override
  Future<List<DictionarySearchHit>> search(
    String query, {
    DictionaryDirection direction = DictionaryDirection.auto,
    int limit = 25,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    if (direction == DictionaryDirection.viToEn ||
        q.contains('táo') ||
        q.contains('tao')) {
      return const [_appleHitVi];
    }
    if ('apple'.startsWith(q) || q == 'apples') {
      return const [_appleHitEn];
    }
    return const [];
  }

  @override
  Future<DictionaryWordDetail?> lookupExact(String word) async {
    final q = word.trim().toLowerCase();
    if (q == 'apple' || q == 'apples') return _appleDetail;
    return null;
  }
}

class _TrackingVocabularyRepository implements VocabularyRepository {
  final List<({String method, String path, Json? body})> calls = [];

  @override
  Future<Json> request(String method, String path, {Json? body}) async {
    calls.add((method: method, path: path, body: body));
    if (method == 'GET' &&
        path.startsWith('/vocabulary/decks') &&
        !path.contains('/words')) {
      return const {
        'items': [
          {
            'id': 'deck-1',
            'name': 'Từ vựng IELTS',
            'description': '',
            'totalWords': 3,
            'dueCount': 0,
            'isSystem': false,
          },
        ],
        'nextCursor': null,
      };
    }
    if (method == 'GET' && path.startsWith('/vocabulary/curated-topics')) {
      return const {'topics': []};
    }
    if (method == 'GET' && path.startsWith('/vocabulary/lesson-words/')) {
      return const {'deck': {'name': 'Từ đã lưu'}, 'items': []};
    }
    if (method == 'POST' && path.startsWith('/vocabulary/lesson-words/')) {
      return const {
        'deck': {'id': 'sys-general', 'name': 'Từ đã lưu'},
        'word': {'id': 'w1', 'english': 'apple', 'meaning': 'quả táo'},
      };
    }
    if (method == 'GET' && path.startsWith('/vocabulary/lookup')) {
      return const {
        'word': 'apple',
        'phonetic': '/ˈæp.əl/',
        'source': 'wiktionary',
        'meanings': [
          {'pos': 'Danh từ', 'definition': 'quả táo (server)'},
        ],
        'availablePos': ['Danh từ'],
      };
    }
    return const {'items': []};
  }

  @override
  Future<Json> uploadImage(String filePath) async => const {'url': ''};
}

class _FakeSentenceTranslator implements OfflineSentenceTranslator {
  _FakeSentenceTranslator({this.ready = true});

  bool ready;
  bool deleted = false;

  @override
  Future<bool> isReady() async => ready;

  @override
  Future<bool> ensureModelsDownloaded({bool requireWifi = false}) async {
    ready = true;
    return true;
  }

  @override
  Future<void> deleteModels() async {
    ready = false;
    deleted = true;
  }

  @override
  Future<SentenceTranslationResult> translate(
    String text, {
    DictionaryDirection direction = DictionaryDirection.auto,
  }) async {
    final resolved = detectSentenceDirection(text, requested: direction);
    final out = resolved == DictionaryDirection.viToEn
        ? 'I eat an apple every morning.'
        : 'Tôi ăn một quả táo mỗi sáng.';
    return SentenceTranslationResult(
      sourceText: text.trim(),
      translatedText: out,
      resolvedDirection: resolved,
    );
  }

  @override
  Future<void> dispose() async {}
}

DictionaryPackManifest _fakeManifest() => const DictionaryPackManifest(
  version: 'v1',
  schemaVersion: 1,
  filename: 'dictionary-en-vi-v1.db.gz',
  downloadUrl: '/media/dictionary/packs/dictionary-en-vi-v1.db.gz',
  compressedBytes: 13 * 1024 * 1024,
  uncompressedBytes: 35 * 1024 * 1024,
  sha256: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  wordCount: 126784,
  meaningCount: 218763,
  aliasCount: 14655,
  builtAt: '2026-12-07T00:00:00Z',
);
