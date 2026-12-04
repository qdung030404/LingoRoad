import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  AssessmentSkill,
  LevelUpStageStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AnswerLevelUpMcqDto, LevelUpSessionDto } from './level-up.dto';
import { isMcqSkill } from './level-up.policy';
import { LevelUpSessionHelper } from './level-up-session.helper';
import {
  LevelUpStageHelper,
  McqStageStatePayload,
} from './level-up-stage.helper';

@Injectable()
export class LevelUpMcqRunnerService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly stageHelper: LevelUpStageHelper,
    private readonly sessionHelper: LevelUpSessionHelper,
  ) {}

  async answerMcq(
    userId: string,
    sessionId: string,
    skill: AssessmentSkill,
    dto: AnswerLevelUpMcqDto,
  ): Promise<{
    session: LevelUpSessionDto;
    lastAnswerCorrect: boolean | null;
    timedOut: boolean;
  }> {
    if (!isMcqSkill(skill)) {
      throw new BadRequestException({
        code: 'LEVEL_UP_INVALID_SKILL',
        message:
          'Chỉ chặng Reading hoặc Listening mới nhận câu trả lời trắc nghiệm.',
      });
    }

    const preSession = await this.prisma.levelUpSession.findFirst({
      where: { id: sessionId, userId },
      select: { id: true, activeUserId: true },
    });
    if (!preSession) {
      throw new NotFoundException({
        code: 'LEVEL_UP_SESSION_NOT_FOUND',
        message: 'Không tìm thấy phiên đánh giá nâng bậc.',
      });
    }
    if (!preSession.activeUserId) {
      throw new ConflictException({
        code: 'LEVEL_UP_SESSION_CLOSED',
        message: 'Phiên đánh giá này đã kết thúc hoặc hết hạn.',
      });
    }

    const mcqSkill =
      skill === AssessmentSkill.LISTENING
        ? AssessmentSkill.LISTENING
        : AssessmentSkill.READING;
    const preloadedBank = await this.stageHelper.loadMcqBank(
      this.prisma,
      mcqSkill,
    );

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

      if (stage.status !== LevelUpStageStatus.IN_PROGRESS) {
        const resultPayload = stage.resultPayload as { timedOut?: boolean } | null;
        if (resultPayload?.timedOut) {
          return {
            session: this.sessionHelper.toSessionDto(session),
            lastAnswerCorrect: null,
            timedOut: true,
          };
        }
        throw new ConflictException({
          code: 'LEVEL_UP_STAGE_NOT_ACTIVE',
          message: 'Chặng không ở trạng thái đang làm bài.',
        });
      }

      const state = stage.statePayload as unknown as McqStageStatePayload;
      if (!state?.currentItem || state.currentItem.id !== dto.itemId) {
        throw new ConflictException({
          code: 'LEVEL_UP_ITEM_STALE',
          message: 'Câu hỏi hiện tại đã thay đổi. Vui lòng đồng bộ lại.',
        });
      }

      const item = await tx.assessmentItem.findUnique({
        where: { id: dto.itemId },
      });
      if (!item) {
        throw new NotFoundException({
          code: 'LEVEL_UP_ITEM_NOT_FOUND',
          message: 'Không tìm thấy câu hỏi.',
        });
      }

      const isCorrect =
        item.correctOption != null &&
        item.correctOption.trim() === dto.selectedOption.trim();

      const updatedAnswers = [
        ...state.answers,
        {
          itemId: item.id,
          index: state.currentItem.index,
          selectedOption: dto.selectedOption,
          isCorrect,
          a: item.irtA,
          b: item.irtB,
          c: item.irtC,
          prompt: item.prompt,
          correctOption: item.correctOption ?? null,
          explanation: item.explanation ?? null,
        },
      ];

      const { theta } = this.stageHelper.cat.estimateEap(
        updatedAnswers.map((a) => ({
          a: a.a,
          b: a.b,
          c: a.c,
          correct: a.isCorrect,
        })),
      );

      if (updatedAnswers.length >= state.totalItems) {
        const finalizedStage = await this.sessionHelper.finalizeMcqStageInTx(
          tx,
          stage,
          { ...state, theta, currentItem: null, answers: updatedAnswers },
          now,
          false,
        );
        const updatedStages = session.stages.map((s) =>
          s.id === finalizedStage.id ? finalizedStage : s,
        );
        const reconciled = await this.sessionHelper.reconcileSessionStatusInTx(
          tx,
          userId,
          session,
          updatedStages,
          now,
        );
        return {
          session: this.sessionHelper.toSessionDto(reconciled),
          lastAnswerCorrect: isCorrect,
          timedOut: false,
        };
      }

      const excluded = new Set<string>(state.usedItemIdsHistory);
      const history = updatedAnswers.map((a) => ({
        a: a.a,
        b: a.b,
        c: a.c,
        correct: a.isCorrect,
      }));
      let nextItem = this.stageHelper.selectNextMcqItem({
        bank: preloadedBank,
        toCefr: session.toCefr,
        theta,
        excludedIds: excluded,
        history,
      });
      if (!nextItem) {
        const currentSessionExcluded = new Set<string>(state.presentedItemIds);
        nextItem = this.stageHelper.selectNextMcqItem({
          bank: preloadedBank,
          toCefr: session.toCefr,
          theta,
          excludedIds: currentSessionExcluded,
          history,
        });
      }

      if (!nextItem) {
        const finalizedStage = await this.sessionHelper.finalizeMcqStageInTx(
          tx,
          stage,
          {
            ...state,
            theta,
            totalItems: updatedAnswers.length,
            currentItem: null,
            answers: updatedAnswers,
          },
          now,
          false,
        );
        const updatedStages = session.stages.map((s) =>
          s.id === finalizedStage.id ? finalizedStage : s,
        );
        const reconciled = await this.sessionHelper.reconcileSessionStatusInTx(
          tx,
          userId,
          session,
          updatedStages,
          now,
        );
        return {
          session: this.sessionHelper.toSessionDto(reconciled),
          lastAnswerCorrect: isCorrect,
          timedOut: false,
        };
      }

      const nextState: McqStageStatePayload = {
        theta,
        totalItems: state.totalItems,
        currentItem: this.stageHelper.toPublicMcqQuestion(
          nextItem,
          updatedAnswers.length,
          state.totalItems,
        ),
        presentedItemIds: [...state.presentedItemIds, nextItem.id],
        usedItemIdsHistory: Array.from(
          new Set([...state.usedItemIdsHistory, nextItem.id]),
        ),
        answers: updatedAnswers,
      };

      await tx.levelUpStage.update({
        where: { id: stage.id },
        data: { statePayload: nextState as unknown as Prisma.InputJsonValue },
      });

      const refreshed = await tx.levelUpSession.findFirstOrThrow({
        where: { id: session.id },
        include: { stages: { orderBy: { skill: 'asc' } } },
      });

      return {
        session: this.sessionHelper.toSessionDto(refreshed),
        lastAnswerCorrect: isCorrect,
        timedOut: false,
      };
    });
  }

  async timeoutMcqStage(
    userId: string,
    sessionId: string,
    skill: AssessmentSkill,
  ): Promise<LevelUpSessionDto> {
    if (!isMcqSkill(skill)) {
      throw new BadRequestException({
        code: 'LEVEL_UP_INVALID_SKILL',
        message: 'Chỉ chặng Reading hoặc Listening mới có bộ đếm thời gian.',
      });
    }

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
      if (stage.status !== LevelUpStageStatus.IN_PROGRESS) {
        return this.sessionHelper.toSessionDto(session);
      }

      if (stage.expiresAt && now.getTime() < stage.expiresAt.getTime() - 5000) {
        throw new ConflictException({
          code: 'LEVEL_UP_TIME_REMAINING',
          message: 'Chưa hết thời gian làm bài trên máy chủ.',
        });
      }

      const finalizedStage = await this.sessionHelper.finalizeMcqStageInTx(
        tx,
        stage,
        stage.statePayload as unknown as McqStageStatePayload,
        now,
        true,
      );
      const updatedStages = session.stages.map((s) =>
        s.id === finalizedStage.id ? finalizedStage : s,
      );
      const reconciled = await this.sessionHelper.reconcileSessionStatusInTx(
        tx,
        userId,
        session,
        updatedStages,
        now,
      );
      return this.sessionHelper.toSessionDto(reconciled);
    });
  }
}
