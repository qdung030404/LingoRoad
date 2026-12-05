import { Logger } from '@nestjs/common';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { promisify } from 'node:util';
import { gunzip } from 'node:zlib';
import type {
  OnlineLookupMeaningItem,
  OnlineLookupResult,
  SuggestionItem,
} from './curated-vocabulary.service';

interface DictionaryEntry {
  title?: string;
  ipa?: string;
  senses: Array<[pos: string, gloss: string, example?: string, translation?: string]>;
}

interface DictionaryIndex {
  entries: Record<string, DictionaryEntry>;
  aliases: Record<string, string[]>;
  sortedKeys?: string[];
}

const decompress = promisify(gunzip);
const logger = new Logger('BundledDictionary');
let indexPromise: Promise<DictionaryIndex | null> | undefined;

async function loadIndex(): Promise<DictionaryIndex | null> {
  try {
    const buffer = await readFile(join(__dirname, 'dictionary', 'en-vi.json.gz'));
    const parsed = JSON.parse((await decompress(buffer)).toString('utf8')) as DictionaryIndex;
    parsed.sortedKeys = Object.keys(parsed.entries).sort();
    return parsed;
  } catch (error) {
    logger.error('Could not load the bundled English–Vietnamese dictionary', error);
    return null;
  }
}

export async function suggestBundledWords(
  query: string,
  limit = 5,
): Promise<SuggestionItem[]> {
  const clean = query.trim().toLowerCase();
  if (!clean || limit <= 0) return [];
  const index = await (indexPromise ??= loadIndex());
  const keys = index?.sortedKeys;
  if (!index || !keys || keys.length === 0) return [];

  let lo = 0;
  let hi = keys.length;
  while (lo < hi) {
    const mid = (lo + hi) >>> 1;
    if (keys[mid] < clean) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }

  const matches: Array<{ word: string; pos: string; hasIpa: boolean }> = [];
  const scanCap = 200;
  for (let i = lo; i < keys.length && matches.length < scanCap; i++) {
    const key = keys[i];
    if (!key.startsWith(clean)) break;
    const entry = ownValue(index.entries, key);
    if (!entry) continue;
    matches.push({
      word: entry.title ?? key,
      pos: entry.senses[0]?.[0] ?? '',
      hasIpa: Boolean(entry.ipa),
    });
  }

  matches.sort((a, b) => {
    const aExact = a.word.toLowerCase() === clean ? 0 : 1;
    const bExact = b.word.toLowerCase() === clean ? 0 : 1;
    if (aExact !== bExact) return aExact - bExact;
    if (a.hasIpa !== b.hasIpa) return a.hasIpa ? -1 : 1;
    if (a.word.length !== b.word.length) return a.word.length - b.word.length;
    return a.word.localeCompare(b.word);
  });

  return matches.slice(0, limit).map(({ word, pos }) => ({ word, pos }));
}

function ownValue<T>(index: Record<string, T>, key: string): T | undefined {
  return Object.prototype.hasOwnProperty.call(index, key) ? index[key] : undefined;
}

export async function lookupBundledWord(word: string): Promise<OnlineLookupResult | null> {
  const index = await (indexPromise ??= loadIndex());
  if (!index) return null;

  const base = ownValue(index.entries, word)
    ? word
    : ownValue(index.aliases, word)?.[0];
  if (!base) return null;
  const entry = ownValue(index.entries, base);
  if (!entry) return null;

  const meanings = entry.senses.map(([pos, gloss, example, translation]) => ({
    definition: gloss,
    pos,
    example: example ?? null,
    ...(translation ? { translation } : {}),
  }));
  const grouped: Record<string, OnlineLookupMeaningItem[]> = Object.create(null);
  for (const meaning of meanings) {
    (grouped[meaning.pos] ??= []).push(meaning);
  }
  const rootWord = entry.title ?? base;
  return {
    word,
    ...(rootWord.trim().toLowerCase() !== word.trim().toLowerCase()
      ? { lemma: rootWord }
      : {}),
    phonetic: entry.ipa ?? '',
    partOfSpeech: meanings[0].pos,
    meanings,
    meaningsByPos: grouped,
    availablePos: Object.keys(grouped),
    audioUrl: '',
    source: 'wiktionary',
    attribution: {
      name: 'Wiktionary (Kaikki.org)',
      sourceUrl: `https://vi.wiktionary.org/wiki/${encodeURIComponent(entry.title ?? base)}`,
      licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/',
    },
  };
}
