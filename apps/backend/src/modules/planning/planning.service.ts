import { ConflictException, Injectable, NotFoundException, Optional } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { CefrLevel, CefrLevelSource, LearningAttempt, LearningDayPlan, LearningKind, LearningSkillLevel, Prisma } from '@prisma/client';
import { isDeepStrictEqual } from 'node:util';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';
import { ActivityBatchDto, LearningPreferencesDto, PreferredSkill } from './planning.dto';
import { decideReadingLevel, initialReadingLevel, isEligibleReadingEvidence } from './skill-level.policy';
import { readingEvidence, ReadingEvidenceAttempt } from './reading-focus.policy';
import {
  buildCefrMilestones,
  CURRENT_PLAN_POLICY_VERSION,
  learningDate,
  MILESTONE_CEFR_ORDER,
  MilestoneLessonInput,
  PlanItem,
  SkillLevelChange,
} from './planning.helpers';
import {
  buildLevelUpReadyNotification,
  buildPlacementNotification,
  buildSkillLevelNotification,
} from './planning-activity.helpers';
import {
  BuildPlanDtoPrefetched,
  buildPlanDtoHelper,
  computeDailyPlanItemsHelper,
  openActivityOp,
  segmentsOp,
} from './planning-plan-builder.helpers';
import {
  buildHomeResponseHelper,
  buildProgressResponseHelper,
  buildProgressWithExtendedHelper,
  CachedLearningUnit,
  CachedPublishedLesson,
  fetchHomeLessonHelper,
  StaticCurriculumData,
} from './planning-queries.helper';
import { buildProgressExtendedHelper } from './planning-progress-extended.helper';
import {
  readPreferredSkillsForUser,
  resolvePreferredSkills,
  writePreferredSkillsForUser,
} from './planning-receipts.helpers';

export {
  buildCefrMilestones,
  buildDailyRoadmapItems,
  buildProgressUnits,
  chooseDailyItems,
  computeScoreStats,
  CURRENT_PLAN_POLICY_VERSION,
  dedupePlanItems,
  deriveWritingTitle,
  isCefrEligible,
  LEARNING_TIME_ZONE,
  learningDate,
  learningDayStart,
  MILESTONE_CEFR_ORDER,
} from './planning.helpers';
export {
  PREFERRED_SKILLS_RECEIPT_ID,
  readPreferredSkillsForUser,
  readStoredPreferredSkillsForUser,
  readWritingHistoryForUser,
  recordWritingCompletionForUser,
  resolvePreferredSkills,
  resolvePreferredSkillsWithFallback,
  WRITING_HISTORY_RECEIPT_ID,
  writePreferredSkillsForUser,
} from './planning-receipts.helpers';
export type {
  MilestoneLessonInput,
  PlanItem,
  PlannedLesson,
  PlannedSpeakingTopic,
  PlannedWritingItem,
  ProgressMilestone,
  ProgressScoreStats,
  ProgressUnit,
  ProgressUnitStatus,
  SkillLevelChange,
} from './planning.helpers';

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

const LESSON_KIND_SET = new Set<string>(Object.values(LearningKind));

function isLessonKind(value: string): value is LearningKind {
  return LESSON_KIND_SET.has(value);
}

const CURRICULUM_CACHE_TTL_MS = 5 * 60_000;

