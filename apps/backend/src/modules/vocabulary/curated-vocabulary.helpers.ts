import { PrismaService } from '../prisma/prisma.service';
import { lookupBundledWord, suggestBundledWords } from './bundled-dictionary';
import {
  appendUniqueSuggestions,
  groupMeaningsByPos,
  mergeLocalLookupResults,
} from './dictionary-fallback.helper';
import { lookupSqliteWord, suggestSqliteWords } from './sqlite-dictionary';

export interface CuratedTopicItem {
  id: string;
  slug: string;
  titleEn: string;
  titleVi: string;
  description: string | null;
  icon: string | null;
  displayOrder: number;
  totalWords: number;
}

export interface CuratedWordItem {
  id: string;
  word: string;
  phonetic: string;
  partOfSpeech: string;
  meaningVi: string;
  exampleEn: string;
  exampleVi?: string;
  imageUrl?: string | null;
  audioUrl: string | null;
}

export interface OnlineLookupMeaningItem {
  definition: string;
  pos?: string;
  example?: string | null;
  translation?: string;
}

export interface OnlineLookupResult {
  word: string;
  lemma?: string;
  phonetic: string;
  partOfSpeech: string;
  meanings: OnlineLookupMeaningItem[];
  meaningsByPos: Record<string, Array<{ definition: string; example?: string | null }>>;
  availablePos: string[];
  audioUrl: string;
  source?: 'curated' | 'wiktionary' | 'ai';
  attribution?: { name: string; sourceUrl: string; licenseUrl: string };
}

export interface MinhqndMeaningItem {
  definition?: string;
  pos?: string;
  example?: string | null;
  definition_lang?: string;
}

export interface MinhqndResultItem {
  lang_code?: string;
  lang_name?: string;
  audio?: string;
  meanings?: MinhqndMeaningItem[];
  pronunciations?: Array<{ ipa?: string; region?: string | null }>;
}

export interface MinhqndApiResponse {
  exists?: boolean;
  word?: string;
  results?: MinhqndResultItem[];
}

export interface SuggestionItem {
  word: string;
  pos: string;
}

