import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSyncStreamTutorRepository implements AiTutorSyncAndStreamRepository {
  final List<TutorBookmarkItem> remoteBookmarks = [];
  List<TutorChatSession> remoteSessions = [];
  StreamController<TutorStreamEvent>? activeStream;
  TutorChatResult nextResult = const TutorChatResult(
    status: 'ok',
    replyVi: 'Đã tạo xong!',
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
  }) {
    if (activeStream != null) {
      return activeStream!.stream;
    }
    return Stream<TutorStreamEvent>.fromIterable([
      TutorStreamEvent.delta(nextResult.replyVi),
      TutorStreamEvent.finalPayload(nextResult),
    ]);
  }

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async => nextResult;

  @override
  Future<TutorChatResult> sendMessageWithOptions({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  }) async => nextResult;

  @override
  Future<List<TutorChatSession>> fetchRemoteSessions() async => remoteSessions;

  @override
  Future<List<TutorChatSession>> syncRemoteSessions(
    List<TutorChatSession> sessions,
  ) async {
    remoteSessions = List<TutorChatSession>.from(sessions);
    return remoteSessions;
  }

  @override
  Future<void> deleteRemoteSession(String sessionId) async {
    remoteSessions = remoteSessions.where((s) => s.id != sessionId).toList();
  }

  @override
  Future<void> clearRemoteSessions() async {
    remoteSessions = [];
  }

  @override
  Future<List<TutorBookmarkItem>> fetchRemoteBookmarks() async =>
      remoteBookmarks;

  @override
  Future<TutorBookmarkItem> upsertRemoteBookmark({
    required String messageKey,
    required String sessionTitle,
    required String noteText,
    String? cardType,
    Json? cardSnapshot,
  }) async {
    final item = TutorBookmarkItem(
      id: 'bm-$messageKey',
      messageKey: messageKey,
      sessionTitle: sessionTitle,
      noteText: noteText,
      cardType: cardType,
      cardSnapshot: cardSnapshot,
      createdAtUtc: DateTime.utc(2026, 12, 7, 14),
    );
    remoteBookmarks.removeWhere((b) => b.messageKey == messageKey);
    remoteBookmarks.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteRemoteBookmark(String keyOrId) async {
    remoteBookmarks.removeWhere(
      (b) => b.messageKey == keyOrId || b.id == keyOrId,
    );
  }

  @override
  Future<TutorWeeklyDigestCard> fetchWeeklyDigest() async =>
      const TutorWeeklyDigestCard(
        weekKey: '2026-W50',
        totalMinutes: 35,
        completedLessons: 5,
        rememberedWords: 22,
        currentCefr: 'B1',
        targetCefr: 'B2',
        summaryVi: 'Tuần qua bạn học rất đều đặn 35 phút.',
        focusNextWeekVi: 'Ưu tiên thêm bài Nghe B1.',
        isNew: true,
      );

  @override
  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => {'overall': 90};
}

class _FakeBatchVocabRepository implements VocabularyRepository {
  final List<String> createdDecks = [];
  final List<List<Json>> batchSavedWords = [];

  @override
  Future<Json> uploadImage(String filePath) =>
      throw UnsupportedError('Unused');

