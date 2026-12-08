part of 'progress_dashboard_test.dart';

void _registerProgressDashboardCases2() {
  testWidgets(
    'Writing AI skill reconciles 1-to-1 with WritingHistoryPage using overallScore (90/100 · 1 bài for 2 rewrites on 1 topic)',
    (tester) async {
      final model = PreviewModel();
      const firstEval = WritingEvaluationResult(
        levelEvaluation: LevelEvaluation(
          status: LevelEvaluationStatus.meetsExpectations,
          summaryVi: 'Đạt chuẩn A1.',
          encouragementVi: 'Cố gắng thêm!',
        ),
        overallCommentVi: 'Lần 1 tốt.',
        estimatedCefr: 'A1',
      );
      const secondEval = WritingEvaluationResult(
        levelEvaluation: LevelEvaluation(
          status: LevelEvaluationStatus.exceedsExpectations,
          summaryVi: 'Vượt kỳ vọng A1.',
          encouragementVi: 'Rất tốt!',
        ),
        overallCommentVi: 'Lần 2 xuất sắc.',
        estimatedCefr: 'A1',
      );

      await tester.runAsync(() async {
        await model.addSubmission(
          'cefr-write-a1-001',
          essay: 'Hello everyone! My name is Linh from Da Nang.',
          evaluation: firstEval,
          submittedAt: DateTime.utc(2026, 12, 1, 8, 0),
        );
        await model.addSubmission(
          'cefr-write-a1-001',
          essay:
              'Hi everyone! My name is Linh and I am from Da Nang. I love listening to music.',
          evaluation: secondEval,
          submittedAt: DateTime.utc(2026, 12, 2, 10, 0),
        );
        await model.saveScore('cefr-write-a1-001', secondEval.overallScore, 0);
        await model.saveEvaluation('cefr-write-a1-001', secondEval);
      });

      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-writing-sync',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-writing-sync',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: model,
          level: 'A1',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final writingRow = find.byKey(const ValueKey('progressSkillRow_WRITING'));
      expect(writingRow, findsOneWidget);
      expect(
        find.descendant(of: writingRow, matching: find.text('90/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: writingRow, matching: find.text('· 1 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: writingRow,
          matching: find.text('Ít dữ liệu · 1 bài'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: writingRow, matching: find.text('75/100')),
        findsNothing,
      );

      // Verify WritingHistoryPage matches 1-to-1: 1 topic card showing 9.0/10 & 2 lần nộp
      await _pumpApp(
        tester,
        WritingHistoryPage(
          model: model,
          items: WritingPracticeItem.defaultItems,
        ),
      );
      expect(
        find.byKey(const ValueKey('writing-history-item-cefr-write-a1-001')),
        findsOneWidget,
      );
      expect(find.textContaining('9.0/10 điểm'), findsOneWidget);
      expect(find.textContaining('2 lần nộp'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow 320x640 viewport renders all 3 tabs and history sheet with zero overflow',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-narrow',
              isCurrent: () => true,
            )
            ..preferences = {'dailyTargetMinutes': 15}
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: true);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-narrow',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-narrow',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 40,
                'rememberedWords': 24,
                'reviewedWords': 32,
                'learningWords': 8,
                'dueWords': 8,
              },
            };

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
          onTogglePreviousLevels: () {},
          onOpenHistory: () {},
        ),
        size: const Size(320, 640),
      );

      // Tab 0 Nhịp độ at 320x640
      await tester.tap(find.byKey(const Key('progressRhythm4w')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressRecentActivitiesCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tab 1 Kỹ năng (Radar + Score Trend + Donut stacked) at 320x640
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressVocabSrsCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tab 2 Lộ trình + ascending CEFR chart + Curriculum Distribution Sheet at 320x640
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('progressRoadmapChartCanvas')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressCurriculumSummaryCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressCurriculumSummaryCard')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('progressCurriculumDistributionSheet')),
        findsOneWidget,
      );
      expect(find.text('Phân bố giáo trình A1–C2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.byKey(const Key('progressCurriculumDistributionClose')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // History modal sheet at 320x640
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressHistoryBtn')));
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử học tập'), findsOneWidget);
      await tester.tap(find.byKey(const Key('progressHistorySheetClose')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reading CEFR stays unified at recommended A1 despite stray C2 history and CTA pre-filters Practice catalogue to A1',
    (tester) async {
      final api = _A1ReadingC2HistoryApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final skillsCard = find.byKey(const Key('progressSkillsCard'));
      expect(
        find.descendant(of: skillsCard, matching: find.text('Đọc A1')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: skillsCard,
          matching: find.text('Đọc · Gợi ý luyện A1 · Ít dữ liệu'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: skillsCard, matching: find.text('Luyện Đọc A1 →')),
        findsOneWidget,
      );
      expect(find.text('Đọc · Mức C2'), findsNothing);
      expect(find.text('Luyện Đọc C2 →'), findsNothing);

      // Tapping CTA switches to Tab 3 (Đọc) pre-filtered strictly to Cấp độ A1
      await tester.ensureVisible(find.text('Luyện Đọc A1 →'));
      await tester.tap(find.text('Luyện Đọc A1 →'));
      await tester.pumpAndSettle();

      final levelDropdown = find.byKey(
        const ValueKey<String>('practice-level-dropdown'),
      );
      expect(levelDropdown, findsOneWidget);
      expect(
        find.descendant(of: levelDropdown, matching: find.text('Cấp độ A1')),
        findsOneWidget,
      );
      expect(find.text('Bài đọc A1 Chào hỏi'), findsOneWidget);
      expect(find.text('Bài đọc C2 Học thuật'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ungraded Speaking sessions show Đã luyện · Chưa có điểm and keep Speaking trend isolated from global score',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-speaking-ungraded',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'scoreStats': {
                'averageScore': 60,
                'currentWeekAverage': 60,
                'previousWeekAverage': 20,
                'deltaPercent': 40,
              },
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 2,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-speaking-ungraded',
        daily: daily,
      );
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(
          conversationItems: const [
            {
              'id': 'conv-1',
              'status': 'ENDED',
              'topicSnapshot': {
                'titleVi': 'Đặt cà phê buổi sáng',
                'cefrLevel': 'A1',
              },
              'assessment': null,
              'endedAt': '2026-12-03T06:00:00.000Z',
            },
            {
              'id': 'conv-2',
              'status': 'ENDED',
              'topicSnapshot': {
                'titleVi': 'Hỏi đường đến nhà ga',
                'cefrLevel': 'A1',
              },
              'assessment': null,
              'endedAt': '2026-12-02T08:00:00.000Z',
            },
          ],
        ),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-speaking-ungraded',
        isCurrent: () => true,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
          speakingController: speaking,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final speakingRow = find.byKey(
        const ValueKey('progressSkillRow_SPEAKING'),
      );
      expect(speakingRow, findsOneWidget);
      expect(
        find.descendant(
          of: speakingRow,
          matching: find.text('Đã luyện · Chưa có điểm'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('· 2 phiên')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('Chưa luyện')),
        findsNothing,
      );

      // Select Speaking row -> compact action strip reflects ungraded status + Luyện Nói AI
      await tester.tap(speakingRow);
      await tester.pumpAndSettle();
      expect(find.text('Nói AI · Đã luyện · Chưa có điểm'), findsOneWidget);
      expect(find.text('Luyện Nói AI →'), findsOneWidget);

      // Global average card shows 60% & +40 điểm %, while Speaking trend stays isolated
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final overallCard = find.byKey(const Key('progressOverallScoreCard'));
      expect(
        find.descendant(of: overallCard, matching: find.text('60%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('+40 điểm %')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();

      final trendCard = find.byKey(const Key('progressScoreTrendCard'));
      expect(
        find.descendant(of: trendCard, matching: find.text('0/3 bài Nói AI')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: trendCard,
          matching: find.text('Đã luyện 2 phiên chưa có điểm'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('Cần đủ 3 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('60%')),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('+40 điểm %')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'low study time displays <1 phút/ngày instead of TB 0p/ngày and Vocabulary shows 1% đã thuộc instead of 1/100',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-rhythm-vocab',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 3,
                'activeSeconds': 180,
                'metGoal': false,
                'timeMeasured': true,
              },
              'streak': {'currentDays': 1, 'longestDays': 1},
              'days': [
                {
                  'date': '2026-12-03',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
              ],
              'totals': {
                'activeSeconds': 180,
                'averageStudyMinutes': 0,
                'completedLessonCount': 1,
                'totalLessons': 18,
              },
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-rhythm-vocab',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-rhythm-vocab',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 100,
                'rememberedWords': 1,
                'reviewedWords': 2,
                'learningWords': 1,
                'dueWords': 98,
              },
            };

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
        ),
      );

      // Tab 0 Nhịp độ: <1 phút/ngày + compact rhythm strip
      final rhythmCard = find.byKey(const Key('progressRhythmCard'));
      expect(
        find.descendant(of: rhythmCard, matching: find.text('<1 phút/ngày')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('TB 0p/ngày')),
        findsNothing,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('Tổng 7 ngày')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('Ngày học')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('Chuỗi ngày')),
        findsOneWidget,
      );

      // Tab 1 Kỹ năng: Từ vựng shows 1% đã thuộc · 1/100 từ (never 1/100)
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final vocabRow = find.byKey(
        const ValueKey('progressSkillRow_VOCABULARY'),
      );
      expect(vocabRow, findsOneWidget);
      expect(
        find.descendant(of: vocabRow, matching: find.text('1% đã thuộc')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: vocabRow,
          matching: find.text('Tiến độ SRS · 1/100 từ'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: vocabRow, matching: find.text('1/100')),
        findsNothing,
      );

      await tester.tap(vocabRow);
      await tester.pumpAndSettle();
      expect(find.text('Từ vựng · 1% đã thuộc'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'graded Speaking submissions & conversations extract 0-100 overall/pronunciation/content scores accurately',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-speaking-graded',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-speaking-graded',
        daily: daily,
      );
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(
          historyItems: const [
            {
              'id': 'sp-1',
              'status': 'SUCCEEDED',
              'promptSnapshot': {'title': 'Đọc to câu mẫu', 'cefrLevel': 'A1'},
              'result': {'overall': 84, 'accuracy': 82},
              'completedAt': '2026-12-03T06:00:00.000Z',
            },
          ],
          conversationItems: const [
            {
              'id': 'conv-graded-1',
              'status': 'ENDED',
              'topicSnapshot': {
                'titleVi': 'Gọi món nhà hàng',
                'cefrLevel': 'A1',
              },
              'assessment': {
                'pronunciation': {'overall': 70},
                'content': {'overall': 82},
              },
              'endedAt': '2026-12-02T08:00:00.000Z',
            },
          ],
        ),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-speaking-graded',
        isCurrent: () => true,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
          speakingController: speaking,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      // Avg of 84 and ((70 + 82) / 2 = 76) == 80/100 · 2 bài
      final speakingRow = find.byKey(
        const ValueKey('progressSkillRow_SPEAKING'),
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('80/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('· 2 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: speakingRow,
          matching: find.text('Ít dữ liệu · 2 bài'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

}
