import { CefrLevel, LearningAttempt, LearningDayPlan, LearningKind, LearningSkillLevel, Prisma, UserProfile } from '@prisma/client';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';
import { queryHomeActiveSeconds } from './planning-activity.helpers';
import type { BuildPlanDtoPrefetched, buildPlanDtoHelper } from './planning-plan-builder.helpers';
import type { PreferredSkill } from './planning.dto';
import {
  buildCefrMilestones,
  buildLearningWeekWindows,
  buildProgressUnits,
  buildWeekDaySummaries,
  CURRENT_PLAN_POLICY_VERSION,
  DAY_MS,
  isAutoAddedSpeakingPlanItem,
  learningDate,
  learningDayStart,
  MILESTONE_CEFR_ORDER,
  MilestoneLessonInput,
  PlanItem,
  resolveGrammarTopicCode,
} from './planning.helpers';
import {
  buildProgressExtendedHelper,
  ProgressExtendedResponse,
} from './planning-progress-extended.helper';
import {
  readStoredPreferredSkillsForUser,
  readWritingHistoryForUser,
  resolvePreferredSkillsWithFallback,
} from './planning-receipts.helpers';
import { initialReadingLevel } from './skill-level.policy';
import {
  progressAttemptSummaryHelper,
  resolveLevelUpBannerHelper,
} from './planning-progress-summary.helper';

export type CachedPublishedLesson = MilestoneLessonInput & {
  code?: string;
  title?: string;
  description?: string | null;
  estimatedMinutes?: number;
  sortOrder?: number;
  grammarTopic?: { code?: string; cefrLevel: CefrLevel } | null;
  unit?: { cefrLevel: CefrLevel } | null;
};

export type CachedLearningUnit = {
  id: string;
  code: string;
  title: string;
  description: string;
  cefrLevel: CefrLevel;
  orderIndex: number;
};

export type StaticCurriculumData = {
  lessons: CachedPublishedLesson[];
  units: CachedLearningUnit[];
};

type LevelUpSessionRow = {
  id: string;
  activeUserId?: string | null;
  fromCefr: CefrLevel;
  toCefr: CefrLevel;
  expiresAt: Date;
  cooldownUntil?: Date | null;
  triggerType?: string | null;
  cooldownWaived?: boolean | null;
  completedAt?: Date | null;
  stages: ReadonlyArray<{ status: string }>;
};

async function fetchLevelUpSessionsForBanner(
  prisma: PrismaService,
  userId: string,
  now: Date,
): Promise<{
  merged: boolean;
  activeSession: LevelUpSessionRow | null;
  cooldownRows: LevelUpSessionRow[];
}> {
  if (prisma.levelUpSession?.findMany) {
    const rows = (await prisma.levelUpSession.findMany({
      where: {
        userId,
        OR: [{ activeUserId: userId }, { cooldownUntil: { gt: now } }],
      },
      orderBy: { completedAt: 'desc' },
      select: {
        id: true,
        activeUserId: true,
        fromCefr: true,
        toCefr: true,
        expiresAt: true,
        cooldownUntil: true,
        triggerType: true,
        cooldownWaived: true,
        completedAt: true,
        stages: { select: { status: true } },
      },
    })) as LevelUpSessionRow[];
    const activeSession = rows.find((r) => r.activeUserId === userId) ?? null;
    const cooldownRows = rows.filter(
      (r) => r.cooldownUntil != null && r.cooldownUntil > now,
    );
    return { merged: true, activeSession, cooldownRows };
  }
  if (prisma.levelUpSession?.findFirst) {
    const activeSession = (await prisma.levelUpSession.findFirst({
      where: { userId, activeUserId: userId },
      select: {
        id: true,
        fromCefr: true,
        toCefr: true,
        expiresAt: true,
        stages: { select: { status: true } },
      },
    })) as LevelUpSessionRow | null;
    return { merged: false, activeSession, cooldownRows: [] };
  }
  return { merged: true, activeSession: null, cooldownRows: [] };
}

