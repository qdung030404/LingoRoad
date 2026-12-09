import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/learning/daily_learning.dart';
import 'package:mobile/features/learning/home_dashboard.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/progress_dashboard.dart';
import 'package:mobile/features/learning/vocabulary_summary.dart';
import 'package:mobile/features/learning/word_library.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_practice_page.dart';
import 'package:mobile/features/level_up/level_up_models.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_pages.dart';
import 'package:mobile/shared/figma_dropdown.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'speaking_workflow_test.dart'
    show FakeRecorder, FakeSpeakingRepository;

class _FakeLearningRepository implements LearningRepository {
  _FakeLearningRepository({this.summaryData = const {}});

  final Json summaryData;

  @override
  Future<Json> catalogue() async => {'items': const <Json>[]};
  @override
  Future<Json> lesson(String lessonId) => throw UnimplementedError();
  @override
  Future<Json> summary() async => summaryData;
  @override
  Future<LearningAttempt> start(String lessonId) => throw UnimplementedError();
  @override
  Future<LearningAttempt> attempt(String id) => throw UnimplementedError();
  @override
  Future<LearningAttempt> progress(String id, Json body) =>
      throw UnimplementedError();
  @override
  Future<LearningAttempt> check(String id, String questionId, Json body) =>
      throw UnimplementedError();
  @override
  Future<LearningAttempt> submit(String id, int version) =>
      throw UnimplementedError();
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> hideHistory(String id) async {}
  @override
  Future<void> hideHistoryBatch(List<String> ids) async {}
  @override
  Future<Json> explainAnswer(String id, String questionId) =>
      throw UnimplementedError();
  @override
  Future<Json> history({String? cursor, String? kind}) async => {
    'items': const <Json>[],
  };
  @override
  String audioUrl(String path) => path;
}

class _FakeDailyRepository implements DailyRepository {
  _FakeDailyRepository({
    this.progressData = const {},
    this.preferencesData = const {},
    this.planData = const {},
  });

  final Json progressData;
  final Json preferencesData;
  final Json planData;

  @override
  Future<Json> ensurePlan() async => {'plan': planData};
  @override
  Future<Json> preferences() async => preferencesData;
  @override
  Future<Json> savePreferences(Json body) async => body;
  @override
  Future<Json> progress() async => progressData;
  @override
  Future<Json> openActivity(String attemptId, String runId) async => {};
  @override
  Future<Json> sendSegments(String sessionId, List<Json> segments) async => {};
}

class _ModeHistorySpeakingRepository extends FakeSpeakingRepository {
  String? lastMode;

  @override
  Future<Json> historyForMode({String? cursor, String? mode}) async {
    lastMode = mode;
    return {
      'items': [
        {
          'id': 'sub-1',
          'status': 'SUCCEEDED',
          'createdAt': '2026-12-08T04:12:00Z',
          'promptSnapshot': {
            'text': 'I am a student from Hanoi',
            'mode': mode ?? 'READ_ALOUD',
          },
          'result': {'pronunciationScore': 95.8},
        },
      ],
      'nextCursor': null,
    };
  }
}

