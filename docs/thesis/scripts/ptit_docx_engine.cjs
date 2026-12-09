'use strict';

const fs = require('fs');
const path = require('path');
const docx = require('C:/Users/hunga/AppData/Roaming/npm/node_modules/docx');

const {
  Document,
  Paragraph,
  TextRun,
  Table,
  TableRow,
  TableCell,
  ImageRun,
  Header,
  Footer,
  AlignmentType,
  LevelFormat,
  InternalHyperlink,
  BookmarkStart,
  BookmarkEnd,
  TabStopType,
  LeaderType,
  SectionType,
  HeadingLevel,
  BorderStyle,
  WidthType,
  ShadingType,
  VerticalAlign,
  PageNumber,
  NumberFormat,
  LineRuleType,
  PageBorderDisplay,
  PageBorderOffsetFrom,
  PageBorderZOrder,
  TableLayoutType,
  UnderlineType,
} = docx;

// ============================================================================
// PTIT QĐ 449/QĐ-HV (09/03/2026) — Phụ lục 3 Constants
// ============================================================================
const PTIT_PAGE = {
  WIDTH: 11906,   // A4 portrait 210mm
  HEIGHT: 16838,  // A4 portrait 297mm
  MARGIN_TOP: 1134,    // 2.0 cm
  MARGIN_BOTTOM: 1134, // 2.0 cm
  MARGIN_RIGHT: 1134,  // 2.0 cm
  MARGIN_LEFT: 1701,   // 3.0 cm
  HEADER_DIST: 567,    // 1.0 cm
  FOOTER_DIST: 567,    // 1.0 cm
  CONTENT_WIDTH: 9071, // 11906 - 1701 - 1134 = 9071 DXA (~16.0 cm)
  CENTER_TAB: 4535,    // Math equation center tab
  FIRST_LINE_INDENT: 567, // 1.0 cm
};

const FONT = {
  ascii: 'Times New Roman',
  hAnsi: 'Times New Roman',
  cs: 'Times New Roman',
  eastAsia: 'Times New Roman',
};

const CM_TO_PX = 37.79527559055118; // 96 DPI (1 cm = 96 / 2.54 px)

const COLORS = {
  TEXT: '000000',
  NAVY: '000000',
  HEADER_BG: 'F2F2F2',
  STRIPE_BG: 'FFFFFF',
  CODE_BG: 'F7F7F7',
  BORDER: '000000',
  BORDER_ACCENT: '000000',
  RULE: '000000',
};

const THIN_CELL_BORDER = {
  style: BorderStyle.SINGLE,
  size: 4, // 0.5 pt
  color: COLORS.BORDER,
};

const TABLE_BORDERS = {
  top: THIN_CELL_BORDER,
  bottom: THIN_CELL_BORDER,
  left: THIN_CELL_BORDER,
  right: THIN_CELL_BORDER,
  insideHorizontal: THIN_CELL_BORDER,
  insideVertical: THIN_CELL_BORDER,
};

const CELL_BORDERS = {
  top: THIN_CELL_BORDER,
  bottom: THIN_CELL_BORDER,
  left: THIN_CELL_BORDER,
  right: THIN_CELL_BORDER,
};

const NO_BORDER = { style: BorderStyle.NONE, size: 0, color: 'auto' };
const NO_BORDERS = {
  top: NO_BORDER,
  bottom: NO_BORDER,
  left: NO_BORDER,
  right: NO_BORDER,
};
const NO_TABLE_BORDERS = {
  top: NO_BORDER,
  bottom: NO_BORDER,
  left: NO_BORDER,
  right: NO_BORDER,
  insideHorizontal: NO_BORDER,
  insideVertical: NO_BORDER,
};

const DEFAULT_CELL_MARGINS = { top: 80, bottom: 80, left: 110, right: 110 };

// ============================================================================
// Pure Utility Helpers
// ============================================================================
function toLowerRoman(num) {
  if (!Number.isFinite(num) || num <= 0) return String(num || '');
  const map = [
    [1000, 'm'], [900, 'cm'], [500, 'd'], [400, 'cd'],
    [100, 'c'], [90, 'xc'], [50, 'l'], [40, 'xl'],
    [10, 'x'], [9, 'ix'], [5, 'v'], [4, 'iv'], [1, 'i'],
  ];
  let n = Math.floor(num);
  let out = '';
  for (const [val, sym] of map) {
    while (n >= val) {
      out += sym;
      n -= val;
    }
  }
  return out;
}

function normalizeStr(s) {
  return String(s == null ? '' : s).replace(/\r\n/g, '\n').replace(/\r/g, '\n');
}

/**
 * Strip accidental leading markdown heading hashes and split text by newline
 * so that NO TextRun ever contains '\n' and NO raw '**' / '##' leaks into Word XML.
 */
function splitLinesClean(text) {
  const raw = normalizeStr(text);
  const lines = raw
    .split('\n')
    .map((line) => line.replace(/^\s*#{1,6}\s+/, '').trimEnd());
  const filtered = lines.filter((l, idx) => l.trim().length > 0 || lines.length === 1);
  return filtered.length > 0 ? filtered : [''];
}

/**
 * Insert Zero-Width Spaces (\u200B) at clean word/path boundaries inside long
 * CamelCase/PascalCase/path identifiers (>= 12 chars) in table cells so Word and
 * LibreOffice never wrap 1–2 orphan trailing characters like 'Controlle / r'.
 */
function softBreakIdentifiers(str) {
  return String(str == null ? '' : str).replace(/[A-Za-z0-9_./-]{12,}/g, (token) => {
    let out = token;
    // Allow breaking after '/' or '_' only when at least 3 alphanumeric chars follow
    out = out.replace(/([/_])(?=[A-Za-z0-9]{3})/g, '$1\u200B');
    // Break between lowercase/digit and PascalCase word (>= 3 chars) using lookahead so consecutive words all split
    out = out.replace(/([a-z0-9])(?=[A-Z][a-z]{2,})/g, '$1\u200B');
    // Break between uppercase acronym and PascalCase word (>= 3 chars)
    out = out.replace(/([A-Z]{2,})(?=[A-Z][a-z]{2,})/g, '$1\u200B');
    return out;
  });
}

/**
 * Insert Word Joiner (\u2060) right after decimal commas between digits
 * (e.g. '0,9', '67,1%', '0,431', '1,0') so Word and LibreOffice never split
 * decimal numbers across line breaks. Skip on headings/captions used for TOC matching.
 */
function protectDecimalBreaks(str) {
  return String(str == null ? '' : str).replace(/(\d),(?=\d)/g, '$1,\u2060');
}

const MATH_UPRIGHT_WORDS = new Set([
  'exp', 'log', 'ln', 'sin', 'cos', 'tan', 'min', 'max', 'argmax', 'argmin',
  'ReLU', 'LSTM', 'START', 'SE', 'KT', 'EAP', 'Overall', 'ReadAloud', 'FreeSpeech',
  'Content', 'Accuracy', 'Fluency', 'Prosody', 'Completeness', 'Vocabulary',
  'Grammar', 'Topic', 'Passed', 'Floor', 'Sum', 'Union', 'ForAll', 'AND',
  'in', 'out', 'intersect', 'floor', 'upper', 'lower', 'rem', 'prev', 'mem',
  'part', 'ra', 'fs', 'prior', 'test',
]);

function isSingleMathVar(s) {
  return /^(?:[A-Za-zθπσ]\u0302?)$/.test(s);
}

function findMatchingBrace(str, openIdx, openCh = '{', closeCh = '}') {
  let depth = 0;
  for (let i = openIdx; i < str.length; i++) {
    if (str[i] === openCh) depth++;
    else if (str[i] === closeCh) {
      depth--;
      if (depth === 0) return i;
    }
  }
  return -1;
}

/**
 * Render subscript/superscript content cleanly without leaking raw '_' or '^'.
 * Nested subscripts (e.g. 'i ∈ C_rem' inside argmax_{i ∈ C_rem}) render with a
 * slightly smaller subscript run so they appear visually nested and 100% '_' free.
 */
function emitScriptRuns(content, runBase, scriptKind, isFormulaMode) {
  const runs = [];
  const baseSize = runBase.size || 26;
  const scriptProp = scriptKind === 'super' ? { superScript: true } : { subScript: true };
  const nestedSize = Math.max(16, baseSize - 6);

  let idx = 0;
  while (idx < content.length) {
    const uPos = content.indexOf('_', idx);
    if (uPos < 0) {
      const chunk = content.slice(idx);
      if (chunk) {
        runs.push(...emitStyledMathChunk(chunk, { ...runBase, ...scriptProp }, isFormulaMode));
      }
      break;
    }
    const before = content.slice(idx, uPos);
    if (before) {
      runs.push(...emitStyledMathChunk(before, { ...runBase, ...scriptProp }, isFormulaMode));
    }
    if (content[uPos + 1] === '{') {
      const endBrace = findMatchingBrace(content, uPos + 1, '{', '}');
      if (endBrace > uPos + 1) {
        const inner = content.slice(uPos + 2, endBrace);
        runs.push(
          new TextRun({
            ...runBase,
            ...scriptProp,
            size: nestedSize,
            italics: isSingleMathVar(inner),
            text: inner,
          })
        );
        idx = endBrace + 1;
        continue;
      }
    }
    const m = content.slice(uPos + 1).match(/^([A-Za-z0-9θπσ+\-−]+)/);
    if (m) {
      const subTok = m[1];
      runs.push(
        new TextRun({
          ...runBase,
          ...scriptProp,
          size: nestedSize,
          italics: isSingleMathVar(subTok),
          text: subTok,
        })
      );
      idx = uPos + 1 + subTok.length;
    } else {
      idx = uPos + 1;
    }
  }
  return runs;
}

function emitStyledMathChunk(text, runBase, isFormulaMode) {
  if (!text) return [];
  if (!isFormulaMode) {
    const clean = text.replace(/²/g, '');
    if (text === '²') {
      return [new TextRun({ ...runBase, text: '2', superScript: true, italics: false })];
    }
    const italicize = runBase.subScript || runBase.superScript
      ? isSingleMathVar(clean)
      : runBase.italics;
    return [new TextRun({ ...runBase, text, italics: !!italicize })];
  }

  const tokens = text.match(/[A-Za-zθπσ]\u0302|[A-Za-z]+|[θπσ]|[^A-Za-zθπσ]+/g) || [text];
  const out = [];
  for (const tok of tokens) {
    if (tok.includes('²')) {
      const parts = tok.split('²');
      parts.forEach((p, i) => {
        if (p) out.push(...emitStyledMathChunk(p, runBase, true));
        if (i < parts.length - 1) {
          out.push(new TextRun({ ...runBase, text: '2', superScript: true, italics: false }));
        }
      });
      continue;
    }
    const isWord = /^[A-Za-zθπσ]/.test(tok);
    let italics = false;
    if (isWord) {
      if (MATH_UPRIGHT_WORDS.has(tok) || /^[A-Z]{2,}$/.test(tok)) {
        italics = false;
      } else {
        italics = true;
      }
    }
    out.push(new TextRun({ ...runBase, text: tok, italics }));
  }
  return out;
}

/**
 * Full mathematical expression renderer for block formulas (2.1..4.2).
 * Converts all _{...}, _x, ^{...}, ^(...), ^x, i*, and Unicode ² into true Word
 * subscript/superscript runs (<w:vertAlign w:val="subscript|superscript"/>).
 */
/**
 * Split multi-equation block formulas into clean centered lines so LibreOffice/Word
 * never wraps a trailing fragment like 'P) / 90' or '+ b_2)' onto a second line.
 * Respects explicit '\n' breaks first, then splits long (> 72 chars) lines at the
 * top-level '; ' closest to the midpoint (ignoring semicolons inside brackets).
 */
function splitFormulaLines(rawExpr, maxChars = 72) {
  const initialLines = normalizeStr(rawExpr)
    .split('\n')
    .map((line) => stripMarkdownPlain(line))
    .filter((line) => line.length > 0);
  if (initialLines.length === 0) return [''];

  const splitSingleLine = (line) => {
    if (line.length <= maxChars) return [line];
    const candidates = [];
    let depth = 0;
    for (let i = 0; i < line.length - 1; i++) {
      const ch = line[i];
      if (ch === '(' || ch === '[' || ch === '{') depth++;
      else if (ch === ')' || ch === ']' || ch === '}') depth = Math.max(0, depth - 1);
      else if (depth === 0 && ch === ';' && /\s/.test(line[i + 1])) {
        candidates.push(i);
      }
    }
    if (candidates.length === 0) return [line];

    const mid = line.length / 2;
    let bestIdx = candidates[0];
    let bestDist = Math.abs(bestIdx - mid);
    for (let k = 1; k < candidates.length; k++) {
      const d = Math.abs(candidates[k] - mid);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = candidates[k];
      }
    }

    const left = line.slice(0, bestIdx + 1).trim();
    const right = line.slice(bestIdx + 1).trim();
    if (!left || !right) return [line];

    const out = [];
    out.push(...(left.length > maxChars + 12 ? splitSingleLine(left) : [left]));
    out.push(...(right.length > maxChars + 12 ? splitSingleLine(right) : [right]));
    return out;
  };

  const result = [];
  for (const line of initialLines) {
    result.push(...splitSingleLine(line));
  }
  return result.length > 0 ? result : [''];
}

function buildFormulaRuns(expr, baseOpts = {}) {
  const { protectDecimals = true, ...styleOpts } = baseOpts;
  const raw = String(expr || '').replace(/\r|\n/g, ' ');
  const s = protectDecimals ? protectDecimalBreaks(raw) : raw;
  const runBase = {
    font: FONT,
    color: COLORS.TEXT,
    size: 26,
    bold: false,
    italics: false,
    ...styleOpts,
  };

  const runs = [];
  let i = 0;
  let plainBuf = '';

  const flushPlain = () => {
    if (plainBuf) {
      runs.push(...emitStyledMathChunk(plainBuf, runBase, true));
      plainBuf = '';
    }
  };

  while (i < s.length) {
    const ch = s[i];

    if (ch === '*' && plainBuf.endsWith('i') && (plainBuf.length === 1 || !/[A-Za-z]/.test(plainBuf[plainBuf.length - 2]))) {
      flushPlain();
      runs.push(new TextRun({ ...runBase, text: '*', superScript: true, italics: false }));
      i += 1;
      continue;
    }

    if (ch === '²') {
      flushPlain();
      runs.push(new TextRun({ ...runBase, text: '2', superScript: true, italics: false }));
      i += 1;
      continue;
    }

    if (ch === '_' || ch === '^') {
      const kind = ch === '_' ? 'sub' : 'super';
      flushPlain();
      if (s[i + 1] === '{') {
        const endIdx = findMatchingBrace(s, i + 1, '{', '}');
        if (endIdx > i + 1) {
          const inner = s.slice(i + 2, endIdx);
          runs.push(...emitScriptRuns(inner, runBase, kind, true));
          i = endIdx + 1;
          continue;
        }
      } else if (ch === '^' && s[i + 1] === '(') {
        const endIdx = findMatchingBrace(s, i + 1, '(', ')');
        if (endIdx > i + 1) {
          const inner = s.slice(i + 2, endIdx);
          runs.push(...emitScriptRuns(inner, runBase, kind, true));
          i = endIdx + 1;
          continue;
        }
      }
      const m = s.slice(i + 1).match(/^([A-Za-z0-9θπσ+\-−*]+)/);
      if (m) {
        runs.push(...emitScriptRuns(m[1], runBase, kind, true));
        i += 1 + m[1].length;
        continue;
      }
    }

    plainBuf += ch;
    i += 1;
  }

  flushPlain();
  return runs.length > 0 ? runs : [new TextRun({ ...runBase, text: '' })];
}

// Strict whitelist regex for inline math tokens in prose/tables — never touches SQL/code identifiers
const INLINE_MATH_TOKEN_RE =
  /(?<![A-Za-z0-9_/.])(?:(?:argmax|Sum|Union|∑|∏|⋃|⋂|[A-Za-zθπσ]\u0302?)_\{[^{}]+\}(?:\^(?:\{[^{}]+\}|\([^{}()]+?\)|[2T*]))?|(?:10|11|R|K|[A-Za-zθ]\u0302?)\^(?:\{[^{}]+\}|\([^{}()]+?\)|[25TC*])|(?:(?:P|Q|I|a|b|c|r|u|w|p\u0302?|z|m|q|h|x|y|s|e|E|C|N|M|W|L|S|D|R|t|θ\u0302?|∑|∏|⋃|⋂)_(?:t[-−]1|EAP|prior|test|prev|rem|max|min|KT|part|ra|fs|in|out|[ijtkmn012qvr])|Floor_k|part_t|n_mem|Overall_(?:ReadAloud|FreeSpeech)|Content_Overall)(?:\^(?:\([^{}()]+?\)|\{[^{}]+\}|[2*]))?|i\*)(?![A-Za-z0-9_/]|\.[A-Za-z0-9_])|\)\^(?:\{[^{}]+\}|\([^{}()]+?\)|[A-Za-z0-9*]+)|²/gu;

