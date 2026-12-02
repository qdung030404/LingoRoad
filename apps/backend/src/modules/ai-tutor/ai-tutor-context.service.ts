import { Injectable } from '@nestjs/common';
import { CefrLevel, LearningAttempt, LearningLesson } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import {
  TutorDueVocab,
  TutorRecommendedLesson,
  TutorUserContext,
  TutorYesterdayLesson,
} from '../ml/interfaces/ml-client.interface';
import {
  DAY_MS,
  learningDate,
  learningDayStart,
} from '../planning/planning.helpers';

const CEFR_RANK: Record<CefrLevel, number> = {
  A1: 1,
  A2: 2,
  B1: 3,
  B2: 4,
  C1: 5,
  C2: 6,
};

type AttemptWithLesson = Pick<
  LearningAttempt,
  'lessonId' | 'correctCount' | 'totalQuestions' | 'lessonSnapshot'
> & {
  lesson: Pick<LearningLesson, 'id' | 'title' | 'kind'> & {
    unit: { cefrLevel: CefrLevel } | null;
    grammarTopic: { cefrLevel: CefrLevel } | null;
  };
};

interface DayPlanItemRaw {
  lessonId?: unknown;
  title?: unknown;
  kind?: unknown;
  cefrLevel?: unknown;
  reason?: unknown;
}

@Injectable()
export class AiTutorContextService {
  constructor(private readonly prisma: PrismaService) {}

  async buildWordLookupContext(
    userId: string,
    cefrHint?: string,
  ): Promise<TutorUserContext> {
    const [profile, placement] = await Promise.all([
      this.prisma.userProfile.findUnique({ where: { userId } }),
      this.prisma.placementSession.findFirst({
        where: { userId, status: 'COMPLETED', estimatedCefr: { not: null } },
        orderBy: { completedAt: 'desc' },
        select: { estimatedCefr: true },
      }),
    ]);

    const normalizedHint = cefrHint?.trim().toUpperCase();
    const validHint =
      normalizedHint && normalizedHint in CEFR_RANK
        ? (normalizedHint as CefrLevel)
        : undefined;
    const currentCefr =
      validHint ?? placement?.estimatedCefr ?? profile?.selfAssessedCefr ?? 'A1';
    const targetCefr = profile?.targetCefr ?? 'B1';

    return {
      current_cefr: currentCefr,
      target_cefr: targetCefr,
      weak_skills: [],
      yesterday_lessons: [],
      recent_fallback_lessons: [],
      due_vocab: [],
      recommended_lessons: [],
    };
  }

  async buildUserContext(userId: string, now: Date = new Date()): Promise<TutorUserContext> {
    const todayStr = learningDate(now);
    const yesterdayStr = learningDate(new Date(now.getTime() - DAY_MS));
    const yesterdayStart = learningDayStart(yesterdayStr);
    const todayStart = learningDayStart(todayStr);
    const sevenDaysAgoStart = new Date(todayStart.getTime() - 7 * DAY_MS);

    const [profile, placement, skillLevels, yesterdayAttempts, recentAttempts, dueVocabRows, dayPlan] =
      await Promise.all([
        this.prisma.userProfile.findUnique({ where: { userId } }),
        this.prisma.placementSession.findFirst({
          where: { userId, status: 'COMPLETED', estimatedCefr: { not: null } },
          orderBy: { completedAt: 'desc' },
          select: { estimatedCefr: true },
        }),
        this.prisma.learningSkillLevel.findMany({
          where: { userId },
          select: { kind: true, cefrLevel: true },
        }),
        this.prisma.learningAttempt.findMany({
          where: {
            userId,
            status: 'COMPLETED',
            submittedAt: { gte: yesterdayStart, lt: todayStart },
          },
          orderBy: { submittedAt: 'desc' },
          take: 5,
          select: {
            lessonId: true,
            correctCount: true,
            totalQuestions: true,
            lessonSnapshot: true,
            lesson: {
              select: {
                id: true,
                title: true,
                kind: true,
                unit: { select: { cefrLevel: true } },
                grammarTopic: { select: { cefrLevel: true } },
              },
            },
          },
        }),
        this.prisma.learningAttempt.findMany({
          where: {
            userId,
            status: 'COMPLETED',
            submittedAt: { gte: sevenDaysAgoStart, lt: yesterdayStart },
          },
          orderBy: { submittedAt: 'desc' },
          take: 5,
          select: {
            lessonId: true,
            correctCount: true,
            totalQuestions: true,
            lessonSnapshot: true,
            lesson: {
              select: {
                id: true,
                title: true,
                kind: true,
                unit: { select: { cefrLevel: true } },
                grammarTopic: { select: { cefrLevel: true } },
              },
            },
          },
        }),
        this.prisma.vocabularyWord.findMany({
          where: {
            deletedAt: null,
            learningState: 'NEEDS_REVIEW',
            deck: { userId, deletedAt: null },
          },
          orderBy: [{ lastReviewedAt: 'asc' }, { createdAt: 'desc' }],
          take: 8,
          select: { english: true, meaning: true },
        }),
        this.prisma.learningDayPlan.findUnique({
          where: { userId_date: { userId, date: todayStr } },
          select: { items: true },
        }),
      ]);

    const currentCefr =
      placement?.estimatedCefr ?? profile?.selfAssessedCefr ?? 'A1';
    const targetCefr = profile?.targetCefr ?? 'B1';

    const weakSkills = skillLevels
      .filter((s) => CEFR_RANK[s.cefrLevel] <= CEFR_RANK[currentCefr])
      .map((s) => `${s.kind} (${s.cefrLevel})`);

    const recommendedLessons = await this.resolveRecommendedLessons(
      dayPlan?.items,
      currentCefr,
    );

    return {
      current_cefr: currentCefr,
      target_cefr: targetCefr,
      weak_skills: weakSkills,
      yesterday_lessons: yesterdayAttempts.map((a) => this.mapAttempt(a)),
      recent_fallback_lessons:
        yesterdayAttempts.length === 0
          ? recentAttempts.map((a) => this.mapAttempt(a))
          : [],
      due_vocab: dueVocabRows.map<TutorDueVocab>((v) => ({
        word: v.english,
        meaning: v.meaning,
      })),
      recommended_lessons: recommendedLessons,
    };
  }

