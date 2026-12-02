import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_floating_bubble.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_read_aloud_page.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAiTutorRepository implements AiTutorRepository {
  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      const TutorSuggestionsResult(
        currentCefr: 'A2',
        remainingDailyQuota: 19,
        dailyLimit: 20,
        suggestions: [
          TutorSuggestion(
            id: 'review_yesterday',
            label: 'Ôn bài hôm qua',
            prompt: 'Kiểm tra bài hôm qua',
            quickAction: 'REVIEW_YESTERDAY',
          ),
          TutorSuggestion(
            id: 'lesson_recommend',
            label: 'Hôm nay nên học gì?',
            prompt: 'Hôm nay học gì?',
            quickAction: 'LESSON_RECOMMEND',
          ),
          TutorSuggestion(
            id: 'vocab_explain',
            label: 'Giải thích từ vựng',
            prompt: 'Giải thích từ vựng',
            quickAction: 'VOCAB_EXPLAIN',
          ),
          TutorSuggestion(
            id: 'practice_prompt',
            label: 'Tạo đề Viết / Nói',
            prompt: 'Tạo đề luyện Viết hoặc Nói',
            quickAction: 'PRACTICE_PROMPT',
          ),
        ],
      );

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async {
    if (quickAction == 'PRACTICE_PROMPT') {
      return const TutorChatResult(
        status: 'ok',
        replyVi: 'Đây là đề luyện viết dành riêng cho bạn!',
        remainingDailyQuota: 18,
        practicePromptCard: TutorPracticePromptCard(
          skill: 'WRITING',
          cefr: 'A2',
          title: 'Weekend Hobby',
          promptEn: 'Write a short paragraph about your favorite weekend hobby.',
          hintsVi: ['Nêu tên sở thích', 'Nói lý do bạn thích'],
          suggestedWords: ['relax', 'weekend', 'enjoy'],
        ),
      );
    }
    return const TutorChatResult(
      status: 'ok',
      replyVi: 'Cùng ôn lại từ vựng và làm quiz nhanh nhé!',
      remainingDailyQuota: 18,
      vocabCard: TutorVocabCard(
        word: 'resilient',
        phonetic: '/rɪˈzɪliənt/',
        partOfSpeech: 'adj',
        cefr: 'B1',
        meaningVi: 'kiên cường',
        exampleEn: 'She is resilient.',
        exampleVi: 'Cô ấy rất kiên cường.',
      ),
      miniQuiz: TutorMiniQuiz(
        topic: 'Vocabulary',
        question: 'What does resilient mean?',
        options: ['kiên cường', 'buồn bã', 'chậm chạp', 'nhút nhát'],
        correctIndex: 0,
        explanationVi: 'Resilient nghĩa là kiên cường, mau phục hồi.',
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => {
    'overall': 88,
    'accuracy': 90,
    'fluency': 86,
    'completeness': 92,
  };
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AiTutorFloatingBubble snaps to left/right edge with safe margin', (
    tester,
  ) async {
    final controller = AiTutorController(
      repository: _FakeAiTutorRepository(),
      accountId: 'acc-1',
      isCurrent: () => true,
    );
    await controller.initialize();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 800,
            child: Stack(
              children: [
                AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) => AiTutorFloatingBubble(
                    controller: controller,
                    onTap: () {},
                    onHideWithFeedback: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bubbleFinder = find.byKey(const Key('aiTutorBubble'));
    expect(bubbleFinder, findsOneWidget);

    final initialRect = tester.getRect(bubbleFinder);
    expect(initialRect.right, lessThanOrEqualTo(400 - 16));

    // Drag to left side
    await tester.drag(bubbleFinder, const Offset(-300, 0));
    await tester.pumpAndSettle();

    expect(controller.isDockedRight, isFalse);
    final snappedLeftRect = tester.getRect(bubbleFinder);
    expect(snappedLeftRect.left, greaterThanOrEqualTo(16));
  });

  testWidgets('showAiTutorSheet sends message and grades Mini-Quiz interactively', (
    tester,
  ) async {
    final controller = AiTutorController(
      repository: _FakeAiTutorRepository(),
      accountId: 'acc-1',
      isCurrent: () => true,
    );
    await controller.initialize();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                  onOpenLesson: (_) {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Trợ lý Học tập AI'), findsOneWidget);
    await tester.tap(find.text('Ôn bài hôm qua').first);
    await tester.pumpAndSettle();

    expect(find.text('resilient'), findsOneWidget);
    expect(find.text('What does resilient mean?'), findsOneWidget);

    await tester.tap(find.text('kiên cường').last);
    await tester.pumpAndSettle();

    expect(find.text('Chính xác!'), findsOneWidget);
    expect(
      find.text('Resilient nghĩa là kiên cường, mau phục hồi.'),
      findsOneWidget,
    );
  });

  testWidgets('2-step guided flow creates Writing practice prompt card', (
    tester,
  ) async {
    final controller = AiTutorController(
      repository: _FakeAiTutorRepository(),
      accountId: 'acc-2',
      isCurrent: () => true,
    );
    await controller.initialize();

    TutorPracticePromptCard? launchedCard;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                  onOpenLesson: (_) {},
                  onOpenPracticePrompt: (card) => launchedCard = card,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final practiceChip = find.text('Tạo đề Viết / Nói').last;
    await tester.ensureVisible(practiceChip);
    await tester.pumpAndSettle();
    await tester.tap(practiceChip);
    await tester.pumpAndSettle();
    expect(find.text('Luyện Viết'), findsOneWidget);
    expect(find.text('Nói: Đọc đoạn văn'), findsOneWidget);
    expect(find.text('Nói: Hội thoại AI'), findsOneWidget);

    await tester.tap(find.text('Luyện Viết').last);
    await tester.pumpAndSettle();
    expect(find.text('Chủ đề ngẫu nhiên'), findsOneWidget);

    await tester.tap(find.text('Chủ đề ngẫu nhiên').last);
    await tester.pumpAndSettle();

    expect(find.text('Weekend Hobby'), findsOneWidget);
    await tester.tap(find.text('Luyện ngay'));
    await tester.pumpAndSettle();

    expect(launchedCard?.title, 'Weekend Hobby');
    expect(launchedCard?.skill, 'WRITING');

    controller.recordEvaluationSummary(
      const TutorEvaluationSummaryCard(
        skill: 'WRITING',
        title: 'Weekend Hobby',
        scoreLabel: 'Đạt mức A2',
        summaryVi: 'Bài viết mạch lạc, đúng yêu cầu đề bài.',
        highlights: ['Chú ý chia thì quá khứ đơn'],
        followUpPrompt: 'Giải thích thêm lỗi thì quá khứ đơn',
      ),
    );
    expect(controller.messages.last.evaluationCard?.scoreLabel, 'Đạt mức A2');
  });

  testWidgets('Vocab and Lesson chips ask user before calling AI', (
    tester,
  ) async {
    final controller = AiTutorController(
      repository: _FakeAiTutorRepository(),
      accountId: 'acc-3',
      isCurrent: () => true,
    );
    await controller.initialize();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: controller,
                  vocabularyController: null,
                  onOpenLesson: (_) {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final vocabChip = find.text('Giải thích từ vựng').last;
    await tester.ensureVisible(vocabChip);
    await tester.pumpAndSettle();
    await tester.tap(vocabChip);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Bạn muốn mình giải thích từ tiếng Anh nào? Hãy gõ từ đó vào ô chat nhé.',
      ),
      findsOneWidget,
    );
    expect(controller.pendingVocabExplain, isTrue);

    final lessonChip = find.text('Hôm nay nên học gì?').first;
    await tester.ensureVisible(lessonChip);
    await tester.pumpAndSettle();
    await tester.tap(lessonChip);
    await tester.pumpAndSettle();
    expect(find.text('Ngữ pháp'), findsOneWidget);
    expect(find.text('Đọc hiểu'), findsOneWidget);
    expect(find.text('Nghe hiểu'), findsOneWidget);
    expect(find.text('AI tự chọn'), findsOneWidget);
  });

  testWidgets('AiTutorReadAloudPage handles denied mic permission and scores recording', (
    tester,
  ) async {
    final controller = AiTutorController(
      repository: _FakeAiTutorRepository(),
      accountId: 'acc-4',
      isCurrent: () => true,
    );
    await controller.initialize();
    final fakeRecorder = _FakeSpeakingRecorder(granted: false);

    const card = TutorPracticePromptCard(
      skill: 'SPEAKING_READ_ALOUD',
      cefr: 'A2',
      title: 'Morning Coffee',
      promptEn: 'I drink a warm cup of coffee every morning.',
      hintsVi: ['Nhấn trọng âm từ coffee'],
      suggestedWords: ['morning', 'coffee'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AiTutorReadAloudPage(
          card: card,
          controller: controller,
          accountId: 'acc-4',
          recorder: fakeRecorder,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu ghi âm'));
    await tester.pumpAndSettle();
    expect(
      find.text('Vui lòng cấp quyền micro để ghi âm luyện nói.'),
      findsOneWidget,
    );

    fakeRecorder.granted = true;
    await tester.tap(find.text('Bắt đầu ghi âm'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Luyện nói · A2'), findsOneWidget);
    expect(find.text('Đang ghi âm...'), findsOneWidget);
    expect(find.text('Dừng & Chấm điểm'), findsOneWidget);

    await tester.tap(find.text('Dừng & Chấm điểm'));
    await tester.pumpAndSettle();
    expect(find.text('Kết quả phát âm: 88/100'), findsOneWidget);
    expect(controller.messages.last.evaluationCard?.scoreLabel, '88/100');
  });

  test(
    'AiTutorController caps local history at 10 sessions, isolates by accountId, and migrates legacy history',
    () async {
      // 1. Legacy migration
      final legacyPayload = jsonEncode([
        const TutorMessage(
          id: 'u_legacy',
          isUser: true,
          text: 'Tin nhắn cũ cần giữ lại',
        ).toJson(),
      ]);
      SharedPreferences.setMockInitialValues({
        'ai_tutor.history.acc-legacy': legacyPayload,
      });

      var tick = DateTime.utc(2026, 12, 1, 1, 0, 0);
      DateTime nextNow() {
        tick = tick.add(const Duration(minutes: 1));
        return tick;
      }

      final migratedCtrl = AiTutorController(
        repository: _FakeAiTutorRepository(),
        accountId: 'acc-legacy',
        isCurrent: () => true,
        nowProvider: nextNow,
      );
      await migratedCtrl.initialize();
      expect(migratedCtrl.sessions.length, 1);
      expect(migratedCtrl.sessions.first.title, 'Tin nhắn cũ cần giữ lại');
      expect(migratedCtrl.messages.length, 1);

      final prefsAfterMigration = await SharedPreferences.getInstance();
      expect(prefsAfterMigration.getString('ai_tutor.history.acc-legacy'), isNull);

      // 2. Cap at 10 sessions (LRU/FIFO eviction of oldest updatedAtUtc)
      final ctrlA = AiTutorController(
        repository: _FakeAiTutorRepository(),
        accountId: 'acc-history-a',
        isCurrent: () => true,
        nowProvider: nextNow,
      );
      await ctrlA.initialize();

      // Starting a new chat without sending does not create an empty session
      ctrlA.startNewChat();
      expect(ctrlA.sessions, isEmpty);

      for (var i = 1; i <= 12; i++) {
        ctrlA.startNewChat();
        await ctrlA.sendMessage('Chủ đề số $i');
      }

      expect(ctrlA.sessions.length, AiTutorController.maxStoredSessions);
      expect(ctrlA.sessions.first.title, 'Chủ đề số 12');
      expect(ctrlA.sessions.last.title, 'Chủ đề số 3');
      expect(
        ctrlA.sessions.any((s) => s.title == 'Chủ đề số 1'),
        isFalse,
      );
      expect(
        ctrlA.sessions.any((s) => s.title == 'Chủ đề số 2'),
        isFalse,
      );

      // 3. Reloading same account restores active session; another account is isolated
      final ctrlAReloaded = AiTutorController(
        repository: _FakeAiTutorRepository(),
        accountId: 'acc-history-a',
        isCurrent: () => true,
        nowProvider: nextNow,
      );
      await ctrlAReloaded.initialize();
      expect(ctrlAReloaded.sessions.length, 10);
      expect(ctrlAReloaded.activeSessionId, ctrlA.activeSessionId);
      expect(ctrlAReloaded.messages.first.text, 'Chủ đề số 12');

      final ctrlB = AiTutorController(
        repository: _FakeAiTutorRepository(),
        accountId: 'acc-history-b',
        isCurrent: () => true,
        nowProvider: nextNow,
      );
      await ctrlB.initialize();
      expect(ctrlB.sessions, isEmpty);
      expect(ctrlB.messages, isEmpty);

      // 4. Deleting active session resets to empty draft; clearing removes all
      final activeId = ctrlAReloaded.activeSessionId!;
      await ctrlAReloaded.deleteSession(activeId);
      expect(ctrlAReloaded.sessions.length, 9);
      expect(ctrlAReloaded.activeSessionId, isNull);
      expect(ctrlAReloaded.messages, isEmpty);

      await ctrlAReloaded.clearAllSessions();
      expect(ctrlAReloaded.sessions, isEmpty);
      expect(ctrlAReloaded.messages, isEmpty);
    },
  );

  testWidgets(
    'Chatbox header shows History icon, switches sessions, creates new chat, and deletes history with confirmation',
    (tester) async {
      final controller = AiTutorController(
        repository: _FakeAiTutorRepository(),
        accountId: 'acc-ui-history',
        isCurrent: () => true,
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showAiTutorSheet(
                    context: context,
                    controller: controller,
                    vocabularyController: null,
                    onOpenLesson: (_) {},
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Header has History icon instead of Delete icon
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

      // Send first message in session 1
      await tester.enterText(find.byType(TextField), 'Hỏi về thì hiện tại đơn');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(controller.sessions.length, 1);

      // Open history view
      await tester.tap(find.byIcon(Icons.history_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử hội thoại'), findsOneWidget);
      expect(find.text('1/10 đoạn chat trên thiết bị'), findsOneWidget);
      expect(find.text('Hỏi về thì hiện tại đơn'), findsOneWidget);
      expect(find.text('Đang mở'), findsOneWidget);

      // Create a new chat from history view
      await tester.tap(find.text('Đoạn chat mới'));
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý Học tập AI'), findsOneWidget);
      expect(controller.messages, isEmpty);

      // Send message in session 2
      await tester.enterText(find.byType(TextField), 'Giải thích từ resilient');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(controller.sessions.length, 2);

      // Open history and switch back to session 1
      await tester.tap(find.byIcon(Icons.history_rounded));
      await tester.pumpAndSettle();
      expect(find.text('2/10 đoạn chat trên thiết bị'), findsOneWidget);
      await tester.tap(find.text('Hỏi về thì hiện tại đơn'));
      await tester.pumpAndSettle();
      expect(controller.messages.first.text, 'Hỏi về thì hiện tại đơn');
      expect(find.text('Trợ lý Học tập AI'), findsOneWidget);

      // Open history and delete one session with confirmation
      await tester.tap(find.byIcon(Icons.history_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Xóa đoạn chat?'), findsOneWidget);
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();
      expect(controller.sessions.length, 1);

      // Clear all remaining sessions with confirmation
      await tester.tap(find.text('Xóa tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('Xóa toàn bộ lịch sử?'), findsOneWidget);
      await tester.tap(find.text('Xóa tất cả').last);
      await tester.pumpAndSettle();
      expect(controller.sessions, isEmpty);
      expect(find.text('Chưa có lịch sử hội thoại'), findsOneWidget);
    },
  );
}

class _FakeSpeakingRecorder implements SpeakingRecorder {
  _FakeSpeakingRecorder({required this.granted});
  bool granted;

  @override
  Stream<double> get amplitudes => const Stream<double>.empty();

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<void> start() async {}

  @override
  Future<String?> stop() async => '/tmp/fake_recording.wav';

  @override
  Future<void> clear() async {}

  @override
  Future<void> dispose() async {}
}
