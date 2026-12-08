import { CefrLevel, LearningKind, Prisma, UserProfile } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { queryHomeActiveSeconds, RawWritingRow } from './planning-activity.helpers';
import {
  DAY_MS,
  deriveWritingTitle,
  learningDate,
  learningDayStart,
  resolveQualifyingMilestoneLessonIds,
} from './planning.helpers';
import { readWritingHistoryForUser } from './planning-receipts.helpers';
import {
  asCefrLevel,
  asRecord,
  buildMilestoneSkillCounts,
  CompletedAttemptRow,
  computeVietnamStreak,
  ExtendedDaySummary,
  ExtendedMilestoneSkillCounts,
  ExtendedRecentActivity,
  ExtendedSkillKey,
  ExtendedSkillStat,
  ExtendedStreakSummary,
  ExtendedTrendItem,
  ExtendedWeekCycleSummary,
  extractSnapshotTitle,
  extractSpeakingSubmissionScore,
  extractVoiceConversationScore,
  LEARNING_KIND_SET,
  LessonSnapshotShape,
  MAX_RECENT_ACTIVITIES,
  MAX_TREND_ITEMS,
  MilestoneCurriculumSkillKey,
  MilestoneSkillBucket,
  ProgressExtendedResponse,
  PublishedLessonMeta,
  SpeakingSubmissionRow,
  TrendSkillKey,
  VocabReviewRow,
  VoiceConversationRow,
  WEEK_KEYS,
} from './planning-progress-extended.types';

export { computeVietnamStreak };
export type {
  ExtendedDaySummary,
  ExtendedMilestoneSkillCounts,
  ExtendedRecentActivity,
  ExtendedSkillKey,
  ExtendedSkillStat,
  ExtendedStreakSummary,
  ExtendedTrendItem,
  ExtendedWeekCycleSummary,
  MilestoneCurriculumSkillKey,
  MilestoneSkillBucket,
  ProgressExtendedResponse,
  TrendSkillKey,
};

export async function buildProgressExtendedHelper(params: {
  prisma: PrismaService;
  userId: string;
  now?: Date;
  getProfile: (db: Prisma.TransactionClient | PrismaService, uid: string) => Promise<UserProfile>;
}): Promise<ProgressExtendedResponse> {
  const { prisma, userId, now = new Date(), getProfile } = params;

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
    activeSessions,
    activeSecondsMap,
    completedAttempts,
    publishedLessons,
    units,
    placement,
    readingSkillLevel,
    vocabWords,
    vocabReviewAttempts,
    speakingSubmissions,
    voiceConversations,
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
    }) ?? Promise.resolve(null as { anchorAt: Date } | null),
    prisma.learningActivitySession?.findMany?.({
      where: { userId, segments: { some: { startAt: { not: null } } } },
      select: { anchorAt: true },
    }) ?? Promise.resolve([] as { anchorAt: Date }[]),
    typeof prisma.$queryRaw === 'function'
      ? queryHomeActiveSeconds(prisma, userId, days28Windows)
      : Promise.resolve(new Map<number, number>()),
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
    prisma.placementSession?.findFirst?.({
      where: { userId, status: 'COMPLETED' },
      orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
      select: { estimatedCefr: true },
    }) ?? Promise.resolve(null as { estimatedCefr: CefrLevel | null } | null),
    prisma.learningSkillLevel?.findUnique?.({
      where: { userId_kind: { userId, kind: 'READING' } },
      select: { cefrLevel: true },
    }) ?? Promise.resolve(null as { cefrLevel: CefrLevel } | null),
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
    readWritingHistoryForUser(prisma, userId),
  ]);

  const rawWritingItems: RawWritingRow[] =
    Object.keys(writingHistory).length > 0 && prisma.assessmentItem?.findMany
      ? await prisma.assessmentItem.findMany({
          where: { skill: 'WRITING' },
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

  // Normalize vocabulary review attempts
  const normalizedVocabReviews = vocabReviewAttempts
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
  for (const session of activeSessions) {
    allActiveDates.add(learningDate(session.anchorAt));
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
  const totalWords = vocabWords.length;
  const rememberedWords = vocabWords.filter(
    (w) => w.learningState === 'REMEMBERED',
  ).length;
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
