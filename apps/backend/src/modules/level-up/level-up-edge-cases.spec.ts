import { ConflictException, ServiceUnavailableException } from '@nestjs/common';
import {
  AssessmentSkill,
  CefrLevel,
  LevelUpSessionStatus,
  LevelUpStageStatus,
  LevelUpTriggerType,
} from '@prisma/client';
import { EvaluationLevelStatus } from '../ml/dto/evaluate-cefr-writing.dto';
import {
  buildLevelUpTestService as buildService,
  LEVEL_UP_TEST_SESSION_ID as sessionId,
  LEVEL_UP_TEST_USER_ID as userId,
  makeBaseStages,
} from './level-up.test-helper';

describe('LevelUpService edge cases & concurrency', () => {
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
