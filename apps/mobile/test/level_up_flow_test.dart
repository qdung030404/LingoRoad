import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/level_up/level_up_controller.dart';
import 'package:mobile/features/level_up/level_up_hub_page.dart';
import 'package:mobile/features/level_up/level_up_mcq_stage_page.dart';
import 'package:mobile/features/level_up/level_up_milestone_banner.dart';
import 'package:mobile/features/level_up/level_up_models.dart';
import 'package:mobile/features/level_up/level_up_repository.dart';
import 'package:mobile/features/level_up/level_up_result_page.dart';
import 'package:mobile/features/level_up/level_up_speaking_stage_page.dart';
import 'package:mobile/features/level_up/level_up_writing_stage_page.dart';
import 'package:mobile/features/notifications/notification_models.dart';
import 'package:mobile/features/profile/profile_page.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'test_helpers.dart';

class _FakeLevelUpRepository implements LevelUpRepository {
  _FakeLevelUpRepository({
    required this.initialOverview,
    this.onGetSession,
    this.onSyncSpeaking,
  });

  LevelUpOverview initialOverview;
  final Future<LevelUpSession> Function(String sessionId)? onGetSession;
  final Future<({LevelUpSession session, bool processing})> Function(
    String sessionId,
  )?
  onSyncSpeaking;
  int answerCalls = 0;
  int timeoutCalls = 0;
  int writeCalls = 0;
  int syncSpeakingCalls = 0;

  @override
  Future<LevelUpOverview> overview() async => initialOverview;

  @override
  Future<LevelUpSession> startSession() async {
    final session = _makeSession('IN_PROGRESS');
    initialOverview = LevelUpOverview(
      currentCefr: 'A2',
      currentCefrSource: 'PLACEMENT',
      nextCefr: 'B1',
      targetCefr: 'B1',
      milestoneProgress: initialOverview.milestoneProgress,
      eligible: false,
      reasonCode: 'ACTIVE_SESSION_EXISTS',
      cooldownWaived: false,
      activeSession: session,
    );
    return session;
  }

  @override
  Future<LevelUpSession> getSession(String sessionId) async {
    if (onGetSession != null) return onGetSession!(sessionId);
    return initialOverview.activeSession ?? _makeSession('IN_PROGRESS');
  }

  @override
  Future<LevelUpSession> abandonSession(String sessionId) async =>
      _makeSession('ABANDONED');

  @override
  Future<LevelUpSession> finalizeSession(String sessionId) async =>
      _makeSession('PASSED', overallScore: 76.5);

  @override
  Future<LevelUpSession> startStage(
    String sessionId,
    String skill, {
    bool retry = false,
  }) async {
    final base = _makeSession('IN_PROGRESS');
    final now = DateTime.now().toUtc();
    final updatedStages = base.stages.map((s) {
      if (s.skill != skill) return s;
      if (skill == 'READING') {
        return LevelUpStage(
          id: s.id,
          skill: 'READING',
          status: 'IN_PROGRESS',
          attemptsUsed: 0,
          maxAttempts: 2,
          canRetry: false,
          passThreshold: 70,
          floorThreshold: 60,
          timeLimitSeconds: 600,
          startedAt: now,
          expiresAt: now.add(const Duration(seconds: 600)),
          speakingProcessing: false,
          currentQuestion: const LevelUpPublicMcqQuestion(
            id: 'q1',
            index: 0,
            totalItems: 10,
            skill: 'READING',
            type: 'MULTIPLE_CHOICE',
            passage: 'Short sample passage for level-up assessment.',
            prompt: 'What is this passage about?',
            options: ['Learning', 'Cooking', 'Driving', 'Singing'],
          ),
          answeredCount: 0,
          totalQuestions: 10,
        );
      }
      if (skill == 'WRITING') {
        return LevelUpStage(
          id: s.id,
          skill: 'WRITING',
          status: 'IN_PROGRESS',
          attemptsUsed: 0,
          maxAttempts: 2,
          canRetry: false,
          passThreshold: 70,
          floorThreshold: 55,
          speakingProcessing: false,
          writingPrompt: const LevelUpPublicWritingPrompt(
            itemId: 'w1',
            title: 'My Travel Plan',
            prompt: 'Write at least 30 words about your upcoming holiday.',
            targetGrammars: ['Future simple'],
            wordCountMin: 30,
            wordCountMax: 80,
          ),
        );
      }
      return s;
    }).toList();
    return LevelUpSession(
      id: base.id,
      fromCefr: base.fromCefr,
      toCefr: base.toCefr,
      triggerType: base.triggerType,
      status: base.status,
      passThreshold: 70,
      startedAt: base.startedAt,
      expiresAt: base.expiresAt,
      stages: updatedStages,
    );
  }

