#!/usr/bin/env node
'use strict';

/**
 * Extracts English -> Vietnamese dictionary entries from a multi-language
 * SQLite dump (e.g., dict.minhqnd.com dictionary.db) into a compact,
 * indexed SQLite file compressed with gzip for backend fallback usage.
 *
 * Usage:
 *   node apps/backend/scripts/build-english-sqlite-dictionary.cjs [input.db] [output.db.gz]
 */

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const zlib = require('node:zlib');
const { DatabaseSync } = require('node:sqlite');

const repoRoot = path.resolve(__dirname, '..', '..', '..');
const inputPath = path.resolve(process.argv[2] || path.join(repoRoot, 'dictionary.db'));
const outputGzPath = path.resolve(
  process.argv[3] ||
    path.join(repoRoot, 'apps', 'backend', 'src', 'modules', 'vocabulary', 'dictionary', 'dictionary-en.db.gz'),
);

if (!fs.existsSync(inputPath)) {
  console.error(`Input SQLite file not found: ${inputPath}`);
  process.exit(1);
}

const tempDbPath = path.join(os.tmpdir(), `lingoroad-build-dict-${process.pid}.db`);
if (fs.existsSync(tempDbPath)) fs.unlinkSync(tempDbPath);

const src = new DatabaseSync(inputPath, { readOnly: true });
const dst = new DatabaseSync(tempDbPath);

try {
  dst.exec(`
    PRAGMA page_size = 4096;
    PRAGMA journal_mode = OFF;
    PRAGMA synchronous = OFF;
    PRAGMA temp_store = MEMORY;

    CREATE TABLE words (
      id INTEGER PRIMARY KEY,
      word TEXT NOT NULL UNIQUE,
      ipa TEXT,
      pos TEXT,
      meaning_count INTEGER NOT NULL DEFAULT 0
    );

    CREATE TABLE meanings (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      word_id INTEGER NOT NULL,
      pos TEXT,
      definition TEXT NOT NULL,
      example TEXT,
      FOREIGN KEY (word_id) REFERENCES words(id)
    );
  `);

  const wordsRows = src
    .prepare(
      `
      SELECT
        w.id,
        lower(trim(w.word)) AS word,
        (
          SELECT p.ipa
          FROM pronunciations p
          WHERE p.word_id = w.id AND trim(p.ipa) != ''
          ORDER BY CASE WHEN p.ipa LIKE '/%/' THEN 0 ELSE 1 END, p.id ASC
          LIMIT 1
        ) AS ipa,
        (
          SELECT d.pos
          FROM word_definitions wd
          JOIN definitions d ON d.id = wd.definition_id
          WHERE wd.word_id = w.id
            AND d.definition_lang = 'vi'
            AND trim(d.definition) NOT IN ('', '.')
          ORDER BY wd.id ASC
          LIMIT 1
        ) AS pos,
        (
          SELECT COUNT(*)
          FROM word_definitions wd
          JOIN definitions d ON d.id = wd.definition_id
          WHERE wd.word_id = w.id
            AND d.definition_lang = 'vi'
            AND trim(d.definition) NOT IN ('', '.')
        ) AS meaning_count
      FROM words w
      WHERE w.lang_code = 'en'
        AND EXISTS (
          SELECT 1
          FROM word_definitions wd
          JOIN definitions d ON d.id = wd.definition_id
          WHERE wd.word_id = w.id
            AND d.definition_lang = 'vi'
            AND trim(d.definition) NOT IN ('', '.')
        )
      ORDER BY word ASC, w.id ASC
    `,
    )
    .all();

  const meaningsRows = src
    .prepare(
      `
      SELECT
        wd.word_id,
        d.pos,
        trim(d.definition) AS definition,
        NULLIF(trim(wd.example), '') AS example
      FROM word_definitions wd
      JOIN words w ON w.id = wd.word_id
      JOIN definitions d ON d.id = wd.definition_id
      WHERE w.lang_code = 'en'
        AND d.definition_lang = 'vi'
        AND trim(d.definition) NOT IN ('', '.')
      ORDER BY wd.word_id ASC, wd.id ASC
    `,
    )
    .all();

  const insertWord = dst.prepare(
    'INSERT OR IGNORE INTO words (id, word, ipa, pos, meaning_count) VALUES (?, ?, ?, ?, ?)',
  );
  const insertMeaning = dst.prepare(
    'INSERT INTO meanings (word_id, pos, definition, example) VALUES (?, ?, ?, ?)',
  );

  const validWordIds = new Set();
  dst.exec('BEGIN');
  for (const r of wordsRows) {
    if (!r.word || !/^[a-z]/i.test(r.word)) continue;
    const info = insertWord.run(r.id, r.word, r.ipa || null, r.pos || null, r.meaning_count || 0);
    if (info.changes > 0) {
      validWordIds.add(r.id);
    }
  }
  for (const m of meaningsRows) {
    if (!validWordIds.has(m.word_id)) continue;
    insertMeaning.run(m.word_id, m.pos || null, m.definition, m.example || null);
  }
  dst.exec('COMMIT');

  dst.exec(`
    CREATE INDEX idx_meanings_word_id ON meanings(word_id);
    ANALYZE;
    VACUUM;
  `);

  dst.close();
  src.close();

  fs.mkdirSync(path.dirname(outputGzPath), { recursive: true });
  const rawBuf = fs.readFileSync(tempDbPath);
  const gzBuf = zlib.gzipSync(rawBuf, { level: 9 });
  fs.writeFileSync(outputGzPath, gzBuf);

  console.log(`Built ${validWordIds.size} English words -> ${outputGzPath}`);
  console.log(
    `Raw SQLite: ${(rawBuf.length / 1024 / 1024).toFixed(2)} MB | Gzipped: ${(gzBuf.length / 1024 / 1024).toFixed(2)} MB`,
  );
} finally {
  try {
    src.close();
  } catch {}
  try {
    dst.close();
  } catch {}
  if (fs.existsSync(tempDbPath)) fs.unlinkSync(tempDbPath);
}