function buildMathAwareTextRuns(seg, runBase, { protectDecimals = true } = {}) {
  if (!seg) return [];
  if (!seg.includes('_') && !seg.includes('^') && !seg.includes('²')) {
    return [new TextRun({ ...runBase, text: seg })];
  }

  const runs = [];
  let lastIndex = 0;
  INLINE_MATH_TOKEN_RE.lastIndex = 0;
  let match;

  while ((match = INLINE_MATH_TOKEN_RE.exec(seg)) !== null) {
    if (match.index > lastIndex) {
      runs.push(new TextRun({ ...runBase, text: seg.slice(lastIndex, match.index) }));
    }
    const token = match[0];
    if (token === '²') {
      runs.push(new TextRun({ ...runBase, text: '2', superScript: true, italics: false }));
    } else {
      runs.push(
        ...buildFormulaRuns(token, {
          ...runBase,
          bold: !!runBase.bold,
          protectDecimals,
        })
      );
    }
    lastIndex = match.index + token.length;
  }

  if (lastIndex < seg.length) {
    runs.push(new TextRun({ ...runBase, text: seg.slice(lastIndex) }));
  }

  return runs.length > 0 ? runs : [new TextRun({ ...runBase, text: seg })];
}

/**
 * Parse inline **bold** safely if any slipped into JSON text; strips stray '**'.
 * Converts whitelisted mathematical subscripts/superscripts into true Word runs
 * without touching SQL table names or code identifiers. Never emits '\n'.
 */
function buildInlineRuns(line, baseOpts = {}) {
  const { enableInlineMath = true, protectDecimals = true, ...restOpts } = baseOpts;
  const rawLine = String(line || '').replace(/\r|\n/g, ' ');
  const cleanLine = protectDecimals ? protectDecimalBreaks(rawLine) : rawLine;
  const runBase = {
    font: FONT,
    color: COLORS.TEXT,
    size: 26,
    ...restOpts,
  };

  const renderSeg = (seg, extra = {}) => {
    const merged = { ...runBase, ...extra };
    return enableInlineMath
      ? buildMathAwareTextRuns(seg, merged, { protectDecimals })
      : [new TextRun({ ...merged, text: seg })];
  };

  if (!cleanLine.includes('**')) {
    const out = renderSeg(cleanLine);
    return out.length > 0 ? out : [new TextRun({ ...runBase, text: '' })];
  }

  const parts = cleanLine.split(/\*\*([^*]+)\*\*/g);
  const runs = [];
  for (let i = 0; i < parts.length; i++) {
    const seg = parts[i].replace(/\*\*/g, '');
    if (!seg) continue;
    if (i % 2 === 1) {
      runs.push(...renderSeg(seg, { bold: true }));
    } else {
      runs.push(...renderSeg(seg));
    }
  }
  return runs.length > 0 ? runs : [new TextRun({ ...runBase, text: '' })];
}

