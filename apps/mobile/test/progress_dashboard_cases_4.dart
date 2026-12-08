part of 'progress_dashboard_test.dart';

void _registerProgressDashboardCases4() {
  testWidgets(
    'heatmap displays Đã học 11 ngày · Có dữ liệu 15 ngày unambiguously on partial 28-day window',
    (tester) async {
      final anchor = DateTime(2026, 12, 3);
      final days28 = List<Json>.generate(28, (i) {
        final dt = anchor.subtract(Duration(days: 27 - i));
        final date =
            '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
        if (i < 13) {
          return {
            'date': date,
            'dailyGoalMinutes': 15,
            'activeSeconds': 0,
            'goalMet': false,
            'completedLessonCount': 0,
            'hasActivity': false,
            'timeMeasured': false,
          };
        }
        // Last 15 days measured: 11 studied, 4 no-study
        final studied = i >= 17;
        return {
          'date': date,
          'dailyGoalMinutes': 15,
          'activeSeconds': studied ? 900 : 0,
          'goalMet': studied,
          'completedLessonCount': studied ? 1 : 0,
          'hasActivity': studied,
          'timeMeasured': true,
        };
      });
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-11-15',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 15,
                'activeSeconds': 900,
                'metGoal': true,
                'timeMeasured': true,
              },
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
            }
            ..progressExtended = {'days28': days28};
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-11-15',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
        ),
        size: const Size(320, 640),
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final heatmapCard = find.byKey(const Key('progressHeatmapCard'));
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('Đã học 11 ngày · Có dữ liệu 15 ngày'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('Từ 19/11')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LearningPreview Lộ trình CEFR omits next-lesson card and opens WritingTaskPage via Xem chi tiết mốc A1',
    (tester) async {
      final api = _A1WritingPlanApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressRoadmapSuggestion')), findsNothing);
      expect(find.textContaining('Tiếp theo:'), findsNothing);
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);

      final detailBtn = find.byKey(const Key('progressOpenMilestoneDetail'));
      await tester.ensureVisible(detailBtn);
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterWriting')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('milestoneFilterWriting')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tin nhắn rủ bạn đi uống cà phê'));
      await tester.pumpAndSettle();

      expect(find.byType(WritingTaskPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LearningPreview Lộ trình CEFR with missing suggested writing lesson renders cleanly and opens CefrMilestoneDetailPage',
    (tester) async {
      final api = _A1WritingPlanApi(
        planLessonId: 'uuid-missing-writing-999',
        planTitle: 'Archived custom writing topic not in catalogue',
      );
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressRoadmapSuggestion')), findsNothing);
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);

      final detailBtn = find.byKey(const Key('progressOpenMilestoneDetail'));
      await tester.ensureVisible(detailBtn);
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsOneWidget);
      expect(find.text('Mốc A1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'progress screen animations settle cleanly mid-flight across all 3 tabs, charts, and horizontal fling',
    (tester) async {
      await _pumpApp(
        tester,
        ProgressDashboard(model: PreviewModel()),
        settle: false,
      );
      // Sample mid-flight frame of initial stagger + bar/heatmap entrance
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);
      await tester.pumpAndSettle();

      // Tab 0: toggle 7 ngày qua <-> 28 ngày qua & tap bars + heatmap cells
      await tester.tap(find.byKey(const Key('progressRhythm4w')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressRhythm7d')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('rhythmBar_2')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('heatmapCell_10')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('heatmapCell_10')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('heatmapCell_10')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      // Horizontal fling left: Tab 0 (Nhịp độ) -> Tab 1 (Kỹ năng)
      await tester.fling(
        find.byKey(const Key('progressHeatmapCard')),
        const Offset(-280, 0),
        1200,
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressSkillsCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.byIcon(Icons.radar_rounded),
        ),
        findsOneWidget,
      );

      // Tab 1: Radar vertex/label selection + Vocab expand/collapse + Score Trend + Vocab Donut
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('radarLabel_WRITING')),
        -220,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(find.byKey(const ValueKey('radarLabel_WRITING')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(
        find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('progressTrendSkill_GRAMMAR')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_GRAMMAR')),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('vocabDonut_mastered')),
        240,
        scrollable: _dashboardScrollable(),
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('vocabDonut_mastered')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vocabDonut_mastered')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      // Horizontal fling left: Tab 1 (Kỹ năng) -> Tab 2 (Lộ trình CEFR)
      await tester.fling(
        find.byKey(const Key('progressVocabSrsCard')),
        const Offset(-280, 0),
        1200,
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byIcon(Icons.route_rounded),
        ),
        findsOneWidget,
      );

      // Tab 2: Select different CEFR milestones smoothly
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressMilestone_B2')),
        -220,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();
      expect(find.text('B2 · Trung cao'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'progress screen respects disableAnimations=true and settles immediately across all 3 tabs',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(loadUiFonts);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(393, 852),
              disableAnimations: true,
            ),
            child: Scaffold(body: ProgressDashboard(model: PreviewModel())),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pump();
      expect(find.byKey(const Key('progressSkillsCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.byIcon(Icons.radar_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pump();
      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byIcon(Icons.route_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('progressRoadmapChartCanvas')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sequential CEFR roadmap locks higher milestones, hides % and blocks locked detail items even when stray B2/C2 trials exist',
    (tester) async {
      final api = _A1ReadingC2HistoryApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      // Active A1 shows percentage, while locked A2..C2 show lock icons and NEVER show %
      final a1Node = find.byKey(const Key('progressMilestone_A1'));
      final b2Node = find.byKey(const Key('progressMilestone_B2'));
      final c2Node = find.byKey(const Key('progressMilestone_C2'));
      expect(
        find.descendant(of: a1Node, matching: find.text('6%')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressMilestoneLock_A2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressMilestoneLock_B2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressMilestoneLock_C2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: b2Node, matching: find.textContaining('%')),
        findsNothing,
      );
      expect(
        find.descendant(of: c2Node, matching: find.textContaining('%')),
        findsNothing,
      );

      // Selecting locked C2 via horizontal scroll clamps to 0/4 bài, shows lock notice, hides Tiếp tục C2
      await tester.ensureVisible(c2Node);
      await tester.pumpAndSettle();
      await tester.tap(c2Node);
      await tester.pumpAndSettle();
      expect(find.text('C2 · Thành thạo'), findsOneWidget);
      expect(find.text('Chưa mở khóa'), findsOneWidget);
      expect(find.text('0/4 bài'), findsOneWidget);
      expect(
        find.byKey(const Key('progressLockedMilestoneNotice')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);

      // Opening detail sheet for locked C2 shows locked banner & blocks lesson tap with SnackBar
      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.byKey(const Key('milestoneLockedBanner')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterReading')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('milestoneFilterReading')));
      await tester.pumpAndSettle();
      final c2LessonTile = find.byKey(const Key('milestoneLesson_r-c2'));
      expect(c2LessonTile, findsOneWidget);
      expect(
        find.descendant(of: c2LessonTile, matching: find.text('Chưa mở khóa')),
        findsOneWidget,
      );

      await tester.tap(c2LessonTile);
      await tester.pumpAndSettle();
      expect(
        find.text('Hoàn thành mốc A1 trước để mở khóa mốc C2.'),
        findsOneWidget,
      );
      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switching from another page back to Progress replays entrance animations',
    (tester) async {
      final model = PreviewModel();
      await _pumpApp(tester, LearningPreview(model: model));

      // First visit: Home -> Progress
      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);

      FadeTransition rhythmFade() => tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const Key('progressRhythmCard')),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(rhythmFade().opacity.value, closeTo(1.0, 0.001));

      // Switch to Home, then back to Progress -> entrance animation restarts
      await tester.tap(find.byKey(const Key('previewTab0')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(rhythmFade().opacity.value, lessThan(0.95));

      await tester.pumpAndSettle();
      expect(rhythmFade().opacity.value, closeTo(1.0, 0.001));
    },
  );
}
