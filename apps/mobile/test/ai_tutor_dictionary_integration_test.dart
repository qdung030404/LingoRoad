import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet.dart';
import 'package:mobile/features/dictionary/dictionary_search_sheet.dart';
import 'package:mobile/features/dictionary/offline_dictionary_controller.dart';
import 'package:mobile/features/dictionary/offline_dictionary_engine.dart';
import 'package:mobile/features/dictionary/offline_dictionary_models.dart';
import 'package:mobile/features/dictionary/offline_sentence_translator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestDictionaryEngine implements OfflineDictionaryEngine {
  bool _open = false;

  static const _entries = <String, DictionaryWordDetail>{
    'accommodation': DictionaryWordDetail(
      word: 'accommodation',
      phonetic: '/əˌkɒm.əˈdeɪ.ʃən/',
      partOfSpeech: 'Danh từ',
      senses: [
        DictionarySense(
          pos: 'Danh từ',
          definition: 'chỗ ở, nơi lưu trú',
          exampleEn: 'The hotel offers comfortable accommodation.',
          exampleVi: 'Khách sạn cung cấp chỗ ở tiện nghi.',
        ),
      ],
      availablePos: ['Danh từ'],
      source: 'wiktionary',
    ),
    'relocate': DictionaryWordDetail(
      word: 'relocate',
      phonetic: '/ˌriː.ləʊˈkeɪt/',
      partOfSpeech: 'Động từ',
      senses: [
        DictionarySense(
          pos: 'Động từ',
          definition: 'chuyển địa điểm, dời chỗ ở',
          exampleEn: 'The company plans to relocate next year.',
          exampleVi: 'Công ty dự định chuyển trụ sở vào năm tới.',
        ),
      ],
      availablePos: ['Động từ'],
      source: 'wiktionary',
    ),
  };

  @override
  bool get isOpen => _open;

  @override
  Future<void> open(String dbPath) async => _open = true;

  @override
  Future<void> close() async => _open = false;

  @override
  Future<List<DictionarySearchHit>> search(
    String query, {
    DictionaryDirection direction = DictionaryDirection.auto,
    int limit = 20,
  }) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _entries.values
        .where((e) => e.word.startsWith(q))
        .take(limit)
        .map(
          (e) => DictionarySearchHit(
            word: e.word,
            phonetic: e.phonetic,
            partOfSpeech: e.partOfSpeech,
            shortMeaning: e.senses.first.definition,
            matchDirection: DictionaryDirection.enToVi,
          ),
        )
        .toList();
  }

  @override
  Future<DictionaryWordDetail?> lookupExact(String word) async =>
      _entries[word.trim().toLowerCase()];
}

class _TestSentenceTranslator implements OfflineSentenceTranslator {
  _TestSentenceTranslator({this.ready = true});
  bool ready;

  @override
  Future<bool> isReady() async => ready;

  @override
  Future<bool> ensureModelsDownloaded({bool requireWifi = false}) async {
    ready = true;
    return true;
  }

  @override
  Future<void> deleteModels() async => ready = false;

  @override
  Future<SentenceTranslationResult> translate(
    String text, {
    DictionaryDirection direction = DictionaryDirection.auto,
  }) async {
    final resolved = detectSentenceDirection(text, requested: direction);
    final translated = resolved == DictionaryDirection.viToEn
        ? 'I would like to check in to my reserved room.'
        : 'Chào mừng đến với quầy lưu trú của chúng tôi.';
    return SentenceTranslationResult(
      sourceText: text.trim(),
      translatedText: translated,
      resolvedDirection: resolved,
    );
  }

  @override
  Future<void> dispose() async {}
}

class _SpyTutorRepository implements AiTutorSyncAndStreamRepository {
  int sendCount = 0;
  String? lastQuickAction;
  List<String>? lastRecentLookupWords;
  Object? nextError;
  TutorChatResult nextResult = const TutorChatResult(
    status: 'ok',
    replyVi: 'Phân tích chuyên sâu từ AI.',
    remainingDailyQuota: 29,
  );

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      const TutorSuggestionsResult(
        currentCefr: 'B1',
        remainingDailyQuota: 30,
        dailyLimit: 30,
        suggestions: [],
      );

