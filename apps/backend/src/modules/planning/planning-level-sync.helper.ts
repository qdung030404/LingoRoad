import { CefrLevel, LearningSkillLevel, Prisma } from '@prisma/client';
import { NotificationsService } from '../notifications/notifications.service';
import {
  buildLevelUpReadyNotification,
  buildSkillLevelNotification,
} from './planning-activity.helpers';
import {
  buildCefrMilestones,
  MILESTONE_CEFR_ORDER,
  MilestoneLessonInput,
  SkillLevelChange,
} from './planning.helpers';
import { readingEvidence, ReadingEvidenceAttempt } from './reading-focus.policy';
import { decideReadingLevel, isEligibleReadingEvidence } from './skill-level.policy';

type Db = Prisma.TransactionClient;

const PLAN_ATTEMPT_SELECT = {
  id: true,
  lessonId: true,
  status: true,
  submittedAt: true,
  correctCount: true,
  totalQuestions: true,
  contentVersion: true,
  eligibleForLevelEval: true,
  lessonSnapshot: true,
} as const;

export async function checkAndNotifyMilestoneLevelUpHelper(
  tx: Db,
  userId: string,
  notifications?: NotificationsService,
): Promise<{ fromCefr: CefrLevel; toCefr: CefrLevel; completedLessons: number; totalLessons: number } | null> {
  if (!tx.learningLesson?.findMany || !tx.learningUnit?.findMany || !tx.learningAttempt?.findMany) {
    return null;
  }
  const [profile, placement, lessons, units, completedRows] = await Promise.all([
    tx.userProfile?.findUnique({
      where: { userId },
      select: { currentCefr: true },
    }) ?? Promise.resolve(null),
    tx.placementSession?.findFirst({
      where: { userId, status: 'COMPLETED' },
      orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
      select: { estimatedCefr: true },
    }) ?? Promise.resolve(null),
    tx.learningLesson.findMany({
      where: { published: true },
      select: {
        id: true,
        unitId: true,
        kind: true,
        grammarTopicId: true,
        grammarTopic: { select: { cefrLevel: true } },
      },
    }),
    tx.learningUnit.findMany({
      orderBy: [{ cefrLevel: 'asc' }, { orderIndex: 'asc' }],
      select: { id: true, cefrLevel: true },
    }),
    tx.learningAttempt.findMany({
      where: { userId, status: 'COMPLETED' },
      select: { lessonId: true },
      distinct: ['lessonId'],
    }),
  ]);

  const currentCefr = profile?.currentCefr ?? placement?.estimatedCefr ?? CefrLevel.A1;
  const currentIdx = MILESTONE_CEFR_ORDER.indexOf(currentCefr);
  if (currentIdx < 0 || currentIdx >= MILESTONE_CEFR_ORDER.length - 1) return null;
  const nextCefr = MILESTONE_CEFR_ORDER[currentIdx + 1];

  const completedIds = new Set(completedRows.map((row) => row.lessonId));
  const milestones = buildCefrMilestones(
    lessons as MilestoneLessonInput[],
    units,
    completedIds,
    currentCefr,
  );
  const currentMilestone = milestones.find((m) => m.cefrLevel === currentCefr);
  if (!currentMilestone || currentMilestone.totalLessons <= 0) return null;
  if (currentMilestone.completedLessonCount / currentMilestone.totalLessons < 0.8) {
    return null;
  }

  if (notifications) {
    await notifications.createNotification(
      buildLevelUpReadyNotification(
        userId,
        currentCefr,
        nextCefr,
        currentMilestone.completedLessonCount,
        currentMilestone.totalLessons,
      ),
      tx,
    );
  }

  return {
    fromCefr: currentCefr,
    toCefr: nextCefr,
    completedLessons: currentMilestone.completedLessonCount,
    totalLessons: currentMilestone.totalLessons,
  };
}

