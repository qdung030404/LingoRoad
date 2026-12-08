import { CefrLevel, LearningKind, Prisma } from '@prisma/client';
import {
  DAY_MS,
  learningDate,
  learningDayStart,
  MILESTONE_CEFR_ORDER,
  MilestoneLessonInput,
} from './planning.helpers';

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

export const VALID_CEFR_SET = new Set<string>(MILESTONE_CEFR_ORDER);
export const WEEK_KEYS: readonly ('W1' | 'W2' | 'W3' | 'W4')[] = ['W1', 'W2', 'W3', 'W4'];
export const LEARNING_KIND_SET = new Set<string>(Object.values(LearningKind));
export const MAX_TREND_ITEMS = 6;
export const MAX_RECENT_ACTIVITIES = 25;

export type LessonSnapshotShape = {
  kind?: string;
  title?: string;
  cefrLevel?: string;
};

export type CompletedAttemptRow = {
  id: string;
  lessonId: string;
  correctCount: number | null;
  totalQuestions: number;
  submittedAt: Date | null;
  historyHiddenAt: Date | null;
  lessonSnapshot: Prisma.JsonValue;
};

export type PublishedLessonMeta = MilestoneLessonInput & {
  title: string;
};

export type VocabReviewRow = {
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

export type SpeakingSubmissionRow = {
  id: string;
  promptSnapshot: Prisma.JsonValue;
  result: Prisma.JsonValue | null;
  completedAt: Date | null;
  createdAt: Date;
  historyHiddenAt: Date | null;
};

export type VoiceConversationRow = {
  id: string;
  topicSnapshot: Prisma.JsonValue;
  assessment: Prisma.JsonValue | null;
  endedAt: Date | null;
  historyHiddenAt: Date | null;
  historyStatus?: string | null;
};

export function asRecord(value: unknown): Record<string, unknown> | null {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  return value as Record<string, unknown>;
}

export function asCefrLevel(value: unknown): CefrLevel | null {
  if (typeof value !== 'string') return null;
  const upper = value.trim().toUpperCase();
  return VALID_CEFR_SET.has(upper) ? (upper as CefrLevel) : null;
}

export function finiteNumber(value: unknown): number | null {
  return typeof value === 'number' && Number.isFinite(value) ? value : null;
}

export function normalizeScore100(raw: unknown): number | null {
  const num = finiteNumber(raw);
  if (num == null) return null;
  const scaled = num > 0 && num < 1 ? num * 100 : num;
  return Math.round(Math.min(100, Math.max(0, scaled)));
}

export function extractSpeakingSubmissionScore(result: Prisma.JsonValue | null): number | null {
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

export function extractVoiceConversationScore(assessment: Prisma.JsonValue | null): number | null {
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

export function extractSnapshotTitle(snapshot: Prisma.JsonValue | null, fallback: string): string {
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

export function buildMilestoneSkillCounts(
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
