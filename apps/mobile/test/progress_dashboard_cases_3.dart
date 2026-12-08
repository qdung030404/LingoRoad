part of 'progress_dashboard_test.dart';

void _registerProgressDashboardCases3() {
  testWidgets(
    'regression Tab 1 Skills: app target 80% scope, Vocab SRS separated from 5-axis Radar, label taps (10% Listening & Speaking), and Ít dữ liệu badge (< 3 attempts)',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-skills-15pt',
              isCurrent: () => true,
            )
            ..progress = _buildRichProgress()
            ..progressExtended = {
              'days28': _build28DaysPayload(),
              'weeks4': _build4WeeksPayload(),
              'streak': {'currentDays': 3, 'longestDays': 5},
              'skillStats': {
                'READING': {
                  'attemptsCount': 5,
                  'averageScore': 86,
                  'latestCefr': 'B1',
                },
                'LISTENING': {
                  'attemptsCount': 1,
                  'averageScore': 10,
                  'latestCefr': 'B1',
                },
                'GRAMMAR': {
                  'attemptsCount': 1,
                  'averageScore': 100,
                  'latestCefr': 'B1',
                },
                'VOCABULARY': {
                  'attemptsCount': 12,
                  'averageScore': 60,
                  'latestCefr': null,
                },
                'WRITING': {
                  'attemptsCount': 4,
                  'averageScore': 76,
                  'latestCefr': 'B1',
                },
                'SPEAKING': {
                  'attemptsCount': 3,
                  'averageScore': 74,
                  'latestCefr': 'B1',
                },
              },
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-skills-15pt',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-skills-15pt',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 50,
                'rememberedWords': 30,
                'reviewedWords': 40,
                'learningWords': 10,
                'dueWords': 10,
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
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final skillsCard = find.byKey(const Key('progressSkillsCard'));

      // 1) Concise Radar legend + ⓘ info popover explaining internal 80% target (no "Chuẩn B2")
      expect(
        find.descendant(of: skillsCard, matching: find.text('Mục tiêu 80%')),
        findsOneWidget,
      );
      expect(find.text('Chuẩn B2'), findsNothing);
      await tester.tap(find.byKey(const Key('progressRadarInfoBtn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRadarInfoBox')),
          matching: find.textContaining('không đồng nghĩa đạt chuẩn B2'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('progressRadarInfoClose')));
      await tester.pumpAndSettle();

      // 1b) Honest 0–100% Radar geometry (10% Listening is NOT clamped up to 15%) + 48x48 vertex hit target
      final listeningVertex = find.byKey(
        const ValueKey('radarVertex_LISTENING'),
      );
      final readingVertex = find.byKey(const ValueKey('radarVertex_READING'));
      final writingVertex = find.byKey(const ValueKey('radarVertex_WRITING'));
      final grammarVertex = find.byKey(const ValueKey('radarVertex_GRAMMAR'));
      final speakingVertex = find.byKey(const ValueKey('radarVertex_SPEAKING'));
      expect(tester.getSize(listeningVertex), const Size(48, 48));
      // Derive radar center from symmetric horizontal/vertical axis positions:
      // Reading (-90°) sits vertically above center (x == center.dx);
      // Listening (-18°) has dx = +R*0.10*cos(-18°) and Reading has dy = -R*0.86.
      final Offset readingPos = tester.getCenter(readingVertex);
      final Offset listeningPos = tester.getCenter(listeningVertex);
      final Offset speakingPos = tester.getCenter(speakingVertex);
      final Offset grammarPos = tester.getCenter(grammarVertex);
      final Offset writingPos = tester.getCenter(writingVertex);
      expect(speakingPos.dx, lessThan(readingPos.dx));
      expect(grammarPos.dx, greaterThan(writingPos.dx));
      // dx of Listening (10%) relative to center.dx (readingPos.dx) vs expected 15% clamp:
      // cos(18°) ≈ 0.951; with 10% score, dx/R ≈ 0.0951, whereas 15% clamp would give dx/R ≈ 0.1427.
      final double listeningDx = (listeningPos.dx - readingPos.dx).abs();
      final double speakingDx = (speakingPos.dx - readingPos.dx).abs();
      // Ratio of Listening (10%) to Speaking (74%) horizontal offsets must be ~10/74 ≈ 0.135 (< 0.16), never 15/74 ≈ 0.203
      expect(listeningDx / speakingDx, lessThan(0.16));

      // 2) Vocabulary SRS separated from 5-axis Radar with concise "Ghi nhớ từ vựng" label
      expect(
        find.byKey(const ValueKey('radarVertex_VOCABULARY')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('radarLabel_VOCABULARY')), findsNothing);
      final vocabSection = find.byKey(
        const Key('progressVocabSeparatedSection'),
      );
      expect(vocabSection, findsOneWidget);
      expect(
        find.descendant(
          of: vocabSection,
          matching: find.text('Ghi nhớ từ vựng'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: vocabSection,
          matching: find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        ),
        findsOneWidget,
      );

      // 3) Tapping radarLabel_SPEAKING & low-score radarLabel_LISTENING (10%) updates selected skill
      await tester.tap(find.byKey(const ValueKey('radarLabel_SPEAKING')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: skillsCard, matching: find.text('74/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: skillsCard, matching: find.text('Đã chấm 3 bài')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('radarLabel_LISTENING')));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('progressSkillDetailIcon'))),
        const Size(46, 46),
      );
      expect(find.byKey(const Key('progressSkillTick50')), findsOneWidget);
      expect(find.byKey(const Key('progressSkillTick80')), findsOneWidget);
      final practiceBtnMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('progressSkillPracticeBtn')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(practiceBtnMaterial.color, ProgressPalette.white);
      expect(
        find.descendant(of: skillsCard, matching: find.text('Nghe hiểu')),
        findsOneWidget,
      );
      final listeningScoreFinder = find.descendant(
        of: skillsCard,
        matching: find.text('10/100'),
      );
      expect(listeningScoreFinder, findsOneWidget);
      expect(
        tester.widget<Text>(listeningScoreFinder).style?.color,
        ProgressPalette.amberInk,
      );
      expect(
        find.descendant(
          of: skillsCard,
          matching: find.text('Ít dữ liệu · 1/3 bài'),
        ),
        findsOneWidget,
      );

      // 4) Low-sample badge for < 3 attempts (GRAMMAR: 1 bài · 100/100 -> stays Emerald, not overridden to Amber)
      await tester.tap(find.byKey(const ValueKey('radarLabel_GRAMMAR')));
      await tester.pumpAndSettle();
      final grammarScoreFinder = find.descendant(
        of: skillsCard,
        matching: find.text('100/100'),
      );
      expect(grammarScoreFinder, findsOneWidget);
      expect(
        tester.widget<Text>(grammarScoreFinder).style?.color,
        ProgressPalette.emerald700,
      );
      expect(
        find.descendant(
          of: skillsCard,
          matching: find.text('Ít dữ liệu · 1/3 bài'),
        ),
        findsOneWidget,
      );

      // Also verify low-sample badge on the <5-skill honest list view
      daily.progressExtended = {
        ...daily.progressExtended!,
        'skillStats': {
          'GRAMMAR': {
            'attemptsCount': 1,
            'averageScore': 100,
            'latestCefr': 'A1',
          },
          'READING': {'attemptsCount': 0, 'averageScore': null},
          'LISTENING': {'attemptsCount': 0, 'averageScore': null},
          'WRITING': {'attemptsCount': 0, 'averageScore': null},
          'SPEAKING': {'attemptsCount': 0, 'averageScore': null},
        },
      };
      daily.notifyListeners();
      await tester.pumpAndSettle();

      final grammarRow = find.byKey(const ValueKey('progressSkillRow_GRAMMAR'));
      expect(grammarRow, findsOneWidget);
      expect(
        find.descendant(of: grammarRow, matching: find.text('100/100')),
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
    'regression Tab 0 Rhythm: syncs 23/11 Speaking activity on unmeasured day, tracked-days pill, 28 ngày qua, liên tiếp có học, day numbers 1..31, and omits next-lesson/continue-today footer',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-rhythm-15pt',
              isCurrent: () => true,
            )
            ..preferences = {'dailyGoalMinutes': 15}
            ..plan = {
              'items': [
                {
                  'lessonId': 'g-a1-nouns',
                  'kind': 'GRAMMAR',
                  'cefrLevel': 'A1',
                  'title': 'Danh từ Số ít & Số nhiều',
                  'estimatedMinutes': 8,
                  'completed': false,
                },
              ],
            }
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
              'streak': {'currentDays': 2, 'longestDays': 2},
              'days': [
                {
                  'date': '2026-12-02',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
                {
                  'date': '2026-12-03',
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
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-rhythm-15pt',
        daily: daily,
      );
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(
          historyItems: const [
            {
              'id': 'sp-anna-2311',
              'status': 'SUCCEEDED',
              'promptSnapshot': {'title': 'My name is Anna', 'cefrLevel': 'A1'},
              'result': {'overall': 97},
              // 2026-11-23 13:00 VN time (UTC+7)
              'completedAt': '2026-11-23T06:00:00.000Z',
            },
          ],
        ),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-rhythm-15pt',
        isCurrent: () => true,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          speakingController: speaking,
        ),
      );

      final rhythmCard = find.byKey(const Key('progressRhythmCard'));
      // Tab "28 ngày qua" + "liên tiếp có học", without next-lesson / continue-today footer
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRhythm4w')),
          matching: find.text('28 ngày qua'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('liên tiếp có học'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.textContaining('Tiếp theo:'),
        ),
        findsNothing,
      );
      expect(find.byKey(const Key('progressContinueTodayBtn')), findsNothing);
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Học tiếp hôm nay →'),
        ),
        findsNothing,
      );

      // Heatmap 28 days: pill "ngày có dữ liệu", day numbers 1..31 (no '—'), and 23/11 activity synced
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final heatmapCard = find.byKey(const Key('progressHeatmapCard'));
      expect(
        find.descendant(of: heatmapCard, matching: find.text('Từ 23/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('Đã học 3 ngày · Có dữ liệu 3 ngày'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.textContaining('ngày có dữ liệu'),
        ),
        findsNothing,
      );

      // Verify all 28 calendar cells display numeric day 1..31 and NEVER '—'
      final anchor = DateTime(2026, 12, 3);
      for (var i = 0; i < 28; i++) {
        final expectedDay = anchor.subtract(Duration(days: 27 - i)).day;
        final cellFinder = find.byKey(ValueKey('heatmapCell_$i'));
        expect(cellFinder, findsOneWidget);
        expect(
          find.descendant(of: cellFinder, matching: find.text('$expectedDay')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: cellFinder, matching: find.text('—')),
          findsNothing,
        );
      }

      // Index 17 is 2026-11-23 (10 days before 2026-12-03) -> Speaking 'My name is Anna' synced!
      await tester.ensureVisible(find.byKey(const ValueKey('heatmapCell_17')));
      await tester.tap(find.byKey(const ValueKey('heatmapCell_17')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: heatmapCard, matching: find.text('T2, 23/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('1 hoạt động · Chưa có dữ liệu thời lượng'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('Chưa đo phút')),
        findsOneWidget,
      );
      expect(find.text('0 bài · Chưa ghi nhận'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'regression Tab 2 CEFR: distinguishes Đang học / Đang xem / Mục tiêu, no duplicate 4/18 bài, curriculum distribution sheet, and suggested lesson Tiếp tục A1 →',
    (tester) async {
      final grammarController = GrammarController(
        repository: _StubProgressGrammarRepository(),
      );
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-cefr-15pt',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'targetCefr': 'B2',
              'days': const <Json>[],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
                {
                  'cefrLevel': 'A2',
                  'totalLessons': 14,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'B1',
                  'totalLessons': 18,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'B2',
                  'totalLessons': 13,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'C1',
                  'totalLessons': 7,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'C2',
                  'totalLessons': 4,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-cefr-15pt',
        daily: daily,
        grammar: grammarController,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          grammarController: grammarController,
        ),
      );

      // Switching to Tab 2 renders enlarged scrollable CEFR roadmap without next-lesson card
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      final roadmapCard = find.byKey(const Key('progressRoadmapCard'));
      final a1Node = find.byKey(const Key('progressMilestone_A1'));
      final a2Node = find.byKey(const Key('progressMilestone_A2'));
      final b2Node = find.byKey(const Key('progressMilestone_B2'));

      expect(
        find.descendant(
          of: roadmapCard,
          matching: find.byKey(const Key('progressRoadmapChartCanvas')),
        ),
        findsOneWidget,
      );

      // 1) No duplicate "4/18 bài" or duplicate "Đang học" pill inside roadmapCard
      expect(
        find.descendant(of: roadmapCard, matching: find.text('4/18 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: roadmapCard, matching: find.text('Đang học')),
        findsOneWidget,
      );

      // 2) Next-lesson card ("Tiếp theo: ..." & "Tiếp tục A1 →") is removed; track scrolls horizontally
      expect(find.byKey(const Key('progressRoadmapSuggestion')), findsNothing);
      expect(find.textContaining('Tiếp theo:'), findsNothing);
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);
      final trackScroll = find.byKey(const Key('progressRoadmapTrackScroll'));
      expect(trackScroll, findsOneWidget);
      expect(tester.getSize(a1Node).height, greaterThanOrEqualTo(96));
      await tester.drag(trackScroll, const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(roadmapCard, findsOneWidget);
      await tester.drag(trackScroll, const Offset(160, 0));
      await tester.pumpAndSettle();

      // 2b) Detail button on A1 uses identical petrolSecondary pill style as A2
      final a1DetailBtn = tester.widget<ProgressActionPillButton>(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      expect(a1DetailBtn.label, 'Xem chi tiết mốc A1 →');
      expect(a1DetailBtn.petrolSecondary, isTrue);

      // 3) Select A2 -> distinguishes all 3 labels simultaneously:
      //    A1 = Đang học, A2 = Đang xem, B2 = Mục tiêu
      await tester.tap(a2Node);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: a1Node, matching: find.text('Đang học')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: a2Node, matching: find.text('Đang xem')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: b2Node, matching: find.text('Mục tiêu')),
        findsOneWidget,
      );
      final a2DetailBtn = tester.widget<ProgressActionPillButton>(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      expect(a2DetailBtn.label, 'Xem chi tiết mốc A2 →');
      expect(a2DetailBtn.petrolSecondary, isTrue);

      // 4) Unified "Xem phân bố A1–C2 →" petrolSecondary button opens sheet A1-C2
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressOpenCurriculumDistBtn')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      final distBtnFinder = find.byKey(
        const Key('progressOpenCurriculumDistBtn'),
      );
      expect(distBtnFinder, findsOneWidget);
      final distBtn = tester.widget<ProgressActionPillButton>(distBtnFinder);
      expect(distBtn.label, 'Xem phân bố A1–C2 →');
      expect(distBtn.petrolSecondary, isTrue);
      await tester.tap(distBtnFinder);
      await tester.pumpAndSettle();

      final sheet = find.byKey(
        const Key('progressCurriculumDistributionSheet'),
      );
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Phân bố giáo trình A1–C2'),
        ),
        findsOneWidget,
      );
      for (final lvl in const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
        expect(find.byKey(ValueKey('curriculumDistRow_$lvl')), findsOneWidget);
      }

      await tester.tap(find.byKey(const ValueKey('curriculumDistRow_A2')));
      await tester.pumpAndSettle();
      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.text('Mốc A2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

}
