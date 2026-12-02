import {
  BadRequestException,
  HttpException,
  HttpStatus,
  ServiceUnavailableException,
} from '@nestjs/common';
import { MlClientService } from '../ml/ml-client.service';
import { PrismaService } from '../prisma/prisma.service';
import { AiTutorContextService } from './ai-tutor-context.service';
import { AiTutorService } from './ai-tutor.service';

describe('AiTutorService & AiTutorContextService', () => {
  const createPrismaMock = () => ({
    userProfile: {
      findUnique: jest.fn().mockResolvedValue({
        userId: 'user-1',
        targetCefr: 'B1',
        selfAssessedCefr: 'A2',
      }),
    },
    placementSession: {
      findFirst: jest.fn().mockResolvedValue({ estimatedCefr: 'A2' }),
    },
    learningSkillLevel: {
      findMany: jest.fn().mockResolvedValue([
        { kind: 'GRAMMAR', cefrLevel: 'A1' },
        { kind: 'READING', cefrLevel: 'B1' },
      ]),
    },
    learningAttempt: {
      findMany: jest.fn().mockResolvedValue([]),
    },
    vocabularyWord: {
      findMany: jest.fn().mockResolvedValue([
        { english: 'resilient', meaning: 'kiên cường' },
      ]),
    },
    learningDayPlan: {
      findUnique: jest.fn().mockResolvedValue({
        items: [
          {
            lessonId: 'lesson-101',
            title: 'Present Perfect Basics',
            kind: 'GRAMMAR',
            cefrLevel: 'A2',
            reason: 'Tiếp tục lộ trình hôm nay',
          },
        ],
      }),
    },
    learningLesson: {
      findMany: jest.fn().mockResolvedValue([]),
    },
  });

  it('builds yesterday bounds in Asia/Ho_Chi_Minh and populates fallback when yesterday is empty', async () => {
    const prisma = createPrismaMock();
    prisma.learningAttempt.findMany
      .mockResolvedValueOnce([]) // yesterday
      .mockResolvedValueOnce([
        {
          lessonId: 'lesson-prev',
          correctCount: 4,
          totalQuestions: 5,
          lessonSnapshot: { summary: 'Past Simple review' },
          lesson: {
            id: 'lesson-prev',
            title: 'Past Simple',
            kind: 'GRAMMAR',
            unit: { cefrLevel: 'A2' },
            grammarTopic: null,
          },
        },
      ]);

    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    // 2026-11-29 03:00:00+07:00 == 2026-11-28T20:00:00.000Z
    const now = new Date('2026-11-28T20:00:00.000Z');
    const ctx = await contextService.buildUserContext('user-1', now);

    expect(ctx.current_cefr).toBe('A2');
    expect(ctx.yesterday_lessons).toHaveLength(0);
    expect(ctx.recent_fallback_lessons).toHaveLength(1);
    expect(ctx.recent_fallback_lessons[0].title).toBe('Past Simple');
    expect(ctx.recommended_lessons[0].lesson_id).toBe('lesson-101');
    expect(ctx.due_vocab[0].word).toBe('resilient');

    const yesterdayWhere = prisma.learningAttempt.findMany.mock.calls[0][0].where;
    expect(yesterdayWhere.submittedAt.gte.toISOString()).toBe('2026-11-27T17:00:00.000Z');
    expect(yesterdayWhere.submittedAt.lt.toISOString()).toBe('2026-11-28T17:00:00.000Z');
  });

  it('does not consume daily quota for refused OUT_OF_SCOPE messages and enforces 20/day limit', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const mlClient = {
      askTutor: jest.fn(),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);

    mlClient.askTutor.mockResolvedValueOnce({
      status: 'refused',
      intent: 'OUT_OF_SCOPE',
      reply_vi: 'Chỉ hỗ trợ học tiếng Anh.',
      vocab_card: null,
      lesson_card: null,
      mini_quiz: null,
      practice_prompt_card: null,
    });

    const refusedRes = await service.chat('user-1', { message: 'Viết code' });
    expect(refusedRes.status).toBe('refused');
    expect(refusedRes.remainingDailyQuota).toBe(20);

    mlClient.askTutor.mockResolvedValue({
      status: 'ok',
      intent: 'VOCAB_EXPLAIN',
      reply_vi: 'Giải thích từ vựng.',
      vocab_card: null,
      lesson_card: null,
      mini_quiz: null,
      practice_prompt_card: null,
    });

    for (let i = 0; i < 20; i += 1) {
      const okRes = await service.chat('user-1', { message: `Từ ${i}` });
      expect(okRes.remainingDailyQuota).toBe(19 - i);
    }

    await expect(
      service.chat('user-1', { message: 'Quá hạn mức' }),
    ).rejects.toThrow(HttpException);

    try {
      await service.chat('user-1', { message: 'Quá hạn mức' });
    } catch (err) {
      expect((err as HttpException).getStatus()).toBe(HttpStatus.TOO_MANY_REQUESTS);
    }
  });

  it('returns graceful fallback lesson card when ML service throws', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const mlClient = {
      askTutor: jest.fn().mockRejectedValue(new Error('ML timeout')),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);
    const res = await service.chat('user-1', { message: 'Hôm nay học gì?' });

    expect(res.status).toBe('ok');
    expect(res.lesson_card?.lesson_id).toBe('lesson-101');
    expect(res.remainingDailyQuota).toBe(20);
  });

  it('scores stateless read-aloud practice directly via ML client without DB promptId', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const mlClient = {
      scoreReadAloud: jest.fn().mockResolvedValue({
        overall: 86,
        pronunciation: 86,
        accuracy: 88,
        fluency: 84,
        completeness: 90,
        words: [],
      }),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);
    const audio = Buffer.from('RIFF-fake-wav');
    const result = await service.scoreReadAloudPractice(
      audio,
      'Hello, I love learning English every day.',
    );

    expect(mlClient.scoreReadAloud).toHaveBeenCalledWith(
      audio,
      'Hello, I love learning English every day.',
    );
    expect(result.overall).toBe(86);
  });

  it('rejects whitespace-only chat message and invalid read-aloud inputs', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const mlClient = {
      askTutor: jest.fn(),
      scoreReadAloud: jest.fn(),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);

    await expect(
      service.chat('user-1', { message: '    ' }),
    ).rejects.toThrow(BadRequestException);
    expect(mlClient.askTutor).not.toHaveBeenCalled();

    await expect(
      service.scoreReadAloudPractice(Buffer.from('audio'), '   '),
    ).rejects.toThrow(BadRequestException);
    await expect(
      service.scoreReadAloudPractice(Buffer.alloc(0), 'Valid prompt'),
    ).rejects.toThrow(BadRequestException);
    expect(mlClient.scoreReadAloud).not.toHaveBeenCalled();
  });

  it('uses lightweight buildWordLookupContext and throws 503 without consuming quota on wordContext failure', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const lightCtx = await contextService.buildWordLookupContext('user-1', 'b2');
    expect(lightCtx.current_cefr).toBe('B2');
    expect(lightCtx.recommended_lessons).toEqual([]);
    expect(prisma.userProfile.findUnique).toHaveBeenCalledTimes(1);
    expect(prisma.placementSession.findFirst).toHaveBeenCalledTimes(1);
    expect(prisma.learningAttempt.findMany).not.toHaveBeenCalled();
    expect(prisma.learningDayPlan.findUnique).not.toHaveBeenCalled();

    const mlClient = {
      askTutor: jest
        .fn()
        .mockResolvedValueOnce({
          status: 'ok',
          intent: 'VOCAB_EXPLAIN',
          reply_vi: 'Cụm take off nghĩa là cất cánh.',
          vocab_card: {
            word: 'take off',
            phonetic: '/teɪk ɒf/',
            part_of_speech: 'Cụm động từ',
            cefr: 'B1',
            meaning_vi: 'Cất cánh',
            example_en: 'The plane took off on time.',
            example_vi: 'Máy bay đã cất cánh đúng giờ.',
          },
          lesson_card: null,
          mini_quiz: null,
          mini_quizzes: [],
          practice_prompt_card: null,
        })
        .mockRejectedValueOnce(new Error('ML unavailable')),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);
    const okRes = await service.chat('user-1', {
      message: 'Giải thích cụm này giúp mình',
      quickAction: 'VOCAB_EXPLAIN',
      wordContext: {
        selectedText: 'took off',
        sentence: 'The plane took off early.',
        surfaceKind: 'READING',
        cefr: 'B1',
      },
    });
    expect(okRes.remainingDailyQuota).toBe(19);
    expect(mlClient.askTutor).toHaveBeenCalledWith(
      expect.objectContaining({
        word_context: {
          selected_text: 'took off',
          sentence: 'The plane took off early.',
          surface_kind: 'READING',
          cefr: 'B1',
        },
      }),
    );

    await expect(
      service.chat('user-1', {
        message: 'Mẹo phát âm',
        wordContext: {
          selectedText: 'took off',
          sentence: 'The plane took off early.',
        },
      }),
    ).rejects.toThrow(ServiceUnavailableException);

    // Quota should still be 19 after failed contextual lookup call
    const suggestions = await service.getSuggestions('user-1');
    expect(suggestions.remainingDailyQuota).toBe(19);
  });
});