  private mapAttempt(attempt: AttemptWithLesson): TutorYesterdayLesson {
    const cefr =
      attempt.lesson.unit?.cefrLevel ??
      attempt.lesson.grammarTopic?.cefrLevel ??
      'A1';
    const scoreText =
      attempt.correctCount !== null && attempt.totalQuestions > 0
        ? `${attempt.correctCount}/${attempt.totalQuestions}`
        : '';
    const topics: string[] = [];
    const snap = attempt.lessonSnapshot;
    if (snap && typeof snap === 'object' && !Array.isArray(snap)) {
      const record = snap as Record<string, unknown>;
      if (typeof record.summary === 'string' && record.summary.trim()) {
        topics.push(record.summary.trim().slice(0, 120));
      }
      if (typeof record.grammarTitle === 'string' && record.grammarTitle.trim()) {
        topics.push(record.grammarTitle.trim());
      }
    }
    return {
      lesson_id: attempt.lesson.id,
      title: attempt.lesson.title,
      kind: attempt.lesson.kind,
      cefr,
      score_text: scoreText,
      topics,
    };
  }

  private async resolveRecommendedLessons(
    rawPlanItems: unknown,
    currentCefr: CefrLevel,
  ): Promise<TutorRecommendedLesson[]> {
    const fromPlan: TutorRecommendedLesson[] = [];
    const seenIds = new Set<string>();
    const coveredKinds = new Set<string>();

    if (Array.isArray(rawPlanItems)) {
      for (const entry of rawPlanItems) {
        if (!entry || typeof entry !== 'object') continue;
        const item = entry as DayPlanItemRaw;
        if (typeof item.lessonId !== 'string' || typeof item.title !== 'string') {
          continue;
        }
        const kind = typeof item.kind === 'string' ? item.kind : 'GRAMMAR';
        if (kind === 'SPEAKING' || kind === 'WRITING') continue;
        if (seenIds.has(item.lessonId)) continue;
        seenIds.add(item.lessonId);
        coveredKinds.add(kind);
        fromPlan.push({
          lesson_id: item.lessonId,
          lesson_code: '',
          grammar_topic_code: null,
          title: item.title,
          kind,
          cefr: typeof item.cefrLevel === 'string' ? item.cefrLevel : currentCefr,
          reason: typeof item.reason === 'string' ? item.reason : 'Nằm trong kế hoạch hôm nay',
        });
      }
    }

    // Enrich plan lessons with lesson_code and grammar_topic_code so Grammar detail page opens properly
    if (fromPlan.length > 0) {
      const planMeta = await this.prisma.learningLesson.findMany({
        where: { id: { in: fromPlan.map((l) => l.lesson_id) } },
        select: {
          id: true,
          code: true,
          grammarTopic: { select: { code: true } },
        },
      });
      const metaById = new Map(planMeta.map((row) => [row.id, row]));
      for (const item of fromPlan) {
        const meta = metaById.get(item.lesson_id);
        if (meta) {
          item.lesson_code = meta.code;
          item.grammar_topic_code = meta.grammarTopic?.code ?? null;
        }
      }
    }

    // Ensure GRAMMAR, READING, LISTENING all have candidates at currentCefr for skill-filtered recommendations
    const missingKinds = (['GRAMMAR', 'READING', 'LISTENING'] as const).filter(
      (k) => !coveredKinds.has(k),
    );
    const needFallback = fromPlan.length === 0 || missingKinds.length > 0;
    if (needFallback) {
      const fallbackRows = await this.prisma.learningLesson.findMany({
        where: {
          published: true,
          kind: { in: [...missingKinds] },
          OR: [
            { unit: { cefrLevel: currentCefr } },
            { grammarTopic: { cefrLevel: currentCefr } },
          ],
        },
        orderBy: { sortOrder: 'asc' },
        take: 24,
        select: {
          id: true,
          code: true,
          title: true,
          kind: true,
          unit: { select: { cefrLevel: true } },
          grammarTopic: { select: { code: true, cefrLevel: true } },
        },
      });

      const addedPerKind = new Map<string, number>();
      for (const row of fallbackRows) {
        if (seenIds.has(row.id)) continue;
        const count = addedPerKind.get(row.kind) ?? 0;
        if (count >= 2) continue;
        seenIds.add(row.id);
        addedPerKind.set(row.kind, count + 1);
        fromPlan.push({
          lesson_id: row.id,
          lesson_code: row.code,
          grammar_topic_code: row.grammarTopic?.code ?? null,
          title: row.title,
          kind: row.kind,
          cefr: row.unit?.cefrLevel ?? row.grammarTopic?.cefrLevel ?? currentCefr,
          reason: `Phù hợp trình độ ${currentCefr} hiện tại`,
        });
      }
    }

    return fromPlan.slice(0, 8);
  }
}
