import React from 'react';

type StatTone = 'green' | 'emerald' | 'amber' | 'slate' | 'peach' | 'mint' | 'honey' | 'warmGray';

interface LegacyStatCardProps {
  label: string;
  value: string | number;
  subtitle: string;
  icon: React.ReactNode;
  tone?: StatTone;
}

export const STAT_CARD_ICON_TONES: Record<StatTone, string> = {
  green: 'bg-brand-25 text-brand-700',
  emerald: 'bg-emerald-50 text-emerald-700',
  amber: 'bg-amber-50 text-amber-700',
  slate: 'bg-slateDark-50 text-slateDark-800',
  peach: 'bg-[#FFF1EE] text-[#9A3412]',
  mint: 'bg-[#DAF2E5] text-[#115E50]',
  honey: 'bg-[#FEDEA5] text-[#78480C]',
  warmGray: 'bg-[#EFEEEC] text-[#55534F]',
};

const CORNER_TONE_CLASSES: Record<StatTone, string> = {
  green: 'bg-brand-50/75',
  emerald: 'bg-emerald-50/80',
  amber: 'bg-amber-50/80',
  slate: 'bg-slateDark-100/70',
  peach: 'bg-[#FDE4E0]',
  mint: 'bg-[#DAF2E5]/80',
  honey: 'bg-[#FEDEA5]/65',
  warmGray: 'bg-[#EFEEEC]',
};

export function LegacyStatCard({
  label,
  value,
  subtitle,
  icon,
  tone = 'green',
}: LegacyStatCardProps): React.ReactElement {
  return (
    <div className="relative overflow-hidden rounded-2xl border border-slateDark-100 bg-white p-5 shadow-sm transition hover:border-brand-200">
      <div className="relative z-10 flex items-start justify-between gap-3">
        <span className="text-xs font-medium text-slateDark-700">{label}</span>
        <div
          className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${STAT_CARD_ICON_TONES[tone]}`}
        >
          {icon}
        </div>
      </div>

      <p className="relative z-10 mt-3 text-3xl font-extrabold tracking-tight text-slateDark-900">
        {value}
      </p>
      <p className="relative z-10 mt-1 text-xs text-slateDark-700">
        {subtitle}
      </p>

      <div
        aria-hidden="true"
        className={`pointer-events-none absolute bottom-0 right-0 size-11 rounded-tl-full ${CORNER_TONE_CLASSES[tone]}`}
      />
    </div>
  );
}