export function normalizeWordQueryHelper(input: string): string | null {
  if (!input || typeof input !== 'string') return null;
  const clean = input
    .normalize('NFKC')
    .replace(/[\u2018\u2019\u02BC\u02BB]/g, "'")
    .replace(/[\u2010\u2011]/g, '-')
    .trim()
    .toLowerCase()
    .replace(/\s+/g, ' ');
  if (!clean || clean.length > 60 || !/^[\p{Script=Latin}\p{M} '-]+$/u.test(clean)) {
    return null;
  }
  return clean;
}

export function normalizePhraseQueryHelper(input: string): string | null {
  if (!input || typeof input !== 'string') return null;
  const clean = input
    .normalize('NFKC')
    .replace(/[\u2018\u2019\u02BC\u02BB]/g, "'")
    .replace(/[\u2010\u2011]/g, '-')
    .replace(/\s+/g, ' ')
    .trim()
    .replace(/^[.,;:"'«»“”()[\]{}]+|[.,;:"'«»“”()[\]{}]+$/g, '')
    .trim();
  if (
    !clean ||
    clean.length > 60 ||
    !/\p{Script=Latin}/u.test(clean) ||
    !/^[\p{Script=Latin}\p{M}0-9 ',;:/&%()–—-]+$/u.test(clean)
  ) {
    return null;
  }
  return clean;
}

export function extractMorphologicalLemmaHelper(
  meanings: OnlineLookupMeaningItem[],
  cleanWord: string,
): string | null {
  const nonEmpty = meanings.map((m) => m.definition.trim()).filter(Boolean);
  if (nonEmpty.length === 0 || nonEmpty.length > 3) {
    return null;
  }
  const patterns = [
    /^(?:(?:dạng|thể|hình thái|ngôi)\s+)?(?:số nhiều|quá khứ(?:\s+đơn)?(?:\s+và\s+quá khứ phân từ)?|quá khứ phân từ|phân từ quá khứ|phân từ hiện tại|hiện tại phân từ|danh động từ|ngôi thứ ba số ít|so sánh hơn|so sánh nhất|dạng khác|biến thể|dạng)\s+(?:hiện tại\s+)?(?:(?:của(?:\s+(?:từ|động từ|danh từ|tính từ|trạng từ))?)|từ)\s+["'«“]?([a-zA-Z][a-zA-Z'-]{0,39})["'»”]?\.?$/i,
    /^(?:(?:simple\s+)?past(?:\s+tense)?(?:\s+and\s+past\s+participle)?|past\s+participle|present\s+participle|plural|third[- ]person\s+singular(?:\s+(?:simple\s+)?present(?:\s+indicative)?)?|comparative|superlative|inflection|gerund)\s+(?:form\s+)?of\s+["'«“]?([a-zA-Z][a-zA-Z'-]{0,39})["'»”]?\.?$/i,
  ];
  let detectedLemma: string | null = null;
  for (const def of nonEmpty) {
    if (def.length > 80) return null;
    let matched: string | null = null;
    for (const pattern of patterns) {
      const m = def.match(pattern);
      if (m?.[1]) {
        matched = normalizeWordQueryHelper(m[1]);
        break;
      }
    }
    if (!matched || matched === cleanWord) {
      return null;
    }
    if (detectedLemma && detectedLemma !== matched) {
      return null;
    }
    detectedLemma = matched;
  }
  return detectedLemma;
}

export async function lookupCuratedWordHelper(
  prisma: PrismaService,
  word: string,
): Promise<OnlineLookupResult | null> {
  const entry = await prisma.curatedTopicWord.findFirst({
    where: {
      word: { equals: word, mode: 'insensitive' },
      meaningVi: { not: '' },
    },
    orderBy: [{ topic: { displayOrder: 'asc' } }, { id: 'asc' }],
    select: {
      phonetic: true,
      partOfSpeech: true,
      meaningVi: true,
      exampleEn: true,
      exampleVi: true,
    },
  });
  if (!entry?.meaningVi.trim()) return null;
  const pos = entry.partOfSpeech || 'Từ vựng';
  const meaning = {
    definition: entry.meaningVi,
    pos,
    example: entry.exampleEn || null,
    ...(entry.exampleVi ? { translation: entry.exampleVi } : {}),
  };
  return {
    word,
    phonetic: entry.phonetic,
    partOfSpeech: pos,
    meanings: [meaning],
    meaningsByPos: { [pos]: [meaning] },
    availablePos: [pos],
    audioUrl: '',
    source: 'curated',
  };
}

export async function lookupLocalWordHelper(
  prisma: PrismaService,
  word: string,
): Promise<OnlineLookupResult | null> {
  const [curated, bundled, sqlite] = await Promise.all([
    lookupCuratedWordHelper(prisma, word).catch(() => null),
    lookupBundledWord(word).catch(() => null),
    lookupSqliteWord(word).catch(() => null),
  ]);
  return mergeLocalLookupResults(curated, bundled, sqlite);
}

export async function suggestLocalWordsHelper(
  prisma: PrismaService,
  clean: string,
  limit = 5,
): Promise<SuggestionItem[]> {
  const collected: SuggestionItem[] = [];
  const seen = new Set<string>();

  const sqliteItems = await suggestSqliteWords(clean, limit).catch(() => []);
  appendUniqueSuggestions(collected, seen, sqliteItems, limit);

  if (collected.length < limit) {
    const bundledItems = await suggestBundledWords(clean, limit).catch(() => []);
    appendUniqueSuggestions(collected, seen, bundledItems, limit);
  }

  if (collected.length < limit) {
    const curatedRows = await prisma.curatedTopicWord
      .findMany({
        where: {
          word: { startsWith: clean, mode: 'insensitive' },
        },
        orderBy: { word: 'asc' },
        take: limit,
        select: { word: true, partOfSpeech: true },
      })
      .catch(() => []);
    appendUniqueSuggestions(
      collected,
      seen,
      curatedRows.map((row) => ({
        word: row.word,
        pos: row.partOfSpeech || '',
      })),
      limit,
    );
  }

  return collected;
}

export function buildCuratedMeaningsByPos(meanings: OnlineLookupMeaningItem[]) {
  return groupMeaningsByPos(meanings);
}