function stripMarkdownPlain(text) {
  return normalizeStr(text)
    .replace(/^\s*#{1,6}\s+/gm, '')
    .replace(/\*\*([^*]+)\*\*/g, '$1')
    .replace(/\*\*/g, '')
    .replace(/\n+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function dedupeNumberedTitle(number, title) {
  const num = String(number || '').trim();
  const t = stripMarkdownPlain(title || '');
  if (!num) return t;
  const escaped = num.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const re = new RegExp(`^${escaped}(?:[.:\\s–—-]+|$)`, 'i');
  if (re.test(t)) return t;
  return `${num} ${t}`.trim();
}

function dedupeCaption(kindLabel, number, caption) {
  const num = String(number || '').trim();
  const cap = stripMarkdownPlain(caption || '');
  if (!num) return cap;
  const escapedNum = num.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const prefixRe = new RegExp(
    `^(?:${kindLabel}|bảng|hình|sơ đồ)\\s+${escapedNum}\\s*[:.\\-–—]?\\s*`,
    'i'
  );
  const cleanedCap = cap.replace(prefixRe, '').trim();
  return `${kindLabel} ${num}: ${cleanedCap}`;
}

function formatSourceLine(source, fallbackText) {
  const raw = stripMarkdownPlain(source || '');
  if (!raw) return fallbackText;
  if (/^(nguồn|ghi chú)\s*[:–—-]/i.test(raw)) return raw;
  return `Nguồn: ${raw}`;
}

function makeBookmarkIdFactory() {
  const used = new Set();
  return function makeId(prefix, raw) {
    const slug = String(raw || '')
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/đ/g, 'd')
      .replace(/Đ/g, 'D')
      .replace(/[^A-Za-z0-9]+/g, '_')
      .replace(/^_+|_+$/g, '')
      .toLowerCase();
    let base = `${prefix}_${slug || 'item'}`.slice(0, 34);
    if (!/^[A-Za-z]/.test(base)) base = `bm_${base}`;
    let candidate = base;
    let counter = 2;
    while (used.has(candidate)) {
      candidate = `${base.slice(0, 34)}_${counter++}`;
    }
    used.add(candidate);
    return candidate;
  };
}

function computeDxaColumnWidths(colWidthsPct, colCount, totalWidth = PTIT_PAGE.CONTENT_WIDTH) {
  if (Array.isArray(colWidthsPct) && colWidthsPct.length === colCount) {
    const sumPct = colWidthsPct.reduce((a, b) => a + (Number(b) || 0), 0);
    if (sumPct > 0) {
      const widths = colWidthsPct.map((p) => Math.max(450, Math.round((Number(p) / sumPct) * totalWidth)));
      const currentSum = widths.reduce((a, b) => a + b, 0);
      widths[widths.length - 1] += totalWidth - currentSum;
      return widths;
    }
  }
  const base = Math.floor(totalWidth / colCount);
  const widths = Array(colCount).fill(base);
  widths[widths.length - 1] += totalWidth - base * colCount;
  return widths;
}

// ============================================================================
// Asset Image Loading (Exact aspect ratio from manifest or PNG IHDR header)
// ============================================================================
function readPngDimensions(buf) {
  // PNG signature: 89 50 4E 47 0D 0A 1A 0A, IHDR width at 16, height at 20
  if (buf.length >= 24 && buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47) {
    return {
      widthPx: buf.readUInt32BE(16),
      heightPx: buf.readUInt32BE(20),
    };
  }
  return null;
}

function loadAssetImage(assetName, manifest, repoRoot, requestedWidthCm, options = {}) {
  const { maxWidthCm = 15.8, maxHeightCm = 20.5 } = options;
  const assetsMap = (manifest && (manifest.assets || manifest)) || {};
  const entry = assetsMap[assetName] || null;

  const candidates = [];
  if (entry && entry.path) {
    candidates.push(path.isAbsolute(entry.path) ? entry.path : path.resolve(repoRoot, entry.path));
  }
  candidates.push(path.resolve(repoRoot, 'docs/thesis/assets', assetName));
  candidates.push(path.resolve(repoRoot, assetName));

  const filePath = candidates.find((p) => fs.existsSync(p));
  if (!filePath) {
    throw new Error(`Không tìm thấy tệp hình ảnh '${assetName}' (đã kiểm tra: ${candidates.join(', ')})`);
  }

  const data = fs.readFileSync(filePath);
  const ihdr = readPngDimensions(data);
  const widthPx = (entry && Number(entry.widthPx)) || (ihdr && ihdr.widthPx) || 1200;
  const heightPx = (entry && Number(entry.heightPx)) || (ihdr && ihdr.heightPx) || 800;
  const aspectRatio = widthPx / heightPx;

  let targetWidthCm = Math.min(Number(requestedWidthCm) || 14.0, maxWidthCm);
  let targetHeightCm = targetWidthCm / aspectRatio;

  if (targetHeightCm > maxHeightCm) {
    targetHeightCm = maxHeightCm;
    targetWidthCm = targetHeightCm * aspectRatio;
  }

  return {
    data,
    width: Math.max(40, Math.round(targetWidthCm * CM_TO_PX)),
    height: Math.max(40, Math.round(targetHeightCm * CM_TO_PX)),
    filePath,
  };
}

// ============================================================================
// Document Global Styles & Numbering
// ============================================================================
function createDocumentBaseOptions(options = {}) {
  const { bodySize = 26, lineSpacing = 276, paraBefore = 60, paraAfter = 60 } = options;

  return {
    styles: {
      default: {
        document: {
          run: {
            font: FONT,
            size: bodySize,
            color: COLORS.TEXT,
          },
          paragraph: {
            spacing: {
              before: paraBefore,
              after: paraAfter,
              line: lineSpacing,
              lineRule: LineRuleType.AUTO,
            },
          },
        },
        heading1: {
          run: {
            font: FONT,
            size: 28, // 14pt
            bold: true,
            color: COLORS.TEXT,
          },
          paragraph: {
            spacing: { before: 120, after: 180, line: lineSpacing, lineRule: LineRuleType.AUTO },
          },
        },
        heading2: {
          run: {
            font: FONT,
            size: bodySize,
            bold: true,
            color: COLORS.TEXT,
          },
          paragraph: {
            spacing: { before: 180, after: 80, line: lineSpacing, lineRule: LineRuleType.AUTO },
          },
        },
        heading3: {
          run: {
            font: FONT,
            size: bodySize,
            bold: true,
            italics: true,
            color: COLORS.TEXT,
          },
          paragraph: {
            spacing: { before: 140, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
          },
        },
        heading4: {
          run: {
            font: FONT,
            size: bodySize,
            italics: true,
            color: COLORS.TEXT,
          },
          paragraph: {
            spacing: { before: 100, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
          },
        },
        hyperlink: {
          run: {
            font: FONT,
            color: COLORS.TEXT,
            underline: { type: UnderlineType.NONE },
          },
        },
      },
      paragraphStyles: [
        {
          id: 'Heading1',
          name: 'Heading 1',
          basedOn: 'Normal',
          next: 'Normal',
          quickFormat: true,
          run: { font: FONT, size: 28, bold: true, color: COLORS.TEXT },
          paragraph: {
            spacing: { before: 120, after: 180, line: lineSpacing, lineRule: LineRuleType.AUTO },
            outlineLevel: 0,
          },
        },
        {
          id: 'Heading2',
          name: 'Heading 2',
          basedOn: 'Normal',
          next: 'Normal',
          quickFormat: true,
          run: { font: FONT, size: bodySize, bold: true, color: COLORS.TEXT },
          paragraph: {
            spacing: { before: 180, after: 80, line: lineSpacing, lineRule: LineRuleType.AUTO },
            outlineLevel: 1,
          },
        },
        {
          id: 'Heading3',
          name: 'Heading 3',
          basedOn: 'Normal',
          next: 'Normal',
          quickFormat: true,
          run: { font: FONT, size: bodySize, bold: true, italics: true, color: COLORS.TEXT },
          paragraph: {
            spacing: { before: 140, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
            outlineLevel: 2,
          },
        },
        {
          id: 'Heading4',
          name: 'Heading 4',
          basedOn: 'Normal',
          next: 'Normal',
          quickFormat: true,
          run: { font: FONT, size: bodySize, italics: true, color: COLORS.TEXT },
          paragraph: {
            spacing: { before: 100, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
            outlineLevel: 3,
          },
        },
        {
          id: 'ThesisFooter',
          name: 'Thesis Footer',
          basedOn: 'Normal',
          next: 'Normal',
          quickFormat: true,
          run: { font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT },
          paragraph: {
            spacing: { before: 80, after: 0, line: 240, lineRule: LineRuleType.AUTO },
          },
        },
      ],
    },
    numbering: {
      config: [
        {
          reference: 'ptit-bullets',
          levels: [
            {
              level: 0,
              format: LevelFormat.BULLET,
              text: '\u2013', // En-dash academic Vietnamese bullet
              alignment: AlignmentType.LEFT,
              style: {
                paragraph: { indent: { left: 720, hanging: 280 } },
                run: { font: FONT, size: bodySize, color: COLORS.TEXT },
              },
            },
          ],
        },
        {
          reference: 'ptit-bullets-tight',
          levels: [
            {
              level: 0,
              format: LevelFormat.BULLET,
              text: '\u2013',
              alignment: AlignmentType.LEFT,
              style: {
                paragraph: { indent: { left: 560, hanging: 260 } },
                run: { font: FONT, size: bodySize, color: COLORS.TEXT },
              },
            },
          ],
        },
        {
          reference: 'ptit-numbers',
          levels: [
            {
              level: 0,
              format: LevelFormat.DECIMAL,
              text: '%1.',
              alignment: AlignmentType.LEFT,
              style: {
                paragraph: { indent: { left: 720, hanging: 320 } },
                run: { font: FONT, size: bodySize, color: COLORS.TEXT },
              },
            },
          ],
        },
      ],
    },
  };
}

// ============================================================================
// Headers, Footers & Section Properties
// ============================================================================
function createEmptyHeader() {
  return new Header({
    children: [
      new Paragraph({
        spacing: { before: 0, after: 0 },
        children: [new TextRun({ text: '', font: FONT, size: 20 })],
      }),
    ],
  });
}

function createEmptyFooter() {
  return new Footer({
    children: [
      new Paragraph({
        spacing: { before: 0, after: 0 },
        children: [new TextRun({ text: '', font: FONT, size: 20 })],
      }),
    ],
  });
}

function createThesisHeader(leftText, rightText) {
  return new Header({
    children: [
      new Paragraph({
        alignment: AlignmentType.LEFT,
        spacing: { before: 0, after: 80, line: 240, lineRule: LineRuleType.AUTO },
        border: {
          bottom: { style: BorderStyle.SINGLE, size: 4, space: 4, color: COLORS.TEXT },
        },
        tabStops: [{ type: TabStopType.RIGHT, position: PTIT_PAGE.CONTENT_WIDTH }],
        children: [
          new TextRun({ text: leftText, font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT }),
          new TextRun({ text: `\t${rightText || ''}`, font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT }),
        ],
      }),
    ],
  });
}

function createThesisFooter(leftText) {
  return new Footer({
    children: [
      new Paragraph({
        style: 'ThesisFooter',
        alignment: AlignmentType.LEFT,
        spacing: { before: 80, after: 0, line: 240, lineRule: LineRuleType.AUTO },
        border: {
          top: { style: BorderStyle.SINGLE, size: 4, space: 4, color: COLORS.TEXT },
        },
        tabStops: [{ type: TabStopType.RIGHT, position: PTIT_PAGE.CONTENT_WIDTH }],
        children: [
          new TextRun({ text: leftText, font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT }),
          new TextRun({ text: '\t', font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT }),
          new TextRun({ children: [PageNumber.CURRENT], font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT }),
        ],
      }),
    ],
  });
}

function createSectionProperties({ pageBorder = null, pageNumbers = null, sectionType = SectionType.NEXT_PAGE } = {}) {
  const page = {
    size: {
      width: PTIT_PAGE.WIDTH,
      height: PTIT_PAGE.HEIGHT,
    },
    margin: {
      top: PTIT_PAGE.MARGIN_TOP,
      right: PTIT_PAGE.MARGIN_RIGHT,
      bottom: PTIT_PAGE.MARGIN_BOTTOM,
      left: PTIT_PAGE.MARGIN_LEFT,
      header: PTIT_PAGE.HEADER_DIST,
      footer: PTIT_PAGE.FOOTER_DIST,
    },
  };

  if (pageNumbers) {
    page.pageNumbers = pageNumbers;
  }

  if (pageBorder === 'double') {
    const edge = { style: BorderStyle.DOUBLE, size: 12, space: 24, color: COLORS.TEXT };
    page.borders = {
      pageBorders: {
        display: PageBorderDisplay.ALL_PAGES,
        offsetFrom: PageBorderOffsetFrom.PAGE,
        zOrder: PageBorderZOrder.FRONT,
      },
      pageBorderTop: edge,
      pageBorderBottom: edge,
      pageBorderLeft: edge,
      pageBorderRight: edge,
    };
  } else if (pageBorder === 'single') {
    const edge = { style: BorderStyle.SINGLE, size: 6, space: 24, color: COLORS.TEXT };
    page.borders = {
      pageBorders: {
        display: PageBorderDisplay.ALL_PAGES,
        offsetFrom: PageBorderOffsetFrom.PAGE,
        zOrder: PageBorderZOrder.FRONT,
      },
      pageBorderTop: edge,
      pageBorderBottom: edge,
      pageBorderLeft: edge,
      pageBorderRight: edge,
    };
  }

  const props = { page };
  if (sectionType) {
    props.type = sectionType;
  }
  return props;
}

// ============================================================================
// Primitive Paragraph & Table Builders
// ============================================================================
function makeBodyParagraphs(text, opts = {}) {
  const {
    size = 26,
    bold = false,
    italics = false,
    alignment = AlignmentType.JUSTIFIED,
    firstLine = PTIT_PAGE.FIRST_LINE_INDENT,
    spacing = { before: 60, after: 60, line: 276, lineRule: LineRuleType.AUTO },
    indentLeft = 0,
    keepNext = false,
  } = opts;

  const lines = splitLinesClean(text);
  return lines.map(
    (line) =>
      new Paragraph({
        alignment,
        keepNext,
        indent: {
          ...(firstLine ? { firstLine } : {}),
          ...(indentLeft ? { left: indentLeft } : {}),
        },
        spacing,
        children: buildInlineRuns(line, { size, bold, italics }),
      })
  );
}

function wrapBookmarkChildren(bookmarkId, runs, allocBookmarkNum) {
  const arr = Array.isArray(runs) ? runs : [runs];
  if (!bookmarkId || typeof allocBookmarkNum !== 'function') return arr;
  const linkId = allocBookmarkNum();
  return [new BookmarkStart(bookmarkId, linkId), ...arr, new BookmarkEnd(linkId)];
}

function makeMajorHeading(text, bookmarkId, opts = {}) {
  const { alignment = AlignmentType.CENTER, size = 28, spacingAfter = 180, allocBookmarkNum } = opts;
  const cleanText = stripMarkdownPlain(text).toUpperCase();
  const run = new TextRun({
    text: cleanText,
    font: FONT,
    size,
    bold: true,
    color: COLORS.TEXT,
  });

  return new Paragraph({
    heading: HeadingLevel.HEADING_1,
    alignment,
    keepNext: true,
    spacing: { before: 80, after: spacingAfter, line: 276, lineRule: LineRuleType.AUTO },
    children: wrapBookmarkChildren(bookmarkId, [run], allocBookmarkNum),
  });
}

function makeBorderlessTable(rowsData, colWidths, cellOpts = {}) {
  const { cellMargins = { top: 45, bottom: 45, left: 60, right: 60 } } = cellOpts;
  const totalWidth = colWidths.reduce((a, b) => a + b, 0);

  return new Table({
    width: { size: totalWidth, type: WidthType.DXA },
    columnWidths: colWidths,
    layout: TableLayoutType.FIXED,
    borders: NO_TABLE_BORDERS,
    rows: rowsData.map(
      (cells) =>
        new TableRow({
          cantSplit: true,
          children: cells.map((cellSpec, idx) => {
            const paragraphs = Array.isArray(cellSpec)
              ? cellSpec
              : [
                  new Paragraph({
                    alignment: cellSpec.alignment || AlignmentType.LEFT,
                    spacing: cellSpec.spacing || { before: 20, after: 20, line: 260, lineRule: LineRuleType.AUTO },
                    children: buildInlineRuns(cellSpec.text || '', {
                      size: cellSpec.size || 26,
                      bold: !!cellSpec.bold,
                      italics: !!cellSpec.italics,
                    }),
                  }),
                ];
            return new TableCell({
              width: { size: colWidths[idx], type: WidthType.DXA },
              borders: NO_BORDERS,
              margins: cellMargins,
              verticalAlign: VerticalAlign.TOP,
              children: paragraphs,
            });
          }),
        })
    ),
  });
}

function makeDataTable({ headers, rows, colWidthsPct, fontSize = null, colAlignments = null, softBreak = true }) {
  const colCount = Math.max(
    Array.isArray(headers) ? headers.length : 0,
    ...(Array.isArray(rows) ? rows.map((r) => (Array.isArray(r) ? r.length : 0)) : [0])
  );
  if (colCount === 0) return null;

  const colWidths = computeDxaColumnWidths(colWidthsPct, colCount, PTIT_PAGE.CONTENT_WIDTH);
  const effectiveFontSize = fontSize || (colCount >= 5 ? 23 : 24); // 11.5pt for dense 5-6 cols, 12pt standard
  const tableRows = [];

  if (Array.isArray(headers) && headers.length > 0) {
    tableRows.push(
      new TableRow({
        tableHeader: true,
        cantSplit: true,
        children: colWidths.map((w, cIdx) => {
          const rawHeader = headers[cIdx] != null ? String(headers[cIdx]) : '';
          const hLines = splitLinesClean(softBreak ? softBreakIdentifiers(rawHeader) : rawHeader);
          return new TableCell({
            width: { size: w, type: WidthType.DXA },
            borders: CELL_BORDERS,
            shading: { fill: COLORS.HEADER_BG, type: ShadingType.CLEAR },
            margins: DEFAULT_CELL_MARGINS,
            verticalAlign: VerticalAlign.CENTER,
            children: hLines.map(
              (line) =>
                new Paragraph({
                  alignment: AlignmentType.CENTER,
                  spacing: { before: 30, after: 30, line: 240, lineRule: LineRuleType.AUTO },
                  children: buildInlineRuns(line, { size: effectiveFontSize, bold: true }),
                })
            ),
          });
        }),
      })
    );
  }

  const isSpecTable =
    colCount === 2 &&
    Array.isArray(headers) &&
    /^hạng mục$/i.test(String(headers[0] || '').trim());

  for (let rIdx = 0; rIdx < (rows || []).length; rIdx++) {
    const row = rows[rIdx] || [];
    const fill = 'FFFFFF';
    tableRows.push(
      new TableRow({
        cantSplit: true,
        children: colWidths.map((w, cIdx) => {
          const val = row[cIdx] != null ? String(row[cIdx]) : '';
          const cLines = splitLinesClean(val);
          // Narrow first column (IDs / STT / code) centers nicely; wider narrative columns left-align
          const isShortCodeCol = cIdx === 0 && w <= 1350 && cLines.every((l) => l.length <= 16);
          const isNumericCell =
            cIdx > 0 && w <= 1650 && cLines.length === 1 && /^[\d.,±%+\-–—/<>=\s()a-zA-Z]{1,16}$/.test(cLines[0].trim()) && /\d/.test(cLines[0]);
          const explicitAlign = Array.isArray(colAlignments) ? colAlignments[cIdx] : null;
          const align = explicitAlign || (isShortCodeCol || isNumericCell ? AlignmentType.CENTER : AlignmentType.LEFT);

          return new TableCell({
            width: { size: w, type: WidthType.DXA },
            borders: CELL_BORDERS,
            shading: { fill, type: ShadingType.CLEAR },
            margins: DEFAULT_CELL_MARGINS,
            verticalAlign: VerticalAlign.TOP,
            children: cLines.map(
              (line) => {
                const displayLine = softBreak ? softBreakIdentifiers(line) : line;
                const isNumberedStep = cLines.length > 1 && /^\d+\.\s+/.test(line.trim());
                return new Paragraph({
                  alignment: align,
                  ...(isNumberedStep ? { indent: { left: 240, hanging: 240 } } : {}),
                  spacing: { before: 25, after: 25, line: 248, lineRule: LineRuleType.AUTO },
                  children: buildInlineRuns(displayLine, {
                    size: effectiveFontSize,
                    bold:
                      (isSpecTable && cIdx === 0) ||
                      (isShortCodeCol && cIdx === 0 && /^(MT|FR|NFR|UC|TC|N22DCPT)\d*/i.test(line.trim())),
                  }),
                });
              }
            ),
          });
        }),
      })
    );
  }

  return new Table({
    width: { size: PTIT_PAGE.CONTENT_WIDTH, type: WidthType.DXA },
    columnWidths: colWidths,
    layout: TableLayoutType.FIXED,
    borders: TABLE_BORDERS,
    rows: tableRows,
  });
}

function makeSignatureBlock(metadata, opts = {}) {
  const {
    dateText = metadata.signDate || 'TPHCM, ngày 05 tháng 12 năm 2026',
    roleTitle = 'ĐẠI DIỆN NHÓM SINH VIÊN',
    signerName = metadata.representative || 'Trần Quang Hùng',
  } = opts;

  const rightCellParagraphs = [
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 160, after: 40, line: 260, lineRule: LineRuleType.AUTO },
      children: [new TextRun({ text: dateText, font: FONT, size: 25, italics: true, color: COLORS.TEXT })],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 20, after: 20, line: 260, lineRule: LineRuleType.AUTO },
      children: [new TextRun({ text: roleTitle, font: FONT, size: 25, bold: true, color: COLORS.TEXT })],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 0, after: 640, line: 240, lineRule: LineRuleType.AUTO },
      children: [new TextRun({ text: '(Ký và ghi rõ họ tên)', font: FONT, size: 23, italics: true, color: COLORS.TEXT })],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 40, after: 40, line: 260, lineRule: LineRuleType.AUTO },
      children: [new TextRun({ text: signerName, font: FONT, size: 25, bold: true, color: COLORS.TEXT })],
    }),
  ];

  const leftEmpty = [
    new Paragraph({
      spacing: { before: 0, after: 0 },
      children: [new TextRun({ text: '', font: FONT, size: 24 })],
    }),
  ];

  return makeBorderlessTable([[leftEmpty, rightCellParagraphs]], [4471, 4600], {
    cellMargins: { top: 40, bottom: 40, left: 40, right: 40 },
  });
}