  @override
  Future<Json> request(String method, String path, {Json? body}) async {
    final uri = Uri.parse(path);
    if (method == 'GET' && uri.path == '/vocabulary/decks') {
      return {'items': <Json>[], 'nextCursor': null};
    }
    if (method == 'GET' && uri.path == '/vocabulary/summary') {
      return {
        'totals': {'totalWords': 0, 'rememberedWords': 0, 'needsReviewWords': 0},
        'decks': <Json>[],
      };
    }
    if (method == 'POST' && uri.path == '/vocabulary/decks') {
      final name = (body?['name'] ?? '').toString();
      createdDecks.add(name);
      return {
        'id': 'deck-batch-1',
        'deck': {'id': 'deck-batch-1', 'name': name, 'version': 1},
        'receipt': {'commandId': body?['commandId']},
      };
    }
    if (method == 'POST' &&
        uri.path == '/vocabulary/decks/deck-batch-1/words/batch') {
      final raw = body?['words'] as List? ?? const [];
      batchSavedWords.add(
        raw.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
      return {
        'createdCount': raw.length,
        'receipt': {'commandId': body?['commandId']},
      };
    }
    return {};
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'SSE streaming updates reply live, supports permanent Sổ tay ghim bookmarks, and 1-tap Deck & Schedule Action Cards',
    (tester) async {
      final repo = _FakeSyncStreamTutorRepository();
      final streamCtrl = StreamController<TutorStreamEvent>();
      repo.activeStream = streamCtrl;

      final vocabRepo = _FakeBatchVocabRepository();
      final vocabCtrl = VocabularyController(
        repository: vocabRepo,
        accountId: 'acc-v2',
        isCurrent: () => true,
      );
      final tutorCtrl = AiTutorController(
        repository: repo,
        accountId: 'acc-v2',
        isCurrent: () => true,
      );
      await tutorCtrl.initialize();

      TutorScheduleActionCard? appliedSchedule;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: tutorCtrl,
                  vocabularyController: vocabCtrl,
                  onApplyScheduleAction: (card) async {
                    appliedSchedule = card;
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.textContaining('30/30 lượt hôm nay'), findsOneWidget);

      // 1. Send message and emit incremental SSE delta chunks
      await tester.enterText(
        find.byType(TextField).last,
        'Tạo bộ từ công sở và đổi lịch học',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();

      streamCtrl.add(const TutorStreamEvent.delta('Mình đã chuẩn bị '));
      await tester.pump();
      expect(find.textContaining('Mình đã chuẩn bị'), findsOneWidget);

      streamCtrl.add(const TutorStreamEvent.delta('bộ từ & lịch học mới!'));
      await tester.pump();
      expect(
        find.textContaining('Mình đã chuẩn bị bộ từ & lịch học mới!'),
        findsOneWidget,
      );

      streamCtrl.add(
        const TutorStreamEvent.finalPayload(
          TutorChatResult(
            status: 'ok',
            replyVi: 'Mình đã chuẩn bị bộ từ & lịch học mới!',
            remainingDailyQuota: 29,
            deckDraftCard: TutorDeckDraftCard(
              deckName: 'Công sở B1',
              cefr: 'B1',
              words: [
                TutorVocabCard(
                  word: 'agenda',
                  phonetic: '/əˈdʒendə/',
                  partOfSpeech: 'noun',
                  cefr: 'B1',
                  meaningVi: 'chương trình họp',
                  exampleEn: 'Check the agenda.',
                  exampleVi: 'Kiểm tra chương trình họp.',
                ),
                TutorVocabCard(
                  word: 'colleague',
                  phonetic: '/ˈkɒliːɡ/',
                  partOfSpeech: 'noun',
                  cefr: 'A2',
                  meaningVi: 'đồng nghiệp',
                  exampleEn: 'She is my colleague.',
                  exampleVi: 'Cô ấy là đồng nghiệp của tôi.',
                ),
              ],
            ),
            scheduleActionCard: TutorScheduleActionCard(
              summaryVi: 'Đổi mục tiêu hôm nay thành 15 phút & nhắc 20:30',
              todayGoalMinutes: 15,
              reminderTime: '20:30',
            ),
          ),
        ),
      );
      await streamCtrl.close();
      repo.activeStream = null;
      await tester.pumpAndSettle();

      expect(find.textContaining('29/30 lượt hôm nay'), findsOneWidget);

      // 2. Uncheck 2nd word ('colleague') and save deck in 1 tap
      final secondCheckbox = find.byType(Checkbox).last;
      await tester.ensureVisible(secondCheckbox);
      await tester.pumpAndSettle();
      await tester.tap(secondCheckbox);
      await tester.pumpAndSettle();
      expect(find.text('Lưu 1 từ vào Từ của tôi'), findsOneWidget);

      final saveDeckBtn = find.byKey(const Key('tutorDeckDraftSaveButton'));
      await tester.ensureVisible(saveDeckBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveDeckBtn);
      await tester.pumpAndSettle();

      expect(vocabRepo.createdDecks, ['Công sở B1']);
      expect(vocabRepo.batchSavedWords.single.length, 1);
      expect(vocabRepo.batchSavedWords.single.first['english'], 'agenda');
      expect(find.text('Đã lưu vào bộ: Công sở B1'), findsOneWidget);

      // 3. Apply Schedule Action Card in 1 tap (0 quota consumed)
      final applyBtn = find.byKey(const Key('tutorScheduleApplyButton'));
      await tester.ensureVisible(applyBtn);
      await tester.pumpAndSettle();
      await tester.tap(applyBtn);
      await tester.pumpAndSettle();

      expect(appliedSchedule?.todayGoalMinutes, 15);
      expect(appliedSchedule?.reminderTime, '20:30');
      expect(find.text('Đã áp dụng thay đổi'), findsOneWidget);
      expect(find.textContaining('29/30 lượt hôm nay'), findsOneWidget);

      // 4. Pin message to Sổ tay AI, clear chat history, verify bookmark survives!
      final botMsgId = tutorCtrl.messages.last.id;
      final pinBtn = find.byKey(ValueKey('aiTutorPinBtn_$botMsgId'));
      await tester.ensureVisible(pinBtn);
      await tester.pumpAndSettle();
      await tester.tap(pinBtn);
      await tester.pumpAndSettle();
      expect(tutorCtrl.bookmarks.length, 1);

      await tutorCtrl.clearAllSessions();
      await tester.pumpAndSettle();
      expect(tutorCtrl.sessions, isEmpty);
      expect(tutorCtrl.bookmarks.length, 1);

      await tester.tap(find.byIcon(Icons.history_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('aiTutorHistoryBookmarksTab')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Mình đã chuẩn bị bộ từ & lịch học mới!'),
        findsOneWidget,
      );

      vocabCtrl.dispose();
      tutorCtrl.dispose();
    },
  );

  testWidgets(
    'Cloze Story, Translation Drill, Roleplay Card, and Weekly Digest render and interact cleanly',
    (tester) async {
      final repo = _FakeSyncStreamTutorRepository()
        ..nextResult = const TutorChatResult(
          status: 'ok',
          replyVi: 'Cùng ôn từ qua truyện ngắn và luyện hội thoại nhé!',
          remainingDailyQuota: 28,
          clozeStoryCard: TutorClozeStoryCard(
            title: 'A Trip Abroad',
            cefr: 'A2',
            storyEn: 'We booked comfortable [1] near the station.',
            storyVi: 'Chúng tôi đã đặt chỗ ở thoải mái gần nhà ga.',
            targetWords: ['accommodation'],
            blanks: [
              TutorMiniQuiz(
                topic: 'Travel',
                question: 'Blank 1',
                options: ['accommodation', 'traffic'],
                correctIndex: 0,
                explanationVi: 'Accommodation nghĩa là chỗ lưu trú.',
              ),
            ],
          ),
          translationCard: TutorTranslationCard(
            sourceText: 'Tôi đi làm bằng tàu điện.',
            learnerText: 'I go work by train.',
            naturalEn: 'I commute to work by train.',
            fixesVi: ['Thêm giới từ to trước work hoặc dùng động từ commute.'],
          ),
          roleplayCard: TutorRoleplayCard(
            scenarioTitle: 'Nhận phòng khách sạn',
            learnerRole: 'Khách',
            aiRole: 'Lễ tân',
            aiReplyEn: 'Welcome! May I see your passport?',
            aiReplyVi: 'Chào mừng quý khách! Cho tôi mượn hộ chiếu nhé?',
            suggestedRepliesEn: ['Sure, here it is.'],
          ),
        );

      final tutorCtrl = AiTutorController(
        repository: repo,
        accountId: 'acc-drills',
        isCurrent: () => true,
      );
      await tutorCtrl.initialize();
      await tutorCtrl.checkWeeklyDigestOnLaunch();
      expect(tutorCtrl.messages.single.weeklyDigestCard?.weekKey, '2026-W50');

      tutorCtrl.startNewChat();
      await tutorCtrl.sendMessage('Ôn từ khó nhớ');

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: tutorCtrl,
                  vocabularyController: null,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tutorClozeStoryCard')), findsOneWidget);

      final accOption = find.text('accommodation');
      await tester.ensureVisible(accOption);
      await tester.pumpAndSettle();
      await tester.tap(accOption);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Accommodation nghĩa là chỗ lưu trú.'),
        findsOneWidget,
      );

      await tester.drag(
        find.byKey(const Key('aiTutorMessagesView')),
        const Offset(0, -360),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tutorTranslationCard')), findsOneWidget);
      expect(find.byKey(const Key('tutorRoleplayCard')), findsOneWidget);

      tutorCtrl.dispose();
    },
  );

  test(
    'late remote sync response preserves newly created chat session, active messages, and added/removed bookmarks',
    () async {
      SharedPreferences.setMockInitialValues({});
      final sessionsCompleter = Completer<List<TutorChatSession>>();
      final bookmarksCompleter = Completer<List<TutorBookmarkItem>>();
      final repo = _DelayedSyncTutorRepository(
        sessionsCompleter: sessionsCompleter,
        bookmarksCompleter: bookmarksCompleter,
      );

      final ctrl = AiTutorController(
        repository: repo,
        accountId: 'acc-late-sync',
        isCurrent: () => true,
      );
      addTearDown(ctrl.dispose);

      await ctrl.initialize();

      // Start lazy remote sync (stays in flight while user interacts)
      final syncFuture = ctrl.ensureRemoteSynced();

      // User immediately creates a new conversation and pins a bookmark before sync finishes
      await ctrl.sendMessage('Giải thích thì hiện tại hoàn thành');
      final createdSessionId = ctrl.activeSessionId;
      expect(createdSessionId, isNotNull);
      final aiReply = ctrl.messages.last;
      expect(aiReply.isUser, isFalse);

      await ctrl.toggleBookmark(aiReply);
      expect(ctrl.isBookmarked(aiReply.id), isTrue);

      // User also removes an older bookmark key while sync is still in flight
      await ctrl.removeBookmarkByKey('stale-removed-key');

      // Now stale remote snapshot arrives late (does NOT contain user's new session or bookmark,
      // and still contains the deleted bookmark key)
      final oldTime = DateTime.utc(2026, 12, 1, 8, 0);
      sessionsCompleter.complete([
        TutorChatSession(
          id: 'remote-old-session',
          title: 'Hội thoại cũ từ máy khác',
          createdAtUtc: oldTime,
          updatedAtUtc: oldTime,
          messages: const [
            TutorMessage(id: 'old-u', isUser: true, text: 'Câu hỏi cũ'),
            TutorMessage(id: 'old-a', isUser: false, text: 'Trả lời cũ'),
          ],
        ),
      ]);
      bookmarksCompleter.complete([
        TutorBookmarkItem(
          id: 'bm-remote-kept',
          messageKey: 'remote-kept-key',
          sessionTitle: 'Hội thoại cũ',
          noteText: 'Ghi chú cũ từ server',
          createdAtUtc: oldTime,
        ),
        TutorBookmarkItem(
          id: 'bm-remote-deleted',
          messageKey: 'stale-removed-key',
          sessionTitle: 'Hội thoại cũ',
          noteText: 'Ghi chú đã xóa ở máy này',
          createdAtUtc: oldTime,
        ),
      ]);

      await syncFuture;

      // Active conversation and newly created session MUST remain intact
      expect(ctrl.activeSessionId, createdSessionId);
      expect(
        ctrl.messages.any(
          (m) => m.text.contains('Giải thích thì hiện tại hoàn thành'),
        ),
        isTrue,
      );
      expect(ctrl.sessions.any((s) => s.id == createdSessionId), isTrue);
      expect(ctrl.sessions.any((s) => s.id == 'remote-old-session'), isTrue);

      // Newly pinned bookmark is preserved, remote non-deleted bookmark is merged,
      // and locally deleted bookmark is NOT resurrected
      expect(ctrl.isBookmarked(aiReply.id), isTrue);
      expect(ctrl.isBookmarked('remote-kept-key'), isTrue);
      expect(ctrl.isBookmarked('stale-removed-key'), isFalse);
    },
  );
}

class _DelayedSyncTutorRepository extends _FakeSyncStreamTutorRepository {
  _DelayedSyncTutorRepository({
    required this.sessionsCompleter,
    required this.bookmarksCompleter,
  });

  final Completer<List<TutorChatSession>> sessionsCompleter;
  final Completer<List<TutorBookmarkItem>> bookmarksCompleter;

  @override
  Future<List<TutorChatSession>> fetchRemoteSessions() =>
      sessionsCompleter.future;

  @override
  Future<List<TutorBookmarkItem>> fetchRemoteBookmarks() =>
      bookmarksCompleter.future;
}
