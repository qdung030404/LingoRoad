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

import {
  buildLevelUpTestService as buildService,
  LEVEL_UP_TEST_SESSION_ID as sessionId,
  LEVEL_UP_TEST_USER_ID as userId,
  makeBaseStages,
} from './level-up.test-helper';

describe('LevelUpService', () => {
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

});
