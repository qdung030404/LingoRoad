import {
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
  OnModuleDestroy,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import axios from 'axios';
import { mergeMeaningLists } from './dictionary-fallback.helper';
import { PrismaService } from '../prisma/prisma.service';
import { MlClientService } from '../ml/ml-client.service';
import { closeSqliteDictionary } from './sqlite-dictionary';
import {
  buildCuratedMeaningsByPos,
  CuratedTopicItem,
  CuratedWordItem,
  extractMorphologicalLemmaHelper,
  lookupLocalWordHelper,
  MinhqndApiResponse,
  MinhqndMeaningItem,
  normalizePhraseQueryHelper,
  normalizeWordQueryHelper,
  OnlineLookupMeaningItem,
  OnlineLookupResult,
  SuggestionItem,
  suggestLocalWordsHelper,
} from './curated-vocabulary.helpers';

export type {
  CuratedTopicItem,
  CuratedWordItem,
  OnlineLookupMeaningItem,
  OnlineLookupResult,
  SuggestionItem,
};

interface LookupCacheEntry {
  result: OnlineLookupResult | null;
  cachedAt: number;
}

interface SuggestCacheEntry {
  result: SuggestionItem[];
  cachedAt: number;
}

@Injectable()
export class CuratedVocabularyService implements OnModuleDestroy {
  private readonly logger = new Logger(CuratedVocabularyService.name);
  private readonly lookupCache = new Map<string, LookupCacheEntry>();
  private readonly suggestCache = new Map<string, SuggestCacheEntry>();
  private readonly pronounceCache = new Map<string, { audioBase64: string; cachedAt: number }>();
  private retryDictionaryAfter = 0;
  private topicsCache: { topics: CuratedTopicItem[]; cachedAt: number } | null = null;
  private static readonly CACHE_TTL_MS = 60 * 60 * 1000; // 1 giờ
  private static readonly TOPICS_CACHE_TTL_MS = 5 * 60 * 1000; // 5 phút cache cho danh sách chủ đề
  private static readonly MAX_CACHE_SIZE = 1000;
  private static readonly PRONOUNCE_CACHE_TTL_MS = 24 * 60 * 60 * 1000; // 24 giờ
  private static readonly MAX_PRONOUNCE_CACHE_SIZE = 400;
  private static readonly DICT_BASE_URL = process.env.DICTIONARY_API_URL?.replace(/\/+$/, '') || 'https://dict.minhqnd.com/api/v1';

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly mlClient?: MlClientService,
  ) { }

  invalidateTopicsCache(): void {
    this.topicsCache = null;
  }

  onModuleDestroy(): void {
    closeSqliteDictionary();
  }

  private normalizeWordQuery(input: string): string | null {
    return normalizeWordQueryHelper(input);
  }

  private normalizePhraseQuery(input: string): string | null {
    return normalizePhraseQueryHelper(input);
  }

  /**
   * Danh sách toàn bộ chủ đề kèm số lượng từ vựng
   * Tối ưu hiệu năng: Tích hợp bộ nhớ đệm (In-memory Cache) với TTL 5 phút
   */
  async listTopics(): Promise<{ topics: CuratedTopicItem[] }> {
    if (
      this.topicsCache &&
      Date.now() - this.topicsCache.cachedAt < CuratedVocabularyService.TOPICS_CACHE_TTL_MS
    ) {
      return { topics: this.topicsCache.topics };
    }

    const topics = await this.prisma.curatedTopic.findMany({
      orderBy: [{ displayOrder: 'asc' }, { createdAt: 'asc' }],
      include: {
        _count: {
          select: { words: true },
        },
      },
    });

    const mappedTopics: CuratedTopicItem[] = topics.map((t) => ({
      id: t.id,
      slug: t.slug,
      titleEn: t.titleEn,
      titleVi: t.titleVi,
      description: t.description,
      icon: t.icon,
      displayOrder: t.displayOrder,
      totalWords: t._count.words,
    }));

    this.topicsCache = {
      topics: mappedTopics,
      cachedAt: Date.now(),
    };

    return { topics: mappedTopics };
  }

  /**
   * Lấy danh sách từ vựng theo chủ đề (có phân trang và tìm kiếm)
   */
  async getTopicWords(
    slug: string,
    page = 1,
    limit = 50,
    search?: string,
  ): Promise<{
    topic: { id: string; slug: string; titleEn: string; titleVi: string; description: string | null };
    items: CuratedWordItem[];
    pagination: { page: number; limit: number; total: number; totalPages: number };
  }> {
    const topic = await this.prisma.curatedTopic.findUnique({
      where: { slug },
    });

    if (!topic) {
      throw new NotFoundException(`Không tìm thấy chủ đề với mã: ${slug}`);
    }

    const hasExplicitSearch = typeof search === 'string';
    const cleanSearch = search?.trim();

    // M4: Nếu người dùng chủ động truyền search nhưng chỉ có khoảng trắng, trả về 0 kết quả
    if (hasExplicitSearch && !cleanSearch) {
      return {
        topic: {
          id: topic.id,
          slug: topic.slug,
          titleEn: topic.titleEn,
          titleVi: topic.titleVi,
          description: topic.description,
        },
        items: [],
        pagination: {
          page,
          limit,
          total: 0,
          totalPages: 0,
        },
      };
    }

    const whereClause = {
      topicId: topic.id,
      ...(cleanSearch
        ? {
          OR: [
            { word: { contains: cleanSearch, mode: 'insensitive' as const } },
            { meaningVi: { contains: cleanSearch, mode: 'insensitive' as const } },
          ],
        }
        : {}),
    };

    const [total, words] = await Promise.all([
      this.prisma.curatedTopicWord.count({ where: whereClause }),
      this.prisma.curatedTopicWord.findMany({
        where: whereClause,
        orderBy: { word: 'asc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
    ]);

    return {
      topic: {
        id: topic.id,
        slug: topic.slug,
        titleEn: topic.titleEn,
        titleVi: topic.titleVi,
        description: topic.description,
      },
      items: words.map((w) => ({
        id: w.id,
        word: w.word,
        phonetic: w.phonetic,
        partOfSpeech: w.partOfSpeech,
        meaningVi: w.meaningVi,
        exampleEn: w.exampleEn,
        exampleVi: w.exampleVi,
        imageUrl: w.imageUrl ?? null,
        audioUrl: null,
      })),
      pagination: {
        page,
        limit,
        total,
        totalPages: total === 0 ? 0 : Math.ceil(total / limit),
      },
    };
  }

  /**
   * Clone/Nhập toàn bộ từ của chủ đề vào Bộ từ cá nhân (VocabularyDeck) của User
   * Giúp user có thể ngay lập tức học và ôn tập bằng thuật toán Spaced Repetition hiện có
   * Sử dụng Database Transaction để đảm bảo tính toàn vẹn (ACID)
   */
  async cloneTopicToUserDeck(
    userId: string,
    slug: string,
  ): Promise<{ deckId: string; deckName: string; importedWordsCount: number; alreadySaved: boolean }> {
    const topic = await this.prisma.curatedTopic.findUnique({
      where: { slug },
      include: { words: true },
    });

    if (!topic) {
      throw new NotFoundException(`Không tìm thấy chủ đề với mã: ${slug}`);
    }

    const deckName = topic.titleVi.slice(0, 60);

    return await this.prisma.$transaction(async (tx) => {
      // Serialize saves of the same topic for this user, including retries.
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock(hashtextextended(${`${userId}:${topic.id}`}, 0))`;
      const existingDeck = await tx.vocabularyDeck.findFirst({
        where: {
          userId,
          sourceTopicId: topic.id,
          deletedAt: null,
        },
        orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      });

      if (existingDeck) {
        return {
          deckId: existingDeck.id,
          deckName: existingDeck.name,
          importedWordsCount: 0,
          alreadySaved: true,
        };
      }
      if (topic.words.length === 0) {
        throw new BadRequestException('Chủ đề chưa có từ vựng để sao chép.');
      }

      // Tạo bộ từ mới cho user
      const deck = await tx.vocabularyDeck.create({
        data: {
          userId,
          sourceTopicId: topic.id,
          name: deckName,
        },
      });

      // Tạo các từ trong bộ từ của user (loại bỏ trùng lặp nếu có cùng loại từ)
      const uniqueTopicWords = [];
      const seen = new Set<string>();
      for (const w of topic.words) {
        const key = `${w.word.trim().toLowerCase()}:::${w.partOfSpeech.trim().toLowerCase()}`;
        if (!seen.has(key)) {
          seen.add(key);
          uniqueTopicWords.push(w);
        }
      }

      if (uniqueTopicWords.length > 0) {
        await tx.vocabularyWord.createMany({
          data: uniqueTopicWords.map((w) => ({
            deckId: deck.id,
            english: w.word,
            meaning: w.meaningVi,
            phonetic: w.phonetic,
            partOfSpeech: w.partOfSpeech,
            example: w.exampleEn,
            translation: w.exampleVi || '',
            imageUrl: w.imageUrl ?? null,
            acceptedAnswers: [w.word.toLowerCase()],
          })),
        });
      }

      return {
        deckId: deck.id,
        deckName: deck.name,
        importedWordsCount: uniqueTopicWords.length,
        alreadySaved: false,
      };
    });
  }

  /**
   * Tra trực tuyến, sau đó dùng kho từ LingoRoad, từ điển đi kèm và cuối cùng fallback dịch/giải nghĩa AI cho cụm từ/mệnh đề.
   * Chuẩn hóa truy vấn và dùng bộ nhớ đệm cho kết quả.
   */
  async lookupOnline(word: string, sentence?: string, allowAi = true): Promise<OnlineLookupResult | null> {
    const cleanPhrase = this.normalizePhraseQuery(word);
    if (!cleanPhrase) {
      return null;
    }
    const cleanWord = this.normalizeWordQuery(cleanPhrase);
    const wordCount = cleanPhrase.split(' ').length;

    let dictResult: OnlineLookupResult | null = null;
    if (cleanWord) {
      dictResult =
        wordCount >= 4
          ? await this.lookupLocalWord(cleanWord)
          : await this.fetchLookup(cleanWord, 0);
    }
    if (dictResult) {
      return dictResult;
    }

    if (allowAi && this.mlClient) {
      return this.lookupViaMl(cleanPhrase, sentence);
    }
    return null;
  }

  private async fetchLookup(cleanWord: string, depth = 0): Promise<OnlineLookupResult | null> {
    if (depth > 1) {
      return null;
    }

    // Kiểm tra cache với cơ chế làm mới vị trí LRU
    const cached = this.lookupCache.get(cleanWord);
    if (cached) {
      if (Date.now() - cached.cachedAt < CuratedVocabularyService.CACHE_TTL_MS) {
        this.lookupCache.delete(cleanWord);
        this.lookupCache.set(cleanWord, cached);
        return cached.result;
      }
      this.lookupCache.delete(cleanWord);
    }

    if (this.isDictionaryCoolingDown()) {
      return this.lookupLocalWord(cleanWord);
    }
    try {
      const url = `${CuratedVocabularyService.DICT_BASE_URL}/lookup?word=${encodeURIComponent(cleanWord)}&lang=en&def_lang=vi`;
      const res = await axios.get<MinhqndApiResponse>(url, { timeout: 5000 });

      if (!res.data?.exists || !res.data.results?.[0]) {
        const local = await this.lookupLocalWord(cleanWord);
        if (!local && !this.mlClient) this.cacheResult(cleanWord, null);
        return local;
      }

      const primary = res.data.results[0];
      const meanings: OnlineLookupMeaningItem[] = (primary.meanings || []).map((m: MinhqndMeaningItem) => ({
        definition: m.definition || '',
        pos: m.pos || 'Từ vựng',
        example: m.example || null,
      }));
      if (!meanings.some(({ definition }) => definition.trim())) {
        return this.lookupLocalWord(cleanWord);
      }

      const ipa = primary.pronunciations?.[0]?.ipa || '';
      const grouped = buildCuratedMeaningsByPos(meanings);

      let lookupResult: OnlineLookupResult = {
        word: cleanWord,
        phonetic: ipa,
        partOfSpeech: grouped.availablePos[0] || 'Từ vựng',
        meanings,
        meaningsByPos: grouped.meaningsByPos,
        availablePos: grouped.availablePos,
        audioUrl: '',
      };

      if (depth === 0) {
        const morphLemma = extractMorphologicalLemmaHelper(meanings, cleanWord);
        const localEntry = morphLemma ? null : await this.lookupLocalWord(cleanWord);
        const rootTarget = morphLemma ?? (localEntry?.lemma ? this.normalizeWordQuery(localEntry.lemma) : null);

        if (rootTarget && rootTarget !== cleanWord) {
          const rootResult = await this.fetchLookup(rootTarget, depth + 1);
          const resolvedLemma = rootResult?.lemma || localEntry?.lemma || rootTarget;
          if (rootResult && rootResult.meanings.length > 0) {
            const combinedMeanings = morphLemma
              ? rootResult.meanings
              : mergeMeaningLists(meanings, rootResult.meanings);
            const combinedGrouped = buildCuratedMeaningsByPos(combinedMeanings);
            lookupResult = {
              ...lookupResult,
              lemma: resolvedLemma,
              phonetic: lookupResult.phonetic || rootResult.phonetic,
              audioUrl: lookupResult.audioUrl || rootResult.audioUrl,
              partOfSpeech: combinedGrouped.availablePos[0] || lookupResult.partOfSpeech,
              meanings: combinedMeanings,
              meaningsByPos: combinedGrouped.meaningsByPos,
              availablePos: combinedGrouped.availablePos,
              ...(rootResult.source && (morphLemma || !lookupResult.source)
                ? {
                    source: rootResult.source,
                    attribution: rootResult.attribution,
                  }
                : {}),
            };
          } else {
            lookupResult = {
              ...lookupResult,
              lemma: resolvedLemma,
            };
          }
        }
      }

      this.cacheResult(cleanWord, lookupResult);
      return lookupResult;
    } catch (error) {
      this.markDictionaryOutage(error);
      return this.lookupLocalWord(cleanWord);
    }
  }


  private async lookupViaMl(
    phrase: string,
    sentence?: string,
  ): Promise<OnlineLookupResult | null> {
    if (!this.mlClient) return null;
    const cleanSentence = typeof sentence === 'string'
      ? sentence.replace(/\s+/g, ' ').trim().slice(0, 400)
      : '';
    const cacheKey = cleanSentence && cleanSentence.toLowerCase() !== phrase.toLowerCase()
      ? `ai::${phrase.toLowerCase()}::${cleanSentence.toLowerCase()}`
      : `ai::${phrase.toLowerCase()}`;

    const cached = this.lookupCache.get(cacheKey);
    if (cached) {
      if (Date.now() - cached.cachedAt < CuratedVocabularyService.CACHE_TTL_MS) {
        this.lookupCache.delete(cacheKey);
        this.lookupCache.set(cacheKey, cached);
        return cached.result;
      }
      this.lookupCache.delete(cacheKey);
    }

    try {
      const mlRes = await this.mlClient.lookupWordOrPhrase({
        text: phrase,
        ...(cleanSentence ? { sentence: cleanSentence } : {}),
      });
      const meanings: OnlineLookupMeaningItem[] = (mlRes.senses ?? [])
        .map((sense) => ({
          definition: (sense.definition_vi ?? '').trim(),
          pos: (sense.pos ?? '').trim() || (phrase.includes(' ') ? 'Cụm từ' : 'Từ vựng'),
          example: (sense.example_en ?? '').trim() || null,
          ...((sense.example_vi ?? '').trim() ? { translation: sense.example_vi!.trim() } : {}),
        }))
        .filter((item) => item.definition.length > 0);
      if (meanings.length === 0) {
        return null;
      }
      const grouped = buildCuratedMeaningsByPos(meanings);
      const lemma = (mlRes.lemma ?? '').trim();
      const result: OnlineLookupResult = {
        word: (mlRes.word ?? '').trim() || phrase,
        ...(lemma && lemma.toLowerCase() !== phrase.toLowerCase() ? { lemma } : {}),
        phonetic: (mlRes.phonetic ?? '').trim(),
        partOfSpeech: grouped.availablePos[0] || (phrase.includes(' ') ? 'Cụm từ' : 'Từ vựng'),
        meanings,
        meaningsByPos: grouped.meaningsByPos,
        availablePos: grouped.availablePos,
        audioUrl: '',
        source: 'ai',
      };
      this.cacheResult(cacheKey, result);
      return result;
    } catch (error: unknown) {
      const msg = error instanceof Error ? error.message : String(error);
      this.logger.warn(`ML word/phrase lookup fallback failed for "${phrase}": ${msg}`);
      return null;
    }
  }

  private isDictionaryCoolingDown(): boolean {
    return (
      process.env.DICTIONARY_SOURCE_MODE?.trim().toLowerCase() === 'local' ||
      Date.now() < this.retryDictionaryAfter
    );
  }

  private markDictionaryOutage(error: unknown): void {
    if (axios.isAxiosError(error)) {
      const status = error.response?.status;
      if (status === undefined || status === 402 || status === 429 || status >= 500) {
        this.retryDictionaryAfter = Date.now() + 60_000;
      }
      return;
    }
    if (error instanceof Error) {
      this.retryDictionaryAfter = Date.now() + 60_000;
    }
  }

  private lookupLocalWord(word: string): Promise<OnlineLookupResult | null> {
    return lookupLocalWordHelper(this.prisma, word);
  }

  /**
   * Gợi ý từ nhanh (Autocomplete) qua API dict.minhqnd.com, tự động fallback sang SQLite + dữ liệu nội bộ khi API ngoài lỗi.
   * Tối ưu hiệu năng: không gọi N+1 lookup HTTP song song;
   * Nếu từ đã có trong lookupCache thì tận dụng pos, nếu chưa có thì trả về pos rỗng.
   */
  async suggestOnline(query: string): Promise<SuggestionItem[]> {
    const clean = this.normalizeWordQuery(query);
    if (!clean) {
      return [];
    }

    // Kiểm tra cache với cơ chế làm mới vị trí LRU
    const cached = this.suggestCache.get(clean);
    if (cached) {
      if (Date.now() - cached.cachedAt < CuratedVocabularyService.CACHE_TTL_MS) {
        this.suggestCache.delete(clean);
        this.suggestCache.set(clean, cached);
        return cached.result;
      }
      this.suggestCache.delete(clean);
    }

    if (this.isDictionaryCoolingDown()) {
      return this.suggestLocalAndCache(clean);
    }

    try {
      const url = `${CuratedVocabularyService.DICT_BASE_URL}/suggest?q=${encodeURIComponent(clean)}&limit=5`;
      const res = await axios.get<{ suggestions?: string[] }>(url, { timeout: 4000 });
      const words = res.data?.suggestions || [];

      // Map danh sách từ gợi ý trực tiếp mà không kích hoạt 5 HTTP requests lookupOnline phụ
      const suggestions: SuggestionItem[] = words.slice(0, 5).map((w) => {
        const wClean = w.trim().toLowerCase();
        const cachedLookup = this.lookupCache.get(wClean);
        return {
          word: w,
          pos: cachedLookup?.result?.partOfSpeech || '',
        };
      });

      if (suggestions.length > 0) {
        this.cacheSuggest(clean, suggestions);
        return suggestions;
      }
      return this.suggestLocalAndCache(clean);
    } catch (error) {
      this.markDictionaryOutage(error);
      return this.suggestLocalAndCache(clean);
    }
  }

  private async suggestLocalAndCache(clean: string): Promise<SuggestionItem[]> {
    const fallback = await suggestLocalWordsHelper(this.prisma, clean);
    if (fallback.length > 0) {
      this.cacheSuggest(clean, fallback);
    }
    return fallback;
  }

  /**
   * Tổng hợp giọng đọc Neural TTS (Azure JennyNeural MP3 base64) cho từ vựng / cụm từ / câu ngắn (tối đa 300 ký tự).
   * Tích hợp bộ nhớ đệm LRU trong RAM (tối đa 400 mục, TTL 24 giờ) để phản hồi tức thì (<1 ms) cho các từ tra cứu lặp lại.
   */
  async pronounce(rawText: string): Promise<{ audioBase64: string }> {
    const clean = (typeof rawText === 'string' ? rawText : '').replace(/\s+/g, ' ').trim();
    if (!clean || clean.length > 300) {
      throw new BadRequestException('Văn bản cần phát âm không hợp lệ.');
    }

    const cacheKey = clean.toLowerCase();
    const hit = this.pronounceCache.get(cacheKey);
    if (hit) {
      if (Date.now() - hit.cachedAt < CuratedVocabularyService.PRONOUNCE_CACHE_TTL_MS) {
        this.pronounceCache.delete(cacheKey);
        this.pronounceCache.set(cacheKey, hit);
        return { audioBase64: hit.audioBase64 };
      }
      this.pronounceCache.delete(cacheKey);
    }

    if (!this.mlClient) {
      throw new ServiceUnavailableException({
        code: 'pronounce_unavailable',
        message: 'Chưa phát được âm thanh. Hãy thử lại.',
      });
    }

    try {
      const audio = await this.mlClient.synthesizeConversationSample(clean);
      if (!audio || audio.length === 0) {
        throw new Error('Empty pronunciation audio buffer');
      }
      const audioBase64 = audio.toString('base64');
      if (!audioBase64) {
        throw new Error('Empty pronunciation base64 payload');
      }
      this.cachePronounce(cacheKey, audioBase64);
      return { audioBase64 };
    } catch (error: unknown) {
      const msg = error instanceof Error ? error.message : String(error);
      this.logger.warn(`Neural pronunciation synthesis failed for "${clean}": ${msg}`);
      throw new ServiceUnavailableException({
        code: 'pronounce_unavailable',
        message: 'Chưa phát được âm thanh. Hãy thử lại.',
      });
    }
  }

  private cachePronounce(key: string, audioBase64: string): void {
    if (this.pronounceCache.has(key)) {
      this.pronounceCache.delete(key);
    }
    while (this.pronounceCache.size >= CuratedVocabularyService.MAX_PRONOUNCE_CACHE_SIZE) {
      const oldestKey = this.pronounceCache.keys().next().value;
      if (oldestKey === undefined) {
        break;
      }
      this.pronounceCache.delete(oldestKey);
    }
    this.pronounceCache.set(key, { audioBase64, cachedAt: Date.now() });
  }
  private cacheSuggest(query: string, result: SuggestionItem[]): void {
    if (this.suggestCache.size >= CuratedVocabularyService.MAX_CACHE_SIZE) {
      const oldestKey = this.suggestCache.keys().next().value;
      if (oldestKey) {
        this.suggestCache.delete(oldestKey);
      }
    }
    this.suggestCache.set(query, { result, cachedAt: Date.now() });
  }

  private cacheResult(word: string, result: OnlineLookupResult | null): void {
    if (this.lookupCache.size >= CuratedVocabularyService.MAX_CACHE_SIZE) {
      const oldestKey = this.lookupCache.keys().next().value;
      if (oldestKey) {
        this.lookupCache.delete(oldestKey);
      }
    }
    this.lookupCache.set(word, { result, cachedAt: Date.now() });
  }
}