@Injectable()
export class PlanningService {
  private curriculumCache: { data: StaticCurriculumData; expiresAt: number } | null = null;
  private curriculumInFlight: Promise<StaticCurriculumData> | null = null;

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly notifications?: NotificationsService,
  ) {}

  @OnEvent('admin.data.mutated')
  invalidateCurriculumCache(): void {
    this.curriculumCache = null;
    this.curriculumInFlight = null;
  }

  private async getStaticCurriculum(): Promise<StaticCurriculumData> {
    const nowMs = Date.now();
    if (this.curriculumCache && this.curriculumCache.expiresAt > nowMs) {
      return this.curriculumCache.data;
    }
    if (this.curriculumInFlight) {
      return this.curriculumInFlight;
    }
    const work = Promise.all([
      this.prisma.learningLesson?.findMany?.({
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
      this.prisma.learningUnit?.findMany?.({
        orderBy: [{ cefrLevel: 'asc' }, { orderIndex: 'asc' }],
      }) ?? Promise.resolve([] as CachedLearningUnit[]),
    ])
      .then(([lessons, units]) => {
        const data: StaticCurriculumData = {
          lessons: lessons as CachedPublishedLesson[],
          units: units as CachedLearningUnit[],
        };
        this.curriculumCache = {
          data,
          expiresAt: Date.now() + CURRICULUM_CACHE_TTL_MS,
        };
        return data;
      })
      .finally(() => {
        if (this.curriculumInFlight === work) {
          this.curriculumInFlight = null;
        }
      });
    this.curriculumInFlight = work;
    return work;
  }
  private missing(): never { throw new NotFoundException({ code: 'LEARNING_RECORD_NOT_FOUND', message: 'Không tìm thấy dữ liệu học tập.' }); }
  private conflict(): never { throw new ConflictException({ code: 'LEARNING_PREFERENCES_CONFLICT', message: 'Thiết lập đã thay đổi. Hãy tải lại trước khi lưu.' }); }
  private async lock(db: Db, userId: string) { await db.$queryRaw`SELECT id FROM users WHERE id = ${userId}::uuid FOR UPDATE`; }
  private async profile(db: Db, userId: string) {
    const profile = await db.userProfile.findUnique({ where: { userId } });
    if (!profile) this.missing();
    return profile;
  }
  private preferenceDto(
    profile: Awaited<ReturnType<PlanningService['profile']>>,
    storedSkills?: PreferredSkill[] | null,
  ) {
    return {
      learningPurpose: profile.learningPurpose ?? null,
      targetCefr: profile.targetCefr,
      dailyGoalMinutes: profile.dailyGoalMinutes,
      preferredKinds: resolvePreferredSkills(profile, storedSkills),
      version: profile.preferencesVersion,
    };
  }
  async preferences(userId: string) {
    const profile = await this.profile(this.prisma, userId);
    const [skillLevel, placement, storedSkills] = await Promise.all([
      this.prisma.learningSkillLevel?.findUnique({ where: { userId_kind: { userId, kind: 'READING' } } }) ?? Promise.resolve(null),
      this.prisma.placementSession?.findFirst({
        where: { userId, status: 'COMPLETED' },
        orderBy: { completedAt: 'desc' },
        select: { skillResults: true, completedAt: true },
      }) ?? Promise.resolve(null),
      readPreferredSkillsForUser(this.prisma, userId, profile.preferredKinds),
    ]);
    const placementInit = initialReadingLevel(
      placement?.skillResults as Record<string, unknown> | undefined,
      placement?.completedAt,
    );
    const readingLevel = skillLevel
      ? this.shouldUpgradeFromPlacement(skillLevel, placementInit)
        ? { cefrLevel: placementInit.cefrLevel, source: placementInit.source }
        : { cefrLevel: skillLevel.cefrLevel, source: skillLevel.source }
      : { cefrLevel: placementInit.cefrLevel, source: placementInit.source };
    return { ...this.preferenceDto(profile, storedSkills), readingLevel };
  }

  async updatePreferences(userId: string, dto: LearningPreferencesDto) {
    return this.prisma.$transaction(async tx => {
      await this.lock(tx, userId);
      const profile = await this.profile(tx, userId);
      if (profile.preferencesVersion !== dto.expectedVersion) this.conflict();
      const now = new Date();
      const date = learningDate(now);
      const existing = await tx.learningDayPlan.findUnique({ where: { userId_date: { userId, date } } });
      if (dto.todayDuration && (
        dto.todayDuration.date !== date ||
        dto.todayDuration.expectedPlanVersion !== (existing?.version ?? null)
      )) {
        throw new ConflictException({
          code: 'LEARNING_DAY_PLAN_CONFLICT',
          message: 'Lộ trình hôm nay đã thay đổi. Hãy kiểm tra lại trước khi lưu.',
        });
      }
      const preferredSkills = [...new Set(dto.preferredKinds)];
      const storedSkills = await readPreferredSkillsForUser(tx, userId, profile.preferredKinds);
      const currentSkills = resolvePreferredSkills(profile, storedSkills);
      const kindsChanged =
        currentSkills.length !== preferredSkills.length ||
        currentSkills.some((kind, index) => kind !== preferredSkills[index]);
      const lessonKinds = preferredSkills.filter(isLessonKind);
      const minutesChanged = profile.dailyGoalMinutes !== dto.dailyGoalMinutes;
      const purposeChanged = dto.learningPurpose !== undefined && dto.learningPurpose !== profile.learningPurpose;
      const cefrChanged = dto.targetCefr !== undefined && dto.targetCefr !== profile.targetCefr;
      const changed = minutesChanged || kindsChanged || purposeChanged || cefrChanged;
      const saved = changed ? await tx.userProfile.update({
        where: { userId },
        data: {
          dailyGoalMinutes: dto.dailyGoalMinutes,
          preferredKinds: lessonKinds.length > 0 ? lessonKinds : profile.preferredKinds,
          ...(dto.learningPurpose === undefined ? {} : { learningPurpose: dto.learningPurpose }),
          ...(dto.targetCefr === undefined ? {} : { targetCefr: dto.targetCefr }),
          preferencesVersion: { increment: 1 },
        },
      }) : profile;
      if (changed) {
        await writePreferredSkillsForUser(tx, userId, preferredSkills, saved.preferencesVersion);
      }
      const savedWithSkills = { ...saved, preferredSkills } as typeof saved;
      if (dto.todayDuration || (existing && changed)) {
        const minutes = dto.todayDuration?.minutes;
        const dailyGoalMinutesOverride = dto.todayDuration
          ? minutes === saved.dailyGoalMinutes
            ? null
            : minutes
          : minutesChanged
            ? null
            : undefined;
        await this.ensureIn(tx, userId, {
          now,
          preferredSkillsOverride: preferredSkills,
          dailyGoalMinutesOverride,
        });
      }
      return this.preferenceDto(savedWithSkills, preferredSkills);
    });
  }

  async updateAccountProfile<T>(
    userId: string,
    write: (db: Db) => Promise<T>,
    shouldReconcile?: (result: T) => boolean,
  ): Promise<T> {
    return this.prisma.$transaction(async tx => {
      await this.lock(tx, userId);
      const result = await write(tx);
      if (shouldReconcile ? shouldReconcile(result) : true) {
        const existing = await tx.learningDayPlan.findUnique({ where: { userId_date: { userId, date: learningDate(new Date()) } } });
        if (existing) await this.ensureIn(tx, userId);
      }
      return result;
    });
  }

  private shouldUpgradeFromPlacement(
    existing: Pick<LearningSkillLevel, 'source' | 'changedAt'>,
    init: ReturnType<typeof initialReadingLevel>,
  ): boolean {
    if (init.source !== 'PLACEMENT') return false;
    if (existing.source === 'DEFAULT') return true;
    return (
      (existing.source === 'PLACEMENT' || existing.source === 'ADAPTIVE') &&
      init.changedAt != null &&
      (!existing.changedAt || init.changedAt > existing.changedAt)
    );
  }

  /** Lazy-initializes and reconciles DEFAULT->PLACEMENT READING skill level inside a transaction holding `users FOR UPDATE`. */
  async resolveReadingSkillLevel(
    db: Db,
    userId: string,
    latestPlacement?: { skillResults: unknown; completedAt: Date | null } | null,
  ): Promise<{ skillLevel: LearningSkillLevel; upgraded: boolean }> {
    const existing = await db.learningSkillLevel.findUnique({ where: { userId_kind: { userId, kind: 'READING' } } });
    const placement = latestPlacement !== undefined
      ? latestPlacement
      : await db.placementSession.findFirst({
          where: { userId, status: 'COMPLETED' },
          orderBy: { completedAt: 'desc' },
          select: { skillResults: true, completedAt: true },
        });
    const init = initialReadingLevel(placement?.skillResults as Record<string, unknown> | undefined, placement?.completedAt);
    if (!existing) {
      return {
        skillLevel: await db.learningSkillLevel.create({
          data: {
            userId,
            kind: 'READING',
            cefrLevel: init.cefrLevel,
            source: init.source,
            changedAt: init.changedAt,
          },
        }),
        upgraded: false,
      };
    }
    if (this.shouldUpgradeFromPlacement(existing, init)) {
      return {
        skillLevel: await db.learningSkillLevel.update({
          where: { id: existing.id },
          data: {
            cefrLevel: init.cefrLevel,
            source: 'PLACEMENT',
            previousCefr: null,
            changedAt: init.changedAt,
          },
        }),
        upgraded: true,
      };
    }
    return { skillLevel: existing, upgraded: false };
  }

  async ensureReadingSkillLevel(db: Db, userId: string): Promise<LearningSkillLevel> {
    return (await this.resolveReadingSkillLevel(db, userId)).skillLevel;
  }

  @OnEvent('placement.completed')
  async onPlacementCompleted(event: { userId?: string; sessionId?: string; estimatedCefr?: CefrLevel | string }) {
    if (!event?.userId) return;
    await this.prisma.$transaction(async tx => {
      await this.lock(tx, event.userId!);
      const latestPlacement = await tx.placementSession.findFirst({
        where: { userId: event.userId!, status: 'COMPLETED' },
        orderBy: { completedAt: 'desc' },
        select: { id: true, estimatedCefr: true, skillResults: true, completedAt: true },
      });
      const resolvedPlacementCefr = (event.estimatedCefr ?? latestPlacement?.estimatedCefr) as CefrLevel | undefined;
      if (
        resolvedPlacementCefr &&
        MILESTONE_CEFR_ORDER.includes(resolvedPlacementCefr) &&
        typeof tx.userProfile?.findUnique === 'function' &&
        typeof tx.userProfile?.upsert === 'function'
      ) {
        const currentProfile = await tx.userProfile.findUnique({
          where: { userId: event.userId! },
          select: { currentCefrUpdatedAt: true },
        });
        const placementAt = latestPlacement?.completedAt ?? new Date();
        if (!currentProfile?.currentCefrUpdatedAt || placementAt >= currentProfile.currentCefrUpdatedAt) {
          await tx.userProfile.upsert({
            where: { userId: event.userId! },
            create: {
              userId: event.userId!,
              currentCefr: resolvedPlacementCefr,
              currentCefrSource: CefrLevelSource.PLACEMENT,
              currentCefrUpdatedAt: placementAt,
            },
            update: {
              currentCefr: resolvedPlacementCefr,
              currentCefrSource: CefrLevelSource.PLACEMENT,
              currentCefrUpdatedAt: placementAt,
            },
          });
        }
      }
      const { skillLevel, upgraded } = await this.resolveReadingSkillLevel(tx, event.userId!, latestPlacement);
      const existingPlan = await tx.learningDayPlan.findUnique({
        where: { userId_date: { userId: event.userId!, date: learningDate(new Date()) } },
        select: { id: true },
      });
      if (existingPlan && upgraded) {
        await this.ensureIn(tx, event.userId!, { force: true, skillLevel });
      }
      const placementKey = event.sessionId ?? latestPlacement?.id;
      if (placementKey && this.notifications) {
        const estimatedCefr = event.estimatedCefr ?? latestPlacement?.estimatedCefr ?? skillLevel.cefrLevel;
        await this.notifications.createNotification(
          buildPlacementNotification(event.userId!, placementKey, estimatedCefr),
          tx,
        );
      }
    });
  }

  /** Raises READING skill level to at least `targetCefr` without ever downgrading it. */
  async syncSkillLevelFloor(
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

  /** Refreshes today's day plan in-place if one already exists when CEFR level changes. */
  async refreshTodayPlanIfExists(
    db: Db,
    userId: string,
    now: Date = new Date(),
  ): Promise<void> {
    const existing = await db.learningDayPlan.findUnique({
      where: { userId_date: { userId, date: learningDate(now) } },
      select: { id: true },
    });
    if (existing) {
      await this.ensureIn(db, userId, { force: true, existingOnly: true, now });
    }
  }

  /** Checks if >= 80% of objective lessons at current CEFR are done and sends an idempotent LEVEL_UP_READY notification. */
  async checkAndNotifyMilestoneLevelUp(
    tx: Db,
    userId: string,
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

    if (this.notifications) {
      await this.notifications.createNotification(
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

  /** Evaluates READING CEFR promotion/demotion within a caller transaction already holding `users FOR UPDATE`. */
  async evaluateReadingLevel(
    tx: Db,
    userId: string,
    submittedAttempt: ReadingEvidenceAttempt,
  ): Promise<SkillLevelChange | null> {
    const snapshot = submittedAttempt.lessonSnapshot as { kind?: string };
    if (snapshot?.kind !== 'READING') return null;
    const skillLevel = await this.ensureReadingSkillLevel(tx, userId);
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
    const candidates = attempts.map(attempt => readingEvidence(attempt, exposureByLesson.get(attempt.lessonId) ?? null));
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
        await this.refreshExistingReadingPlan(tx, userId, skillLevel, exposureByLesson);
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
    if (this.notifications) {
      await this.notifications.createNotification(
        buildSkillLevelNotification(userId, submittedAttempt.id, skillLevel.cefrLevel, decision.next, decision.direction),
        tx,
      );
    }
    await this.refreshExistingReadingPlan(tx, userId, updated, exposureByLesson);
    return {
      kind: 'READING',
      from: skillLevel.cefrLevel,
      to: decision.next,
      direction: decision.direction,
    };
  }

  private async refreshExistingReadingPlan(
    db: Db,
    userId: string,
    skillLevel: LearningSkillLevel,
    exposureByLesson: ReadonlyMap<string, string>,
  ) {
    await this.ensureIn(db, userId, { force: true, existingOnly: true, skillLevel, exposureByLesson });
  }

  private async ensureIn(db: Db, userId: string, opts?: {
    now?: Date;
    force?: boolean;
    existingOnly?: boolean;
    skillLevel?: LearningSkillLevel;
    exposureByLesson?: ReadonlyMap<string, string>;
    preferredSkillsOverride?: PreferredSkill[] | null;
    dailyGoalMinutesOverride?: number | null;
  }) {
    const now = opts?.now ?? new Date(), date = learningDate(now);
    const existing = await db.learningDayPlan.findUnique({ where: { userId_date: { userId, date } } });
    if (opts?.existingOnly && !existing) return null;
    const [profile, placement] = await Promise.all([
      this.profile(db, userId),
      db.placementSession.findFirst({
        where: { userId, status: 'COMPLETED' },
        orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
        select: { estimatedCefr: true, skillResults: true, completedAt: true },
      }),
    ]);
    const resolved = opts?.skillLevel
      ? { skillLevel: opts.skillLevel, upgraded: false }
      : db.learningSkillLevel
        ? await this.resolveReadingSkillLevel(db, userId, placement)
        : null;
    const skillLevel = resolved?.skillLevel ?? null;
    const upgraded = resolved?.upgraded ?? false;
    const planStaleFromPlacement = placement?.completedAt != null && existing != null && existing.updatedAt < placement.completedAt;
    const override = opts?.dailyGoalMinutesOverride === undefined
      ? existing?.dailyGoalMinutesOverride ?? null
      : opts.dailyGoalMinutesOverride;
    const dailyGoalMinutes = override ?? profile.dailyGoalMinutes;
    const currentPlan = !upgraded && !planStaleFromPlacement && existing
      && existing.policyVersion === CURRENT_PLAN_POLICY_VERSION
      && existing.preferencesVersion === profile.preferencesVersion
      && existing.dailyGoalMinutes === dailyGoalMinutes
      && (existing.dailyGoalMinutesOverride ?? null) === override;
    // Reconcile against the live curriculum: CMS changes do not alter user preferences.
    // chooseDailyItems retains completed snapshots; deep equality below avoids unnecessary writes.
    const items = await computeDailyPlanItemsHelper({
      db,
      userId,
      now,
      date,
      profile,
      dailyGoalMinutes,
      placement,
      skillLevel,
      existingItems: existing?.items as unknown as PlanItem[] ?? [],
      exposureByLesson: opts?.exposureByLesson,
      preferredSkillsOverride: opts?.preferredSkillsOverride,
    });
    if (currentPlan && isDeepStrictEqual(items, existing.items)) return existing;
    const savedPlan = await db.learningDayPlan.upsert({
      where: { userId_date: { userId, date } },
      create: {
        userId, date, dailyGoalMinutes, dailyGoalMinutesOverride: override, preferencesVersion: profile.preferencesVersion,
        policyVersion: CURRENT_PLAN_POLICY_VERSION, items: items as unknown as Prisma.InputJsonValue,
      },
      update: {
        dailyGoalMinutes, dailyGoalMinutesOverride: override, preferencesVersion: profile.preferencesVersion,
        policyVersion: CURRENT_PLAN_POLICY_VERSION, items: items as unknown as Prisma.InputJsonValue, version: { increment: 1 },
      },
    });
    this.notifications?.invalidateDailyCheck?.(userId);
    return savedPlan;
  }

  async ensureToday(userId: string) {
    const plan = await this.prisma.$transaction(async tx => { await this.lock(tx, userId); return this.ensureIn(tx, userId); });
    return { plan: plan ? await this.planDto(plan) : null };
  }
  async today(userId: string) {
    const now = new Date();
    const date = learningDate(now);
    const existing = await this.prisma.learningDayPlan.findUnique({ where: { userId_date: { userId, date } } });
    if (!existing) return { plan: null };
    const [profile, placement, skillLevel] = await Promise.all([
      this.profile(this.prisma, userId),
      this.prisma.placementSession.findFirst({
        where: { userId, status: 'COMPLETED' },
        orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
        select: { estimatedCefr: true, skillResults: true, completedAt: true },
      }),
      this.prisma.learningSkillLevel?.findUnique({ where: { userId_kind: { userId, kind: 'READING' } } }) ?? Promise.resolve(null),
    ]);
    const placementInit = initialReadingLevel(placement?.skillResults as Record<string, unknown> | undefined, placement?.completedAt);
    const needsSkillSync = Boolean(
      this.prisma.learningSkillLevel && (!skillLevel || this.shouldUpgradeFromPlacement(skillLevel, placementInit)),
    );
    const planStaleFromPlacement = placement?.completedAt != null && existing.updatedAt < placement.completedAt;
    const dailyGoalMinutes = existing.dailyGoalMinutesOverride ?? profile.dailyGoalMinutes;
    const currentPlan = !needsSkillSync && !planStaleFromPlacement
      && existing.policyVersion === CURRENT_PLAN_POLICY_VERSION
      && existing.preferencesVersion === profile.preferencesVersion
      && existing.dailyGoalMinutes === dailyGoalMinutes;
    if (!currentPlan) return this.ensureToday(userId);
    const items = await computeDailyPlanItemsHelper({
      db: this.prisma,
      userId,
      now,
      date,
      profile,
      dailyGoalMinutes,
      placement,
      skillLevel,
      existingItems: existing.items as unknown as PlanItem[],
    });
    if (isDeepStrictEqual(items, existing.items)) return { plan: await this.planDto(existing) };
    return this.ensureToday(userId);
  }
  private planDto(plan: LearningDayPlan, prefetched?: BuildPlanDtoPrefetched) {
    return buildPlanDtoHelper(this.prisma, plan, isLessonKind, prefetched);
  }

  async ensureHomePlan(userId: string) {
    const [{ plan }, placement, curriculum] = await Promise.all([
      this.ensureToday(userId),
      this.prisma.placementSession?.findFirst?.({
        where: { userId, status: 'COMPLETED' },
        orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
        select: { estimatedCefr: true },
      }) ?? Promise.resolve(null),
      this.getStaticCurriculum(),
    ]);
    return {
      date: plan?.date ?? learningDate(new Date()),
      plan,
      continueLesson: await this.homeLesson(
        userId,
        plan?.continueLessonId ?? null,
        false,
        placement?.estimatedCefr ?? null,
        curriculum.lessons,
      ),
    };
  }

  private homeLesson(
    userId: string,
    lessonId: string | null,
    useFallback = false,
    minimumCefr?: CefrLevel | null,
    cachedLessons?: readonly CachedPublishedLesson[],
  ) {
    return fetchHomeLessonHelper(
      this.prisma,
      userId,
      lessonId,
      useFallback,
      minimumCefr,
      cachedLessons ? { lessons: cachedLessons } : undefined,
    );
  }

  home(userId: string) {
    return buildHomeResponseHelper({
      prisma: this.prisma,
      userId,
      notifications: this.notifications,
      getProfile: (db, uid) => this.profile(db, uid),
      shouldUpgradeFromPlacement: (existing, init) =>
        this.shouldUpgradeFromPlacement(existing, init),
      planDto: (plan, prefetched) => this.planDto(plan, prefetched),
      preferenceDto: (profile, storedSkills) =>
        this.preferenceDto(profile, storedSkills),
      getStaticCurriculum: () => this.getStaticCurriculum(),
    });
  }

  private syncPlacementSkillLevelForProgress(
    uid: string,
    today: string,
    placement: { skillResults: unknown; completedAt: Date | null } | null,
  ) {
    return this.prisma.$transaction(async (tx) => {
      await this.lock(tx, uid);
      const { skillLevel: upgradedSkill, upgraded } =
        await this.resolveReadingSkillLevel(tx, uid, placement);
      const existingPlan = await tx.learningDayPlan.findUnique({
        where: { userId_date: { userId: uid, date: today } },
        select: { id: true },
      });
      if (existingPlan && upgraded) {
        await this.ensureIn(tx, uid, {
          force: true,
          skillLevel: upgradedSkill,
        });
      }
      return upgradedSkill;
    });
  }

  progress(userId: string, now: Date = new Date()) {
    return buildProgressResponseHelper({
      prisma: this.prisma,
      userId,
      now,
      getProfile: (db, uid) => this.profile(db, uid),
      shouldUpgradeFromPlacement: (existing, init) =>
        this.shouldUpgradeFromPlacement(existing, init),
      syncPlacementSkillLevel: (uid, today, placement) =>
        this.syncPlacementSkillLevelForProgress(uid, today, placement),
      getStaticCurriculum: () => this.getStaticCurriculum(),
    });
  }

  progressWithExtended(userId: string, now: Date = new Date()) {
    return buildProgressWithExtendedHelper({
      prisma: this.prisma,
      userId,
      now,
      getProfile: (db, uid) => this.profile(db, uid),
      shouldUpgradeFromPlacement: (existing, init) =>
        this.shouldUpgradeFromPlacement(existing, init),
      syncPlacementSkillLevel: (uid, today, placement) =>
        this.syncPlacementSkillLevelForProgress(uid, today, placement),
      getStaticCurriculum: () => this.getStaticCurriculum(),
    });
  }

  progressExtended(userId: string, now: Date = new Date()) {
    return buildProgressExtendedHelper({
      prisma: this.prisma,
      userId,
      now,
      getProfile: (db, uid) => this.profile(db, uid),
      getStaticCurriculum: async () => {
        const curriculum = await this.getStaticCurriculum();
        return {
          lessons: curriculum.lessons.map((l) => ({
            ...l,
            title: l.title ?? 'Bài học',
          })),
          units: curriculum.units,
        };
      },
    });
  }

  async summary(userId: string) {
    const [progress, today] = await Promise.all([this.progress(userId), this.today(userId)]);
    const fresh = today.plan ? null : await this.prisma.learningLesson.findFirst({ where: { published: true,
      attempts: { none: { userId, status: 'COMPLETED' } } }, orderBy: { sortOrder: 'asc' } });
    return { ...progress.totals, continueLessonId: today.plan?.continueLessonId ?? fresh?.id ?? null,
      continueAttemptId: null };
  }

  openActivity(userId: string, attemptId: string, clientRunId: string) {
    return openActivityOp(this.prisma, userId, attemptId, clientRunId);
  }

  segments(userId: string, sessionId: string, dto: ActivityBatchDto) {
    return segmentsOp(this.prisma, userId, sessionId, dto, this.notifications);
  }
}
