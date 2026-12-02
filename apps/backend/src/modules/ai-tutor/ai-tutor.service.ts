import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { MlClientService } from '../ml/ml-client.service';
import { TutorChatResponse } from '../ml/interfaces/ml-client.interface';
import { ReadAloudResult } from '../speaking/speaking.dto';
import { learningDate } from '../planning/planning.helpers';
import { AiTutorContextService } from './ai-tutor-context.service';
import { TutorChatDto } from './ai-tutor.dto';

export interface TutorSuggestionItem {
  id: string;
  label: string;
  prompt: string;
  quickAction: 'VOCAB_EXPLAIN' | 'LESSON_RECOMMEND' | 'REVIEW_YESTERDAY' | 'PRACTICE_PROMPT';
}

export interface TutorSuggestionsResponse {
  currentCefr: string;
  remainingDailyQuota: number;
  dailyLimit: number;
  suggestions: TutorSuggestionItem[];
}

interface QuotaBucket {
  date: string;
  count: number;
}

const DAILY_QUOTA_LIMIT = 20;

@Injectable()
export class AiTutorService {
  private readonly logger = new Logger(AiTutorService.name);
  private readonly dailyUsage = new Map<string, QuotaBucket>();

  constructor(
    private readonly contextService: AiTutorContextService,
    private readonly mlClient: MlClientService,
  ) {}

  async getSuggestions(userId: string): Promise<TutorSuggestionsResponse> {
    const context = await this.contextService.buildUserContext(userId);
    const remaining = this.remainingQuota(userId);

    const yesterdayLabel =
      context.yesterday_lessons.length > 0
        ? `Ôn bài hôm qua: ${context.yesterday_lessons[0].title}`
        : 'Kiểm tra bài đã học gần đây';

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

  async chat(
    userId: string,
    dto: TutorChatDto,
  ): Promise<TutorChatResponse & { remainingDailyQuota: number }> {
    const trimmedMessage = dto.message.trim();
    if (!trimmedMessage) {
      throw new BadRequestException(
        'Vui lòng nhập câu hỏi hoặc từ vựng cần giải thích.',
      );
    }

    const today = learningDate(new Date());
    const remainingBefore = this.remainingQuota(userId, today);
    if (remainingBefore <= 0) {
      throw new HttpException(
        {
          code: 'AI_TUTOR_DAILY_QUOTA_EXCEEDED',
          message:
            'Bạn đã dùng hết 20 lượt hỏi Trợ lý AI trong hôm nay. Hãy quay lại vào ngày mai nhé!',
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
      : await this.contextService.buildUserContext(userId);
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
    try {
      const response = await this.mlClient.askTutor({
        message: trimmedMessage,
        quick_action: dto.quickAction,
        history: sanitizedHistory,
        context,
        ...(wordContext ? { word_context: wordContext } : {}),
      });

      // Blocked OUT_OF_SCOPE messages still hit rate-limit but do not consume learning quota
      if (response.status === 'ok') {
        this.consumeQuota(userId, today);
      }

      return {
        ...response,
        remainingDailyQuota: this.remainingQuota(userId, today),
      };
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : String(error);
      this.logger.warn(`AI Tutor request failed for user ${userId}: ${message}`);
      if (isWordLookup) {
        if (error instanceof HttpException) {
          throw error;
        }
        throw new ServiceUnavailableException(
          'Trợ lý AI đang bận trong giây lát. Vui lòng thử lại sau nhé.',
        );
      }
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
        remainingDailyQuota: remainingBefore,
      };
    }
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

  private remainingQuota(userId: string, today: string = learningDate(new Date())): number {
    const bucket = this.dailyUsage.get(userId);
    if (!bucket || bucket.date !== today) {
      return DAILY_QUOTA_LIMIT;
    }
    return Math.max(0, DAILY_QUOTA_LIMIT - bucket.count);
  }

  private consumeQuota(userId: string, today: string): void {
    if (this.dailyUsage.size >= 500) {
      for (const [key, entry] of this.dailyUsage.entries()) {
        if (entry.date !== today) {
          this.dailyUsage.delete(key);
        }
      }
    }
    const bucket = this.dailyUsage.get(userId);
    if (!bucket || bucket.date !== today) {
      this.dailyUsage.set(userId, { date: today, count: 1 });
      return;
    }
    bucket.count += 1;
  }
}
