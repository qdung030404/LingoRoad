import { CefrLevel, LearningKind, Prisma, UserProfile } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { queryHomeActiveSeconds, RawWritingRow } from './planning-activity.helpers';
import {
  DAY_MS,
  deriveWritingTitle,
  learningDate,
  learningDayStart,
  MILESTONE_CEFR_ORDER,
  MilestoneLessonInput,
  resolveQualifyingMilestoneLessonIds,
} from './planning.helpers';
import { readWritingHistoryForUser } from './planning-receipts.helpers';

export type ExtendedSkillKey =
  | 'READING'
  | 'LISTENING'
  | 'GRAMMAR'
  | 'VOCABULARY'
  | 'SPEAKING'
  | 'WRITING';

export type TrendSkillKey =
  | 'READING'
  | 'GRAMMAR'
  | 'LISTENING'
  | 'VOCABULARY'
  | 'WRITING'
  | 'SPEAKING';

export type MilestoneCurriculumSkillKey = 'GRAMMAR' | 'LISTENING' | 'READING';

export type ExtendedDaySummary = {
  date: string;
  dailyGoalMinutes: number | null;
  activeSeconds: number;
  goalMet: boolean;
  completedLessonCount: number;
  completedAttemptCount: number;
  hasActivity: boolean;
  timeMeasured: boolean;
};

export type ExtendedWeekCycleSummary = {
  key: 'W1' | 'W2' | 'W3' | 'W4';
  startDate: string;
  endDate: string;
  activeSeconds: number;
  goalMinutes: number;
  activeDays: number;
  completedLessonCount: number;
  avgMinutesPerDay: number;
};

export type ExtendedStreakSummary = {
  currentDays: number;
  longestDays: number;
};

export type ExtendedSkillStat = {
  attemptsCount: number;
  averageScore: number | null;
  latestCefr: string | null;
};

export type ExtendedTrendItem = {
  id: string;
  title: string;
  score: number;
  rawDisplay: string;
  date: string;
  cefrLevel: string | null;
};

export type MilestoneSkillBucket = {
  done: number;
  total: number;
};

export type ExtendedMilestoneSkillCounts = Record<
  CefrLevel,
  Record<MilestoneCurriculumSkillKey, MilestoneSkillBucket>
>;

export type ExtendedRecentActivity = {
  id: string;
  skillKey: ExtendedSkillKey;
  title: string;
  date: string;
  submittedAt: string;
  scoreText: string;
  cefrLevel: string | null;
};

export type ProgressExtendedResponse = {
  days28: ExtendedDaySummary[];
  weeks4: ExtendedWeekCycleSummary[];
  streak: ExtendedStreakSummary;
  skillStats: Record<ExtendedSkillKey, ExtendedSkillStat>;
  trendBySkill: Record<TrendSkillKey, ExtendedTrendItem[]>;
  milestoneSkillCounts: ExtendedMilestoneSkillCounts;
  recentActivities: ExtendedRecentActivity[];
};

const VALID_CEFR_SET = new Set<string>(MILESTONE_CEFR_ORDER);
const WEEK_KEYS: readonly ('W1' | 'W2' | 'W3' | 'W4')[] = ['W1', 'W2', 'W3', 'W4'];
const LEARNING_KIND_SET = new Set<string>(Object.values(LearningKind));
const MAX_TREND_ITEMS = 6;
const MAX_RECENT_ACTIVITIES = 25;
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

type ExtendedFastPathRow = {
  __extendedSql?: boolean;
  activeSessionDates?: string[] | null;
  completedAttempts?: Array<{
    id: string;
    lessonId: string;
    correctCount: number | null;
    totalQuestions: number;
    submittedAtIso: string | null;
    historyHiddenAtIso: string | null;
    snapKind: string | null;
    snapTitle: string | null;
    snapCefr: string | null;
  }> | null;
  vocabTotalWords?: number | null;
  vocabRememberedWords?: number | null;
  vocabReviews?: Array<{
    id: string;
    submittedAtIso: string | null;
    updatedAtIso: string;
    deckName: string | null;
    reviewedCount: number;
    rememberedCount: number;
  }> | null;
  speakingSubmissions?: Array<{
    id: string;
    snapTitle: string | null;
    snapText: string | null;
    snapCefr: string | null;
    resOverall: number | null;
    resPronunciation: number | null;
    resAccuracy: number | null;
    resContentStatus: string | null;
    resContentOverall: number | null;
    completedAtIso: string | null;
    createdAtIso: string;
    historyHiddenAtIso: string | null;
  }> | null;
  voiceConversations?: Array<{
    id: string;
    snapTitle: string | null;
    snapText: string | null;
    snapCefr: string | null;
    asOverall: number | null;
    asPronOverall: number | null;
    asPronPron: number | null;
    asPronAcc: number | null;
    asContentStatus: string | null;
    asContentOverall: number | null;
    endedAtIso: string;
    historyHiddenAtIso: string | null;
  }> | null;
};

export type ProgressExtendedSharedInputs = {
  profile?: UserProfile;
  plans?: { date: string; dailyGoalMinutes: number }[];
  firstSession?: { anchorAt: Date } | null;
  activeSecondsMap?: Map<number, number>;
  publishedLessons?: PublishedLessonMeta[];
  units?: { id: string; cefrLevel: CefrLevel }[];
  placement?: { estimatedCefr: CefrLevel | null } | null;
  readingSkillLevel?: { cefrLevel: CefrLevel } | null;
  writingHistory?: Record<string, string>;
};

