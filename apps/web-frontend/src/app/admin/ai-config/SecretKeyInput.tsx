'use client';

import React, { useEffect, useState } from 'react';
import { Eye, EyeOff, RotateCcw, Trash2 } from 'lucide-react';
import type { SecretStatusView } from '@/types/admin';

const MASKED_PLACEHOLDER_VALUE = '••••••••••••••••••••';

interface SecretStatusBadgeProps {
  status: SecretStatusView;
  clearRequested: boolean;
}

export function SecretStatusBadge({
  status,
  clearRequested,
}: SecretStatusBadgeProps): React.ReactElement {
  if (clearRequested) {
    return (
      <span className="rounded-full border border-red-200 bg-red-50 px-2.5 py-0.5 font-mono text-[11px] font-semibold text-red-700">
        Sẽ xóa key DB khi lưu
      </span>
    );
  }
  if (status.effectiveSource === 'database') {
    return (
      <span className="rounded-full border border-emerald-200 bg-emerald-50 px-2.5 py-0.5 font-mono text-[11px] font-semibold text-emerald-700">
        Cấu hình thành công
      </span>
    );
  }
  if (status.effectiveSource === 'env') {
    return (
      <span className="rounded-full border border-brand-200 bg-brand-50 px-2.5 py-0.5 font-mono text-[11px] font-semibold text-brand-700">
        Đang dùng .env
      </span>
    );
  }
  return (
    <span className="rounded-full border border-slateDark-200 bg-slateDark-50 px-2.5 py-0.5 font-mono text-[11px] font-semibold text-slateDark-600">
      Chưa cấu hình
    </span>
  );
}

interface SecretClearButtonProps {
  configuredInDb: boolean;
  clearRequested: boolean;
  onToggle: () => void;
}

export function SecretClearButton({
  configuredInDb,
  clearRequested,
  onToggle,
}: SecretClearButtonProps): React.ReactElement | null {
  if (!configuredInDb) {
    return null;
  }

  return (
    <button
      type="button"
      onClick={onToggle}
      className={`inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1 text-[11px] font-semibold transition-colors ${
        clearRequested
          ? 'border-slateDark-200 bg-white text-slateDark-700 hover:bg-slateDark-50'
          : 'border-red-200 bg-red-50 text-red-700 hover:bg-red-100'
      }`}
    >
      {clearRequested ? (
        <>
          <RotateCcw className="h-3.5 w-3.5" />
          <span>Hoàn tác xóa</span>
        </>
      ) : (
        <>
          <Trash2 className="h-3.5 w-3.5" />
          <span>Xóa key</span>
        </>
      )}
    </button>
  );
}

interface SecretKeyInputProps {
  id: string;
  label: string;
  status: SecretStatusView;
  value: string;
  clearRequested: boolean;
  onChange: (nextValue: string) => void;
  placeholderNew?: string;
}

export function SecretKeyInput({
  id,
  label,
  status,
  value,
  clearRequested,
  onChange,
  placeholderNew = 'Nhập API key',
}: SecretKeyInputProps): React.ReactElement {
  const [revealed, setRevealed] = useState(false);
  const [focused, setFocused] = useState(false);

  useEffect(() => {
    if (!value || clearRequested) {
      setRevealed(false);
    }
  }, [value, clearRequested]);

  const hasStoredKey = status.effectiveSource === 'database';
  const showingStoredMask =
    !clearRequested && hasStoredKey && value.length === 0 && !focused;

  const displayValue = showingStoredMask ? MASKED_PLACEHOLDER_VALUE : value;
  const maskText = displayValue.length > 0 && (!revealed || showingStoredMask);

  return (
    <div className="space-y-1.5">
      <label htmlFor={id} className="block text-xs font-semibold text-slateDark-800">
        {label}
      </label>

      <div className="relative">
        <input
          id={id}
          name={`ai-secret-${id}`}
          type="text"
          autoComplete="off"
          data-form-type="other"
          data-lpignore="true"
          data-1p-ignore="true"
          readOnly={!focused}
          spellCheck={false}
          disabled={clearRequested}
          value={displayValue}
          style={
            maskText
              ? ({ WebkitTextSecurity: 'disc' } as React.CSSProperties)
              : undefined
          }
          onFocus={() => setFocused(true)}
          onBlur={() => setFocused(false)}
          onChange={(e) => {
            const next = e.target.value;
            if (showingStoredMask) {
              onChange('');
              return;
            }
            onChange(next);
          }}
          placeholder={placeholderNew}
          className="w-full rounded-xl border border-slateDark-200 bg-white py-2.5 pl-3.5 pr-10 font-mono text-xs text-slateDark-900 placeholder:font-sans placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20 disabled:cursor-not-allowed disabled:bg-slateDark-50 disabled:text-slateDark-400"
        />
        <button
          type="button"
          aria-label={revealed ? 'Ẩn key' : 'Hiện key'}
          title={
            showingStoredMask
              ? 'Key đang lưu được bảo vệ, không thể xem lại'
              : revealed
                ? 'Ẩn key'
                : 'Hiện key vừa nhập'
          }
          onClick={() => setRevealed((prev) => !prev)}
          disabled={clearRequested || showingStoredMask}
          className="absolute right-2.5 top-1/2 -translate-y-1/2 rounded-md p-1 text-slateDark-500 hover:bg-slateDark-100 hover:text-slateDark-800 disabled:cursor-not-allowed disabled:opacity-40"
        >
          {revealed && !showingStoredMask ? (
            <EyeOff className="h-4 w-4" />
          ) : (
            <Eye className="h-4 w-4" />
          )}
        </button>
      </div>
    </div>
  );
}
