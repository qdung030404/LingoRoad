import { Logger } from '@nestjs/common';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { promisify } from 'node:util';
import { gunzip } from 'node:zlib';
import type { OnlineLookupMeaningItem, OnlineLookupResult } from './curated-vocabulary.service';

interface DictionaryEntry {
  title?: string;
  ipa?: string;
  senses: Array<[pos: string, gloss: string, example?: string, translation?: string]>;
}

interface DictionaryIndex {
  entries: Record<string, DictionaryEntry>;
  aliases: Record<string, string[]>;
}

const decompress = promisify(gunzip);
const logger = new Logger('BundledDictionary');
let indexPromise: Promise<DictionaryIndex | null> | undefined;

async function loadIndex(): Promise<DictionaryIndex | null> {
  try {
    const buffer = await readFile(join(__dirname, 'dictionary', 'en-vi.json.gz'));
    return JSON.parse((await decompress(buffer)).toString('utf8')) as DictionaryIndex;
  } catch (error) {
    logger.error('Could not load the bundled English–Vietnamese dictionary', error);
    return null;
  }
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