async function resolveActiveCooldownForCefr(
  prisma: PrismaService,
  userId: string,
  cooldownCefr: CefrLevel,
  now: Date,
  prefetched: { merged: boolean; cooldownRows: LevelUpSessionRow[] },
): Promise<{ cooldownUntil: Date | null; triggerType?: string | null; cooldownWaived?: boolean | null } | null> {
  if (prefetched.merged) {
    const match = prefetched.cooldownRows.find(
      (r) => r.fromCefr === cooldownCefr && r.cooldownUntil != null && r.cooldownUntil > now,
    );
    return match
      ? {
          cooldownUntil: match.cooldownUntil ?? null,
          triggerType: match.triggerType,
          cooldownWaived: match.cooldownWaived,
        }
      : null;
  }
  if (!prisma.levelUpSession?.findFirst) return null;
  return prisma.levelUpSession.findFirst({
    where: {
      userId,
      fromCefr: cooldownCefr,
      cooldownUntil: { gt: now },
    },
    orderBy: { completedAt: 'desc' },
    select: { cooldownUntil: true, triggerType: true, cooldownWaived: true },
  });
}

export async function fetchHomeLessonHelper(
  prisma: PrismaService,
  userId: string,
  lessonId: string | null,
  useFallback = false,
  minimumCefr?: CefrLevel | null,
  cached?: {
    lessons: readonly CachedPublishedLesson[];
    completedLessonIds?: ReadonlySet<string>;
  },
) {
  if (!lessonId && !useFallback) return null;
  const minRank = minimumCefr ? MILESTONE_CEFR_ORDER.indexOf(minimumCefr) : -1;
  const allowedLevels = minRank > 0 ? MILESTONE_CEFR_ORDER.slice(minRank) : null;

  if (cached && cached.lessons.length > 0) {
    const sample = cached.lessons[0];
    const hasRichMetadata =
      typeof sample.code === 'string' && typeof sample.title === 'string';
    if (hasRichMetadata) {
      let matched: CachedPublishedLesson | undefined;
      if (lessonId) {
        matched = cached.lessons.find((l) => l.id === lessonId);
      } else if (cached.completedLessonIds) {
        const allowedSet = allowedLevels ? new Set<CefrLevel>(allowedLevels) : null;
        matched = cached.lessons.find((l) => {
          if (cached.completedLessonIds!.has(l.id)) return false;
          if (!allowedSet) return true;
          if (l.grammarTopic?.cefrLevel && allowedSet.has(l.grammarTopic.cefrLevel)) {
            return true;
          }
          return (
            l.grammarTopicId == null &&
            l.unit?.cefrLevel != null &&
            allowedSet.has(l.unit.cefrLevel)
          );
        });
      }
      if (matched) {
        const grammarTopicCode = resolveGrammarTopicCode(
          matched.kind,
          matched.code!,
          matched.grammarTopic?.code,
        );
        return {
          id: matched.id,
          code: matched.code!,
          kind: matched.kind,
          title: matched.title!,
          description: matched.description ?? null,
          estimatedMinutes: matched.estimatedMinutes ?? 5,
          ...(grammarTopicCode ? { grammarTopicCode } : {}),
        };
      }
      if (lessonId || cached.completedLessonIds) {
        return null;
      }
    }
  }

  const row = await prisma.learningLesson.findFirst({
    where: {
      published: true,
      ...(lessonId
        ? { id: lessonId }
        : {
          attempts: { none: { userId, status: 'COMPLETED' as const } },
          ...(allowedLevels
            ? {
              OR: [
                { grammarTopic: { cefrLevel: { in: [...allowedLevels] } } },
                {
                  grammarTopicId: null,
                  unit: { cefrLevel: { in: [...allowedLevels] } },
                },
              ],
            }
            : {}),
        }),
    },
    select: {
      id: true,
      code: true,
      kind: true,
      title: true,
      description: true,
      estimatedMinutes: true,
      grammarTopic: { select: { code: true } },
    },
    orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
  });
  if (!row) return null;
  const grammarTopicCode = resolveGrammarTopicCode(
    row.kind,
    row.code,
    row.grammarTopic?.code,
  );
  return {
    id: row.id,
    code: row.code,
    kind: row.kind,
    title: row.title,
    description: row.description,
    estimatedMinutes: row.estimatedMinutes,
    ...(grammarTopicCode ? { grammarTopicCode } : {}),
  };
}