// ============================================================================
// Deterministic Outline Extractor (TOC, Tables, Figures + Unique Bookmarks)
// ============================================================================
function extractDocumentOutline(bundle) {
  const makeId = makeBookmarkIdFactory();
  const tocEntries = [];
  const tableEntries = [];
  const figureEntries = [];
  const abbrEntries = [];
  const blockBookmarks = new Map(); // block object ref -> bookmarkId
  const sectionBookmarks = new Map(); // section key/ref -> bookmarkId

  const rawAbbrs = [...((bundle.frontMatter && bundle.frontMatter.abbreviations) || [])]
    .map((row) => [
      stripMarkdownPlain(row[0] || ''),
      stripMarkdownPlain(row[1] || ''),
      stripMarkdownPlain(row[2] || ''),
    ])
    .filter((r) => r[0].length > 0)
    .sort((a, b) => a[0].localeCompare(b[0], 'en', { sensitivity: 'base' }));

  for (const [term, fullEn, meaningVi] of rawAbbrs) {
    abbrEntries.push({
      id: makeId('abbr', term),
      term,
      fullEn,
      meaningVi,
    });
  }

  function addFrontToc(key, title) {
    const bm = makeId('sec', key);
    sectionBookmarks.set(key, bm);
    tocEntries.push({
      id: bm,
      sectionKey: key,
      level: 1,
      label: stripMarkdownPlain(title).toUpperCase(),
      matchText: stripMarkdownPlain(title),
      isFrontRoman: true,
    });
    return bm;
  }

  addFrontToc('loi_cam_on', (bundle.frontMatter.acknowledgment && bundle.frontMatter.acknowledgment.title) || 'LỜI CẢM ƠN');
  addFrontToc('loi_cam_doan', (bundle.frontMatter.pledge && bundle.frontMatter.pledge.title) || 'LỜI CAM ĐOAN');
  addFrontToc('muc_luc', 'MỤC LỤC');
  addFrontToc('viet_tat', 'DANH MỤC CÁC KÝ HIỆU VÀ CHỮ VIẾT TẮT');
  addFrontToc('bang_hinh', 'DANH MỤC CÁC BẢNG, SƠ ĐỒ, HÌNH VẼ');

  const mainSections = [
    ...(bundle.introSections || []),
    ...(bundle.chapters || []),
    ...(bundle.conclusion ? [bundle.conclusion] : []),
    ...(bundle.references ? [bundle.references] : []),
    ...(bundle.appendices ? [bundle.appendices] : []),
  ];

  for (const sec of mainSections) {
    const secKey = sec.id || sec.title;
    const secBm = makeId('sec', secKey);
    sectionBookmarks.set(sec, secBm);
    sectionBookmarks.set(secKey, secBm);

    tocEntries.push({
      id: secBm,
      sectionKey: secKey,
      sectionId: sec.id || secKey,
      level: 1,
      label: stripMarkdownPlain(sec.title).toUpperCase(),
      matchText: stripMarkdownPlain(sec.title),
      isFrontRoman: false,
      isSectionStart: true,
    });

    for (const blk of sec.blocks || []) {
      if (!blk || !blk.type) continue;
      if (blk.type === 'h2') {
        const text = dedupeNumberedTitle(blk.number, blk.title);
        const bm = makeId('h2', `${secKey}_${blk.number || text}`);
        blockBookmarks.set(blk, bm);
        tocEntries.push({
          id: bm,
          sectionId: sec.id || secKey,
          level: 2,
          label: text,
          matchText: text,
          isFrontRoman: false,
        });
      } else if (blk.type === 'h3') {
        const text = dedupeNumberedTitle(blk.number, blk.title);
        const bm = makeId('h3', `${secKey}_${blk.number || text}`);
        blockBookmarks.set(blk, bm);
        tocEntries.push({
          id: bm,
          sectionId: sec.id || secKey,
          level: 3,
          label: text,
          matchText: text,
          isFrontRoman: false,
        });
      } else if (blk.type === 'table' && blk.number && !blk.unnumbered) {
        const captionBody = dedupeCaption('Bảng', blk.number, blk.caption);
        const listLabel = captionBody.replace(/^Bảng\s+/i, 'BẢNG ');
        const bm = makeId('tbl', blk.number);
        blockBookmarks.set(blk, bm);
        tableEntries.push({
          id: bm,
          sectionId: sec.id || secKey,
          number: String(blk.number),
          label: listLabel,
          matchText: captionBody,
        });
      } else if (blk.type === 'figure' && blk.number && !blk.unnumbered) {
        const captionBody = dedupeCaption('Hình', blk.number, blk.caption);
        const listLabel = captionBody.replace(/^Hình\s+/i, 'HÌNH ');
        const bm = makeId('fig', blk.number);
        blockBookmarks.set(blk, bm);
        figureEntries.push({
          id: bm,
          sectionId: sec.id || secKey,
          number: String(blk.number),
          label: listLabel,
          matchText: captionBody,
        });
      }
    }
  }

  return {
    tocEntries,
    tableEntries,
    figureEntries,
    abbrEntries,
    blockBookmarks,
    sectionBookmarks,
  };
}

