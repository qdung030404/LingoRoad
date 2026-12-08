import { Injectable, Optional } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import {
  AssessmentSkill,
  LearningKind,
  Prisma,
  UserRole,
  UserStatus,
} from '@prisma/client';
import { CEFR_CAN_DO_DESCRIPTORS } from '../../assessment/constants/cefr-can-do-matrix.constant';
import { AssessmentCacheService } from '../../assessment/services/assessment-cache.service';
import {
  LISTENING_SKILL_CODES,
  READING_SKILL_CODES,
} from '../../learning/learning.types';
import { PrismaService } from '../../prisma/prisma.service';
import {
  DASHBOARD_CACHE_TTL_SECONDS,
  DASHBOARD_TIMEFRAMES,
  DashboardOverviewResponse,
  FORCE_REFRESH_COOLDOWN_MS,
  getTimeframeStartDate,
  normalizeTimeframe,
  RecentActivityItem,
  SkillMasteryStat,
} from './analytics/admin-analytics.types';

export type {
  CefrAttemptStat,
  DashboardOverviewResponse,
  DashboardTimeframe,
  HardAssessmentItemAlert,
  LearningTrendPoint,
  RecentActivityItem,
  SkillMasteryStat,
} from './analytics/admin-analytics.types';

@Injectable()
export class AdminAnalyticsService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly cacheService?: AssessmentCacheService,
  ) {}

  @OnEvent('admin.data.mutated')
  async invalidateDashboardCache(): Promise<void> {
    if (!this.cacheService) return;
    await Promise.all(
      DASHBOARD_TIMEFRAMES.map((tf) =>
        this.cacheService!.del(`lingoroad:admin:dashboard:${tf}`),
      ),
    );
  }

  async getDashboard(
    rawTimeframe?: string,
    forceRefresh = false,
  ): Promise<DashboardOverviewResponse> {
    const timeframe = normalizeTimeframe(rawTimeframe);
    const cacheKey = `lingoroad:admin:dashboard:${timeframe}`;

    if (this.cacheService) {
      const cached = await this.cacheService.get<DashboardOverviewResponse>(cacheKey);
      if (cached) {
        if (!forceRefresh) {
          return cached;
        }
        const generatedAtMs = Date.parse(cached.generatedAt);
        if (
          Number.isFinite(generatedAtMs) &&
          Date.now() - generatedAtMs < FORCE_REFRESH_COOLDOWN_MS
        ) {
          return cached;
        }
      }
    }

    const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
    const sinceDate = getTimeframeStartDate(timeframe);
    const bucketTruncSql =
      timeframe === '7_DAYS' || timeframe === '30_DAYS'
        ? Prisma.sql`DATE_TRUNC('day', la.started_at)`
        : Prisma.sql`DATE_TRUNC('week', la.started_at)`;

    const attemptDateWhere = sinceDate ? { startedAt: { gte: sinceDate } } : {};
    const placementDateWhere = sinceDate ? { startedAt: { gte: sinceDate } } : {};

    type AnalyticsCountsSqlRow = {
      __analyticsCounts?: boolean;
      totalUsers: number;
      learnerUsers: number;
      adminUsers: number;
      activeUsers: number;
      suspendedUsers: number;
      lessonsTotal: number;
      lessonsPublished: number;
      unitsTotal: number;
      assessmentItemsTotal: number;
      speakingPromptsTotal: number;
      curatedTopicsTotal: number;
      grammarTopicsTotal: number;
      learningAttemptsTotal: number;
      learningAttemptsCompleted: number;
      placementSessionsTotal: number;
    };

    const loadGroupedCounts = async (): Promise<AnalyticsCountsSqlRow> => {
      if (typeof this.prisma.$queryRaw === 'function') {
        try {
          const rows = await this.prisma.$queryRaw<AnalyticsCountsSqlRow[]>(
            sinceDate
              ? Prisma.sql`
                  SELECT
                    TRUE AS "__analyticsCounts",
                    (SELECT COUNT(*)::int FROM users) AS "totalUsers",
                    (SELECT COUNT(*) FILTER (WHERE role = 'LEARNER')::int FROM users) AS "learnerUsers",
                    (SELECT COUNT(*) FILTER (WHERE role = 'ADMIN')::int FROM users) AS "adminUsers",
                    (SELECT COUNT(*) FILTER (WHERE status = 'ACTIVE')::int FROM users) AS "activeUsers",
                    (SELECT COUNT(*) FILTER (WHERE status = 'SUSPENDED')::int FROM users) AS "suspendedUsers",
                    (SELECT COUNT(*)::int FROM learning_lessons) AS "lessonsTotal",
                    (SELECT COUNT(*) FILTER (WHERE published = true)::int FROM learning_lessons) AS "lessonsPublished",
                    (SELECT COUNT(*)::int FROM learning_units) AS "unitsTotal",
                    (SELECT COUNT(*)::int FROM assessment_items) AS "assessmentItemsTotal",
                    (SELECT COUNT(*)::int FROM speaking_prompts) AS "speakingPromptsTotal",
                    (SELECT COUNT(*)::int FROM vocabulary_topics) AS "curatedTopicsTotal",
                    (SELECT COUNT(*)::int FROM grammar_topics) AS "grammarTopicsTotal",
                    (SELECT COUNT(*)::int FROM learning_attempts WHERE started_at >= ${sinceDate}) AS "learningAttemptsTotal",
                    (SELECT COUNT(*) FILTER (WHERE status = 'COMPLETED')::int FROM learning_attempts WHERE started_at >= ${sinceDate}) AS "learningAttemptsCompleted",
                    (SELECT COUNT(*)::int FROM placement_sessions WHERE started_at >= ${sinceDate}) AS "placementSessionsTotal"
                `
              : Prisma.sql`
                  SELECT
                    TRUE AS "__analyticsCounts",
                    (SELECT COUNT(*)::int FROM users) AS "totalUsers",
                    (SELECT COUNT(*) FILTER (WHERE role = 'LEARNER')::int FROM users) AS "learnerUsers",
                    (SELECT COUNT(*) FILTER (WHERE role = 'ADMIN')::int FROM users) AS "adminUsers",
                    (SELECT COUNT(*) FILTER (WHERE status = 'ACTIVE')::int FROM users) AS "activeUsers",
                    (SELECT COUNT(*) FILTER (WHERE status = 'SUSPENDED')::int FROM users) AS "suspendedUsers",
                    (SELECT COUNT(*)::int FROM learning_lessons) AS "lessonsTotal",
                    (SELECT COUNT(*) FILTER (WHERE published = true)::int FROM learning_lessons) AS "lessonsPublished",
                    (SELECT COUNT(*)::int FROM learning_units) AS "unitsTotal",
                    (SELECT COUNT(*)::int FROM assessment_items) AS "assessmentItemsTotal",
                    (SELECT COUNT(*)::int FROM speaking_prompts) AS "speakingPromptsTotal",
                    (SELECT COUNT(*)::int FROM vocabulary_topics) AS "curatedTopicsTotal",
                    (SELECT COUNT(*)::int FROM grammar_topics) AS "grammarTopicsTotal",
                    (SELECT COUNT(*)::int FROM learning_attempts) AS "learningAttemptsTotal",
                    (SELECT COUNT(*) FILTER (WHERE status = 'COMPLETED')::int FROM learning_attempts) AS "learningAttemptsCompleted",
                    (SELECT COUNT(*)::int FROM placement_sessions) AS "placementSessionsTotal"
                `,
          );
          if (Array.isArray(rows) && rows[0]?.__analyticsCounts === true) {
            return {
              totalUsers: Number(rows[0].totalUsers ?? 0),
              learnerUsers: Number(rows[0].learnerUsers ?? 0),
              adminUsers: Number(rows[0].adminUsers ?? 0),
              activeUsers: Number(rows[0].activeUsers ?? 0),
              suspendedUsers: Number(rows[0].suspendedUsers ?? 0),
              lessonsTotal: Number(rows[0].lessonsTotal ?? 0),
              lessonsPublished: Number(rows[0].lessonsPublished ?? 0),
              unitsTotal: Number(rows[0].unitsTotal ?? 0),
              assessmentItemsTotal: Number(rows[0].assessmentItemsTotal ?? 0),
              speakingPromptsTotal: Number(rows[0].speakingPromptsTotal ?? 0),
              curatedTopicsTotal: Number(rows[0].curatedTopicsTotal ?? 0),
              grammarTopicsTotal: Number(rows[0].grammarTopicsTotal ?? 0),
              learningAttemptsTotal: Number(rows[0].learningAttemptsTotal ?? 0),
              learningAttemptsCompleted: Number(rows[0].learningAttemptsCompleted ?? 0),
              placementSessionsTotal: Number(rows[0].placementSessionsTotal ?? 0),
            };
          }
        } catch {
          // Fall back to Prisma count delegates when running against partial mocks.
        }
      }

      const [
        totalUsers,
        learnerUsers,
        adminUsers,
        activeUsers,
        suspendedUsers,
        lessonsTotal,
        lessonsPublished,
        unitsTotal,
        assessmentItemsTotal,
        speakingPromptsTotal,
        curatedTopicsTotal,
        grammarTopicsTotal,
        learningAttemptsTotal,
        learningAttemptsCompleted,
        placementSessionsTotal,
      ] = await Promise.all([
        this.prisma.user.count(),
        this.prisma.user.count({ where: { role: UserRole.LEARNER } }),
        this.prisma.user.count({ where: { role: UserRole.ADMIN } }),
        this.prisma.user.count({ where: { status: UserStatus.ACTIVE } }),
        this.prisma.user.count({ where: { status: UserStatus.SUSPENDED } }),
        this.prisma.learningLesson.count(),
        this.prisma.learningLesson.count({ where: { published: true } }),
        this.prisma.learningUnit.count(),
        this.prisma.assessmentItem.count(),
        this.prisma.speakingPrompt.count(),
        this.prisma.curatedTopic.count(),
        this.prisma.grammarTopic.count(),
        this.prisma.learningAttempt.count({ where: attemptDateWhere }),
        this.prisma.learningAttempt.count({
          where: { ...attemptDateWhere, status: 'COMPLETED' },
        }),
        this.prisma.placementSession.count({ where: placementDateWhere }),
      ]);
      return {
        totalUsers,
        learnerUsers,
        adminUsers,
        activeUsers,
        suspendedUsers,
        lessonsTotal,
        lessonsPublished,
        unitsTotal,
        assessmentItemsTotal,
        speakingPromptsTotal,
        curatedTopicsTotal,
        grammarTopicsTotal,
        learningAttemptsTotal,
        learningAttemptsCompleted,
        placementSessionsTotal,
      };
    };

    const [
      counts,
      active30dCount,
      lessonsByKindRaw,
      distinctItemSkillCodes,
      lessonMasteryRows,
      assessmentMasteryRows,
      speakingMasteryRows,
      attemptsByCefrRows,
      learningTrendRows,
      hardItemRows,
      recentUsers,
      recentCompletedAttempts,
      recentCompletedPlacements,
    ] = await Promise.all([
      loadGroupedCounts(),
      this.prisma.user.count({
        where: {
          role: UserRole.LEARNER,
          OR: [
            { learningAttempts: { some: { startedAt: { gte: thirtyDaysAgo } } } },
            { placementSessions: { some: { startedAt: { gte: thirtyDaysAgo } } } },
            { vocabularyReviews: { some: { startedAt: { gte: thirtyDaysAgo } } } },
            { speakingSubmissions: { some: { createdAt: { gte: thirtyDaysAgo } } } },
            { voiceConversations: { some: { createdAt: { gte: thirtyDaysAgo } } } },
          ],
        },
      }),
      this.prisma.learningLesson.groupBy({
        by: ['kind'],
        _count: { id: true },
      }),
      this.prisma.assessmentItem.groupBy({
        by: ['skillCode'],
      }),
      this.prisma.$queryRaw<
        Array<{ kind: LearningKind; correct_sum: bigint | number; total_sum: bigint | number }>
      >(
        sinceDate
          ? Prisma.sql`
              SELECT ll.kind AS kind,
                     COALESCE(SUM(la.correct_count), 0) AS correct_sum,
                     COALESCE(SUM(la.total_questions), 0) AS total_sum
              FROM learning_attempts la
              INNER JOIN learning_lessons ll ON ll.id = la.lesson_id
              WHERE la.status = 'COMPLETED'
                AND la.correct_count IS NOT NULL
                AND la.total_questions > 0
                AND la.started_at >= ${sinceDate}
              GROUP BY ll.kind
            `
          : Prisma.sql`
              SELECT ll.kind AS kind,
                     COALESCE(SUM(la.correct_count), 0) AS correct_sum,
                     COALESCE(SUM(la.total_questions), 0) AS total_sum
              FROM learning_attempts la
              INNER JOIN learning_lessons ll ON ll.id = la.lesson_id
              WHERE la.status = 'COMPLETED'
                AND la.correct_count IS NOT NULL
                AND la.total_questions > 0
              GROUP BY ll.kind
            `,
      ),
      this.prisma.$queryRaw<
        Array<{ skill: AssessmentSkill | null; correct_count: bigint | number; total_count: bigint | number }>
      >(
        sinceDate
          ? Prisma.sql`
              SELECT ai.skill AS skill,
                     SUM(CASE WHEN ar.is_correct THEN 1 ELSE 0 END) AS correct_count,
                     COUNT(*) AS total_count
              FROM assessment_responses ar
              INNER JOIN assessment_items ai ON ai.id = ar.item_id
              WHERE ar.created_at >= ${sinceDate}
              GROUP BY ai.skill
            `
          : Prisma.sql`
              SELECT ai.skill AS skill,
                     SUM(CASE WHEN ar.is_correct THEN 1 ELSE 0 END) AS correct_count,
                     COUNT(*) AS total_count
              FROM assessment_responses ar
              INNER JOIN assessment_items ai ON ai.id = ar.item_id
              GROUP BY ai.skill
            `,
      ),
      this.prisma.$queryRaw<
        Array<{ avg_score: number | null; sample_count: bigint | number }>
      >(
        sinceDate
          ? Prisma.sql`
              SELECT AVG(
                       CASE
                         WHEN (ss.result->>'overall') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'overall')::numeric
                         WHEN (ss.result->>'pronunciation') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'pronunciation')::numeric
                         WHEN (ss.result->>'overallScore') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'overallScore')::numeric
                         WHEN (ss.result->>'score') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'score')::numeric
                         ELSE NULL
                       END
                     )::double precision AS avg_score,
                     COUNT(*) AS sample_count
              FROM speaking_submissions ss
              WHERE ss.status = 'SUCCEEDED'
                AND ss.created_at >= ${sinceDate}
            `
          : Prisma.sql`
              SELECT AVG(
                       CASE
                         WHEN (ss.result->>'overall') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'overall')::numeric
                         WHEN (ss.result->>'pronunciation') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'pronunciation')::numeric
                         WHEN (ss.result->>'overallScore') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'overallScore')::numeric
                         WHEN (ss.result->>'score') ~ '^[0-9]+(\\.[0-9]+)?$' THEN (ss.result->>'score')::numeric
                         ELSE NULL
                       END
                     )::double precision AS avg_score,
                     COUNT(*) AS sample_count
              FROM speaking_submissions ss
              WHERE ss.status = 'SUCCEEDED'
            `,
      ),
      this.prisma.$queryRaw<Array<{ cefr_level: string; attempt_count: bigint | number }>>(
        sinceDate
          ? Prisma.sql`
              SELECT COALESCE(lu.cefr_level::text, 'UNASSIGNED') AS cefr_level,
                     COUNT(*) AS attempt_count
              FROM learning_attempts la
              INNER JOIN learning_lessons ll ON ll.id = la.lesson_id
              LEFT JOIN learning_units lu ON lu.id = ll.unit_id
              WHERE la.started_at >= ${sinceDate}
              GROUP BY 1
              ORDER BY 1 ASC
            `
          : Prisma.sql`
              SELECT COALESCE(lu.cefr_level::text, 'UNASSIGNED') AS cefr_level,
                     COUNT(*) AS attempt_count
              FROM learning_attempts la
              INNER JOIN learning_lessons ll ON ll.id = la.lesson_id
              LEFT JOIN learning_units lu ON lu.id = ll.unit_id
              GROUP BY 1
              ORDER BY 1 ASC
            `,
      ),
      this.prisma.$queryRaw<
        Array<{ bucket: Date; attempts: bigint | number; active_users: bigint | number }>
      >(
        sinceDate
          ? Prisma.sql`
              SELECT ${bucketTruncSql} AS bucket,
                     COUNT(*) AS attempts,
                     COUNT(DISTINCT la.user_id) AS active_users
              FROM learning_attempts la
              WHERE la.started_at >= ${sinceDate}
              GROUP BY 1
              ORDER BY 1 ASC
            `
          : Prisma.sql`
              SELECT ${bucketTruncSql} AS bucket,
                     COUNT(*) AS attempts,
                     COUNT(DISTINCT la.user_id) AS active_users
              FROM learning_attempts la
              GROUP BY 1
              ORDER BY 1 ASC
            `,
      ),
      this.prisma.$queryRaw<
        Array<{
          id: string;
          external_id: string | null;
          skill_code: string;
          cefr_level: string;
          prompt: string;
          total_responses: bigint | number;
          wrong_rate_percent: number;
        }>
      >(Prisma.sql`
        SELECT ai.id,
               ai.external_id,
               ai.skill_code,
               ai.cefr_level::text AS cefr_level,
               ai.prompt,
               COUNT(ar.id) AS total_responses,
               ROUND((SUM(CASE WHEN ar.is_correct THEN 0 ELSE 1 END)::numeric / COUNT(ar.id)::numeric) * 100)::int AS wrong_rate_percent
        FROM assessment_items ai
        INNER JOIN assessment_responses ar ON ar.item_id = ai.id
        GROUP BY ai.id, ai.external_id, ai.skill_code, ai.cefr_level, ai.prompt
        HAVING COUNT(ar.id) >= 5
           AND (SUM(CASE WHEN ar.is_correct THEN 0 ELSE 1 END)::numeric / COUNT(ar.id)::numeric) > 0.75
        ORDER BY wrong_rate_percent DESC, total_responses DESC
        LIMIT 10
      `),
      this.prisma.user.findMany({
        take: 5,
        orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
        select: {
          id: true,
          email: true,
          name: true,
          role: true,
          status: true,
          createdAt: true,
        },
      }),
      this.prisma.learningAttempt.findMany({
        where: { status: 'COMPLETED', submittedAt: { not: null } },
        take: 5,
        orderBy: [{ submittedAt: 'desc' }, { id: 'desc' }],
        select: {
          id: true,
          submittedAt: true,
          lessonSnapshot: true,
          user: { select: { email: true } },
        },
      }),
      this.prisma.placementSession.findMany({
        where: { status: 'COMPLETED', completedAt: { not: null } },
        take: 5,
        orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
        select: {
          id: true,
          estimatedCefr: true,
          completedAt: true,
          user: { select: { email: true } },
        },
      }),
    ]);

    const {
      totalUsers,
      learnerUsers,
      adminUsers,
      activeUsers,
      suspendedUsers,
      lessonsTotal,
      lessonsPublished,
      unitsTotal,
      assessmentItemsTotal,
      speakingPromptsTotal,
      curatedTopicsTotal,
      grammarTopicsTotal,
      learningAttemptsTotal,
      learningAttemptsCompleted,
      placementSessionsTotal,
    } = counts;

    const skillSet = new Set<string>([
      ...CEFR_CAN_DO_DESCRIPTORS.map((d) => d.skillCode),
      ...READING_SKILL_CODES,
      ...LISTENING_SKILL_CODES,
      ...distinctItemSkillCodes.map((row) => row.skillCode),
    ]);

    const masteryBuckets: Record<
      Exclude<SkillMasteryStat['group'], 'speaking'>,
      { correct: number; total: number }
    > = {
      listening: { correct: 0, total: 0 },
      grammar: { correct: 0, total: 0 },
      vocabulary: { correct: 0, total: 0 },
      writing: { correct: 0, total: 0 },
      reading: { correct: 0, total: 0 },
    };

    let overallCorrect = 0;
    let overallTotal = 0;

    for (const row of lessonMasteryRows) {
      const correct = Number(row.correct_sum ?? 0);
      const total = Number(row.total_sum ?? 0);
      if (total <= 0) continue;
      overallCorrect += correct;
      overallTotal += total;

      if (row.kind === LearningKind.LISTENING) {
        masteryBuckets.listening.correct += correct;
        masteryBuckets.listening.total += total;
      } else if (row.kind === LearningKind.GRAMMAR) {
        masteryBuckets.grammar.correct += correct;
        masteryBuckets.grammar.total += total;
      } else if (row.kind === LearningKind.VOCABULARY) {
        masteryBuckets.vocabulary.correct += correct;
        masteryBuckets.vocabulary.total += total;
      } else if (row.kind === LearningKind.READING) {
        masteryBuckets.reading.correct += correct;
        masteryBuckets.reading.total += total;
      }
    }

    for (const row of assessmentMasteryRows) {
      const correct = Number(row.correct_count ?? 0);
      const total = Number(row.total_count ?? 0);
      if (total <= 0) continue;
      overallCorrect += correct;
      overallTotal += total;

      if (row.skill === AssessmentSkill.LISTENING) {
        masteryBuckets.listening.correct += correct;
        masteryBuckets.listening.total += total;
      } else if (row.skill === AssessmentSkill.READING) {
        masteryBuckets.reading.correct += correct;
        masteryBuckets.reading.total += total;
      } else if (row.skill === AssessmentSkill.WRITING) {
        masteryBuckets.writing.correct += correct;
        masteryBuckets.writing.total += total;
      }
    }

    const speakingRow = speakingMasteryRows[0];
    const speakingSampleCount = Number(speakingRow?.sample_count ?? 0);
    const speakingAvg =
      typeof speakingRow?.avg_score === 'number' && Number.isFinite(speakingRow.avg_score)
        ? Math.min(100, Math.max(0, Math.round(speakingRow.avg_score)))
        : 0;

    const masteryOrder: Array<Exclude<SkillMasteryStat['group'], 'speaking'>> = [
      'listening',
      'grammar',
      'vocabulary',
      'writing',
      'reading',
    ];
    const masteryBySkill: SkillMasteryStat[] = [
      ...masteryOrder.map((group) => {
        const bucket = masteryBuckets[group];
        return {
          group,
          sampleCount: bucket.total,
          accuracyPercent:
            bucket.total > 0
              ? Math.round((bucket.correct / bucket.total) * 100)
              : 0,
        };
      }),
      {
        group: 'speaking',
        sampleCount: speakingSampleCount,
        accuracyPercent: speakingAvg,
      },
    ];

    const kindMap = new Map<LearningKind, number>(
      lessonsByKindRaw.map((row) => [row.kind, row._count.id]),
    );
    const orderedKinds: LearningKind[] = [
      LearningKind.GRAMMAR,
      LearningKind.VOCABULARY,
      LearningKind.READING,
      LearningKind.LISTENING,
    ];

    const mergedActivities: RecentActivityItem[] = [
      ...recentCompletedAttempts.map((item) => {
        const title =
          (item.lessonSnapshot as { title?: string })?.title || 'bài học';
        return {
          id: `attempt-${item.id}`,
          action: 'complete · learning_lesson',
          target: title,
          actorEmail: item.user.email,
          createdAt: item.submittedAt!,
        };
      }),
      ...recentCompletedPlacements.map((item) => ({
        id: `placement-${item.id}`,
        action: 'complete · placement_test',
        target: item.estimatedCefr ? `CEFR ${item.estimatedCefr}` : 'Đánh giá đầu vào',
        actorEmail: item.user.email,
        createdAt: item.completedAt!,
      })),
      ...recentUsers.map((user) => ({
        id: `user-${user.id}`,
        action: 'register · user_account',
        target: user.name,
        actorEmail: user.email,
        createdAt: user.createdAt,
      })),
    ]
      .sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime())
      .slice(0, 5);

    const response: DashboardOverviewResponse = {
      timeframe,
      generatedAt: new Date().toISOString(),
      users: {
        total: totalUsers,
        learners: learnerUsers,
        admins: adminUsers,
        active: activeUsers,
        suspended: suspendedUsers,
        active30d: active30dCount,
      },
      content: {
        skillsTotal: skillSet.size,
        unitsTotal,
        lessonsTotal,
        lessonsPublished,
        assessmentItemsTotal,
        speakingPromptsTotal,
        curatedTopicsTotal,
        grammarTopicsTotal,
      },
      activity: {
        learningAttemptsTotal,
        learningAttemptsCompleted,
        placementSessionsTotal,
        totalAnsweredQuestions: overallTotal,
        accuracyPercent:
          overallTotal > 0
            ? Math.round((overallCorrect / overallTotal) * 100)
            : 0,
      },
      lessonsByKind: orderedKinds.map((kind) => ({
        kind,
        count: kindMap.get(kind) ?? 0,
      })),
      masteryBySkill,
      attemptsByCefr: attemptsByCefrRows.map((r) => ({
        cefrLevel: r.cefr_level,
        count: Number(r.attempt_count ?? 0),
      })),
      learningTrend: learningTrendRows.map((r) => ({
        bucket:
          r.bucket instanceof Date
            ? r.bucket.toISOString().slice(0, 10)
            : String(r.bucket).slice(0, 10),
        attempts: Number(r.attempts ?? 0),
        activeUsers: Number(r.active_users ?? 0),
      })),
      hardItems: hardItemRows.map((r) => ({
        id: r.id,
        externalId: r.external_id,
        skillCode: r.skill_code,
        cefrLevel: r.cefr_level,
        prompt: r.prompt.slice(0, 140),
        totalResponses: Number(r.total_responses ?? 0),
        wrongRatePercent: Number(r.wrong_rate_percent ?? 0),
      })),
      recentActivities: mergedActivities,
      recentUsers,
    };

    if (this.cacheService) {
      await this.cacheService.set(cacheKey, response, DASHBOARD_CACHE_TTL_SECONDS);
    }

    return response;
  }
}