export async function buildHomeResponseHelper(params: {
  prisma: PrismaService;
  userId: string;
  notifications?: NotificationsService;
  getProfile: (db: Prisma.TransactionClient | PrismaService, uid: string) => Promise<UserProfile>;
  shouldUpgradeFromPlacement: (
    existing: Pick<LearningSkillLevel, 'source' | 'changedAt'>,
    init: ReturnType<typeof initialReadingLevel>,
  ) => boolean;
  planDto: (
    plan: LearningDayPlan,
    prefetched?: BuildPlanDtoPrefetched,
  ) => ReturnType<typeof buildPlanDtoHelper>;
  preferenceDto: (
    profile: UserProfile,
    storedSkills?: PreferredSkill[] | null,
  ) => {
    learningPurpose: UserProfile['learningPurpose'];
    targetCefr: CefrLevel;
    dailyGoalMinutes: number;
    preferredKinds: PreferredSkill[];
    version: number;
  };
  getStaticCurriculum?: () => Promise<StaticCurriculumData>;
}) {
  const {
    prisma,
    userId,
    notifications,
    getProfile,
    shouldUpgradeFromPlacement,
    planDto,
    preferenceDto,
    getStaticCurriculum,
  } = params;
  const now = new Date();
  const date = learningDate(now);
  const week = buildLearningWeekWindows(now, date);
  const hasReceiptStore = Boolean(prisma.vocabularyCommandReceipt?.findUnique);

  const [
    profile,
    plans,
    completedAttemptRows,
    first,
    placement,
    skill,
    seconds,
    unreadNotificationCount,
    curriculum,
    levelUpResult,
    rawStoredSkills,
  ] = await Promise.all([
    getProfile(prisma, userId),
    prisma.learningDayPlan.findMany({
      where: { userId, date: { gte: week[0].date, lte: date } },
    }),
    prisma.learningAttempt?.findMany?.({
      where: { userId, status: 'COMPLETED' },
      select: {
        id: true,
        lessonId: true,
        status: true,
        submittedAt: true,
        historyHiddenAt: true,
      },
      orderBy: [{ submittedAt: 'desc' }, { id: 'desc' }],
    }) ??
      Promise.resolve(
        [] as {
          id?: string;
          lessonId: string;
          status?: LearningAttempt['status'];
          submittedAt?: Date | null;
          historyHiddenAt?: Date | null;
        }[],
      ),
    prisma.learningActivitySession.findFirst({
      where: { userId },
      orderBy: { anchorAt: 'asc' },
      select: { anchorAt: true },
    }),
    prisma.placementSession.findFirst({
      where: { userId, status: 'COMPLETED' },
      orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
      select: { estimatedCefr: true, skillResults: true, completedAt: true },
    }),
    prisma.learningSkillLevel.findUnique({
      where: { userId_kind: { userId, kind: 'READING' } },
    }),
    queryHomeActiveSeconds(prisma, userId, [...week, { from: new Date(0), to: now }]),
    (async () => {
      if (!notifications) return 0;
      try {
        await notifications.ensureDailyNotifications(userId);
        return await notifications.unreadCount(userId);
      } catch {
        return 0;
      }
    })(),
    getStaticCurriculum
      ? getStaticCurriculum()
      : Promise.all([
          prisma.learningLesson?.findMany?.({
            where: { published: true },
            select: {
              id: true,
              code: true,
              kind: true,
              title: true,
              description: true,
              estimatedMinutes: true,
              sortOrder: true,
              unitId: true,
              grammarTopicId: true,
              grammarTopic: { select: { code: true, cefrLevel: true } },
              unit: { select: { cefrLevel: true } },
            },
            orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
          }) ?? Promise.resolve([] as CachedPublishedLesson[]),
          prisma.learningUnit?.findMany?.({
            orderBy: [{ cefrLevel: 'asc' }, { orderIndex: 'asc' }],
            select: {
              id: true,
              code: true,
              title: true,
              description: true,
              cefrLevel: true,
              orderIndex: true,
            },
          }) ?? Promise.resolve([] as CachedLearningUnit[]),
        ]).then(([lessons, units]) => ({ lessons, units })),
    fetchLevelUpSessionsForBanner(prisma, userId, now),
    hasReceiptStore
      ? readStoredPreferredSkillsForUser(prisma, userId)
      : Promise.resolve(null),
  ]);

  const milestoneLessons = curriculum.lessons;
  const milestoneUnits = curriculum.units;
  const storedSkills = resolvePreferredSkillsWithFallback(
    rawStoredSkills,
    profile.preferredKinds,
    hasReceiptStore,
  );
  const weekFromMs = week[0].from.getTime();
  const nowMs = now.getTime();
  const attempts = completedAttemptRows
    .filter(
      (row) =>
        row.submittedAt != null &&
        row.submittedAt.getTime() >= weekFromMs &&
        row.submittedAt.getTime() <= nowMs,
    )
    .map((row) => ({ lessonId: row.lessonId, submittedAt: row.submittedAt! }));
  const completedMilestoneIds = new Set(
    completedAttemptRows.map((row) => row.lessonId),
  );
  const publishedLessonIdSet = new Set(milestoneLessons.map((l) => l.id));
  let completedLessons: number;
  if (milestoneLessons.length > 0) {
    let count = 0;
    for (const id of completedMilestoneIds) {
      if (publishedLessonIdSet.has(id)) count += 1;
    }
    completedLessons = count;
  } else if (prisma.learningLesson?.count) {
    completedLessons = await prisma.learningLesson.count({
      where: { published: true, attempts: { some: { userId, status: 'COMPLETED' } } },
    });
  } else {
    completedLessons = 0;
  }

  const byDate = new Map(plans.map((plan) => [plan.date, plan]));
  const goalByDate = new Map(plans.map((plan) => [plan.date, plan.dailyGoalMinutes]));
  const current = byDate.get(date);
  const hasAutoAddedSpeaking = Array.isArray(current?.items) &&
    (current.items as PlanItem[]).some(isAutoAddedSpeakingPlanItem);
  const initial = initialReadingLevel(
    placement?.skillResults as Record<string, unknown> | undefined,
    placement?.completedAt,
  );
  const planStatus = !current
    ? 'missing'
    : hasAutoAddedSpeaking ||
      current.policyVersion !== CURRENT_PLAN_POLICY_VERSION ||
      current.preferencesVersion !== profile.preferencesVersion ||
      current.dailyGoalMinutes !== (current.dailyGoalMinutesOverride ?? profile.dailyGoalMinutes) ||
      (placement?.completedAt != null && current.updatedAt < placement.completedAt) ||
      (skill != null && shouldUpgradeFromPlacement(skill, initial))
      ? 'stale'
      : 'ready';

  let plan: Awaited<ReturnType<typeof buildPlanDtoHelper>> | null = null;
  if (current && planStatus === 'ready') {
    const dayStartMs = learningDayStart(current.date).getTime();
    const dayEndMs = dayStartMs + DAY_MS;
    const hasAttemptIds = completedAttemptRows.every(
      (row) => typeof row.id === 'string',
    );
    const todayCompletedAttempts = hasAttemptIds
      ? completedAttemptRows
          .filter(
            (row) =>
              row.submittedAt != null &&
              row.submittedAt.getTime() >= dayStartMs &&
              row.submittedAt.getTime() < dayEndMs,
          )
          .map((row) => ({
            id: row.id!,
            lessonId: row.lessonId,
            status: row.status ?? ('COMPLETED' as LearningAttempt['status']),
            submittedAt: row.submittedAt ?? null,
            historyHiddenAt: row.historyHiddenAt ?? null,
          }))
      : undefined;
    const lessonMetaById = new Map<
      string,
      {
        id: string;
        code: string;
        kind: LearningKind;
        grammarTopic: { code: string } | null;
      }
    >();
    for (const l of milestoneLessons) {
      if (typeof l.code === 'string' && typeof l.kind === 'string') {
        lessonMetaById.set(l.id, {
          id: l.id,
          code: l.code,
          kind: l.kind,
          grammarTopic:
            l.grammarTopic?.code != null ? { code: l.grammarTopic.code } : null,
        });
      }
    }
    plan = await planDto(current, {
      todayCompletedAttempts,
      lessonMetaById: lessonMetaById.size > 0 ? lessonMetaById : undefined,
    });
  }

  const days = buildWeekDaySummaries(
    week,
    date,
    profile.dailyGoalMinutes,
    goalByDate,
    attempts,
    seconds,
    first?.anchorAt ?? null,
  );
  const placementCefr = placement?.estimatedCefr ?? null;
  const effectiveCefr = profile.currentCefr ?? placementCefr;
  const hasAttemptTimestamps = completedAttemptRows.some(
    (row) => 'submittedAt' in row,
  );
  let latestCompletedAtByLessonId: Map<string, Date | null> | undefined;
  if (hasAttemptTimestamps) {
    latestCompletedAtByLessonId = new Map<string, Date | null>();
    for (const row of completedAttemptRows) {
      const next = row.submittedAt ?? null;
      const existing = latestCompletedAtByLessonId.get(row.lessonId);
      if (
        !latestCompletedAtByLessonId.has(row.lessonId) ||
        (next != null && (existing == null || next.getTime() > existing.getTime()))
      ) {
        latestCompletedAtByLessonId.set(row.lessonId, next);
      }
    }
  }
  const milestones = buildCefrMilestones(
    milestoneLessons,
    milestoneUnits,
    completedMilestoneIds,
    effectiveCefr,
    latestCompletedAtByLessonId,
  );
  const cooldownCefr = effectiveCefr ?? 'A1';
  const activeCooldown = await resolveActiveCooldownForCefr(
    prisma,
    userId,
    cooldownCefr,
    now,
    levelUpResult,
  );
  const effectiveCooldown =
    activeCooldown?.triggerType === 'FAST_TRACK' && !activeCooldown.cooldownWaived
      ? null
      : activeCooldown;
  const levelUpBanner = resolveLevelUpBannerHelper(
    effectiveCefr,
    milestones,
    levelUpResult.activeSession,
    effectiveCooldown,
    now,
  );

  return {
    date,
    planStatus,
    plan,
    preferences: preferenceDto(profile, storedSkills),
    today: days[6],
    days,
    totals: {
      completedLessonCount: completedLessons,
      activeSeconds: seconds.get(week.length) ?? 0,
    },
    continueLesson: await fetchHomeLessonHelper(
      prisma,
      userId,
      plan?.continueLessonId ?? null,
      plan == null,
      effectiveCefr,
      {
        lessons: milestoneLessons,
        completedLessonIds: completedMilestoneIds,
      },
    ),
    unreadNotificationCount,
    placementCefr,
    currentCefr: effectiveCefr,
    levelUpBanner,
    milestones,
  };
}