// ============================================================================
// Block Renderer (Shared across Main Thesis & Summary Report)
// ============================================================================
function renderBlocks(blocks, ctx) {
  const {
    manifest,
    repoRoot,
    blockBookmarks = new Map(),
    allocBookmarkNum,
    bodySize = 26,
    lineSpacing = 276,
    paraBefore = 60,
    paraAfter = 60,
    figureScale = 1.0,
    bulletRef = 'ptit-bullets',
    tableFontSize = null,
    maxFigureHeightCm = 20.5,
  } = ctx;

  const out = [];
  const bodySpacing = { before: paraBefore, after: paraAfter, line: lineSpacing, lineRule: LineRuleType.AUTO };

  for (const blk of blocks || []) {
    if (!blk || !blk.type) continue;

    switch (blk.type) {
      case 'h2': {
        const text = dedupeNumberedTitle(blk.number, blk.title);
        const bm = blockBookmarks.get(blk);
        const run = new TextRun({ text, font: FONT, size: bodySize, bold: true, color: COLORS.TEXT });
        out.push(
          new Paragraph({
            heading: HeadingLevel.HEADING_2,
            alignment: AlignmentType.LEFT,
            keepNext: true,
            spacing: { before: 180, after: 80, line: lineSpacing, lineRule: LineRuleType.AUTO },
            children: wrapBookmarkChildren(bm, [run], allocBookmarkNum),
          })
        );
        break;
      }

      case 'h3': {
        const text = dedupeNumberedTitle(blk.number, blk.title);
        const bm = blockBookmarks.get(blk);
        const run = new TextRun({
          text,
          font: FONT,
          size: bodySize,
          bold: true,
          italics: true,
          color: COLORS.TEXT,
        });
        out.push(
          new Paragraph({
            heading: HeadingLevel.HEADING_3,
            alignment: AlignmentType.LEFT,
            keepNext: true,
            spacing: { before: 140, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
            children: wrapBookmarkChildren(bm, [run], allocBookmarkNum),
          })
        );
        break;
      }

      case 'h4': {
        const text = dedupeNumberedTitle(blk.number, blk.title);
        out.push(
          new Paragraph({
            heading: HeadingLevel.HEADING_4,
            alignment: AlignmentType.LEFT,
            keepNext: true,
            indent: { left: 284 },
            spacing: { before: 100, after: 50, line: lineSpacing, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text, font: FONT, size: bodySize, italics: true, color: COLORS.TEXT })],
          })
        );
        break;
      }

      case 'subhead': {
        const text = blk.number ? dedupeNumberedTitle(`${blk.number}.`, blk.title) : stripMarkdownPlain(blk.title || blk.text || '');
        out.push(
          new Paragraph({
            alignment: AlignmentType.LEFT,
            keepNext: true,
            spacing: { before: 140, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
            children: buildInlineRuns(text, { size: bodySize, bold: true, protectDecimals: false }),
          })
        );
        break;
      }

      case 'p': {
        const isInternalSubhead = !!(blk.keepNext && blk.bold && blk.noIndent);
        const paragraphs = makeBodyParagraphs(blk.text || '', {
          size: bodySize,
          spacing: isInternalSubhead
            ? { before: 140, after: 55, line: lineSpacing, lineRule: LineRuleType.AUTO }
            : bodySpacing,
          bold: !!blk.bold,
          italics: !!blk.italics,
          keepNext: !!blk.keepNext,
          alignment: blk.align === 'center' ? AlignmentType.CENTER : AlignmentType.JUSTIFIED,
          firstLine: blk.noIndent || blk.align === 'center' ? 0 : PTIT_PAGE.FIRST_LINE_INDENT,
        });
        out.push(...paragraphs);
        break;
      }

      case 'bullets': {
        for (const item of blk.items || []) {
          const lines = splitLinesClean(item);
          lines.forEach((line, lIdx) => {
            if (lIdx === 0) {
              out.push(
                new Paragraph({
                  numbering: { reference: bulletRef, level: 0 },
                  alignment: AlignmentType.JUSTIFIED,
                  spacing: { before: 40, after: 45, line: lineSpacing, lineRule: LineRuleType.AUTO },
                  children: buildInlineRuns(line, { size: bodySize }),
                })
              );
            } else {
              out.push(
                new Paragraph({
                  indent: { left: 720 },
                  alignment: AlignmentType.JUSTIFIED,
                  spacing: { before: 20, after: 45, line: lineSpacing, lineRule: LineRuleType.AUTO },
                  children: buildInlineRuns(line, { size: bodySize }),
                })
              );
            }
          });
        }
        break;
      }

      case 'numbered': {
        for (const item of blk.items || []) {
          const lines = splitLinesClean(item);
          lines.forEach((line, lIdx) => {
            out.push(
              new Paragraph({
                ...(lIdx === 0 ? { numbering: { reference: 'ptit-numbers', level: 0 } } : { indent: { left: 720 } }),
                alignment: AlignmentType.JUSTIFIED,
                spacing: { before: 40, after: 45, line: lineSpacing, lineRule: LineRuleType.AUTO },
                children: buildInlineRuns(line, { size: bodySize }),
              })
            );
          });
        }
        break;
      }

      case 'formula': {
        const exprLines = splitFormulaLines(blk.expression || '');
        const label = stripMarkdownPlain(blk.label || '');
        const eqColW = 7971;
        const lblColW = PTIT_PAGE.CONTENT_WIDTH - eqColW; // 1100 DXA (sum = 9071 DXA)
        const maxLineLen = Math.max(...exprLines.map((l) => l.length), 0);
        const eqSize = maxLineLen > 88 ? Math.min(24, bodySize) : Math.min(26, bodySize);
        out.push(
          new Table({
            width: { size: PTIT_PAGE.CONTENT_WIDTH, type: WidthType.DXA },
            columnWidths: [eqColW, lblColW],
            layout: TableLayoutType.FIXED,
            borders: NO_TABLE_BORDERS,
            rows: [
              new TableRow({
                cantSplit: true,
                children: [
                  new TableCell({
                    width: { size: eqColW, type: WidthType.DXA },
                    borders: NO_BORDERS,
                    margins: { top: 85, bottom: 85, left: 60, right: 60 },
                    verticalAlign: VerticalAlign.CENTER,
                    children: exprLines.map(
                      (exprLine, idx) =>
                        new Paragraph({
                          alignment: AlignmentType.CENTER,
                          spacing: {
                            before: idx === 0 ? 0 : 28,
                            after: idx === exprLines.length - 1 ? 0 : 28,
                            line: 252,
                            lineRule: LineRuleType.AUTO,
                          },
                          children: buildFormulaRuns(exprLine, { size: eqSize }),
                        })
                    ),
                  }),
                  new TableCell({
                    width: { size: lblColW, type: WidthType.DXA },
                    borders: NO_BORDERS,
                    margins: { top: 85, bottom: 85, left: 40, right: 0 },
                    verticalAlign: VerticalAlign.CENTER,
                    children: [
                      new Paragraph({
                        alignment: AlignmentType.RIGHT,
                        spacing: { before: 0, after: 0, line: 260, lineRule: LineRuleType.AUTO },
                        children: [
                          new TextRun({ text: label, font: FONT, size: bodySize, italics: false, bold: false, color: COLORS.TEXT }),
                        ],
                      }),
                    ],
                  }),
                ],
              }),
            ],
          })
        );
        break;
      }

      case 'table': {
        const bm = blockBookmarks.get(blk);
        const hasNumber = !!(blk.number && !blk.unnumbered);
        if (blk.caption || hasNumber) {
          const captionText = hasNumber
            ? dedupeCaption('Bảng', blk.number, blk.caption)
            : stripMarkdownPlain(blk.caption || '');
          const capRuns = buildInlineRuns(captionText, {
            size: Math.min(26, bodySize),
            bold: true,
            protectDecimals: false,
          });
          out.push(
            new Paragraph({
              alignment: AlignmentType.CENTER,
              keepNext: true,
              spacing: { before: 140, after: 70, line: 260, lineRule: LineRuleType.AUTO },
              children: wrapBookmarkChildren(bm, capRuns, allocBookmarkNum),
            })
          );
        }

        const tbl = makeDataTable({
          headers: blk.headers,
          rows: blk.rows,
          colWidthsPct: blk.colWidthsPct,
          fontSize: tableFontSize,
        });
        if (tbl) out.push(tbl);

        const srcText = formatSourceLine(blk.source, 'Nguồn: Tổng hợp của nhóm thực hiện.');
        out.push(
          new Paragraph({
            alignment: AlignmentType.LEFT,
            spacing: { before: 60, after: 140, line: 252, lineRule: LineRuleType.AUTO },
            children: [
              new TextRun({ text: srcText, font: FONT, size: 24, italics: true, color: COLORS.TEXT }),
            ],
          })
        );
        break;
      }

      case 'figure': {
        const bm = blockBookmarks.get(blk);
        const requestedCm = (Number(blk.widthCm) || 14.0) * figureScale;
        const img = loadAssetImage(blk.asset, manifest, repoRoot, requestedCm, {
          maxWidthCm: 15.8,
          maxHeightCm: maxFigureHeightCm,
        });

        const cleanCap = dedupeCaption('Hình', blk.number, blk.caption);
        out.push(
          new Paragraph({
            alignment: AlignmentType.CENTER,
            keepNext: true,
            spacing: { before: 140, after: 70, line: 240, lineRule: LineRuleType.AUTO },
            children: [
              new ImageRun({
                type: 'png',
                data: img.data,
                transformation: { width: img.width, height: img.height },
                altText: {
                  title: cleanCap.slice(0, 120),
                  description: cleanCap,
                  name: String(blk.asset || 'figure').replace(/[^A-Za-z0-9._-]/g, '_'),
                },
              }),
            ],
          })
        );

        const capRun = new TextRun({
          text: cleanCap,
          font: FONT,
          size: 25, // 12.5pt
          bold: true,
          color: COLORS.TEXT,
        });
        out.push(
          new Paragraph({
            alignment: AlignmentType.CENTER,
            keepNext: true,
            spacing: { before: 40, after: 35, line: 252, lineRule: LineRuleType.AUTO },
            children: wrapBookmarkChildren(bm, [capRun], allocBookmarkNum),
          })
        );

        const srcText = formatSourceLine(blk.source, 'Nguồn: Nhóm thực hiện tự thiết kế và tổng hợp.');
        out.push(
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 20, after: 140, line: 252, lineRule: LineRuleType.AUTO },
            children: [
              new TextRun({ text: srcText, font: FONT, size: 23, italics: true, color: COLORS.TEXT }),
            ],
          })
        );
        break;
      }

      case 'code':
      case 'pre': {
        const rawLines = normalizeStr(blk.text || (Array.isArray(blk.lines) ? blk.lines.join('\n') : '')).split('\n');
        const codeParagraphs = rawLines.map(
          (line) =>
            new Paragraph({
              alignment: AlignmentType.LEFT,
              spacing: { before: 15, after: 15, line: 230, lineRule: LineRuleType.AUTO },
              children: [new TextRun({ text: line || ' ', font: FONT, size: 21, color: COLORS.TEXT })],
            })
        );
        out.push(
          new Table({
            width: { size: PTIT_PAGE.CONTENT_WIDTH, type: WidthType.DXA },
            columnWidths: [PTIT_PAGE.CONTENT_WIDTH],
            layout: TableLayoutType.FIXED,
            borders: {
              top: THIN_CELL_BORDER,
              bottom: THIN_CELL_BORDER,
              right: THIN_CELL_BORDER,
              left: THIN_CELL_BORDER,
              insideHorizontal: NO_BORDER,
              insideVertical: NO_BORDER,
            },
            rows: [
              new TableRow({
                cantSplit: false,
                children: [
                  new TableCell({
                    width: { size: PTIT_PAGE.CONTENT_WIDTH, type: WidthType.DXA },
                    shading: { fill: COLORS.CODE_BG, type: ShadingType.CLEAR },
                    margins: { top: 90, bottom: 90, left: 140, right: 120 },
                    children: codeParagraphs,
                  }),
                ],
              }),
            ],
          })
        );
        out.push(
          new Paragraph({
            spacing: { before: 40, after: 80 },
            children: [new TextRun({ text: '', font: FONT, size: 16 })],
          })
        );
        break;
      }

      case 'signature': {
        out.push(
          makeSignatureBlock(ctx.metadata || {}, {
            dateText: blk.dateText,
            roleTitle: blk.roleTitle,
            signerName: blk.signerName,
          })
        );
        break;
      }

      default: {
        if (blk.text) {
          out.push(...makeBodyParagraphs(blk.text, { size: bodySize, spacing: bodySpacing }));
        }
        break;
      }
    }
  }

  return out;
}

