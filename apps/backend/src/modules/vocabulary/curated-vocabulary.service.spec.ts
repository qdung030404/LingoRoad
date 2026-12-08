import { BadRequestException, NotFoundException, ServiceUnavailableException } from '@nestjs/common';
import axios from 'axios';
import { plainToInstance } from 'class-transformer';
import { validateSync } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { CuratedVocabularyService } from './curated-vocabulary.service';
import { groupMeaningsByPos } from './dictionary-fallback.helper';
import { closeSqliteDictionary } from './sqlite-dictionary';
import { VocabularyPronounceDto } from './vocabulary.dto';

jest.mock('axios');
const mockedAxios = axios as jest.Mocked<typeof axios>;

describe('CuratedVocabularyService', () => {
  let service: CuratedVocabularyService;
  let mockPrisma: any;

  afterAll(() => {
    closeSqliteDictionary();
  });

  beforeEach(() => {
    jest.clearAllMocks();
    mockPrisma = {
      $transaction: jest.fn(async (cb: (tx: any) => Promise<any>) => cb(mockPrisma)),
      $queryRaw: jest.fn(async () => []),
      curatedTopic: {
        findMany: jest.fn(async () => [
          {
            id: 't-1',
            slug: 'travel',
            titleEn: 'Travel & Tourism',
            titleVi: 'Du lịch & Lữ hành',
            description: 'Từ vựng du lịch',
            icon: 'airplane',
            displayOrder: 1,
            _count: { words: 5 },
          },
        ]),
        findUnique: jest.fn(async ({ where }: any) => {
          if (where.slug === 'travel') {
            return {
              id: 't-1',
              slug: 'travel',
              titleEn: 'Travel & Tourism',
              titleVi: 'Du lịch & Lữ hành',
              description: 'Từ vựng du lịch',
              words: [
                {
                  id: 'w-1',
                  word: 'transport',
                  phonetic: '/træns.ˈpɔrt/',
                  partOfSpeech: 'Danh từ',
                  meaningVi: 'Sự chuyên chở, sự vận tải.',
                  exampleEn: 'the transport of passengers',
                  exampleVi: '',
                  imageUrl: 'https://example.com/img.jpg',
                  audioUrl: 'https://dict.minhqnd.com/api/v1/tts?word=transport&lang=en',
                },
              ],
            };
          }
          if (where.slug === 'empty-topic') {
            return {
              id: 't-2',
              slug: 'empty-topic',
              titleEn: 'Empty Topic',
              titleVi: 'Chủ đề trống',
              description: 'Không có từ',
              words: [],
            };
          }
          return null;
        }),
      },
      curatedTopicWord: {
        count: jest.fn(async () => 1),
        findFirst: jest.fn(async () => null),
        findMany: jest.fn(async () => [
          {
            id: 'w-1',
            word: 'transport',
            phonetic: '/træns.ˈpɔrt/',
            partOfSpeech: 'Danh từ',
            meaningVi: 'Sự chuyên chở, sự vận tải.',
            exampleEn: 'the transport of passengers',
            exampleVi: '',
            imageUrl: 'https://example.com/img.jpg',
            audioUrl: 'https://dict.minhqnd.com/api/v1/tts?word=transport&lang=en',
          },
        ]),
      },
      vocabularyDeck: {
        findFirst: jest.fn(async () => null),
        create: jest.fn(async ({ data }: any) => ({
          id: 'deck-123',
          userId: data.userId,
          name: data.name,
          version: 0,
        })),
      },
      vocabularyWord: {
        createMany: jest.fn(async ({ data }: any) => ({ count: data.length })),
      },
    };

    service = new CuratedVocabularyService(mockPrisma as unknown as PrismaService);
  });

  it('lists curated topics with total words count and caches result on subsequent calls', async () => {
    const res1 = await service.listTopics();
    expect(res1.topics).toHaveLength(1);
    expect(res1.topics[0].slug).toBe('travel');
    expect(res1.topics[0].totalWords).toBe(5);
    expect(mockPrisma.curatedTopic.findMany).toHaveBeenCalledTimes(1);

    // Lần thứ 2 gọi listTopics phải lấy từ cache, không gọi DB thêm lần nào
    const res2 = await service.listTopics();
    expect(res2.topics).toHaveLength(1);
    expect(mockPrisma.curatedTopic.findMany).toHaveBeenCalledTimes(1);
  });

  it('gets words of a topic with pagination and search filter', async () => {
    const res = await service.getTopicWords('travel', 1, 10, 'transport');
    expect(res.topic.slug).toBe('travel');
    expect(res.items).toHaveLength(1);
    expect(res.items[0].word).toBe('transport');
    expect(res.items[0].imageUrl).toBe('https://example.com/img.jpg');
    expect(res.pagination.total).toBe(1);
    expect(res.pagination.totalPages).toBe(1);
    expect(mockPrisma.curatedTopicWord.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          topicId: 't-1',
          OR: [
            { word: { contains: 'transport', mode: 'insensitive' } },
            { meaningVi: { contains: 'transport', mode: 'insensitive' } },
          ],
        }),
      }),
    );
  });

  it('returns totalPages = 0 when total words is 0', async () => {
    mockPrisma.curatedTopicWord.count.mockResolvedValueOnce(0);
    mockPrisma.curatedTopicWord.findMany.mockResolvedValueOnce([]);

    const res = await service.getTopicWords('travel', 1, 10);
    expect(res.items).toHaveLength(0);
    expect(res.pagination.total).toBe(0);
    expect(res.pagination.totalPages).toBe(0);
  });

  it('returns empty items and 0 pages when search is whitespace-only', async () => {
    const res = await service.getTopicWords('travel', 1, 10, '   ');
    expect(res.items).toHaveLength(0);
    expect(res.pagination.total).toBe(0);
    expect(res.pagination.totalPages).toBe(0);
  });

  it('throws NotFoundException if topic does not exist', async () => {
    await expect(service.getTopicWords('non-existing-topic')).rejects.toThrow(NotFoundException);
  });

  it('clones a curated topic into a user personal vocabulary deck inside a transaction', async () => {
    const res = await service.cloneTopicToUserDeck('user-1', 'travel');
    expect(mockPrisma.$transaction).toHaveBeenCalled();
    expect(mockPrisma.vocabularyDeck.create).toHaveBeenCalledWith({
      data: {
        userId: 'user-1',
        sourceTopicId: 't-1',
        name: 'Du lịch & Lữ hành',
      },
    });
    expect(mockPrisma.vocabularyWord.createMany).toHaveBeenCalledWith({
      data: [
        expect.objectContaining({
          deckId: 'deck-123',
          english: 'transport',
          meaning: 'Sự chuyên chở, sự vận tải.',
          acceptedAnswers: ['transport'],
          imageUrl: 'https://example.com/img.jpg',
        }),
      ],
    });
    expect(res.deckId).toBe('deck-123');
    expect(res.importedWordsCount).toBe(1);
  });

  it('throws BadRequestException if topic has 0 words to clone', async () => {
    await expect(service.cloneTopicToUserDeck('user-1', 'empty-topic')).rejects.toThrow(
      BadRequestException,
    );
  });

  it('returns the original deck after it was renamed and does not import duplicates', async () => {
    mockPrisma.vocabularyDeck.findFirst.mockResolvedValueOnce({ id: 'existing-deck', name: 'Chuyến đi' });
    await expect(service.cloneTopicToUserDeck('user-1', 'travel')).resolves.toEqual({
      deckId: 'existing-deck',
      deckName: 'Chuyến đi',
      importedWordsCount: 0,
      alreadySaved: true,
    });
    expect(mockPrisma.vocabularyDeck.create).not.toHaveBeenCalled();
  });

  it('lookups word online successfully and uses in-memory cache', async () => {
    mockedAxios.get.mockResolvedValueOnce({
      data: {
        exists: true,
        results: [
          {
            meanings: [{ definition: 'Quả táo', pos: 'Danh từ', example: 'an apple a day' }],
            pronunciations: [{ ipa: '/ˈæp.əl/' }],
          },
        ],
      },
    });

    const res = await service.lookupOnline('apple');
    expect(res).not.toBeNull();
    expect(res?.word).toBe('apple');
    expect(res?.phonetic).toBe('/ˈæp.əl/');
    expect(res?.meanings[0]?.definition).toBe('Quả táo');
    expect(mockedAxios.get).toHaveBeenCalledTimes(1);

    // Lần gọi thứ 2 phải lấy từ cache, không gọi lại axios
    const cachedRes = await service.lookupOnline('apple');
    expect(cachedRes?.word).toBe('apple');
    expect(mockedAxios.get).toHaveBeenCalledTimes(1);
  });

  it('normalizes whitespace (including tabs and double spaces) in word lookup', async () => {
    mockedAxios.get.mockResolvedValueOnce({
      data: {
        exists: true,
        results: [
          {
            meanings: [{ definition: 'Bánh táo', pos: 'Danh từ' }],
            pronunciations: [{ ipa: '/ˈæp.əl paɪ/' }],
          },
        ],
      },
    });

    const res = await service.lookupOnline('  apple \t pie  ');
    expect(res?.word).toBe('apple pie');
    expect(mockedAxios.get).toHaveBeenCalledWith(
      expect.stringContaining('word=apple%20pie'),
      expect.any(Object),
    );
  });

  it('normalizes unicode homoglyphs like modifier letter apostrophe into standard apostrophe', async () => {
    mockedAxios.get.mockResolvedValueOnce({
      data: {
        exists: true,
        results: [
          {
            meanings: [{ definition: 'Không thể', pos: 'Động từ' }],
            pronunciations: [{ ipa: '/kænt/' }],
          },
        ],
      },
    });

    // U+02BC (ʼ) gets normalized to ' (U+0027) via NFKC
    const res = await service.lookupOnline('can\u02BCt');
    expect(res?.word).toBe("can't");
  });

  it('returns null when lookup word is invalid or not found', async () => {
    expect(await service.lookupOnline('')).toBeNull();
    expect(await service.lookupOnline('   ')).toBeNull();
    expect(await service.lookupOnline('word-with-special-$#@!')).toBeNull();
    expect(await service.lookupOnline('a'.repeat(61))).toBeNull();

    mockedAxios.get.mockRejectedValueOnce(new Error('Network error'));
    expect(await service.lookupOnline('unknownword')).toBeNull();
  });

  it('uses curated entries when the online dictionary is unavailable', async () => {
    mockedAxios.get.mockRejectedValueOnce(new Error('Deployment disabled'));
    mockPrisma.curatedTopicWord.findFirst.mockResolvedValueOnce({
      phonetic: '/ˈriːdɪŋ/',
      partOfSpeech: 'Danh từ',
      meaningVi: 'việc đọc sách',
      exampleEn: 'Our reading club meets on Fridays.',
      exampleVi: 'Câu lạc bộ đọc sách của chúng tôi họp vào thứ Sáu.',
      audioUrl: null,
    });

    const readingResult = await service.lookupOnline(' Reading ');
    expect(readingResult).toMatchObject({
      word: 'reading',
      source: 'curated',
    });
    expect(readingResult?.availablePos).toContain('Danh từ');
    expect(readingResult?.meanings[0]).toMatchObject({
      definition: 'việc đọc sách',
      example: 'Our reading club meets on Fridays.',
      translation: 'Câu lạc bộ đọc sách của chúng tôi họp vào thứ Sáu.',
    });
    expect(mockPrisma.curatedTopicWord.findFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          word: { equals: 'reading', mode: 'insensitive' },
        }),
      }),
    );
  });

  it('uses the bundled dictionary for common and inflected words during an outage', async () => {
    const providerFailure = { response: { status: 402 } };
    mockedAxios.get.mockRejectedValueOnce(providerFailure);
    mockedAxios.isAxiosError.mockReturnValueOnce(true);

    const withResult = await service.lookupOnline('with');
    expect(withResult).toMatchObject({
      word: 'with',
      source: 'wiktionary',
      attribution: { sourceUrl: 'https://vi.wiktionary.org/wiki/with' },
    });
    expect(withResult?.meanings.map(({ definition }) => definition.toLowerCase()).join(' ')).toContain('với');
    const friends = await service.lookupOnline('friends');
    expect(friends?.word).toBe('friends');
    expect(friends?.lemma).toBe('friend');
    expect(friends?.meanings.map(({ definition }) => definition.toLowerCase()).join(' ')).toContain('bạn');
    expect(mockedAxios.get).toHaveBeenCalledTimes(1);
  });

  it('resolves root lemma at most 1 hop deep when online result only contains a morphological reference', async () => {
    mockedAxios.get
      .mockResolvedValueOnce({
        data: {
          exists: true,
          results: [
            {
              meanings: [{ definition: 'Số nhiều của colleague', pos: 'Danh từ' }],
              pronunciations: [{ ipa: '/ˈkɒl.iːɡz/' }],
            },
          ],
        },
      })
      .mockResolvedValueOnce({
        data: {
          exists: true,
          results: [
            {
              meanings: [
                {
                  definition: 'Đồng nghiệp, bạn cùng cơ quan',
                  pos: 'Danh từ',
                  example: 'She works well with her colleagues.',
                },
              ],
              pronunciations: [{ ipa: '/ˈkɒl.iːɡ/' }],
            },
          ],
        },
      });

    const res = await service.lookupOnline('colleagues');
    expect(res?.word).toBe('colleagues');
    expect(res?.lemma).toBe('colleague');
    expect(res?.meanings[0]?.definition).toContain('Đồng nghiệp');
    expect(mockedAxios.get).toHaveBeenCalledTimes(2);
  });

  it('handles "của từ / của động từ" phrasing and propagates fallback Wiktionary attribution on root hop', async () => {
    mockedAxios.get
      .mockResolvedValueOnce({
        data: {
          exists: true,
          results: [
            {
              meanings: [{ definition: 'Quá khứ đơn của động từ help.', pos: 'Động từ' }],
              pronunciations: [{ ipa: '/helpt/' }],
            },
          ],
        },
      })
      .mockRejectedValueOnce(new Error('timeout'));

    const res = await service.lookupOnline('helped');
    expect(res?.word).toBe('helped');
    expect(res?.lemma).toBe('help');
    expect(res?.source).toBe('wiktionary');
    expect(res?.attribution).toMatchObject({
      name: 'Wiktionary (Kaikki.org)',
      licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/',
      sourceUrl: 'https://vi.wiktionary.org/wiki/help',
    });
    expect(res?.meanings.map((m) => m.definition.toLowerCase()).join(' ')).toContain('giúp');
  });

  it('suggests words without making secondary lookup HTTP calls', async () => {
    mockedAxios.get.mockResolvedValueOnce({
      data: {
        suggestions: ['apple', 'application'],
      },
    });

    const suggestions = await service.suggestOnline('app');
    expect(suggestions).toHaveLength(2);
    expect(suggestions[0].word).toBe('apple');
    // Chỉ có đúng 1 request HTTP cho suggest API, không có request phụ cho lookup
    expect(mockedAxios.get).toHaveBeenCalledTimes(1);
  });

  it('falls back to ML lookup for multi-word clauses and caches successful AI translations without caching transient failures', async () => {
    const mockMlClient = {
      lookupWordOrPhrase: jest
        .fn()
        .mockRejectedValueOnce(new Error('ML timeout'))
        .mockResolvedValueOnce({
          word: 'I am a student',
          lemma: '',
          phonetic: '',
          senses: [
            {
              pos: 'Câu / Mệnh đề',
              definition_vi: 'Tôi là một học sinh / sinh viên',
              example_en: 'I am a student at Hanoi University.',
              example_vi: 'Tôi là sinh viên Đại học Hà Nội.',
            },
          ],
        }),
    };
    const aiService = new CuratedVocabularyService(
      mockPrisma as PrismaService,
      mockMlClient as any,
    );

    // Lần đầu ML timeout -> trả null nhưng không cache null
    expect(await aiService.lookupOnline('I am a student', 'I am a student.')).toBeNull();
    // Cụm 4 từ không gọi axios tới từ điển ngoài vô ích
    expect(mockedAxios.get).not.toHaveBeenCalled();

    // Lần 2 gọi lại thành công và trả source = 'ai'
    const res = await aiService.lookupOnline('I am a student', 'I am a student.');
    expect(res).toMatchObject({
      word: 'I am a student',
      source: 'ai',
      partOfSpeech: 'Câu / Mệnh đề',
      meanings: [
        {
          definition: 'Tôi là một học sinh / sinh viên',
          pos: 'Câu / Mệnh đề',
          example: 'I am a student at Hanoi University.',
          translation: 'Tôi là sinh viên Đại học Hà Nội.',
        },
      ],
    });
    expect(mockMlClient.lookupWordOrPhrase).toHaveBeenCalledTimes(2);

    // Lần 3 đọc thẳng từ cache
    const cached = await aiService.lookupOnline('I am a student', 'I am a student.');
    expect(cached?.meanings[0]?.definition).toBe('Tôi là một học sinh / sinh viên');
    expect(mockMlClient.lookupWordOrPhrase).toHaveBeenCalledTimes(2);
  });

  it('allows punctuation and digits inside phrase queries such as "20 years old"', async () => {
    const mockMlClient = {
      lookupWordOrPhrase: jest.fn().mockResolvedValueOnce({
        word: '20 years old',
        senses: [
          {
            pos: 'Cụm từ',
            definition_vi: '20 tuổi',
          },
        ],
      }),
    };
    const aiService = new CuratedVocabularyService(
      mockPrisma as PrismaService,
      mockMlClient as any,
    );

    const res = await aiService.lookupOnline('20 years old.', 'I am 20 years old.');
    expect(res?.source).toBe('ai');
    expect(res?.meanings[0]?.definition).toBe('20 tuổi');
  });

  it('skips ML AI fallback when allowAi is false', async () => {
    const mockMlClient = {
      lookupWordOrPhrase: jest.fn(),
    };
    const aiService = new CuratedVocabularyService(
      mockPrisma as PrismaService,
      mockMlClient as any,
    );
    mockedAxios.get.mockResolvedValueOnce({ data: { exists: false, results: [] } });

    const res = await aiService.lookupOnline('nonexistenttermxyz', '', false);
    expect(res).toBeNull();
    expect(mockMlClient.lookupWordOrPhrase).not.toHaveBeenCalled();
  });

  it('falls back to SQLite dictionary for suggestOnline during external outage and respects cooldown', async () => {
    mockedAxios.get.mockRejectedValueOnce(new Error('ETIMEDOUT'));

    const suggestions = await service.suggestOnline('app');
    expect(suggestions.length).toBeGreaterThan(0);
    expect(suggestions.some((s) => s.word.toLowerCase().startsWith('app'))).toBe(true);
    expect(suggestions[0]?.pos.length).toBeGreaterThan(0);

    // Subsequent suggest query within cooldown skips external HTTP call completely
    const secondSuggestions = await service.suggestOnline('envir');
    expect(secondSuggestions.length).toBeGreaterThan(0);
    expect(secondSuggestions.some((s) => s.word.toLowerCase().startsWith('envir'))).toBe(true);
    expect(mockedAxios.get).toHaveBeenCalledTimes(1);
  });

  it('falls back to SQLite dictionary for lookupOnline when external dictionary fails', async () => {
    mockedAxios.get.mockRejectedValueOnce(new Error('ECONNREFUSED'));

    const res = await service.lookupOnline('apple');
    expect(res).not.toBeNull();
    expect(res?.word).toBe('apple');
    expect(res?.phonetic).toContain('æp');
    expect(res?.meanings.length).toBeGreaterThan(0);
    expect(res?.meanings.map((m) => m.definition.toLowerCase()).join(' ')).toContain('táo');
  });

  it('triggers outage cooldown on HTTP 429 and closes SQLite dictionary on module destroy', async () => {
    (mockedAxios.isAxiosError as unknown as jest.Mock).mockReturnValueOnce(true);
    mockedAxios.get.mockRejectedValueOnce({
      isAxiosError: true,
      response: { status: 429 },
    });

    const first = await service.suggestOnline('app');
    expect(first.length).toBeGreaterThan(0);

    const second = await service.suggestOnline('envir');
    expect(second.length).toBeGreaterThan(0);
    expect(mockedAxios.get).toHaveBeenCalledTimes(1);

    expect(() => service.onModuleDestroy()).not.toThrow();
  });

  it('groups prototype-named part-of-speech keys safely in groupMeaningsByPos', () => {
    const grouped = groupMeaningsByPos([
      { pos: 'constructor', definition: 'test' },
      { pos: 'toString', definition: 'test2' },
    ]);

    expect(grouped.availablePos).toEqual(['constructor', 'toString']);
    expect(grouped.meaningsByPos['constructor']).toEqual([
      { definition: 'test', example: undefined },
    ]);
    expect(grouped.meaningsByPos['toString']).toEqual([
      { definition: 'test2', example: undefined },
    ]);
  });

  describe('pronounce() & VocabularyPronounceDto', () => {
    it('synthesizes via mlClient, normalizes whitespace, and serves case-insensitive hits from LRU cache', async () => {
      const fakeMp3 = Buffer.from([0xff, 0xfb, 0x90, 0x64, 0x01, 0x02]);
      const mockMlClient = {
        synthesizeConversationSample: jest.fn().mockResolvedValue(fakeMp3),
      };
      const ttsService = new CuratedVocabularyService(
        mockPrisma as unknown as PrismaService,
        mockMlClient as any,
      );

      const first = await ttsService.pronounce('  Good \t\n morning!  ');
      expect(first).toEqual({ audioBase64: fakeMp3.toString('base64') });
      expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(1);
      expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledWith('Good morning!');

      // Lần gọi tiếp theo (khác hoa/thường và khoảng trắng thừa) lấy thẳng từ LRU cache mà không gọi lại ML
      const second = await ttsService.pronounce('good   MORNING!');
      expect(second).toEqual({ audioBase64: fakeMp3.toString('base64') });
      expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(1);
    });

    it('evicts the least-recently-used entry at 400 items and refreshes expired entries after 24h TTL', async () => {
      let nowMs = 1_700_000_000_000;
      const dateSpy = jest.spyOn(Date, 'now').mockImplementation(() => nowMs);
      try {
        const mockMlClient = {
          synthesizeConversationSample: jest.fn(async (text: string) =>
            Buffer.from(`mp3:${text}`),
          ),
        };
        const ttsService = new CuratedVocabularyService(
          mockPrisma as unknown as PrismaService,
          mockMlClient as any,
        );

        for (let i = 0; i < 400; i++) {
          await ttsService.pronounce(`word-${i}`);
        }
        expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(400);

        // Chạm lại word-0 để làm mới vị trí LRU; word-1 trở thành mục cũ nhất
        await ttsService.pronounce('WORD-0');
        expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(400);

        // Thêm mục thứ 401 -> word-1 bị đẩy ra khỏi cache, còn word-0 vẫn được giữ lại
        await ttsService.pronounce('word-400');
        expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(401);

        await ttsService.pronounce('word-0');
        expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(401);

        await ttsService.pronounce('word-1');
        expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(402);

        // Sau 24 giờ + 1 ms, mục trong cache hết hạn và gọi lại ML
        nowMs += 24 * 60 * 60 * 1000 + 1;
        await ttsService.pronounce('word-0');
        expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(403);
      } finally {
        dateSpy.mockRestore();
      }
    });

    it('throws 503 ServiceUnavailableException (pronounce_unavailable) when mlClient is missing, rejects, or returns empty buffer', async () => {
      // 1) Không có MlClientService
      await expect(service.pronounce('yourself')).rejects.toThrow(ServiceUnavailableException);
      try {
        await service.pronounce('yourself');
      } catch (err: any) {
        expect(err.getStatus()).toBe(503);
        expect(err.getResponse()).toEqual({
          code: 'pronounce_unavailable',
          message: 'Chưa phát được âm thanh. Hãy thử lại.',
        });
      }

      // 2) MlClientService ném lỗi hoặc trả về Buffer rỗng (không được cache lỗi)
      const validMp3 = Buffer.from([0x49, 0x44, 0x33, 0x04]);
      const mockMlClient = {
        synthesizeConversationSample: jest
          .fn()
          .mockRejectedValueOnce(new Error('Azure TTS timeout'))
          .mockResolvedValueOnce(Buffer.alloc(0))
          .mockResolvedValueOnce(validMp3),
      };
      const ttsService = new CuratedVocabularyService(
        mockPrisma as unknown as PrismaService,
        mockMlClient as any,
      );

      await expect(ttsService.pronounce('resilient')).rejects.toMatchObject({
        response: {
          code: 'pronounce_unavailable',
          message: 'Chưa phát được âm thanh. Hãy thử lại.',
        },
      });
      await expect(ttsService.pronounce('resilient')).rejects.toThrow(ServiceUnavailableException);

      // Lần thử lại thứ 3 thành công do lỗi tạm thời không bị lưu vào cache
      const recovered = await ttsService.pronounce('resilient');
      expect(recovered).toEqual({ audioBase64: validMp3.toString('base64') });
      expect(mockMlClient.synthesizeConversationSample).toHaveBeenCalledTimes(3);
    });

    it('validates VocabularyPronounceDto and pronounce() against empty, whitespace-only, and over-300 strings', async () => {
      expect(validateSync(plainToInstance(VocabularyPronounceDto, { text: 'yourself' }))).toHaveLength(0);
      expect(
        validateSync(plainToInstance(VocabularyPronounceDto, { text: 'a'.repeat(300) })),
      ).toHaveLength(0);

      expect(validateSync(plainToInstance(VocabularyPronounceDto, { text: '' })).length).toBeGreaterThan(0);
      expect(
        validateSync(plainToInstance(VocabularyPronounceDto, { text: '   \t\n  ' })).length,
      ).toBeGreaterThan(0);
      expect(
        validateSync(plainToInstance(VocabularyPronounceDto, { text: 'a'.repeat(301) })).length,
      ).toBeGreaterThan(0);
      expect(
        validateSync(plainToInstance(VocabularyPronounceDto, { text: 12345 })).length,
      ).toBeGreaterThan(0);

      await expect(service.pronounce('')).rejects.toThrow(BadRequestException);
      await expect(service.pronounce('   \t\n  ')).rejects.toThrow(BadRequestException);
      await expect(service.pronounce('a'.repeat(301))).rejects.toThrow(BadRequestException);
    });
  });
});