export type ProgressSharedInputs = {
  profile?: UserProfile;
  plans?: { date: string; dailyGoalMinutes: number }[];
  first?: { anchorAt: Date } | null;
  placement?: {
    estimatedCefr: CefrLevel | null;
    skillResults: unknown;
    completedAt: Date | null;
  } | null;
  skillLevel?: LearningSkillLevel | null;
  seconds?: Map<number, number>;
  curriculum?: StaticCurriculumData;
};
export async function buildProgressResponseHelper(params: {
  prisma: PrismaService;
  userId: string;
  now?: Date;
  getProfile: (db: Prisma.TransactionClient | PrismaService, uid: string) => Promise<UserProfile>;
  shouldUpgradeFromPlacement: (
    existing: Pick<LearningSkillLevel, 'source' | 'changedAt'>,
    init: ReturnType<typeof initialReadingLevel>,
  ) => boolean;
  syncPlacementSkillLevel: (
    userId: string,
    today: string,
    placement: { skillResults: unknown; completedAt: Date | null } | null,
  ) => Promise<LearningSkillLevel>;
  getStaticCurriculum?: () => Promise<StaticCurriculumData>;
  shared?: ProgressSharedInputs;
}) {
  const {
    prisma,
    userId,
    now = new Date(),
    getProfile,
    shouldUpgradeFromPlacement,
    syncPlacementSkillLevel,
    getStaticCurriculum,
    shared,
  } = params;
  const today = learningDate(now);
  const start = learningDayStart(today);
  const currentWeekStart = new Date(start.getTime() - 6 * DAY_MS);
  const previousWeekStart = new Date(start.getTime() - 13 * DAY_MS);
  const afterTodayEnd = new Date(start.getTime() + DAY_MS);
  const week = buildLearningWeekWindows(now, today);

  const [
    profile,
    plans,
    attemptStats,
    curriculum,
    first,
    placement,
    skillLevel,
    seconds,
    levelUpResult,
  ] = await Promise.all([
    shared?.profile !== undefined
      ? Promise.resolve(shared.profile)
      : getProfile(prisma, userId),
    shared?.plans !== undefined
      ? Promise.resolve(shared.plans)
      : prisma.learningDayPlan.findMany({
          where: { userId, date: { gte: week[0].date, lte: today } },
          select: { date: true, dailyGoalMinutes: true },
        }),
    progressAttemptSummaryHelper(
      prisma,
      userId,
      currentWeekStart,
      afterTodayEnd,
      currentWeekStart,
      previousWeekStart,
      now,
    ),
    shared?.curriculum !== undefined
      ? Promise.resolve(shared.curriculum)
      : getStaticCurriculum
        ? getStaticCurriculum()
        : Promise.all([
            prisma.learningLesson.findMany({
              where: { published: true },
              select: {
                id: true,
                unitId: true,
                kind: true,
                grammarTopicId: true,
                grammarTopic: { select: { cefrLevel: true } },
              },
            }),
            prisma.learningUnit.findMany({
              orderBy: [{ cefrLevel: 'asc' }, { orderIndex: 'asc' }],
            }),
          ]).then(([lessons, units]) => ({
            lessons: lessons as CachedPublishedLesson[],
            units: units as CachedLearningUnit[],
          })),
    shared?.first !== undefined
      ? Promise.resolve(shared.first)
      : prisma.learningActivitySession.findFirst({
          where: { userId },
          orderBy: { anchorAt: 'asc' },
          select: { anchorAt: true },
        }),
    shared?.placement !== undefined
      ? Promise.resolve(shared.placement)
      : prisma.placementSession?.findFirst?.({
          where: { userId, status: 'COMPLETED' },
          orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
          select: { estimatedCefr: true, skillResults: true, completedAt: true },
        }) ?? Promise.resolve(null),
    shared?.skillLevel !== undefined
      ? Promise.resolve(shared.skillLevel)
      : prisma.learningSkillLevel?.findUnique({
          where: { userId_kind: { userId, kind: 'READING' } },
        }) ?? Promise.resolve(null),
    shared?.seconds !== undefined
      ? Promise.resolve(shared.seconds)
      : queryHomeActiveSeconds(prisma, userId, [...week, { from: new Date(0), to: now }]),
    fetchLevelUpSessionsForBanner(prisma, userId, now),
  ]);

  const totalLessons = curriculum.lessons;
  const units = curriculum.units;

  const goalByDate = new Map(plans.map((p) => [p.date, p.dailyGoalMinutes]));
  const dailyByDate = new Map(
    (attemptStats?.dailyCounts ?? []).map((d) => [d.date, d]),
  );
  const days = week.map((day, index) => {
    const dayStats = dailyByDate.get(day.date);
    const completedLessonCount = Number(dayStats?.completedLessonCount ?? 0);
    const completedAttemptCount = Number(dayStats?.completedAttemptCount ?? 0);
    const activeSeconds = seconds.get(index) ?? 0;
    const target =
      goalByDate.get(day.date) ??
      (day.date === today ? profile.dailyGoalMinutes : null);
    return {
      date: day.date,
      dailyGoalMinutes: target,
      activeSeconds,
      goalMet: target != null && activeSeconds >= target * 60,
      completedLessonCount,
      completedAttemptCount,
      hasActivity: activeSeconds > 0 || completedAttemptCount > 0,
      timeMeasured: first != null && learningDate(first.anchorAt) <= day.date,
    };
  });
  const completedPublishedIds = new Set<string>(
    attemptStats?.completedPublishedIds ?? [],
  );
  const latestCompletedAtByLessonId = Array.isArray(
    attemptStats?.completedPublishedLatest,
  )
    ? new Map<string, Date | null>(
        attemptStats.completedPublishedLatest.map((item) => [
          item.lessonId,
          item.submittedAtIso ? new Date(item.submittedAtIso) : null,
        ]),
      )
    : undefined;
  const measuredDays = days.filter((d) => d.timeMeasured);
  const averageActiveSeconds = measuredDays.length
    ? Math.round(
      measuredDays.reduce((sum, d) => sum + d.activeSeconds, 0) /
      measuredDays.length,
    )
    : 0;
  const latestByKindMap = new Map(
    (attemptStats?.latestByKind ?? []).map((r) => [r.kind, r]),
  );
  const latestResults = Object.values(LearningKind).flatMap((kind) => {
    const a = latestByKindMap.get(kind);
    if (!a) return [];
    const correctCount = Number(a.correctCount);
    const totalQuestions = Number(a.totalQuestions);
    return [
      {
        kind,
        correctCount,
        totalQuestions,
        scoreRatio: correctCount / totalQuestions,
        submittedAt: a.submittedAtIso ? new Date(a.submittedAtIso) : null,
        lessonTitle: a.lessonTitle,
      },
    ];
  });
  const validScoreCount = Number(attemptStats?.validScoreCount ?? 0);
  const currentWeekCount = Number(attemptStats?.currentWeekCount ?? 0);
  const previousWeekCount = Number(attemptStats?.previousWeekCount ?? 0);
  const averageScore =
    validScoreCount > 0
      ? Math.round(Number(attemptStats?.allScoreSum ?? 0) / validScoreCount)
      : null;
  const currentWeekAverage =
    currentWeekCount > 0
      ? Math.round(Number(attemptStats?.currentWeekSum ?? 0) / currentWeekCount)
      : null;
  const previousWeekAverage =
    previousWeekCount > 0
      ? Math.round(Number(attemptStats?.previousWeekSum ?? 0) / previousWeekCount)
      : null;
  const scoreStats = {
    averageScore,
    completedAttemptCount: validScoreCount,
    currentWeekAverage,
    previousWeekAverage,
    deltaPercent:
      currentWeekAverage != null && previousWeekAverage != null
        ? currentWeekAverage - previousWeekAverage
        : null,
  };

  const placementInit = initialReadingLevel(
    placement?.skillResults as Record<string, unknown> | undefined,
    placement?.completedAt,
  );
  let activeSkill = skillLevel;
  if (
    activeSkill &&
    shouldUpgradeFromPlacement(activeSkill, placementInit) &&
    typeof prisma.$transaction === 'function'
  ) {
    activeSkill = await syncPlacementSkillLevel(userId, today, placement);
  }
  const readingLevel = activeSkill
    ? {
      cefrLevel: activeSkill.cefrLevel,
      source: activeSkill.source,
      previousCefr: activeSkill.previousCefr,
      changedAt: activeSkill.changedAt,
    }
    : { ...placementInit, previousCefr: null };
  const placementCefr = placement?.estimatedCefr ?? null;
  const effectiveCefr = profile.currentCefr ?? placementCefr;
  const progressMilestones = buildCefrMilestones(
    totalLessons,
    units,
    completedPublishedIds,
    effectiveCefr,
    latestCompletedAtByLessonId,
  );
  const cooldownCefr = effectiveCefr ?? 'A1';
  const activeCooldown = await resolveActiveCooldownForCefr(
    prisma,
    userId,
    cooldownCefr,
    now,
    levelUpResult,
  );
  const effectiveCooldown =
    activeCooldown?.triggerType === 'FAST_TRACK' && !activeCooldown.cooldownWaived
      ? null
      : activeCooldown;
  const levelUpBanner = resolveLevelUpBannerHelper(
    effectiveCefr,
    progressMilestones,
    levelUpResult.activeSession,
    effectiveCooldown,
    now,
  );

  return {
    today: days[6],
    days,
    totals: {
      totalLessons: totalLessons.length,
      completedLessonCount: completedPublishedIds.size,
      completedAttemptCount: Number(attemptStats?.completedAttemptCount ?? 0),
      activeAttemptCount: Number(attemptStats?.activeAttemptCount ?? 0),
      activeSeconds: seconds.get(week.length) ?? 0,
      averageActiveSeconds,
      averageStudyMinutes: Math.floor(averageActiveSeconds / 60),
    },
    units: buildProgressUnits(units, totalLessons, completedPublishedIds),
    milestones: progressMilestones,
    scoreStats,
    latestResults,
    placement: placement?.skillResults ?? null,
    placementCefr,
    currentCefr: effectiveCefr,
    levelUpBanner,
    recommendedLevels: { reading: readingLevel },
    trackingStartedAt: first?.anchorAt ?? null,
  };
}

