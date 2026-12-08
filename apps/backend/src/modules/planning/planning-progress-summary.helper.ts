import { CefrLevel, LearningKind } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { MILESTONE_CEFR_ORDER } from './planning.helpers';

export function resolveLevelUpBannerHelper(
  effectiveCefr: CefrLevel | null,
  milestones: ReadonlyArray<{ cefrLevel: CefrLevel; totalLessons: number; completedLessonCount: number }>,
  activeSession: {
    id: string;
    fromCefr: CefrLevel;
    toCefr: CefrLevel;
    expiresAt: Date;
    stages: ReadonlyArray<{ status: string }>;
  } | null,
  activeCooldown: { cooldownUntil: Date | null } | null,
  now: Date,
) {
  if (activeSession && activeSession.expiresAt > now) {
    const completedStages = activeSession.stages.filter(
      (s) => s.status === 'PASSED' || s.status === 'FAILED',
    ).length;
    return {
      status: 'IN_PROGRESS' as const,
      sessionId: activeSession.id,
      fromCefr: activeSession.fromCefr,
      toCefr: activeSession.toCefr,
      completedStages,
      totalStages: 4,
    };
  }
  const current = effectiveCefr ?? 'A1';
  const idx = MILESTONE_CEFR_ORDER.indexOf(current);
  if (idx < 0 || idx >= MILESTONE_CEFR_ORDER.length - 1) return null;
  const nextCefr = MILESTONE_CEFR_ORDER[idx + 1];
  const milestone = milestones.find((m) => m.cefrLevel === current);
  if (!milestone || milestone.totalLessons <= 0) return null;
  if (milestone.completedLessonCount / milestone.totalLessons < 0.8) return null;
  if (activeCooldown?.cooldownUntil && activeCooldown.cooldownUntil > now) return null;
  return {
    status: 'MILESTONE_READY' as const,
    sessionId: null,
    fromCefr: current,
    toCefr: nextCefr,
    completedLessons: milestone.completedLessonCount,
    totalLessons: milestone.totalLessons,
  };
}

