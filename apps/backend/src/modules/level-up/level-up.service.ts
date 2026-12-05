import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import {
  AssessmentSkill,
  LevelUpSessionStatus,
  LevelUpStageStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { EvaluateCefrWritingUseCase } from '../assessment/services/evaluate-cefr-writing.use-case';
import { NotificationsService } from '../notifications/notifications.service';
import { PlanningService } from '../planning/planning.service';
import { SpeakingService } from '../speaking/speaking.service';
import {
  AnswerLevelUpMcqDto,
  LevelUpOverviewDto,
  LevelUpSessionDto,
  StartLevelUpStageDto,
  SubmitLevelUpSpeakingDto,
  SubmitLevelUpWritingDto,
} from './level-up.dto';
import {
  computeCooldownUntil,
  DAY_MS,
  evaluateEligibility,
  evaluateSessionOutcome,
  isMcqSkill,
  LEVEL_UP_SKILLS,
  MAX_STAGE_ATTEMPTS,
  MCQ_TIME_LIMIT_SECONDS,
  nextCefrLevel,
  SESSION_WINDOW_DAYS,
} from './level-up.policy';
import { LevelUpSessionHelper } from './level-up-session.helper';
import {
  LevelUpStageHelper,
  McqStageStatePayload,
  SpeakingStageStatePayload,
  WritingStageStatePayload,
} from './level-up-stage.helper';
import { LevelUpStageRunnerService } from './level-up-stage-runner.service';

@Injectable()
export class LevelUpService {
  private readonly sessionHelper: LevelUpSessionHelper;
  private readonly stageRunner: LevelUpStageRunnerService;

  constructor(
    private readonly prisma: PrismaService,
    private readonly stageHelper: LevelUpStageHelper,
    private readonly speakingService: SpeakingService,
    private readonly writingUseCase: EvaluateCefrWritingUseCase,
    private readonly planningService: PlanningService,
    @Optional() notifications?: NotificationsService,
    @Optional() sessionHelper?: LevelUpSessionHelper,
    @Optional() stageRunner?: LevelUpStageRunnerService,
  ) {
    this.sessionHelper =
      sessionHelper ??
      new LevelUpSessionHelper(stageHelper, planningService, notifications);
    this.stageRunner =
      stageRunner ??
      new LevelUpStageRunnerService(
        prisma,
        stageHelper,
        this.sessionHelper,
        speakingService,
        writingUseCase,
      );
  }

  async getOverview(userId: string): Promise<LevelUpOverviewDto> {
    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      const activeSession = await this.sessionHelper.reconcileActiveSession(
        tx,
        userId,
        now,
      );
      const context = await this.sessionHelper.getUserCefrAndMilestone(
        tx,
        userId,
      );

      const [latestCooldownSession, latestCompleted] = await Promise.all([
        tx.levelUpSession.findFirst({
          where: {
            userId,
            fromCefr: context.currentCefr,
            cooldownUntil: { gt: now },
          },
          orderBy: { completedAt: 'desc' },
          select: {
            triggerType: true,
            cooldownUntil: true,
            cooldownWaived: true,
          },
        }),
        tx.levelUpSession.findFirst({
          where: {
            userId,
            activeUserId: null,
            status: {
              in: [
                LevelUpSessionStatus.PASSED,
                LevelUpSessionStatus.FAILED,
                LevelUpSessionStatus.EXPIRED,
                LevelUpSessionStatus.ABANDONED,
              ],
            },
          },
          orderBy: [{ completedAt: 'desc' }, { startedAt: 'desc' }],
          include: { stages: { orderBy: { skill: 'asc' } } },
        }),
      ]);

      const resolvedActive =
        activeSession &&
        (activeSession.status === LevelUpSessionStatus.IN_PROGRESS ||
          activeSession.status === LevelUpSessionStatus.AWAITING_RETRY)
          ? this.sessionHelper.toSessionDto(activeSession)
          : null;

      const eligibility = evaluateEligibility({
        currentCefr: context.currentCefr,
        isMilestoneReady: context.milestoneProgress?.isReady ?? false,
        hasActiveSession: resolvedActive != null,
        latestCooldownSession,
        now,
      });

      return {
        currentCefr: context.currentCefr,
        currentCefrSource: context.currentCefrSource,
        nextCefr: nextCefrLevel(context.currentCefr),
        targetCefr: context.targetCefr,
        milestoneProgress: context.milestoneProgress,
        eligible: eligibility.eligible,
        reasonCode: eligibility.reasonCode,
        recommendedTriggerType: eligibility.triggerType,
        cooldownUntil: eligibility.cooldownUntil?.toISOString() ?? null,
        cooldownWaived: eligibility.cooldownWaived,
        activeSession: resolvedActive,
        latestCompletedSession: latestCompleted
          ? this.sessionHelper.toSessionDto(latestCompleted)
          : null,
      };
    });
  }

  async startSession(userId: string): Promise<LevelUpSessionDto> {
    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      const existing = await this.sessionHelper.reconcileActiveSession(
        tx,
        userId,
        now,
      );
      if (
        existing &&
        (existing.status === LevelUpSessionStatus.IN_PROGRESS ||
          existing.status === LevelUpSessionStatus.AWAITING_RETRY)
      ) {
        return this.sessionHelper.toSessionDto(existing);
      }

      const context = await this.sessionHelper.getUserCefrAndMilestone(
        tx,
        userId,
      );
      const toCefr = nextCefrLevel(context.currentCefr);
      const latestCooldownSession = await tx.levelUpSession.findFirst({
        where: {
          userId,
          fromCefr: context.currentCefr,
          cooldownUntil: { gt: now },
        },
        orderBy: { completedAt: 'desc' },
        select: {
          triggerType: true,
          cooldownUntil: true,
          cooldownWaived: true,
        },
      });

      const eligibility = evaluateEligibility({
        currentCefr: context.currentCefr,
        isMilestoneReady: context.milestoneProgress?.isReady ?? false,
        hasActiveSession: false,
        latestCooldownSession,
        now,
      });

      if (!eligibility.eligible || !toCefr || !eligibility.triggerType) {
        if (eligibility.reasonCode === 'MAX_LEVEL_REACHED') {
          throw new BadRequestException({
            code: 'LEVEL_UP_MAX_LEVEL_REACHED',
            message: 'Bạn đã đạt trình độ cao nhất C2.',
          });
        }
        throw new ConflictException({
          code: 'LEVEL_UP_COOLDOWN_ACTIVE',
          message: 'Bạn đang trong thời gian chờ trước khi thi nâng bậc lại.',
          cooldownUntil: eligibility.cooldownUntil?.toISOString() ?? null,
        });
      }

      if (eligibility.cooldownWaived) {
        await tx.levelUpSession.updateMany({
          where: {
            userId,
            fromCefr: context.currentCefr,
            cooldownUntil: { gt: now },
          },
          data: { cooldownWaived: true },
        });
      }

      const expiresAt = new Date(
        now.getTime() + SESSION_WINDOW_DAYS * DAY_MS,
      );
      const created = await tx.levelUpSession.create({
        data: {
          userId,
          activeUserId: userId,
          fromCefr: context.currentCefr,
          toCefr,
          triggerType: eligibility.triggerType,
          status: LevelUpSessionStatus.IN_PROGRESS,
          cooldownWaived: eligibility.cooldownWaived,
          startedAt: now,
          expiresAt,
          stages: {
            create: LEVEL_UP_SKILLS.map((skill) => ({
              skill,
              status: LevelUpStageStatus.PENDING,
              attemptsUsed: 0,
              maxAttempts: MAX_STAGE_ATTEMPTS,
              timeLimitSeconds: isMcqSkill(skill)
                ? MCQ_TIME_LIMIT_SECONDS
                : null,
            })),
          },
        },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });

      return this.sessionHelper.toSessionDto(created);
    });
  }

  async getSession(
    userId: string,
    sessionId: string,
  ): Promise<LevelUpSessionDto> {
    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      await this.sessionHelper.reconcileActiveSession(tx, userId, new Date());
      const session = await tx.levelUpSession.findFirst({
        where: { id: sessionId, userId },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      if (!session) {
        throw new NotFoundException({
          code: 'LEVEL_UP_SESSION_NOT_FOUND',
          message: 'Không tìm thấy phiên đánh giá nâng bậc.',
        });
      }
      return this.sessionHelper.toSessionDto(session);
    });
  }

  async abandonSession(
    userId: string,
    sessionId: string,
  ): Promise<LevelUpSessionDto> {
    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      await this.sessionHelper.reconcileActiveSession(tx, userId, now);
      const session = await tx.levelUpSession.findFirst({
        where: { id: sessionId, userId },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      if (!session) {
        throw new NotFoundException({
          code: 'LEVEL_UP_SESSION_NOT_FOUND',
          message: 'Không tìm thấy phiên đánh giá nâng bậc.',
        });
      }
      if (!session.activeUserId) {
        return this.sessionHelper.toSessionDto(session);
      }

      const cooldownUntil = computeCooldownUntil(
        LevelUpSessionStatus.ABANDONED,
        session.stages,
        now,
      );
      const updated = await tx.levelUpSession.update({
        where: { id: session.id },
        data: {
          status: LevelUpSessionStatus.ABANDONED,
          activeUserId: null,
          completedAt: now,
          cooldownUntil,
        },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      return this.sessionHelper.toSessionDto(updated);
    });
  }

  async finalizeSession(
    userId: string,
    sessionId: string,
  ): Promise<LevelUpSessionDto> {
    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      await this.sessionHelper.reconcileActiveSession(tx, userId, now);
      const session = await tx.levelUpSession.findFirst({
        where: { id: sessionId, userId },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      if (!session) {
        throw new NotFoundException({
          code: 'LEVEL_UP_SESSION_NOT_FOUND',
          message: 'Không tìm thấy phiên đánh giá nâng bậc.',
        });
      }
      if (!session.activeUserId) {
        return this.sessionHelper.toSessionDto(session);
      }

      const outcome = evaluateSessionOutcome(session.stages);
      if (!outcome.allStagesCompleted) {
        throw new ConflictException({
          code: 'LEVEL_UP_STAGES_INCOMPLETE',
          message: 'Vui lòng hoàn thành đủ 4 kỹ năng trước khi tổng kết.',
        });
      }

      if (outcome.sessionStatus === LevelUpSessionStatus.PASSED) {
        const updated = await tx.levelUpSession.update({
          where: { id: session.id },
          data: {
            status: LevelUpSessionStatus.PASSED,
            activeUserId: null,
            overallScore: outcome.overallScore,
            cooldownUntil: null,
            completedAt: now,
          },
          include: { stages: { orderBy: { skill: 'asc' } } },
        });
        await this.sessionHelper.applyPromotionInTx(tx, userId, updated, now);
        return this.sessionHelper.toSessionDto(updated);
      }

      const cooldownUntil = computeCooldownUntil(
        LevelUpSessionStatus.FAILED,
        session.stages,
        now,
      );
      const updated = await tx.levelUpSession.update({
        where: { id: session.id },
        data: {
          status: LevelUpSessionStatus.FAILED,
          activeUserId: null,
          overallScore: outcome.overallScore,
          cooldownUntil,
          completedAt: now,
        },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      return this.sessionHelper.toSessionDto(updated);
    });
  }

  async startStage(
    userId: string,
    sessionId: string,
    skill: AssessmentSkill,
    dto: StartLevelUpStageDto = {},
  ): Promise<LevelUpSessionDto> {
    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      await this.sessionHelper.reconcileActiveSession(tx, userId, now);

      const session = await tx.levelUpSession.findFirst({
        where: { id: sessionId, userId },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      if (!session) {
        throw new NotFoundException({
          code: 'LEVEL_UP_SESSION_NOT_FOUND',
          message: 'Không tìm thấy phiên đánh giá nâng bậc.',
        });
      }
      if (!session.activeUserId) {
        throw new ConflictException({
          code: 'LEVEL_UP_SESSION_CLOSED',
          message: 'Phiên đánh giá này đã kết thúc hoặc hết hạn.',
        });
      }

      const stage = session.stages.find((s) => s.skill === skill);
      if (!stage) {
        throw new NotFoundException({
          code: 'LEVEL_UP_STAGE_NOT_FOUND',
          message: 'Không tìm thấy chặng đánh giá.',
        });
      }

      if (stage.status === LevelUpStageStatus.IN_PROGRESS) {
        return this.sessionHelper.toSessionDto(session);
      }
      if (stage.status === LevelUpStageStatus.PASSED) {
        throw new ConflictException({
          code: 'LEVEL_UP_STAGE_ALREADY_PASSED',
          message: 'Chặng này đã đạt yêu cầu.',
        });
      }
      if (stage.status === LevelUpStageStatus.FAILED) {
        if (stage.attemptsUsed >= stage.maxAttempts) {
          throw new ConflictException({
            code: 'LEVEL_UP_NO_RETRIES_LEFT',
            message: 'Bạn đã dùng hết lượt làm lại cho chặng này.',
          });
        }
        if (dto.retry === false) {
          throw new ConflictException({
            code: 'LEVEL_UP_RETRY_REQUIRED',
            message: 'Chặng đã hoàn thành lượt đầu, cần xác nhận làm lại.',
          });
        }
      }

      let statePayload: Prisma.InputJsonValue;
      let expiresAt: Date | null = null;
      let timeLimitSeconds: number | null = null;

      if (isMcqSkill(skill)) {
        const mcqSkill =
          skill === AssessmentSkill.LISTENING
            ? AssessmentSkill.LISTENING
            : AssessmentSkill.READING;
        const bank = await this.stageHelper.loadMcqBank(tx, mcqSkill);
        const prevState = stage.statePayload as McqStageStatePayload | null;
        const initialState = this.stageHelper.createInitialMcqState({
          bank,
          toCefr: session.toCefr,
          excludedIdsHistory: prevState?.usedItemIdsHistory ?? [],
        });
        statePayload = initialState as unknown as Prisma.InputJsonValue;
        timeLimitSeconds = MCQ_TIME_LIMIT_SECONDS;
        expiresAt = new Date(now.getTime() + MCQ_TIME_LIMIT_SECONDS * 1000);
      } else if (skill === AssessmentSkill.SPEAKING) {
        if (!this.speakingService.modeEnabled('TOPIC')) {
          throw new ServiceUnavailableException({
            code: 'LEVEL_UP_SPEAKING_UNAVAILABLE',
            message: 'Hệ thống chấm Speaking AI tạm thời chưa sẵn sàng.',
          });
        }
        const prevState =
          stage.statePayload as SpeakingStageStatePayload | null;
        const prompt = await this.stageHelper.selectSpeakingTopicPrompt(
          tx,
          session.toCefr,
          prevState?.usedPromptIdsHistory ?? [],
        );
        const nextState: SpeakingStageStatePayload = {
          prompt,
          usedPromptIdsHistory: Array.from(
            new Set([
              ...(prevState?.usedPromptIdsHistory ?? []),
              prompt.promptId,
            ]),
          ),
          pendingSubmissionId: null,
          scoredSubmissionIds: prevState?.scoredSubmissionIds ?? [],
        };
        statePayload = nextState as unknown as Prisma.InputJsonValue;
      } else {
        const prevState =
          stage.statePayload as WritingStageStatePayload | null;
        const prompt = await this.stageHelper.selectWritingPrompt(
          tx,
          session.toCefr,
          prevState?.usedItemIdsHistory ?? [],
        );
        const nextState: WritingStageStatePayload = {
          prompt,
          usedItemIdsHistory: Array.from(
            new Set([...(prevState?.usedItemIdsHistory ?? []), prompt.itemId]),
          ),
        };
        statePayload = nextState as unknown as Prisma.InputJsonValue;
      }

      await tx.levelUpStage.update({
        where: { id: stage.id },
        data: {
          status: LevelUpStageStatus.IN_PROGRESS,
          score: null,
          passed: null,
          completedAt: null,
          resultPayload: Prisma.DbNull,
          startedAt: now,
          expiresAt,
          timeLimitSeconds,
          statePayload,
        },
      });

      const refreshed = await tx.levelUpSession.update({
        where: { id: session.id },
        data: { status: LevelUpSessionStatus.IN_PROGRESS },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });
      return this.sessionHelper.toSessionDto(refreshed);
    });
  }

  answerMcq(
    userId: string,
    sessionId: string,
    skill: AssessmentSkill,
    dto: AnswerLevelUpMcqDto,
  ): Promise<{
    session: LevelUpSessionDto;
    lastAnswerCorrect: boolean | null;
    timedOut: boolean;
  }> {
    return this.stageRunner.answerMcq(userId, sessionId, skill, dto);
  }

  timeoutMcqStage(
    userId: string,
    sessionId: string,
    skill: AssessmentSkill,
  ): Promise<LevelUpSessionDto> {
    return this.stageRunner.timeoutMcqStage(userId, sessionId, skill);
  }

  submitSpeakingStage(
    userId: string,
    sessionId: string,
    dto: SubmitLevelUpSpeakingDto,
  ): Promise<{ session: LevelUpSessionDto; processing: boolean }> {
    return this.stageRunner.submitSpeakingStage(
      userId,
      sessionId,
      dto,
      (uid, sid) => this.getSession(uid, sid),
    );
  }

  syncSpeakingStage(
    userId: string,
    sessionId: string,
  ): Promise<{ session: LevelUpSessionDto; processing: boolean }> {
    return this.stageRunner.syncSpeakingStage(userId, sessionId, (uid, sid) =>
      this.getSession(uid, sid),
    );
  }

  submitWritingStage(
    userId: string,
    sessionId: string,
    dto: SubmitLevelUpWritingDto,
  ): Promise<LevelUpSessionDto> {
    return this.stageRunner.submitWritingStage(userId, sessionId, dto);
  }
}
