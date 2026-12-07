import { StringDecoder } from 'node:string_decoder';
import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import { MlClientService } from '../ml/ml-client.service';
import {
  TutorChatRequest,
  TutorChatResponse,
  TutorQuickAction,
  TutorUserContext,
} from '../ml/interfaces/ml-client.interface';
import { PlanningService } from '../planning/planning.service';
import { PrismaService } from '../prisma/prisma.service';
import { ReadAloudResult } from '../speaking/speaking.dto';
import { learningDate } from '../planning/planning.helpers';
import { AiTutorContextService } from './ai-tutor-context.service';
import {
  AiTutorStorageService,
  DAILY_QUOTA_LIMIT,
  StoredTutorBookmarkDto,
  StoredTutorSessionDto,
  WeeklyDigestPayload,
} from './ai-tutor-storage.service';
import {
  SyncTutorSessionsDto,
  TutorChatDto,
  UpsertTutorBookmarkDto,
} from './ai-tutor.dto';

export interface TutorSuggestionItem {
  id: string;
  label: string;
  prompt: string;
  quickAction: TutorQuickAction;
}

export interface TutorSuggestionsResponse {
  currentCefr: string;
  remainingDailyQuota: number;
  dailyLimit: number;
  suggestions: TutorSuggestionItem[];
}

export interface TutorStreamCallbacks {
  onDelta: (delta: string) => void;
  onFinal: (
    payload: TutorChatResponse & { remainingDailyQuota: number },
  ) => void;
}

@Injectable()
export class AiTutorService {
  private readonly logger = new Logger(AiTutorService.name);
  private readonly storage: AiTutorStorageService;

  constructor(
    private readonly contextService: AiTutorContextService,
    private readonly mlClient: MlClientService,
    @Optional() storageService?: AiTutorStorageService,
    @Optional() private readonly planning?: PlanningService,
    @Optional() private readonly prisma?: PrismaService,
  ) {
    this.storage =
      storageService ??
      new AiTutorStorageService((prisma ?? {}) as PrismaService);
  }

  async getSuggestions(userId: string): Promise<TutorSuggestionsResponse> {
    const today = learningDate(new Date());
    const [context, remaining] = await Promise.all([
      this.contextService.buildUserContext(userId),
      this.storage.getRemainingQuota(userId, today),
    ]);

    const yesterdayLabel =
      context.yesterday_lessons.length > 0
        ? `Ôn bài hôm qua: ${context.yesterday_lessons[0].title}`
        : 'Kiểm tra bài gần đây';

    const suggestions: TutorSuggestionItem[] = [
      {
        id: 'review_yesterday',
        label: yesterdayLabel,
        prompt:
          context.yesterday_lessons.length > 0
            ? `Kiểm tra lại kiến thức bài "${context.yesterday_lessons[0].title}" mình đã học hôm qua.`
            : 'Kiểm tra giúp mình bài đã học gần đây hoặc từ vựng cần ôn.',
        quickAction: 'REVIEW_YESTERDAY',
      },
      {
        id: 'fsrs_story_drill',
        label: 'Ôn từ hay quên (Truyện ngắn)',
        prompt:
          'Tạo giúp mình 1 đoạn truyện ngắn điền từ từ những từ vựng mình hay quên hoặc cần ôn tập.',
        quickAction: 'FSRS_STORY_DRILL',
      },
      {
        id: 'deck_generate',
        label: 'Tạo bộ từ chủ đề',
        prompt: 'Tạo giúp mình một bộ từ vựng theo chủ đề phù hợp trình độ.',
        quickAction: 'DECK_GENERATE',
      },
      {
        id: 'translate_drill',
        label: 'Luyện dịch câu',
        prompt: `Cho mình 1 câu tiếng Việt sát thực tế ở trình độ ${context.current_cefr} để mình luyện dịch sang tiếng Anh.`,
        quickAction: 'TRANSLATE_DRILL',
      },
      {
        id: 'text_roleplay',
        label: 'Roleplay nhắn tin',
        prompt: 'Luyện hội thoại nhắn tin tiếng Anh theo tình huống thực tế.',
        quickAction: 'TEXT_ROLEPLAY',
      },
      {
        id: 'lesson_recommend',
        label: 'Hôm nay nên học gì?',
        prompt: `Với trình độ ${context.current_cefr} hiện tại, hôm nay mình nên học bài nào tiếp theo?`,
        quickAction: 'LESSON_RECOMMEND',
      },
      {
        id: 'vocab_explain',
        label: 'Giải thích từ vựng',
        prompt: 'Giải thích từ vựng tiếng Anh',
        quickAction: 'VOCAB_EXPLAIN',
      },
      {
        id: 'practice_prompt',
        label: 'Tạo đề Viết / Nói',
        prompt: 'Tạo đề luyện Viết hoặc Nói phù hợp với trình độ hiện tại.',
        quickAction: 'PRACTICE_PROMPT',
      },
    ];

    return {
      currentCefr: context.current_cefr,
      remainingDailyQuota: remaining,
      dailyLimit: DAILY_QUOTA_LIMIT,
      suggestions,
    };
  }