WritingEvaluationResult _sampleWritingEval(double score) =>
    WritingEvaluationResult(
      levelEvaluation: const LevelEvaluation(
        status: LevelEvaluationStatus.exceedsExpectations,
        summaryVi: 'Tốt',
        encouragementVi: 'Tiếp tục phát huy',
      ),
      scores: WritingScores(
        content: score / 2,
        communicativeAchievement: score / 2,
        organisation: score / 2,
        language: score / 2,
      ),
      scaledScore10: score,
      estimatedCefr: 'A1',
      feedback: const [],
      overallCommentVi: 'Rất tốt',
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    '1. SpeakingHistoryPage uses FigmaDropdown with spacing before first card',
    (tester) async {
      final repo = _ModeHistorySpeakingRepository();
      final controller = SpeakingController(
        repository: repo,
        recorder: FakeRecorder('unused'),
        accountId: 'sp-ui',
        isCurrent: () => true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SpeakingHistoryPage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      final dropdown = find.byType(FigmaDropdown);
      final card = find.byKey(const ValueKey('speaking-history-sub-1'));
      expect(dropdown, findsOneWidget);
      expect(card, findsOneWidget);

      final dropdownRect = tester.getRect(dropdown);
      final cardRect = tester.getRect(card);
      expect(cardRect.top - dropdownRect.bottom, greaterThanOrEqualTo(12));

      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luyện đọc').last);
      await tester.pumpAndSettle();

      expect(repo.lastMode, 'READ_ALOUD');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '2. WritingHistoryPage supports multi-select & long-press hide while preserving completed scores and deleting drafts',
    (tester) async {
      final model = PreviewModel();
      await model.ensureRestored();
      final gradedItem = WritingPracticeItem.defaultItems[0];
      final draftItem = WritingPracticeItem.defaultItems[1];

      await model.addSubmission(
        gradedItem.id,
        essay: 'Hello everyone, my name is Hung and I love learning English.',
        evaluation: _sampleWritingEval(9.0),
      );
      await model.saveEvaluation(gradedItem.id, _sampleWritingEval(9.0));
      await model.saveScore(gradedItem.id, 9.0, 0);
      await model.saveItemDraft(draftItem.id, 'Draft text for coffee invite', 1);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: WritingHistoryPage(
              model: model,
              items: WritingPracticeItem.defaultItems,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final gradedCard = find.byKey(
        ValueKey('writing-history-item-${gradedItem.id}'),
      );
      final draftCard = find.byKey(
        ValueKey('writing-history-item-${draftItem.id}'),
      );
      expect(gradedCard, findsOneWidget);
      expect(draftCard, findsOneWidget);

      // Enter selection mode via header trash action (same as Reading/Listening)
      await tester.tap(find.byTooltip('Chọn lượt để xóa'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(ValueKey('writing-history-select-${gradedItem.id}')),
      );
      await tester.tap(
        find.byKey(ValueKey('writing-history-select-${draftItem.id}')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đã chọn 2 lượt'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
      await tester.pumpAndSettle();

      expect(find.text('Xóa 2 lượt khỏi lịch sử?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa 2 lượt'));
      await tester.pumpAndSettle();

      expect(gradedCard, findsNothing);
      expect(draftCard, findsNothing);
      expect(
        find.text('Chưa có lượt luyện viết nào trong lịch sử.'),
        findsOneWidget,
      );

      // Completed progress/score is preserved for ProgressDashboard
      final reconciledAll = reconcileWritingProgress(
        model: model,
        knownItems: WritingPracticeItem.defaultItems,
      );
      expect(reconciledAll.completedTopics.length, 1);
      expect(reconciledAll.completedTopics.first.item.id, gradedItem.id);
      // Draft was deleted cleanly
      expect(model.getDraft(draftItem.id, 1), isEmpty);

      // Submitting again unhides the topic automatically
      await model.addSubmission(
        gradedItem.id,
        essay: 'My second essay submission after hiding from history.',
        evaluation: _sampleWritingEval(9.5),
      );
      await tester.pumpAndSettle();
      expect(gradedCard, findsOneWidget);

      // Long-press quick hide
      await tester.longPress(gradedCard);
      await tester.pumpAndSettle();
      expect(find.text('Xóa 1 lượt khỏi lịch sử?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa 1 lượt'));
      await tester.pumpAndSettle();
      expect(gradedCard, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '3 & 4. Home renders transparent hero stats (no DashboardCard wrapper) and compact VocabularySummary without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final model = PreviewModel();
      final library = WordLibrary();
      final dailyRepo = _FakeDailyRepository(
        progressData: {
          'today': {
            'activeSeconds': 300,
            'dailyGoalMinutes': 15,
            'completedLessonCount': 1,
            'goalMet': false,
          },
          'days': [
            {'date': '2026-12-08', 'activeSeconds': 540},
          ],
          'totals': {'completedLessonCount': 12},
        },
        preferencesData: {
          'dailyGoalMinutes': 5,
          'version': 1,
          'preferredKinds': const ['READING'],
        },
        planData: {'items': const [], 'completedCount': 1, 'totalCount': 4},
      );
      final daily = DailyLearningController(
        repository: dailyRepo,
        accountId: 'home-ui',
        isCurrent: () => true,
      );
      final learning = LearningController(
        repository: _FakeLearningRepository(
          summaryData: {'completedLessonCount': 12},
        ),
        daily: daily,
        accountId: 'home-ui',
      );
      await daily.refresh();
      await learning.refresh();
      addTearDown(() {
        learning.dispose();
        daily.dispose();
      });

      var reviewTapped = 0;
      var lessonTapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: HomeDashboard(
              model: model,
              library: library,
              learning: learning,
              vocabularyWordsCount: 17,
              dueVocabularyWordsCount: 14,
              displayName: 'Hùng',
              onProfile: () {},
              onLesson: () => lessonTapped++,
              onGrammar: () {},
              onWords: () {},
              onReview: () => reviewTapped++,
              onDeck: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // homeWeeklyCard is Bento Mẫu A (no white DashboardCard wrapper)
      final weeklyFinder = find.byKey(const Key('homeWeeklyCard'));
      expect(weeklyFinder, findsOneWidget);
      expect(tester.widget(weeklyFinder), isNot(isA<DashboardCard>()));
      expect(
        find.descendant(
          of: weeklyFinder,
          matching: find.byKey(const Key('dailyHomeMinutesStrip')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: weeklyFinder,
          matching: find.byKey(const Key('dailyGoalOverrideHint')),
        ),
        findsNothing,
      );
      final dueCard = find.byKey(const Key('homeDueVocabStatCard'));
      final lessonsCard = find.byKey(const Key('homeTodayLessonsStatCard'));
      expect(dueCard, findsOneWidget);
      expect(lessonsCard, findsOneWidget);
      expect(
        find.descendant(of: dueCard, matching: find.text('Từ cần ôn hôm nay')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dueCard, matching: find.text('14')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: lessonsCard, matching: find.text('Bài học hôm nay')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: lessonsCard, matching: find.text('1/4', findRichText: true)),
        findsOneWidget,
      );

      await tester.tap(dueCard);
      await tester.pump();
      expect(reviewTapped, 1);

      await tester.tap(lessonsCard);
      await tester.pump();
      expect(lessonTapped, 1);
      expect(tester.takeException(), isNull);

      // SRS-styled VocabularySummary renders cleanly with all keys and interactive legend
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VocabularySummary(
                totalWords: 81,
                rememberedWords: 17,
                reviewedWords: 27,
                realData: true,
                onReview: () {},
                onWords: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('homeVocabularySummary')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('homeTotalWords'))).data,
        '81',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('homeRememberedWords'))).data,
        '17',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('homeDueWords'))).data,
        '54',
      );
      expect(find.byKey(const Key('homeReviewWords')), findsOneWidget);
      expect(find.text('Ôn 54 từ →'), findsOneWidget);
      expect(find.text('21% thuộc'), findsNothing);
      expect(find.textContaining('Tổng 81 từ'), findsNothing);
      expect(find.byKey(const ValueKey('homeVocabDonut_due')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('homeVocabDonut_due')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '5. LevelUpMilestoneBanner renders on Progress Lộ trình tab (not inside CefrMilestoneDetailPage)',
    (tester) async {
      final model = PreviewModel();
      final daily = DailyLearningController(
        repository: _FakeDailyRepository(
          progressData: {
            'currentCefr': 'A1',
            'milestones': [
              {
                'cefrLevel': 'A1',
                'totalLessons': 18,
                'completedLessonCount': 8,
                'status': 'IN_PROGRESS',
              },
              {
                'cefrLevel': 'A2',
                'totalLessons': 18,
                'completedLessonCount': 0,
                'status': 'NOT_STARTED',
              },
            ],
            'days': const [],
            'totals': {'completedLessonCount': 8},
          },
        ),
        accountId: 'lvl-ui',
        isCurrent: () => true,
      );
      final learning = LearningController(
        repository: _FakeLearningRepository(),
        daily: daily,
        accountId: 'lvl-ui',
      );
      await daily.refresh();
      addTearDown(() {
        learning.dispose();
        daily.dispose();
      });

      var openedHub = false;
      final overview = LevelUpOverview(
        currentCefr: 'A1',
        nextCefr: 'A2',
        targetCefr: 'B2',
        eligible: false,
        reasonCode: 'COOLDOWN_ACTIVE',
        cooldownUntil: DateTime.utc(2026, 12, 13, 13, 35),
        cooldownWaived: false,
        milestoneProgress: const LevelUpMilestoneProgress(
          cefrLevel: 'A1',
          completedLessons: 8,
          totalLessons: 18,
          ratio: 8 / 18,
          isReady: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ProgressDashboard(
              model: model,
              learning: learning,
              daily: daily,
              level: 'A1',
              targetCefr: 'B2',
              levelUpOverview: overview,
              onOpenLevelUp: () => openedHub = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Lộ trình tab
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      final banner = find.byKey(const Key('levelUpMilestoneBanner'));
      expect(banner, findsOneWidget);
      expect(find.text('Chờ mở khóa lại'), findsOneWidget);
      expect(find.text('A1 → A2'), findsOneWidget);
      // LevelUpMilestoneBanner sits below Giáo trình A1–C2 at the bottom of Lộ trình tab
      expect(
        tester.getTopLeft(banner).dy,
        greaterThan(tester.getTopLeft(find.text('Giáo trình A1–C2')).dy),
      );
      final cta = find.byKey(const Key('levelUpMilestoneCta'));
      expect(find.descendant(of: cta, matching: find.byType(Icon)), findsNothing);

      await tester.ensureVisible(cta);
      await tester.pumpAndSettle();
      await tester.tap(cta);
      expect(openedHub, isTrue);

      // Verify CefrMilestoneDetailPage no longer pins LevelUpMilestoneBanner inside the sheet
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CefrMilestoneDetailPage(
              milestoneCefr: 'A1',
              placementCefr: 'A1',
              learningController: learning,
              dailyController: daily,
              model: model,
              levelUpOverview: overview,
              onOpenLevelUp: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('levelUpMilestoneBanner')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
