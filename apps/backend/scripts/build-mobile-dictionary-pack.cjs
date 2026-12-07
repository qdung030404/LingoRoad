#!/usr/bin/env node
'use strict';

/**
 * Hợp nhất dữ liệu từ điển Anh–Việt (dictionary-en.db.gz + en-vi.json.gz) thành
 * 1 tệp SQLite tối ưu hỗ trợ tra cứu song chiều Anh ↔ Việt (FTS5 contentless + aliases)
 * và tạo tệp manifest.json kèm SHA-256 để phân phối lên Azure Blob Storage cho Mobile.
 *
 * Usage:
 *   node apps/backend/scripts/build-mobile-dictionary-pack.cjs [--version v1] [--out-dir <dir>]
 */

const crypto = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const zlib = require('node:zlib');
const { DatabaseSync } = require('node:sqlite');

const POS_LABEL_MAP = {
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
  NOUN: 'Danh từ',
  VERB: 'Động từ',
  ADJ: 'Tính từ',
  ADJECTIVE: 'Tính từ',
  ADV: 'Trạng từ',
  ADVERB: 'Trạng từ',
  PREP: 'Giới từ',
  PREPOSITION: 'Giới từ',
  CONJ: 'Liên từ',
  CONJUNCTION: 'Liên từ',
  PRON: 'Đại từ',
  PRONOUN: 'Đại từ',
  INTJ: 'Thán từ',
  INTERJECTION: 'Thán từ',
  PHRASE: 'Cụm từ',
};

const MORPH_PATTERNS = [
  /^(?:(?:dạng|thể|hình thái|ngôi)\s+)?(?:số nhiều|quá khứ(?:\s+đơn)?(?:\s+và\s+quá khứ phân từ)?|quá khứ phân từ|phân từ quá khứ|phân từ hiện tại|hiện tại phân từ|danh động từ|ngôi thứ ba số ít|so sánh hơn|so sánh nhất|dạng khác|biến thể|dạng)\s+(?:hiện tại\s+)?(?:(?:của(?:\s+(?:từ|động từ|danh từ|tính từ|trạng từ))?)|từ)\s+["'«“]?([a-zA-Z][a-zA-Z'-]{0,39})["'»”]?\.?$/i,
  /^(?:(?:simple\s+)?past(?:\s+tense)?(?:\s+and\s+past\s+participle)?|past\s+participle|present\s+participle|plural|third[- ]person\s+singular(?:\s+(?:simple\s+)?present(?:\s+indicative)?)?|comparative|superlative|inflection|gerund)\s+(?:form\s+)?of\s+["'«“]?([a-zA-Z][a-zA-Z'-]{0,39})["'»”]?\.?$/i,
];

function parseArgs(argv) {
  let version = 'v1';
  let outDir = path.resolve(__dirname, '..', 'media', 'dictionary', 'packs');
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === '--version' && argv[i + 1]) {
      version = argv[i + 1].trim();
      i += 1;
    } else if (arg.startsWith('--version=')) {
      version = arg.slice('--version='.length).trim();
    } else if (arg === '--out-dir' && argv[i + 1]) {
      outDir = path.resolve(process.cwd(), argv[i + 1].trim());
      i += 1;
    } else if (arg.startsWith('--out-dir=')) {
      outDir = path.resolve(process.cwd(), arg.slice('--out-dir='.length).trim());
    }
  }
  if (!/^v[0-9]+(?:\.[0-9]+)*$/.test(version)) {
    throw new Error(`Invalid --version "${version}". Expected format like "v1" or "v1.1".`);
  }
  return { version, outDir };
}

function mapPos(raw) {
  if (typeof raw !== 'string') return 'Từ vựng';
  const trimmed = raw.trim();
  if (!trimmed) return 'Từ vựng';
  const upper = trimmed.toUpperCase();
  if (Object.prototype.hasOwnProperty.call(POS_LABEL_MAP, upper)) {
    return POS_LABEL_MAP[upper];
  }
  return trimmed;
}

function foldVietnamese(input) {
  return String(input || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[đĐ]/g, 'd')
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}

function cleanText(input, maxLen = 600) {
  if (typeof input !== 'string') return '';
  const compact = input.replace(/\s+/g, ' ').trim();
  return compact.length > maxLen ? compact.slice(0, maxLen).trim() : compact;
}

