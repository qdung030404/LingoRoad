import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_overlay_host.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/dictionary/dictionary_floating_bubble.dart';
import 'package:mobile/features/dictionary/dictionary_search_sheet.dart';
import 'package:mobile/features/dictionary/dictionary_settings_tile.dart';
import 'package:mobile/features/dictionary/offline_dictionary_controller.dart';
import 'package:mobile/features/dictionary/offline_dictionary_engine.dart';
import 'package:mobile/features/dictionary/offline_dictionary_models.dart';
import 'package:mobile/features/dictionary/offline_sentence_translator.dart';
import 'package:mobile/features/learning/reading_word_lookup_sheet.dart';
import 'package:mobile/features/profile/profile_settings_page.dart'
    show ConceptSwitchPill;
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_pages.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<OfflineDictionaryController> _createController(
  Directory tempDir, {
  required _MemoryDictionaryEngine engine,
  OfflineSentenceTranslator? sentenceTranslator,
  bool preinstall = false,
}) async {
  final ctrl = OfflineDictionaryController(
    engine: engine,
    sentenceTranslator: sentenceTranslator ?? _FakeSentenceTranslator(),
    storageDirProvider: () async => tempDir,
    manifestFetcher: () async => _fakeManifest(),
    downloader: (url, savePath, {required cancelToken, required onProgress}) async {
      File(savePath).writeAsBytesSync(const [1, 2, 3, 4]);
      onProgress(4, 4);
    },
    extractor: ({required partPath, required expectedSha256, required tmpDbPath}) async {
      File(tmpDbPath).writeAsBytesSync(List<int>.filled(64, 7));
      return 64;
    },
  );
  await ctrl.initialize();
  if (preinstall) {
    final ok = await ctrl.downloadAndInstallPack();
    expect(ok, isTrue);
  }
  return ctrl;
}

class _DualBubbleRegistrar extends StatefulWidget {
  const _DualBubbleRegistrar({
    required this.tutorController,
    required this.dictController,
    required this.child,
  });

  final AiTutorController tutorController;
  final OfflineDictionaryController dictController;
  final Widget child;

  @override
  State<_DualBubbleRegistrar> createState() => _DualBubbleRegistrarState();
}

class _DualBubbleRegistrarState extends State<_DualBubbleRegistrar> {
  final _aiToken = Object();
  final _dictToken = Object();
  AiTutorOverlayController? _host;