  @override
  Future<({LevelUpSession session, bool? lastAnswerCorrect, bool timedOut})>
  answerMcq(
    String sessionId,
    String skill, {
    required String itemId,
    required String selectedOption,
  }) async {
    answerCalls++;
    final base = _makeSession('IN_PROGRESS');
    return (session: base, lastAnswerCorrect: true, timedOut: false);
  }

  @override
  Future<LevelUpSession> timeoutStage(String sessionId, String skill) async {
    timeoutCalls++;
    return _makeSession('IN_PROGRESS');
  }

  @override
  Future<({LevelUpSession session, bool processing})> submitSpeaking(
    String sessionId, {
    required String submissionId,
  }) async => (session: _makeSession('IN_PROGRESS'), processing: false);

  @override
  Future<({LevelUpSession session, bool processing})> syncSpeaking(
    String sessionId,
  ) async {
    syncSpeakingCalls++;
    if (onSyncSpeaking != null) return onSyncSpeaking!(sessionId);
    return (session: _makeSession('IN_PROGRESS'), processing: false);
  }

  @override
  Future<LevelUpSession> submitWriting(
    String sessionId, {
    required String essay,
  }) async {
    writeCalls++;
    return _makeSession('PASSED', overallScore: 80);
  }

  @override
  Future<void> updateTargetCefr(String targetCefr) async {}

  @override
  String resolveMediaUrl(String path) => 'https://example.com$path';
}

class _FakeSpeakingRecorder implements SpeakingRecorder {
  @override
  Stream<double> get amplitudes => const Stream<double>.empty();

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start() async {}

  @override
  Future<String?> stop() async => '/tmp/fake.wav';

  @override
  Future<void> clear() async {}

  @override
  Future<void> dispose() async {}
}

SpeakingRepository _makeTestSpeakingRepo() => ApiSpeakingRepository(
  ApiClient(config: AppConfig(), store: MemoryTokenStore('r')),
);

LevelUpSession _makeSession(
  String status, {
  String id = 'session-1',
  double? overallScore,
  bool speakingProcessing = false,
}) {
  final now = DateTime.now().toUtc();
  return LevelUpSession(
    id: id,
    fromCefr: 'A2',
    toCefr: 'B1',
    triggerType: 'MILESTONE_PROGRESS',
    status: status,
    overallScore: overallScore,
    passThreshold: 70,
    startedAt: now,
    expiresAt: now.add(const Duration(days: 7)),
    stages: [
      for (final skill in ['READING', 'LISTENING', 'SPEAKING', 'WRITING'])
        LevelUpStage(
          id: 'st-$skill',
          skill: skill,
          status: status == 'PASSED'
              ? 'PASSED'
              : (skill == 'SPEAKING' && speakingProcessing
                    ? 'IN_PROGRESS'
                    : 'PENDING'),
          attemptsUsed: status == 'PASSED' ? 1 : 0,
          maxAttempts: 2,
          canRetry: false,
          score: status == 'PASSED' ? 80 : null,
          passed: status == 'PASSED' ? true : null,
          passThreshold: skill == 'SPEAKING' ? 65 : 70,
          floorThreshold: skill == 'SPEAKING' || skill == 'WRITING' ? 55 : 60,
          timeLimitSeconds:
              skill == 'READING' || skill == 'LISTENING' ? 600 : null,
          speakingPrompt: skill == 'SPEAKING' && speakingProcessing
              ? const LevelUpPublicSpeakingPrompt(
                  promptId: 'sp-1',
                  code: 'SP_A2_01',
                  title: 'Describe your weekend',
                  text: 'Talk about what you usually do on weekends.',
                  hints: ['Activities', 'Who you meet'],
                  maxDurationSeconds: 60,
                )
              : null,
          speakingProcessing: skill == 'SPEAKING' && speakingProcessing,
        ),
    ],
  );
}

