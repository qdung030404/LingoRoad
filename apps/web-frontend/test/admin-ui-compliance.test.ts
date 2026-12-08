import { describe, test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { ADMIN_TABLE_CLASSES } from '../src/lib/admin-table-styles';
import { sliceClientPage } from '../src/lib/use-client-pagination';

const SRC_ROOT = resolve(__dirname, '../src');
const ADMIN_ROOT = join(SRC_ROOT, 'app', 'admin');

function walkFiles(dir: string): string[] {
  const results: string[] = [];
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkFiles(full));
    } else if (entry.isFile() && /\.(ts|tsx)$/.test(entry.name)) {
      results.push(full);
    }
  }
  return results;
}

describe('useClientPagination sliceClientPage', () => {
  test('handles empty lists cleanly without NaN or negative offsets', () => {
    const result = sliceClientPage<string>([], 3, 10);
    assert.deepEqual(result, {
      page: 1,
      limit: 10,
      total: 0,
      totalPages: 0,
      paginatedItems: [],
    });
  });

  test('slices requested page accurately and clamps out-of-range pages', () => {
    const items = Array.from({ length: 25 }, (_unused, idx) => `row-${idx + 1}`);

    const page2 = sliceClientPage(items, 2, 10);
    assert.equal(page2.page, 2);
    assert.equal(page2.totalPages, 3);
    assert.equal(page2.paginatedItems.length, 10);
    assert.equal(page2.paginatedItems[0], 'row-11');
    assert.equal(page2.paginatedItems[9], 'row-20');

    const clampedHigh = sliceClientPage(items, 99, 10);
    assert.equal(clampedHigh.page, 3);
    assert.deepEqual(clampedHigh.paginatedItems, [
      'row-21',
      'row-22',
      'row-23',
      'row-24',
      'row-25',
    ]);

    const clampedLow = sliceClientPage(items, 0, 10);
    assert.equal(clampedLow.page, 1);
    assert.equal(clampedLow.paginatedItems[0], 'row-1');
  });

  test('falls back safely to default page size when limit is invalid', () => {
    const items = Array.from({ length: 12 }, (_unused, idx) => idx);
    const result = sliceClientPage(items, 1, 0);
    assert.equal(result.limit, 10);
    assert.equal(result.totalPages, 2);
    assert.equal(result.paginatedItems.length, 10);
  });
});

describe('AGENTS.md Web UI Admin & Pagination Compliance', () => {
  test('every Admin Portal data table integrates GlobalPagination and ADMIN_TABLE_CLASSES', () => {
    const adminFiles = walkFiles(ADMIN_ROOT);
    const tableFiles = adminFiles.filter((filePath) =>
      readFileSync(filePath, 'utf8').includes('<table'),
    );

    assert.ok(
      tableFiles.length >= 12,
      `Expected >= 12 Admin table files, found ${tableFiles.length}`,
    );

    for (const filePath of tableFiles) {
      const source = readFileSync(filePath, 'utf8');
      assert.ok(
        source.includes('<GlobalPagination'),
        `${filePath} renders <table> without <GlobalPagination />`,
      );
      assert.ok(
        source.includes('ADMIN_TABLE_CLASSES.thead') &&
          source.includes('ADMIN_TABLE_CLASSES.row'),
        `${filePath} must use ADMIN_TABLE_CLASSES.thead and ADMIN_TABLE_CLASSES.row`,
      );
    }

    assert.ok(ADMIN_TABLE_CLASSES.thead.includes('uppercase'));
    assert.ok(ADMIN_TABLE_CLASSES.thead.includes('tracking-wider'));
    assert.ok(ADMIN_TABLE_CLASSES.row.includes('hover:bg-slateDark-25'));
  });

  test('SystemOrphanMediaSection does not hard-truncate orphans to 100 rows', () => {
    const orphanSection = readFileSync(
      join(ADMIN_ROOT, 'system', 'SystemOrphanMediaSection.tsx'),
      'utf8',
    );
    assert.ok(!orphanSection.includes('.slice(0, 100)'));
  });

  test('globals.css .btn-primary meets WCAG AA (>= 4.5:1) with !important white text in all states', () => {
    const css = readFileSync(join(SRC_ROOT, 'app', 'globals.css'), 'utf8');
    assert.ok(css.includes('background-color: #1e713b !important'));
    assert.ok(css.includes('background-color: #20623f !important'));
    assert.ok(css.includes('color: #ffffff !important'));
    assert.ok(css.includes('.btn-primary:hover'));
    assert.ok(css.includes('.btn-primary:focus'));
    assert.ok(css.includes('.btn-primary:active'));
  });

  test('Admin Portal solid primary/active buttons enforce !important white text and zero bg-emerald-600 drift', () => {
    const adminFiles = walkFiles(ADMIN_ROOT);
    for (const filePath of adminFiles) {
      const lines = readFileSync(filePath, 'utf8').split(/\r?\n/);
      for (let i = 0; i < lines.length; i += 1) {
        const line = lines[i];
        const contextWindow = lines.slice(Math.max(0, i - 10), i + 1).join('\n');
        const isInteractiveButton =
          /<button\b/.test(contextWindow) && !/<span\b[^>]*$/.test(lines[i - 1] ?? '');

        assert.ok(
          !line.includes('bg-emerald-600') || !line.includes('text-white'),
          `${filePath}:${i + 1} uses bg-emerald-600 button instead of .btn-primary`,
        );
        if (
          isInteractiveButton &&
          (line.includes('bg-brand-600') || line.includes('bg-brand-700')) &&
          line.includes('text-white')
        ) {
          assert.ok(
            line.includes('!text-white') &&
              line.includes('hover:!text-white') &&
              line.includes('active:!text-white'),
            `${filePath}:${i + 1} primary/active brand button must enforce !text-white hover:!text-white active:!text-white`,
          );
        }
      }
    }
  });
});
