import { NotFoundException } from '@nestjs/common';
import { CefrLevel, LearningKind } from '@prisma/client';
import { ProgressExtendedResponse } from './planning-progress-extended.helper';
import { PlanningController } from './planning.controller';
import { learningDate, learningDayStart, PlanningService } from './planning.service';
import { createMockPrisma } from './planning-progress-extended.test-helper';

describe('PlanningService.progressExtended() milestones & controller', () => {
  const fixedNow = new Date('2026-12-03T06:30:00.000Z');
  const todayVn = learningDate(fixedNow);
  const todayStartUtc = learningDayStart(todayVn);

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
});