  void _sync() {
    _host?.setBinding(
      _aiToken,
      AiTutorBubbleBinding(
        controller: widget.tutorController,
        onOpenSheet: (_, _) {},
        onHideBubble: (_, {required isAtRootTab, required bottomClearance}) {},
      ),
    );
    _host?.setDictionaryBinding(
      _dictToken,
      DictionaryBubbleBinding(
        controller: widget.dictController,
        onOpenSheet: (_) {},
        onHideBubble: (_, {required isAtRootTab, required bottomClearance}) {},
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _host = AiTutorOverlayHost.maybeControllerOf(context);
    _sync();
  }

  @override
  void dispose() {
    _host?.setBinding(_aiToken, null);
    _host?.setDictionaryBinding(_dictToken, null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('dict_widget_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('resolveNonOverlappingY tách 2 nút cùng cạnh cách nhau >= 64px', () {
    final adjusted = DictionaryFloatingBubble.resolveNonOverlappingY(
      desiredY: 500,
      minY: 100,
      maxY: 600,
      sameSide: true,
      peerY: 510,
    );
    expect((adjusted - 510).abs(), greaterThanOrEqualTo(64.0));
    expect(adjusted, inInclusiveRange(100.0, 600.0));

    final oppositeSide = DictionaryFloatingBubble.resolveNonOverlappingY(
      desiredY: 500,
      minY: 100,
      maxY: 600,
      sameSide: false,
      peerY: 510,
    );
    expect(oppositeSide, 500);
  });

  testWidgets(
    'AiTutorOverlayHost hiển thị 2 bong bóng độc lập không đè nhau và áp dụng đúng chính sách từng màn hình',
    (tester) async {
      final engine = _MemoryDictionaryEngine();
      final dictCtrl = (await tester.runAsync(
        () => _createController(tempDir, engine: engine, preinstall: true),
      ))!;
      await tester.runAsync(
        () => dictCtrl.updateBubblePosition(
          dockedRight: true,
          yFraction: 0.96,
          edgeParked: false,
        ),
      );
      final tutorCtrl = AiTutorController(
        repository: _FakeAiTutorRepository(),
        accountId: 'acc-1',
        isCurrent: () => true,
      );
      await tester.runAsync(() async {
        await tutorCtrl.initialize();
        await tutorCtrl.setBubbleEnabled(true);
        await tutorCtrl.updateBubblePosition(
          dockedRight: true,
          yFraction: 1.0,
          edgeParked: false,
        );
      });

      final navKey = GlobalKey<NavigatorState>();
      final observer = AiTutorRouteObserver();

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: AiTutorOverlayHost(
              navigatorKey: navKey,
              routeObserver: observer,
              child: _DualBubbleRegistrar(
                tutorController: tutorCtrl,
                dictController: dictCtrl,
                child: Navigator(
                  key: navKey,
                  observers: [observer],
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    settings: const RouteSettings(name: 'learning-home'),
                    builder: (_) => const Scaffold(body: Text('Home')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Cả 2 nút cùng hiển thị và không đè nhau
      final aiFinder = find.byKey(const ValueKey('aiTutorBubbleVisible'));
      final dictFinder = find.byKey(const Key('offlineDictionaryBubble'));
      expect(aiFinder, findsOneWidget);
      expect(dictFinder, findsOneWidget);

      final aiRect = tester.getRect(find.byKey(const Key('aiTutorBubble')));
      final dictRect = tester.getRect(dictFinder);
      expect(aiRect.overlaps(dictRect), isFalse);

      // Push WritingTaskPage -> AI Chatbot ẩn, Từ điển nổi VẪN HIỂN THỊ
      navKey.currentState!.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'WritingTaskPage'),
          builder: (_) => const Scaffold(body: Text('Writing')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('aiTutorBubbleVisible')), findsNothing);
      expect(find.byKey(const Key('offlineDictionaryBubble')), findsOneWidget);

      // Push PlacementHome -> Cả 2 ẩn
      navKey.currentState!.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'PlacementHome'),
          builder: (_) => const Scaffold(body: Text('Placement')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('aiTutorBubbleVisible')), findsNothing);
      expect(find.byKey(const Key('offlineDictionaryBubble')), findsNothing);

      // Pop về WritingTaskPage -> Từ điển hiện lại
      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offlineDictionaryBubble')), findsOneWidget);

      // Push VocabularyReviewPage -> Từ điển ẩn
      navKey.currentState!.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'VocabularyReviewPage'),
          builder: (_) => const Scaffold(body: Text('Review')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offlineDictionaryBubble')), findsNothing);

      dictCtrl.dispose();
      tutorCtrl.dispose();
    },
  );

  testWidgets(
    'DictionarySettingsTile yêu cầu tải gói trước khi kích hoạt, sau đó bật/tắt không cần tải lại và cho phép xóa gói',
    (tester) async {
      final engine = _MemoryDictionaryEngine();
      final dictCtrl = (await tester.runAsync(
        () => _createController(tempDir, engine: engine, preinstall: false),
      ))!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DictionarySettingsTile(
              controller: dictCtrl,
              switchBuilder: (enabled) => ConceptSwitchPill(checked: enabled),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(dictCtrl.isInstalled, isFalse);
      expect(dictCtrl.bubbleEnabled, isFalse);

      // Bấm tile khi chưa tải -> mở hộp thoại xác nhận tải
      await tester.tap(find.byKey(const Key('dictionarySettingsTile')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('dictionaryConfirmDownloadButton')),
        findsOneWidget,
      );
      expect(find.textContaining('13.0 MB'), findsOneWidget);
      expect(find.textContaining('35.0 MB'), findsOneWidget);

      // Xác nhận tải -> hoàn tất & tự bật công tắc
      await tester.tap(
        find.byKey(const Key('dictionaryConfirmDownloadButton')),
      );
      await tester.pump();
      for (var i = 0; i < 30 && !dictCtrl.isInstalled; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(dictCtrl.isInstalled, isTrue);
      expect(dictCtrl.bubbleEnabled, isTrue);
      expect(find.byKey(const Key('dictionaryDeletePackButton')), findsOneWidget);

      // Tắt công tắc -> không xóa gói, bật lại ngay không cần tải lại
      await tester.tap(find.byKey(const Key('dictionarySettingsTile')));
      await tester.pumpAndSettle();
      expect(dictCtrl.isInstalled, isTrue);
      expect(dictCtrl.bubbleEnabled, isFalse);

      await tester.tap(find.byKey(const Key('dictionarySettingsTile')));
      await tester.pumpAndSettle();
      expect(dictCtrl.bubbleEnabled, isTrue);

      // Xóa gói từ điển
      await tester.tap(find.byKey(const Key('dictionaryDeletePackButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa gói'));
      await tester.pump();
      for (var i = 0; i < 30 && dictCtrl.isInstalled; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(dictCtrl.isInstalled, isFalse);
      expect(dictCtrl.bubbleEnabled, isFalse);

      dictCtrl.dispose();
    },
  );

  testWidgets(
    'showOfflineDictionarySheet tra 2 chiều Anh ↔ Việt, lưu lịch sử và lưu từ bằng source=general',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final engine = _MemoryDictionaryEngine();
      final dictCtrl = (await tester.runAsync(
        () => _createController(tempDir, engine: engine, preinstall: true),
      ))!;
      final repo = _TrackingVocabularyRepository();
      final vocab = VocabularyController(
        repository: repo,
        accountId: 'acc-1',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showOfflineDictionarySheet(
                  context: context,
                  controller: dictCtrl,
                  vocabulary: vocab,
                ),
                child: const Text('Mở từ điển'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở từ điển'));
      await tester.pumpAndSettle();

      // Tra Anh -> Việt
      await tester.enterText(
        find.byKey(const Key('offlineDictionarySearchField')),
        'apple',
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('quả táo'), findsOneWidget);
      await tester.tap(find.text('quả táo'));
      await tester.pumpAndSettle();

      // Màn hình chi tiết hiển thị IPA, attribution và nút Lưu vào bộ từ
      expect(find.text('/ˈæp.əl/'), findsOneWidget);
      expect(find.text('Nguồn: Wiktionary · CC BY-SA 4.0'), findsOneWidget);
      expect(dictCtrl.recentWords, contains('apple'));

      // Lưu vào bộ từ mặc định -> gọi /vocabulary/lesson-words/general (không phải vocabulary)
      final saveBtn = find.byKey(const Key('offlineDictionarySaveWordButton'));
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Từ đã lưu'));
      await tester.pumpAndSettle();

      final saveCalls = repo.calls.where(
        (c) => c.method == 'POST' && c.path.contains('/vocabulary/lesson-words/'),
      );
      expect(saveCalls, hasLength(1));
      expect(saveCalls.first.path, '/vocabulary/lesson-words/general');
      expect(find.textContaining('Đã lưu'), findsWidgets);

      // Chuyển sang chiều Việt -> Anh
      await tester.tap(find.byKey(const Key('dictDirViEn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('offlineDictionarySearchField')),
        'quả táo',
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.text('apple'), findsOneWidget);

      dictCtrl.dispose();
      vocab.dispose();
    },
  );

  testWidgets(
    'showContextualWordLookup ưu tiên tra từ điển offline (0 network call) và VocabularyWordsTab gửi noAi=true khi chưa cài gói',
    (tester) async {
      final engine = _MemoryDictionaryEngine();
      final installedCtrl = (await tester.runAsync(
        () => _createController(tempDir, engine: engine, preinstall: true),
      ))!;
      final repo = _TrackingVocabularyRepository();
      final vocab = VocabularyController(
        repository: repo,
        accountId: 'acc-1',
        isCurrent: () => true,
      );

      // 1. Contextual lookup dùng offline-first (không gọi /vocabulary/lookup)
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showContextualWordLookup(
                  context: context,
                  word: 'apple',
                  sentence: 'I ate an apple.',
                  vocabulary: vocab,
                  offlineDictionary: installedCtrl,
                ),
                child: const Text('Tra ngữ cảnh'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Tra ngữ cảnh'));
      await tester.pumpAndSettle();

      expect(find.text('quả táo'), findsOneWidget);
      expect(
        repo.calls.where((c) => c.path.startsWith('/vocabulary/lookup')),
        isEmpty,
      );

      // 2. VocabularyWordsTab khi chưa cài gói: hiển thị banner tải gói và gọi lookup với noAi=true
      final uninstalledDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}uninstalled',
      )..createSync(recursive: true);
      final uninstalledCtrl = (await tester.runAsync(
        () => _createController(
          uninstalledDir,
          engine: _MemoryDictionaryEngine(),
          preinstall: false,
        ),
      ))!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VocabularyWordsTab(
              controller: vocab,
              offlineDictionary: uninstalledCtrl,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('vocabularyOfflineDictBanner')),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('vocabularySearch')), 'apple');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      final lookupCalls = repo.calls
          .where((c) => c.path.startsWith('/vocabulary/lookup'))
          .toList();
      expect(lookupCalls, isNotEmpty);
      expect(lookupCalls.last.path, contains('noAi=true'));

      installedCtrl.dispose();
      uninstalledCtrl.dispose();
      vocab.dispose();
    },
  );

  test('detectSentenceDirection, looksLikeSentenceQuery và extractEnglishKeywordsFromSentence hoạt động chính xác', () {
    expect(
      detectSentenceDirection('I want to practice speaking today.'),
      DictionaryDirection.enToVi,
    );
    expect(
      detectSentenceDirection('Hôm nay tôi muốn học tiếng Anh.'),
      DictionaryDirection.viToEn,
    );
    expect(
      detectSentenceDirection('hom nay toi muon hoc tieng anh'),
      DictionaryDirection.viToEn,
    );
    expect(looksLikeSentenceQuery('apple'), isFalse);
    expect(looksLikeSentenceQuery('I eat an apple every day'), isTrue);
    expect(
      extractEnglishKeywordsFromSentence('She eats a fresh apple every morning.'),
      containsAll(['eats', 'fresh', 'apple', 'morning']),
    );
  });

  testWidgets(
    'showOfflineDictionarySheet hỗ trợ tab Dịch câu song chiều ngoại tuyến và chạm từ trong câu để tra chi tiết',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final engine = _MemoryDictionaryEngine();
      final translator = _FakeSentenceTranslator(ready: true);
      final dictCtrl = (await tester.runAsync(
        () => _createController(
          tempDir,
          engine: engine,
          sentenceTranslator: translator,
          preinstall: true,
        ),
      ))!;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showOfflineDictionarySheet(
                  context: context,
                  controller: dictCtrl,
                ),
                child: const Text('Mở từ điển'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở từ điển'));
      await tester.pumpAndSettle();

      // Chuyển sang tab Dịch câu
      await tester.tap(find.byKey(const Key('dictModeTranslateTab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('offlineDictionarySentenceField')),
        'I eat an apple every morning.',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('offlineDictionaryTranslateButton')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('offlineDictionaryTranslationCard')),
        findsOneWidget,
      );
      expect(find.text('Tôi ăn một quả táo mỗi sáng.'), findsOneWidget);

      // Chạm chip từ 'apple' trích xuất từ câu -> mở chi tiết từ điển và quay lại bản dịch
      final chip = find.text('apple');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(find.text('/ˈæp.əl/'), findsOneWidget);
      expect(find.text('Quay lại bản dịch câu'), findsOneWidget);

      await tester.tap(find.text('Quay lại bản dịch câu'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('offlineDictionaryTranslationCard')),
        findsOneWidget,
      );

      dictCtrl.dispose();
    },
  );
}
