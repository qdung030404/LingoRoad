import {
  BadRequestException,
  ConflictException,
  HttpException,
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
import { SpeakingService } from '../speaking/speaking.service';
import {
  AnswerLevelUpMcqDto,
  LevelUpSessionDto,
  SubmitLevelUpSpeakingDto,
  SubmitLevelUpWritingDto,
} from './level-up.dto';
import {
  countWords,
  scoreSpeakingStage,
  scoreWritingStage,
  WRITING_MAX_WORD_COUNT,
  WRITING_MIN_WORD_COUNT,
} from './level-up.policy';
import { LevelUpMcqRunnerService } from './level-up-mcq-runner.service';
import { LevelUpSessionHelper } from './level-up-session.helper';
import {
  LevelUpStageHelper,
  SpeakingStageStatePayload,
  WritingStageStatePayload,
} from './level-up-stage.helper';

@Injectable()
export class LevelUpStageRunnerService {
  private readonly mcqRunner: LevelUpMcqRunnerService;

  constructor(
    private readonly prisma: PrismaService,
    private readonly stageHelper: LevelUpStageHelper,
    private readonly sessionHelper: LevelUpSessionHelper,
    private readonly speakingService: SpeakingService,
    private readonly writingUseCase: EvaluateCefrWritingUseCase,
    @Optional() mcqRunner?: LevelUpMcqRunnerService,
  ) {
    this.mcqRunner =
      mcqRunner ??
      new LevelUpMcqRunnerService(prisma, stageHelper, sessionHelper);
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
    return this.mcqRunner.answerMcq(userId, sessionId, skill, dto);
  }

  timeoutMcqStage(
    userId: string,
    sessionId: string,
    skill: AssessmentSkill,
  ): Promise<LevelUpSessionDto> {
    return this.mcqRunner.timeoutMcqStage(userId, sessionId, skill);
  }

  async submitSpeakingStage(
    userId: string,
    sessionId: string,
    dto: SubmitLevelUpSpeakingDto,
    loadSession: (userId: string, sessionId: string) => Promise<LevelUpSessionDto>,
  ): Promise<{ session: LevelUpSessionDto; processing: boolean }> {
    return this.scoreOrSyncSpeaking(
      userId,
      sessionId,
      dto.submissionId,
      loadSession,
    );
  }

  async syncSpeakingStage(
    userId: string,
    sessionId: string,
    loadSession: (userId: string, sessionId: string) => Promise<LevelUpSessionDto>,
  ): Promise<{ session: LevelUpSessionDto; processing: boolean }> {
    return this.scoreOrSyncSpeaking(userId, sessionId, null, loadSession);
  }

  private async updateSpeakingPendingSubmissionInTx(
    userId: string,
    sessionId: string,
    pendingSubmissionId: string | null,
  ): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const active = await tx.levelUpSession.findFirst({
        where: { id: sessionId, userId, activeUserId: userId },
        include: { stages: true },
      });
      if (!active) return;
      const stage = active.stages.find(
        (s) => s.skill === AssessmentSkill.SPEAKING,
      );
      if (!stage || stage.status !== LevelUpStageStatus.IN_PROGRESS) return;
      const freshState =
        stage.statePayload as unknown as SpeakingStageStatePayload | null;
      if (!freshState?.prompt) return;
      await tx.levelUpStage.update({
        where: { id: stage.id },
        data: {
          statePayload: {
            ...freshState,
            pendingSubmissionId,
          } as unknown as Prisma.InputJsonValue,
        },
      });
    });
  }

  private async scoreOrSyncSpeaking(
    userId: string,
    sessionId: string,
    requestedSubmissionId: string | null,
    loadSession: (userId: string, sessionId: string) => Promise<LevelUpSessionDto>,
  ): Promise<{ session: LevelUpSessionDto; processing: boolean }> {
    const preSession = await this.prisma.levelUpSession.findFirst({
      where: { id: sessionId, userId },
      include: { stages: true },
    });
    if (!preSession) {
      throw new NotFoundException({
        code: 'LEVEL_UP_SESSION_NOT_FOUND',
        message: 'Không tìm thấy phiên đánh giá nâng bậc.',
      });
    }
    if (!preSession.activeUserId || preSession.expiresAt.getTime() <= Date.now()) {
      return {
        session: await loadSession(userId, sessionId),
        processing: false,
      };
    }

    const preStage = preSession.stages.find(
      (s) => s.skill === AssessmentSkill.SPEAKING,
    );
    if (!preStage) {
      throw new NotFoundException({
        code: 'LEVEL_UP_STAGE_NOT_FOUND',
        message: 'Không tìm thấy chặng Speaking.',
      });
    }
    if (preStage.status !== LevelUpStageStatus.IN_PROGRESS) {
      return {
        session: await loadSession(userId, sessionId),
        processing: false,
      };
    }

    const preState =
      preStage.statePayload as unknown as SpeakingStageStatePayload | null;
    if (!preState?.prompt?.promptId) {
      throw new ConflictException({
        code: 'LEVEL_UP_STAGE_NOT_ACTIVE',
        message: 'Chặng Speaking chưa có đề thi hợp lệ. Vui lòng mở lại chặng.',
      });
    }
    const submissionId = requestedSubmissionId ?? preState.pendingSubmissionId;
    if (!submissionId) {
      return {
        session: await loadSession(userId, sessionId),
        processing: false,
      };
    }

    const submission = await this.speakingService.detail(userId, submissionId);
    if (submission.promptId !== preState.prompt.promptId) {
      throw new ConflictException({
        code: 'LEVEL_UP_SPEAKING_PROMPT_MISMATCH',
        message: 'Bài nói không khớp với chủ đề được giao cho chặng này.',
      });
    }
    if (
      preStage.startedAt &&
      submission.createdAt.getTime() < preStage.startedAt.getTime() - 5000
    ) {
      throw new ConflictException({
        code: 'LEVEL_UP_SPEAKING_STALE_SUBMISSION',
        message: 'Vui lòng ghi âm lượt mới cho chặng hiện tại.',
      });
    }
    if (preState.scoredSubmissionIds?.includes(submission.id)) {
      throw new ConflictException({
        code: 'LEVEL_UP_SPEAKING_ALREADY_SCORED',
        message: 'Bản thu này đã được chấm cho lượt trước.',
      });
    }

    if (submission.status === 'FAILED' || submission.status === 'UNKNOWN') {
      await this.updateSpeakingPendingSubmissionInTx(userId, sessionId, null);
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_SPEAKING_AI_UNAVAILABLE',
        message:
          'Hệ thống AI chấm nói đang bận. Lượt thi của bạn vẫn được giữ nguyên, hãy thử ghi âm lại.',
      });
    }

    const result = (submission.result ?? {}) as Record<string, unknown>;
    const contentObj =
      result.content &&
      typeof result.content === 'object' &&
      !Array.isArray(result.content)
        ? (result.content as Record<string, unknown>)
        : null;
    const contentStatus =
      typeof contentObj?.status === 'string' ? contentObj.status : null;

    if (submission.status === 'PROCESSING' || contentStatus === 'processing') {
      await this.updateSpeakingPendingSubmissionInTx(
        userId,
        sessionId,
        submission.id,
      );
      return {
        session: await loadSession(userId, sessionId),
        processing: true,
      };
    }

    if (submission.status === 'CREATED') {
      throw new ConflictException({
        code: 'LEVEL_UP_SPEAKING_NOT_UPLOADED',
        message:
          'Bản thu âm chưa được tải lên. Vui lòng hoàn tất ghi âm trước khi nộp.',
      });
    }

    const acousticOverall =
      typeof result.overall === 'number' && Number.isFinite(result.overall)
        ? result.overall
        : null;
    if (acousticOverall === null) {
      await this.updateSpeakingPendingSubmissionInTx(userId, sessionId, null);
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_SPEAKING_AI_UNAVAILABLE',
        message: 'Không đọc được điểm Speaking từ dịch vụ AI. Vui lòng thử lại.',
      });
    }

    const contentOverall =
      typeof contentObj?.overall === 'number' ? contentObj.overall : null;
    const outcome = scoreSpeakingStage(
      acousticOverall,
      contentOverall,
      contentStatus,
    );

    const session = await this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      const active = await this.sessionHelper.reconcileActiveSession(
        tx,
        userId,
        now,
      );
      if (!active || active.id !== sessionId) {
        const existing = await tx.levelUpSession.findFirst({
          where: { id: sessionId, userId },
          include: { stages: { orderBy: { skill: 'asc' } } },
        });
        if (
          existing &&
          (existing.status === LevelUpSessionStatus.PASSED ||
            existing.status === LevelUpSessionStatus.FAILED)
        ) {
          return existing;
        }
        throw new ConflictException({
          code: 'LEVEL_UP_SESSION_EXPIRED',
          message: 'Phiên đánh giá đã hết hạn.',
        });
      }
      const stage = active.stages.find(
        (s) => s.skill === AssessmentSkill.SPEAKING,
      );
      if (!stage || stage.status !== LevelUpStageStatus.IN_PROGRESS) {
        return active;
      }

      const freshState =
        (stage.statePayload as unknown as SpeakingStageStatePayload | null) ??
        preState;
      if (
        stage.attemptsUsed !== preStage.attemptsUsed ||
        freshState.prompt?.promptId !== submission.promptId ||
        (stage.startedAt != null &&
          submission.createdAt.getTime() < stage.startedAt.getTime() - 5000)
      ) {
        return active;
      }
      if (freshState.scoredSubmissionIds?.includes(submission.id)) {
        return active;
      }

      const finalizedStage = await tx.levelUpStage.update({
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
            ...freshState,
            pendingSubmissionId: null,
            scoredSubmissionIds: [
              ...(freshState.scoredSubmissionIds ?? []),
              submission.id,
            ],
          } as unknown as Prisma.InputJsonValue,
          resultPayload: {
            submissionId: submission.id,
            acousticOverall,
            contentOverall,
            contentStatus,
            transcript:
              typeof result.transcript === 'string' ? result.transcript : null,
            belowFloor: outcome.belowFloor,
            pronunciation:
              typeof result.pronunciation === 'number'
                ? result.pronunciation
                : null,
            fluency:
              typeof result.fluency === 'number' ? result.fluency : null,
            prosody:
              typeof result.prosody === 'number' ? result.prosody : null,
            content: contentObj,
          } as unknown as Prisma.InputJsonValue,
        },
      });

      const updatedStages = active.stages.map((s) =>
        s.id === finalizedStage.id ? finalizedStage : s,
      );
      return this.sessionHelper.reconcileSessionStatusInTx(
        tx,
        userId,
        active,
        updatedStages,
        now,
      );
    });

    return { session: this.sessionHelper.toSessionDto(session), processing: false };
  }

  async submitWritingStage(
    userId: string,
    sessionId: string,
    dto: SubmitLevelUpWritingDto,
  ): Promise<LevelUpSessionDto> {
    const wordCount = countWords(dto.essay);
    if (wordCount < WRITING_MIN_WORD_COUNT) {
      throw new BadRequestException({
        code: 'LEVEL_UP_WRITING_TOO_SHORT',
        message: `Bài viết hiện có ${wordCount} từ, cần tối thiểu ${WRITING_MIN_WORD_COUNT} từ để đánh giá nâng bậc.`,
      });
    }
    if (wordCount > WRITING_MAX_WORD_COUNT) {
      throw new BadRequestException({
        code: 'LEVEL_UP_WRITING_TOO_LONG',
        message: `Bài viết hiện có ${wordCount} từ, vượt quá giới hạn tối đa ${WRITING_MAX_WORD_COUNT} từ.`,
      });
    }

    const preSession = await this.prisma.levelUpSession.findFirst({
      where: { id: sessionId, userId },
      include: { stages: true },
    });
    if (!preSession) {
      throw new NotFoundException({
        code: 'LEVEL_UP_SESSION_NOT_FOUND',
        message: 'Không tìm thấy phiên đánh giá nâng bậc.',
      });
    }
    if (!preSession.activeUserId || preSession.expiresAt.getTime() <= Date.now()) {
      throw new ConflictException({
        code: 'LEVEL_UP_SESSION_CLOSED',
        message: 'Phiên đánh giá này đã kết thúc hoặc hết hạn.',
      });
    }

    const preStage = preSession.stages.find(
      (s) => s.skill === AssessmentSkill.WRITING,
    );
    if (!preStage || preStage.status !== LevelUpStageStatus.IN_PROGRESS) {
      throw new ConflictException({
        code: 'LEVEL_UP_STAGE_NOT_ACTIVE',
        message: 'Chặng Writing chưa được mở hoặc đã hoàn thành.',
      });
    }

    const preState =
      preStage.statePayload as unknown as WritingStageStatePayload | null;
    if (!preState?.prompt?.itemId) {
      throw new ConflictException({
        code: 'LEVEL_UP_STAGE_NOT_ACTIVE',
        message: 'Chặng Writing chưa có đề thi hợp lệ. Vui lòng mở lại chặng.',
      });
    }

    let evalResult: Awaited<ReturnType<EvaluateCefrWritingUseCase['execute']>>;
    try {
      evalResult = await this.writingUseCase.execute({
        itemId: preState.prompt.itemId,
        essay: dto.essay,
        targetCefr: preSession.toCefr,
      });
    } catch (error: unknown) {
      if (error instanceof HttpException && error.getStatus() < 500) {
        throw error;
      }
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_WRITING_AI_UNAVAILABLE',
        message:
          'Hệ thống AI chấm Writing tạm thời quá tải. Lượt thi của bạn vẫn được giữ nguyên, vui lòng thử nộp lại sau.',
      });
    }

    const outcome = scoreWritingStage(
      evalResult.levelEvaluation.status,
      evalResult.grammarChecklist,
    );

    return this.prisma.$transaction(async (tx) => {
      await this.sessionHelper.lockUser(tx, userId);
      const now = new Date();
      const active = await this.sessionHelper.reconcileActiveSession(
        tx,
        userId,
        now,
      );
      if (!active || active.id !== sessionId) {
        const existing = await tx.levelUpSession.findFirst({
          where: { id: sessionId, userId },
          include: { stages: { orderBy: { skill: 'asc' } } },
        });
        if (
          existing &&
          (existing.status === LevelUpSessionStatus.PASSED ||
            existing.status === LevelUpSessionStatus.FAILED)
        ) {
          return this.sessionHelper.toSessionDto(existing);
        }
        throw new ConflictException({
          code: 'LEVEL_UP_SESSION_EXPIRED',
          message: 'Phiên đánh giá đã hết hạn.',
        });
      }
      const stage = active.stages.find(
        (s) => s.skill === AssessmentSkill.WRITING,
      );
      if (!stage || stage.status !== LevelUpStageStatus.IN_PROGRESS) {
        return this.sessionHelper.toSessionDto(active);
      }

      const freshState =
        stage.statePayload as unknown as WritingStageStatePayload | null;
      if (
        stage.attemptsUsed !== preStage.attemptsUsed ||
        stage.startedAt?.getTime() !== preStage.startedAt?.getTime() ||
        freshState?.prompt?.itemId !== preState.prompt.itemId
      ) {
        return this.sessionHelper.toSessionDto(active);
      }

      const finalizedStage = await tx.levelUpStage.update({
        where: { id: stage.id },
        data: {
          status: outcome.passed
            ? LevelUpStageStatus.PASSED
            : LevelUpStageStatus.FAILED,
          attemptsUsed: stage.attemptsUsed + 1,
          score: outcome.score,
          passed: outcome.passed,
          completedAt: now,
          resultPayload: {
            wordCount,
            belowFloor: outcome.belowFloor,
            levelEvaluation: evalResult.levelEvaluation,
            grammarChecklist: evalResult.grammarChecklist,
            improvementSteps: evalResult.improvementSteps,
            feedback: evalResult.feedback,
            overallCommentVi: evalResult.overallCommentVi,
          } as unknown as Prisma.InputJsonValue,
        },
      });

      const updatedStages = active.stages.map((s) =>
        s.id === finalizedStage.id ? finalizedStage : s,
      );
      const reconciled = await this.sessionHelper.reconcileSessionStatusInTx(
        tx,
        userId,
        active,
        updatedStages,
        now,
      );
      return this.sessionHelper.toSessionDto(reconciled);
    });
  }
}
