'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');

const {
  docx,
  toLowerRoman,
  buildMainThesisDocument,
  buildSummaryReportDocument,
} = require('./ptit_docx_engine.cjs');

const { Packer } = docx;

// ============================================================================
// Paths & Configuration
// ============================================================================
const REPO_ROOT = path.resolve(__dirname, '../../..');
const THESIS_DIR = path.resolve(REPO_ROOT, 'docs/thesis');

const INPUT_FILES = {
  manifest: path.join(THESIS_DIR, 'assets/manifest.json'),
  part1: path.join(THESIS_DIR, 'data/part1_front_ch1_ch2.json'),
  part2: path.join(THESIS_DIR, 'data/part2_ch3_ch4.json'),
  part3: path.join(THESIS_DIR, 'data/part3_ch5_ch6_end.json'),
};

const OUTPUT_FILES = {
  submissionMainThesis: path.join(THESIS_DIR, 'BCBV_D29.docx'),
  mainThesis: path.join(THESIS_DIR, 'LingoRoad_DoAnTotNghiep_NhomD29.docx'),
  summaryReport: path.join(THESIS_DIR, 'LingoRoad_BaoCaoTomTat_DATN_NhomD29.docx'),
};

const SOFFICE_BIN = 'C:/Program Files/LibreOffice/program/soffice.com';

// ============================================================================
// Input Loading & Validation
// ============================================================================
function checkInputs() {
  const status = {};
  let allReady = true;
  for (const [key, filePath] of Object.entries(INPUT_FILES)) {
    const exists = fs.existsSync(filePath);
    status[key] = { path: filePath, exists };
    if (!exists) allReady = false;
  }
  return { allReady, status };
}

function readJsonStrict(filePath) {
  const raw = fs.readFileSync(filePath, 'utf8');
  return JSON.parse(raw);
}

function loadBundle() {
  const manifest = readJsonStrict(INPUT_FILES.manifest);
  const part1 = readJsonStrict(INPUT_FILES.part1);
  const part2 = readJsonStrict(INPUT_FILES.part2);
  const part3 = readJsonStrict(INPUT_FILES.part3);

  const bundle = {
    metadata: part1.metadata || {},
    frontMatter: part1.frontMatter || {},
    introSections: part1.introSections || [],
    chapters: [
      ...(part1.sections || []),
      ...(part2.sections || []),
      ...(part3.sections || []),
    ],
    conclusion: part3.conclusion || null,
    references: part3.references || null,
    appendices: part3.appendices || null,
    summaryReport: part3.summaryReport || null,
  };

  return { bundle, manifest };
}

// ============================================================================
// LibreOffice PDF Conversion & pdftotext Extraction (in os.tmpdir())
// ============================================================================
function convertDocxToPdf(docxPath, workDir) {
  if (!fs.existsSync(SOFFICE_BIN)) {
    throw new Error(`Không tìm thấy LibreOffice tại: ${SOFFICE_BIN}`);
  }
  execFileSync(
    SOFFICE_BIN,
    [
      '--headless',
      '--norestore',
      '--convert-to',
      'pdf',
      '--outdir',
      workDir,
      docxPath,
    ],
    { stdio: 'pipe', timeout: 180000 }
  );

  const pdfPath = path.join(workDir, `${path.basename(docxPath, '.docx')}.pdf`);
  if (!fs.existsSync(pdfPath)) {
    throw new Error(`LibreOffice không tạo được PDF đầu ra: ${pdfPath}`);
  }
  return pdfPath;
}

function extractPdfPages(pdfPath) {
  const text = execFileSync('pdftotext', ['-enc', 'UTF-8', pdfPath, '-'], {
    encoding: 'utf8',
    maxBuffer: 64 * 1024 * 1024,
    timeout: 60000,
  });
  const rawPages = text.split('\f');
  if (rawPages.length > 0 && rawPages[rawPages.length - 1].trim() === '') {
    rawPages.pop();
  }
  return rawPages;
}

