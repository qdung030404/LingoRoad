import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/grammar/grammar_controller.dart';
import 'package:mobile/features/grammar/grammar_repository.dart';
import 'package:mobile/features/learning/daily_learning.dart';
import 'package:mobile/features/learning/home_cache.dart';
import 'package:mobile/features/learning/learning_catalogue.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/progress_dashboard.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'support/ui_fonts.dart';
import 'test_helpers.dart';
part 'cefr_milestone_detail_fakes.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(393, 852),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(loadUiFonts);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'opening CefrMilestoneDetailPage as bottom sheet from Tab 2 CEFR hides Tất cả, supports 6 skill chips, 2-way horizontal swipe, grammar locked dialog, and close button',
    (tester) async {
      final grammarController = GrammarController(
        repository: _StubGrammarRepository(),
      );
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-b1',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'B1',
              'milestones': [
                {
                  'cefrLevel': 'B1',
                  'totalLessons': 4,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning =
          LearningController(
              repository: _StubLearningRepository(),
              accountId: 'user-b1',
              daily: daily,
            )
            ..summary = {'completedLessonCount': 1, 'totalLessons': 4}
            ..lessons = [
              LearningLesson({
                'id': 'v-b1',
                'title': 'Từ vựng B1 Công việc',
                'kind': 'VOCABULARY',
                'cefrLevel': 'B1',
                'estimatedMinutes': 6,
                'state': 'NOT_STARTED',
              }),
              LearningLesson({
                'id': 'l-b1',
                'title': 'Nghe hiểu B1 Sân bay',
                'kind': 'LISTENING',
                'cefrLevel': 'B1',
                'estimatedMinutes': 7,
                'state': 'IN_PROGRESS',
              }),
              LearningLesson({
                'id': 'r-b1',
                'title': 'Đọc B1',
                'kind': 'READING',
                'cefrLevel': 'B1',
                'estimatedMinutes': 8,
                'state': 'COMPLETED',
              }),
            ];
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-b1',
              isCurrent: () => true,
            )
            ..curatedTopics = [
              {
                'id': 'ct-work',
                'slug': 'work',
                'titleVi': 'Chủ đề Công sở B1',
                'titleEn': 'Workplace',
                'cefrLevel': 'B1',
                'totalWords': 24,
              },
            ];
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-b1',
        isCurrent: () => true,
      );
      final writingService = _StubWritingEvaluationService();
      final model = PreviewModel();
      model.itemDrafts['w-custom-b1'] = 'Draft remote work email...';

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: model,
          level: 'B1',
          learning: learning,
          daily: daily,
          grammarController: grammarController,
          vocabularyController: vocab,
          speakingController: speaking,
          writingService: writingService,
        ),
      );

      // Navigate to Tab 2 (Lộ trình CEFR) then open CefrMilestoneDetailPage
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();

      final sheet = find.byType(CefrMilestoneDetailPage);
      expect(sheet, findsOneWidget);
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsOneWidget);
      expect(find.byKey(const Key('milestoneSheetClose')), findsOneWidget);
      expect(find.text('Mốc B1'), findsOneWidget);
      final expectedWritingCount =
          1 +
          WritingPracticeItem.defaultItems
              .where((item) => item.cefrLevel == 'B1')
              .length;
      final expectedExtendedCount = 2 + 3 + expectedWritingCount;
      expect(find.byKey(const Key('milestoneScopeSubtitle')), findsOneWidget);
      expect(
        find.text(
          '4 bài giáo trình + $expectedExtendedCount mục Từ vựng · Nói · Viết AI',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('milestoneSkillPager')), findsOneWidget);

      // "Tất cả" button is removed; only 6 horizontal skill chips exist
      expect(find.byKey(const Key('milestoneFilterAll')), findsNothing);
      expect(
        find.descendant(of: sheet, matching: find.textContaining('Tất cả')),
        findsNothing,
      );
      const skillChipKeys = <Key>[
        Key('milestoneFilterGrammar'),
        Key('milestoneFilterVocabulary'),
        Key('milestoneFilterListening'),
        Key('milestoneFilterSpeaking'),
        Key('milestoneFilterReading'),
        Key('milestoneFilterWriting'),
      ];
      for (final key in skillChipKeys) {
        expect(find.byKey(key), findsOneWidget);
      }

      // Defaults directly to Ngữ pháp
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Thì Hiện tại hoàn thành'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Thì Hiện tại hoàn thành tiếp diễn'),
        ),
        findsOneWidget,
      );

      final pager = find.byKey(const Key('milestoneSkillPager'));

      // Swipe 1: Ngữ pháp -> Từ vựng (objective lesson + curated topic)
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterVocabulary')),
        isTrue,
      );
      expect(find.byKey(const Key('milestoneLesson_v-b1')), findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Từ vựng B1 Công việc'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('milestoneVocabTopic_work')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Chủ đề Công sở B1')),
        findsOneWidget,
      );

      // Swipe 2: Từ vựng -> Nghe
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterListening')),
        isTrue,
      );
      expect(find.byKey(const Key('milestoneLesson_l-b1')), findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Nghe hiểu B1 Sân bay'),
        ),
        findsOneWidget,
      );

      // Swipe 3: Nghe -> Nói (topic + picture + read aloud + Đã luyện status)
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterSpeaking')),
        isTrue,
      );
      expect(
        find.byKey(const Key('milestoneSpeaking_topic-7')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Hội thoại Phỏng vấn B1'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('milestoneSpeaking_picture-3')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Miêu tả Văn phòng B1'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('milestoneSpeaking_read-aloud-6')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Đã luyện')),
        findsNWidgets(2),
      );

      // Swipe 4: Nói -> Đọc
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterReading')),
        isTrue,
      );
      expect(find.byKey(const Key('milestoneLesson_r-b1')), findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Đọc B1')),
        findsOneWidget,
      );

      // Swipe 5: Đọc -> Viết (custom writing item + draft status)
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterWriting')),
        isTrue,
      );
      expect(
        find.byKey(const Key('milestoneWriting_w-custom-b1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Email đề xuất công việc B1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Đang viết')),
        findsOneWidget,
      );

      // Swipe back right: Viết -> Đọc
      await tester.drag(pager, const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterReading')),
        isTrue,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Đọc B1')),
        findsOneWidget,
      );

      // Tap chips directly to jump between skills
      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterVocabulary')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterVocabulary')));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterVocabulary')),
        isTrue,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Chủ đề Công sở B1')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterListening')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterListening')));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterListening')),
        isTrue,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Nghe hiểu B1 Sân bay'),
        ),
        findsOneWidget,
      );

      // Tap Grammar chip & verify locked dialog flow (A1 prereq exempted, B1 prereq blocks)
      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterGrammar')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterGrammar')));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );
      await tester.ensureVisible(
        find.byKey(
          const Key('milestoneGrammar_grammar.tenses.present_perfect_cont'),
        ),
      );
      await tester.tap(
        find.byKey(
          const Key('milestoneGrammar_grammar.tenses.present_perfect_cont'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Thì Hiện tại hoàn thành'), findsWidgets);
      expect(find.textContaining('Thì Hiện tại đơn'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('grammar-locked-learn')));
      await tester.pumpAndSettle();
      expect(find.byType(GrammarTopicDetailPage), findsOneWidget);
      expect(find.text('Thì Hiện tại hoàn thành'), findsOneWidget);

      // Navigate back to the bottom sheet and dismiss it with close button
      Navigator.of(tester.element(find.byType(GrammarTopicDetailPage))).pop();
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      await tester.tap(find.byKey(const Key('milestoneSheetClose')));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CefrMilestoneDetailPage shows clean empty state for skill without items',
    (tester) async {
      final grammarController = GrammarController(
        repository: _StubGrammarRepository(),
      );
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-b1-empty-listening',
      )..lessons = [
        LearningLesson({
          'id': 'r-b1',
          'title': 'Đọc B1',
          'kind': 'READING',
          'cefrLevel': 'B1',
          'estimatedMinutes': 8,
          'state': 'COMPLETED',
        }),
      ];

      await _pumpApp(
        tester,
        CefrMilestoneDetailPage(
          milestoneCefr: 'B1',
          placementCefr: 'B1',
          learningController: learning,
          grammarController: grammarController,
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterListening')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterListening')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài nghe ở mốc B1.'), findsOneWidget);
      expect(find.text('Đọc B1'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow 320px viewport on ProgressDashboard (3 tabs) and CefrMilestoneDetailPage (swiping tabs) renders without overflow',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-2',
              isCurrent: () => true,
            )
            ..progress = {
              'units': [],
              'days': [],
              'scoreStats': {'averageScore': null, 'deltaPercent': null},
              'totals': {'averageStudyMinutes': 0},
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-2',
        daily: daily,
      )..summary = {'completedLessonCount': 0, 'totalLessons': 4};

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          onLevelTap: () {},
          learning: learning,
          daily: daily,
        ),
        size: const Size(320, 640),
      );

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.byKey(const Key('progressThreeTabBar')), findsOneWidget);
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Tab 1 Kỹ năng at 320px
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có điểm'), findsOneWidget);
      expect(find.text('7 ngày đầu'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressOverallScoreCard')),
          matching: find.text('—'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Switch to Tab 2 Lộ trình CEFR at 320px and open Milestone Bottom Sheet
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsOneWidget);
      expect(find.byKey(const Key('milestoneFilterAll')), findsNothing);
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('milestoneSheetClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsNothing);

      // CefrMilestoneDetailPage at 320x640 swiping across all 6 skill tabs
      await _pumpApp(
        tester,
        const CefrMilestoneDetailPage(milestoneCefr: 'B1'),
        size: const Size(320, 640),
      );
      expect(find.text('Mốc B1'), findsOneWidget);
      expect(find.byKey(const Key('milestoneFilterAll')), findsNothing);
      expect(find.byKey(const Key('milestoneScopeSubtitle')), findsOneWidget);
      expect(
        find.text('4 bài giáo trình + 5 mục Từ vựng · Nói · Viết AI'),
        findsOneWidget,
      );
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );

      final pager = find.byKey(const Key('milestoneSkillPager'));
      const remainingKeys = <Key>[
        Key('milestoneFilterVocabulary'),
        Key('milestoneFilterListening'),
        Key('milestoneFilterSpeaking'),
        Key('milestoneFilterReading'),
        Key('milestoneFilterWriting'),
      ];
      for (final chipKey in remainingKeys) {
        await tester.drag(pager, const Offset(-260, 0));
        await tester.pumpAndSettle();
        expect(_isChipSelected(tester, chipKey), isTrue);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'LearningCatalogue hides < placementCefr by default and toggles previous levels',
    (tester) async {
      final repo = ApiLearningRepository(_B1PreviewApi());
      final learning = LearningController(
        repository: repo,
        accountId: 'user-b1',
        fetchHome: repo.home,
      );
      await tester.runAsync(learning.loadCatalogue);
      bool showPrevious = false;

      await _pumpApp(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: LearningCatalogue(
                controller: learning,
                kinds: const ['VOCABULARY'],
                placementCefr: 'B1',
                showPreviousLevels: showPrevious,
                onTogglePreviousLevels: () =>
                    setState(() => showPrevious = !showPrevious),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Từ vựng A1 Gia đình'), findsNothing);
      expect(find.text('Từ vựng B1 Công việc'), findsOneWidget);
      expect(
        find.byKey(const Key('catalogueTogglePreviousLevels')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('catalogueTogglePreviousLevels')),
      );
      await tester.tap(find.byKey(const Key('catalogueTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('Từ vựng A1 Gia đình'), findsOneWidget);
      expect(find.text('Ẩn các bậc trước đó'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LearningCatalogue shows placement hint instead of empty-published when all lessons are below placementCefr',
    (tester) async {
      final repo = ApiLearningRepository(_OnlyA1VocabApi());
      final learning = LearningController(
        repository: repo,
        accountId: 'user-b1-only-a1',
        fetchHome: repo.home,
      );
      await tester.runAsync(learning.loadCatalogue);
      bool showPrevious = false;

      await _pumpApp(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: LearningCatalogue(
                controller: learning,
                kinds: const ['VOCABULARY'],
                placementCefr: 'B1',
                showPreviousLevels: showPrevious,
                onTogglePreviousLevels: () =>
                    setState(() => showPrevious = !showPrevious),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa có bài học được xuất bản.'), findsNothing);
      expect(
        find.textContaining('Chưa có bài học từ bậc B1 trở lên'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('catalogueTogglePreviousLevels')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('catalogueTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('Từ vựng A1 Gia đình'), findsOneWidget);
      expect(find.text('Ẩn các bậc trước đó'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
