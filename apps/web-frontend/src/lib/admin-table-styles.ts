/**
 * Shared Tailwind class tokens for Admin Portal data tables (`AGENTS.md` Web UI compliance).
 */
export const ADMIN_TABLE_CLASSES = {
  card: 'overflow-hidden rounded-2xl border border-slateDark-100 bg-white shadow-sm',
  scroll: 'overflow-x-auto',
  tableXs: 'w-full text-left text-xs',
  tableSm: 'w-full text-left text-sm',
  thead:
    'border-b border-slateDark-100 bg-slateDark-25 text-[11px] font-bold uppercase tracking-wider text-slateDark-700',
  tbody: 'divide-y divide-slateDark-100 bg-white',
  row: 'transition-colors hover:bg-slateDark-25',
} as const;
