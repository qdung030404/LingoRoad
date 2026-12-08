import { NotFoundException } from '@nestjs/common';
import { CefrLevel, LearningKind } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import {
  computeVietnamStreak,
  ProgressExtendedResponse,
} from './planning-progress-extended.helper';
import { PlanningController } from './planning.controller';
import { DAY_MS } from './planning.helpers';
import {
  learningDate,
  learningDayStart,
  PlanningService,
  WRITING_HISTORY_RECEIPT_ID,
} from './planning.service';

type MockDbOverrides = {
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

function createMockPrisma(overrides: MockDbOverrides = {}): PrismaService {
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

describe('PlanningService.progressExtended() & GET /learning/progress/extended', () => {
  const fixedNow = new Date('2026-12-03T06:30:00.000Z'); // 13:30:00+07:00 VN -> today = 2026-12-03
  const todayVn = learningDate(fixedNow); // '2026-12-03'
  const todayStartUtc = learningDayStart(todayVn); // '2026-12-02T17:00:00.000Z'

  it('builds 28 Vietnam-timezone days, respects midnight boundary, timeMeasured, and 4 contiguous 7-day weeks', async () => {
    // Tracking started 5 days ago ('2026-11-28') -> indices 0..21 have timeMeasured=false, 22..27 have timeMeasured=true
    const firstAnchor = new Date(todayStartUtc.getTime() - 5 * DAY_MS + 3600000); // 2026-11-28 01:00 VN
    const prisma = createMockPrisma({
      profile: {
        userId: 'user-1',
        dailyGoalMinutes: 15,
        targetCefr: CefrLevel.B2,
        preferredKinds: [LearningKind.READING],
        preferencesVersion: 1,
      },
      firstSession: { anchorAt: firstAnchor },
      plans: [
        { date: '2026-11-29', dailyGoalMinutes: 10 },
        { date: '2026-12-02', dailyGoalMinutes: 20 },
      ],
      activeSecondsByIdx: {
        22: 900, // 2026-11-28 (15m, no plan -> dailyGoalMinutes null, goalMet false)
        23: 600, // 2026-11-29 (10m, plan 10m -> goalMet true)
        26: 1140, // 2026-12-02 (19m, plan 20m -> goalMet false)
        27: 1080, // 2026-12-03 today (18m, fallback profile 15m -> goalMet true)
      },
      completedAttempts: [
        // 1ms BEFORE Vietnam midnight -> belongs to '2026-12-02' (index 26)
        {
          id: 'att-pre-midnight',
          lessonId: 'les-r1',
          correctCount: 8,
          totalQuestions: 10,
          submittedAt: new Date(todayStartUtc.getTime() - 1),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Đọc trước nửa đêm', cefrLevel: 'B1' },
        },
        // Exact Vietnam midnight -> belongs to '2026-12-03' (index 27)
        {
          id: 'att-midnight-1',
          lessonId: 'les-r2',
          correctCount: 9,
          totalQuestions: 10,
          submittedAt: todayStartUtc,
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Đọc đúng nửa đêm', cefrLevel: 'B1' },
        },
        // Second attempt on same lesson today -> completedLessonCount = 1, completedAttemptCount = 2
        {
          id: 'att-midnight-2',
          lessonId: 'les-r2',
          correctCount: 10,
          totalQuestions: 10,
          submittedAt: new Date(todayStartUtc.getTime() + 1800000),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Đọc đúng nửa đêm', cefrLevel: 'B1' },
        },
      ],
    });

    const service = new PlanningService(prisma);
    const res = await service.progressExtended('user-1', fixedNow);

    expect(res.days28).toHaveLength(28);
    expect(res.days28[0].date).toBe('2026-11-06');
    expect(res.days28[27].date).toBe('2026-12-03');

    // timeMeasured strictly follows first != null && learningDate(first.anchorAt) <= date
    expect(res.days28[21]).toMatchObject({
      date: '2026-11-27',
      timeMeasured: false,
      activeSeconds: 0,
      hasActivity: false,
    });
    expect(res.days28[22]).toMatchObject({
      date: '2026-11-28',
      timeMeasured: true,
      dailyGoalMinutes: null,
      activeSeconds: 900,
      goalMet: false,
      hasActivity: true,
    });
    expect(res.days28[23]).toMatchObject({
      date: '2026-11-29',
      dailyGoalMinutes: 10,
      activeSeconds: 600,
      goalMet: true,
      hasActivity: true,
    });
    expect(res.days28[26]).toMatchObject({
      date: '2026-12-02',
      dailyGoalMinutes: 20,
      activeSeconds: 1140,
      goalMet: false,
      completedLessonCount: 1,
      completedAttemptCount: 1,
      hasActivity: true,
    });
    expect(res.days28[27]).toMatchObject({
      date: '2026-12-03',
      dailyGoalMinutes: 15,
      activeSeconds: 1080,
      goalMet: true,
      completedLessonCount: 1,
      completedAttemptCount: 2,
      hasActivity: true,
      timeMeasured: true,
    });

    // weeks4 verification
    expect(res.weeks4).toHaveLength(4);
    expect(res.weeks4.map((w) => [w.key, w.startDate, w.endDate])).toEqual([
      ['W1', '2026-11-06', '2026-11-12'],
      ['W2', '2026-11-13', '2026-11-19'],
      ['W3', '2026-11-20', '2026-11-26'],
      ['W4', '2026-11-27', '2026-12-03'],
    ]);
    expect(res.weeks4[0]).toMatchObject({
      activeSeconds: 0,
      goalMinutes: 105, // 7 * 15
      activeDays: 0,
      completedLessonCount: 0,
      avgMinutesPerDay: 0,
    });
    // W4: activeSeconds = 900 + 600 + 1140 + 1080 = 3720s (62m) across 6 measured days -> round(62 / 6) = 10
    // goalMinutes = 15 (27) + 15 (28) + 10 (29) + 15 (30) + 15 (01) + 20 (02) + 15 (03) = 105
    expect(res.weeks4[3]).toEqual({
      key: 'W4',
      startDate: '2026-11-27',
      endDate: '2026-12-03',
      activeSeconds: 3720,
      goalMinutes: 105,
      activeDays: 4,
      completedLessonCount: 2,
      avgMinutesPerDay: 10,
    });
  });

  it('computes currentDays and longestDays Vietnam streaks across all activity sources including grace day and broken streaks', async () => {
    // Pure streak helper edge cases
    expect(computeVietnamStreak(new Set(), '2026-12-03')).toEqual({
      currentDays: 0,
      longestDays: 0,
    });
    // Grace day: active yesterday + day before, not yet today -> currentDays = 2
    expect(
      computeVietnamStreak(
        new Set(['2026-11-01', '2026-11-02', '2026-11-03', '2026-11-04', '2026-12-01', '2026-12-02']),
        '2026-12-03',
      ),
    ).toEqual({
      currentDays: 2,
      longestDays: 4,
    });
    // Broken streak: last activity 2 days ago -> currentDays = 0
    expect(
      computeVietnamStreak(new Set(['2026-11-30', '2026-12-01']), '2026-12-03'),
    ).toEqual({
      currentDays: 0,
      longestDays: 2,
    });

    // End-to-end streak combining all 5 sources:
    // Historical 5-day streak: 2026-10-10 .. 2026-10-14 (from learningActivitySession)
    // Current 4-day streak:
    //   2026-11-30 -> vocabularyReviewAttempt
    //   2026-12-01 -> speakingSubmission
    //   2026-12-02 -> voiceConversation
    //   2026-12-03 -> learningAttempt
    const prisma = createMockPrisma({
      activeSessions: [
        { anchorAt: new Date('2026-10-10T02:00:00.000Z') },
        { anchorAt: new Date('2026-10-11T02:00:00.000Z') },
        { anchorAt: new Date('2026-10-12T02:00:00.000Z') },
        { anchorAt: new Date('2026-10-13T02:00:00.000Z') },
        { anchorAt: new Date('2026-10-14T02:00:00.000Z') },
      ],
      vocabReviewAttempts: [
        {
          id: 'vr-1',
          submittedAt: new Date('2026-11-30T05:00:00.000Z'),
          updatedAt: new Date('2026-11-30T05:00:00.000Z'),
          deckSnapshot: { name: 'Bộ từ A1' },
          items: [{ state: 'REVIEWED', rating: 'EASY', isCorrect: true }],
        },
      ],
      speakingSubmissions: [
        {
          id: 'sp-1',
          promptSnapshot: { title: 'Daily Routine' },
          result: { overall: 82 },
          completedAt: new Date('2026-12-01T04:00:00.000Z'),
          createdAt: new Date('2026-12-01T03:55:00.000Z'),
          historyHiddenAt: null,
        },
      ],
      voiceConversations: [
        {
          id: 'vc-1',
          topicSnapshot: { title: 'Coffee Shop' },
          assessment: { pronunciation: { overall: 78 } },
          endedAt: new Date('2026-12-02T04:00:00.000Z'),
          historyHiddenAt: null,
          historyStatus: 'SAVED',
        },
      ],
      completedAttempts: [
        {
          id: 'att-today',
          lessonId: 'les-1',
          correctCount: 4,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-03T03:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'GRAMMAR', title: 'Present Simple', cefrLevel: 'A1' },
        },
      ],
    });

    const service = new PlanningService(prisma);
    const res = await service.progressExtended('user-1', fixedNow);

    expect(res.streak).toEqual({ currentDays: 4, longestDays: 5 });
    // Non-attempt activities also mark days28.hasActivity = true
    expect(res.days28.find((d) => d.date === '2026-11-30')?.hasActivity).toBe(true);
    expect(res.days28.find((d) => d.date === '2026-12-01')?.hasActivity).toBe(true);
    expect(res.days28.find((d) => d.date === '2026-12-02')?.hasActivity).toBe(true);
    expect(res.days28.find((d) => d.date === '2026-12-03')?.hasActivity).toBe(true);
  });

  it('returns honest null averageScore for unpracticed skills and accurately aggregates all 6 skills', async () => {
    // 1) Beginner who only saved words (0 reviews) and completed 1 Reading attempt
    const beginnerPrisma = createMockPrisma({
      vocabWords: [{ learningState: 'NEEDS_REVIEW' }, { learningState: 'NEEDS_REVIEW' }],
      completedAttempts: [
        {
          id: 'att-r1',
          lessonId: 'les-r1',
          correctCount: 4,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-03T02:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Chào hỏi', cefrLevel: 'A1' },
        },
      ],
    });
    const beginnerRes = await new PlanningService(beginnerPrisma).progressExtended('user-1', fixedNow);

    expect(beginnerRes.skillStats).toEqual({
      READING: { attemptsCount: 1, averageScore: 80, latestCefr: 'A1' },
      LISTENING: { attemptsCount: 0, averageScore: null, latestCefr: null },
      GRAMMAR: { attemptsCount: 0, averageScore: null, latestCefr: null },
      VOCABULARY: { attemptsCount: 0, averageScore: null, latestCefr: null },
      SPEAKING: { attemptsCount: 0, averageScore: null, latestCefr: null },
      WRITING: { attemptsCount: 0, averageScore: null, latestCefr: null },
    });

    // 2) Full 6-skill learner
    const fullPrisma = createMockPrisma({
      completedAttempts: [
        {
          id: 'r-2',
          lessonId: 'les-r2',
          correctCount: 9,
          totalQuestions: 10,
          submittedAt: new Date('2026-12-03T03:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Remote Work', cefrLevel: 'B2' },
        },
        {
          id: 'r-1',
          lessonId: 'les-r1',
          correctCount: 7,
          totalQuestions: 10,
          submittedAt: new Date('2026-12-01T03:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Green Office', cefrLevel: 'B1' },
        },
        {
          id: 'l-1',
          lessonId: 'les-l1',
          correctCount: 3,
          totalQuestions: 4,
          submittedAt: new Date('2026-12-02T03:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'LISTENING', title: 'Airport Info', cefrLevel: 'A2' },
        },
        {
          id: 'g-1',
          lessonId: 'les-g1',
          correctCount: 5,
          totalQuestions: 6,
          submittedAt: new Date('2026-12-02T05:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'GRAMMAR', title: 'Conditionals', cefrLevel: 'B1' },
        },
      ],
      vocabWords: [
        { learningState: 'REMEMBERED' },
        { learningState: 'REMEMBERED' },
        { learningState: 'REMEMBERED' },
        { learningState: 'NEEDS_REVIEW' },
      ],
      vocabReviewAttempts: [
        {
          id: 'vr-1',
          submittedAt: new Date('2026-12-03T01:00:00.000Z'),
          updatedAt: new Date('2026-12-03T01:00:00.000Z'),
          deckSnapshot: { name: 'Công việc' },
          items: [
            { state: 'REVIEWED', rating: 'EASY', isCorrect: true },
            { state: 'REVIEWED', rating: 'HARD', isCorrect: false },
          ],
        },
      ],
      speakingSubmissions: [
        // Uses result.overall (0..100)
        {
          id: 'sp-1',
          promptSnapshot: { title: 'Read Aloud 1', cefrLevel: 'B1' },
          result: { overall: 84, pronunciation: 70 },
          completedAt: new Date('2026-12-03T04:00:00.000Z'),
          createdAt: new Date('2026-12-03T03:59:00.000Z'),
          historyHiddenAt: null,
        },
        // Fallback to result.pronunciation when overall is null, normalized from 0..1
        {
          id: 'sp-2',
          promptSnapshot: { title: 'Read Aloud 2', cefrLevel: 'A2' },
          result: { overall: null, pronunciation: 0.76 },
          completedAt: new Date('2026-12-01T04:00:00.000Z'),
          createdAt: new Date('2026-12-01T03:59:00.000Z'),
          historyHiddenAt: null,
        },
      ],
      voiceConversations: [
        // Combined pronunciation (80) + content (90) -> 85
        {
          id: 'vc-1',
          topicSnapshot: { title: 'Project Update', cefrLevel: 'B2' },
          assessment: {
            pronunciation: { overall: 80 },
            content: { status: 'succeeded', overall: 90 },
          },
          endedAt: new Date('2026-12-03T05:00:00.000Z'),
          historyHiddenAt: null,
          historyStatus: 'SAVED',
        },
      ],
      writingHistory: {
        // Both UUID and externalId point to the SAME AssessmentItem -> must deduplicate to 1 attempt!
        'write-uuid-1': '2026-12-02T08:00:00.000Z',
        'cefr-write-b1-001': '2026-12-02T08:00:00.000Z',
      },
      writingItems: [
        {
          id: 'write-uuid-1',
          externalId: 'cefr-write-b1-001',
          skillCode: 'writing.email',
          cefrLevel: CefrLevel.B1,
          prompt: 'Write travel advice for Alex.',
          createdAt: new Date('2026-01-01T00:00:00.000Z'),
          group: { title: 'Gợi ý du lịch cho Alex' },
        },
      ],
    });

    const fullRes = await new PlanningService(fullPrisma).progressExtended('user-1', fixedNow);

    expect(fullRes.skillStats.READING).toEqual({ attemptsCount: 2, averageScore: 80, latestCefr: 'B2' });
    expect(fullRes.skillStats.LISTENING).toEqual({ attemptsCount: 1, averageScore: 75, latestCefr: 'A2' });
    expect(fullRes.skillStats.GRAMMAR).toEqual({ attemptsCount: 1, averageScore: 83, latestCefr: 'B1' });
    expect(fullRes.skillStats.VOCABULARY).toEqual({ attemptsCount: 1, averageScore: 75, latestCefr: null });
    // Speaking avg = round((84 + 76 + 85) / 3) = round(81.667) = 82; latest entry is vc-1 (B2)
    expect(fullRes.skillStats.SPEAKING).toEqual({ attemptsCount: 3, averageScore: 82, latestCefr: 'B2' });
    // Writing has 1 deduplicated entry, honest null averageScore (no numeric score stored in DB), latestCefr = B1
    expect(fullRes.skillStats.WRITING).toEqual({ attemptsCount: 1, averageScore: null, latestCefr: 'B1' });
  });

  it('orders trendBySkill ascending chronologically, caps at 6 most recent, and excludes hidden attempts', async () => {
    const readingAttempts = Array.from({ length: 8 }, (_, idx) => {
      const day = idx + 1; // 2026-11-11 .. 2026-11-18
      const ts = new Date(`2026-11-${String(10 + day).padStart(2, '0')}T03:00:00.000Z`);
      return {
        id: `read-${day}`,
        lessonId: `les-r-${day}`,
        correctCount: day + 2,
        totalQuestions: 10,
        submittedAt: ts,
        // Hide attempt #7 from history -> 6 latest visible are #2, #3, #4, #5, #6, #8
        historyHiddenAt: day === 7 ? ts : null,
        lessonSnapshot: { kind: 'READING', title: `Bài đọc ${day}`, cefrLevel: 'B1' },
      };
    });

    const speakingSubs = Array.from({ length: 7 }, (_, idx) => {
      const day = idx + 1;
      const ts = new Date(`2026-11-${String(20 + day).padStart(2, '0')}T04:00:00.000Z`);
      return {
        id: `sp-${day}`,
        promptSnapshot: { title: `Chủ đề nói ${day}`, cefrLevel: 'B1' },
        result: { overall: 60 + day * 5 },
        completedAt: ts,
        createdAt: ts,
        historyHiddenAt: null,
      };
    });

    const prisma = createMockPrisma({
      completedAttempts: readingAttempts,
      speakingSubmissions: speakingSubs,
    });

    const res = await new PlanningService(prisma).progressExtended('user-1', fixedNow);

    expect(res.trendBySkill.READING).toHaveLength(6);
    expect(res.trendBySkill.READING.map((item) => item.id)).toEqual([
      'read-2',
      'read-3',
      'read-4',
      'read-5',
      'read-6',
      'read-8',
    ]);
    expect(res.trendBySkill.READING[0]).toEqual({
      id: 'read-2',
      title: 'Bài đọc 2',
      score: 40,
      rawDisplay: '4/10 câu',
      date: '2026-11-12',
      cefrLevel: 'B1',
    });
    expect(res.trendBySkill.READING[5]).toEqual({
      id: 'read-8',
      title: 'Bài đọc 8',
      score: 100,
      rawDisplay: '10/10 câu',
      date: '2026-11-18',
      cefrLevel: 'B1',
    });

    expect(res.trendBySkill.SPEAKING).toHaveLength(6);
    expect(res.trendBySkill.SPEAKING.map((item) => item.id)).toEqual([
      'sp-2',
      'sp-3',
      'sp-4',
      'sp-5',
      'sp-6',
      'sp-7',
    ]);
    expect(res.trendBySkill.SPEAKING[0].rawDisplay).toBe('70/100');
    expect(res.trendBySkill.SPEAKING[5].rawDisplay).toBe('95/100');
    expect(res.trendBySkill.GRAMMAR).toEqual([]);
    expect(res.trendBySkill.LISTENING).toEqual([]);
    expect(res.trendBySkill.VOCABULARY).toEqual([]);
    expect(res.trendBySkill.WRITING).toEqual([]);
  });

  it('populates trendBySkill.VOCABULARY in ascending order from scored vocab reviews and vocab lessons', async () => {
    const prisma = createMockPrisma({
      vocabReviewAttempts: [
        {
          id: 'vr-1',
          submittedAt: new Date('2026-11-10T03:00:00.000Z'),
          updatedAt: new Date('2026-11-10T03:00:00.000Z'),
          deckSnapshot: { name: 'Bộ từ A1' },
          items: [
            { state: 'REVIEWED', rating: 'EASY', isCorrect: true },
            { state: 'REVIEWED', rating: 'AGAIN', isCorrect: false },
          ],
        },
        {
          id: 'vr-2',
          submittedAt: new Date('2026-11-12T03:00:00.000Z'),
          updatedAt: new Date('2026-11-12T03:00:00.000Z'),
          deckSnapshot: { name: 'Bộ từ Du lịch' },
          items: [
            { state: 'REVIEWED', rating: 'EASY', isCorrect: true },
            { state: 'REVIEWED', rating: 'EASY', isCorrect: true },
          ],
        },
      ],
      completedAttempts: [
        {
          id: 'vl-1',
          lessonId: 'lesson-v-1',
          correctCount: 4,
          totalQuestions: 5,
          submittedAt: new Date('2026-11-11T03:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: {
            kind: 'VOCABULARY',
            title: 'Từ vựng Gia đình',
            cefrLevel: 'A1',
          },
        },
      ],
    });
    const res = await new PlanningService(prisma).progressExtended(
      'user-1',
      new Date('2026-11-20T05:00:00.000Z'),
    );

    expect(res.trendBySkill.VOCABULARY).toEqual([
      {
        id: 'vr-1',
        title: 'Bộ từ A1',
        score: 50,
        rawDisplay: '1/2 từ',
        date: '2026-11-10',
        cefrLevel: null,
      },
      {
        id: 'vl-1',
        title: 'Từ vựng Gia đình',
        score: 80,
        rawDisplay: '4/5 câu',
        date: '2026-11-11',
        cefrLevel: 'A1',
      },
      {
        id: 'vr-2',
        title: 'Bộ từ Du lịch',
        score: 100,
        rawDisplay: '2/2 từ',
        date: '2026-11-12',
        cefrLevel: null,
      },
    ]);
  });

  it('builds milestoneSkillCounts for A1..C2 matching curriculum rules (linked GRAMMAR, LISTENING, READING only)', async () => {
    const prisma = createMockPrisma({
      units: [
        { id: 'u-a1', cefrLevel: CefrLevel.A1 },
        { id: 'u-b1', cefrLevel: CefrLevel.B1 },
      ],
      publishedLessons: [
        // Grammar prefers grammarTopic.cefrLevel over unit.cefrLevel
        {
          id: 'g-a1-1',
          unitId: 'u-b1',
          kind: LearningKind.GRAMMAR,
          title: 'Pronouns',
          grammarTopicId: 'gt-a1',
          grammarTopic: { cefrLevel: CefrLevel.A1 },
        },
        // Orphan grammar (grammarTopicId: null) excluded from curriculum milestones
        {
          id: 'g-orphan',
          unitId: 'u-a1',
          kind: LearningKind.GRAMMAR,
          title: 'Orphan',
          grammarTopicId: null,
          grammarTopic: null,
        },
        // Vocabulary excluded from milestoneSkillCounts
        {
          id: 'v-a1',
          unitId: 'u-a1',
          kind: LearningKind.VOCABULARY,
          title: 'Vocab A1',
          grammarTopicId: null,
        },
        {
          id: 'r-a1-1',
          unitId: 'u-a1',
          kind: LearningKind.READING,
          title: 'Read A1',
          grammarTopicId: null,
        },
        {
          id: 'l-b1-1',
          unitId: 'u-b1',
          kind: LearningKind.LISTENING,
          title: 'Listen B1 #1',
          grammarTopicId: null,
        },
        {
          id: 'l-b1-2',
          unitId: 'u-b1',
          kind: LearningKind.LISTENING,
          title: 'Listen B1 #2',
          grammarTopicId: null,
        },
      ],
      completedAttempts: [
        {
          id: 'att-1',
          lessonId: 'g-a1-1',
          correctCount: 5,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-01T02:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'GRAMMAR', title: 'Pronouns' },
        },
        // Duplicate completion of same lesson must only count once in done!
        {
          id: 'att-2',
          lessonId: 'g-a1-1',
          correctCount: 5,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-02T02:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'GRAMMAR', title: 'Pronouns' },
        },
        {
          id: 'att-3',
          lessonId: 'l-b1-1',
          correctCount: 4,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-02T04:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'LISTENING', title: 'Listen B1 #1' },
        },
      ],
    });

    const res = await new PlanningService(prisma).progressExtended('user-1', fixedNow);

    expect(Object.keys(res.milestoneSkillCounts)).toEqual([
      'A1',
      'A2',
      'B1',
      'B2',
      'C1',
      'C2',
    ]);
    expect(res.milestoneSkillCounts.A1).toEqual({
      GRAMMAR: { done: 1, total: 1 },
      LISTENING: { done: 0, total: 0 },
      READING: { done: 0, total: 1 },
    });
    // Because A1 is still incomplete (1/2), B1 is locked so its trial lesson must NOT count in milestoneSkillCounts
    expect(res.milestoneSkillCounts.B1).toEqual({
      GRAMMAR: { done: 0, total: 0 },
      LISTENING: { done: 0, total: 2 },
      READING: { done: 0, total: 0 },
    });
    expect(res.milestoneSkillCounts.C2).toEqual({
      GRAMMAR: { done: 0, total: 0 },
      LISTENING: { done: 0, total: 0 },
      READING: { done: 0, total: 0 },
    });

    // Once A1 finishes (r-a1-1 completed BEFORE l-b1-1), B1 unlocks and counts l-b1-1
    const unlockedPrisma = createMockPrisma({
      units: [
        { id: 'u-a1', cefrLevel: CefrLevel.A1 },
        { id: 'u-b1', cefrLevel: CefrLevel.B1 },
      ],
      publishedLessons: [
        {
          id: 'g-a1-1',
          unitId: 'u-b1',
          kind: LearningKind.GRAMMAR,
          title: 'Pronouns',
          grammarTopicId: 'gt-a1',
          grammarTopic: { cefrLevel: CefrLevel.A1 },
        },
        {
          id: 'r-a1-1',
          unitId: 'u-a1',
          kind: LearningKind.READING,
          title: 'Read A1',
          grammarTopicId: null,
        },
        {
          id: 'l-b1-1',
          unitId: 'u-b1',
          kind: LearningKind.LISTENING,
          title: 'Listen B1 #1',
          grammarTopicId: null,
        },
        {
          id: 'l-b1-2',
          unitId: 'u-b1',
          kind: LearningKind.LISTENING,
          title: 'Listen B1 #2',
          grammarTopicId: null,
        },
      ],
      completedAttempts: [
        {
          id: 'att-1',
          lessonId: 'g-a1-1',
          correctCount: 5,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-01T02:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'GRAMMAR', title: 'Pronouns' },
        },
        {
          id: 'att-2',
          lessonId: 'r-a1-1',
          correctCount: 5,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-02T01:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'READING', title: 'Read A1' },
        },
        {
          id: 'att-3',
          lessonId: 'l-b1-1',
          correctCount: 4,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-02T04:00:00.000Z'),
          historyHiddenAt: null,
          lessonSnapshot: { kind: 'LISTENING', title: 'Listen B1 #1' },
        },
      ],
    });
    const unlockedRes = await new PlanningService(unlockedPrisma).progressExtended('user-1', fixedNow);
    expect(unlockedRes.milestoneSkillCounts.A1).toEqual({
      GRAMMAR: { done: 1, total: 1 },
      LISTENING: { done: 0, total: 0 },
      READING: { done: 1, total: 1 },
    });
    expect(unlockedRes.milestoneSkillCounts.B1).toEqual({
      GRAMMAR: { done: 0, total: 0 },
      LISTENING: { done: 1, total: 2 },
      READING: { done: 0, total: 0 },
    });
  });

  it('merges recentActivities across all 6 skills, sorts newest first, excludes hidden items, and caps at 25', async () => {
    const bulkAttempts = Array.from({ length: 24 }, (_, idx) => {
      const ts = new Date(Date.UTC(2026, 10, 1 + idx, 3, 0, 0));
      return {
        id: `bulk-${idx + 1}`,
        lessonId: `les-${idx + 1}`,
        correctCount: 4,
        totalQuestions: 5,
        submittedAt: ts,
        historyHiddenAt: null,
        lessonSnapshot: {
          kind: idx % 2 === 0 ? 'READING' : 'GRAMMAR',
          title: `Bài học #${idx + 1}`,
          cefrLevel: 'A2',
        },
      };
    });

    const prisma = createMockPrisma({
      completedAttempts: [
        ...bulkAttempts,
        {
          id: 'hidden-latest',
          lessonId: 'les-hidden',
          correctCount: 5,
          totalQuestions: 5,
          submittedAt: new Date('2026-12-03T06:29:00.000Z'),
          historyHiddenAt: new Date('2026-12-03T06:29:30.000Z'),
          lessonSnapshot: { kind: 'READING', title: 'Ẩn khỏi lịch sử', cefrLevel: 'B1' },
        },
      ],
      vocabReviewAttempts: [
        {
          id: 'vr-latest',
          submittedAt: new Date('2026-12-03T06:10:00.000Z'),
          updatedAt: new Date('2026-12-03T06:10:00.000Z'),
          deckSnapshot: { name: 'Bộ từ Công việc' },
          items: [
            { state: 'REVIEWED', rating: 'EASY', isCorrect: true },
            { state: 'REVIEWED', rating: 'EASY', isCorrect: true },
            { state: 'REVIEWED', rating: 'HARD', isCorrect: false },
          ],
        },
      ],
      speakingSubmissions: [
        {
          id: 'sp-latest',
          promptSnapshot: { title: 'Hội thoại cà phê', cefrLevel: 'B1' },
          result: { overall: 76 },
          completedAt: new Date('2026-12-03T06:20:00.000Z'),
          createdAt: new Date('2026-12-03T06:19:00.000Z'),
          historyHiddenAt: null,
        },
      ],
      writingHistory: {
        'write-1': '2026-12-03T06:00:00.000Z',
      },
      writingItems: [
        {
          id: 'write-1',
          externalId: null,
          skillCode: 'writing.email',
          cefrLevel: CefrLevel.B1,
          prompt: 'Write an email asking for leave.',
          createdAt: new Date('2026-01-01T00:00:00.000Z'),
          group: { title: 'Email nghỉ phép' },
        },
      ],
    });

    const res = await new PlanningService(prisma).progressExtended('user-1', fixedNow);

    expect(res.recentActivities).toHaveLength(25);
    expect(res.recentActivities.some((a) => a.id === 'hidden-latest')).toBe(false);
    expect(res.recentActivities[0]).toEqual({
      id: 'sp-latest',
      skillKey: 'SPEAKING',
      title: 'Hội thoại cà phê',
      date: '2026-12-03',
      submittedAt: '2026-12-03T06:20:00.000Z',
      scoreText: '76%',
      cefrLevel: 'B1',
    });
    expect(res.recentActivities[1]).toEqual({
      id: 'vr-latest',
      skillKey: 'VOCABULARY',
      title: 'Bộ từ Công việc',
      date: '2026-12-03',
      submittedAt: '2026-12-03T06:10:00.000Z',
      scoreText: '2/3',
      cefrLevel: null,
    });
    expect(res.recentActivities[2]).toEqual({
      id: 'writing:write-1',
      skillKey: 'WRITING',
      title: 'Email nghỉ phép',
      date: '2026-12-03',
      submittedAt: '2026-12-03T06:00:00.000Z',
      scoreText: 'Đã chấm',
      cefrLevel: 'B1',
    });
    // Strictly descending by submittedAt
    for (let i = 1; i < res.recentActivities.length; i += 1) {
      expect(
        Date.parse(res.recentActivities[i - 1].submittedAt),
      ).toBeGreaterThanOrEqual(Date.parse(res.recentActivities[i].submittedAt));
    }
  });

  it('wires GET /learning/progress/extended through PlanningController and rejects missing profile', async () => {
    const prisma = createMockPrisma();
    const service = new PlanningService(prisma);
    const controller = new PlanningController(service);

    const wrapped = (await controller.progressExtended('user-1')) as {
      success: boolean;
      data: ProgressExtendedResponse;
    };
    expect(wrapped.success).toBe(true);
    expect(wrapped.data.days28).toHaveLength(28);
    expect(wrapped.data.weeks4).toHaveLength(4);
    expect(Object.keys(wrapped.data.skillStats)).toEqual([
      'READING',
      'LISTENING',
      'GRAMMAR',
      'VOCABULARY',
      'SPEAKING',
      'WRITING',
    ]);

    const missingProfileService = new PlanningService(createMockPrisma({ profile: null }));
    await expect(
      missingProfileService.progressExtended('missing-user', fixedNow),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('uses PostgreSQL SQL projection fast-path in progressExtended without scanning 6 delegate tables', async () => {
    const prisma = createMockPrisma({
      publishedLessons: [
        {
          id: 'l-read-1',
          unitId: 'u-b1',
          kind: LearningKind.READING,
          title: 'Workplace Notice',
          grammarTopicId: null,
          grammarTopic: null,
        },
      ],
      units: [{ id: 'u-b1', cefrLevel: CefrLevel.B1 }],
    });
    (prisma.$queryRaw as jest.Mock).mockImplementation(async (strings: TemplateStringsArray) => {
      const sql = Array.isArray(strings) ? strings.join('?') : String(strings);
      if (sql.includes('__extendedSql')) {
        return [
          {
            __extendedSql: true,
            activeSessionDates: ['2026-12-02', '2026-12-03'],
            completedAttempts: [
              {
                id: 'att-sql-1',
                lessonId: 'l-read-1',
                correctCount: 4,
                totalQuestions: 5,
                submittedAtIso: '2026-12-03T04:00:00.000Z',
                historyHiddenAtIso: null,
                snapKind: 'READING',
                snapTitle: 'Workplace Notice',
                snapCefr: 'B1',
              },
            ],
            vocabTotalWords: 10,
            vocabRememberedWords: 7,
            vocabReviews: [
              {
                id: 'vr-sql-1',
                submittedAtIso: '2026-12-03T05:00:00.000Z',
                updatedAtIso: '2026-12-03T05:00:00.000Z',
                deckName: 'Office Deck',
                reviewedCount: 4,
                rememberedCount: 3,
              },
            ],
            speakingSubmissions: [
              {
                id: 'spk-sql-1',
                snapTitle: 'Daily Routine',
                snapText: null,
                snapCefr: 'B1',
                resOverall: 84,
                resPronunciation: null,
                resAccuracy: null,
                resContentStatus: null,
                resContentOverall: null,
                completedAtIso: '2026-12-03T06:00:00.000Z',
                createdAtIso: '2026-12-03T05:55:00.000Z',
                historyHiddenAtIso: null,
              },
            ],
            voiceConversations: [],
          },
        ];
      }
      return [{ idx: 27, seconds: 600 }];
    });

    const service = new PlanningService(prisma);
    const res = await service.progressExtended('user-1', fixedNow);

    expect(prisma.learningAttempt.findMany).not.toHaveBeenCalled();
    expect(prisma.vocabularyWord.findMany).not.toHaveBeenCalled();
    expect(prisma.vocabularyReviewAttempt.findMany).not.toHaveBeenCalled();
    expect(prisma.speakingSubmission.findMany).not.toHaveBeenCalled();
    expect(prisma.voiceConversation.findMany).not.toHaveBeenCalled();
    expect(prisma.learningActivitySession.findMany).not.toHaveBeenCalled();

    expect(res.streak).toEqual({ currentDays: 2, longestDays: 2 });
    expect(res.skillStats.READING).toEqual({
      attemptsCount: 1,
      averageScore: 80,
      latestCefr: 'B1',
    });
    expect(res.skillStats.VOCABULARY).toEqual({
      attemptsCount: 1,
      averageScore: 70,
      latestCefr: null,
    });
    expect(res.skillStats.SPEAKING).toEqual({
      attemptsCount: 1,
      averageScore: 84,
      latestCefr: 'B1',
    });
    expect(res.recentActivities[0]).toMatchObject({
      id: 'spk-sql-1',
      skillKey: 'SPEAKING',
      scoreText: '84%',
    });
  });

  it('merges base + extended in GET /learning/progress?includeExtended=true while deduplicating shared reads and caching static curriculum', async () => {
    const prisma = createMockPrisma({
      publishedLessons: [
        {
          id: 'l-1',
          unitId: 'u-1',
          kind: LearningKind.READING,
          title: 'Intro Reading',
          grammarTopicId: null,
          grammarTopic: null,
        },
      ],
      units: [
        {
          id: 'u-1',
          code: 'a1-u1',
          title: 'Unit 1',
          description: 'Desc',
          cefrLevel: CefrLevel.A1,
          orderIndex: 1,
        } as { id: string; cefrLevel: CefrLevel },
      ],
    });
    (prisma.$queryRaw as jest.Mock).mockImplementation(async (strings: TemplateStringsArray) => {
      const sql = Array.isArray(strings) ? strings.join('?') : String(strings);
      if (sql.includes('WITH user_attempts AS')) {
        return [
          {
            completedAttemptCount: 1,
            activeAttemptCount: 0,
            completedPublishedIds: ['l-1'],
            validScoreCount: 1,
            allScoreSum: 90,
            currentWeekCount: 1,
            currentWeekSum: 90,
            previousWeekCount: 0,
            previousWeekSum: null,
            dailyCounts: [],
            latestByKind: [],
          },
        ];
      }
      return [{ idx: 27, seconds: 300 }, { idx: 28, seconds: 1200 }];
    });

    const service = new PlanningService(prisma);
    const controller = new PlanningController(service);

    const wrapped = (await controller.progress('user-1', 'true')) as unknown as {
      success: boolean;
      data: {
        totals: { completedLessonCount: number; activeSeconds: number };
        extended: ProgressExtendedResponse;
      };
    };

    expect(wrapped.success).toBe(true);
    expect(wrapped.data.totals.completedLessonCount).toBe(1);
    expect(wrapped.data.totals.activeSeconds).toBe(1200);
    expect(wrapped.data.extended.days28).toHaveLength(28);
    expect(prisma.userProfile.findUnique).toHaveBeenCalledTimes(1);
    expect(prisma.learningDayPlan.findMany).toHaveBeenCalledTimes(1);
    expect(prisma.learningLesson.findMany).toHaveBeenCalledTimes(1);
    expect(prisma.learningUnit.findMany).toHaveBeenCalledTimes(1);

    // Second call reuses 5-min static curriculum cache
    await service.progress('user-1', fixedNow);
    expect(prisma.learningLesson.findMany).toHaveBeenCalledTimes(1);
    expect(prisma.learningUnit.findMany).toHaveBeenCalledTimes(1);

    // Admin mutation invalidates curriculum cache
    service.invalidateCurriculumCache();
    await service.progress('user-1', fixedNow);
    expect(prisma.learningLesson.findMany).toHaveBeenCalledTimes(2);
    expect(prisma.learningUnit.findMany).toHaveBeenCalledTimes(2);
  });
});