  private async prepareChatExecution(
    userId: string,
    dto: TutorChatDto,
  ): Promise<{
    today: string;
    remainingBefore: number;
    isWordLookup: boolean;
    context: TutorUserContext;
    mlRequest: TutorChatRequest;
  }> {
    const trimmedMessage = dto.message.trim();
    if (!trimmedMessage) {
      throw new BadRequestException(
        'Vui lòng nhập câu hỏi hoặc từ vựng cần giải thích.',
      );
    }

    const today = learningDate(new Date());
    const remainingBefore = await this.storage.getRemainingQuota(userId, today);
    if (remainingBefore <= 0) {
      throw new HttpException(
        {
          code: 'AI_TUTOR_DAILY_QUOTA_EXCEEDED',
          message: `Bạn đã dùng hết ${DAILY_QUOTA_LIMIT} lượt hỏi Trợ lý AI trong hôm nay. Hãy quay lại vào ngày mai nhé!`,
        },
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const isWordLookup = dto.wordContext != null;
    const selectedText = dto.wordContext?.selectedText.trim() ?? '';
    if (isWordLookup && !selectedText) {
      throw new BadRequestException(
        'Vui lòng chọn từ hoặc cụm từ cần giải thích.',
      );
    }

    const sanitizedHistory = (dto.history ?? [])
      .map((h) => ({
        role: h.role,
        content: h.content.trim(),
      }))
      .filter((h) => h.content.length > 0);

    const context = isWordLookup
      ? await this.contextService.buildWordLookupContext(
          userId,
          dto.wordContext?.cefr,
        )
      : await this.contextService.buildUserContext(userId, new Date(), {
          attemptId: dto.attemptId,
          quickAction: dto.quickAction,
          recentLookupWords: dto.recentLookupWords,
        });

    const wordContext = dto.wordContext
      ? {
          selected_text: selectedText,
          ...(dto.wordContext.sentence?.trim()
            ? { sentence: dto.wordContext.sentence.trim() }
            : {}),
          ...(dto.wordContext.surfaceKind?.trim()
            ? { surface_kind: dto.wordContext.surfaceKind.trim() }
            : {}),
          ...(dto.wordContext.cefr?.trim()
            ? { cefr: dto.wordContext.cefr.trim().toUpperCase() }
            : {}),
        }
      : undefined;

    return {
      today,
      remainingBefore,
      isWordLookup,
      context,
      mlRequest: {
        message: trimmedMessage,
        quick_action: dto.quickAction,
        history: sanitizedHistory,
        context,
        ...(wordContext ? { word_context: wordContext } : {}),
      },
    };
  }

  private buildFallbackResponse(
    context: TutorUserContext,
    remainingBefore: number,
  ): TutorChatResponse & { remainingDailyQuota: number } {
    return {
      status: 'ok',
      intent: 'LESSON_RECOMMEND',
      reply_vi:
        'Trợ lý AI đang bận trong giây lát. Bạn có thể thử lại sau ít phút hoặc học tiếp bài gợi ý bên dưới nhé.',
      vocab_card: null,
      lesson_card:
        context.recommended_lessons.length > 0
          ? {
              lesson_id: context.recommended_lessons[0].lesson_id,
              lesson_code: context.recommended_lessons[0].lesson_code,
              grammar_topic_code:
                context.recommended_lessons[0].grammar_topic_code ?? null,
              title: context.recommended_lessons[0].title,
              kind: context.recommended_lessons[0].kind,
              cefr: context.recommended_lessons[0].cefr,
              reason_vi: context.recommended_lessons[0].reason,
            }
          : null,
      mini_quiz: null,
      mini_quizzes: [],
      practice_prompt_card: null,
      deck_draft_card: null,
      schedule_action_card: null,
      cloze_story_card: null,
      translation_card: null,
      roleplay_card: null,
      remainingDailyQuota: remainingBefore,
    };
  }

  async chat(
    userId: string,
    dto: TutorChatDto,
  ): Promise<TutorChatResponse & { remainingDailyQuota: number }> {
    const { today, remainingBefore, isWordLookup, context, mlRequest } =
      await this.prepareChatExecution(userId, dto);

    try {
      const response = await this.mlClient.askTutor(mlRequest);
      const remainingDailyQuota =
        response.status === 'ok'
          ? await this.storage.consumeQuota(userId, today)
          : remainingBefore;

      return {
        ...response,
        remainingDailyQuota,
      };
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : String(error);
      this.logger.warn(
        `AI Tutor request failed for user ${userId}: ${message}`,
      );
      if (isWordLookup) {
        if (error instanceof HttpException) {
          throw error;
        }
        throw new ServiceUnavailableException(
          'Trợ lý AI đang bận trong giây lát. Vui lòng thử lại sau nhé.',
        );
      }
      return this.buildFallbackResponse(context, remainingBefore);
    }
  }

  async streamChat(
    userId: string,
    dto: TutorChatDto,
    callbacks: TutorStreamCallbacks,
    signal?: AbortSignal,
  ): Promise<void> {
    const { today, remainingBefore, isWordLookup, context, mlRequest } =
      await this.prepareChatExecution(userId, dto);

    let emittedFinal = false;
    try {
      const stream = await this.mlClient.askTutorStream(mlRequest, signal);
      const decoder = new StringDecoder('utf8');
      let buffer = '';

      const processBlock = async (rawBlock: string): Promise<void> => {
        const block = rawBlock.trim();
        if (!block) return;
        let eventType = 'message';
        const dataLines: string[] = [];
        for (const line of block.split(/\r?\n/)) {
          if (line.startsWith('event:')) {
            eventType = line.slice(6).trim();
          } else if (line.startsWith('data:')) {
            dataLines.push(line.slice(5).trim());
          }
        }
        if (dataLines.length === 0) return;
        const rawJson = dataLines.join('\n');
        if (eventType === 'delta') {
          const parsed = JSON.parse(rawJson) as { delta?: string };
          if (typeof parsed.delta === 'string' && parsed.delta.length > 0) {
            callbacks.onDelta(parsed.delta);
          }
        } else if (eventType === 'final' && !emittedFinal) {
          const response = JSON.parse(rawJson) as TutorChatResponse;
          const remainingDailyQuota =
            response.status === 'ok'
              ? await this.storage.consumeQuota(userId, today)
              : remainingBefore;
          emittedFinal = true;
          callbacks.onFinal({ ...response, remainingDailyQuota });
        } else if (eventType === 'error') {
          const parsed = JSON.parse(rawJson) as { error?: string };
          throw new Error(parsed.error || 'ML SSE error');
        }
      };

      for await (const chunk of stream) {
        buffer +=
          typeof chunk === 'string'
            ? chunk
            : decoder.write(Buffer.from(chunk as Uint8Array));
        let sepIdx = buffer.indexOf('\n\n');
        while (sepIdx >= 0) {
          const block = buffer.slice(0, sepIdx);
          buffer = buffer.slice(sepIdx + 2);
          await processBlock(block);
          sepIdx = buffer.indexOf('\n\n');
        }
      }
      buffer += decoder.end();
      if (buffer.trim()) {
        await processBlock(buffer);
      }

      if (!emittedFinal) {
        throw new Error('ML stream ended without final event');
      }
    } catch (error: unknown) {
      if (signal?.aborted || emittedFinal) return;
      const message = error instanceof Error ? error.message : String(error);
      this.logger.warn(`AI Tutor stream failed for user ${userId}: ${message}`);
      if (isWordLookup) {
        throw new ServiceUnavailableException(
          'Trợ lý AI đang bận trong giây lát. Vui lòng thử lại sau nhé.',
        );
      }
      const fallback = this.buildFallbackResponse(context, remainingBefore);
      callbacks.onDelta(fallback.reply_vi);
      callbacks.onFinal(fallback);
    }
  }

  async listSessions(userId: string): Promise<StoredTutorSessionDto[]> {
    return this.storage.listSessions(userId);
  }

  async syncSessions(
    userId: string,
    dto: SyncTutorSessionsDto,
  ): Promise<StoredTutorSessionDto[]> {
    return this.storage.syncSessions(userId, dto.sessions);
  }

  async deleteSession(
    userId: string,
    clientSessionId: string,
  ): Promise<{ deleted: boolean }> {
    return this.storage.deleteSession(userId, clientSessionId);
  }

  async clearAllSessions(userId: string): Promise<{ deletedCount: number }> {
    return this.storage.clearAllSessions(userId);
  }

  async listBookmarks(userId: string): Promise<StoredTutorBookmarkDto[]> {
    return this.storage.listBookmarks(userId);
  }

  async upsertBookmark(
    userId: string,
    dto: UpsertTutorBookmarkDto,
  ): Promise<StoredTutorBookmarkDto> {
    return this.storage.upsertBookmark(userId, dto);
  }

  async deleteBookmark(
    userId: string,
    keyOrId: string,
  ): Promise<{ deleted: boolean }> {
    return this.storage.deleteBookmark(userId, keyOrId);
  }

  async getWeeklyDigest(userId: string): Promise<WeeklyDigestPayload> {
    return this.storage.getOrCreateWeeklyDigest(userId, async () => {
      const [context, progressData, rememberedWords] = await Promise.all([
        this.contextService.buildUserContext(userId),
        this.planning
          ? this.planning.progress(userId).catch(() => null)
          : Promise.resolve(null),
        this.prisma?.vocabularyWord?.count
          ? this.prisma.vocabularyWord.count({
              where: {
                deletedAt: null,
                learningState: 'REMEMBERED',
                deck: { userId, deletedAt: null },
              },
            })
          : Promise.resolve(0),
      ]);

      const activeSeconds = Number(progressData?.totals?.activeSeconds ?? 0);
      const totalMinutes = Math.floor(activeSeconds / 60);
      const completedLessons = Number(
        progressData?.totals?.completedLessonCount ?? 0,
      );

      let summaryVi =
        totalMinutes > 0
          ? `Trong 7 ngày qua, bạn đã tích lũy ${totalMinutes} phút học, hoàn thành ${completedLessons} bài và ghi nhớ ${rememberedWords} từ vựng.`
          : 'Tuần này bạn chưa bắt đầu phiên học mới. Chỉ cần 5–10 phút khởi động nhẹ hôm nay để lấy lại nhịp nhé!';
      let focusNextWeekVi =
        context.weak_skills.length > 0
          ? `Tuần tới nên ưu tiên củng cố ${context.weak_skills[0]} để tiến gần hơn tới mục tiêu ${context.target_cefr}.`
          : `Tiếp tục duy trì đều đặn lộ trình ${context.current_cefr} mỗi ngày nhé!`;

      try {
        if (typeof this.mlClient.generateWeeklyDigest === 'function') {
          const aiDigest = await this.mlClient.generateWeeklyDigest({
            current_cefr: context.current_cefr,
            target_cefr: context.target_cefr,
            total_minutes: totalMinutes,
            completed_lessons: completedLessons,
            remembered_words: rememberedWords,
            weak_skills: context.weak_skills,
          });
          if (aiDigest.summary_vi?.trim()) {
            summaryVi = aiDigest.summary_vi.trim();
          }
          if (aiDigest.focus_next_week_vi?.trim()) {
            focusNextWeekVi = aiDigest.focus_next_week_vi.trim();
          }
        }
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : String(err);
        this.logger.warn(
          `Weekly digest LLM fallback activated for user ${userId}: ${msg}`,
        );
      }

      const topRec = context.recommended_lessons[0];
      return {
        totalMinutes,
        completedLessons,
        rememberedWords,
        currentCefr: context.current_cefr,
        targetCefr: context.target_cefr,
        summaryVi,
        focusNextWeekVi,
        recommendedLesson: topRec
          ? {
              lesson_id: topRec.lesson_id,
              lesson_code: topRec.lesson_code,
              grammar_topic_code: topRec.grammar_topic_code ?? null,
              title: topRec.title,
              kind: topRec.kind,
              cefr: topRec.cefr,
              reason_vi: topRec.reason,
            }
          : null,
      };
    });
  }

  async scoreReadAloudPractice(
    audioBuffer: Buffer,
    promptText: string,
  ): Promise<ReadAloudResult> {
    const cleanPrompt = promptText.trim();
    if (!cleanPrompt || cleanPrompt.length > 1500) {
      throw new BadRequestException(
        'Đoạn văn mẫu không hợp lệ (tối đa 1500 ký tự).',
      );
    }
    if (!audioBuffer || audioBuffer.length === 0) {
      throw new BadRequestException('Vui lòng gửi tệp ghi âm hợp lệ.');
    }
    return this.mlClient.scoreReadAloud(audioBuffer, cleanPrompt);
  }
}
