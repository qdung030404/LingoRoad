import { Readable } from 'node:stream';
import {
  BadRequestException,
  HttpException,
  HttpStatus,
  ServiceUnavailableException,
} from '@nestjs/common';
import { MlClientService } from '../ml/ml-client.service';
import { PlanningService } from '../planning/planning.service';
import { PrismaService } from '../prisma/prisma.service';
import { AiTutorContextService } from './ai-tutor-context.service';
import {
  AiTutorStorageService,
  DAILY_QUOTA_LIMIT,
} from './ai-tutor-storage.service';
import { AiTutorService } from './ai-tutor.service';

describe('AiTutorService, AiTutorContextService & AiTutorStorageService', () => {
  const createPrismaMock = () => ({
    userProfile: {
      findUnique: jest.fn().mockResolvedValue({
        userId: 'user-1',
        targetCefr: 'B1',
        selfAssessedCefr: 'A2',
        dailyGoalMinutes: 10,
        preferredKinds: ['GRAMMAR', 'LISTENING'],
        reminderEnabled: true,
        reminderTime: '20:00',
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
      findFirst: jest.fn().mockResolvedValue(null),
    },
    vocabularyWord: {
      findMany: jest.fn().mockResolvedValue([
        {
          english: 'resilient',
          meaning: 'kiên cường',
          partOfSpeech: 'adj',
          _count: { reviewItems: 1 },
        },
        {
          english: 'relocate',
          meaning: 'chuyển chỗ ở',
          partOfSpeech: 'verb',
          _count: { reviewItems: 4 },
        },
      ]),
      count: jest.fn().mockResolvedValue(17),
    },
    learningDayPlan: {
      findUnique: jest.fn().mockResolvedValue({
        dailyGoalMinutes: 10,
        dailyGoalMinutesOverride: 15,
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

  it('builds yesterday bounds in Asia/Ho_Chi_Minh, sorts FSRS hard_vocab, and populates schedule', async () => {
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
    const now = new Date('2026-11-28T20:00:00.000Z');
    const ctx = await contextService.buildUserContext('user-1', now);

    expect(ctx.current_cefr).toBe('A2');
    expect(ctx.yesterday_lessons).toHaveLength(0);
    expect(ctx.recent_fallback_lessons).toHaveLength(1);
    expect(ctx.recent_fallback_lessons[0].title).toBe('Past Simple');
    expect(ctx.recommended_lessons[0].lesson_id).toBe('lesson-101');
    expect(ctx.due_vocab[0].word).toBe('resilient');
    expect(ctx.hard_vocab?.[0]).toEqual({
      word: 'relocate',
      meaning: 'chuyển chỗ ở',
      part_of_speech: 'verb',
      hard_count: 4,
    });
    expect(ctx.current_schedule).toEqual({
      daily_goal_minutes: 10,
      today_goal_minutes: 15,
      preferred_kinds: ['GRAMMAR', 'LISTENING'],
      reminder_enabled: true,
      reminder_time: '20:00',
    });

    const yesterdayWhere =
      prisma.learningAttempt.findMany.mock.calls[0][0].where;
    expect(yesterdayWhere.submittedAt.gte.toISOString()).toBe(
      '2026-11-27T17:00:00.000Z',
    );
    expect(yesterdayWhere.submittedAt.lt.toISOString()).toBe(
      '2026-11-28T17:00:00.000Z',
    );
  });

  it('extracts ownership-scoped wrong questions for ERROR_REVIEW', async () => {
    const prisma = createPrismaMock();
    prisma.learningAttempt.findFirst.mockResolvedValueOnce({
      contentSnapshot: {
        questions: [
          {
            id: 'q-1',
            prompt: 'She ___ to work every morning.',
            options: [
              { id: 'opt-a', text: 'go' },
              { id: 'opt-b', text: 'goes' },
            ],
            correctOptionId: 'opt-b',
            explanation: 'Chủ ngữ số ít ngôi thứ 3 thêm -es.',
          },
        ],
      },
      lesson: { title: 'Present Simple', kind: 'GRAMMAR' },
      answers: [{ questionId: 'q-1', optionId: 'opt-a' }],
    });

    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const ctx = await contextService.buildUserContext('user-1', new Date(), {
      attemptId: 'attempt-owned-1',
      quickAction: 'ERROR_REVIEW',
    });

    expect(prisma.learningAttempt.findFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          id: 'attempt-owned-1',
          userId: 'user-1',
          historyHiddenAt: null,
        },
      }),
    );
    expect(ctx.recent_mistakes).toEqual([
      {
        lesson_title: 'Present Simple',
        kind: 'GRAMMAR',
        question_prompt: 'She ___ to work every morning.',
        selected_option: 'go',
        correct_option: 'goes',
        explanation: 'Chủ ngữ số ít ngôi thứ 3 thêm -es.',
      },
    ]);
  });

  it('does not consume daily quota for refused OUT_OF_SCOPE messages and enforces 30/day limit', async () => {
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
    expect(refusedRes.remainingDailyQuota).toBe(DAILY_QUOTA_LIMIT);

    mlClient.askTutor.mockResolvedValue({
      status: 'ok',
      intent: 'VOCAB_EXPLAIN',
      reply_vi: 'Giải thích từ vựng.',
      vocab_card: null,
      lesson_card: null,
      mini_quiz: null,
      practice_prompt_card: null,
    });

    for (let i = 0; i < DAILY_QUOTA_LIMIT; i += 1) {
      const okRes = await service.chat('user-1', { message: `Từ ${i}` });
      expect(okRes.remainingDailyQuota).toBe(DAILY_QUOTA_LIMIT - 1 - i);
    }

    await expect(
      service.chat('user-1', { message: 'Quá hạn mức' }),
    ).rejects.toThrow(HttpException);

    try {
      await service.chat('user-1', { message: 'Quá hạn mức' });
    } catch (err) {
      expect((err as HttpException).getStatus()).toBe(
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
  });

  it('streams SSE deltas and final payload while consuming 1 quota on ok response', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const sseChunks = [
      'event: delta\ndata: {"delta":"Xin chào, "}\n\n',
      'event: delta\ndata: {"delta":"đây là bản dịch chuẩn!"}\n\n',
      `event: final\ndata: ${JSON.stringify({
        status: 'ok',
        intent: 'TRANSLATE_DRILL',
        reply_vi: 'Xin chào, đây là bản dịch chuẩn!',
        vocab_card: null,
        lesson_card: null,
        mini_quiz: null,
        mini_quizzes: [],
        practice_prompt_card: null,
        translation_card: {
          direction: 'VI_TO_EN',
          source_text: 'Tôi thích đọc sách.',
          learner_text: 'I like read book.',
          natural_en: 'I like reading books.',
          upgrade_en: 'I enjoy reading books in my spare time.',
          fixes_vi: ['Sau like dùng V-ing và danh từ đếm được số nhiều.'],
          hints_en: [],
          next_source_text: 'Cô ấy đi làm bằng xe buýt.',
        },
      })}\n\n`,
    ];

    const mlClient = {
      askTutorStream: jest
        .fn()
        .mockResolvedValue(Readable.from(sseChunks)),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);
    const deltas: string[] = [];
    const finals: Array<Record<string, unknown>> = [];

    await service.streamChat(
      'user-1',
      { message: 'I like read book.', quickAction: 'TRANSLATE_DRILL' },
      {
        onDelta: (d) => deltas.push(d),
        onFinal: (p) => {
          finals.push(p as unknown as Record<string, unknown>);
        },
      },
    );

    expect(deltas.join('')).toBe('Xin chào, đây là bản dịch chuẩn!');
    expect(finals).toHaveLength(1);
    expect(finals[0]['remainingDailyQuota']).toBe(29);
    expect(
      (finals[0]['translation_card'] as Record<string, unknown>)['natural_en'],
    ).toBe('I like reading books.');
  });

  it('persists sessions up to 30, keeps bookmarks permanently, and caches weekly digest without quota cost', async () => {
    const overflowRows = [{ id: 'row-31' }];
    let cachedDigest: Record<string, unknown> | null = null;

    const dbMock = {
      ...createPrismaMock(),
      aiTutorDailyQuota: {
        findUnique: jest.fn().mockResolvedValue({ usedCount: 5 }),
        upsert: jest.fn().mockResolvedValue({ usedCount: 6 }),
      },
      aiTutorSession: {
        findMany: jest
          .fn()
          .mockImplementation(({ skip }: { skip?: number }) =>
            skip === 30 ? Promise.resolve(overflowRows) : Promise.resolve([]),
          ),
        findUnique: jest
          .fn()
          .mockImplementation(() => Promise.resolve(cachedDigest)),
        upsert: jest.fn().mockImplementation(({ create }) => {
          const now = new Date('2026-12-07T12:00:00.000Z');
          const row = {
            id: 'sess-uuid',
            ...create,
            createdAt: now,
            updatedAt: now,
          };
          if (create.isWeeklyDigest) {
            cachedDigest = row;
          }
          return Promise.resolve(row);
        }),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      },
      aiTutorBookmark: {
        findMany: jest.fn().mockResolvedValue([]),
        upsert: jest.fn().mockImplementation(({ create }) =>
          Promise.resolve({
            id: 'bm-1',
            ...create,
            createdAt: new Date('2026-12-07T12:00:00.000Z'),
          }),
        ),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      },
    };

    const storage = new AiTutorStorageService(
      dbMock as unknown as PrismaService,
    );
    expect(await storage.getRemainingQuota('user-1', '2026-12-07')).toBe(25);

    await storage.upsertSession('user-1', {
      clientSessionId: 's_1',
      title: 'Học ngữ pháp',
      messages: [{ id: 'm1', isUser: true, text: 'Hello' }],
    });
    expect(dbMock.aiTutorSession.deleteMany).toHaveBeenCalledWith({
      where: { id: { in: ['row-31'] } },
    });
    expect(dbMock.aiTutorBookmark.deleteMany).not.toHaveBeenCalled();

    const bm = await storage.upsertBookmark('user-1', {
      messageKey: 'm_ai_1',
      sessionTitle: 'Học ngữ pháp',
      noteText: 'Mẹo nhớ Present Perfect',
      cardType: 'VOCAB',
    });
    expect(bm.messageKey).toBe('m_ai_1');

    const contextService = new AiTutorContextService(
      dbMock as unknown as PrismaService,
    );
    const mlClient = {
      generateWeeklyDigest: jest.fn().mockResolvedValue({
        summary_vi: 'Tuần qua bạn học 10 phút rất đều.',
        focus_next_week_vi: 'Tập trung thêm Ngữ pháp A2.',
      }),
    } as unknown as jest.Mocked<MlClientService>;
    const planning = {
      progress: jest.fn().mockResolvedValue({
        totals: { activeSeconds: 600, completedLessonCount: 12 },
      }),
    } as unknown as PlanningService;

    const service = new AiTutorService(
      contextService,
      mlClient,
      storage,
      planning,
      dbMock as unknown as PrismaService,
    );

    const firstDigest = await service.getWeeklyDigest('user-1');
    expect(firstDigest.isNew).toBe(true);
    expect(firstDigest.totalMinutes).toBe(10);
    expect(firstDigest.rememberedWords).toBe(17);
    expect(dbMock.aiTutorDailyQuota.upsert).not.toHaveBeenCalled();

    const secondDigest = await service.getWeeklyDigest('user-1');
    expect(secondDigest.isNew).toBe(false);
    expect(mlClient.generateWeeklyDigest).toHaveBeenCalledTimes(1);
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
    expect(res.remainingDailyQuota).toBe(DAILY_QUOTA_LIMIT);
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
    const lightCtx = await contextService.buildWordLookupContext(
      'user-1',
      'b2',
    );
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
    expect(okRes.remainingDailyQuota).toBe(DAILY_QUOTA_LIMIT - 1);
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

    const suggestions = await service.getSuggestions('user-1');
    expect(suggestions.remainingDailyQuota).toBe(DAILY_QUOTA_LIMIT - 1);
  });

  it('sanitizes, deduplicates, and forwards recentLookupWords to ML tutor context', async () => {
    const prisma = createPrismaMock();
    const contextService = new AiTutorContextService(
      prisma as unknown as PrismaService,
    );
    const mlClient = {
      askTutor: jest.fn().mockResolvedValue({
        status: 'ok',
        intent: 'FSRS_STORY_DRILL',
        reply_vi: 'Đã tạo truyện ôn từ vừa tra.',
        vocab_card: null,
        lesson_card: null,
        mini_quiz: null,
        mini_quizzes: [],
        practice_prompt_card: null,
      }),
    } as unknown as jest.Mocked<MlClientService>;

    const service = new AiTutorService(contextService, mlClient);
    await service.chat('user-1', {
      message: 'Ôn các từ mình vừa tra từ điển',
      quickAction: 'FSRS_STORY_DRILL',
      recentLookupWords: [
        '  accommodation ',
        'ACCOMMODATION',
        '',
        'relocate',
        'commute',
        'deadline',
        'itinerary',
        'budget',
        'luggage',
        'boarding',
        'passport',
      ],
    });

    expect(mlClient.askTutor).toHaveBeenCalledWith(
      expect.objectContaining({
        context: expect.objectContaining({
          recent_lookup_words: [
            'accommodation',
            'relocate',
            'commute',
            'deadline',
            'itinerary',
            'budget',
            'luggage',
            'boarding',
          ],
        }),
      }),
    );
  });
});