export async function evaluateReadingLevelHelper(params: {
  tx: Db;
  userId: string;
  submittedAttempt: ReadingEvidenceAttempt;
  ensureReadingSkillLevel: (db: Db, uid: string) => Promise<LearningSkillLevel>;
  refreshExistingReadingPlan: (
    db: Db,
    uid: string,
    skillLevel: LearningSkillLevel,
    exposureByLesson: ReadonlyMap<string, string>,
  ) => Promise<void>;
  notifications?: NotificationsService;
}): Promise<SkillLevelChange | null> {
  const {
    tx,
    userId,
    submittedAttempt,
    ensureReadingSkillLevel,
    refreshExistingReadingPlan,
    notifications,
  } = params;
  const snapshot = submittedAttempt.lessonSnapshot as { kind?: string };
  if (snapshot?.kind !== 'READING') return null;
  const skillLevel = await ensureReadingSkillLevel(tx, userId);
  const [attempts, exposures, readingLessons] = await Promise.all([
    tx.learningAttempt.findMany({
      where: { userId, status: 'COMPLETED' },
      select: PLAN_ATTEMPT_SELECT,
      orderBy: [{ submittedAt: 'desc' }, { id: 'desc' }],
    }),
    tx.learningAnswerExposure.findMany({ where: { userId }, select: { lessonId: true, firstAttemptId: true } }),
    tx.learningLesson.findMany({
      where: { published: true, kind: 'READING' },
      select: { id: true, unit: { select: { cefrLevel: true } } },
    }),
  ]);
  const exposureByLesson = new Map(exposures.map((e) => [e.lessonId, e.firstAttemptId]));
  const candidates = attempts.map((attempt) => readingEvidence(attempt, exposureByLesson.get(attempt.lessonId) ?? null));
  const publishedCountAt = (level: CefrLevel) =>
    readingLessons.filter((l) => l.unit?.cefrLevel === level).length;
  const unexposedPublishedCountAt = (level: CefrLevel) =>
    readingLessons.filter((l) => l.unit?.cefrLevel === level && !exposureByLesson.has(l.id)).length;

  const decision = decideReadingLevel({
    current: skillLevel.cefrLevel,
    changedAt: skillLevel.changedAt,
    attempts: candidates,
    publishedCountAt,
    unexposedPublishedCountAt,
  });
  if (!decision) {
    const evidence = readingEvidence(submittedAttempt, exposureByLesson.get(submittedAttempt.lessonId) ?? null);
    if (isEligibleReadingEvidence(evidence, skillLevel.cefrLevel, skillLevel.changedAt)) {
      await refreshExistingReadingPlan(tx, userId, skillLevel, exposureByLesson);
    }
    return null;
  }

  const updated = await tx.learningSkillLevel.update({
    where: { id: skillLevel.id },
    data: {
      cefrLevel: decision.next,
      source: 'ADAPTIVE',
      previousCefr: skillLevel.cefrLevel,
      changedAt: submittedAttempt.submittedAt ?? new Date(),
    },
  });
  await tx.learningSkillLevelEvent.create({
    data: {
      userId,
      attemptId: submittedAttempt.id,
      kind: 'READING',
      fromCefr: skillLevel.cefrLevel,
      toCefr: decision.next,
      direction: decision.direction,
    },
  });
  if (notifications) {
    await notifications.createNotification(
      buildSkillLevelNotification(userId, submittedAttempt.id, skillLevel.cefrLevel, decision.next, decision.direction),
      tx,
    );
  }
  await refreshExistingReadingPlan(tx, userId, updated, exposureByLesson);
  return {
    kind: 'READING',
    from: skillLevel.cefrLevel,
    to: decision.next,
    direction: decision.direction,
  };
}

export async function syncSkillLevelFloorHelper(
  db: Db,
  userId: string,
  targetCefr: CefrLevel,
  now: Date = new Date(),
): Promise<LearningSkillLevel | null> {
  if (!db.learningSkillLevel) return null;
  const existing = await db.learningSkillLevel.findUnique({
    where: { userId_kind: { userId, kind: 'READING' } },
  });
  if (!existing) {
    return db.learningSkillLevel.create({
      data: {
        userId,
        kind: 'READING',
        cefrLevel: targetCefr,
        source: 'PLACEMENT',
        changedAt: now,
      },
    });
  }
  if (MILESTONE_CEFR_ORDER.indexOf(targetCefr) > MILESTONE_CEFR_ORDER.indexOf(existing.cefrLevel)) {
    return db.learningSkillLevel.update({
      where: { id: existing.id },
      data: {
        cefrLevel: targetCefr,
        source: 'PLACEMENT',
        previousCefr: existing.cefrLevel,
        changedAt: now,
      },
    });
  }
  return existing;
}