async function tryQueryExtendedFastPath(
  prisma: PrismaService,
  userId: string,
): Promise<ExtendedFastPathRow | null> {
  if (typeof prisma.$queryRaw !== 'function') return null;
  try {
    const rows = await prisma.$queryRaw<ExtendedFastPathRow[]>`
      WITH vocab_word_counts AS (
        SELECT
          COUNT(*)::int AS total_words,
          COUNT(*) FILTER (WHERE w.learning_state = 'REMEMBERED')::int AS remembered_words
        FROM vocabulary_words w
        INNER JOIN vocabulary_decks d ON d.id = w.deck_id
        WHERE d.user_id = ${userId}::uuid
          AND d.deleted_at IS NULL
          AND w.deleted_at IS NULL
      ),
      vocab_review_stats AS (
        SELECT
          i.attempt_id,
          COUNT(*) FILTER (WHERE i.state = 'REVIEWED')::int AS reviewed_count,
          COUNT(*) FILTER (
            WHERE i.state = 'REVIEWED' AND (i.rating = 'EASY' OR i.is_correct = true)
          )::int AS remembered_count
        FROM vocabulary_review_items i
        INNER JOIN vocabulary_review_attempts r2 ON r2.id = i.attempt_id
        WHERE r2.user_id = ${userId}::uuid
          AND r2.status = 'COMPLETED'
        GROUP BY i.attempt_id
      )
      SELECT
        TRUE AS "__extendedSql",
        COALESCE(
          ARRAY(
            SELECT DISTINCT to_char(s.anchor_at + interval '7 hours', 'YYYY-MM-DD')
            FROM learning_activity_sessions s
            WHERE s.user_id = ${userId}::uuid
              AND EXISTS (
                SELECT 1
                FROM learning_activity_segments seg
                WHERE seg.session_id = s.id AND seg.start_at IS NOT NULL
              )
          ),
          ARRAY[]::text[]
        ) AS "activeSessionDates",
        COALESCE(
          (
            SELECT json_agg(
              json_build_object(
                'id', a.id::text,
                'lessonId', a.lesson_id::text,
                'correctCount', a.correct_count,
                'totalQuestions', a.total_questions,
                'submittedAtIso', CASE
                  WHEN a.submitted_at IS NULL THEN NULL
                  ELSE to_char(a.submitted_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
                END,
                'historyHiddenAtIso', CASE
                  WHEN a.history_hidden_at IS NULL THEN NULL
                  ELSE to_char(a.history_hidden_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
                END,
                'snapKind', a.lesson_snapshot ->> 'kind',
                'snapTitle', a.lesson_snapshot ->> 'title',
                'snapCefr', a.lesson_snapshot ->> 'cefrLevel'
              )
              ORDER BY a.submitted_at DESC NULLS LAST, a.id DESC
            )
            FROM learning_attempts a
            WHERE a.user_id = ${userId}::uuid AND a.status = 'COMPLETED'
          ),
          '[]'::json
        ) AS "completedAttempts",
        vwc.total_words AS "vocabTotalWords",
        vwc.remembered_words AS "vocabRememberedWords",
        COALESCE(
          (
            SELECT json_agg(
              json_build_object(
                'id', r.id::text,
                'submittedAtIso', CASE
                  WHEN r.submitted_at IS NULL THEN NULL
                  ELSE to_char(r.submitted_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
                END,
                'updatedAtIso', to_char(r.updated_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
                'deckName', r.deck_snapshot ->> 'name',
                'reviewedCount', COALESCE(vrs.reviewed_count, 0),
                'rememberedCount', COALESCE(vrs.remembered_count, 0)
              )
              ORDER BY r.submitted_at DESC NULLS LAST, r.id DESC
            )
            FROM vocabulary_review_attempts r
            LEFT JOIN vocab_review_stats vrs ON vrs.attempt_id = r.id
            WHERE r.user_id = ${userId}::uuid AND r.status = 'COMPLETED'
          ),
          '[]'::json
        ) AS "vocabReviews",
        COALESCE(
          (
            SELECT json_agg(
              json_build_object(
                'id', sub.id::text,
                'snapTitle', sub.prompt_snapshot ->> 'title',
                'snapText', sub.prompt_snapshot ->> 'text',
                'snapCefr', sub.prompt_snapshot ->> 'cefrLevel',
                'resOverall', CASE WHEN jsonb_typeof(sub.result -> 'overall') = 'number' THEN (sub.result ->> 'overall')::double precision ELSE NULL END,
                'resPronunciation', CASE WHEN jsonb_typeof(sub.result -> 'pronunciation') = 'number' THEN (sub.result ->> 'pronunciation')::double precision ELSE NULL END,
                'resAccuracy', CASE WHEN jsonb_typeof(sub.result -> 'accuracy') = 'number' THEN (sub.result ->> 'accuracy')::double precision ELSE NULL END,
                'resContentStatus', sub.result -> 'content' ->> 'status',
                'resContentOverall', CASE WHEN jsonb_typeof(sub.result -> 'content' -> 'overall') = 'number' THEN (sub.result -> 'content' ->> 'overall')::double precision ELSE NULL END,
                'completedAtIso', CASE
                  WHEN sub.completed_at IS NULL THEN NULL
                  ELSE to_char(sub.completed_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
                END,
                'createdAtIso', to_char(sub.created_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
                'historyHiddenAtIso', CASE
                  WHEN sub.history_hidden_at IS NULL THEN NULL
                  ELSE to_char(sub.history_hidden_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
                END
              )
              ORDER BY sub.completed_at DESC NULLS LAST, sub.created_at DESC, sub.id DESC
            )
            FROM speaking_submissions sub
            WHERE sub.user_id = ${userId}::uuid AND sub.status = 'SUCCEEDED'
          ),
          '[]'::json
        ) AS "speakingSubmissions",
        COALESCE(
          (
            SELECT json_agg(
              json_build_object(
                'id', vc.id::text,
                'snapTitle', vc.topic_snapshot ->> 'title',
                'snapText', vc.topic_snapshot ->> 'text',
                'snapCefr', vc.topic_snapshot ->> 'cefrLevel',
                'asOverall', CASE WHEN jsonb_typeof(vc.assessment -> 'overall') = 'number' THEN (vc.assessment ->> 'overall')::double precision ELSE NULL END,
                'asPronOverall', CASE WHEN jsonb_typeof(vc.assessment -> 'pronunciation' -> 'overall') = 'number' THEN (vc.assessment -> 'pronunciation' ->> 'overall')::double precision ELSE NULL END,
                'asPronPron', CASE WHEN jsonb_typeof(vc.assessment -> 'pronunciation' -> 'pronunciation') = 'number' THEN (vc.assessment -> 'pronunciation' ->> 'pronunciation')::double precision ELSE NULL END,
                'asPronAcc', CASE WHEN jsonb_typeof(vc.assessment -> 'pronunciation' -> 'accuracy') = 'number' THEN (vc.assessment -> 'pronunciation' ->> 'accuracy')::double precision ELSE NULL END,
                'asContentStatus', vc.assessment -> 'content' ->> 'status',
                'asContentOverall', CASE WHEN jsonb_typeof(vc.assessment -> 'content' -> 'overall') = 'number' THEN (vc.assessment -> 'content' ->> 'overall')::double precision ELSE NULL END,
                'endedAtIso', to_char(vc.ended_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
                'historyHiddenAtIso', CASE
                  WHEN vc.history_hidden_at IS NULL THEN NULL
                  ELSE to_char(vc.history_hidden_at, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
                END
              )
              ORDER BY vc.ended_at DESC, vc.id DESC
            )
            FROM voice_conversations vc
            WHERE vc.user_id = ${userId}::uuid
              AND vc.ended_at IS NOT NULL
              AND vc.history_status <> 'DISCARDED'
          ),
          '[]'::json
        ) AS "voiceConversations"
      FROM vocab_word_counts vwc
    `;
    const first = Array.isArray(rows) ? rows[0] : null;
    return first && first.__extendedSql === true ? first : null;
  } catch {
    return null;
  }
}