  @override
  Stream<TutorStreamEvent> streamMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  }) async* {
    sendCount++;
    lastQuickAction = quickAction;
    lastRecentLookupWords = recentLookupWords;
    if (nextError != null) throw nextError!;
    yield TutorStreamEvent.delta(nextResult.replyVi);
    yield TutorStreamEvent.finalPayload(nextResult);
  }

  @override
  Future<TutorChatResult> sendMessageWithOptions({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  }) async {
    sendCount++;
    lastQuickAction = quickAction;
    lastRecentLookupWords = recentLookupWords;
    if (nextError != null) throw nextError!;
    return nextResult;
  }

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async => nextResult;

  @override
  Future<List<TutorChatSession>> fetchRemoteSessions() async => const [];

  @override
  Future<List<TutorChatSession>> syncRemoteSessions(
    List<TutorChatSession> sessions,
  ) async => sessions;

  @override
  Future<void> deleteRemoteSession(String sessionId) async {}

  @override
  Future<void> clearRemoteSessions() async {}

  @override
  Future<List<TutorBookmarkItem>> fetchRemoteBookmarks() async => const [];

  @override
  Future<TutorBookmarkItem> upsertRemoteBookmark({
    required String messageKey,
    required String sessionTitle,
    required String noteText,
    String? cardType,
    Json? cardSnapshot,
  }) async => TutorBookmarkItem(
    id: 'bm-1',
    messageKey: messageKey,
    sessionTitle: sessionTitle,
    noteText: noteText,
    createdAtUtc: DateTime.utc(2026, 12, 7),
  );

  @override
  Future<void> deleteRemoteBookmark(String keyOrId) async {}

  @override
  Future<TutorWeeklyDigestCard> fetchWeeklyDigest() async =>
      const TutorWeeklyDigestCard(
        weekKey: '2026-W49',
        currentCefr: 'B1',
        targetCefr: 'B2',
        totalMinutes: 0,
        completedLessons: 0,
        rememberedWords: 0,
        summaryVi: '',
        focusNextWeekVi: '',
        isNew: false,
      );

  @override
  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => const {'overall': 90};
}

Future<OfflineDictionaryController> _readyDictionary(Directory dir) async {
  final ctrl = OfflineDictionaryController(
    engine: _TestDictionaryEngine(),
    sentenceTranslator: _TestSentenceTranslator(ready: true),
    storageDirProvider: () async => dir,
    manifestFetcher: () async => const DictionaryPackManifest(
      version: 'v1',
      schemaVersion: 1,
      filename: 'dictionary-en-vi-v1.db.gz',
      downloadUrl: '/media/dictionary/packs/dictionary-en-vi-v1.db.gz',
      compressedBytes: 1024,
      uncompressedBytes: 2048,
      sha256: 'a',
      wordCount: 2,
      meaningCount: 2,
      aliasCount: 0,
      builtAt: '2026-12-07',
    ),
    downloader: (url, savePath, {required cancelToken, required onProgress}) async {
      File(savePath).writeAsBytesSync(const [1, 2, 3]);
      onProgress(3, 3);
    },
    extractor: ({required partPath, required expectedSha256, required tmpDbPath}) async {
      File(tmpDbPath).writeAsBytesSync(const [1, 2, 3, 4]);
      return 2;
    },
  );
  await ctrl.initialize();
  final installed = await ctrl.downloadAndInstallPack();
  expect(installed, isTrue);
  await ctrl.ensureSentenceModelReady();
  return ctrl;
}

