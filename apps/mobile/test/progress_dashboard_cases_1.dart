part of 'progress_dashboard_test.dart';

void _registerProgressDashboardCases1() {
  testWidgets(
    'live progress Tab 1 Skills draws 5-vertex Radar when all 5 scored skills have data and separates Vocabulary SRS',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-skills-full',
              isCurrent: () => true,
            )
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: true);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-skills-full',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      expect(find.text('Đọc B1 ↑'), findsNothing);
      expect(find.byKey(const Key('progressRecommendedLevel')), findsOneWidget);
      expect(find.text('Gợi ý luyện B1 ↑'), findsOneWidget);
      expect(find.text('Hiện tại'), findsOneWidget);
      expect(find.text('Mục tiêu 80%'), findsOneWidget);
      await tester.tap(find.byKey(const Key('progressRadarInfoBtn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRadarInfoBox')), findsOneWidget);
      expect(
        find.textContaining('không đồng nghĩa đạt chuẩn B2'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('progressRadarInfoClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRadarInfoBox')), findsNothing);
      expect(
        find.text('Mở biểu đồ Radar khi đủ 5 kỹ năng có điểm'),
        findsNothing,
      );
      expect(find.text('Chưa luyện'), findsNothing);

      for (final skillKey in const [
        'READING',
        'LISTENING',
        'GRAMMAR',
        'WRITING',
        'SPEAKING',
      ]) {
        expect(find.byKey(ValueKey('radarVertex_$skillKey')), findsOneWidget);
        expect(find.byKey(ValueKey('radarLabel_$skillKey')), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('radarVertex_VOCABULARY')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('progressVocabSeparatedSection')),
          matching: find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('radarLabel_SPEAKING')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.text('Nói AI'),
        ),
        findsNWidgets(2),
      );
      expect(find.text('74/100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress Tab 2 CEFR selects A1..C2 levels and opens CefrMilestoneDetailPage',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-cefr-tab',
              isCurrent: () => true,
            )
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: false);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-cefr-tab',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      for (final level in const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
        expect(find.byKey(Key('progressMilestone_$level')), findsOneWidget);
      }

      // Active milestone B1 selected initially
      expect(find.text('B1 · Trung cấp'), findsOneWidget);
      expect(find.text('3/18 bài'), findsOneWidget);
      expect(find.text('Xem chi tiết mốc B1 →'), findsOneWidget);

      // Select B2 on horizontal track -> summary updates
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      expect(find.text('B2 · Trung cao'), findsOneWidget);
      expect(find.text('0/13 bài'), findsOneWidget);
      expect(find.text('Xem chi tiết mốc B2 →'), findsOneWidget);

      // Tapping already-selected milestone B2 again MUST NOT open detail page
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      expect(find.byType(CefrMilestoneDetailPage), findsNothing);

      // Open CefrMilestoneDetailPage ONLY via dedicated button progressOpenMilestoneDetail
      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.text('Mốc B2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'loading progress shows spinner in Tab 2 Roadmap without Hero card and never 0/0 bài',
    (tester) async {
      final daily = DailyLearningController(
        repository: _StubDailyRepository(),
        accountId: 'user-loading',
        isCurrent: () => true,
      )..loading = true;
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-loading',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          learning: learning,
          daily: daily,
        ),
        settle: false,
      );

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.textContaining('0/0 bài'), findsNothing);
      expect(find.text('Đã hoàn thành 0 trên 0 bài'), findsNothing);

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('0/0 bài'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'B1 user keeps Roadmap 3/18 bài, syncs progressTogglePreviousLevels between Tab 5 and Tab 2, and opens ProfilePage',
    (tester) async {
      final api = _B1PreviewApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      // Go to Tab 5 (Progress)
      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);

      // Open Tab 2 (Lộ trình CEFR) inside ProgressDashboard
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressMilestone_B1')), findsOneWidget);
      expect(find.byKey(const Key('progressMilestone_C2')), findsOneWidget);
      expect(find.text('B1 · Trung cấp'), findsOneWidget);
      expect(find.text('3/18 bài'), findsWidgets);
      expect(find.text('Xem các bậc trước đó'), findsOneWidget);

      // Toggle previous levels ON in Tab 5
      await tester.ensureVisible(
        find.byKey(const Key('progressTogglePreviousLevels')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('3/18 bài'), findsWidgets);
      expect(find.text('Ẩn các bậc trước đó'), findsOneWidget);

      // Switch to Tab 2 (Học) and verify sync: expand "Các thì" to inspect A1 & B1 topics.
      await tester.tap(find.byKey(const Key('previewTab1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-group-grammar.tenses')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Động từ To Be (A1)'), findsOneWidget);
      final roadScrollable = find
          .descendant(
            of: find.byKey(const PageStorageKey('preview-content-1')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Hiện tại hoàn thành (B1)'),
        200,
        scrollable: roadScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('Hiện tại hoàn thành (B1)'), findsOneWidget);

      // Scroll back up so the segmented toggle is centered before tapping.
      tester.state<ScrollableState>(roadScrollable).position.jumpTo(0);
      await tester.pumpAndSettle();

      // Check Vocabulary sub-tab shows only CuratedTopicsCatalogue
      await tester.tap(find.text('Từ vựng'));
      await tester.pumpAndSettle();
      expect(find.text('Chủ đề từ vựng'), findsOneWidget);
      expect(find.text('Cuộc sống hằng ngày'), findsOneWidget);
      expect(find.text('Từ vựng A1 Gia đình'), findsNothing);

      // Switch back to Grammar, open CEFR dropdown menu & toggle previous levels OFF
      await tester.tap(find.text('Ngữ pháp'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grammarTogglePreviousLevels')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-filter-ALL')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Động từ To Be (A1)'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('grammar-topic-grammar.b1_perfect')),
        findsOneWidget,
      );

      // Switch back to Tab 5 and verify synced off + ProfilePage flow
      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressAvatar')),
        -200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.text('Xem các bậc trước đó'), findsOneWidget);
      expect(find.text('3/18 bài'), findsWidgets);

      await tester.tap(find.byKey(const Key('progressAvatar')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('viewPlacementResultButton')),
      );
      await tester.tap(find.byKey(const Key('viewPlacementResultButton')));
      await tester.pumpAndSettle();
      expect(find.byType(ResultPage), findsOneWidget);
      Navigator.of(tester.element(find.byType(ResultPage))).pop();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('logoutButton')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logoutButton')));
      await tester.pumpAndSettle();
      expect(session.user, isNull);
      expect(session.stage, SessionStage.signedOut);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'completed B1+B2 with empty C1/C2 shows last populated milestone B2 instead of 0/0',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-b2-done',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'B1',
              'totals': {'completedLessonCount': 4, 'totalLessons': 4},
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 2,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'A2',
                  'totalLessons': 2,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'B1',
                  'totalLessons': 2,
                  'completedLessonCount': 2,
                  'status': 'COMPLETED',
                },
                {
                  'cefrLevel': 'B2',
                  'totalLessons': 2,
                  'completedLessonCount': 2,
                  'status': 'COMPLETED',
                },
                {
                  'cefrLevel': 'C1',
                  'totalLessons': 0,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'C2',
                  'totalLessons': 0,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
              ],
              'days': const [],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-b2-done',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          learning: learning,
          daily: daily,
        ),
      );

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.textContaining('0/0 bài'), findsNothing);

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.text('B2 · Trung cao'), findsOneWidget);
      expect(find.text('2/2 bài'), findsWidgets);
      expect(find.text('Xem chi tiết mốc B2 →'), findsOneWidget);
      expect(find.textContaining('0/0 bài'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fallback when progressExtended is empty populates history sheet & Grammar skill (3/3 on 02/12) instead of empty / Chưa luyện',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-fallback-history',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'targetCefr': 'B2',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 3,
                'activeSeconds': 180,
                'metGoal': false,
                'timeMeasured': true,
              },
              'days': [
                {
                  'date': '2026-12-02',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
              ],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
              'latestResults': [
                {
                  'kind': 'GRAMMAR',
                  'correctCount': 3,
                  'totalQuestions': 3,
                  'scoreRatio': 1.0,
                  'submittedAt': '2026-12-02T05:00:00.000Z',
                  'lessonTitle': 'Đại từ & Động từ To Be',
                },
              ],
            };

      final learning = LearningController(
        repository: _StubLearningRepository(
          historyItems: [
            {
              'id': 'att-g1',
              'status': 'COMPLETED',
              'lesson': {
                'id': 'lesson-g1',
                'kind': 'GRAMMAR',
                'title': 'Đại từ & Động từ To Be',
                'cefrLevel': 'A1',
                'questionCount': 3,
              },
              'result': {'correctCount': 3, 'totalQuestions': 3},
              'submittedAt': '2026-12-02T05:00:00.000Z',
            },
            {
              'id': 'att-r1',
              'status': 'COMPLETED',
              'lesson': {
                'id': 'lesson-r1',
                'kind': 'READING',
                'title': 'Chào hỏi cơ bản',
                'cefrLevel': 'A1',
                'questionCount': 5,
              },
              'result': {'correctCount': 4, 'totalQuestions': 5},
              'submittedAt': '2026-12-03T04:00:00.000Z',
            },
          ],
        ),
        accountId: 'user-fallback-history',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
        ),
      );

      // Recent activities card & modal history sheet must NOT be empty
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressRecentActivitiesCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có hoạt động học tập gần đây'), findsNothing);
      expect(find.text('Đại từ & Động từ To Be'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);

      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressHistoryBtn')));
      await tester.pumpAndSettle();
      expect(find.text('2 hoạt động gần đây'), findsOneWidget);
      expect(find.text('Đại từ & Động từ To Be'), findsWidgets);
      expect(find.text('Chào hỏi cơ bản'), findsWidgets);
      await tester.tap(find.byKey(const Key('progressHistorySheetClose')));
      await tester.pumpAndSettle();

      // Tab 1 Kỹ năng: GRAMMAR reflects 100/100 · 1 bài, NOT "Chưa luyện"
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final grammarRow = find.byKey(const ValueKey('progressSkillRow_GRAMMAR'));
      expect(grammarRow, findsOneWidget);
      expect(
        find.descendant(of: grammarRow, matching: find.text('Chưa luyện')),
        findsNothing,
      );
      expect(
        find.descendant(of: grammarRow, matching: find.text('100/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: grammarRow, matching: find.text('· 1 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: grammarRow,
          matching: find.text('Ít dữ liệu · 1 bài'),
        ),
        findsOneWidget,
      );

      // Tab 2 Lộ trình: Recent Activities section must NOT be duplicated here
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRecentActivitiesCard')), findsNothing);
      expect(find.text('Hoạt động gần đây'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overall score card strictly reconciles currentWeekAverage, previousWeekAverage, cumulativeAvg and deltaPercent while keeping per-skill trend isolated',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-score-sync',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'scoreStats': {
                'averageScore': 37,
                'currentWeekAverage': 40,
                'previousWeekAverage': 0,
                'deltaPercent': 40,
              },
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-score-sync',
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
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final overallCard = find.byKey(const Key('progressOverallScoreCard'));
      final trendCard = find.byKey(const Key('progressScoreTrendCard'));
      expect(
        find.descendant(of: overallCard, matching: find.text('7 ngày qua')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('40%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('7 ngày trước')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('0%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('Tất cả bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('37%')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: overallCard,
          matching: find.textContaining('Trước:'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.textContaining('Trước:')),
        findsNothing,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('+40 điểm %')),
        findsOneWidget,
      );
      // Per-skill trend card MUST NOT leak global 40% / +40 điểm % into an ungraded skill
      await tester.ensureVisible(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: trendCard, matching: find.text('0/3 bài Nói AI')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('40%')),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('+40 điểm %')),
        findsNothing,
      );

      // Update to null weekly averages -> show cumulative 37% honestly, NO mismatched delta
      daily.progress = {
        ...?daily.progress,
        'scoreStats': {
          'averageScore': 37,
          'currentWeekAverage': null,
          'previousWeekAverage': null,
          'deltaPercent': null,
        },
      };
      daily.notifyListeners();
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: overallCard, matching: find.text('37%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('—')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: overallCard,
          matching: find.text('Chưa có bài chấm'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('Tất cả bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: overallCard,
          matching: find.text('Chưa có tuần này'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('+40 điểm %')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

}
