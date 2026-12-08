import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/grammar/grammar_controller.dart';
import 'package:mobile/features/grammar/grammar_repository.dart';
import 'package:mobile/features/learning/daily_learning.dart';
import 'package:mobile/features/learning/home_cache.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_preview.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/progress_charts_widgets.dart'
    show
        ProgressActionPillButton,
        ProgressPalette,
        ProgressPillTone,
        ProgressTonePill;
import 'package:mobile/features/learning/progress_dashboard.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_practice_page.dart';
import 'package:mobile/features/placement/placement_pages.dart' show ResultPage;
import 'package:mobile/features/profile/profile_page.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'support/ui_fonts.dart';
import 'test_helpers.dart';
part 'progress_dashboard_b1_api_fakes.dart';
part 'progress_dashboard_test_fakes.dart';
part 'progress_dashboard_cases_1.dart';
part 'progress_dashboard_cases_2.dart';
part 'progress_dashboard_cases_3.dart';
part 'progress_dashboard_cases_4.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(393, 852),
  bool settle = true,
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
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Finder _dashboardScrollable() => find
    .descendant(
      of: find.byKey(const PageStorageKey('preview-content-3')),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'sample preview hides Hero card, renders frosted-glass 3-tab nav and all 3 tabs',
    (tester) async {
      final model = PreviewModel();
      await _pumpApp(tester, LearningPreview(model: model));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      // Top bar & frosted-glass 3-tab nav (Hero card completely removed)
      expect(find.byKey(const Key('progressAvatar')), findsOneWidget);
      expect(find.byKey(const Key('progressHistoryBtn')), findsOneWidget);
      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.byKey(const Key('progressThreeTabBar')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressThreeTabBar')),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
      expect(find.text('Tiến độ'), findsWidgets);

      // No obsolete copy or extra encouragement
      expect(
        find.text(
          'Tiến độ minh họa trên thiết bị; không phải kết quả đánh giá.',
        ),
        findsNothing,
      );
      expect(find.text('Bạn đã tiến bộ thế nào'), findsNothing);
      expect(find.textContaining('so với tuần trước'), findsNothing);
      expect(find.text('Đã hoàn thành 3 trên 12 bài'), findsNothing);

      // Tab 0: Chuyên cần (3-tab bar renamed: Chuyên cần / Kỹ năng / Lộ trình)
      final tabBar = find.byKey(const Key('progressThreeTabBar'));
      expect(find.byKey(const Key('progressTabRhythm')), findsOneWidget);
      expect(find.byKey(const Key('progressTabSkills')), findsOneWidget);
      expect(find.byKey(const Key('progressTabCefr')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressTabRhythm')),
          matching: find.text('Chuyên cần'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('progressTabSkills')),
          matching: find.text('Kỹ năng'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('progressTabCefr')),
          matching: find.text('Lộ trình'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tabBar, matching: find.byType(Icon)),
        findsNothing,
      );
      expect(
        find.descendant(of: tabBar, matching: find.text('Nhịp độ')),
        findsNothing,
      );
      expect(
        find.descendant(of: tabBar, matching: find.text('Lộ trình CEFR')),
        findsNothing,
      );
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);
      expect(find.text('Thời gian học'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRhythmCard')),
          matching: find.byIcon(Icons.schedule_rounded),
        ),
        findsOneWidget,
      );
      final rhythmCardFinder = find.byKey(const Key('progressRhythmCard'));
      final avgPillFinder = find.descendant(
        of: rhythmCardFinder,
        matching: find.byType(ProgressTonePill),
      );
      expect(avgPillFinder, findsOneWidget);
      final avgPill = tester.widget<ProgressTonePill>(avgPillFinder);
      expect(avgPill.label, 'TB 20 phút/ngày');
      expect(avgPill.tone, ProgressPillTone.emerald);
      final streakCardContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.descendant(
                of: rhythmCardFinder,
                matching: find.text('Chuỗi ngày'),
              ),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (streakCardContainer.decoration! as BoxDecoration).color,
        ProgressPalette.white,
      );
      expect(
        find.byKey(const Key('progressTodayAchievementBanner')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: rhythmCardFinder,
          matching: find.byType(VerticalDivider),
        ),
        findsNothing,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('progressHeatmapCard')),
          matching: find.text('Chuyên cần'),
        ),
        findsOneWidget,
      );
      expect(find.text('Chuyên cần 28 ngày'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressHeatmapCard')),
          matching: find.byIcon(Icons.calendar_month_rounded),
        ),
        findsOneWidget,
      );

      // Tab 1: Kỹ năng
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressSkillsCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.byIcon(Icons.radar_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('radarVertex_READING')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('radarVertex_SPEAKING')),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Xu hướng'), findsOneWidget);
      expect(find.text('Xu hướng điểm'), findsNothing);
      expect(find.text('+6 điểm %'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressVocabSrsCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Từ vựng SRS'), findsOneWidget);
      expect(find.text('Đã thuộc'), findsOneWidget);
      expect(find.text('Đang ôn'), findsOneWidget);
      expect(find.text('Cần ôn'), findsOneWidget);

      // Tab 2: Lộ trình CEFR
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byIcon(Icons.route_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('progressMilestone_A1')), findsOneWidget);
      expect(find.byKey(const Key('progressMilestone_B1')), findsOneWidget);
      expect(find.byKey(const Key('progressMilestone_C2')), findsOneWidget);
      expect(find.text('A1 · Khởi đầu'), findsOneWidget);
      expect(find.text('3/12 bài'), findsOneWidget);
      expect(
        find.byKey(const Key('progressOpenMilestoneDetail')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress: avatar opens profile, history sheet filters 6 skills, Tab 0 rhythm toggle & heatmap navigation',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-live-0',
              isCurrent: () => true,
            )
            ..preferences = {'dailyTargetMinutes': 15}
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: false);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-live-0',
        daily: daily,
      )..summary = {'completedLessonCount': 29, 'totalLessons': 68};

      var openedProfile = false;
      var openedHistory = false;

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          onProfile: () => openedProfile = true,
          onOpenHistory: () => openedHistory = true,
          learning: learning,
          daily: daily,
        ),
      );

      // Avatar opens profile
      await tester.tap(find.byKey(const Key('progressAvatar')));
      await tester.pumpAndSettle();
      expect(openedProfile, isTrue);

      // History button opens Bottom Sheet with 6 skill filters + onOpenHistory
      await tester.tap(find.byKey(const Key('progressHistoryBtn')));
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử học tập'), findsOneWidget);
      for (final filterKey in const [
        'ALL',
        'READING',
        'LISTENING',
        'GRAMMAR',
        'VOCABULARY',
        'SPEAKING',
        'WRITING',
      ]) {
        expect(
          find.byKey(ValueKey('historyFilter_$filterKey')),
          findsOneWidget,
        );
      }
      expect(find.text('Đọc hiểu Công nghệ xanh'), findsAtLeastNWidgets(1));
      expect(find.text('Email xin nghỉ phép'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('historyFilter_SPEAKING')),
      );
      await tester.tap(find.byKey(const ValueKey('historyFilter_SPEAKING')));
      await tester.pumpAndSettle();
      expect(find.text('Hội thoại đặt cà phê'), findsOneWidget);
      expect(find.text('Email xin nghỉ phép'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const ValueKey('historyFilter_WRITING')),
      );
      await tester.tap(find.byKey(const ValueKey('historyFilter_WRITING')));
      await tester.pumpAndSettle();
      expect(find.text('Email xin nghỉ phép'), findsOneWidget);
      expect(find.text('Hội thoại đặt cà phê'), findsNothing);

      await tester.tap(find.byKey(const Key('learningHistory')));
      await tester.pumpAndSettle();
      expect(openedHistory, isTrue);
      expect(find.text('Lịch sử học tập'), findsNothing);

      // Tab 0 Rhythm: toggle 7 ngày qua <-> 28 ngày qua + ⓘ goal explanation
      final rhythmCard = find.byKey(const Key('progressRhythmCard'));
      expect(
        find.byKey(const Key('progressTodayAchievementBanner')),
        findsNothing,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.byType(VerticalDivider)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Mục tiêu 15p/ngày'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('progressGoalInfoBtn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressGoalInfoBox')), findsOneWidget);
      await tester.tap(find.byKey(const Key('progressGoalInfoClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressGoalInfoBox')), findsNothing);
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('2 bài · Đạt mục tiêu'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('25 phút')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('progressRhythm4w')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Mục tiêu 105p/7 ngày'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('6/7 ngày · 9 bài'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('115 phút')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('progressRhythm7d')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Mục tiêu 15p/ngày'),
        ),
        findsOneWidget,
      );

      // Heatmap 28 days: 4 status labels + prev/next day navigation
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapPrev')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final heatmapCard = find.byKey(const Key('progressHeatmapCard'));
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.byKey(const Key('progressHeatmapLegendRow')),
        ),
        findsOneWidget,
      );
      final legendLabels = const [
        'Chưa có dữ liệu',
        'Không học',
        'Có học',
        'Đạt mục tiêu',
      ];
      double? firstLegendDy;
      for (final label in legendLabels) {
        final labelFinder = find.descendant(
          of: heatmapCard,
          matching: find.text(label),
        );
        expect(labelFinder, findsOneWidget);
        final dy = tester.getCenter(labelFinder).dy;
        firstLegendDy ??= dy;
        expect((dy - firstLegendDy).abs(), lessThan(1.5));
      }

      // Default selected is index 27 (2026-11-13 -> T6, 13/11 · Hôm nay)
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('T6, 13/11 · Hôm nay'),
        ),
        findsOneWidget,
      );

      // Prev -> index 26 (2026-11-12 -> T5, 12/11, 10 phút, 1 bài · Có học)
      await tester.tap(find.byKey(const Key('progressHeatmapPrev')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: heatmapCard, matching: find.text('T5, 12/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('1 bài · Có học')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('10 phút')),
        findsOneWidget,
      );

      // Prev -> index 25 (2026-11-11 -> T4, 11/11, 0 phút, 0 bài · Không học)
      await tester.tap(find.byKey(const Key('progressHeatmapPrev')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: heatmapCard, matching: find.text('T4, 11/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('0 bài · Không học'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('0 phút')),
        findsOneWidget,
      );

      // Next -> back to index 26 (T5, 12/11)
      await tester.tap(find.byKey(const Key('progressHeatmapNext')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: heatmapCard, matching: find.text('T5, 12/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('1 bài · Có học')),
        findsOneWidget,
      );

      // Tap untracked cell 0 -> shows Chưa có dữ liệu thời lượng
      await tester.ensureVisible(find.byKey(const ValueKey('heatmapCell_0')));
      await tester.pumpAndSettle();
      final heatmapCell0 = find.byKey(const ValueKey('heatmapCell_0'));
      final cell0Size = tester.getSize(heatmapCell0);
      expect((cell0Size.width - cell0Size.height).abs(), lessThan(0.5));
      expect(cell0Size.height, greaterThanOrEqualTo(36));
      final cellPadding = tester.widget<Padding>(
        find.descendant(of: heatmapCell0, matching: find.byType(Padding)).first,
      );
      expect(cellPadding.padding, const EdgeInsets.all(1.6));
      for (final container in tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: heatmapCell0,
          matching: find.byType(AnimatedContainer),
        ),
      )) {
        expect((container.decoration as BoxDecoration?)?.boxShadow, isNull);
      }
      await tester.tap(heatmapCell0);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('0 bài · Chưa có dữ liệu thời lượng'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress Tab 1 Skills: honest list (< 6 skills), adaptive badge, score trend (< 3 vs >= 3, điểm %) and Vocab SRS Donut',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-skills-partial',
              isCurrent: () => true,
            )
            ..preferences = {'dailyTargetMinutes': 15}
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: false);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-skills-partial',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-skills-partial',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 30,
                'rememberedWords': 18,
                'reviewedWords': 24,
                'learningWords': 6,
                'dueWords': 6,
              },
            };

      var reviewedVocab = false;

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
          onReviewVocabulary: () => reviewedVocab = true,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      // Clear Reading recommendation label & honest 5-skill list + separated Vocab SRS (NO fake Radar when < 5 scored skills)
      expect(find.text('Đọc B1 ↑'), findsNothing);
      expect(find.byKey(const Key('progressRecommendedLevel')), findsOneWidget);
      expect(find.text('Đọc · Gợi ý luyện B1 ↑'), findsOneWidget);
      expect(
        find.text('Mở biểu đồ Radar khi đủ 5 kỹ năng có điểm'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('radarVertex_READING')), findsNothing);
      for (final skillKey in const [
        'READING',
        'LISTENING',
        'GRAMMAR',
        'WRITING',
        'SPEAKING',
      ]) {
        expect(
          find.byKey(ValueKey('progressSkillRow_$skillKey')),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('progressVocabSeparatedSection')),
          matching: find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        ),
        findsOneWidget,
      );
      expect(find.text('Chưa luyện'), findsNWidgets(2));

      // Score trend card: unit điểm %, no '% so với tuần trước', >= 3 draws chart, < 3 locked
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      expect(find.text('Xu hướng'), findsOneWidget);
      expect(find.text('Xu hướng điểm'), findsNothing);
      expect(find.text('-5 điểm %'), findsOneWidget);
      expect(find.textContaining('so với tuần trước'), findsNothing);
      final trendCard = find.byKey(const Key('progressScoreTrendCard'));
      expect(
        find.descendant(
          of: trendCard,
          matching: find.text('Điểm bài mới nhất'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: trendCard,
          matching: find.textContaining('Bài liền trước:'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('TB 3 bài Đọc')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressTrendSkill_VOCABULARY')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.textContaining('Trước:')),
        findsNothing,
      );

      // READING has 3 points & average 86% (>= 80% -> Emerald selected chip)
      final readingChipContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const ValueKey('progressTrendSkill_READING')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(
        (readingChipContainer.decoration! as ShapeDecoration).color,
        ProgressPalette.emerald700,
      );
      expect(find.byKey(const ValueKey('trendPoint_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('trendPoint_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('trendPoint_2')), findsOneWidget);
      expect(find.text('Cần đủ 3 bài'), findsNothing);
      expect(find.text('Bài đọc Công nghệ'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('trendPoint_0')));
      await tester.pumpAndSettle();
      expect(find.text('Bài đọc Năng lượng'), findsOneWidget);
      expect(find.text('74%'), findsOneWidget);

      // Switch to GRAMMAR (2 points < 3) -> honest locked state, no fake chart
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_GRAMMAR')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cần đủ 3 bài'), findsOneWidget);
      expect(find.text('2/3 bài Ngữ pháp'), findsOneWidget);
      expect(find.byKey(const ValueKey('trendPoint_0')), findsNothing);

      // Switch to LISTENING (average 72% < 80% -> Petrol selected chip, 0 points < 3 -> locked)
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_LISTENING')),
      );
      await tester.pumpAndSettle();
      final listeningChipContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const ValueKey('progressTrendSkill_LISTENING')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(
        (listeningChipContainer.decoration! as ShapeDecoration).color,
        ProgressPalette.petrol,
      );
      expect(find.text('Cần đủ 3 bài'), findsOneWidget);
      expect(find.text('0/3 bài Nghe'), findsOneWidget);

      // Vocab SRS Donut card matches vocabularyController.summary
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressVocabReviewBtn')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressVocabSrsCard')), findsOneWidget);
      expect(find.text('Từ vựng SRS'), findsOneWidget);
      expect(find.text('60% thuộc'), findsOneWidget);
      expect(find.byKey(const ValueKey('vocabDonut_mastered')), findsOneWidget);
      expect(find.byKey(const ValueKey('vocabDonut_learning')), findsOneWidget);
      expect(find.byKey(const ValueKey('vocabDonut_due')), findsOneWidget);
      expect(find.text('Đã thuộc'), findsOneWidget);
      expect(find.text('Đang ôn'), findsOneWidget);
      expect(find.text('Cần ôn'), findsOneWidget);
      expect(find.text('18 (60%)'), findsOneWidget);
      expect(find.text('6 (20%)'), findsNWidgets(2));

      await tester.tap(find.byKey(const ValueKey('vocabDonut_due')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressVocabReviewBtn')));
      await tester.pumpAndSettle();
      expect(reviewedVocab, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  _registerProgressDashboardCases1();
  _registerProgressDashboardCases2();
  _registerProgressDashboardCases3();
  _registerProgressDashboardCases4();
}
