'use client';

import React, { useMemo, useState } from 'react';
import {
  Activity,
  Cpu,
  Download,
  Loader2,
  Search,
  ShieldAlert,
  ShieldCheck,
} from 'lucide-react';
import type { AiConnectionTestResult, AiModelsListResult } from '@/types/admin';

export interface AiModelsFormState {
  llmModelVersion: string;
  speakingContentModel: string;
}

interface AiModelsSectionProps {
  form: AiModelsFormState;
  busy?: boolean;
  testingLlm: boolean;
  loadingModels: boolean;
  testResult: AiConnectionTestResult | null;
  modelsResult: AiModelsListResult | null;
  onChange: <K extends keyof AiModelsFormState>(
    key: K,
    value: AiModelsFormState[K],
  ) => void;
  onTestLlm: () => void;
  onFetchModels: () => void;
}

const SUGGESTED_MODELS = [
  'gemini-2.5-flash',
  'gemini-2.5-pro',
  'gpt-4o-mini',
  'gpt-4.1-mini',
] as const;

type ModelApplyTarget = 'llmModelVersion' | 'speakingContentModel';

export function AiModelsSection({
  form,
  busy = false,
  testingLlm,
  loadingModels,
  testResult,
  modelsResult,
  onChange,
  onTestLlm,
  onFetchModels,
}: AiModelsSectionProps): React.ReactElement {
  const [applyTarget, setApplyTarget] =
    useState<ModelApplyTarget>('llmModelVersion');
  const [modelFilter, setModelFilter] = useState('');

  const filteredModels = useMemo(() => {
    const list = modelsResult?.models ?? [];
    const q = modelFilter.trim().toLowerCase();
    if (!q) return list;
    return list.filter((m) => m.toLowerCase().includes(q));
  }, [modelsResult, modelFilter]);

  return (
    <section className="rounded-2xl border border-slateDark-100 bg-white p-6 shadow-sm">
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-brand-50 text-brand-700">
            <Cpu className="h-4 w-4" />
          </div>
          <div>
            <h2 className="text-base font-bold text-slateDark-900">
              Cấu hình Model AI
            </h2>
            <p className="text-xs text-slateDark-600">
              Chọn tên model dùng cho gia sư AI, chấm bài viết và chấm nội dung Speaking.
            </p>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            disabled={busy || loadingModels || testingLlm}
            onClick={onFetchModels}
            className="inline-flex items-center gap-2 rounded-xl border border-slateDark-200 bg-white px-3.5 py-2 text-xs font-semibold text-slateDark-800 transition-colors hover:bg-slateDark-50 disabled:opacity-50"
          >
            {loadingModels ? (
              <Loader2 className="h-3.5 w-3.5 animate-spin" />
            ) : (
              <Download className="h-3.5 w-3.5" />
            )}
            <span>
              {loadingModels ? 'Đang tải model...' : 'Tải danh sách model'}
            </span>
          </button>

          <button
            type="button"
            disabled={busy || testingLlm || loadingModels}
            onClick={onTestLlm}
            className="inline-flex items-center gap-2 rounded-xl border border-brand-300 bg-brand-50 px-3.5 py-2 text-xs font-semibold text-brand-800 transition-colors hover:bg-brand-100 disabled:opacity-50"
          >
            {testingLlm ? (
              <Loader2 className="h-3.5 w-3.5 animate-spin" />
            ) : (
              <Activity className="h-3.5 w-3.5" />
            )}
            <span>
              {testingLlm ? 'Đang kiểm tra...' : 'Kiểm tra kết nối LLM'}
            </span>
          </button>
        </div>
      </div>

      <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
        <div className="space-y-1.5">
          <label
            htmlFor="llm-model-version"
            className="text-xs font-semibold text-slateDark-800"
          >
            LINGOROAD_LLM_MODEL_VERSION (Model LLM chính)
          </label>
          <input
            id="llm-model-version"
            type="text"
            value={form.llmModelVersion}
            onChange={(e) => onChange('llmModelVersion', e.target.value)}
            placeholder="gemini-2.5-flash"
            className="w-full rounded-xl border border-slateDark-200 bg-white px-3.5 py-2.5 font-mono text-xs text-slateDark-900 placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20"
          />
          <div className="flex flex-wrap items-center gap-1.5 pt-1">
            <span className="text-[11px] text-slateDark-500">Gợi ý:</span>
            {SUGGESTED_MODELS.map((m) => (
              <button
                key={m}
                type="button"
                onClick={() => onChange('llmModelVersion', m)}
                className="rounded-lg border border-slateDark-200 bg-slateDark-25 px-2 py-0.5 font-mono text-[11px] text-slateDark-700 hover:border-brand-300 hover:bg-brand-50 hover:text-brand-800"
              >
                {m}
              </button>
            ))}
          </div>
        </div>

        <div className="space-y-1.5">
          <label
            htmlFor="speaking-content-model"
            className="text-xs font-semibold text-slateDark-800"
          >
            SPEAKING_CONTENT_MODEL (Chấm nội dung Speaking)
          </label>
          <input
            id="speaking-content-model"
            type="text"
            value={form.speakingContentModel}
            onChange={(e) => onChange('speakingContentModel', e.target.value)}
            placeholder="gemini-2.5-flash"
            className="w-full rounded-xl border border-slateDark-200 bg-white px-3.5 py-2.5 font-mono text-xs text-slateDark-900 placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20"
          />
          <p className="text-[11px] text-slateDark-500">
            Bắt buộc để thành phần <code className="font-mono">speaking_content</code> đạt trạng thái <code className="font-mono">ready</code>.
          </p>
        </div>
      </div>

      {/* Fetched Models Picker */}
      {modelsResult && (
        <div
          className={`mt-4 rounded-xl border p-4 text-xs ${
            modelsResult.ok
              ? 'border-slateDark-200 bg-slateDark-25/70'
              : 'border-red-200 bg-red-50 text-red-900'
          }`}
        >
          <div className="flex flex-wrap items-center justify-between gap-2">
            <p className="font-semibold text-slateDark-900">
              {modelsResult.message}
            </p>
            {modelsResult.ok && modelsResult.models.length > 0 && (
              <div className="flex flex-wrap items-center gap-1.5">
                <span className="text-[11px] text-slateDark-600">
                  Click để gán cho:
                </span>
                <button
                  type="button"
                  onClick={() => setApplyTarget('llmModelVersion')}
                  className={`rounded-lg border px-2 py-0.5 text-[11px] font-semibold transition-colors ${
                    applyTarget === 'llmModelVersion'
                      ? 'border-brand-500 bg-brand-50 text-brand-800'
                      : 'border-slateDark-200 bg-white text-slateDark-700 hover:bg-slateDark-50'
                  }`}
                >
                  LLM chính
                </button>
                <button
                  type="button"
                  onClick={() => setApplyTarget('speakingContentModel')}
                  className={`rounded-lg border px-2 py-0.5 text-[11px] font-semibold transition-colors ${
                    applyTarget === 'speakingContentModel'
                      ? 'border-brand-500 bg-brand-50 text-brand-800'
                      : 'border-slateDark-200 bg-white text-slateDark-700 hover:bg-slateDark-50'
                  }`}
                >
                  Speaking Content
                </button>
              </div>
            )}
          </div>

          {modelsResult.ok && modelsResult.models.length > 0 && (
            <div className="mt-3 space-y-2.5">
              {modelsResult.models.length > 10 && (
                <div className="relative max-w-xs">
                  <Search className="pointer-events-none absolute left-2.5 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-slateDark-400" />
                  <input
                    type="text"
                    value={modelFilter}
                    onChange={(e) => setModelFilter(e.target.value)}
                    placeholder="Lọc nhanh tên model..."
                    className="w-full rounded-lg border border-slateDark-200 bg-white py-1.5 pl-8 pr-3 font-mono text-[11px] text-slateDark-900 placeholder:font-sans placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none"
                  />
                </div>
              )}

              <div className="flex max-h-44 flex-wrap gap-1.5 overflow-y-auto pr-1">
                {filteredModels.map((modelId) => {
                  const isActive = form[applyTarget] === modelId;
                  return (
                    <button
                      key={modelId}
                      type="button"
                      onClick={() => onChange(applyTarget, modelId)}
                      className={`rounded-lg border px-2.5 py-1 font-mono text-[11px] transition-colors ${
                        isActive
                          ? 'border-brand-500 bg-brand-50 font-semibold text-brand-800'
                          : 'border-slateDark-200 bg-white text-slateDark-700 hover:border-brand-300 hover:bg-brand-25 hover:text-brand-800'
                      }`}
                    >
                      {modelId}
                    </button>
                  );
                })}
                {filteredModels.length === 0 && (
                  <span className="text-[11px] text-slateDark-500">
                    Không có model nào khớp bộ lọc.
                  </span>
                )}
              </div>
            </div>
          )}
        </div>
      )}

      {testResult && (
        <div
          className={`mt-4 flex items-start gap-2.5 rounded-xl border px-4 py-3 text-xs ${
            testResult.ok
              ? 'border-emerald-200 bg-emerald-50 text-emerald-900'
              : 'border-red-200 bg-red-50 text-red-900'
          }`}
        >
          {testResult.ok ? (
            <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />
          ) : (
            <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0 text-red-600" />
          )}
          <div className="min-w-0 flex-1">
            <p className="font-semibold">{testResult.message}</p>
            <p className="mt-0.5 font-mono text-[11px] opacity-80">
              Provider: {testResult.provider}
              {testResult.model ? ` · Model: ${testResult.model}` : ''}
              {` · Độ trễ: ${testResult.latencyMs} ms`}
            </p>
          </div>
        </div>
      )}
    </section>
  );
}
