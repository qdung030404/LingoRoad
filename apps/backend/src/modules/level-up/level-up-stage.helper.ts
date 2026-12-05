import {
  Injectable,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import {
  AssessmentItem,
  AssessmentSkill,
  CefrLevel,
  ItemType,
  ItemUsageScope,
  LevelUpStage,
  LevelUpStageStatus,
  Prisma,
  SpeakingMode,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { InProcessCatFallback } from '../ml/fallbacks/in-process-cat.fallback';
import { MediaStorageService } from '../media/media-storage.service';
import { isValidPlacementItem } from '../placement/services/demo-placement.service';
import {
  LevelUpMcqReviewItem,
  LevelUpPublicMcqQuestion,
  LevelUpPublicSpeakingPrompt,
  LevelUpPublicWritingPrompt,
  LevelUpStageDto,
} from './level-up.dto';
import {
  CEFR_LADDER,
  cefrRank,
  INITIAL_THETA_BY_CEFR,
  isMcqSkill,
  MAX_STAGE_ATTEMPTS,
  MCQ_ITEM_COUNT,
  STAGE_THRESHOLDS,
} from './level-up.policy';

export interface McqAnsweredEntry {
  itemId: string;
  index: number;
  selectedOption: string;
  isCorrect: boolean;
  a: number;
  b: number;
  c: number;
  prompt: string;
  correctOption: string | null;
  explanation: string | null;
}

export interface McqStageStatePayload {
  theta: number;
  totalItems: number;
  currentItem: LevelUpPublicMcqQuestion | null;
  presentedItemIds: string[];
  usedItemIdsHistory: string[];
  answers: McqAnsweredEntry[];
}

export interface SpeakingStageStatePayload {
  prompt: LevelUpPublicSpeakingPrompt;
  usedPromptIdsHistory: string[];
  pendingSubmissionId: string | null;
  scoredSubmissionIds: string[];
}

export interface WritingStageStatePayload {
  prompt: LevelUpPublicWritingPrompt;
  usedItemIdsHistory: string[];
}

@Injectable()
export class LevelUpStageHelper {
  private readonly fallbackCat = new InProcessCatFallback();

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly mediaStorage?: MediaStorageService,
    @Optional() private readonly inProcessCat?: InProcessCatFallback,
  ) {}

  get cat(): InProcessCatFallback {
    return this.inProcessCat ?? this.fallbackCat;
  }

  private async isValidItem(item: AssessmentItem): Promise<boolean> {
    if (!this.mediaStorage) {
      return isValidPlacementItem(item);
    }
    if (!isValidPlacementItem(item, () => true)) return false;
    if (item.skill !== AssessmentSkill.LISTENING || !item.audioUrl) return true;
    return this.mediaStorage.exists(item.audioUrl);
  }

  /**
   * Loads valid standalone MCQ candidates for READING or LISTENING ordered by CEFR relevance
   * to `toCefr`, prioritizing unused items and falling back gracefully (e.g. Listening C1/C2 -> B2).
   */
  async loadMcqBank(
    db: Prisma.TransactionClient | PrismaService,
    skill: typeof AssessmentSkill.READING | typeof AssessmentSkill.LISTENING,
  ): Promise<AssessmentItem[]> {
    const rawItems = await db.assessmentItem.findMany({
      where: {
        skill,
        groupId: null,
        type: ItemType.MULTIPLE_CHOICE,
        usageScope: {
          in: [
            ItemUsageScope.PLACEMENT,
            ItemUsageScope.MOCK_EXAM,
            ItemUsageScope.ALL,
          ],
        },
      },
      orderBy: [{ irtB: 'asc' }, { externalId: 'asc' }],
    });

    const checked = await Promise.all(
      rawItems.map(async (item) => ((await this.isValidItem(item)) ? item : null)),
    );
    const valid = checked.filter((item): item is AssessmentItem => item !== null);
    if (valid.length === 0) {
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_BANK_UNAVAILABLE',
        message: `Ngân hàng câu hỏi ${skill} hiện chưa sẵn sàng.`,
      });
    }
    return valid;
  }

  /** Selects the next adaptive CAT question for READING or LISTENING without repeating items. */
  selectNextMcqItem(input: {
    bank: readonly AssessmentItem[];
    toCefr: CefrLevel;
    theta: number;
    excludedIds: ReadonlySet<string>;
    history: ReadonlyArray<{ a: number; b: number; c: number; correct: boolean }>;
  }): AssessmentItem | null {
    const targetRank = cefrRank(input.toCefr);
    const nearbyLevels = new Set<CefrLevel>(
      CEFR_LADDER.filter((_, idx) => Math.abs(idx - targetRank) <= 1),
    );
    const unused = input.bank.filter((item) => !input.excludedIds.has(item.id));
    if (unused.length === 0) return null;

    const nearbyPool = unused.filter((item) => nearbyLevels.has(item.cefrLevel));
    let pool = nearbyPool.length > 0 ? nearbyPool : unused;

    // For C1/C2 Listening where bank tops out at B2, prioritize hardest items first.
    if (
      targetRank >= cefrRank(CefrLevel.C1) &&
      !unused.some((item) => cefrRank(item.cefrLevel) >= targetRank)
    ) {
      const sortedHardest = [...unused].sort((a, b) => b.irtB - a.irtB);
      pool = sortedHardest.slice(0, Math.max(4, MCQ_ITEM_COUNT));
    }

    const candidates = pool.map((item) => ({
      item_id: item.id,
      a: item.irtA,
      b: item.irtB,
      c: item.irtC,
    }));

    const selectedId =
      this.cat.selectNext(input.theta, candidates) ?? pool[0]?.id;
    return pool.find((item) => item.id === selectedId) ?? pool[0] ?? null;
  }

  createInitialMcqState(input: {
    bank: readonly AssessmentItem[];
    toCefr: CefrLevel;
    excludedIdsHistory: readonly string[];
  }): McqStageStatePayload {
    const initialTheta = INITIAL_THETA_BY_CEFR[input.toCefr] ?? 0;
    const totalItems = Math.min(MCQ_ITEM_COUNT, input.bank.length);
    const excluded = new Set<string>(input.excludedIdsHistory);
    let firstItem = this.selectNextMcqItem({
      bank: input.bank,
      toCefr: input.toCefr,
      theta: initialTheta,
      excludedIds: excluded,
      history: [],
    });
    if (!firstItem) {
      firstItem = this.selectNextMcqItem({
        bank: input.bank,
        toCefr: input.toCefr,
        theta: initialTheta,
        excludedIds: new Set<string>(),
        history: [],
      });
    }
    if (!firstItem) {
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_BANK_UNAVAILABLE',
        message: 'Không tìm thấy câu hỏi phù hợp để bắt đầu chặng.',
      });
    }

    const presented = [firstItem.id];
    const usedHistory = Array.from(
      new Set([...input.excludedIdsHistory, firstItem.id]),
    );

    return {
      theta: initialTheta,
      totalItems,
      currentItem: this.toPublicMcqQuestion(firstItem, 0, totalItems),
      presentedItemIds: presented,
      usedItemIdsHistory: usedHistory,
      answers: [],
    };
  }

  toPublicMcqQuestion(
    item: AssessmentItem,
    index: number,
    totalItems: number,
  ): LevelUpPublicMcqQuestion {
    return {
      id: item.id,
      index,
      totalItems,
      skill: item.skill ?? AssessmentSkill.READING,
      type: item.type,
      prompt: item.prompt,
      passage: item.passage ?? null,
      options: Array.isArray(item.options)
        ? (item.options.filter((o): o is string => typeof o === 'string'))
        : [],
      mediaUrl: item.audioUrl ?? null,
    };
  }

  async selectSpeakingTopicPrompt(
    db: Prisma.TransactionClient | PrismaService,
    toCefr: CefrLevel,
    excludedPromptIds: readonly string[],
  ): Promise<LevelUpPublicSpeakingPrompt> {
    const targetDifficulty =
      toCefr === CefrLevel.A2
        ? 1
        : toCefr === CefrLevel.B1 || toCefr === CefrLevel.B2
          ? 2
          : 3;

    const prompts = await db.speakingPrompt.findMany({
      where: { mode: SpeakingMode.TOPIC, published: true },
      orderBy: [{ sortOrder: 'asc' }, { id: 'asc' }],
    });
    if (prompts.length === 0) {
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_SPEAKING_UNAVAILABLE',
        message: 'Chưa có đề Speaking TOPIC khả dụng trong hệ thống.',
      });
    }

    const excluded = new Set(excludedPromptIds);
    const unused = prompts.filter((p) => !excluded.has(p.id));
    const pool = unused.length > 0 ? unused : prompts;
    const exactMatch = pool.filter((p) => p.difficulty === targetDifficulty);
    const chosen = exactMatch[0] ?? pool[0];

    const hints = Array.isArray(chosen.hints)
      ? chosen.hints.filter((h): h is string => typeof h === 'string')
      : [];

    return {
      promptId: chosen.id,
      code: chosen.code,
      title: chosen.title || chosen.text,
      text: chosen.text,
      hints,
      maxDurationSeconds: chosen.maxDurationSeconds ?? 60,
    };
  }

  async selectWritingPrompt(
    db: Prisma.TransactionClient | PrismaService,
    toCefr: CefrLevel,
    excludedItemIds: readonly string[],
  ): Promise<LevelUpPublicWritingPrompt> {
    const allItems = await db.assessmentItem.findMany({
      where: {
        skill: AssessmentSkill.WRITING,
        type: ItemType.ESSAY,
      },
      orderBy: [{ externalId: 'asc' }, { id: 'asc' }],
    });
    if (allItems.length === 0) {
      throw new ServiceUnavailableException({
        code: 'LEVEL_UP_WRITING_UNAVAILABLE',
        message: 'Chưa có đề Writing khả dụng trong hệ thống.',
      });
    }

    const excluded = new Set(excludedItemIds);
    const targetRank = cefrRank(toCefr);
    const atTarget = allItems.filter(
      (item) => item.cefrLevel === toCefr && !excluded.has(item.id),
    );
    const nearby = allItems.filter(
      (item) =>
        !excluded.has(item.id) &&
        Math.abs(cefrRank(item.cefrLevel) - targetRank) <= 1,
    );
    const unusedAny = allItems.filter((item) => !excluded.has(item.id));
    const targetAll = allItems.filter((item) => item.cefrLevel === toCefr);

    const chosen =
      atTarget[0] ?? targetAll[0] ?? nearby[0] ?? unusedAny[0] ?? allItems[0];

    const rubric =
      chosen.rubricCriteria &&
      typeof chosen.rubricCriteria === 'object' &&
      !Array.isArray(chosen.rubricCriteria)
        ? (chosen.rubricCriteria as Record<string, unknown>)
        : {};

    const title =
      typeof rubric.title === 'string' && rubric.title.trim().length > 0
        ? rubric.title
        : `Bài viết bậc ${toCefr}`;
    const targetGrammars = Array.isArray(rubric.targetGrammars)
      ? rubric.targetGrammars.filter((g): g is string => typeof g === 'string')
      : [];
    const wordCountObj =
      rubric.wordCount &&
      typeof rubric.wordCount === 'object' &&
      !Array.isArray(rubric.wordCount)
        ? (rubric.wordCount as { min?: unknown; max?: unknown })
        : {};
    const wordCountMin =
      typeof wordCountObj.min === 'number' && Number.isFinite(wordCountObj.min)
        ? Math.max(30, wordCountObj.min)
        : 50;
    const wordCountMax =
      typeof wordCountObj.max === 'number' && Number.isFinite(wordCountObj.max)
        ? Math.max(wordCountMin + 20, wordCountObj.max)
        : 220;

    return {
      itemId: chosen.id,
      title,
      prompt: chosen.prompt,
      targetGrammars,
      wordCountMin,
      wordCountMax,
    };
  }

  buildMcqReviewItems(state: McqStageStatePayload): LevelUpMcqReviewItem[] {
    return state.answers.map((ans) => ({
      itemId: ans.itemId,
      index: ans.index,
      prompt: ans.prompt,
      selectedOption: ans.selectedOption,
      correctOption: ans.correctOption,
      isCorrect: ans.isCorrect,
      explanation: ans.explanation,
    }));
  }

  toStageDto(stage: LevelUpStage): LevelUpStageDto {
    const threshold = STAGE_THRESHOLDS[stage.skill];
    const isCompleted =
      stage.status === LevelUpStageStatus.PASSED ||
      stage.status === LevelUpStageStatus.FAILED;
    const canRetry =
      stage.status === LevelUpStageStatus.FAILED &&
      stage.attemptsUsed < stage.maxAttempts;

    let currentQuestion: LevelUpPublicMcqQuestion | null = null;
    let answeredCount: number | null = null;
    let totalQuestions: number | null = null;
    let speakingPrompt: LevelUpPublicSpeakingPrompt | null = null;
    let speakingProcessing = false;
    let writingPrompt: LevelUpPublicWritingPrompt | null = null;

    if (stage.status === LevelUpStageStatus.IN_PROGRESS && stage.statePayload) {
      if (isMcqSkill(stage.skill)) {
        const state = stage.statePayload as unknown as McqStageStatePayload;
        currentQuestion = state.currentItem ?? null;
        answeredCount = Array.isArray(state.answers) ? state.answers.length : 0;
        totalQuestions = state.totalItems ?? MCQ_ITEM_COUNT;
      } else if (stage.skill === AssessmentSkill.SPEAKING) {
        const state = stage.statePayload as unknown as SpeakingStageStatePayload;
        speakingPrompt = state.prompt ?? null;
        speakingProcessing = Boolean(state.pendingSubmissionId);
      } else if (stage.skill === AssessmentSkill.WRITING) {
        const state = stage.statePayload as unknown as WritingStageStatePayload;
        writingPrompt = state.prompt ?? null;
      }
    }

    const resultSummary =
      isCompleted &&
      stage.resultPayload &&
      typeof stage.resultPayload === 'object' &&
      !Array.isArray(stage.resultPayload)
        ? (stage.resultPayload as Record<string, unknown>)
        : null;

    return {
      id: stage.id,
      skill: stage.skill,
      status: stage.status,
      attemptsUsed: stage.attemptsUsed,
      maxAttempts: stage.maxAttempts || MAX_STAGE_ATTEMPTS,
      canRetry,
      score: stage.score ?? null,
      passed: stage.passed ?? null,
      passThreshold: threshold.pass,
      floorThreshold: threshold.floor,
      timeLimitSeconds: stage.timeLimitSeconds ?? null,
      startedAt: stage.startedAt?.toISOString() ?? null,
      expiresAt: stage.expiresAt?.toISOString() ?? null,
      completedAt: stage.completedAt?.toISOString() ?? null,
      currentQuestion,
      answeredCount,
      totalQuestions,
      speakingPrompt,
      speakingProcessing,
      writingPrompt,
      resultSummary,
    };
  }
}