// ============================================================================
// PTIT Specialized Sections (Book 1: Main Thesis)
// ============================================================================
function buildCoverSection({ metadata, manifest, repoRoot, variant = 'main', isFirstSection = false }) {
  const isMain = variant === 'main';
  const students = metadata.students || [];

  const children = [
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 120, after: 40, line: 260, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: (metadata.ministry || 'BỘ KHOA HỌC VÀ CÔNG NGHỆ').toUpperCase(),
          font: FONT,
          size: 26, // 13pt
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 20, after: 80, line: 260, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: (metadata.university || 'HỌC VIỆN CÔNG NGHỆ BƯU CHÍNH VIỄN THÔNG').toUpperCase(),
          font: FONT,
          size: 27, // 13.5pt
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    // Mẫu 1 & Mẫu 2: chuỗi gạch ngang căn giữa (Bold, size 13pt, màu đen)
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 0, after: 160, line: 240, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: '------------------------------',
          font: FONT,
          size: 26, // 13pt
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
  ];

  // Official PTIT logo (3.3 cm wide on main cover, 2.8 cm on sub cover)
  const logoImg = loadAssetImage('ptit_logo.png', manifest, repoRoot, isMain ? 3.3 : 2.8, {
    maxWidthCm: 4.0,
    maxHeightCm: 4.0,
  });
  children.push(
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 120, after: 180, line: 240, lineRule: LineRuleType.AUTO },
      children: [
        new ImageRun({
          type: 'png',
          data: logoImg.data,
          transformation: { width: logoImg.width, height: logoImg.height },
          altText: {
            title: 'Logo PTIT',
            description: 'Biểu trưng Học viện Công nghệ Bưu chính Viễn thông',
            name: 'ptit_logo.png',
          },
        }),
      ],
    })
  );

  // ĐỒ ÁN / TỐT NGHIỆP ĐẠI HỌC — Bold, size 36pt (72 half-pt) per Mẫu 1 & Mẫu 2
  children.push(
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 120, after: 40, line: 250, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: (metadata.reportTypeLine1 || 'ĐỒ ÁN').toUpperCase(),
          font: FONT,
          size: 72, // 36pt
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 0, after: 300, line: 250, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: (metadata.reportTypeLine2 || 'TỐT NGHIỆP ĐẠI HỌC').toUpperCase(),
          font: FONT,
          size: 72, // 36pt
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    })
  );

  // Mẫu 1 & Mẫu 2: 'Đề tài : ' Bold + Italic (17pt), tên đề tài trong ngoặc kép Bold đứng thẳng (17pt)
  const titleText = stripMarkdownPlain(metadata.thesisTitle || '').toUpperCase();
  children.push(
    new Paragraph({
      alignment: AlignmentType.CENTER,
      indent: { left: 180, right: 180 },
      spacing: { before: 60, after: 420, line: 300, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: 'Đề tài : ',
          font: FONT,
          size: 34, // 17pt
          bold: true,
          italics: true,
          color: COLORS.TEXT,
        }),
        new TextRun({
          text: `\u201C${titleText}\u201D`,
          font: FONT,
          size: 34, // 17pt
          bold: true,
          italics: false,
          color: COLORS.TEXT,
        }),
      ],
    })
  );

  // Advisor & Group info + 3 aligned student rows (Bold, size 13pt, uppercase)
  const infoRows = [
    [
      { text: 'Giáo viên hướng dẫn', bold: true, size: 26 },
      { text: `: ${(metadata.advisor || 'NGUYỄN VĂN SÁU').toUpperCase()}`, bold: true, size: 26 },
    ],
    [
      { text: 'Nhóm sinh viên thực hiện', bold: true, size: 26 },
      {
        text: `: NHÓM ${(metadata.groupName || 'D29').toUpperCase()} \u2013 LỚP ${(metadata.className || 'D22CQPTUD01-N').toUpperCase()}`,
        bold: true,
        size: 26,
      },
    ],
  ];

  children.push(
    makeBorderlessTable(infoRows, [3450, 5621], {
      cellMargins: { top: 50, bottom: 50, left: 260, right: 60 },
    })
  );

  const studentRows = students.map((st) => [
    { text: `Mã SV: ${(st.id || '').toUpperCase()}`, bold: true, size: 26 },
    { text: `Họ và tên: ${(st.name || '').toUpperCase()}`, bold: true, size: 26 },
  ]);

  children.push(
    new Paragraph({
      spacing: { before: 30, after: 30 },
      children: [new TextRun({ text: '', font: FONT, size: 12 })],
    }),
    makeBorderlessTable(studentRows, [3450, 5621], {
      cellMargins: { top: 45, bottom: 45, left: 260, right: 60 },
    })
  );

  // Bottom location & year — anchored nicely near bottom of the single A4 cover page
  children.push(
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: isMain ? 760 : 880, after: 0, line: 260, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: (metadata.locationYear || 'TP. HỒ CHÍ MINH, NĂM 2026').toUpperCase(),
          font: FONT,
          size: 26, // 13pt
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    })
  );

  return {
    properties: createSectionProperties({
      pageBorder: isMain ? 'double' : 'single',
      sectionType: isFirstSection ? null : SectionType.NEXT_PAGE,
    }),
    headers: { default: createEmptyHeader() },
    footers: { default: createEmptyFooter() },
    children,
  };
}

function buildTaskAssignmentSection({ metadata, taskAssignment }) {
  const ta = taskAssignment || {};
  const students = metadata.students || [];

  const headerTable = makeBorderlessTable(
    [
      [
        [
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 0, after: 20, line: 240, lineRule: LineRuleType.AUTO },
            children: [
              new TextRun({
                text: (metadata.university || 'HỌC VIỆN CÔNG NGHỆ BƯU CHÍNH VIỄN THÔNG').toUpperCase(),
                font: FONT,
                size: 19,
                bold: true,
                color: COLORS.TEXT,
              }),
            ],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 0, after: 20, line: 240, lineRule: LineRuleType.AUTO },
            children: [
              new TextRun({
                text: (ta.faculty || 'KHOA CÔNG NGHỆ THÔNG TIN 2').toUpperCase(),
                font: FONT,
                size: 20,
                bold: true,
                color: COLORS.TEXT,
              }),
            ],
          }),
        ],
        [
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 0, after: 20, line: 240, lineRule: LineRuleType.AUTO },
            children: [
              new TextRun({
                text: 'CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM',
                font: FONT,
                size: 19,
                bold: true,
                color: COLORS.TEXT,
              }),
            ],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 0, after: 20, line: 240, lineRule: LineRuleType.AUTO },
            children: [
              new TextRun({
                text: 'Độc lập – Tự do – Hạnh phúc',
                font: FONT,
                size: 21,
                bold: true,
                underline: { type: UnderlineType.SINGLE },
                color: COLORS.TEXT,
              }),
            ],
          }),
        ],
      ],
    ],
    [4750, 4321],
    { cellMargins: { top: 20, bottom: 20, left: 10, right: 10 } }
  );

  const children = [
    headerTable,
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 90, after: 60, line: 240, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: 'PHÊ DUYỆT, GIAO NHIỆM VỤ ĐỀ TÀI ĐỒ ÁN TỐT NGHIỆP',
          font: FONT,
          size: 26, // 13pt bold
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.JUSTIFIED,
      spacing: { before: 20, after: 25, line: 240, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({ text: 'Tên đề tài: ', font: FONT, size: 23, bold: true, color: COLORS.TEXT }),
        new TextRun({
          text: stripMarkdownPlain(metadata.thesisTitle || ''),
          font: FONT,
          size: 23,
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.LEFT,
      spacing: { before: 15, after: 20, line: 238, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({ text: 'Giáo viên hướng dẫn: ', font: FONT, size: 23, bold: true, color: COLORS.TEXT }),
        new TextRun({ text: metadata.advisor || 'NGUYỄN VĂN SÁU', font: FONT, size: 23, color: COLORS.TEXT }),
        new TextRun({ text: '  |  Chuyên ngành: ', font: FONT, size: 23, bold: true, color: COLORS.TEXT }),
        new TextRun({ text: metadata.major || 'Công nghệ Đa phương tiện', font: FONT, size: 23, color: COLORS.TEXT }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.LEFT,
      spacing: { before: 15, after: 15, line: 238, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: `Nhóm sinh viên thực hiện: Nhóm ${metadata.groupName || 'D29'} – Lớp ${metadata.className || 'D22CQPTUD01-N'}`,
          font: FONT,
          size: 23,
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    makeBorderlessTable(
      students.map((st, idx) => [
        { text: `${idx + 1}. Mã SV: ${st.id}`, size: 22, bold: true, spacing: { before: 10, after: 10, line: 232, lineRule: LineRuleType.AUTO } },
        { text: `Họ và tên: ${st.nameTitle || st.name}`, size: 22, spacing: { before: 10, after: 10, line: 232, lineRule: LineRuleType.AUTO } },
        { text: `Lớp: ${metadata.className || 'D22CQPTUD01-N'}`, size: 22, spacing: { before: 10, after: 10, line: 232, lineRule: LineRuleType.AUTO } },
      ]),
      [2700, 3971, 2400],
      { cellMargins: { top: 10, bottom: 10, left: 50, right: 30 } }
    ),
    new Paragraph({
      alignment: AlignmentType.LEFT,
      spacing: { before: 20, after: 25, line: 238, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({ text: 'Thời gian thực hiện: ', font: FONT, size: 23, bold: true, color: COLORS.TEXT }),
        new TextRun({
          text: stripMarkdownPlain(ta.timeline || 'Từ ngày 28/09/2026 đến ngày 06/12/2026'),
          font: FONT,
          size: 23,
          color: COLORS.TEXT,
        }),
      ],
    }),
  ];

  const addReqGroup = (heading, items) => {
    children.push(
      new Paragraph({
        alignment: AlignmentType.LEFT,
        keepNext: true,
        spacing: { before: 45, after: 15, line: 236, lineRule: LineRuleType.AUTO },
        children: [new TextRun({ text: heading, font: FONT, size: 23, bold: true, color: COLORS.TEXT })],
      })
    );
    for (const item of items || []) {
      for (const line of splitLinesClean(item)) {
        children.push(
          new Paragraph({
            numbering: { reference: 'ptit-bullets-tight', level: 0 },
            alignment: AlignmentType.JUSTIFIED,
            spacing: { before: 10, after: 14, line: 232, lineRule: LineRuleType.AUTO },
            children: buildInlineRuns(line, { size: 22 }),
          })
        );
      }
    }
  };

  addReqGroup('1. Nhiệm vụ và yêu cầu về mặt lý thuyết:', ta.theoryRequirements || []);
  addReqGroup('2. Nhiệm vụ và yêu cầu về mặt thực hành, triển khai sản phẩm:', ta.practiceRequirements || []);
  addReqGroup('3. Hồ sơ và sản phẩm giao nộp:', ta.deliverables || []);

  // Approval & Advisor signature table (2 columns) — fits cleanly on the same single A4 page
  const sigTable = makeBorderlessTable(
    [
      [
        [
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 70, after: 15, line: 236, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: 'TPHCM, ngày 28 tháng 09 năm 2026', font: FONT, size: 22, italics: true, color: COLORS.TEXT })],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 5, after: 10, line: 236, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: 'PHÊ DUYỆT CỦA LÃNH ĐẠO KHOA', font: FONT, size: 22, bold: true, color: COLORS.TEXT })],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 0, after: 400, line: 230, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: '(Ký và ghi rõ họ tên)', font: FONT, size: 21, italics: true, color: COLORS.TEXT })],
          }),
        ],
        [
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 70, after: 15, line: 236, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: 'TPHCM, ngày 28 tháng 09 năm 2026', font: FONT, size: 22, italics: true, color: COLORS.TEXT })],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 5, after: 10, line: 236, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: 'GIÁO VIÊN HƯỚNG DẪN', font: FONT, size: 22, bold: true, color: COLORS.TEXT })],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 0, after: 400, line: 230, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: '(Ký và ghi rõ họ tên)', font: FONT, size: 21, italics: true, color: COLORS.TEXT })],
          }),
          new Paragraph({
            alignment: AlignmentType.CENTER,
            spacing: { before: 10, after: 0, line: 236, lineRule: LineRuleType.AUTO },
            children: [new TextRun({ text: 'Nguyễn Văn Sáu', font: FONT, size: 23, bold: true, color: COLORS.TEXT })],
          }),
        ],
      ],
    ],
    [4535, 4536],
    { cellMargins: { top: 10, bottom: 10, left: 30, right: 30 } }
  );

  children.push(sigTable);

  return {
    properties: createSectionProperties({ pageBorder: null, sectionType: SectionType.NEXT_PAGE }),
    headers: { default: createEmptyHeader() },
    footers: { default: createEmptyFooter() },
    children,
  };
}

function buildSimpleFrontSection({
  bookmarkId,
  allocBookmarkNum,
  title,
  paragraphs,
  metadata,
  headerLeft,
  headerRight,
  footerLeft,
  pageNumbers,
}) {
  const children = [makeMajorHeading(title, bookmarkId, { allocBookmarkNum })];
  for (const p of paragraphs || []) {
    children.push(...makeBodyParagraphs(p, { size: 26 }));
  }
  children.push(makeSignatureBlock(metadata));

  return {
    properties: createSectionProperties({ pageNumbers, sectionType: SectionType.NEXT_PAGE }),
    headers: { default: createThesisHeader(headerLeft, headerRight) },
    footers: { default: createThesisFooter(footerLeft) },
    children,
  };
}

function buildDotLeaderEntry({
  anchor,
  label,
  pageText,
  size,
  bold,
  indentLeft = 0,
  spacingBefore = 35,
  spacingAfter = 35,
  lineSpacing = 264,
}) {
  const runStyle = {
    font: FONT,
    size,
    bold: !!bold,
    italics: false,
    color: COLORS.TEXT,
    underline: { type: UnderlineType.NONE },
  };
  return new Paragraph({
    alignment: AlignmentType.LEFT,
    indent: {
      ...(indentLeft ? { left: indentLeft } : {}),
      right: 720,
    },
    spacing: { before: spacingBefore, after: spacingAfter, line: lineSpacing, lineRule: LineRuleType.AUTO },
    tabStops: [
      {
        type: TabStopType.RIGHT,
        position: PTIT_PAGE.CONTENT_WIDTH,
        leader: LeaderType.DOT,
      },
    ],
    children: [
      new InternalHyperlink({
        anchor,
        children: [
          new TextRun({ ...runStyle, text: label }),
          new TextRun({ ...runStyle, text: `\t${pageText}` }),
        ],
      }),
    ],
  });
}