type LessonSnapshotShape = {
  kind?: string;
  title?: string;
  cefrLevel?: string;
};

type CompletedAttemptRow = {
  id: string;
  lessonId: string;
  correctCount: number | null;
  totalQuestions: number;
  submittedAt: Date | null;
  historyHiddenAt: Date | null;
  lessonSnapshot: Prisma.JsonValue;
};

type PublishedLessonMeta = MilestoneLessonInput & {
  title: string;
};

type VocabReviewRow = {
  id: string;
  submittedAt: Date | null;
  updatedAt: Date;
  deckSnapshot: Prisma.JsonValue;
  items?: Array<{
    state: string;
    rating: string | null;
    isCorrect: boolean | null;
  }>;
};

type SpeakingSubmissionRow = {
  id: string;
  promptSnapshot: Prisma.JsonValue;
  result: Prisma.JsonValue | null;
  completedAt: Date | null;
  createdAt: Date;
  historyHiddenAt: Date | null;
};

type VoiceConversationRow = {
  id: string;
  topicSnapshot: Prisma.JsonValue;
  assessment: Prisma.JsonValue | null;
  endedAt: Date | null;
  historyHiddenAt: Date | null;
  historyStatus?: string | null;
};

function asRecord(value: unknown): Record<string, unknown> | null {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  return value as Record<string, unknown>;
}

function asCefrLevel(value: unknown): CefrLevel | null {
  if (typeof value !== 'string') return null;
  const upper = value.trim().toUpperCase();
  return VALID_CEFR_SET.has(upper) ? (upper as CefrLevel) : null;
}

function finiteNumber(value: unknown): number | null {
  return typeof value === 'number' && Number.isFinite(value) ? value : null;
}

function normalizeScore100(raw: unknown): number | null {
  const num = finiteNumber(raw);
  if (num == null) return null;
  const scaled = num > 0 && num < 1 ? num * 100 : num;
  return Math.round(Math.min(100, Math.max(0, scaled)));
}

function extractSpeakingSubmissionScore(result: Prisma.JsonValue | null): number | null {
  const obj = asRecord(result);
  if (!obj) return null;
  const content = asRecord(obj.content);
  const contentOverall =
    content && content.status === 'succeeded'
      ? finiteNumber(content.overall)
      : finiteNumber(content?.overall);
  const candidate =
    finiteNumber(obj.overall) ??
    finiteNumber(obj.pronunciation) ??
    contentOverall ??
    finiteNumber(obj.accuracy);
  return normalizeScore100(candidate);
}

function extractVoiceConversationScore(assessment: Prisma.JsonValue | null): number | null {
  const obj = asRecord(assessment);
  if (!obj) return null;
  const direct = finiteNumber(obj.overall);
  if (direct != null) return normalizeScore100(direct);
  const pron = asRecord(obj.pronunciation);
  const content = asRecord(obj.content);
  const pronScore =
    finiteNumber(pron?.overall) ??
    finiteNumber(pron?.pronunciation) ??
    finiteNumber(pron?.accuracy);
  const contentScore =
    content && (content.status == null || content.status === 'succeeded')
      ? finiteNumber(content.overall)
      : null;
  if (pronScore != null && contentScore != null) {
    return normalizeScore100((pronScore + contentScore) / 2);
  }
  return normalizeScore100(pronScore ?? contentScore);
}

function extractSnapshotTitle(snapshot: Prisma.JsonValue | null, fallback: string): string {
  const obj = asRecord(snapshot);
  if (!obj) return fallback;
  const title = typeof obj.title === 'string' ? obj.title.trim() : '';
  if (title) return title;
  const text = typeof obj.text === 'string' ? obj.text.trim() : '';
  if (text) return text.length <= 56 ? text : `${text.slice(0, 56).trim()}…`;
  return fallback;
}

function prevVietnamDate(dateStr: string): string {
  return learningDate(new Date(learningDayStart(dateStr).getTime() - DAY_MS));
}

export function computeVietnamStreak(
  activeDates: ReadonlySet<string>,
  today: string,
): ExtendedStreakSummary {
  const validDates = [...activeDates].filter((d) => d <= today).sort();
  if (validDates.length === 0) {
    return { currentDays: 0, longestDays: 0 };
  }

  let longestDays = 1;
  let running = 1;
  for (let i = 1; i < validDates.length; i += 1) {
    const gap =
      learningDayStart(validDates[i]).getTime() -
      learningDayStart(validDates[i - 1]).getTime();
    if (gap === DAY_MS) {
      running += 1;
      if (running > longestDays) longestDays = running;
    } else if (gap > DAY_MS) {
      running = 1;
    }
  }

  const validSet = new Set(validDates);
  const yesterday = prevVietnamDate(today);
  let cursor = validSet.has(today)
    ? today
    : validSet.has(yesterday)
      ? yesterday
      : null;
  let currentDays = 0;
  while (cursor && validSet.has(cursor)) {
    currentDays += 1;
    cursor = prevVietnamDate(cursor);
  }

  return { currentDays, longestDays };
}

function buildMilestoneSkillCounts(
  lessons: readonly PublishedLessonMeta[],
  unitLevelById: ReadonlyMap<string, CefrLevel>,
  completedPublishedIds: ReadonlySet<string>,
): ExtendedMilestoneSkillCounts {
  const counts = {} as ExtendedMilestoneSkillCounts;
  for (const level of MILESTONE_CEFR_ORDER) {
    counts[level] = {
      GRAMMAR: { done: 0, total: 0 },
      LISTENING: { done: 0, total: 0 },
      READING: { done: 0, total: 0 },
    };
  }

  for (const lesson of lessons) {
    let level: CefrLevel | undefined;
    let skill: MilestoneCurriculumSkillKey | null = null;
    if (lesson.kind === 'GRAMMAR' && lesson.grammarTopicId != null) {
      level = lesson.grammarTopic?.cefrLevel ?? unitLevelById.get(lesson.unitId ?? '');
      skill = 'GRAMMAR';
    } else if (lesson.kind === 'READING' || lesson.kind === 'LISTENING') {
      level = unitLevelById.get(lesson.unitId ?? '');
      skill = lesson.kind;
    }
    if (!level || !skill) continue;
    const bucket = counts[level]?.[skill];
    if (!bucket) continue;
    bucket.total += 1;
    if (completedPublishedIds.has(lesson.id)) {
      bucket.done += 1;
    }
  }

  return counts;
}