void main() {
  test(
    'raising the CEFR target preserves the current daily preferences',
    () async {
      final api = FakeApi(
        dailyGoalMinutes: 45,
        preferredKinds: ['WRITING', 'LISTENING'],
      );
      await ApiLevelUpRepository(api).updateTargetCefr('B2');
      expect(api.profile['targetCefr'], 'B2');
      expect(api.profile['dailyGoalMinutes'], 45);
      expect(api.profile['preferredKinds'], ['WRITING', 'LISTENING']);
    },
  );

  test('parses LEVEL_UP notification enums cleanly', () {
    expect(
      AppNotificationType.fromApi('LEVEL_UP_READY'),
      AppNotificationType.levelUpReady,
    );
    expect(
      AppNotificationType.fromApi('LEVEL_UP_PASSED'),
      AppNotificationType.levelUpPassed,
    );
    expect(
      AppNotificationTargetType.fromApi('LEVEL_UP'),
      AppNotificationTargetType.levelUp,
    );
  });

  testWidgets('Home card & Hub render 4 modular stages cleanly on narrow screens', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _FakeLevelUpRepository(
      initialOverview: const LevelUpOverview(
        currentCefr: 'A2',
        nextCefr: 'B1',
        targetCefr: 'B1',
        milestoneProgress: LevelUpMilestoneProgress(
          cefrLevel: 'A2',
          completedLessons: 8,
          totalLessons: 10,
          ratio: 0.8,
          isReady: true,
        ),
        eligible: true,
        reasonCode: 'MILESTONE_READY',
        recommendedTriggerType: 'MILESTONE_PROGRESS',
        cooldownWaived: false,
      ),
    );
    final controller = LevelUpController(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LevelUpHubPage(
          controller: controller,
          speakingRepository: _makeTestSpeakingRepo(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('levelUpStartSessionBtn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('levelUpStartSessionBtn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('levelUpStageCard_READING')), findsOneWidget);
    expect(find.byKey(const Key('levelUpStageCard_LISTENING')), findsOneWidget);
    expect(find.byKey(const Key('levelUpStageCard_SPEAKING')), findsOneWidget);
    expect(find.byKey(const Key('levelUpStageCard_WRITING')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MCQ stage displays 10-question progress & server countdown timer', (
    tester,
  ) async {
    final repo = _FakeLevelUpRepository(
      initialOverview: const LevelUpOverview(
        currentCefr: 'A2',
        nextCefr: 'B1',
        targetCefr: 'B1',
        eligible: true,
        reasonCode: 'FAST_TRACK_AVAILABLE',
        cooldownWaived: false,
      ),
    );
    final controller = LevelUpController(repository: repo);
    await controller.startStage('session-1', 'READING');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LevelUpMcqStagePage(
          controller: controller,
          sessionId: 'session-1',
          skill: 'READING',
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('levelUpMcqTimer')), findsOneWidget);
    expect(find.text('Câu 1/10'), findsOneWidget);
    await tester.tap(find.text('Learning'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('levelUpMcqSubmitBtn')));
    await tester.pump();
    expect(repo.answerCalls, 1);
  });

  testWidgets('Writing stage enforces 30-word gate and MilestoneBanner renders cleanly', (
    tester,
  ) async {
    final repo = _FakeLevelUpRepository(
      initialOverview: const LevelUpOverview(
        currentCefr: 'A2',
        nextCefr: 'B1',
        targetCefr: 'B1',
        eligible: true,
        reasonCode: 'MILESTONE_READY',
        cooldownWaived: false,
      ),
    );
    final controller = LevelUpController(repository: repo);
    await controller.startStage('session-1', 'WRITING');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LevelUpWritingStagePage(
          controller: controller,
          sessionId: 'session-1',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('0 / 30+ từ'), findsOneWidget);
    final thirtyWords = List.generate(32, (i) => 'word$i').join(' ');
    await tester.enterText(find.byKey(const Key('levelUpWritingInput')), thirtyWords);
    await tester.pump();
    expect(find.text('32 / 30+ từ'), findsOneWidget);
    final submitBtn = find.byKey(const Key('levelUpWritingSubmitBtn'));
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pump();
    expect(repo.writeCalls, 1);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: LevelUpHomeCard(
              banner: const LevelUpBannerInfo(
                status: 'MILESTONE_READY',
                fromCefr: 'A2',
                toCefr: 'B1',
                completedLessons: 8,
                totalLessons: 10,
              ),
              onOpenHub: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('levelUpHomeCard')), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LevelUpResultPage(session: _makeSession('PASSED', overallScore: 80)),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('levelUpResultBanner')), findsOneWidget);
  });

  testWidgets(
    'Speaking stage stops polling, clears spinner, and shows error on syncSpeaking failure',
    (tester) async {
      final processingSession = _makeSession(
        'IN_PROGRESS',
        speakingProcessing: true,
      );
      final repo = _FakeLevelUpRepository(
        initialOverview: LevelUpOverview(
          currentCefr: 'A2',
          nextCefr: 'B1',
          targetCefr: 'B1',
          eligible: false,
          reasonCode: 'ACTIVE_SESSION_EXISTS',
          cooldownWaived: false,
          activeSession: processingSession,
        ),
        onGetSession: (_) async => processingSession,
        onSyncSpeaking: (_) async =>
            throw const ApiFailure('AI speaking scoring failed'),
      );
      final controller = LevelUpController(repository: repo)
        ..session = processingSession;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LevelUpSpeakingStagePage(
            controller: controller,
            sessionId: processingSession.id,
            speakingRepository: _makeTestSpeakingRepo(),
            recorder: _FakeSpeakingRecorder(),
          ),
        ),
      );
      await tester.pump();

      // Initially polling with spinner while speakingProcessing == true.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(const Key('levelUpSpeakingRecordBtn')), findsNothing);

      // Advance past the 3s polling interval so syncSpeaking triggers and fails.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(repo.syncSpeakingCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('levelUpSpeakingRecordBtn')), findsOneWidget);
      expect(find.text('AI speaking scoring failed'), findsWidgets);

      // Polling must stay stopped across further timer ticks.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(repo.syncSpeakingCalls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'LevelUpController fires onPromoted only once per session id across refreshes',
    () async {
      final promotedIds = <String>[];
      final repo = _FakeLevelUpRepository(
        initialOverview: const LevelUpOverview(
          currentCefr: 'A2',
          nextCefr: 'B1',
          targetCefr: 'B1',
          eligible: true,
          reasonCode: 'MILESTONE_READY',
          cooldownWaived: false,
        ),
        onGetSession: (sessionId) async =>
            _makeSession('PASSED', id: sessionId, overallScore: 82),
      );
      final controller = LevelUpController(
        repository: repo,
        onPromoted: (promoted) async {
          promotedIds.add(promoted.id);
        },
      );

      await controller.submitWriting('session-1', essay: 'Sample passed essay');
      expect(promotedIds, ['session-1']);

      await controller.refreshSession('session-1');
      await controller.refreshSession('session-1');
      expect(promotedIds, ['session-1']);

      await controller.refreshSession('session-2');
      await controller.refreshSession('session-2');
      expect(promotedIds, ['session-1', 'session-2']);
    },
  );

  testWidgets(
    'ProfilePage integrates Level-Up CTA inside cefrOverviewCard on standard & narrow viewports and handles MAX_LEVEL',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = FakeApi(signedIn: true, completed: true, targetCefr: 'B2');
      final session = SessionController(api);
      await session.initialize();

      var openedLevelUp = 0;
      final levelUpController = LevelUpController(
        repository: _FakeLevelUpRepository(
          initialOverview: const LevelUpOverview(
            currentCefr: 'B1',
            nextCefr: 'B2',
            targetCefr: 'B2',
            eligible: true,
            reasonCode: 'MILESTONE_READY',
            cooldownWaived: false,
            milestoneProgress: LevelUpMilestoneProgress(
              cefrLevel: 'B1',
              completedLessons: 16,
              totalLessons: 18,
              ratio: 0.89,
              isReady: true,
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ProfilePage(
            session: session,
            levelUpController: levelUpController,
            onOpenLevelUp: () => openedLevelUp++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('cefrOverviewCard')),
          matching: find.byKey(const Key('profileLevelUpSection')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('profileLevelUpButton')), findsOneWidget);
      expect(find.text('Đánh giá nâng bậc B1 → B2'), findsOneWidget);
      expect(find.byKey(const Key('retakePlacementButton')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('retakePlacementButton'))).height,
        greaterThanOrEqualTo(48),
      );

      await tester.ensureVisible(find.byKey(const Key('profileLevelUpButton')));
      await tester.tap(find.byKey(const Key('profileLevelUpButton')));
      await tester.pumpAndSettle();
      expect(openedLevelUp, 1);

      // Standard viewport (390x844) + C2 MAX_LEVEL badge.
      tester.view.physicalSize = const Size(390, 844);
      final c2Api = FakeApi(
        signedIn: true,
        completed: true,
        targetCefr: 'C2',
      );
      final c2Session = SessionController(c2Api);
      await c2Session.initialize();
      c2Session.applyCurrentCefr('C2');

      final c2Controller = LevelUpController(
        repository: _FakeLevelUpRepository(
          initialOverview: const LevelUpOverview(
            currentCefr: 'C2',
            nextCefr: null,
            targetCefr: 'C2',
            eligible: false,
            reasonCode: 'MAX_LEVEL',
            cooldownWaived: false,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('c2-profile'),
          theme: AppTheme.lightTheme,
          home: ProfilePage(
            session: c2Session,
            levelUpController: c2Controller,
            onOpenLevelUp: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profileLevelUpMaxBadge')), findsOneWidget);
      expect(find.byKey(const Key('profileLevelUpButton')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
