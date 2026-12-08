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

export const LEVEL_UP_TEST_USER_ID = '11111111-1111-4111-8111-111111111111';
export const LEVEL_UP_TEST_SESSION_ID = '22222222-2222-4222-8222-222222222222';

export function makeBaseStages(sessionId: string): LevelUpStage[] {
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


export function buildLevelUpTestService(overrides?: {
  activeSession?: any;
  evaluateWritingMock?: jest.Mock;
  speakingDetailMock?: jest.Mock;
}) {
  const userId = LEVEL_UP_TEST_USER_ID;
  const sessionId = LEVEL_UP_TEST_SESSION_ID;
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
