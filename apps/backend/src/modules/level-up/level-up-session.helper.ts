import { Injectable, Optional } from '@nestjs/common';
import {
  AssessmentSkill,
  CefrLevel,
  CefrLevelSource,
  LevelUpSession,
  LevelUpSessionStatus,
  LevelUpStage,
  LevelUpStageStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.service';
import { buildLevelUpPassedNotification } from '../planning/planning-activity.helpers';
import {
  buildCefrMilestones,
  MilestoneLessonInput,
} from '../planning/planning-progress.helpers';
import { PlanningService } from '../planning/planning.service';
import {
  LevelUpMilestoneProgressDto,
  LevelUpSessionDto,
} from './level-up.dto';
import {
  computeCooldownUntil,
  evaluateSessionOutcome,
  isStageTimedOut,
  LEVEL_UP_SKILLS,
  maxCefr,
  MILESTONE_READY_RATIO,
  OVERALL_PASS_THRESHOLD,
  scoreMcqStage,
} from './level-up.policy';
import {
  LevelUpStageHelper,
  McqStageStatePayload,
} from './level-up-stage.helper';

export type LevelUpDb = Prisma.TransactionClient | PrismaService;
export type SessionWithStages = LevelUpSession & { stages: LevelUpStage[] };

@Injectable()
export class LevelUpSessionHelper {
  constructor(
    private readonly stageHelper: LevelUpStageHelper,
    private readonly planningService: PlanningService,
    @Optional() private readonly notifications?: NotificationsService,
  ) {}

  async lockUser(tx: LevelUpDb, userId: string): Promise<void> {
    if (typeof (tx as PrismaService).$executeRaw === 'function') {
      await (tx as PrismaService).$executeRaw`
        SELECT "id" FROM "users" WHERE "id" = ${userId}::uuid FOR UPDATE
      `;
    }
  }

  async getUserCefrAndMilestone(
    db: LevelUpDb,
    userId: string,
  ): Promise<{
    currentCefr: CefrLevel;
    currentCefrSource: CefrLevelSource | null;
    targetCefr: CefrLevel;
    milestoneProgress: LevelUpMilestoneProgressDto | null;
  }> {
    const [profile, latestPlacement, lessons, units, completedAttempts] =
      await Promise.all([
        db.userProfile.findUnique({ where: { userId } }),
        db.placementSession.findFirst({
          where: { userId, status: 'COMPLETED' },
          orderBy: [{ completedAt: 'desc' }, { id: 'desc' }],
          select: { estimatedCefr: true },
        }),
        db.learningLesson.findMany({
          where: { published: true },
          select: {
            id: true,
            unitId: true,
            kind: true,
            grammarTopicId: true,
            grammarTopic: { select: { cefrLevel: true } },
          },
        }),
        db.learningUnit.findMany({
          orderBy: [{ cefrLevel: 'asc' }, { orderIndex: 'asc' }],
          select: { id: true, cefrLevel: true },
        }),
        db.learningAttempt.findMany({
          where: { userId, status: 'COMPLETED' },
          select: { lessonId: true },
          distinct: ['lessonId'],
        }),
      ]);

    const currentCefr =
      profile?.currentCefr ?? latestPlacement?.estimatedCefr ?? CefrLevel.A1;
    const currentCefrSource =
      profile?.currentCefrSource ??
      (latestPlacement?.estimatedCefr ? CefrLevelSource.PLACEMENT : null);
    const targetCefr = profile?.targetCefr ?? CefrLevel.B1;

    const completedIds = new Set(completedAttempts.map((a) => a.lessonId));
    const milestones = buildCefrMilestones(
      lessons as MilestoneLessonInput[],
      units,
      completedIds,
      currentCefr,
    );
    const currentMilestone = milestones.find(
      (m) => m.cefrLevel === currentCefr,
    );
    const totalLessons = currentMilestone?.totalLessons ?? 0;
    const completedLessons = currentMilestone?.completedLessonCount ?? 0;
    const ratio = totalLessons > 0 ? completedLessons / totalLessons : 0;

    return {
      currentCefr,
      currentCefrSource,
      targetCefr,
      milestoneProgress: currentMilestone
        ? {
            cefrLevel: currentCefr,
            completedLessons,
            totalLessons,
            ratio: Math.round(ratio * 1000) / 1000,
            isReady: totalLessons > 0 && ratio >= MILESTONE_READY_RATIO,
          }
        : null,
    };
  }

  async reconcileActiveSession(
    tx: LevelUpDb,
    userId: string,
    now: Date,
  ): Promise<SessionWithStages | null> {
    const active = await tx.levelUpSession.findFirst({
      where: { userId, activeUserId: userId },
      include: { stages: { orderBy: { skill: 'asc' } } },
    });
    if (!active) return null;

    if (active.expiresAt.getTime() <= now.getTime()) {
      await tx.levelUpSession.update({
        where: { id: active.id },
        data: {
          status: LevelUpSessionStatus.EXPIRED,
          activeUserId: null,
          completedAt: now,
          cooldownUntil: null,
        },
      });
      return null;
    }

    let changed = false;
    const updatedStages: LevelUpStage[] = [];
    for (const stage of active.stages) {
      if (
        stage.status === LevelUpStageStatus.IN_PROGRESS &&
        isStageTimedOut(stage, now)
      ) {
        const finalized = await this.finalizeMcqStageInTx(
          tx,
          stage,
          stage.statePayload as unknown as McqStageStatePayload,
          now,
          true,
        );
        updatedStages.push(finalized);
        changed = true;
      } else {
        updatedStages.push(stage);
      }
    }

    if (!changed) return active;
    return this.reconcileSessionStatusInTx(tx, userId, active, updatedStages, now);
  }

  async finalizeMcqStageInTx(
    tx: LevelUpDb,
    stage: LevelUpStage,
    state: McqStageStatePayload | null,
    now: Date,
    timedOut: boolean,
  ): Promise<LevelUpStage> {
    const safeState: McqStageStatePayload = state ?? {
      theta: 0,
      totalItems: 10,
      currentItem: null,
      presentedItemIds: [],
      usedItemIdsHistory: [],
      answers: [],
    };
    const totalItems = safeState.totalItems || 10;
    const correctCount = safeState.answers.filter((a) => a.isCorrect).length;
    const skill =
      stage.skill === AssessmentSkill.LISTENING
        ? AssessmentSkill.LISTENING
        : AssessmentSkill.READING;
    const outcome = scoreMcqStage(skill, correctCount, totalItems);
    const review = this.stageHelper.buildMcqReviewItems(safeState);

    return tx.levelUpStage.update({
      where: { id: stage.id },
      data: {
        status: outcome.passed
          ? LevelUpStageStatus.PASSED
          : LevelUpStageStatus.FAILED,
        attemptsUsed: stage.attemptsUsed + 1,
        score: outcome.score,
        passed: outcome.passed,
        completedAt: now,
        statePayload: {
          ...safeState,
          currentItem: null,
        } as unknown as Prisma.InputJsonValue,
        resultPayload: {
          correctCount,
          answeredCount: safeState.answers.length,
          totalQuestions: totalItems,
          timedOut,
          belowFloor: outcome.belowFloor,
          review,
        } as unknown as Prisma.InputJsonValue,
      },
    });
  }

  async reconcileSessionStatusInTx(
    tx: LevelUpDb,
    userId: string,
    session: SessionWithStages,
    stages: LevelUpStage[],
    now: Date,
  ): Promise<SessionWithStages> {
    if (!session.activeUserId) {
      return { ...session, stages };
    }
    const evaluation = evaluateSessionOutcome(stages);
    if (evaluation.sessionStatus === LevelUpSessionStatus.PASSED) {
      const updated = await tx.levelUpSession.update({
        where: { id: session.id },
        data: {
          status: LevelUpSessionStatus.PASSED,
          activeUserId: null,
          overallScore: evaluation.overallScore,
          cooldownUntil: null,
          completedAt: now,
        },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      await this.applyPromotionInTx(tx, userId, updated, now);
      return updated;
    }

    if (evaluation.sessionStatus === LevelUpSessionStatus.FAILED) {
      const cooldownUntil = computeCooldownUntil(
        LevelUpSessionStatus.FAILED,
        stages,
        now,
      );
      return tx.levelUpSession.update({
        where: { id: session.id },
        data: {
          status: LevelUpSessionStatus.FAILED,
          activeUserId: null,
          overallScore: evaluation.overallScore,
          cooldownUntil,
          completedAt: now,
        },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
    }

    return tx.levelUpSession.update({
      where: { id: session.id },
      data: {
        status: evaluation.sessionStatus,
        overallScore: evaluation.overallScore,
      },
      include: { stages: { orderBy: { skill: 'asc' } } },
    });
  }

  async applyPromotionInTx(
    tx: LevelUpDb,
    userId: string,
    session: LevelUpSession,
    now: Date,
  ): Promise<void> {
    const existingProfile = await tx.userProfile.findUnique({
      where: { userId },
      select: { currentCefr: true },
    });
    const promotedCefr =
      maxCefr(existingProfile?.currentCefr, session.toCefr) ?? session.toCefr;

    await tx.userProfile.upsert({
      where: { userId },
      create: {
        userId,
        currentCefr: promotedCefr,
        currentCefrSource: CefrLevelSource.LEVEL_UP_EXAM,
        currentCefrUpdatedAt: now,
      },
      update: {
        currentCefr: promotedCefr,
        currentCefrSource: CefrLevelSource.LEVEL_UP_EXAM,
        currentCefrUpdatedAt: now,
      },
    });

    await this.planningService.syncSkillLevelFloor(
      tx,
      userId,
      promotedCefr,
      now,
    );

    if (this.notifications) {
      await this.notifications.createNotification(
        buildLevelUpPassedNotification(
          userId,
          session.id,
          session.fromCefr,
          promotedCefr,
          session.overallScore ?? OVERALL_PASS_THRESHOLD,
        ),
        tx,
      );
    }

    await this.planningService.refreshTodayPlanIfExists(tx, userId, now);
  }

  toSessionDto(session: SessionWithStages): LevelUpSessionDto {
    const orderedStages = LEVEL_UP_SKILLS.map((skill) =>
      session.stages.find((s) => s.skill === skill),
    ).filter((s): s is LevelUpStage => s != null);

    return {
      id: session.id,
      fromCefr: session.fromCefr,
      toCefr: session.toCefr,
      triggerType: session.triggerType,
      status: session.status,
      overallScore: session.overallScore ?? null,
      passThreshold: OVERALL_PASS_THRESHOLD,
      cooldownUntil: session.cooldownUntil?.toISOString() ?? null,
      startedAt: session.startedAt.toISOString(),
      expiresAt: session.expiresAt.toISOString(),
      completedAt: session.completedAt?.toISOString() ?? null,
      stages: orderedStages.map((stage) => this.stageHelper.toStageDto(stage)),
    };
  }
}
