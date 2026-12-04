import {
  BadRequestException,
  ConflictException,
  ServiceUnavailableException,
} from '@nestjs/common';
import {
  AssessmentSkill,
  CefrLevel,
  CefrLevelSource,
  LevelUpSessionStatus,
  LevelUpStage,
  LevelUpStageStatus,
  LevelUpTriggerType,
} from '@prisma/client';
import { LevelUpService } from './level-up.service';
import { LevelUpStageHelper } from './level-up-stage.helper';
import { EvaluationLevelStatus } from '../ml/dto/evaluate-cefr-writing.dto';

function makeBaseStages(sessionId: string): LevelUpStage[] {
  return [
    {
      id: 'st-read',
      sessionId,
      skill: AssessmentSkill.READING,
      status: LevelUpStageStatus.PENDING,
      attemptsUsed: 0,
      maxAttempts: 2,
      score: null,
      passed: null,
      timeLimitSeconds: 600,
      statePayload: null,
      resultPayload: null,
      startedAt: null,
      expiresAt: null,
      completedAt: null,
      updatedAt: new Date(),
    },
    {
      id: 'st-list',
      sessionId,
      skill: AssessmentSkill.LISTENING,
      status: LevelUpStageStatus.PENDING,
      attemptsUsed: 0,
      maxAttempts: 2,
      score: null,
      passed: null,
      timeLimitSeconds: 600,
      statePayload: null,
      resultPayload: null,
      startedAt: null,
      expiresAt: null,
      completedAt: null,
      updatedAt: new Date(),
    },
    {
      id: 'st-speak',
      sessionId,
      skill: AssessmentSkill.SPEAKING,
      status: LevelUpStageStatus.PENDING,
      attemptsUsed: 0,
      maxAttempts: 2,
      score: null,
      passed: null,
      timeLimitSeconds: null,
      statePayload: null,
      resultPayload: null,
      startedAt: null,
      expiresAt: null,
      completedAt: null,
      updatedAt: new Date(),
    },
    {
      id: 'st-write',
      sessionId,
      skill: AssessmentSkill.WRITING,
      status: LevelUpStageStatus.PENDING,
      attemptsUsed: 0,
      maxAttempts: 2,
      score: null,
      passed: null,
      timeLimitSeconds: null,
      statePayload: null,
      resultPayload: null,
      startedAt: null,
      expiresAt: null,
      completedAt: null,
      updatedAt: new Date(),
    },
  ];
}

