'use client';

import React from 'react';
import { Activity, Loader2, Mic, ShieldAlert, ShieldCheck } from 'lucide-react';
import type { AdminAiConfigView, AiConnectionTestResult } from '@/types/admin';
import {
  SecretClearButton,
  SecretKeyInput,
  SecretStatusBadge,
} from './SecretKeyInput';

export interface AzureSpeechFormState {
  azureSpeechApiKey: string;
  clearAzureSpeechApiKey: boolean;
  azureSpeechRegion: string;
}

interface AzureSpeechSectionProps {
  serverView: AdminAiConfigView;
  form: AzureSpeechFormState;
  busy?: boolean;
  testingSpeech: boolean;
  testResult: AiConnectionTestResult | null;
  onChange: <K extends keyof AzureSpeechFormState>(
    key: K,
    value: AzureSpeechFormState[K],
  ) => void;
  onTestSpeech: () => void;
}

const COMMON_REGIONS = ['southeastasia', 'eastus', 'westus2', 'japaneast'] as const;

export function AzureSpeechSection({
  serverView,
  form,
  busy = false,
  testingSpeech,
  testResult,
  onChange,
  onTestSpeech,
}: AzureSpeechSectionProps): React.ReactElement {
  return (
    <section className="rounded-2xl border border-slateDark-100 bg-white p-6 shadow-sm">
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-brand-50 text-brand-700">
            <Mic className="h-4 w-4" />
          </div>
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <h2 className="text-base font-bold text-slateDark-900">
                Azure Speech Service (Chấm điểm phát âm)
              </h2>
              <SecretStatusBadge
                status={serverView.providers.azureSpeech.apiKey}
                clearRequested={form.clearAzureSpeechApiKey}
              />
            </div>
            <p className="text-xs text-slateDark-600">
              Dùng cho đánh giá Read Aloud, Tongue Twister và Topic Speaking (<code className="font-mono">speech_azure</code>, <code className="font-mono">speech_topic</code>).
            </p>
          </div>
        </div>

        <button
          type="button"
          disabled={busy || testingSpeech}
          onClick={onTestSpeech}
          className="inline-flex items-center gap-2 rounded-xl border border-brand-300 bg-brand-50 px-3.5 py-2 text-xs font-semibold text-brand-800 transition-colors hover:bg-brand-100 disabled:opacity-50"
        >
          {testingSpeech ? (
            <Loader2 className="h-3.5 w-3.5 animate-spin" />
          ) : (
            <Activity className="h-3.5 w-3.5" />
          )}
          <span>
            {testingSpeech ? 'Đang kiểm tra...' : 'Kiểm tra kết nối Azure Speech'}
          </span>
        </button>
      </div>

      <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
        <SecretKeyInput
          id="azure-speech-key"
          label="AZURE_SPEECH_KEY"
          status={serverView.providers.azureSpeech.apiKey}
          value={form.azureSpeechApiKey}
          clearRequested={form.clearAzureSpeechApiKey}
          onChange={(val) => onChange('azureSpeechApiKey', val)}
        />

        <div className="space-y-1.5">
          <label
            htmlFor="azure-speech-region"
            className="text-xs font-semibold text-slateDark-800"
          >
            AZURE_SPEECH_REGION
          </label>
          <input
            id="azure-speech-region"
            type="text"
            value={form.azureSpeechRegion}
            onChange={(e) => onChange('azureSpeechRegion', e.target.value)}
            placeholder="southeastasia"
            className="w-full rounded-xl border border-slateDark-200 bg-white px-3.5 py-2.5 font-mono text-xs text-slateDark-900 placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20"
          />
          <div className="flex flex-wrap items-center gap-1.5 pt-1">
            <span className="text-[11px] text-slateDark-500">Phổ biến:</span>
            {COMMON_REGIONS.map((region) => (
              <button
                key={region}
                type="button"
                onClick={() => onChange('azureSpeechRegion', region)}
                className="rounded-lg border border-slateDark-200 bg-slateDark-25 px-2 py-0.5 font-mono text-[11px] text-slateDark-700 hover:border-brand-300 hover:bg-brand-50 hover:text-brand-800"
              >
                {region}
              </button>
            ))}
          </div>
        </div>
      </div>

      {serverView.providers.azureSpeech.apiKey.configuredInDb && (
        <div className="mt-4 flex justify-end">
          <SecretClearButton
            configuredInDb={serverView.providers.azureSpeech.apiKey.configuredInDb}
            clearRequested={form.clearAzureSpeechApiKey}
            onToggle={() => {
              const next = !form.clearAzureSpeechApiKey;
              onChange('clearAzureSpeechApiKey', next);
              if (next) onChange('azureSpeechApiKey', '');
            }}
          />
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
              Region: {testResult.model ?? '—'} · Độ trễ: {testResult.latencyMs} ms
            </p>
          </div>
        </div>
      )}
    </section>
  );
}