function buildTocSection({ bookmarkId, allocBookmarkNum, tocEntries, pageMap, headerLeft, footerLeft }) {
  const children = [
    makeMajorHeading('MỤC LỤC', bookmarkId, { spacingAfter: 100, allocBookmarkNum }),
    new Paragraph({
      alignment: AlignmentType.RIGHT,
      keepNext: true,
      spacing: { before: 20, after: 80, line: 240, lineRule: LineRuleType.AUTO },
      children: [new TextRun({ text: 'Trang', font: FONT, size: 24, bold: false, italics: false, color: COLORS.TEXT })],
    }),
  ];

  // Mẫu 5: toàn bộ nội dung Mục lục size 12pt (24 half-pt);
  // Tiền văn (isFrontRoman): IN HOA THƯỜNG; Chương/mục lớn chính văn (level 1): IN HOA ĐẬM;
  // Mục cấp 2 (1.1): đậm; Tiểu mục cấp 3 (1.1.1): thường
  for (const entry of tocEntries) {
    const pageText = (pageMap && pageMap[entry.id]) || '...';
    const isL1 = entry.level === 1;
    const isL2 = entry.level === 2;
    const isBold = isL1 ? !entry.isFrontRoman : isL2;
    children.push(
      buildDotLeaderEntry({
        anchor: entry.id,
        label: isL1 ? entry.label.toUpperCase() : entry.label,
        pageText,
        size: 24, // 12pt per Mẫu 5
        bold: isBold,
        indentLeft: isL1 ? 0 : isL2 ? 284 : 567,
        spacingBefore: isL1 ? (entry.isFrontRoman ? 16 : 34) : 10,
        spacingAfter: isL1 ? (entry.isFrontRoman ? 12 : 18) : 8,
        lineSpacing: 240,
      })
    );
  }

  return {
    properties: createSectionProperties({
      pageNumbers: { formatType: NumberFormat.LOWER_ROMAN },
      sectionType: SectionType.NEXT_PAGE,
    }),
    headers: { default: createThesisHeader(headerLeft, 'Mục lục') },
    footers: { default: createThesisFooter(footerLeft) },
    children,
  };
}

function buildAbbreviationsSection({ bookmarkId, allocBookmarkNum, abbrEntries, pageMap, mathSymbols, headerLeft, footerLeft }) {
  const rows = (abbrEntries || []).map((entry) => [
    entry.term,
    entry.fullEn,
    entry.meaningVi,
    (pageMap && pageMap[entry.id]) || '...',
  ]);

  const children = [
    makeMajorHeading('DANH MỤC CÁC KÝ HIỆU VÀ CHỮ VIẾT TẮT', bookmarkId, { spacingAfter: 140, allocBookmarkNum }),
  ];

  const tbl = makeDataTable({
    headers: ['Chữ viết tắt', 'Chữ đầy đủ', 'Nghĩa tiếng Việt', 'Trang'],
    rows,
    colWidthsPct: [14, 37, 39, 10],
    fontSize: 24, // 12pt per Mục II.4 & II.5
    colAlignments: [AlignmentType.CENTER, AlignmentType.LEFT, AlignmentType.LEFT, AlignmentType.CENTER],
  });
  if (tbl) children.push(tbl);

  if (mathSymbols) {
    children.push(
      new Paragraph({
        alignment: AlignmentType.LEFT,
        keepNext: true,
        spacing: { before: 100, after: 40, line: 240, lineRule: LineRuleType.AUTO },
        children: [
          new TextRun({
            text: 'Ký hiệu toán học sử dụng trong đồ án:',
            font: FONT,
            size: 24,
            bold: true,
            color: COLORS.TEXT,
          }),
        ],
      })
    );
    const items = Array.isArray(mathSymbols) ? mathSymbols : [mathSymbols];
    for (const item of items) {
      children.push(
        ...makeBodyParagraphs(item, {
          size: 24,
          firstLine: 0,
          spacing: { before: 30, after: 30, line: 240, lineRule: LineRuleType.AUTO },
        })
      );
    }
  }

  return {
    properties: createSectionProperties({
      pageNumbers: { formatType: NumberFormat.LOWER_ROMAN },
      sectionType: SectionType.NEXT_PAGE,
    }),
    headers: { default: createThesisHeader(headerLeft, 'Danh mục các ký hiệu và chữ viết tắt') },
    footers: { default: createThesisFooter(footerLeft) },
    children,
  };
}

function buildListOfTablesAndFiguresSection({
  bookmarkId,
  allocBookmarkNum,
  tableEntries,
  figureEntries,
  pageMap,
  headerLeft,
  footerLeft,
}) {
  const children = [
    makeMajorHeading('DANH MỤC CÁC BẢNG, SƠ ĐỒ, HÌNH VẼ', bookmarkId, { spacingAfter: 100, allocBookmarkNum }),
    new Paragraph({
      alignment: AlignmentType.RIGHT,
      keepNext: true,
      spacing: { before: 20, after: 80, line: 240, lineRule: LineRuleType.AUTO },
      children: [new TextRun({ text: 'Trang', font: FONT, size: 26, bold: false, italics: false, color: COLORS.TEXT })],
    }),
  ];

  // Mẫu 7: size 13pt (26 half-pt)
  if (tableEntries.length > 0) {
    children.push(
      new Paragraph({
        alignment: AlignmentType.LEFT,
        keepNext: true,
        spacing: { before: 80, after: 60, line: 276, lineRule: LineRuleType.AUTO },
        children: [
          new TextRun({ text: 'DANH MỤC CÁC BẢNG', font: FONT, size: 26, bold: true, color: COLORS.TEXT }),
        ],
      })
    );
    for (const entry of tableEntries) {
      children.push(
        buildDotLeaderEntry({
          anchor: entry.id,
          label: entry.label,
          pageText: (pageMap && pageMap[entry.id]) || '...',
          size: 26, // 13pt per Mẫu 7
          bold: false,
          indentLeft: 0,
          spacingBefore: 40,
          spacingAfter: 40,
        })
      );
    }
  }

  if (figureEntries.length > 0) {
    children.push(
      new Paragraph({
        alignment: AlignmentType.LEFT,
        keepNext: true,
        pageBreakBefore: tableEntries.length > 0,
        spacing: { before: tableEntries.length > 0 ? 40 : 160, after: 60, line: 276, lineRule: LineRuleType.AUTO },
        children: [
          new TextRun({ text: 'DANH MỤC CÁC SƠ ĐỒ, HÌNH VẼ', font: FONT, size: 26, bold: true, color: COLORS.TEXT }),
        ],
      })
    );
    for (const entry of figureEntries) {
      children.push(
        buildDotLeaderEntry({
          anchor: entry.id,
          label: entry.label,
          pageText: (pageMap && pageMap[entry.id]) || '...',
          size: 26, // 13pt per Mẫu 7
          bold: false,
          indentLeft: 0,
          spacingBefore: 40,
          spacingAfter: 40,
        })
      );
    }
  }

  return {
    properties: createSectionProperties({
      pageNumbers: { formatType: NumberFormat.LOWER_ROMAN },
      sectionType: SectionType.NEXT_PAGE,
    }),
    headers: { default: createThesisHeader(headerLeft, 'Danh mục các bảng, sơ đồ, hình vẽ') },
    footers: { default: createThesisFooter(footerLeft) },
    children,
  };
}

function buildContentSection({
  section,
  bookmarkId,
  blockBookmarks,
  allocBookmarkNum,
  manifest,
  repoRoot,
  metadata,
  headerLeft,
  footerLeft,
  pageNumbers,
}) {
  const children = [
    makeMajorHeading(section.title, bookmarkId, { spacingAfter: 180, allocBookmarkNum }),
    ...renderBlocks(section.blocks || [], {
      manifest,
      repoRoot,
      blockBookmarks,
      allocBookmarkNum,
      metadata,
      bodySize: 26,
      lineSpacing: 276,
    }),
  ];

  // Auto-add group confirmation signature on BẢNG PHÂN CÔNG only if not already present in blocks
  const hasSigBlock = (section.blocks || []).some((b) => b && b.type === 'signature');
  if (section.id === 'phan-cong' && !hasSigBlock) {
    const alreadyHasSignText = (section.blocks || []).some(
      (b) =>
        b &&
        ((b.text && /ĐẠI DIỆN NHÓM|XÁC NHẬN/i.test(b.text)) ||
          (b.caption && /XÁC NHẬN/i.test(b.caption)))
    );
    if (!alreadyHasSignText) {
      children.push(makeSignatureBlock(metadata, { roleTitle: 'XÁC NHẬN CỦA NHÓM THỰC HIỆN (NHÓM D29)' }));
    }
  }

  // Prevent LibreOffice Writer from bleeding trailing italic run state (from table/figure 'Nguồn:')
  // into the section's footer PAGE field when a section ends on a table or figure.
  const blocksArr = section.blocks || [];
  const lastBlock = blocksArr[blocksArr.length - 1];
  if (lastBlock && (lastBlock.type === 'table' || lastBlock.type === 'figure')) {
    children.push(
      new Paragraph({
        spacing: { before: 0, after: 0, line: 240, lineRule: LineRuleType.AUTO },
        children: [new TextRun({ text: '', font: FONT, size: 22, italics: false, bold: false, color: COLORS.TEXT })],
      })
    );
  }

  return {
    properties: createSectionProperties({ pageNumbers, sectionType: SectionType.NEXT_PAGE }),
    headers: { default: createThesisHeader(headerLeft, section.headerRight || stripMarkdownPlain(section.title)) },
    footers: { default: createThesisFooter(footerLeft) },
    children,
  };
}

function buildReferencesSection({ references, bookmarkId, allocBookmarkNum, headerLeft, footerLeft }) {
  const children = [
    makeMajorHeading(references.title || 'DANH MỤC TÀI LIỆU THAM KHẢO', bookmarkId, { spacingAfter: 160, allocBookmarkNum }),
  ];

  const renderRefGroup = (heading, items, spacingBefore = 100, alignment = AlignmentType.JUSTIFIED) => {
    if (!Array.isArray(items) || items.length === 0) return;
    children.push(
      new Paragraph({
        alignment: AlignmentType.LEFT,
        keepNext: true,
        spacing: { before: spacingBefore, after: 60, line: 270, lineRule: LineRuleType.AUTO },
        children: [new TextRun({ text: heading, font: FONT, size: 26, bold: true, italics: false, color: COLORS.TEXT })],
      })
    );
    items.forEach((rawItem, idx) => {
      const clean = stripMarkdownPlain(rawItem);
      const alreadyNumbered = /^\s*(?:\[\d+\]|\d+[.)])\s+/.test(clean);
      const text = alreadyNumbered ? clean : `${idx + 1}. ${clean}`;
      children.push(
        new Paragraph({
          alignment,
          indent: { left: 420, hanging: 420 },
          spacing: { before: 30, after: 50, line: 270, lineRule: LineRuleType.AUTO },
          children: buildInlineRuns(text, { size: 26 }),
        })
      );
    });
  };

  renderRefGroup('Tiếng Việt:', references.vietnamese || [], 40, AlignmentType.JUSTIFIED);
  renderRefGroup('Tiếng Anh:', references.english || [], 120, AlignmentType.JUSTIFIED);
  renderRefGroup('Danh mục các Website tham khảo:', references.websites || [], 120, AlignmentType.LEFT);

  return {
    properties: createSectionProperties({
      pageNumbers: { formatType: NumberFormat.DECIMAL },
      sectionType: SectionType.NEXT_PAGE,
    }),
    headers: { default: createThesisHeader(headerLeft, references.headerRight || 'Danh mục tài liệu tham khảo') },
    footers: { default: createThesisFooter(footerLeft) },
    children,
  };
}