export async function buildProgressExtendedHelper(params: {
  prisma: PrismaService;
  userId: string;
  now?: Date;
  getProfile: (db: Prisma.TransactionClient | PrismaService, uid: string) => Promise<UserProfile>;
  getStaticCurriculum?: () => Promise<{
    lessons: PublishedLessonMeta[];
    units: { id: string; cefrLevel: CefrLevel }[];
  }>;
  shared?: ProgressExtendedSharedInputs;
}): Promise<ProgressExtendedResponse> {
  const { prisma, userId, now = new Date(), getProfile, getStaticCurriculum, shared } = params;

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
    plans,
    firstSession,
    activeSecondsMap,
    curriculum,
    placement,
    readingSkillLevel,
    writingHistory,
    fastPath,
  ] = await Promise.all([
    shared?.profile !== undefined
      ? Promise.resolve(shared.profile)
      : getProfile(prisma, userId),
    shared?.plans !== undefined
      ? Promise.resolve(shared.plans)
      : prisma.learningDayPlan?.findMany?.({
          where: { userId, date: { gte: days28Windows[0].date, lte: today } },
          select: { date: true, dailyGoalMinutes: true },
        }) ?? Promise.resolve([] as { date: string; dailyGoalMinutes: number }[]),
    shared?.firstSession !== undefined
      ? Promise.resolve(shared.firstSession)
      : prisma.learningActivitySession?.findFirst?.({
          where: { userId },
          orderBy: { anchorAt: 'asc' },
          select: { anchorAt: true },
        }) ?? Promise.resolve(null as { anchorAt: Date } | null),
    shared?.activeSecondsMap !== undefined
      ? Promise.resolve(shared.activeSecondsMap)
      : typeof prisma.$queryRaw === 'function'
        ? queryHomeActiveSeconds(prisma, userId, days28Windows)
        : Promise.resolve(new Map<number, number>()),
    shared?.publishedLessons !== undefined && shared?.units !== undefined
      ? Promise.resolve({ lessons: shared.publishedLessons, units: shared.units })
      : getStaticCurriculum
        ? getStaticCurriculum()
        : Promise.all([
            prisma.learningLesson?.findMany?.({
              where: { published: true },
              select: {
                id: true,
                unitId: true,
                kind: true,
                title: true,
                grammarTopicId: true,
                grammarTopic: { select: { cefrLevel: true } },
              },
            }) ?? Promise.resolve([] as PublishedLessonMeta[]),
            prisma.learningUnit?.findMany?.({
              select: { id: true, cefrLevel: true },
            }) ?? Promise.resolve([] as { id: string; cefrLevel: CefrLevel }[]),
          ]).then(([lessons, units]) => ({ lessons, units })),
    shared?.placement !== undefined
      ? Promise.resolve(shared.placement)
      : prisma.placementSession?.findFirst?.({
          where: { userId, status: 'COMPLETED' },
          orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
          select: { estimatedCefr: true },
        }) ?? Promise.resolve(null as { estimatedCefr: CefrLevel | null } | null),
    shared?.readingSkillLevel !== undefined
      ? Promise.resolve(shared.readingSkillLevel)
      : prisma.learningSkillLevel?.findUnique?.({
          where: { userId_kind: { userId, kind: 'READING' } },
          select: { cefrLevel: true },
        }) ?? Promise.resolve(null as { cefrLevel: CefrLevel } | null),
    shared?.writingHistory !== undefined
      ? Promise.resolve(shared.writingHistory)
      : readWritingHistoryForUser(prisma, userId),
    tryQueryExtendedFastPath(prisma, userId),
  ]);

  const publishedLessons = curriculum.lessons;
  const units = curriculum.units;

  let activeSessionDates: string[];
  let completedAttempts: CompletedAttemptRow[];
  let totalWords: number;
  let rememberedWords: number;
  let normalizedVocabReviews: Array<{
    id: string;
    title: string;
    submittedAt: Date;
    reviewedCount: number;
    rememberedCount: number;
    score: number | null;
  }>;
  let speakingSubmissions: SpeakingSubmissionRow[];
  let voiceConversations: VoiceConversationRow[];

  if (fastPath) {
    activeSessionDates = fastPath.activeSessionDates ?? [];
    completedAttempts = (fastPath.completedAttempts ?? []).map((row) => ({
      id: row.id,
      lessonId: row.lessonId,
      correctCount: row.correctCount,
      totalQuestions: row.totalQuestions,
      submittedAt: row.submittedAtIso ? new Date(row.submittedAtIso) : null,
      historyHiddenAt: row.historyHiddenAtIso ? new Date(row.historyHiddenAtIso) : null,
      lessonSnapshot: {
        ...(row.snapKind != null ? { kind: row.snapKind } : {}),
        ...(row.snapTitle != null ? { title: row.snapTitle } : {}),
        ...(row.snapCefr != null ? { cefrLevel: row.snapCefr } : {}),
      },
    }));
    totalWords = Number(fastPath.vocabTotalWords ?? 0);
    rememberedWords = Number(fastPath.vocabRememberedWords ?? 0);
    normalizedVocabReviews = (fastPath.vocabReviews ?? [])
      .map((row) => {
        const submittedAt = row.submittedAtIso
          ? new Date(row.submittedAtIso)
          : new Date(row.updatedAtIso);
        const reviewedCount = Number(row.reviewedCount ?? 0);
        const rememberedCount = Number(row.rememberedCount ?? 0);
        const deckName =
          typeof row.deckName === 'string' && row.deckName.trim()
            ? row.deckName.trim()
            : 'Ôn tập từ vựng';
        return {
          id: row.id,
          title: deckName,
          submittedAt,
          reviewedCount,
          rememberedCount,
          score:
            reviewedCount > 0
              ? Math.round((rememberedCount / reviewedCount) * 100)
              : null,
        };
      })
      .sort(
        (a, b) => b.submittedAt.getTime() - a.submittedAt.getTime() || b.id.localeCompare(a.id),
      );
    speakingSubmissions = (fastPath.speakingSubmissions ?? []).map((row) => ({
      id: row.id,
      promptSnapshot: {
        ...(row.snapTitle != null ? { title: row.snapTitle } : {}),
        ...(row.snapText != null ? { text: row.snapText } : {}),
        ...(row.snapCefr != null ? { cefrLevel: row.snapCefr } : {}),
      },
      result: {
        ...(row.resOverall != null ? { overall: row.resOverall } : {}),
        ...(row.resPronunciation != null ? { pronunciation: row.resPronunciation } : {}),
        ...(row.resAccuracy != null ? { accuracy: row.resAccuracy } : {}),
        ...(row.resContentStatus != null || row.resContentOverall != null
          ? {
              content: {
                ...(row.resContentStatus != null ? { status: row.resContentStatus } : {}),
                ...(row.resContentOverall != null ? { overall: row.resContentOverall } : {}),
              },
            }
          : {}),
      },
      completedAt: row.completedAtIso ? new Date(row.completedAtIso) : null,
      createdAt: new Date(row.createdAtIso),
      historyHiddenAt: row.historyHiddenAtIso ? new Date(row.historyHiddenAtIso) : null,
    }));
    voiceConversations = (fastPath.voiceConversations ?? []).map((row) => ({
      id: row.id,
      topicSnapshot: {
        ...(row.snapTitle != null ? { title: row.snapTitle } : {}),
        ...(row.snapText != null ? { text: row.snapText } : {}),
        ...(row.snapCefr != null ? { cefrLevel: row.snapCefr } : {}),
      },
      assessment: {
        ...(row.asOverall != null ? { overall: row.asOverall } : {}),
        ...(row.asPronOverall != null || row.asPronPron != null || row.asPronAcc != null
          ? {
              pronunciation: {
                ...(row.asPronOverall != null ? { overall: row.asPronOverall } : {}),
                ...(row.asPronPron != null ? { pronunciation: row.asPronPron } : {}),
                ...(row.asPronAcc != null ? { accuracy: row.asPronAcc } : {}),
              },
            }
          : {}),
        ...(row.asContentStatus != null || row.asContentOverall != null
          ? {
              content: {
                ...(row.asContentStatus != null ? { status: row.asContentStatus } : {}),
                ...(row.asContentOverall != null ? { overall: row.asContentOverall } : {}),
              },
            }
          : {}),
      },
      endedAt: new Date(row.endedAtIso),
      historyHiddenAt: row.historyHiddenAtIso ? new Date(row.historyHiddenAtIso) : null,
      historyStatus: 'SAVED',
    }));
  } else {
    const [
      activeSessions,
      delegateCompletedAttempts,
      vocabWords,
      vocabReviewAttempts,
      delegateSpeakingSubmissions,
      delegateVoiceConversations,
    ] = await Promise.all([
      prisma.learningActivitySession?.findMany?.({
        where: { userId, segments: { some: { startAt: { not: null } } } },
        select: { anchorAt: true },
      }) ?? Promise.resolve([] as { anchorAt: Date }[]),
      prisma.learningAttempt?.findMany?.({
        where: { userId, status: 'COMPLETED' },
        select: {
          id: true,
          lessonId: true,
          correctCount: true,
          totalQuestions: true,
          submittedAt: true,
          historyHiddenAt: true,
          lessonSnapshot: true,
        },
        orderBy: [{ submittedAt: 'desc' }, { id: 'desc' }],
      }) ?? Promise.resolve([] as CompletedAttemptRow[]),
      prisma.vocabularyWord?.findMany?.({
        where: { deletedAt: null, deck: { userId, deletedAt: null } },
        select: { learningState: true },
      }) ?? Promise.resolve([] as { learningState: string }[]),
      prisma.vocabularyReviewAttempt?.findMany?.({
        where: { userId, status: 'COMPLETED' },
        select: {
          id: true,
          submittedAt: true,
          updatedAt: true,
          deckSnapshot: true,
          items: { select: { state: true, rating: true, isCorrect: true } },
        },
        orderBy: [{ submittedAt: 'desc' }, { id: 'desc' }],
      }) ?? Promise.resolve([] as VocabReviewRow[]),
      prisma.speakingSubmission?.findMany?.({
        where: { userId, status: 'SUCCEEDED' },
        select: {
          id: true,
          promptSnapshot: true,
          result: true,
          completedAt: true,
          createdAt: true,
          historyHiddenAt: true,
        },
        orderBy: [{ completedAt: 'desc' }, { createdAt: 'desc' }, { id: 'desc' }],
      }) ?? Promise.resolve([] as SpeakingSubmissionRow[]),
      prisma.voiceConversation?.findMany?.({
        where: { userId, endedAt: { not: null }, historyStatus: { not: 'DISCARDED' } },
        select: {
          id: true,
          topicSnapshot: true,
          assessment: true,
          endedAt: true,
          historyHiddenAt: true,
          historyStatus: true,
        },
        orderBy: [{ endedAt: 'desc' }, { id: 'desc' }],
      }) ?? Promise.resolve([] as VoiceConversationRow[]),
    ]);

    activeSessionDates = activeSessions.map((session) => learningDate(session.anchorAt));
    completedAttempts = delegateCompletedAttempts;
    totalWords = vocabWords.length;
    rememberedWords = vocabWords.filter((w) => w.learningState === 'REMEMBERED').length;
    normalizedVocabReviews = vocabReviewAttempts
      .map((review) => {
        const submittedAt = review.submittedAt ?? review.updatedAt;
        const items = Array.isArray(review.items) ? review.items : [];
        const reviewedItems = items.filter((item) => item.state === 'REVIEWED');
        const rememberedCount = reviewedItems.filter(
          (item) => item.rating === 'EASY' || item.isCorrect === true,
        ).length;
        const deckSnap = asRecord(review.deckSnapshot);
        const deckName =
          typeof deckSnap?.name === 'string' && deckSnap.name.trim()
            ? deckSnap.name.trim()
            : 'Ôn tập từ vựng';
        return {
          id: review.id,
          title: deckName,
          submittedAt,
          reviewedCount: reviewedItems.length,
          rememberedCount,
          score:
            reviewedItems.length > 0
              ? Math.round((rememberedCount / reviewedItems.length) * 100)
              : null,
        };
      })
      .sort(
        (a, b) => b.submittedAt.getTime() - a.submittedAt.getTime() || b.id.localeCompare(a.id),
      );
    speakingSubmissions = delegateSpeakingSubmissions;
    voiceConversations = delegateVoiceConversations;
  }

  const writingKeys = Object.keys(writingHistory);
  const writingUuidKeys = writingKeys.filter((k) => UUID_RE.test(k));
  const rawWritingItems: RawWritingRow[] =
    writingKeys.length > 0 && prisma.assessmentItem?.findMany
      ? await prisma.assessmentItem.findMany({
          where: {
            skill: 'WRITING',
            OR: [
              ...(writingUuidKeys.length > 0 ? [{ id: { in: writingUuidKeys } }] : []),
              { externalId: { in: writingKeys } },
            ],
          },
          select: {
            id: true,
            externalId: true,
            skillCode: true,
            cefrLevel: true,
            prompt: true,
            createdAt: true,
            group: { select: { title: true } },
          },
        })
      : [];

  // Map published lessons and CEFR levels
  const unitLevelById = new Map<string, CefrLevel>(units.map((u) => [u.id, u.cefrLevel]));
  const lessonById = new Map<string, PublishedLessonMeta>();
  const lessonCefrById = new Map<string, CefrLevel>();
  for (const lesson of publishedLessons) {
    lessonById.set(lesson.id, lesson);
    const cefr =
      lesson.kind === 'GRAMMAR'
        ? (lesson.grammarTopic?.cefrLevel ?? unitLevelById.get(lesson.unitId ?? ''))
        : unitLevelById.get(lesson.unitId ?? '');
    if (cefr) lessonCefrById.set(lesson.id, cefr);
  }

  // Sort attempts newest first deterministically
  const sortedAttempts = [...completedAttempts].sort(
    (a, b) =>
      (b.submittedAt?.getTime() ?? 0) - (a.submittedAt?.getTime() ?? 0) ||
      b.id.localeCompare(a.id),
  );

  // Deduplicate writing history entries (recordWritingCompletionForUser stores both id & externalId)
  const writingItemByKey = new Map<string, RawWritingRow>();
  for (const item of rawWritingItems) {
    writingItemByKey.set(item.id, item);
    if (item.externalId) writingItemByKey.set(item.externalId, item);
  }
  const writingByCanonicalId = new Map<
    string,
    { id: string; title: string; cefrLevel: CefrLevel | null; submittedAt: Date }
  >();
  for (const [key, iso] of Object.entries(writingHistory)) {
    const parsed = new Date(iso);
    if (Number.isNaN(parsed.getTime())) continue;
    const matched = writingItemByKey.get(key);
    const canonicalId = matched?.id ?? key;
    const prev = writingByCanonicalId.get(canonicalId);
    if (!prev || parsed.getTime() > prev.submittedAt.getTime()) {
      writingByCanonicalId.set(canonicalId, {
        id: canonicalId,
        title: matched
          ? deriveWritingTitle({
              id: matched.id,
              externalId: matched.externalId,
              skillCode: matched.skillCode,
              cefrLevel: matched.cefrLevel,
              prompt: matched.prompt,
              groupTitle: matched.group?.title ?? null,
              createdAt: matched.createdAt,
            })
          : 'Luyện viết AI',
        cefrLevel: matched?.cefrLevel ?? null,
        submittedAt: parsed,
      });
    }
  }
  const writingEntries = [...writingByCanonicalId.values()].sort(
    (a, b) => b.submittedAt.getTime() - a.submittedAt.getTime() || b.id.localeCompare(a.id),
  );

  // Normalize speaking & voice entries
  const validVoiceConversations = voiceConversations.filter(
    (conv) => conv.endedAt != null && conv.historyStatus !== 'DISCARDED',
  );
  type SpeakingEntry = {
    id: string;
    title: string;
    score: number | null;
    submittedAt: Date;
    cefrLevel: CefrLevel | null;
    hidden: boolean;
  };
  const speakingEntries: SpeakingEntry[] = [
    ...speakingSubmissions.map((sub) => {
      const snap = asRecord(sub.promptSnapshot);
      return {
        id: sub.id,
        title: extractSnapshotTitle(sub.promptSnapshot, 'Luyện nói AI'),
        score: extractSpeakingSubmissionScore(sub.result),
        submittedAt: sub.completedAt ?? sub.createdAt,
        cefrLevel: asCefrLevel(snap?.cefrLevel),
        hidden: sub.historyHiddenAt != null,
      };
    }),
    ...validVoiceConversations.map((conv) => {
      const snap = asRecord(conv.topicSnapshot);
      return {
        id: conv.id,
        title: extractSnapshotTitle(conv.topicSnapshot, 'Hội thoại AI'),
        score: extractVoiceConversationScore(conv.assessment),
        submittedAt: conv.endedAt!,
        cefrLevel: asCefrLevel(snap?.cefrLevel),
        hidden: conv.historyHiddenAt != null,
      };
    }),
  ].sort(
    (a, b) => b.submittedAt.getTime() - a.submittedAt.getTime() || b.id.localeCompare(a.id),
  );

  // Collect extra non-attempt activity dates for days28 & all-time streak
  const extraActivityDates = new Set<string>();
  for (const entry of speakingEntries) {
    extraActivityDates.add(learningDate(entry.submittedAt));
  }
  for (const review of normalizedVocabReviews) {
    extraActivityDates.add(learningDate(review.submittedAt));
  }
  for (const writing of writingEntries) {
    extraActivityDates.add(learningDate(writing.submittedAt));
  }

  // Group completed learningAttempt rows by Vietnam date
  const attemptsByDate = new Map<string, CompletedAttemptRow[]>();
  const completedPublishedIds = new Set<string>();
  const latestCompletedAtByLessonId = new Map<string, Date | null>();
  for (const attempt of sortedAttempts) {
    if (lessonById.has(attempt.lessonId)) {
      completedPublishedIds.add(attempt.lessonId);
      if (!latestCompletedAtByLessonId.has(attempt.lessonId)) {
        latestCompletedAtByLessonId.set(
          attempt.lessonId,
          attempt.submittedAt ?? null,
        );
      }
    }
    if (attempt.submittedAt) {
      const d = learningDate(attempt.submittedAt);
      const bucket = attemptsByDate.get(d);
      if (bucket) bucket.push(attempt);
      else attemptsByDate.set(d, [attempt]);
    }
  }

  // 1. Build days28
  const goalByDate = new Map(plans.map((p) => [p.date, p.dailyGoalMinutes]));
  const firstAnchorDate = firstSession ? learningDate(firstSession.anchorAt) : null;
  const days28: ExtendedDaySummary[] = days28Windows.map((day, index) => {
    const dayAttempts = attemptsByDate.get(day.date) ?? [];
    const activeSeconds = activeSecondsMap.get(index) ?? 0;
    const dailyGoalMinutes =
      goalByDate.get(day.date) ??
      (day.date === today ? profile.dailyGoalMinutes : null);
    const completedLessonCount = new Set(dayAttempts.map((a) => a.lessonId)).size;
    const completedAttemptCount = dayAttempts.length;
    return {
      date: day.date,
      dailyGoalMinutes,
      activeSeconds,
      goalMet: dailyGoalMinutes != null && activeSeconds >= dailyGoalMinutes * 60,
      completedLessonCount,
      completedAttemptCount,
      hasActivity:
        activeSeconds > 0 ||
        completedAttemptCount > 0 ||
        extraActivityDates.has(day.date),
      timeMeasured: firstAnchorDate != null && firstAnchorDate <= day.date,
    };
  });

  // 2. Build weeks4 (W1..W4, each 7 contiguous days ending today)
  const weeks4: ExtendedWeekCycleSummary[] = WEEK_KEYS.map((key, idx) => {
    const slice = days28.slice(idx * 7, idx * 7 + 7);
    const activeSeconds = slice.reduce((sum, day) => sum + day.activeSeconds, 0);
    const goalMinutes = slice.reduce(
      (sum, day) => sum + (day.dailyGoalMinutes ?? profile.dailyGoalMinutes),
      0,
    );
    const activeDays = slice.filter((day) => day.hasActivity).length;
    const completedLessonCount = slice.reduce(
      (sum, day) => sum + day.completedLessonCount,
      0,
    );
    const measuredCount = slice.filter((day) => day.timeMeasured).length;
    const avgMinutesPerDay =
      measuredCount > 0
        ? Math.round(activeSeconds / 60 / measuredCount)
        : activeSeconds > 0
          ? Math.round(activeSeconds / 60 / 7)
          : 0;
    return {
      key,
      startDate: slice[0].date,
      endDate: slice[slice.length - 1].date,
      activeSeconds,
      goalMinutes,
      activeDays,
      completedLessonCount,
      avgMinutesPerDay,
    };
  });

  // 3. Build streak (all-time Vietnam calendar dates)
  const allActiveDates = new Set<string>();
  for (const day of days28) {
    if (day.hasActivity) allActiveDates.add(day.date);
  }
  for (const dateKey of activeSessionDates) {
    allActiveDates.add(dateKey);
  }
  for (const dateKey of attemptsByDate.keys()) {
    allActiveDates.add(dateKey);
  }
  for (const dateKey of extraActivityDates) {
    allActiveDates.add(dateKey);
  }
  const streak = computeVietnamStreak(allActiveDates, today);

  // 4. Build skillStats + 5. trendBySkill + 7. recentActivities
  const attemptsByKind: Record<LearningKind, CompletedAttemptRow[]> = {
    READING: [],
    LISTENING: [],
    GRAMMAR: [],
    VOCABULARY: [],
  };

  for (const attempt of sortedAttempts) {
    const snap = asRecord(attempt.lessonSnapshot) as LessonSnapshotShape | null;
    const rawKind =
      typeof snap?.kind === 'string' && LEARNING_KIND_SET.has(snap.kind)
        ? (snap.kind as LearningKind)
        : lessonById.get(attempt.lessonId)?.kind;
    if (rawKind) {
      attemptsByKind[rawKind].push(attempt);
    }
  }

  const resolveAttemptMeta = (attempt: CompletedAttemptRow) => {
    const snap = asRecord(attempt.lessonSnapshot) as LessonSnapshotShape | null;
    const lessonMeta = lessonById.get(attempt.lessonId);
    const title =
      (typeof snap?.title === 'string' && snap.title.trim()) ||
      lessonMeta?.title ||
      'Bài học';
    const cefrLevel =
      asCefrLevel(snap?.cefrLevel) ?? lessonCefrById.get(attempt.lessonId) ?? null;
    return { title, cefrLevel };
  };

  const buildLessonSkillStat = (
    kind: 'READING' | 'LISTENING' | 'GRAMMAR',
  ): ExtendedSkillStat => {
    const rows = attemptsByKind[kind];
    if (rows.length === 0) {
      return { attemptsCount: 0, averageScore: null, latestCefr: null };
    }
    const scored = rows.filter(
      (a) => a.correctCount != null && a.totalQuestions > 0,
    );
    const averageScore =
      scored.length > 0
        ? Math.round(
            scored.reduce(
              (sum, a) => sum + (a.correctCount! / a.totalQuestions) * 100,
              0,
            ) / scored.length,
          )
        : null;
    let latestCefr: string | null = null;
    for (const row of rows) {
      const cefr = resolveAttemptMeta(row).cefrLevel;
      if (cefr) {
        latestCefr = cefr;
        break;
      }
    }
    if (!latestCefr && kind === 'READING' && readingSkillLevel?.cefrLevel) {
      latestCefr = readingSkillLevel.cefrLevel;
    }
    return {
      attemptsCount: rows.length,
      averageScore,
      latestCefr,
    };
  };

  // VOCABULARY skillStat
  const vocabLessonRows = attemptsByKind.VOCABULARY;
  const vocabAttemptsCount = normalizedVocabReviews.length + vocabLessonRows.length;
  let vocabAverageScore: number | null = null;
  if (vocabAttemptsCount > 0) {
    if (totalWords > 0) {
      vocabAverageScore = Math.round((rememberedWords / totalWords) * 100);
    } else {
      const reviewScores = normalizedVocabReviews
        .map((r) => r.score)
        .filter((s): s is number => s != null);
      const lessonScores = vocabLessonRows
        .filter((a) => a.correctCount != null && a.totalQuestions > 0)
        .map((a) => (a.correctCount! / a.totalQuestions) * 100);
      const combined = [...reviewScores, ...lessonScores];
      vocabAverageScore =
        combined.length > 0
          ? Math.round(combined.reduce((sum, s) => sum + s, 0) / combined.length)
          : null;
    }
  }
  let vocabLatestCefr: string | null = null;
  for (const row of vocabLessonRows) {
    const cefr = resolveAttemptMeta(row).cefrLevel;
    if (cefr) {
      vocabLatestCefr = cefr;
      break;
    }
  }

  // SPEAKING skillStat
  const speakingScored = speakingEntries.filter((e) => e.score != null);
  const speakingAverageScore =
    speakingEntries.length > 0 && speakingScored.length > 0
      ? Math.round(
          speakingScored.reduce((sum, e) => sum + e.score!, 0) /
            speakingScored.length,
        )
      : null;
  const speakingLatestCefr =
    speakingEntries.find((e) => e.cefrLevel != null)?.cefrLevel ?? null;

  // WRITING skillStat (DB stores completion receipt timestamps via WRITING_HISTORY_RECEIPT_ID, without numeric scores)
  const writingLatestCefr =
    writingEntries.find((e) => e.cefrLevel != null)?.cefrLevel ?? null;

  const skillStats: Record<ExtendedSkillKey, ExtendedSkillStat> = {
    READING: buildLessonSkillStat('READING'),
    LISTENING: buildLessonSkillStat('LISTENING'),
    GRAMMAR: buildLessonSkillStat('GRAMMAR'),
    VOCABULARY: {
      attemptsCount: vocabAttemptsCount,
      averageScore: vocabAverageScore,
      latestCefr: vocabLatestCefr,
    },
    SPEAKING: {
      attemptsCount: speakingEntries.length,
      averageScore: speakingAverageScore,
      latestCefr: speakingLatestCefr,
    },
    WRITING: {
      attemptsCount: writingEntries.length,
      averageScore: null,
      latestCefr: writingLatestCefr,
    },
  };

  // 5. Build trendBySkill (up to 6 most recent, ascending chronological order)
  const buildLessonTrend = (
    kind: 'READING' | 'GRAMMAR' | 'LISTENING',
  ): ExtendedTrendItem[] =>
    attemptsByKind[kind]
      .filter(
        (a) =>
          a.historyHiddenAt == null &&
          a.submittedAt != null &&
          a.correctCount != null &&
          a.totalQuestions > 0,
      )
      .slice(0, MAX_TREND_ITEMS)
      .reverse()
      .map((a) => {
        const { title, cefrLevel } = resolveAttemptMeta(a);
        const score = Math.round((a.correctCount! / a.totalQuestions) * 100);
        return {
          id: a.id,
          title,
          score,
          rawDisplay: `${a.correctCount}/${a.totalQuestions} câu`,
          date: learningDate(a.submittedAt!),
          cefrLevel,
        };
      });

  const speakingTrend: ExtendedTrendItem[] = speakingEntries
    .filter((entry) => !entry.hidden && entry.score != null)
    .slice(0, MAX_TREND_ITEMS)
    .reverse()
    .map((entry) => ({
      id: entry.id,
      title: entry.title,
      score: entry.score!,
      rawDisplay: `${entry.score}/100`,
      date: learningDate(entry.submittedAt),
      cefrLevel: entry.cefrLevel,
    }));

  const vocabularyTrendCandidates: Array<ExtendedTrendItem & { sortTime: number }> = [
    ...normalizedVocabReviews
      .filter((review) => review.score != null)
      .map((review) => ({
        id: review.id,
        title: review.title,
        score: review.score!,
        rawDisplay: `${review.rememberedCount}/${review.reviewedCount} từ`,
        date: learningDate(review.submittedAt),
        cefrLevel: null,
        sortTime: review.submittedAt.getTime(),
      })),
    ...attemptsByKind.VOCABULARY
      .filter(
        (a) =>
          a.historyHiddenAt == null &&
          a.submittedAt != null &&
          a.correctCount != null &&
          a.totalQuestions > 0,
      )
      .map((a) => {
        const { title, cefrLevel } = resolveAttemptMeta(a);
        const score = Math.round((a.correctCount! / a.totalQuestions) * 100);
        return {
          id: a.id,
          title,
          score,
          rawDisplay: `${a.correctCount}/${a.totalQuestions} câu`,
          date: learningDate(a.submittedAt!),
          cefrLevel,
          sortTime: a.submittedAt!.getTime(),
        };
      }),
  ];
  const vocabularyTrend: ExtendedTrendItem[] = vocabularyTrendCandidates
    .sort((a, b) => b.sortTime - a.sortTime || b.id.localeCompare(a.id))
    .slice(0, MAX_TREND_ITEMS)
    .reverse()
    .map(({ sortTime: _sortTime, ...item }) => item);

  const trendBySkill: Record<TrendSkillKey, ExtendedTrendItem[]> = {
    READING: buildLessonTrend('READING'),
    GRAMMAR: buildLessonTrend('GRAMMAR'),
    LISTENING: buildLessonTrend('LISTENING'),
    VOCABULARY: vocabularyTrend,
    WRITING: [],
    SPEAKING: speakingTrend,
  };

  // 6. Build milestoneSkillCounts (sequentially unlocked CEFR milestones only)
  const qualifyingMilestoneIds = resolveQualifyingMilestoneLessonIds(
    publishedLessons,
    units,
    completedPublishedIds,
    profile.currentCefr ?? placement?.estimatedCefr ?? null,
    latestCompletedAtByLessonId,
  );
  const milestoneSkillCounts = buildMilestoneSkillCounts(
    publishedLessons,
    unitLevelById,
    qualifyingMilestoneIds,
  );

  // 7. Build recentActivities (max 25, newest first)
  type TimedActivity = ExtendedRecentActivity & { sortTime: number };
  const mergedActivities: TimedActivity[] = [];

  for (const kind of Object.values(LearningKind)) {
    for (const a of attemptsByKind[kind]) {
      if (a.historyHiddenAt != null || !a.submittedAt) continue;
      const { title, cefrLevel } = resolveAttemptMeta(a);
      const scoreText =
        a.correctCount != null && a.totalQuestions > 0
          ? `${Math.round((a.correctCount / a.totalQuestions) * 100)}%`
          : 'Hoàn thành';
      mergedActivities.push({
        id: a.id,
        skillKey: kind,
        title,
        date: learningDate(a.submittedAt),
        submittedAt: a.submittedAt.toISOString(),
        scoreText,
        cefrLevel,
        sortTime: a.submittedAt.getTime(),
      });
    }
  }

  for (const review of normalizedVocabReviews) {
    mergedActivities.push({
      id: review.id,
      skillKey: 'VOCABULARY',
      title: review.title,
      date: learningDate(review.submittedAt),
      submittedAt: review.submittedAt.toISOString(),
      scoreText:
        review.reviewedCount > 0
          ? `${review.rememberedCount}/${review.reviewedCount}`
          : 'Hoàn thành',
      cefrLevel: null,
      sortTime: review.submittedAt.getTime(),
    });
  }

  for (const entry of speakingEntries) {
    if (entry.hidden) continue;
    mergedActivities.push({
      id: entry.id,
      skillKey: 'SPEAKING',
      title: entry.title,
      date: learningDate(entry.submittedAt),
      submittedAt: entry.submittedAt.toISOString(),
      scoreText: entry.score != null ? `${entry.score}%` : 'Hoàn thành',
      cefrLevel: entry.cefrLevel,
      sortTime: entry.submittedAt.getTime(),
    });
  }

  for (const writing of writingEntries) {
    mergedActivities.push({
      id: `writing:${writing.id}`,
      skillKey: 'WRITING',
      title: writing.title,
      date: learningDate(writing.submittedAt),
      submittedAt: writing.submittedAt.toISOString(),
      scoreText: 'Đã chấm',
      cefrLevel: writing.cefrLevel,
      sortTime: writing.submittedAt.getTime(),
    });
  }

  const recentActivities: ExtendedRecentActivity[] = mergedActivities
    .sort((a, b) => b.sortTime - a.sortTime || b.id.localeCompare(a.id))
    .slice(0, MAX_RECENT_ACTIVITIES)
    .map((activity) => ({
      id: activity.id,
      skillKey: activity.skillKey,
      title: activity.title,
      date: activity.date,
      submittedAt: activity.submittedAt,
      scoreText: activity.scoreText,
      cefrLevel: activity.cefrLevel,
    }));

  return {
    days28,
    weeks4,
    streak,
    skillStats,
    trendBySkill,
    milestoneSkillCounts,
    recentActivities,
  };
}