export async function progressAttemptSummaryHelper(
  prisma: PrismaService,
  userId: string,
  weekStartFrom: Date,
  afterTodayEnd: Date,
  currentWeekStart: Date,
  previousWeekStart: Date,
  now: Date,
) {
  const [row] = await prisma.$queryRaw<
    Array<{
      completedAttemptCount: number;
      activeAttemptCount: number;
      completedPublishedIds: string[] | null;
      completedPublishedLatest?: Array<{
        lessonId: string;
        submittedAtIso: string | null;
      }> | null;
      validScoreCount: number;
      allScoreSum: number | null;
      currentWeekCount: number;
      currentWeekSum: number | null;
      previousWeekCount: number;
      previousWeekSum: number | null;
      dailyCounts: Array<{
        date: string;
        completedLessonCount: number;
        completedAttemptCount: number;
      }> | null;
      latestByKind: Array<{
        kind: LearningKind;
        correctCount: number;
        totalQuestions: number;
        submittedAtIso: string | null;
        lessonTitle: string;
      }> | null;
    }>
  >`
    WITH user_attempts AS (
      SELECT
        a.id,
        a.lesson_id,
        a.status,
        a.correct_count,
        a.total_questions,
        a.submitted_at,
        a.history_hidden_at,
        (a.lesson_snapshot ->> 'kind') AS snapshot_kind,
        (a.lesson_snapshot ->> 'title') AS snapshot_title
      FROM learning_attempts a
      WHERE a.user_id = ${userId}::uuid
    ),
    counts_and_scores AS (
      SELECT
        COUNT(*) FILTER (WHERE status = 'COMPLETED')::int AS completed_attempt_count,
        COUNT(*) FILTER (WHERE status = 'IN_PROGRESS')::int AS active_attempt_count,
        COUNT(*) FILTER (
          WHERE status = 'COMPLETED'
            AND submitted_at IS NOT NULL
            AND correct_count IS NOT NULL
            AND total_questions > 0
        )::int AS valid_score_count,
        SUM(
          ((correct_count::double precision / total_questions::double precision) * 100.0)
          ORDER BY submitted_at DESC, id DESC
        ) FILTER (
          WHERE status = 'COMPLETED'
            AND submitted_at IS NOT NULL
            AND correct_count IS NOT NULL
            AND total_questions > 0
        )::double precision AS all_score_sum,
        COUNT(*) FILTER (
          WHERE status = 'COMPLETED'
            AND submitted_at IS NOT NULL
            AND correct_count IS NOT NULL
            AND total_questions > 0
            AND (submitted_at AT TIME ZONE 'UTC') >= ${currentWeekStart}::timestamptz
            AND (submitted_at AT TIME ZONE 'UTC') <= ${now}::timestamptz
        )::int AS current_week_count,
        SUM(
          ((correct_count::double precision / total_questions::double precision) * 100.0)
          ORDER BY submitted_at DESC, id DESC
        ) FILTER (
          WHERE status = 'COMPLETED'
            AND submitted_at IS NOT NULL
            AND correct_count IS NOT NULL
            AND total_questions > 0
            AND (submitted_at AT TIME ZONE 'UTC') >= ${currentWeekStart}::timestamptz
            AND (submitted_at AT TIME ZONE 'UTC') <= ${now}::timestamptz
        )::double precision AS current_week_sum,
        COUNT(*) FILTER (
          WHERE status = 'COMPLETED'
            AND submitted_at IS NOT NULL
            AND correct_count IS NOT NULL
            AND total_questions > 0
            AND (submitted_at AT TIME ZONE 'UTC') >= ${previousWeekStart}::timestamptz
            AND (submitted_at AT TIME ZONE 'UTC') < ${currentWeekStart}::timestamptz
        )::int AS previous_week_count,
        SUM(
          ((correct_count::double precision / total_questions::double precision) * 100.0)
          ORDER BY submitted_at DESC, id DESC
        ) FILTER (
          WHERE status = 'COMPLETED'
            AND submitted_at IS NOT NULL
            AND correct_count IS NOT NULL
            AND total_questions > 0
            AND (submitted_at AT TIME ZONE 'UTC') >= ${previousWeekStart}::timestamptz
            AND (submitted_at AT TIME ZONE 'UTC') < ${currentWeekStart}::timestamptz
        )::double precision AS previous_week_sum
      FROM user_attempts
    ),
    daily_rows AS (
      SELECT
        to_char(submitted_at + interval '7 hours', 'YYYY-MM-DD') AS day_date,
        COUNT(DISTINCT lesson_id)::int AS completed_lesson_count,
        COUNT(*)::int AS completed_attempt_count
      FROM user_attempts
      WHERE status = 'COMPLETED'
        AND submitted_at IS NOT NULL
        AND (submitted_at AT TIME ZONE 'UTC') >= ${weekStartFrom}::timestamptz
        AND (submitted_at AT TIME ZONE 'UTC') < ${afterTodayEnd}::timestamptz
      GROUP BY 1
    ),
    latest_rows AS (
      SELECT DISTINCT ON (snapshot_kind)
        snapshot_kind AS kind,
        correct_count,
        total_questions,
        CASE
          WHEN submitted_at IS NULL THEN NULL
          ELSE to_char(submitted_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
        END AS submitted_at_iso,
        snapshot_title AS lesson_title
      FROM user_attempts
      WHERE status = 'COMPLETED'
        AND history_hidden_at IS NULL
        AND snapshot_kind IN ('GRAMMAR', 'VOCABULARY', 'READING', 'LISTENING')
      ORDER BY snapshot_kind, submitted_at DESC, id DESC
    )
    SELECT
      cs.completed_attempt_count AS "completedAttemptCount",
      cs.active_attempt_count AS "activeAttemptCount",
      ARRAY(
        SELECT DISTINCT ua.lesson_id::text
        FROM user_attempts ua
        INNER JOIN learning_lessons l ON l.id = ua.lesson_id AND l.published = true
        WHERE ua.status = 'COMPLETED'
      ) AS "completedPublishedIds",
      COALESCE(
        (
          SELECT json_agg(
            json_build_object(
              'lessonId', t.lesson_id::text,
              'submittedAtIso', CASE
                WHEN t.max_sub IS NULL THEN NULL
                ELSE to_char(t.max_sub, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
              END
            )
          )
          FROM (
            SELECT ua.lesson_id, MAX(ua.submitted_at) AS max_sub
            FROM user_attempts ua
            INNER JOIN learning_lessons l ON l.id = ua.lesson_id AND l.published = true
            WHERE ua.status = 'COMPLETED'
            GROUP BY ua.lesson_id
          ) t
        ),
        '[]'::json
      ) AS "completedPublishedLatest",
      cs.valid_score_count AS "validScoreCount",
      cs.all_score_sum AS "allScoreSum",
      cs.current_week_count AS "currentWeekCount",
      cs.current_week_sum AS "currentWeekSum",
      cs.previous_week_count AS "previousWeekCount",
      cs.previous_week_sum AS "previousWeekSum",
      COALESCE(
        (
          SELECT json_agg(
            json_build_object(
              'date', dr.day_date,
              'completedLessonCount', dr.completed_lesson_count,
              'completedAttemptCount', dr.completed_attempt_count
            )
          )
          FROM daily_rows dr
        ),
        '[]'::json
      ) AS "dailyCounts",
      COALESCE(
        (
          SELECT json_agg(
            json_build_object(
              'kind', lr.kind,
              'correctCount', lr.correct_count,
              'totalQuestions', lr.total_questions,
              'submittedAtIso', lr.submitted_at_iso,
              'lessonTitle', lr.lesson_title
            )
          )
          FROM latest_rows lr
        ),
        '[]'::json
      ) AS "latestByKind"
    FROM counts_and_scores cs
  `;
  return row;
}