describe('LevelUpService', () => {
  const userId = '11111111-1111-4111-8111-111111111111';
  const sessionId = '22222222-2222-4222-8222-222222222222';

  function buildService(overrides?: {
    activeSession?: any;
    evaluateWritingMock?: jest.Mock;
    speakingDetailMock?: jest.Mock;
  }) {
    let currentSession = overrides?.activeSession ?? null;

    const prisma: any = {
      $executeRaw: jest.fn(async () => 1),
      $transaction: jest.fn(async (fn: any) => fn(prisma)),
      userProfile: {
        findUnique: jest.fn(async () => ({
          userId,
          currentCefr: CefrLevel.A2,
          currentCefrSource: CefrLevelSource.PLACEMENT,
          targetCefr: CefrLevel.B1,
        })),
        upsert: jest.fn(async ({ update }: any) => update),
      },
      placementSession: {
        findFirst: jest.fn(async () => ({ estimatedCefr: CefrLevel.A2 })),
      },
      learningLesson: {
        findMany: jest.fn(async () => [
          {
            id: 'l1',
            unitId: 'u-a2',
            kind: 'READING',
            grammarTopicId: null,
            grammarTopic: null,
          },
        ]),
      },
      learningUnit: {
        findMany: jest.fn(async () => [
          { id: 'u-a2', cefrLevel: CefrLevel.A2 },
        ]),
      },
      learningAttempt: {
        findMany: jest.fn(async () => [{ lessonId: 'l1' }]),
      },
      levelUpSession: {
        findFirst: jest.fn(async ({ where }: any) => {
          if (where?.cooldownUntil) return null;
          if (where?.activeUserId === userId) {
            return currentSession?.activeUserId === userId
              ? currentSession
              : null;
          }
          if (where?.id === sessionId) return currentSession;
          return null;
        }),
        create: jest.fn(async ({ data }: any) => {
          currentSession = {
            id: sessionId,
            userId: data.userId,
            activeUserId: data.activeUserId,
            fromCefr: data.fromCefr,
            toCefr: data.toCefr,
            triggerType: data.triggerType,
            status: data.status,
            overallScore: null,
            cooldownUntil: null,
            cooldownWaived: data.cooldownWaived ?? false,
            startedAt: data.startedAt,
            expiresAt: data.expiresAt,
            completedAt: null,
            updatedAt: data.startedAt,
            stages: makeBaseStages(sessionId),
          };
          return currentSession;
        }),
        update: jest.fn(async ({ data }: any) => {
          currentSession = { ...currentSession, ...data };
          return currentSession;
        }),
      },
      levelUpStage: {
        update: jest.fn(async ({ where, data }: any) => {
          const idx = currentSession.stages.findIndex(
            (s: any) => s.id === where.id,
          );
          currentSession.stages[idx] = { ...currentSession.stages[idx], ...data };
          return currentSession.stages[idx];
        }),
      },
    };

    const stageHelper = new LevelUpStageHelper(prisma);
    const speakingService: any = {
      modeEnabled: jest.fn(() => true),
      detail: overrides?.speakingDetailMock ?? jest.fn(),
    };
    const writingUseCase: any = {
      execute:
        overrides?.evaluateWritingMock ??
        jest.fn(async () => ({
          levelEvaluation: {
            status: EvaluationLevelStatus.MEETS_EXPECTATIONS,
            summaryVi: 'Tốt',
            encouragementVi: 'Cố lên',
          },
          grammarChecklist: [],
          improvementSteps: [],
          feedback: [],
          overallCommentVi: 'Đạt B1',
        })),
    };
    const planningService: any = {
      syncSkillLevelFloor: jest.fn(async () => null),
      refreshTodayPlanIfExists: jest.fn(async () => undefined),
    };
    const notifications: any = {
      createNotification: jest.fn(async () => ({})),
    };

    const service = new LevelUpService(
      prisma,
      stageHelper,
      speakingService,
      writingUseCase,
      planningService,
      notifications,
    );

    return {
      service,
      prisma,
      planningService,
      notifications,
      getSession: () => currentSession,
    };
  }

  it('returns MILESTONE_READY overview and starts session with 4 stages & 600s MCQ limits', async () => {
    const { service } = buildService();
    const overview = await service.getOverview(userId);
    expect(overview.currentCefr).toBe(CefrLevel.A2);
    expect(overview.nextCefr).toBe(CefrLevel.B1);
    expect(overview.eligible).toBe(true);
    expect(overview.recommendedTriggerType).toBe(
      LevelUpTriggerType.MILESTONE_PROGRESS,
    );

    const session = await service.startSession(userId);
    expect(session.fromCefr).toBe(CefrLevel.A2);
    expect(session.toCefr).toBe(CefrLevel.B1);
    expect(session.stages).toHaveLength(4);
    expect(session.stages[0].timeLimitSeconds).toBe(600);
    expect(session.stages[1].timeLimitSeconds).toBe(600);
  });

  it('auto-finalizes timed-out Reading MCQ stage during reconciliation', async () => {
    const pastExpiresAt = new Date(Date.now() - 10_000);
    const stages = makeBaseStages(sessionId);
    stages[0] = {
      ...stages[0],
      status: LevelUpStageStatus.IN_PROGRESS,
      startedAt: new Date(pastExpiresAt.getTime() - 600_000),
      expiresAt: pastExpiresAt,
      statePayload: {
        theta: 0.1,
        totalItems: 10,
        currentItem: { id: 'q8' },
        presentedItemIds: ['q1', 'q2', 'q3', 'q4', 'q5', 'q6', 'q7', 'q8'],
        usedItemIdsHistory: ['q1', 'q2', 'q3', 'q4', 'q5', 'q6', 'q7', 'q8'],
        answers: Array.from({ length: 7 }, (_, i) => ({
          itemId: `q${i + 1}`,
          index: i,
          selectedOption: 'A',
          isCorrect: true,
          a: 1,
          b: 0,
          c: 0.25,
          prompt: `Q${i + 1}`,
          correctOption: 'A',
          explanation: 'ok',
        })),
      } as any,
    };

    const { service } = buildService({
      activeSession: {
        id: sessionId,
        userId,
        activeUserId: userId,
        fromCefr: CefrLevel.A2,
        toCefr: CefrLevel.B1,
        triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
        status: LevelUpSessionStatus.IN_PROGRESS,
        overallScore: null,
        cooldownUntil: null,
        cooldownWaived: false,
        startedAt: new Date(),
        expiresAt: new Date(Date.now() + 86_400_000),
        completedAt: null,
        updatedAt: new Date(),
        stages,
      },
    });

    const session = await service.getSession(userId, sessionId);
    const reading = session.stages.find((s) => s.skill === AssessmentSkill.READING)!;
    expect(reading.status).toBe(LevelUpStageStatus.PASSED);
    expect(reading.score).toBe(70);
    expect(reading.attemptsUsed).toBe(1);
    expect(reading.resultSummary?.timedOut).toBe(true);
  });

  it('preserves Writing stage attempts when AI service fails transiently, then promotes on success', async () => {
    const stages = makeBaseStages(sessionId);
    stages[0] = {
      ...stages[0],
      status: LevelUpStageStatus.PASSED,
      attemptsUsed: 1,
      score: 80,
      passed: true,
    } as any;
    stages[1] = {
      ...stages[1],
      status: LevelUpStageStatus.PASSED,
      attemptsUsed: 1,
      score: 70,
      passed: true,
    } as any;
    stages[2] = {
      ...stages[2],
      status: LevelUpStageStatus.PASSED,
      attemptsUsed: 1,
      score: 75,
      passed: true,
    } as any;
    stages[3] = {
      ...stages[3],
      status: LevelUpStageStatus.IN_PROGRESS,
      attemptsUsed: 0,
      startedAt: new Date(),
      statePayload: {
        prompt: {
          itemId: 'w-b1-1',
          title: 'Write',
          prompt: 'Prompt',
          targetGrammars: [],
          wordCountMin: 50,
          wordCountMax: 150,
        },
        usedItemIdsHistory: ['w-b1-1'],
      } as any,
    };

    const evalMock = jest
      .fn()
      .mockRejectedValueOnce(new Error('Gemini timeout'))
      .mockResolvedValueOnce({
        levelEvaluation: {
          status: EvaluationLevelStatus.MEETS_EXPECTATIONS,
          summaryVi: 'Tốt',
          encouragementVi: 'Tuyệt',
        },
        grammarChecklist: [],
        improvementSteps: [],
        feedback: [],
        overallCommentVi: 'Đạt B1',
      });

    const { service, prisma, planningService, notifications, getSession } =
      buildService({
        evaluateWritingMock: evalMock,
        activeSession: {
          id: sessionId,
          userId,
          activeUserId: userId,
          fromCefr: CefrLevel.A2,
          toCefr: CefrLevel.B1,
          triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
          status: LevelUpSessionStatus.IN_PROGRESS,
          overallScore: null,
          cooldownUntil: null,
          cooldownWaived: false,
          startedAt: new Date(),
          expiresAt: new Date(Date.now() + 86_400_000),
          completedAt: null,
          updatedAt: new Date(),
          stages,
        },
      });

    const essay = Array.from({ length: 40 }, () => 'word').join(' ');
    await expect(
      service.submitWritingStage(userId, sessionId, { essay }),
    ).rejects.toBeInstanceOf(ServiceUnavailableException);
    expect(getSession().stages[3].attemptsUsed).toBe(0);
    expect(getSession().stages[3].status).toBe(LevelUpStageStatus.IN_PROGRESS);

    const passedSession = await service.submitWritingStage(userId, sessionId, {
      essay,
    });
    expect(passedSession.status).toBe(LevelUpSessionStatus.PASSED);
    expect(passedSession.overallScore).toBe(75);
    expect(prisma.userProfile.upsert).toHaveBeenCalledWith(
      expect.objectContaining({
        update: expect.objectContaining({
          currentCefr: CefrLevel.B1,
          currentCefrSource: CefrLevelSource.LEVEL_UP_EXAM,
        }),
      }),
    );
    expect(planningService.syncSkillLevelFloor).toHaveBeenCalledWith(
      expect.anything(),
      userId,
      CefrLevel.B1,
      expect.any(Date),
    );
    expect(notifications.createNotification).toHaveBeenCalledTimes(1);
    expect(planningService.refreshTodayPlanIfExists).toHaveBeenCalledTimes(1);
  });

  it('rejects writing essays exceeding WRITING_MAX_WORD_COUNT and expired sessions before calling AI', async () => {
    const evalMock = jest.fn();
    const expiredStages = makeBaseStages(sessionId);
    expiredStages[3] = {
      ...expiredStages[3],
      status: LevelUpStageStatus.IN_PROGRESS,
      startedAt: new Date(Date.now() - 3_600_000),
      statePayload: {
        prompt: {
          itemId: 'w-b1-1',
          title: 'Write',
          prompt: 'Prompt',
          targetGrammars: [],
          wordCountMin: 50,
          wordCountMax: 150,
        },
        usedItemIdsHistory: ['w-b1-1'],
      } as any,
    };

    const { service } = buildService({
      evaluateWritingMock: evalMock,
      activeSession: {
        id: sessionId,
        userId,
        activeUserId: userId,
        fromCefr: CefrLevel.A2,
        toCefr: CefrLevel.B1,
        triggerType: LevelUpTriggerType.FAST_TRACK,
        status: LevelUpSessionStatus.IN_PROGRESS,
        overallScore: null,
        cooldownUntil: null,
        cooldownWaived: false,
        startedAt: new Date(Date.now() - 8 * 86_400_000),
        expiresAt: new Date(Date.now() - 60_000),
        completedAt: null,
        updatedAt: new Date(),
        stages: expiredStages,
      },
    });

    const tooLongEssay = Array.from({ length: 1501 }, () => 'word').join(' ');
    await expect(
      service.submitWritingStage(userId, sessionId, { essay: tooLongEssay }),
    ).rejects.toBeInstanceOf(BadRequestException);

    const normalEssay = Array.from({ length: 40 }, () => 'word').join(' ');
    await expect(
      service.submitWritingStage(userId, sessionId, { essay: normalEssay }),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(evalMock).not.toHaveBeenCalled();
  });

  it('does not report ACTIVE_SESSION_EXISTS in getOverview when timed-out 4th MCQ stage finalizes session as PASSED', async () => {
    const pastExpiresAt = new Date(Date.now() - 10_000);
    const stages = makeBaseStages(sessionId);
    stages[0] = {
      ...stages[0],
      status: LevelUpStageStatus.IN_PROGRESS,
      startedAt: new Date(pastExpiresAt.getTime() - 600_000),
      expiresAt: pastExpiresAt,
      statePayload: {
        theta: 0.2,
        totalItems: 10,
        currentItem: { id: 'q9' },
        presentedItemIds: ['q1', 'q2', 'q3', 'q4', 'q5', 'q6', 'q7', 'q8', 'q9'],
        usedItemIdsHistory: ['q1', 'q2', 'q3', 'q4', 'q5', 'q6', 'q7', 'q8', 'q9'],
        answers: Array.from({ length: 8 }, (_, i) => ({
          itemId: `q${i + 1}`,
          index: i,
          selectedOption: 'A',
          isCorrect: true,
          a: 1,
          b: 0,
          c: 0.25,
          prompt: `Q${i + 1}`,
          correctOption: 'A',
          explanation: 'ok',
        })),
      } as any,
    };
    stages[1] = {
      ...stages[1],
      status: LevelUpStageStatus.PASSED,
      attemptsUsed: 1,
      score: 80,
      passed: true,
    } as any;
    stages[2] = {
      ...stages[2],
      status: LevelUpStageStatus.PASSED,
      attemptsUsed: 1,
      score: 75,
      passed: true,
    } as any;
    stages[3] = {
      ...stages[3],
      status: LevelUpStageStatus.PASSED,
      attemptsUsed: 1,
      score: 75,
      passed: true,
    } as any;

    const { service } = buildService({
      activeSession: {
        id: sessionId,
        userId,
        activeUserId: userId,
        fromCefr: CefrLevel.A2,
        toCefr: CefrLevel.B1,
        triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
        status: LevelUpSessionStatus.IN_PROGRESS,
        overallScore: null,
        cooldownUntil: null,
        cooldownWaived: false,
        startedAt: new Date(),
        expiresAt: new Date(Date.now() + 86_400_000),
        completedAt: null,
        updatedAt: new Date(),
        stages,
      },
    });

    const overview = await service.getOverview(userId);
    expect(overview.activeSession).toBeNull();
    expect(overview.reasonCode).not.toBe('ACTIVE_SESSION_EXISTS');
    expect(overview.eligible).toBe(true);
  });

  it('handles Speaking PROCESSING, FAILED, and missing acousticOverall without consuming attempts, then scores COMPLETED', async () => {
    const startedAt = new Date(Date.now() - 10_000);
    const stages = makeBaseStages(sessionId);
    stages[2] = {
      ...stages[2],
      status: LevelUpStageStatus.IN_PROGRESS,
      attemptsUsed: 0,
      startedAt,
      statePayload: {
        prompt: {
          promptId: 'sp-1',
          code: 'SP_1',
          title: 'Daily Routine',
          text: 'Describe your routine',
          hints: [],
          maxDurationSeconds: 60,
        },
        usedPromptIdsHistory: ['sp-1'],
        pendingSubmissionId: null,
        scoredSubmissionIds: [],
      } as any,
    };

    const speakingDetailMock = jest
      .fn()
      .mockResolvedValueOnce({
        id: 'sub-proc',
        promptId: 'sp-1',
        status: 'PROCESSING',
        createdAt: new Date(),
        result: null,
      })
      .mockResolvedValueOnce({
        id: 'sub-proc',
        promptId: 'sp-1',
        status: 'FAILED',
        createdAt: new Date(),
        result: null,
      })
      .mockResolvedValueOnce({
        id: 'sub-nan',
        promptId: 'sp-1',
        status: 'COMPLETED',
        createdAt: new Date(),
        result: { overall: null },
      })
      .mockResolvedValueOnce({
        id: 'sub-ok',
        promptId: 'sp-1',
        status: 'COMPLETED',
        createdAt: new Date(),
        result: {
          overall: 74,
          transcript: 'I wake up early every day.',
          content: { status: 'succeeded', overall: 78 },
        },
      });

    const { service, getSession } = buildService({
      speakingDetailMock,
      activeSession: {
        id: sessionId,
        userId,
        activeUserId: userId,
        fromCefr: CefrLevel.A2,
        toCefr: CefrLevel.B1,
        triggerType: LevelUpTriggerType.FAST_TRACK,
        status: LevelUpSessionStatus.IN_PROGRESS,
        overallScore: null,
        cooldownUntil: null,
        cooldownWaived: false,
        startedAt,
        expiresAt: new Date(Date.now() + 86_400_000),
        completedAt: null,
        updatedAt: startedAt,
        stages,
      },
    });

    const procRes = await service.submitSpeakingStage(userId, sessionId, {
      submissionId: 'sub-proc',
    });
    expect(procRes.processing).toBe(true);
    expect(
      (getSession().stages[2].statePayload as any).pendingSubmissionId,
    ).toBe('sub-proc');
    expect(getSession().stages[2].attemptsUsed).toBe(0);

    await expect(service.syncSpeakingStage(userId, sessionId)).rejects.toBeInstanceOf(
      ServiceUnavailableException,
    );
    expect(
      (getSession().stages[2].statePayload as any).pendingSubmissionId,
    ).toBeNull();
    expect(getSession().stages[2].attemptsUsed).toBe(0);

    await expect(
      service.submitSpeakingStage(userId, sessionId, { submissionId: 'sub-nan' }),
    ).rejects.toBeInstanceOf(ServiceUnavailableException);
    expect(getSession().stages[2].attemptsUsed).toBe(0);

    const okRes = await service.submitSpeakingStage(userId, sessionId, {
      submissionId: 'sub-ok',
    });
    expect(okRes.processing).toBe(false);
    const speakingStage = okRes.session.stages.find(
      (s) => s.skill === AssessmentSkill.SPEAKING,
    )!;
    expect(speakingStage.status).toBe(LevelUpStageStatus.PASSED);
    expect(speakingStage.score).toBe(76);
    expect(speakingStage.attemptsUsed).toBe(1);
  });

  it('returns already-finalized PASSED session idempotently if concurrent Writing completion raced ahead', async () => {
    const stages = makeBaseStages(sessionId);
    for (let i = 0; i < 3; i++) {
      stages[i] = {
        ...stages[i],
        status: LevelUpStageStatus.PASSED,
        attemptsUsed: 1,
        score: 80,
        passed: true,
      } as any;
    }
    stages[3] = {
      ...stages[3],
      status: LevelUpStageStatus.IN_PROGRESS,
      attemptsUsed: 0,
      startedAt: new Date(),
      statePayload: {
        prompt: {
          itemId: 'w-b1-1',
          title: 'Write',
          prompt: 'Prompt',
          targetGrammars: [],
          wordCountMin: 50,
          wordCountMax: 150,
        },
        usedItemIdsHistory: ['w-b1-1'],
      } as any,
    };

    const sessionState: any = {
      id: sessionId,
      userId,
      activeUserId: userId,
      fromCefr: CefrLevel.A2,
      toCefr: CefrLevel.B1,
      triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
      status: LevelUpSessionStatus.IN_PROGRESS,
      overallScore: null,
      cooldownUntil: null,
      cooldownWaived: false,
      startedAt: new Date(),
      expiresAt: new Date(Date.now() + 86_400_000),
      completedAt: null,
      updatedAt: new Date(),
      stages,
    };

    const evalMock = jest.fn(async () => {
      // Simulate another concurrent request finalizing the session while AI was running
      sessionState.status = LevelUpSessionStatus.PASSED;
      sessionState.activeUserId = null;
      sessionState.overallScore = 78.8;
      sessionState.stages[3].status = LevelUpStageStatus.PASSED;
      sessionState.stages[3].score = 75;
      sessionState.stages[3].attemptsUsed = 1;
      return {
        levelEvaluation: {
          status: EvaluationLevelStatus.MEETS_EXPECTATIONS,
          summaryVi: 'Tốt',
          encouragementVi: 'Tuyệt',
        },
        grammarChecklist: [],
        improvementSteps: [],
        feedback: [],
        overallCommentVi: 'Đạt B1',
      };
    });

    const { service } = buildService({
      activeSession: sessionState,
      evaluateWritingMock: evalMock,
    });

    const essay = Array.from({ length: 40 }, () => 'word').join(' ');
    const res = await service.submitWritingStage(userId, sessionId, { essay });
    expect(res.status).toBe(LevelUpSessionStatus.PASSED);
    expect(res.overallScore).toBe(78.8);
  });

  it('rejects answerMcq and timeoutMcqStage on closed (ABANDONED/EXPIRED) sessions', async () => {
    const stages = makeBaseStages(sessionId);
    stages[0] = {
      ...stages[0],
      status: LevelUpStageStatus.IN_PROGRESS,
      startedAt: new Date(Date.now() - 60_000),
      expiresAt: new Date(Date.now() - 10_000),
      statePayload: {
        theta: 0,
        totalItems: 10,
        currentItem: {
          id: 'item-1',
          index: 1,
          prompt: 'Q1',
          options: ['A', 'B', 'C', 'D'],
          audioUrl: null,
        },
        presentedItemIds: ['item-1'],
        usedItemIdsHistory: ['item-1'],
        answers: [],
      } as any,
    };

    const closedSession: any = {
      id: sessionId,
      userId,
      activeUserId: null,
      fromCefr: CefrLevel.A2,
      toCefr: CefrLevel.B1,
      triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
      status: LevelUpSessionStatus.ABANDONED,
      overallScore: null,
      cooldownUntil: null,
      cooldownWaived: false,
      startedAt: new Date(Date.now() - 120_000),
      expiresAt: new Date(Date.now() + 86_400_000),
      completedAt: new Date(),
      updatedAt: new Date(),
      stages,
    };

    const { service } = buildService({ activeSession: closedSession });

    await expect(
      service.answerMcq(userId, sessionId, AssessmentSkill.READING, {
        itemId: 'item-1',
        selectedOption: 'A',
      }),
    ).rejects.toThrow(ConflictException);

    await expect(
      service.timeoutMcqStage(userId, sessionId, AssessmentSkill.READING),
    ).rejects.toThrow(ConflictException);
  });

  it('prevents stale Attempt 1 Writing result from overwriting Attempt 2 after retry', async () => {
    const stages = makeBaseStages(sessionId);
    stages[3] = {
      ...stages[3],
      status: LevelUpStageStatus.IN_PROGRESS,
      attemptsUsed: 0,
      startedAt: new Date(Date.now() - 60_000),
      statePayload: {
        prompt: {
          itemId: 'w-b1-1',
          title: 'Essay 1',
          promptText: 'Write 1',
          minWords: 30,
          maxWords: 200,
          targetGrammars: [],
        },
        usedItemIdsHistory: ['w-b1-1'],
      } as any,
    };

    const sessionState: any = {
      id: sessionId,
      userId,
      activeUserId: userId,
      fromCefr: CefrLevel.A2,
      toCefr: CefrLevel.B1,
      triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
      status: LevelUpSessionStatus.IN_PROGRESS,
      overallScore: null,
      cooldownUntil: null,
      cooldownWaived: false,
      startedAt: new Date(),
      expiresAt: new Date(Date.now() + 86_400_000),
      completedAt: null,
      updatedAt: new Date(),
      stages,
    };

    const evalMock = jest.fn(async () => {
      // Simulate Attempt 1 failing and user starting Attempt 2 while AI was running
      sessionState.stages[3] = {
        ...sessionState.stages[3],
        status: LevelUpStageStatus.IN_PROGRESS,
        attemptsUsed: 1,
        startedAt: new Date(),
        statePayload: {
          prompt: {
            itemId: 'w-b1-2',
            title: 'Essay 2',
            promptText: 'Write 2',
            minWords: 30,
            maxWords: 200,
            targetGrammars: [],
          },
          usedItemIdsHistory: ['w-b1-1', 'w-b1-2'],
        },
      };
      return {
        levelEvaluation: {
          status: EvaluationLevelStatus.MEETS_EXPECTATIONS,
          summaryVi: 'Tốt',
          encouragementVi: 'Tuyệt',
        },
        grammarChecklist: [],
        improvementSteps: [],
        feedback: [],
        overallCommentVi: 'Đạt B1',
      };
    });

    const { service, prisma } = buildService({
      activeSession: sessionState,
      evaluateWritingMock: evalMock,
    });

    const essay = Array.from({ length: 40 }, () => 'word').join(' ');
    const res = await service.submitWritingStage(userId, sessionId, { essay });
    const writingStage = res.stages.find(
      (s) => s.skill === AssessmentSkill.WRITING,
    );
    expect(writingStage?.attemptsUsed).toBe(1);
    expect(writingStage?.writingPrompt?.itemId).toBe('w-b1-2');
    expect(prisma.levelUpStage.update).not.toHaveBeenCalled();
  });

  it('rejects CREATED speaking submission with ConflictException instead of 503', async () => {
    const stages = makeBaseStages(sessionId);
    stages[2] = {
      ...stages[2],
      status: LevelUpStageStatus.IN_PROGRESS,
      startedAt: new Date(Date.now() - 30_000),
      statePayload: {
        prompt: {
          promptId: 'sp-1',
          promptText: 'Talk about hobbies',
          sampleText: null,
          maxSeconds: 60,
        },
        pendingSubmissionId: null,
        scoredSubmissionIds: [],
      } as any,
    };

    const sessionState: any = {
      id: sessionId,
      userId,
      activeUserId: userId,
      fromCefr: CefrLevel.A2,
      toCefr: CefrLevel.B1,
      triggerType: LevelUpTriggerType.MILESTONE_PROGRESS,
      status: LevelUpSessionStatus.IN_PROGRESS,
      overallScore: null,
      cooldownUntil: null,
      cooldownWaived: false,
      startedAt: new Date(),
      expiresAt: new Date(Date.now() + 86_400_000),
      completedAt: null,
      updatedAt: new Date(),
      stages,
    };

    const speakingDetailMock = jest.fn(async () => ({
      id: 'sub-created',
      promptId: 'sp-1',
      status: 'CREATED',
      createdAt: new Date(),
      result: null,
    }));

    const { service } = buildService({
      activeSession: sessionState,
      speakingDetailMock,
    });

    await expect(
      service.submitSpeakingStage(userId, sessionId, {
        submissionId: 'sub-created',
      }),
    ).rejects.toThrow(ConflictException);
  });
});
