import { CefrLevel, LearningKind } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { DAY_MS } from './planning.helpers';
import { learningDayStart, WRITING_HISTORY_RECEIPT_ID } from './planning.service';

export type MockDbOverrides = {
  profile?: Record<string, unknown> | null;
  plans?: Array<{ date: string; dailyGoalMinutes: number }>;
  firstSession?: { anchorAt: Date } | null;
  activeSessions?: Array<{ anchorAt: Date }>;
  activeSecondsByIdx?: Record<number, number>;
  completedAttempts?: Array<{
    id: string;
    lessonId: string;
    correctCount: number | null;
    totalQuestions: number;
    submittedAt: Date | null;
    historyHiddenAt: Date | null;
    lessonSnapshot: Record<string, unknown>;
  }>;
  publishedLessons?: Array<{
    id: string;
    unitId: string | null;
    kind: LearningKind;
    title: string;
    grammarTopicId: string | null;
    grammarTopic?: { cefrLevel: CefrLevel } | null;
  }>;
  units?: Array<{ id: string; cefrLevel: CefrLevel }>;
  readingSkillLevel?: { cefrLevel: CefrLevel } | null;
  vocabWords?: Array<{ learningState: string }>;
  vocabReviewAttempts?: Array<{
    id: string;
    submittedAt: Date | null;
    updatedAt: Date;
    deckSnapshot: Record<string, unknown>;
    items?: Array<{
      state: string;
      rating: string | null;
      isCorrect: boolean | null;
    }>;
  }>;
  speakingSubmissions?: Array<{
    id: string;
    promptSnapshot: Record<string, unknown>;
    result: Record<string, unknown> | null;
    completedAt: Date | null;
    createdAt: Date;
    historyHiddenAt: Date | null;
  }>;
  voiceConversations?: Array<{
    id: string;
    topicSnapshot: Record<string, unknown>;
    assessment: Record<string, unknown> | null;
    endedAt: Date | null;
    historyHiddenAt: Date | null;
    historyStatus?: string;
  }>;
  writingHistory?: Record<string, string>;
  writingItems?: Array<{
    id: string;
    externalId: string | null;
    skillCode: string;
    cefrLevel: CefrLevel;
    prompt: string;
    createdAt: Date;
    group: { title: string | null } | null;
  }>;
};

export function createMockPrisma(overrides: MockDbOverrides = {}): PrismaService {
  const defaultProfile = {
    userId: 'user-1',
    dailyGoalMinutes: 15,
    targetCefr: CefrLevel.B1,
    preferredKinds: [LearningKind.READING, LearningKind.GRAMMAR],
    preferencesVersion: 1,
    learningPurpose: null,
  };
  const profile =
    overrides.profile === undefined ? defaultProfile : overrides.profile;
  const activeRows = Object.entries(overrides.activeSecondsByIdx ?? {}).map(
    ([idx, seconds]) => ({ idx: Number(idx), seconds }),
  );

  const db = {
    userProfile: {
      findUnique: jest.fn(async () => profile),
    },
    learningDayPlan: {
      findMany: jest.fn(async () => overrides.plans ?? []),
    },
    learningActivitySession: {
      findFirst: jest.fn(async () => overrides.firstSession ?? null),
      findMany: jest.fn(async () => overrides.activeSessions ?? []),
    },
    learningAttempt: {
      findMany: jest.fn(async () => overrides.completedAttempts ?? []),
    },
    learningLesson: {
      findMany: jest.fn(async () => overrides.publishedLessons ?? []),
    },
    learningUnit: {
      findMany: jest.fn(async () => overrides.units ?? []),
    },
    learningSkillLevel: {
      findUnique: jest.fn(async () => overrides.readingSkillLevel ?? null),
    },
    vocabularyWord: {
      findMany: jest.fn(async () => overrides.vocabWords ?? []),
    },
    vocabularyReviewAttempt: {
      findMany: jest.fn(async () => overrides.vocabReviewAttempts ?? []),
    },
    speakingSubmission: {
      findMany: jest.fn(async () => overrides.speakingSubmissions ?? []),
    },
    voiceConversation: {
      findMany: jest.fn(async () => overrides.voiceConversations ?? []),
    },
    vocabularyCommandReceipt: {
      findUnique: jest.fn(
        async (args: { where: { userId_commandId: { commandId: string } } }) => {
          if (
            args.where.userId_commandId.commandId === WRITING_HISTORY_RECEIPT_ID &&
            overrides.writingHistory
          ) {
            return { result: { completedByItem: overrides.writingHistory } };
          }
          return null;
        },
      ),
    },
    assessmentItem: {
      findMany: jest.fn(async () => overrides.writingItems ?? []),
    },
    $queryRaw: jest.fn(async () => activeRows),
  };

  return db as unknown as PrismaService;
}