function extractMorphRoot(definitions, word) {
  const nonEmpty = definitions.map((d) => d.trim()).filter(Boolean);
  if (nonEmpty.length === 0 || nonEmpty.length > 3) return null;
  let root = null;
  for (const def of nonEmpty) {
    if (def.length > 80) return null;
    let matched = null;
    for (const pattern of MORPH_PATTERNS) {
      const m = def.match(pattern);
      if (m && m[1]) {
        matched = m[1].trim().toLowerCase();
        break;
      }
    }
    if (!matched || matched === word) return null;
    if (root && root !== matched) return null;
    root = matched;
  }
  return root;
}

function pickIpa(primary, secondary) {
  const candidates = [primary, secondary]
    .map((v) => (typeof v === 'string' ? v.trim() : ''))
    .filter(Boolean);
  return candidates.find((v) => v.startsWith('/') && v.endsWith('/')) || candidates[0] || null;
}

function buildPack() {
  const { version, outDir } = parseArgs(process.argv.slice(2));
  const dictDir = path.resolve(__dirname, '..', 'src', 'modules', 'vocabulary', 'dictionary');
  const sqliteGzPath = path.join(dictDir, 'dictionary-en.db.gz');
  const wiktGzPath = path.join(dictDir, 'en-vi.json.gz');

  if (!fs.existsSync(sqliteGzPath)) {
    throw new Error(`Missing source SQLite dictionary: ${sqliteGzPath}`);
  }
  if (!fs.existsSync(wiktGzPath)) {
    throw new Error(`Missing source Wiktionary JSON dictionary: ${wiktGzPath}`);
  }

  const rawSql = zlib.gunzipSync(fs.readFileSync(sqliteGzPath));
  const wikt = JSON.parse(zlib.gunzipSync(fs.readFileSync(wiktGzPath)).toString('utf8'));
  const wiktEntries = wikt.entries || {};
  const wiktAliases = wikt.aliases || {};

  const srcTmp = path.join(os.tmpdir(), `lingoroad-pack-src-${process.pid}.db`);
  const dstTmp = path.join(os.tmpdir(), `lingoroad-pack-dst-${process.pid}.db`);

  let src;
  let dst;
  try {
    fs.writeFileSync(srcTmp, rawSql);
    src = new DatabaseSync(srcTmp, { readOnly: true });
    if (fs.existsSync(dstTmp)) fs.unlinkSync(dstTmp);
    dst = new DatabaseSync(dstTmp);

    dst.exec(`
      PRAGMA page_size = 4096;
      PRAGMA journal_mode = OFF;
      PRAGMA synchronous = OFF;
      PRAGMA temp_store = MEMORY;

      CREATE TABLE meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );

      CREATE TABLE words (
        id INTEGER PRIMARY KEY,
        word TEXT NOT NULL UNIQUE,
        ipa TEXT,
        pos TEXT,
        short_meaning TEXT,
        meaning_count INTEGER NOT NULL DEFAULT 0,
        source TEXT NOT NULL DEFAULT 'sqlite'
      );

      CREATE TABLE meanings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        word_id INTEGER NOT NULL,
        pos TEXT,
        definition TEXT NOT NULL,
        example_en TEXT,
        example_vi TEXT,
        FOREIGN KEY (word_id) REFERENCES words(id)
      );

      CREATE TABLE aliases (
        form TEXT PRIMARY KEY,
        root_word TEXT NOT NULL
      );

      CREATE VIRTUAL TABLE meanings_fts USING fts5(
        def_fold,
        content='',
        tokenize='unicode61 remove_diacritics 0'
      );
    `);

    const srcWords = src.prepare('SELECT id, word, ipa, pos, meaning_count FROM words').all();
    const srcMeanings = src
      .prepare('SELECT word_id, pos, definition, example FROM meanings ORDER BY word_id ASC, id ASC')
      .all();

    const meaningsByWordId = new Map();
    for (const row of srcMeanings) {
      let bucket = meaningsByWordId.get(row.word_id);
      if (!bucket) {
        bucket = [];
        meaningsByWordId.set(row.word_id, bucket);
      }
      bucket.push(row);
    }

    const insertWord = dst.prepare(
      'INSERT INTO words (word, ipa, pos, short_meaning, meaning_count, source) VALUES (?, ?, ?, ?, ?, ?)',
    );
    const insertMeaning = dst.prepare(
      'INSERT INTO meanings (word_id, pos, definition, example_en, example_vi) VALUES (?, ?, ?, ?, ?)',
    );
    const insertFts = dst.prepare(
      'INSERT INTO meanings_fts (rowid, def_fold) VALUES (?, ?)',
    );
    const insertAlias = dst.prepare(
      'INSERT OR IGNORE INTO aliases (form, root_word) VALUES (?, ?)',
    );
    const insertMeta = dst.prepare('INSERT INTO meta (key, value) VALUES (?, ?)');

    const wordToId = new Map();
    const morphCandidates = [];
    let wordCount = 0;
    let meaningCount = 0;
    let aliasCount = 0;

    dst.exec('BEGIN');

    for (const row of srcWords) {
      const key = String(row.word || '').trim().toLowerCase();
      if (!key || wordToId.has(key)) continue;

      const sqlMeanings = meaningsByWordId.get(row.id) || [];
      const wiktEntry = Object.prototype.hasOwnProperty.call(wiktEntries, key)
        ? wiktEntries[key]
        : null;

      const combined = [];
      const seenDefs = new Set();

      if (wiktEntry && Array.isArray(wiktEntry.senses)) {
        for (const sense of wiktEntry.senses) {
          const def = cleanText(sense[1], 500);
          if (!def) continue;
          const pos = mapPos(sense[0]);
          const dedupeKey = `${pos.toLowerCase()}::${def.toLowerCase()}`;
          if (seenDefs.has(dedupeKey)) continue;
          seenDefs.add(dedupeKey);
          combined.push({
            pos,
            definition: def,
            exampleEn: cleanText(sense[2], 320) || null,
            exampleVi: cleanText(sense[3], 320) || null,
          });
        }
      }

      for (const m of sqlMeanings) {
        const def = cleanText(m.definition, 500);
        if (!def) continue;
        const pos = mapPos(m.pos ?? row.pos);
        const dedupeKey = `${pos.toLowerCase()}::${def.toLowerCase()}`;
        if (seenDefs.has(dedupeKey)) continue;
        seenDefs.add(dedupeKey);
        combined.push({
          pos,
          definition: def,
          exampleEn: cleanText(m.example, 320) || null,
          exampleVi: null,
        });
      }

      if (combined.length === 0) continue;

      const morphRoot = extractMorphRoot(
        combined.map((item) => item.definition),
        key,
      );
      if (morphRoot) {
        morphCandidates.push({ form: key, root: morphRoot });
      }

      const ipa = pickIpa(row.ipa, wiktEntry?.ipa);
      const firstPos = combined[0].pos;
      const shortMeaning = combined[0].definition.slice(0, 120);
      const source = wiktEntry ? 'merged' : 'sqlite';

      const info = insertWord.run(key, ipa, firstPos, shortMeaning, combined.length, source);
      const newWordId = Number(info.lastInsertRowid);
      wordToId.set(key, newWordId);
      wordCount += 1;

      for (const item of combined) {
        const mInfo = insertMeaning.run(
          newWordId,
          item.pos,
          item.definition,
          item.exampleEn,
          item.exampleVi,
        );
        const folded = foldVietnamese(item.definition);
        if (folded) {
          insertFts.run(Number(mInfo.lastInsertRowid), folded);
        }
        meaningCount += 1;
      }
    }

    for (const [rawKey, entry] of Object.entries(wiktEntries)) {
      const key = String(rawKey || '').trim().toLowerCase();
      if (!key || wordToId.has(key) || !entry || !Array.isArray(entry.senses)) continue;

      const senses = [];
      const seenDefs = new Set();
      for (const sense of entry.senses) {
        const def = cleanText(sense[1], 500);
        if (!def) continue;
        const pos = mapPos(sense[0]);
        const dedupeKey = `${pos.toLowerCase()}::${def.toLowerCase()}`;
        if (seenDefs.has(dedupeKey)) continue;
        seenDefs.add(dedupeKey);
        senses.push({
          pos,
          definition: def,
          exampleEn: cleanText(sense[2], 320) || null,
          exampleVi: cleanText(sense[3], 320) || null,
        });
      }
      if (senses.length === 0) continue;

      const ipa = pickIpa(entry.ipa, null);
      const firstPos = senses[0].pos;
      const shortMeaning = senses[0].definition.slice(0, 120);
      const info = insertWord.run(key, ipa, firstPos, shortMeaning, senses.length, 'wiktionary');
      const newWordId = Number(info.lastInsertRowid);
      wordToId.set(key, newWordId);
      wordCount += 1;

      for (const item of senses) {
        const mInfo = insertMeaning.run(
          newWordId,
          item.pos,
          item.definition,
          item.exampleEn,
          item.exampleVi,
        );
        const folded = foldVietnamese(item.definition);
        if (folded) {
          insertFts.run(Number(mInfo.lastInsertRowid), folded);
        }
        meaningCount += 1;
      }
    }

    for (const [rawForm, roots] of Object.entries(wiktAliases)) {
      const form = String(rawForm || '').trim().toLowerCase();
      if (!form || !Array.isArray(roots)) continue;
      const root = roots.find((candidate) => wordToId.has(String(candidate || '').trim().toLowerCase()));
      if (!root) continue;
      const cleanRoot = root.trim().toLowerCase();
      if (cleanRoot === form) continue;
      const info = insertAlias.run(form, cleanRoot);
      if (info.changes > 0) aliasCount += 1;
    }

    for (const candidate of morphCandidates) {
      if (!wordToId.has(candidate.root) || candidate.form === candidate.root) continue;
      const info = insertAlias.run(candidate.form, candidate.root);
      if (info.changes > 0) aliasCount += 1;
    }

    const builtAt = new Date().toISOString();
    insertMeta.run('version', version);
    insertMeta.run('schema_version', '1');
    insertMeta.run('word_count', String(wordCount));
    insertMeta.run('meaning_count', String(meaningCount));
    insertMeta.run('alias_count', String(aliasCount));
    insertMeta.run('built_at', builtAt);

    dst.exec('COMMIT');
    dst.exec(`
      CREATE INDEX idx_meanings_word_id ON meanings(word_id);
      INSERT INTO meanings_fts(meanings_fts) VALUES ('optimize');
      ANALYZE;
      VACUUM;
    `);

    src.close();
    src = undefined;
    dst.close();
    dst = undefined;

    fs.mkdirSync(outDir, { recursive: true });
    const filename = `dictionary-en-vi-${version}.db.gz`;
    const packPath = path.join(outDir, filename);
    const manifestPath = path.join(outDir, 'manifest.json');

    const rawBuf = fs.readFileSync(dstTmp);
    const gzBuf = zlib.gzipSync(rawBuf, { level: 9 });
    const sha256 = crypto.createHash('sha256').update(gzBuf).digest('hex');

    fs.writeFileSync(packPath, gzBuf);

    const manifest = {
      version,
      schemaVersion: 1,
      filename,
      blobKey: `dictionary/packs/${filename}`,
      compressedBytes: gzBuf.length,
      uncompressedBytes: rawBuf.length,
      sha256,
      wordCount,
      meaningCount,
      aliasCount,
      builtAt,
      attribution: {
        name: 'Wiktionary (Kaikki.org)',
        sourceUrl: 'https://vi.wiktionary.org/',
        licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/',
      },
    };
    fs.writeFileSync(manifestPath, `${JSON.stringify(manifest, null, 2)}\n`, 'utf8');

    console.log(
      `Built ${filename}: ${wordCount} words, ${meaningCount} meanings, ${aliasCount} aliases`,
    );
    console.log(
      `Raw: ${(rawBuf.length / 1048576).toFixed(2)} MB | Gzip: ${(gzBuf.length / 1048576).toFixed(2)} MB | SHA-256: ${sha256}`,
    );
    console.log(`Manifest: ${manifestPath}`);
  } finally {
    if (src) {
      try {
        src.close();
      } catch {}
    }
    if (dst) {
      try {
        dst.close();
      } catch {}
    }
    if (fs.existsSync(srcTmp)) fs.unlinkSync(srcTmp);
    if (fs.existsSync(dstTmp)) fs.unlinkSync(dstTmp);
  }
}

buildPack();