void main() {
  late Directory tempDir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('ai_tutor_dict_int_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test(
    'Offline-first single-word lookup saves quota, IPA grounding enriches AI deck, and fallback handles 429/offline',
    () async {
      final dict = await _readyDictionary(tempDir);
      final repo = _SpyTutorRepository();
      final tutor = AiTutorController(
        repository: repo,
        accountId: 'acc-int',
        isCurrent: () => true,
        offlineDictionary: dict,
      );
      await tutor.initialize();

      // 1. Offline-first single-word lookup in VOCAB_EXPLAIN flow (0 API calls, 0 quota)
      tutor.startVocabExplainFlow();
      await tutor.sendMessage('accommodation');
      expect(repo.sendCount, 0);
      expect(tutor.remainingDailyQuota, 30);
      final offlineMsg = tutor.messages.last;
      expect(offlineMsg.isOfflineAnswer, isTrue);
      expect(offlineMsg.deepAiFollowUpWord, 'accommodation');
      expect(offlineMsg.vocabCard?.phonetic, '/əˌkɒm.əˈdeɪ.ʃən/');

      // 2. Escalating to deep AI explain bypasses offline-first via forceAi=true
      await tutor.requestDeepWordExplain('accommodation');
      expect(repo.sendCount, 1);
      expect(repo.lastQuickAction, 'VOCAB_EXPLAIN');
      expect(tutor.remainingDailyQuota, 29);

      // 3. IPA & POS grounding on AI DeckDraftCard without polluting recentWords
      await dict.clearHistory();
      repo.nextResult = const TutorChatResult(
        status: 'ok',
        replyVi: 'Đã tạo bộ từ du lịch.',
        remainingDailyQuota: 28,
        deckDraftCard: TutorDeckDraftCard(
          deckName: 'Du lịch',
          cefr: 'B1',
          words: [
            TutorVocabCard(
              word: 'relocate',
              phonetic: '',
              partOfSpeech: '',
              cefr: 'B1',
              meaningVi: 'chuyển địa điểm',
              exampleEn: 'We will relocate soon.',
              exampleVi: 'Chúng tôi sẽ sớm chuyển đi.',
            ),
          ],
        ),
      );
      await tutor.sendMessage('Tạo bộ từ du lịch', quickAction: 'DECK_GENERATE');
      final enrichedWord = tutor.messages.last.deckDraftCard!.words.single;
      expect(enrichedWord.phonetic, '/ˌriː.ləʊˈkeɪt/');
      expect(enrichedWord.partOfSpeech, 'Động từ');
      expect(dict.recentWords, isEmpty);

      // 4. Dynamic recentWords chip + forwarding recentLookupWords in payload
      await dict.lookupWord('accommodation');
      await dict.lookupWord('relocate');
      expect(tutor.effectiveSuggestions.first.id, 'recent_lookup_drill');
      expect(tutor.effectiveSuggestions.first.label, 'Ôn 2 từ vừa tra');

      repo.nextResult = const TutorChatResult(
        status: 'ok',
        replyVi: 'Truyện ôn từ vừa tra.',
        remainingDailyQuota: 27,
      );
      await tutor.sendMessage(
        tutor.effectiveSuggestions.first.prompt,
        quickAction: tutor.effectiveSuggestions.first.quickAction,
      );
      expect(repo.lastRecentLookupWords, ['relocate', 'accommodation']);

      // 5. Fallback on 429 quota exceeded (word -> SQLite) and network failure (sentence -> ML Kit)
      repo.nextError = const ApiFailure('Hết lượt hôm nay', status: 429);
      await tutor.sendMessage('relocate');
      expect(tutor.errorMessage, isNull);
      expect(tutor.messages.last.isOfflineAnswer, isTrue);
      expect(tutor.messages.last.vocabCard?.word, 'relocate');

      repo.nextError = Exception('SocketException: offline');
      await tutor.sendMessage('Hôm nay tôi muốn nhận phòng đã đặt trước.');
      expect(tutor.errorMessage, isNull);
      expect(tutor.messages.last.isOfflineAnswer, isTrue);
      expect(
        tutor.messages.last.text,
        contains('I would like to check in to my reserved room.'),
      );

      tutor.dispose();
      dict.dispose();
    },
  );

  testWidgets(
    'Dictionary sheet returns DictionaryAiHandoff for sentence upgrade & word detail when canAskAi is true',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dict = (await tester.runAsync(() => _readyDictionary(tempDir)))!;
      DictionaryAiHandoff? capturedHandoff;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      capturedHandoff = await showOfflineDictionarySheet(
                        context: context,
                        controller: dict,
                        canAskAi: true,
                      );
                    },
                    child: const Text('OpenDictAi'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      capturedHandoff = await showOfflineDictionarySheet(
                        context: context,
                        controller: dict,
                        canAskAi: false,
                      );
                    },
                    child: const Text('OpenDictGuest'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Sentence translation handoff
      await tester.tap(find.text('OpenDictAi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dictModeTranslateTab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('offlineDictionarySentenceField')),
        'Tôi muốn nhận phòng đã đặt trước.',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('offlineDictionaryTranslateButton')));
      await tester.pumpAndSettle();

      final upgradeBtn = find.byKey(const Key('dictionaryAskAiUpgradeButton'));
      expect(upgradeBtn, findsOneWidget);
      await tester.ensureVisible(upgradeBtn);
      await tester.pumpAndSettle();
      await tester.tap(upgradeBtn);
      await tester.pumpAndSettle();

      expect(capturedHandoff?.kind, DictionaryAiHandoffKind.upgradeTranslation);
      expect(
        capturedHandoff?.sourceText,
        'Tôi muốn nhận phòng đã đặt trước.',
      );

      // Word detail handoff
      capturedHandoff = null;
      await tester.tap(find.text('OpenDictAi'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'accommodation');
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('accommodation').last);
      await tester.pumpAndSettle();

      final askWordBtn = find.byKey(const Key('dictionaryAskAiWordButton'));
      expect(askWordBtn, findsOneWidget);
      await tester.ensureVisible(askWordBtn);
      await tester.pumpAndSettle();
      await tester.tap(askWordBtn);
      await tester.pumpAndSettle();

      expect(capturedHandoff?.kind, DictionaryAiHandoffKind.explainWord);
      expect(capturedHandoff?.sourceText, 'accommodation');

      // Guest mode hides AI buttons
      await tester.tap(find.text('OpenDictGuest'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'accommodation');
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('accommodation').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dictionaryAskAiWordButton')), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      dict.dispose();
    },
  );

  testWidgets(
    'AiTutorSheet renders FTS5 autocomplete, Roleplay Vietnamese draft translator, inline offline translation, and keyword chips',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dict = (await tester.runAsync(() => _readyDictionary(tempDir)))!;
      final repo = _SpyTutorRepository();
      final tutor = AiTutorController(
        repository: repo,
        accountId: 'acc-sheet',
        isCurrent: () => true,
        offlineDictionary: dict,
      );
      await tester.runAsync(() => tutor.initialize());

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: tutor,
                  vocabularyController: null,
                  offlineDictionary: dict,
                ),
                child: const Text('OpenTutor'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OpenTutor'));
      await tester.pumpAndSettle();

      // 1. Vocab autocomplete strip + instant 0-quota lookup
      tutor.startVocabExplainFlow();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'acc');
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      final hitChip = find.byKey(const ValueKey('aiTutorAutocompleteHit_accommodation'));
      expect(hitChip, findsOneWidget);
      await tester.tap(hitChip);
      await tester.pumpAndSettle();

      expect(repo.sendCount, 0);
      expect(find.text('Từ điển ngoại tuyến · 0 lượt AI'), findsOneWidget);

      // 2. Roleplay card with empty aiReplyVi -> inline offline translation + keyword chip + draft VI->EN helper
      repo.nextResult = const TutorChatResult(
        status: 'ok',
        replyVi: 'Mời bạn đáp lại lễ tân nhé!',
        remainingDailyQuota: 29,
        roleplayCard: TutorRoleplayCard(
          scenarioId: 'HOTEL_CHECKIN',
          scenarioTitle: 'Nhận phòng khách sạn',
          learnerRole: 'Khách',
          aiRole: 'Lễ tân',
          aiReplyEn: 'Welcome to our accommodation desk.',
          aiReplyVi: '',
          suggestedRepliesEn: ['I have a reservation.'],
        ),
      );
      await tutor.selectRoleplayScenario('HOTEL_CHECKIN', 'Nhận phòng khách sạn');
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('aiTutorMessagesView')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();

      final inlineBtn = find.byKey(const Key('aiTutorInlineOfflineTranslateBtn'));
      expect(inlineBtn, findsOneWidget);
      await tester.ensureVisible(inlineBtn);
      await tester.pumpAndSettle();
      await tester.tap(inlineBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Chào mừng đến với quầy lưu trú của chúng tôi.'),
        findsOneWidget,
      );

      expect(
        find.byKey(const ValueKey('aiTutorKeywordChip_accommodation')),
        findsOneWidget,
      );

      // Typing unaccented Vietnamese in Roleplay triggers 0-quota draft translate bar
      await tester.enterText(
        find.byType(TextField).last,
        'toi muon nhan phong da dat truoc',
      );
      await tester.pumpAndSettle();

      final draftBtn = find.byKey(const Key('aiTutorRoleplayDraftTranslateButton'));
      expect(draftBtn, findsOneWidget);
      await tester.tap(draftBtn);
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField).last);
      expect(field.controller?.text, 'I would like to check in to my reserved room.');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      tutor.dispose();
      dict.dispose();
    },
  );
}