// ============================================================================
// Two-Pass / Multi-Pass Exact Page Matching Engine
// ============================================================================
function stripZeroWidth(s) {
  return String(s || '').replace(/[\u200B\u200C\u200D\uFEFF]/g, '');
}

function normText(s) {
  return stripZeroWidth(s)
    .normalize('NFC')
    .toLowerCase()
    .replace(/[\u2013\u2014\u2212-]/g, ' ')
    .replace(/[\u2018\u2019\u201C\u201D"']/g, ' ')
    .replace(/[^\p{L}\p{N}.]+/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function isHeaderOrFooterLine(line) {
  const n = normText(line);
  if (!n) return true;
  if (n.startsWith('đồ án tốt nghiệp đại học')) return true;
  if (n.includes('trần quang hùng') && n.includes('d22cqptud01')) return true;
  return false;
}

function isDotLeaderLine(line) {
  return /\.{4,}|\u2026{2,}/.test(line);
}

function parsePdfPage(rawPage) {
  const rawLines = String(rawPage || '')
    .replace(/\r\n/g, '\n')
    .split('\n')
    .map((l) => l.trim())
    .filter((l) => l.length > 0);

  // Extract displayed page number from footer if present
  let footerPageLabel = null;
  let endSlice = rawLines.length;
  for (let i = rawLines.length - 1; i >= Math.max(0, rawLines.length - 4); i--) {
    const ln = rawLines[i];
    if (ln.includes('D22CQPTUD01-N')) {
      const m = ln.match(/D22CQPTUD01-N\s+([ivxlcdm]+|\d+)\s*$/i);
      if (m) {
        footerPageLabel = m[1].toLowerCase();
      } else if (i + 1 < rawLines.length && /^([ivxlcdm]+|\d+)$/i.test(rawLines[i + 1])) {
        footerPageLabel = rawLines[i + 1].toLowerCase();
      }
      endSlice = i;
      break;
    }
  }

  // Strip 1-line or 2-line LibreOffice header ('Đồ án tốt nghiệp Đại học' + right header line)
  let startSlice = 0;
  if (rawLines.length > 0 && normText(rawLines[0]).startsWith('đồ án tốt nghiệp đại học')) {
    startSlice = normText(rawLines[0]) === 'đồ án tốt nghiệp đại học' && rawLines.length > 1 ? 2 : 1;
  }

  const bodyLines = rawLines.slice(startSlice, endSlice).filter((l) => !isHeaderOrFooterLine(l));
  const nonTocBodyLines = bodyLines.filter((l) => !isDotLeaderLine(l));

  return {
    rawLines,
    bodyLines,
    nonTocBodyLines,
    rawBodyText: stripZeroWidth(nonTocBodyLines.join(' ')).normalize('NFC'),
    topNorm: normText(nonTocBodyLines.slice(0, 6).join(' ')),
    bodyNorm: normText(nonTocBodyLines.join(' ')),
    footerPageLabel,
  };
}

function findSectionStartPage(parsedPages, title, minIdx, maxIdx = parsedPages.length - 1) {
  const target = normText(title);
  const shortTarget = target.slice(0, Math.min(target.length, 40));

  // First pass: check top of page (first 6 non-header non-TOC lines)
  for (let p = Math.max(0, minIdx); p <= Math.min(maxIdx, parsedPages.length - 1); p++) {
    const pg = parsedPages[p];
    if (pg.topNorm.includes(target) || (shortTarget.length >= 12 && pg.topNorm.includes(shortTarget))) {
      return p;
    }
  }
  // Fallback: check anywhere in non-TOC body
  for (let p = Math.max(0, minIdx); p <= Math.min(maxIdx, parsedPages.length - 1); p++) {
    const pg = parsedPages[p];
    if (pg.bodyNorm.includes(target)) {
      return p;
    }
  }
  return -1;
}

function findBlockInRange(parsedPages, matchText, startIdx, endIdx) {
  const full = normText(matchText);
  if (!full) return -1;

  // Build progressively shorter reliable probes (longest first)
  const words = full.split(' ');
  const probes = [];
  probes.push(full);
  if (full.length > 52) probes.push(full.slice(0, 52).trim());
  if (full.length > 34) probes.push(full.slice(0, 34).trim());
  if (words.length >= 4) probes.push(words.slice(0, 4).join(' '));
  if (words.length >= 3) probes.push(words.slice(0, 3).join(' '));
  if (words.length >= 2) probes.push(words.slice(0, 2).join(' '));

  const lo = Math.max(0, startIdx);
  const hi = Math.min(parsedPages.length - 1, endIdx);

  for (const probe of probes) {
    if (probe.length < 4) continue;
    for (let p = lo; p <= hi; p++) {
      if (parsedPages[p].bodyNorm.includes(probe)) {
        return p;
      }
    }
  }
  return -1;
}

function resolvePageMapFromPdf(rawPages, outline) {
  const parsedPages = rawPages.map(parsePdfPage);
  const pageMap = {};
  const unresolved = [];

  // 1. Locate Roman front-matter sections sequentially (after cover pages)
  const frontEntries = outline.tocEntries.filter((e) => e.isFrontRoman);
  const frontPageIndices = {};
  let cursor = 2; // Cover 1 = 0, Cover 2 = 1 (LỜI CẢM ƠN bắt đầu từ 2 khi không đóng Phiếu giao nhiệm vụ)

  for (const fe of frontEntries) {
    const idx = findSectionStartPage(parsedPages, fe.matchText, cursor);
    if (idx >= 0) {
      frontPageIndices[fe.sectionKey] = idx;
      cursor = idx + 1;
    } else {
      unresolved.push({ kind: 'front_section', id: fe.id, label: fe.label });
    }
  }

  const romanStartIdx = frontPageIndices.loi_cam_on != null ? frontPageIndices.loi_cam_on : 2;

  // 2. Locate all main-body sections sequentially (starting strictly after front matter)
  const mainSectionEntries = outline.tocEntries.filter((e) => !e.isFrontRoman && e.isSectionStart);
  const sectionStartIdx = {};
  const sectionOrder = [];

  for (const se of mainSectionEntries) {
    const idx = findSectionStartPage(parsedPages, se.matchText, cursor);
    if (idx >= 0) {
      sectionStartIdx[se.sectionId] = idx;
      sectionOrder.push({ id: se.sectionId, tocId: se.id, startIdx: idx });
      cursor = idx + 1;
    } else {
      unresolved.push({ kind: 'main_section', id: se.id, label: se.label });
    }
  }

  const arabicStartIdx = sectionOrder.length > 0 ? sectionOrder[0].startIdx : cursor;

  function formatDisplayPage(pdfIdx) {
    if (pdfIdx < 0) return '?';
    if (pdfIdx >= arabicStartIdx) {
      return String(pdfIdx - arabicStartIdx + 1);
    }
    if (pdfIdx >= romanStartIdx) {
      return toLowerRoman(pdfIdx - romanStartIdx + 1);
    }
    return String(pdfIdx + 1);
  }

  // Record front-matter section display pages
  for (const fe of frontEntries) {
    const idx = frontPageIndices[fe.sectionKey];
    pageMap[fe.id] = idx != null ? formatDisplayPage(idx) : '?';
  }

  // Compute bounded PDF page range [startIdx, endIdx] for each main-body section
  const sectionRange = {};
  for (let i = 0; i < sectionOrder.length; i++) {
    const cur = sectionOrder[i];
    const nextStart = i + 1 < sectionOrder.length ? sectionOrder[i + 1].startIdx - 1 : parsedPages.length - 1;
    sectionRange[cur.id] = { startIdx: cur.startIdx, endIdx: Math.max(cur.startIdx, nextStart) };
    pageMap[cur.tocId] = formatDisplayPage(cur.startIdx);
  }

  // 3. Match h2 / h3 entries monotonically within their parent section's page window
  const secCursorToc = {};
  for (const entry of outline.tocEntries) {
    if (entry.isFrontRoman || entry.isSectionStart) continue;
    const range = sectionRange[entry.sectionId];
    if (!range) {
      pageMap[entry.id] = '?';
      unresolved.push({ kind: `h${entry.level}`, id: entry.id, label: entry.label });
      continue;
    }
    const minSearch = secCursorToc[entry.sectionId] != null ? secCursorToc[entry.sectionId] : range.startIdx;
    let found = findBlockInRange(parsedPages, entry.matchText, minSearch, range.endIdx);
    if (found < 0 && minSearch > range.startIdx) {
      found = findBlockInRange(parsedPages, entry.matchText, range.startIdx, range.endIdx);
    }
    if (found >= 0) {
      pageMap[entry.id] = formatDisplayPage(found);
      secCursorToc[entry.sectionId] = found;
    } else {
      pageMap[entry.id] = formatDisplayPage(minSearch);
      unresolved.push({ kind: `h${entry.level}`, id: entry.id, label: entry.label });
    }
  }

  // 4. Match Table captions monotonically within their parent section's page window
  const secCursorTbl = {};
  for (const entry of outline.tableEntries) {
    const range = sectionRange[entry.sectionId];
    if (!range) {
      pageMap[entry.id] = '?';
      unresolved.push({ kind: 'table', id: entry.id, label: entry.label });
      continue;
    }
    const minSearch = secCursorTbl[entry.sectionId] != null ? secCursorTbl[entry.sectionId] : range.startIdx;
    let found = findBlockInRange(parsedPages, entry.matchText, minSearch, range.endIdx);
    if (found < 0) {
      found = findBlockInRange(parsedPages, `Bảng ${entry.number}`, minSearch, range.endIdx);
    }
    if (found < 0 && minSearch > range.startIdx) {
      found = findBlockInRange(parsedPages, entry.matchText, range.startIdx, range.endIdx);
    }
    if (found >= 0) {
      pageMap[entry.id] = formatDisplayPage(found);
      secCursorTbl[entry.sectionId] = found;
    } else {
      pageMap[entry.id] = formatDisplayPage(minSearch);
      unresolved.push({ kind: 'table', id: entry.id, label: entry.label });
    }
  }

  // 5. Match Figure captions monotonically within their parent section's page window
  const secCursorFig = {};
  for (const entry of outline.figureEntries) {
    const range = sectionRange[entry.sectionId];
    if (!range) {
      pageMap[entry.id] = '?';
      unresolved.push({ kind: 'figure', id: entry.id, label: entry.label });
      continue;
    }
    const minSearch = secCursorFig[entry.sectionId] != null ? secCursorFig[entry.sectionId] : range.startIdx;
    let found = findBlockInRange(parsedPages, entry.matchText, minSearch, range.endIdx);
    if (found < 0) {
      found = findBlockInRange(parsedPages, `Hình ${entry.number}`, minSearch, range.endIdx);
    }
    if (found < 0 && minSearch > range.startIdx) {
      found = findBlockInRange(parsedPages, entry.matchText, range.startIdx, range.endIdx);
    }
    if (found >= 0) {
      pageMap[entry.id] = formatDisplayPage(found);
      secCursorFig[entry.sectionId] = found;
    } else {
      pageMap[entry.id] = formatDisplayPage(minSearch);
      unresolved.push({ kind: 'figure', id: entry.id, label: entry.label });
    }
  }

  // 6. Match first main-body page occurrence for each abbreviation (Mục II.4 QĐ 449/QĐ-HV)
  for (const abbr of outline.abbrEntries || []) {
    const escapedTerm = abbr.term.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const termRe = new RegExp(`(?<![\\p{L}\\p{N}])${escapedTerm}(?![\\p{L}\\p{N}])`, 'u');
    let found = -1;
    for (let p = arabicStartIdx; p < parsedPages.length; p++) {
      if (termRe.test(parsedPages[p].rawBodyText)) {
        found = p;
        break;
      }
    }
    if (found < 0 && abbr.fullEn) {
      found = findBlockInRange(parsedPages, abbr.fullEn, arabicStartIdx, parsedPages.length - 1);
    }
    if (found >= 0) {
      pageMap[abbr.id] = formatDisplayPage(found);
    } else {
      pageMap[abbr.id] = '?';
      unresolved.push({ kind: 'abbreviation', id: abbr.id, label: abbr.term });
    }
  }

  // Cross-check footer page numbers rendered by LibreOffice
  let footerMismatches = 0;
  for (let p = romanStartIdx; p < parsedPages.length; p++) {
    const expected = formatDisplayPage(p);
    const actual = parsedPages[p].footerPageLabel;
    if (actual && actual !== expected) {
      footerMismatches++;
    }
  }

  return {
    pageMap,
    unresolved,
    stats: {
      totalPdfPages: parsedPages.length,
      coverAndTaskPages: romanStartIdx,
      romanPageCount: arabicStartIdx - romanStartIdx,
      romanRange: `${toLowerRoman(1)}..${toLowerRoman(Math.max(1, arabicStartIdx - romanStartIdx))}`,
      arabicPageCount: parsedPages.length - arabicStartIdx,
      arabicRange: `1..${Math.max(1, parsedPages.length - arabicStartIdx)}`,
      footerMismatches,
    },
  };
}

function writeDocxSafe(targetPath, buffer) {
  fs.mkdirSync(path.dirname(targetPath), { recursive: true });
  try {
    fs.writeFileSync(targetPath, buffer);
    return { writtenPath: targetPath, usedFallback: false };
  } catch (err) {
    if (err && (err.code === 'EBUSY' || err.code === 'EPERM' || err.code === 'EACCES')) {
      const parsed = path.parse(targetPath);
      const fallbackPath = path.join(parsed.dir, `${parsed.name}_ChuanInAn${parsed.ext}`);
      fs.writeFileSync(fallbackPath, buffer);
      console.warn(
        `  [KHÓA FILE WORD: ${err.code}] '${targetPath}' đang mở -> Đã xuất bản chuẩn in ấn tại: ${fallbackPath}`
      );
      return { writtenPath: fallbackPath, usedFallback: true };
    }
    throw err;
  }
}

// ============================================================================
// Build Pipelines
// ============================================================================
async function buildBook1MainThesis(bundle, manifest, workDir) {
  console.log('\n=== [CUỐN 1] BIÊN DỊCH QUYỂN ĐỒ ÁN TỐT NGHIỆP (MULTI-PASS PAGE SYNC) ===');

  let currentPageMap = {};
  let finalBuffer = null;
  let finalResult = null;
  const maxPasses = 4;

  for (let pass = 1; pass <= maxPasses; pass++) {
    const { doc, outline } = buildMainThesisDocument({
      bundle,
      manifest,
      repoRoot: REPO_ROOT,
      pageMap: currentPageMap,
    });

    const buf = await Packer.toBuffer(doc);
    const tmpDocx = path.join(workDir, `main_pass${pass}.docx`);
    fs.writeFileSync(tmpDocx, buf);

    const tmpPdf = convertDocxToPdf(tmpDocx, workDir);
    const rawPages = extractPdfPages(tmpPdf);
    const resolved = resolvePageMapFromPdf(rawPages, outline);

    const prevJson = JSON.stringify(currentPageMap);
    const nextJson = JSON.stringify(resolved.pageMap);
    const converged = pass >= 2 && prevJson === nextJson;

    const frontCoverLabel = resolved.stats.coverAndTaskPages === 2 ? 'Bìa chính + Bìa phụ' : 'Bìa+Nhiệm vụ';
    console.log(
      `  Pass ${pass}: ${resolved.stats.totalPdfPages} trang PDF ` +
        `(${frontCoverLabel}: ${resolved.stats.coverAndTaskPages}, ` +
        `Tiền văn: ${resolved.stats.romanRange}, ` +
        `Nội dung: ${resolved.stats.arabicRange}, ` +
        `Unresolved: ${resolved.unresolved.length}, ` +
        `FooterMismatch: ${resolved.stats.footerMismatches})` +
        (converged ? ' -> ĐÃ HỘI TỤ 100%!' : '')
    );

    finalBuffer = buf;
    finalResult = { ...resolved, outline };

    if (converged) {
      break;
    }
    currentPageMap = resolved.pageMap;
  }

  if (finalResult.unresolved.length > 0) {
    console.warn('  [CẢNH BÁO] Các mục chưa khớp chính xác tuyệt đối:');
    for (const u of finalResult.unresolved) {
      console.warn(`    - (${u.kind}) ${u.id}: ${u.label}`);
    }
  }

  const submissionWriteRes = writeDocxSafe(OUTPUT_FILES.submissionMainThesis, finalBuffer);
  console.log(
    `  -> Đã xuất (tệp nộp chính thức): ${submissionWriteRes.writtenPath} (${(finalBuffer.length / 1024).toFixed(1)} KB)`
  );
  const syncWriteRes = writeDocxSafe(OUTPUT_FILES.mainThesis, finalBuffer);
  console.log(
    `  -> Đã xuất (bản đồng bộ)       : ${syncWriteRes.writtenPath} (${(finalBuffer.length / 1024).toFixed(1)} KB)`
  );

  // Print concise TOC verification table
  console.log('  --- Tóm tắt Mục lục chính (Level 1) ---');
  for (const e of finalResult.outline.tocEntries.filter((x) => x.level === 1)) {
    console.log(`    [${finalResult.pageMap[e.id]}] ${e.label}`);
  }
  console.log(
    `  --- Tổng mục lục: ${finalResult.outline.tocEntries.length} mục | ` +
      `Chữ viết tắt: ${finalResult.outline.abbrEntries.length} | ` +
      `Bảng: ${finalResult.outline.tableEntries.length} | Hình: ${finalResult.outline.figureEntries.length} ---`
  );

  return {
    ...finalResult,
    writtenPath: submissionWriteRes.writtenPath,
    syncedPath: syncWriteRes.writtenPath,
  };
}

async function buildBook2SummaryReport(bundle, manifest, workDir) {
  console.log('\n=== [CUỐN 2] BIÊN DỊCH BÁO CÁO TÓM TẮT ĐATN (MẪU 11 — 8 ĐẾN 16 TRANG) ===');

  const profiles = [
    {
      name: 'standard-12pt',
      bodySize: 24,
      lineSpacing: 280, // ~1.17x (PTIT permits size 12 or 13, line spacing 1.1–1.2)
      paraBefore: 58,
      paraAfter: 58,
      figureScale: 1.0,
      tableFontSize: 24,
      maxFigureHeightCm: 20.5,
    },
    {
      name: 'balanced-12.5pt',
      bodySize: 25,
      lineSpacing: 268,
      paraBefore: 48,
      paraAfter: 48,
      figureScale: 1.0,
      tableFontSize: 23,
      maxFigureHeightCm: 20.5,
    },
    {
      name: 'compact-12pt',
      bodySize: 24,
      lineSpacing: 264,
      paraBefore: 40,
      paraAfter: 40,
      figureScale: 0.92,
      tableFontSize: 23,
      maxFigureHeightCm: 18.5,
    },
    {
      name: 'dense-12pt',
      bodySize: 24,
      lineSpacing: 254,
      paraBefore: 30,
      paraAfter: 30,
      figureScale: 0.82,
      tableFontSize: 22,
      maxFigureHeightCm: 16.0,
    },
  ];

  async function renderWithProfile(profile) {
    const doc = buildSummaryReportDocument({
      metadata: bundle.metadata,
      summaryReport: bundle.summaryReport,
      manifest,
      repoRoot: REPO_ROOT,
      layoutProfile: profile,
    });
    const buf = await Packer.toBuffer(doc);
    const tmpDocx = path.join(workDir, `summary_${profile.name}.docx`);
    fs.writeFileSync(tmpDocx, buf);
    const tmpPdf = convertDocxToPdf(tmpDocx, workDir);
    const rawPages = extractPdfPages(tmpPdf);
    return { buf, pageCount: rawPages.length, profile };
  }

  let best = await renderWithProfile(profiles[0]);
  console.log(`  Thử profile '${best.profile.name}': ${best.pageCount} trang PDF`);

  if (best.pageCount > 15) {
    const r2 = await renderWithProfile(profiles[1]);
    console.log(`  Thử profile '${r2.profile.name}': ${r2.pageCount} trang PDF`);
    best = r2;
    if (best.pageCount > 15) {
      const r3 = await renderWithProfile(profiles[2]);
      console.log(`  Thử profile '${r3.profile.name}': ${r3.pageCount} trang PDF`);
      best = r3;
      if (best.pageCount > 16) {
        const r4 = await renderWithProfile(profiles[3]);
        console.log(`  Thử profile '${r4.profile.name}': ${r4.pageCount} trang PDF`);
        best = r4;
      }
    }
  }

  const writeRes = writeDocxSafe(OUTPUT_FILES.summaryReport, best.buf);
  console.log(
    `  -> Đã xuất: ${writeRes.writtenPath} (${(best.buf.length / 1024).toFixed(1)} KB, ${best.pageCount} trang PDF, profile=${best.profile.name})`
  );

  if (best.pageCount < 8 || best.pageCount > 16) {
    console.warn(`  [CẢNH BÁO] Số trang Báo cáo tóm tắt (${best.pageCount}) nằm ngoài khung 8–16 trang!`);
  }

  return { ...best, writtenPath: writeRes.writtenPath };
}

// ============================================================================
// Main Entrypoint
// ============================================================================
async function main() {
  const args = process.argv.slice(2);
  const { allReady, status } = checkInputs();

  if (args.includes('--check-inputs')) {
    console.log(JSON.stringify({ allReady, status }, null, 2));
    process.exit(allReady ? 0 : 2);
  }

  if (!allReady) {
    console.error('Chưa đủ 4 tệp đầu vào để biên dịch DOCX:');
    for (const [k, info] of Object.entries(status)) {
      console.error(`  [${info.exists ? 'OK' : 'MISSING'}] ${k}: ${info.path}`);
    }
    process.exit(2);
  }

  const { bundle, manifest } = loadBundle();
  const workDir = fs.mkdtempSync(path.join(os.tmpdir(), 'lingoroad_docx_build_'));

  try {
    const book1 = await buildBook1MainThesis(bundle, manifest, workDir);
    const book2 = await buildBook2SummaryReport(bundle, manifest, workDir);

    const frontCoverLabel = book1.stats.coverAndTaskPages === 2 ? 'Bìa chính + Bìa phụ' : 'Bìa+Nhiệm vụ';
    console.log('\n=== HOÀN TẤT BIÊN DỊCH BỘ ĐỒ ÁN TỐT NGHIỆP PTIT (NHÓM D29) ===');
    console.log(`  1. Quyển chính (nộp): ${book1.writtenPath} -> ${book1.stats.totalPdfPages} trang PDF (${frontCoverLabel}: ${book1.stats.coverAndTaskPages}, Tiền văn: ${book1.stats.romanRange}, Nội dung: ${book1.stats.arabicRange})`);
    console.log(`     Bản đồng bộ      : ${book1.syncedPath}`);
    console.log(`  2. Báo cáo tóm tắt  : ${book2.writtenPath} -> ${book2.pageCount} trang PDF (chuẩn 8–16 trang)`);
  } finally {
    fs.rmSync(workDir, { recursive: true, force: true });
  }
}

main().catch((err) => {
  console.error('[LỖI BIÊN DỊCH DOCX]', err);
  process.exit(1);
});