// ============================================================================
// Complete Book 1 Assembler: Main Thesis (.docx)
// ============================================================================
function buildMainThesisDocument({ bundle, manifest, repoRoot, pageMap = {} }) {
  const outline = extractDocumentOutline(bundle);
  const { metadata, frontMatter, introSections, chapters, conclusion, references, appendices } = bundle;
  let bookmarkNumericSeq = 1;
  const allocBookmarkNum = () => bookmarkNumericSeq++;

  const headerLeft = 'Đồ án tốt nghiệp Đại học';
  const footerLeft = `Trần Quang Hùng, Vũ Hoàng Quang Dũng, Kiều Anh Quân \u2013 Lớp ${metadata.className || 'D22CQPTUD01-N'}`;

  const sections = [];

  // Section 1a: Trang bìa chính (Mẫu 1 — double border, no header/footer, no page number)
  sections.push(buildCoverSection({ metadata, manifest, repoRoot, variant: 'main', isFirstSection: true }));

  // Section 1b: Trang bìa phụ (Mẫu 2 — single thin border, no header/footer, no page number)
  sections.push(buildCoverSection({ metadata, manifest, repoRoot, variant: 'sub', isFirstSection: false }));

  // Section 1c: Trang PHÊ DUYỆT, GIAO NHIỆM VỤ ĐỀ TÀI (mặc định không đóng vào cuốn theo quy định Khoa CNTT 2)
  if (frontMatter && frontMatter.includeTaskAssignment === true) {
    sections.push(buildTaskAssignmentSection({ metadata, taskAssignment: frontMatter.taskAssignment }));
  }

  // Front Matter — Lower Roman (i, ii, iii...), starting at 1 on LỜI CẢM ƠN
  sections.push(
    buildSimpleFrontSection({
      bookmarkId: outline.sectionBookmarks.get('loi_cam_on'),
      allocBookmarkNum,
      title: (frontMatter.acknowledgment && frontMatter.acknowledgment.title) || 'LỜI CẢM ƠN',
      paragraphs: (frontMatter.acknowledgment && frontMatter.acknowledgment.paragraphs) || [],
      metadata,
      headerLeft,
      headerRight: 'Lời cảm ơn',
      footerLeft,
      pageNumbers: { start: 1, formatType: NumberFormat.LOWER_ROMAN },
    })
  );

  sections.push(
    buildSimpleFrontSection({
      bookmarkId: outline.sectionBookmarks.get('loi_cam_doan'),
      allocBookmarkNum,
      title: (frontMatter.pledge && frontMatter.pledge.title) || 'LỜI CAM ĐOAN',
      paragraphs: (frontMatter.pledge && frontMatter.pledge.paragraphs) || [],
      metadata,
      headerLeft,
      headerRight: 'Lời cam đoan',
      footerLeft,
      pageNumbers: { formatType: NumberFormat.LOWER_ROMAN },
    })
  );

  sections.push(
    buildTocSection({
      bookmarkId: outline.sectionBookmarks.get('muc_luc'),
      allocBookmarkNum,
      tocEntries: outline.tocEntries,
      pageMap,
      headerLeft,
      footerLeft,
    })
  );

  sections.push(
    buildAbbreviationsSection({
      bookmarkId: outline.sectionBookmarks.get('viet_tat'),
      allocBookmarkNum,
      abbrEntries: outline.abbrEntries,
      pageMap,
      mathSymbols: frontMatter.mathSymbols,
      headerLeft,
      footerLeft,
    })
  );

  sections.push(
    buildListOfTablesAndFiguresSection({
      bookmarkId: outline.sectionBookmarks.get('bang_hinh'),
      allocBookmarkNum,
      tableEntries: outline.tableEntries,
      figureEntries: outline.figureEntries,
      pageMap,
      headerLeft,
      footerLeft,
    })
  );

  // Main Body — Decimal (1, 2, 3...), restarting at 1 on MỞ ĐẦU
  let isFirstArabic = true;
  for (const sec of introSections || []) {
    sections.push(
      buildContentSection({
        section: sec,
        bookmarkId: outline.sectionBookmarks.get(sec),
        blockBookmarks: outline.blockBookmarks,
        allocBookmarkNum,
        manifest,
        repoRoot,
        metadata,
        headerLeft,
        footerLeft,
        pageNumbers: isFirstArabic
          ? { start: 1, formatType: NumberFormat.DECIMAL }
          : { formatType: NumberFormat.DECIMAL },
      })
    );
    isFirstArabic = false;
  }

  for (const ch of chapters || []) {
    sections.push(
      buildContentSection({
        section: ch,
        bookmarkId: outline.sectionBookmarks.get(ch),
        blockBookmarks: outline.blockBookmarks,
        allocBookmarkNum,
        manifest,
        repoRoot,
        metadata,
        headerLeft,
        footerLeft,
        pageNumbers: isFirstArabic
          ? { start: 1, formatType: NumberFormat.DECIMAL }
          : { formatType: NumberFormat.DECIMAL },
      })
    );
    isFirstArabic = false;
  }

  if (conclusion) {
    sections.push(
      buildContentSection({
        section: conclusion,
        bookmarkId: outline.sectionBookmarks.get(conclusion),
        blockBookmarks: outline.blockBookmarks,
        allocBookmarkNum,
        manifest,
        repoRoot,
        metadata,
        headerLeft,
        footerLeft,
        pageNumbers: { formatType: NumberFormat.DECIMAL },
      })
    );
  }

  if (references) {
    sections.push(
      buildReferencesSection({
        references,
        bookmarkId: outline.sectionBookmarks.get(references),
        allocBookmarkNum,
        headerLeft,
        footerLeft,
      })
    );
  }

  if (appendices) {
    sections.push(
      buildContentSection({
        section: appendices,
        bookmarkId: outline.sectionBookmarks.get(appendices),
        blockBookmarks: outline.blockBookmarks,
        allocBookmarkNum,
        manifest,
        repoRoot,
        metadata,
        headerLeft,
        footerLeft,
        pageNumbers: { formatType: NumberFormat.DECIMAL },
      })
    );
  }

  const doc = new Document({
    ...createDocumentBaseOptions({ bodySize: 26, lineSpacing: 276 }),
    title: stripMarkdownPlain(metadata.thesisTitle || 'Đồ án tốt nghiệp Đại học - LingoRoad'),
    creator: 'Nhóm D29 - PTIT',
    description: 'Quyển Đồ án Tốt nghiệp Đại học chuẩn PTIT QĐ 449/QĐ-HV (09/03/2026)',
    sections,
  });

  return { doc, outline };
}

// ============================================================================
// Complete Book 2 Assembler: Summary Report (Mẫu 11 — 8 to 16 pages)
// ============================================================================
function buildSummaryReportDocument({ metadata, summaryReport, manifest, repoRoot, layoutProfile = {} }) {
  const {
    bodySize = 24,       // 12pt standard PTIT body size (QĐ 449/QĐ-HV: size 12 hoặc 13)
    lineSpacing = 280,   // ~1.17x
    paraBefore = 55,
    paraAfter = 55,
    figureScale = 1.0,
    tableFontSize = 24,
    maxFigureHeightCm = 20.5,
  } = layoutProfile;

  const sr = summaryReport || {};
  const students = sr.students || metadata.students || [];
  const className = metadata.className || 'D22CQPTUD01-N';

  const headerLeft = 'Báo cáo tóm tắt Đồ án tốt nghiệp Đại học';
  const headerRight = `Nhóm ${metadata.groupName || 'D29'} \u2013 Lớp ${className}`;
  const footerLeft = `Trần Quang Hùng, Vũ Hoàng Quang Dũng, Kiều Anh Quân \u2013 Lớp ${className}`;

  const children = [
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 40, after: 140, line: 260, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: (sr.title || 'BÁO CÁO TÓM TẮT ĐỒ ÁN TỐT NGHIỆP').toUpperCase(),
          font: FONT,
          size: 28, // 14pt bold
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    // 1. Tên đồ án tốt nghiệp:
    new Paragraph({
      alignment: AlignmentType.JUSTIFIED,
      spacing: { before: 60, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({ text: '1. Tên đồ án tốt nghiệp: ', font: FONT, size: bodySize, bold: true, color: COLORS.TEXT }),
        new TextRun({
          text: stripMarkdownPlain(sr.thesisTitle || metadata.thesisTitle || ''),
          font: FONT,
          size: bodySize,
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    // 2. Nhóm sinh viên:
    new Paragraph({
      alignment: AlignmentType.LEFT,
      keepNext: true,
      spacing: { before: 60, after: 30, line: lineSpacing, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({ text: '2. Nhóm sinh viên:', font: FONT, size: bodySize, bold: true, color: COLORS.TEXT }),
      ],
    }),
    ...students.map(
      (st) =>
        new Paragraph({
          alignment: AlignmentType.LEFT,
          indent: { left: 0, right: 0, firstLine: 0 },
          spacing: { before: 20, after: 20, line: lineSpacing, lineRule: LineRuleType.AUTO },
          tabStops: [
            { type: TabStopType.LEFT, position: 2980 },
            { type: TabStopType.LEFT, position: 6550 },
          ],
          children: [
            new TextRun({ text: `- Mã sinh viên: ${st.id}`, font: FONT, size: bodySize, color: COLORS.TEXT }),
            new TextRun({ text: `\t- Họ và tên: ${st.nameTitle || st.name}`, font: FONT, size: bodySize, color: COLORS.TEXT }),
            new TextRun({ text: `\tLớp: ${st.className || className}`, font: FONT, size: bodySize, color: COLORS.TEXT }),
          ],
        })
    ),
    // 3. Giáo viên hướng dẫn:
    new Paragraph({
      alignment: AlignmentType.LEFT,
      spacing: { before: 60, after: 80, line: lineSpacing, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({ text: '3. Giáo viên hướng dẫn: ', font: FONT, size: bodySize, bold: true, color: COLORS.TEXT }),
        new TextRun({
          text: stripMarkdownPlain(sr.advisor || 'Nguyễn Văn Sáu'),
          font: FONT,
          size: bodySize,
          color: COLORS.TEXT,
        }),
      ],
    }),
  ];

  const renderCtx = {
    manifest,
    repoRoot,
    metadata,
    bodySize,
    lineSpacing,
    paraBefore,
    paraAfter,
    figureScale,
    tableFontSize,
    maxFigureHeightCm,
    bulletRef: 'ptit-bullets-tight',
  };

  // 4. Mục tiêu của đồ án tốt nghiệp:
  children.push(
    new Paragraph({
      heading: HeadingLevel.HEADING_2,
      alignment: AlignmentType.LEFT,
      keepNext: true,
      spacing: { before: 120, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: '4. Mục tiêu của đồ án tốt nghiệp:',
          font: FONT,
          size: bodySize,
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    ...renderBlocks(sr.objectivesBlocks || [], renderCtx)
  );

  // 5. Kết quả đã thực hiện được:
  children.push(
    new Paragraph({
      heading: HeadingLevel.HEADING_2,
      alignment: AlignmentType.LEFT,
      keepNext: true,
      spacing: { before: 140, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: '5. Kết quả đã thực hiện được:',
          font: FONT,
          size: bodySize,
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    ...renderBlocks(sr.resultsBlocks || [], renderCtx)
  );

  // 6. Kết luận – Hướng phát triển của đồ án:
  children.push(
    new Paragraph({
      heading: HeadingLevel.HEADING_2,
      alignment: AlignmentType.LEFT,
      keepNext: true,
      spacing: { before: 140, after: 60, line: lineSpacing, lineRule: LineRuleType.AUTO },
      children: [
        new TextRun({
          text: '6. Kết luận \u2013 Hướng phát triển của đồ án:',
          font: FONT,
          size: bodySize,
          bold: true,
          color: COLORS.TEXT,
        }),
      ],
    }),
    ...renderBlocks(sr.conclusionBlocks || [], renderCtx),
    makeSignatureBlock(metadata)
  );

  return new Document({
    ...createDocumentBaseOptions({ bodySize, lineSpacing, paraBefore, paraAfter }),
    title: 'Báo cáo tóm tắt Đồ án Tốt nghiệp - LingoRoad (Nhóm D29)',
    creator: 'Nhóm D29 - PTIT',
    description: 'Báo cáo tóm tắt ĐATN chuẩn Mẫu 11 - PTIT QĐ 449/QĐ-HV (09/03/2026)',
    sections: [
      {
        properties: createSectionProperties({
          pageBorder: null,
          pageNumbers: { start: 1, formatType: NumberFormat.DECIMAL },
          sectionType: null,
        }),
        headers: { default: createThesisHeader(headerLeft, headerRight) },
        footers: { default: createThesisFooter(footerLeft) },
        children,
      },
    ],
  });
}

module.exports = {
  docx,
  PTIT_PAGE,
  FONT,
  COLORS,
  toLowerRoman,
  stripMarkdownPlain,
  softBreakIdentifiers,
  protectDecimalBreaks,
  splitFormulaLines,
  buildFormulaRuns,
  buildInlineRuns,
  dedupeNumberedTitle,
  dedupeCaption,
  extractDocumentOutline,
  buildMainThesisDocument,
  buildSummaryReportDocument,
};