export async function buildProgressWithExtendedHelper(params: {
  prisma: PrismaService;
  userId: string;
  now?: Date;
  getProfile: (db: Prisma.TransactionClient | PrismaService, uid: string) => Promise<UserProfile>;
  shouldUpgradeFromPlacement: (
    existing: Pick<LearningSkillLevel, 'source' | 'changedAt'>,
    init: ReturnType<typeof initialReadingLevel>,
  ) => boolean;
  syncPlacementSkillLevel: (
    userId: string,
    today: string,
    placement: { skillResults: unknown; completedAt: Date | null } | null,
  ) => Promise<LearningSkillLevel>;
  getStaticCurriculum: () => Promise<StaticCurriculumData>;
}): Promise<
  Awaited<ReturnType<typeof buildProgressResponseHelper>> & {
    extended: ProgressExtendedResponse;
  }
> {
  const {
    prisma,
    userId,
    now = new Date(),
    getProfile,
    shouldUpgradeFromPlacement,
    syncPlacementSkillLevel,
    getStaticCurriculum,
  } = params;

  const today = learningDate(now);
  const todayStart = learningDayStart(today);
  const days28Windows = Array.from({ length: 28 }, (_, i) => {
    const from = new Date(todayStart.getTime() - (27 - i) * DAY_MS);
    return {
      date: learningDate(from),
      from,
      to: new Date(Math.min(from.getTime() + DAY_MS, now.getTime())),
    };
  });

  const [
    profile,
    plans28,
    first,
    placement,
    skillLevel,
    secondsAll,
    curriculum,
    writingHistory,
  ] = await Promise.all([
    getProfile(prisma, userId),
    prisma.learningDayPlan?.findMany?.({
      where: { userId, date: { gte: days28Windows[0].date, lte: today } },
      select: { date: true, dailyGoalMinutes: true },
    }) ?? Promise.resolve([] as { date: string; dailyGoalMinutes: number }[]),
    prisma.learningActivitySession?.findFirst?.({
      where: { userId },
      orderBy: { anchorAt: 'asc' },
      select: { anchorAt: true },
    }) ?? Promise.resolve(null),
    prisma.placementSession?.findFirst?.({
      where: { userId, status: 'COMPLETED' },
      orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
      select: { estimatedCefr: true, skillResults: true, completedAt: true },
    }) ?? Promise.resolve(null),
    prisma.learningSkillLevel?.findUnique?.({
      where: { userId_kind: { userId, kind: 'READING' } },
    }) ?? Promise.resolve(null),
    typeof prisma.$queryRaw === 'function'
      ? queryHomeActiveSeconds(prisma, userId, [
          ...days28Windows,
          { from: new Date(0), to: now },
        ])
      : Promise.resolve(new Map<number, number>()),
    getStaticCurriculum(),
    readWritingHistoryForUser(prisma, userId),
  ]);

  const weekStartDate = days28Windows[21].date;
  const plans7 = plans28.filter((p) => p.date >= weekStartDate);
  const secondsWeekAndAll = new Map<number, number>();
  for (let i = 0; i < 7; i += 1) {
    const sec = secondsAll.get(21 + i);
    if (sec !== undefined) secondsWeekAndAll.set(i, sec);
  }
  const totalSec = secondsAll.get(28);
  if (totalSec !== undefined) secondsWeekAndAll.set(7, totalSec);

  const publishedLessonsForExtended = curriculum.lessons.map((l) => ({
    ...l,
    title: l.title ?? 'Bài học',
  }));

  const [progress, extended] = await Promise.all([
    buildProgressResponseHelper({
      prisma,
      userId,
      now,
      getProfile,
      shouldUpgradeFromPlacement,
      syncPlacementSkillLevel,
      getStaticCurriculum,
      shared: {
        profile,
        plans: plans7,
        first,
        placement,
        skillLevel,
        seconds: secondsWeekAndAll,
        curriculum,
      },
    }),
    buildProgressExtendedHelper({
      prisma,
      userId,
      now,
      getProfile,
      shared: {
        profile,
        plans: plans28,
        firstSession: first,
        activeSecondsMap: secondsAll,
        publishedLessons: publishedLessonsForExtended,
        units: curriculum.units,
        placement,
        readingSkillLevel: skillLevel,
        writingHistory,
      },
    }),
  ]);

  return {
    ...progress,
    extended,
  };
}
