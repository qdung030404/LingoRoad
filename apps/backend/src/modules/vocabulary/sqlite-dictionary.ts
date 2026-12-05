import { Logger } from '@nestjs/common';
import axios from 'axios';
import { existsSync } from 'node:fs';
import { mkdir, readFile, rename, stat, unlink, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { promisify } from 'node:util';
import { gunzip } from 'node:zlib';
import type {
  OnlineLookupMeaningItem,
  OnlineLookupResult,
  SuggestionItem,
} from './curated-vocabulary.service';

interface SqliteStatement {
  get(...params: Array<string | number | null>): Record<string, unknown> | undefined;
  all(...params: Array<string | number | null>): Array<Record<string, unknown>>;
}

interface SqliteDatabase {
  prepare(sql: string): SqliteStatement;
  close(): void;
}

interface NodeSqliteModule {
  DatabaseSync: new (path: string, options?: { readOnly?: boolean }) => SqliteDatabase;
}

const decompress = promisify(gunzip);
const logger = new Logger('SqliteDictionary');
const EXTRACTED_DB_PATH = join(tmpdir(), 'lingoroad-dictionary-en.db');
const BUNDLED_GZ_PATH = join(__dirname, 'dictionary', 'dictionary-en.db.gz');
const RETRY_COOLDOWN_MS = 60_000;

const POS_LABEL_MAP: Record<string, string> = {
  N: 'Danh từ',
  V: 'Động từ',
  A: 'Tính từ',
  D: 'Phó từ',
  E: 'Giới từ',
  C: 'Liên từ',
  P: 'Đại từ',
  O: 'Thán từ',
  S: 'Thành ngữ',
  M: 'Số từ',
  Z: 'Phụ tố',
  X: 'Từ vựng',
};

let dbPromise: Promise<SqliteDatabase | null> | undefined;
let activeDb: SqliteDatabase | null = null;
let retryAfter = 0;
let openGeneration = 0;

function loadNodeSqlite(): NodeSqliteModule | null {
  try {
    // Loaded dynamically so TypeScript compiles cleanly with @types/node@20 while using Node 22+ built-in node:sqlite.
    // eslint-disable-next-line @typescript-eslint/no-var-requires
    return require('node:sqlite') as NodeSqliteModule;
  } catch (error) {
    logger.warn(
      `node:sqlite is unavailable in this runtime; skipping SQLite dictionary fallback (${error instanceof Error ? error.message : String(error)})`,
    );
    return null;
  }
}

export function mapSqlitePos(rawPos: unknown): string {
  if (typeof rawPos !== 'string') return 'Từ vựng';
  const trimmed = rawPos.trim();
  if (!trimmed) return 'Từ vựng';
  const upper = trimmed.toUpperCase();
  if (Object.prototype.hasOwnProperty.call(POS_LABEL_MAP, upper)) {
    return POS_LABEL_MAP[upper];
  }
  return trimmed;
}

function prefixUpperBound(prefix: string): string | null {
  const chars = Array.from(prefix);
  const last = chars[chars.length - 1];
  if (!last) return null;
  const codePoint = last.codePointAt(0);
  if (codePoint === undefined || codePoint >= 0x10ffff) return null;
  return `${chars.slice(0, -1).join('')}${String.fromCodePoint(codePoint + 1)}`;
}

async function writeFileAtomically(targetPath: string, data: Buffer): Promise<void> {
  await mkdir(dirname(targetPath), { recursive: true });
  const tempTarget = `${targetPath}.${process.pid}.tmp`;
  try {
    await writeFile(tempTarget, data);
    await rename(tempTarget, targetPath);
  } catch (error) {
    await unlink(tempTarget).catch(() => undefined);
    throw error;
  }
}

async function extractGzipToTmp(gzBuffer: Buffer): Promise<string> {
  const rawDb = await decompress(gzBuffer);
  await writeFileAtomically(EXTRACTED_DB_PATH, rawDb);
  return EXTRACTED_DB_PATH;
}

async function resolveDatabaseFilePath(): Promise<string | null> {
  const configuredPath = process.env.DICTIONARY_SQLITE_PATH?.trim();
  if (configuredPath) {
    if (!existsSync(configuredPath)) {
      logger.warn(`DICTIONARY_SQLITE_PATH not found: ${configuredPath}`);
      return null;
    }
    if (!configuredPath.endsWith('.gz')) {
      return configuredPath;
    }
    if (existsSync(EXTRACTED_DB_PATH)) {
      const [srcStat, dstStat] = await Promise.all([stat(configuredPath), stat(EXTRACTED_DB_PATH)]);
      if (dstStat.size > 0 && dstStat.mtimeMs >= srcStat.mtimeMs) {
        return EXTRACTED_DB_PATH;
      }
    }
    return extractGzipToTmp(await readFile(configuredPath));
  }

  if (existsSync(BUNDLED_GZ_PATH)) {
    if (existsSync(EXTRACTED_DB_PATH)) {
      const [srcStat, dstStat] = await Promise.all([stat(BUNDLED_GZ_PATH), stat(EXTRACTED_DB_PATH)]);
      if (dstStat.size > 0 && dstStat.mtimeMs >= srcStat.mtimeMs) {
        return EXTRACTED_DB_PATH;
      }
    }
    return extractGzipToTmp(await readFile(BUNDLED_GZ_PATH));
  }

  const remoteUrl = process.env.DICTIONARY_SQLITE_URL?.trim();
  if (remoteUrl) {
    if (existsSync(EXTRACTED_DB_PATH)) {
      const dstStat = await stat(EXTRACTED_DB_PATH);
      if (dstStat.size > 0) {
        return EXTRACTED_DB_PATH;
      }
    }
    const response = await axios.get<ArrayBuffer>(remoteUrl, {
      responseType: 'arraybuffer',
      timeout: 30_000,
    });
    const buffer = Buffer.from(response.data);
    if (remoteUrl.toLowerCase().includes('.gz')) {
      return extractGzipToTmp(buffer);
    }
    await writeFileAtomically(EXTRACTED_DB_PATH, buffer);
    return EXTRACTED_DB_PATH;
  }

  return null;
}

async function openDatabase(): Promise<SqliteDatabase | null> {
  const sqlite = loadNodeSqlite();
  if (!sqlite) return null;

  const generation = openGeneration;
  try {
    const dbPath = await resolveDatabaseFilePath();
    if (!dbPath || generation !== openGeneration) return null;
    const db = new sqlite.DatabaseSync(dbPath, { readOnly: true });
    if (generation !== openGeneration) {
      try {
        db.close();
      } catch {
        // Ignore close errors if closed during open race.
      }
      return null;
    }
    activeDb = db;
    return db;
  } catch (error) {
    retryAfter = Date.now() + RETRY_COOLDOWN_MS;
    dbPromise = undefined;
    logger.warn(
      `Failed to open SQLite dictionary: ${error instanceof Error ? error.message : String(error)}`,
    );
    return null;
  }
}

async function getDatabase(): Promise<SqliteDatabase | null> {
  if (activeDb) return activeDb;
  if (Date.now() < retryAfter) return null;
  return (dbPromise ??= openDatabase());
}

export async function suggestSqliteWords(
  query: string,
  limit = 5,
): Promise<SuggestionItem[]> {
  const clean = query.trim().toLowerCase();
  if (!clean || limit <= 0) return [];
  const upperBound = prefixUpperBound(clean);
  if (!upperBound) return [];

  const db = await getDatabase();
  if (!db) return [];

  try {
    const stmt = db.prepare(
      `
      SELECT word, pos
      FROM words
      WHERE word >= ? AND word < ?
      ORDER BY (word = ?) DESC, (ipa IS NOT NULL) DESC, length(word) ASC, meaning_count DESC, word ASC
      LIMIT ?
      `,
    );
    const rows = stmt.all(clean, upperBound, clean, limit);
    return rows
      .map((row) => ({
        word: typeof row.word === 'string' ? row.word : '',
        pos: mapSqlitePos(row.pos),
      }))
      .filter((item) => item.word.length > 0);
  } catch (error) {
    logger.warn(
      `SQLite suggest query failed for "${clean}": ${error instanceof Error ? error.message : String(error)}`,
    );
    return [];
  }
}

export async function lookupSqliteWord(word: string): Promise<OnlineLookupResult | null> {
  const clean = word.trim().toLowerCase();
  if (!clean) return null;

  const db = await getDatabase();
  if (!db) return null;

  try {
    const wordRow = db
      .prepare('SELECT id, word, ipa, pos FROM words WHERE word = ? LIMIT 1')
      .get(clean);
    if (!wordRow || typeof wordRow.id !== 'number') {
      return null;
    }

    const meaningRows = db
      .prepare('SELECT pos, definition, example FROM meanings WHERE word_id = ? ORDER BY id ASC')
      .all(wordRow.id);

    const meanings: OnlineLookupMeaningItem[] = [];
    for (const row of meaningRows) {
      const definition = typeof row.definition === 'string' ? row.definition.trim() : '';
      if (!definition) continue;
      const pos = mapSqlitePos(row.pos ?? wordRow.pos);
      const example =
        typeof row.example === 'string' && row.example.trim().length > 0
          ? row.example.trim()
          : null;
      meanings.push({ definition, pos, example });
    }

    if (meanings.length === 0) {
      return null;
    }

    const meaningsByPos: Record<string, Array<{ definition: string; example?: string | null }>> =
      Object.create(null);
    const posSet = new Set<string>();
    for (const item of meanings) {
      const pos = item.pos || 'Từ vựng';
      posSet.add(pos);
      (meaningsByPos[pos] ??= []).push({
        definition: item.definition,
        example: item.example,
      });
    }

    const availablePos = Array.from(posSet);
    return {
      word: clean,
      phonetic: typeof wordRow.ipa === 'string' ? wordRow.ipa.trim() : '',
      partOfSpeech: availablePos[0] || 'Từ vựng',
      meanings,
      meaningsByPos,
      availablePos,
      audioUrl: '',
    };
  } catch (error) {
    logger.warn(
      `SQLite lookup query failed for "${clean}": ${error instanceof Error ? error.message : String(error)}`,
    );
    return null;
  }
}

export function closeSqliteDictionary(): void {
  openGeneration += 1;
  if (activeDb) {
    try {
      activeDb.close();
    } catch {
      // Ignore close errors during teardown.
    }
    activeDb = null;
  }
  dbPromise = undefined;
  retryAfter = 0;
}
