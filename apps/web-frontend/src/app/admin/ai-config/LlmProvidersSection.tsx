'use client';

import React from 'react';
import { CheckCircle2, KeyRound, Sparkles } from 'lucide-react';
import type { ActiveLlmProvider, AdminAiConfigView } from '@/types/admin';
import {
  SecretClearButton,
  SecretKeyInput,
  SecretStatusBadge,
} from './SecretKeyInput';

export interface LlmProvidersFormState {
  activeLlmProvider: ActiveLlmProvider;
  geminiApiKey: string;
  clearGeminiApiKey: boolean;
  openaiApiKey: string;
  clearOpenaiApiKey: boolean;
  openaiBaseUrl: string;
  azureOpenaiApiKey: string;
  clearAzureOpenaiApiKey: boolean;
  azureOpenaiEndpoint: string;
  azureOpenaiDeploymentName: string;
}

interface LlmProvidersSectionProps {
  serverView: AdminAiConfigView;
  form: LlmProvidersFormState;
  onChange: <K extends keyof LlmProvidersFormState>(
    key: K,
    value: LlmProvidersFormState[K],
  ) => void;
}

const PROVIDER_OPTIONS: ReadonlyArray<{
  value: ActiveLlmProvider;
  label: string;
  hint: string;
}> = [
    {
      value: 'auto',
      label: 'Tự động (Auto)',
      hint: 'Ưu tiên Azure OpenAI → OpenAI → Gemini',
    },
    {
      value: 'gemini',
      label: 'Google Gemini',
      hint: 'Dùng GEMINI_API_KEY',
    },
    {
      value: 'openai',
      label: 'OpenAI / Proxy',
      hint: 'Dùng OPENAI_API_KEY',
    },
    {
      value: 'azure_openai',
      label: 'Azure OpenAI',
      hint: 'Dùng AZURE_OPENAI_API_KEY',
    },
  ];

export function LlmProvidersSection({
  serverView,
  form,
  onChange,
}: LlmProvidersSectionProps): React.ReactElement {
  return (
    <section className="rounded-2xl border border-slateDark-100 bg-white p-6 shadow-sm">
      <div className="mb-5 flex flex-wrap items-start justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-brand-50 text-brand-700">
            <KeyRound className="h-4 w-4" />
          </div>
          <div>
            <h2 className="text-base font-bold text-slateDark-900">
              Nhà cung cấp LLM & API Keys
            </h2>
            <p className="text-xs text-slateDark-600">
              Lưu sẵn nhiều bộ khóa và chuyển đổi Provider đang hoạt động chỉ bằng 1 click.
            </p>
          </div>
        </div>
      </div>

      {/* Active Provider Selector */}
      <div className="mb-6 rounded-xl border border-slateDark-100 bg-slateDark-25 p-4">
        <div className="mb-2.5 flex items-center gap-1.5 text-xs font-bold text-slateDark-800">
          <Sparkles className="h-3.5 w-3.5 text-brand-600" />
          <span>LLM Provider đang kích hoạt (ACTIVE_LLM_PROVIDER)</span>
        </div>
        <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2 lg:grid-cols-4">
          {PROVIDER_OPTIONS.map((opt) => {
            const selected = form.activeLlmProvider === opt.value;
            return (
              <button
                key={opt.value}
                type="button"
                onClick={() => onChange('activeLlmProvider', opt.value)}
                className={`flex flex-col items-start rounded-xl border p-3 text-left transition-all ${selected
                    ? 'border-brand-500 bg-brand-50/70 ring-2 ring-brand-500/20'
                    : 'border-slateDark-200 bg-white hover:border-brand-300'
                  }`}
              >
                <div className="flex w-full items-center justify-between gap-2">
                  <span className="text-xs font-bold text-slateDark-900">
                    {opt.label}
                  </span>
                  {selected && (
                    <CheckCircle2 className="h-4 w-4 shrink-0 text-brand-600" />
                  )}
                </div>
                <span className="mt-1 text-[11px] text-slateDark-600">
                  {opt.hint}
                </span>
              </button>
            );
          })}
        </div>
      </div>

      {/* 3 Provider Cards */}
      <div className="grid grid-cols-1 gap-4 lg:grid-cols-3">
        {/* Gemini */}
        <div
          className={`flex flex-col justify-between rounded-xl border p-4 transition-colors ${
            form.activeLlmProvider === 'gemini'
              ? 'border-brand-400 bg-brand-25/40'
              : 'border-slateDark-200 bg-slateDark-25/50'
          }`}
        >
          <div>
            <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
              <h3 className="text-sm font-bold text-slateDark-900">
                Google Gemini
              </h3>
              <SecretStatusBadge
                status={serverView.providers.gemini.apiKey}
                clearRequested={form.clearGeminiApiKey}
              />
            </div>
            <div className="space-y-3">
              <SecretKeyInput
                id="gemini-api-key"
                label="GEMINI_API_KEY"
                status={serverView.providers.gemini.apiKey}
                value={form.geminiApiKey}
                clearRequested={form.clearGeminiApiKey}
                onChange={(val) => onChange('geminiApiKey', val)}
              />
            </div>
          </div>

          {serverView.providers.gemini.apiKey.configuredInDb && (
            <div className="mt-4 flex justify-end">
              <SecretClearButton
                configuredInDb={serverView.providers.gemini.apiKey.configuredInDb}
                clearRequested={form.clearGeminiApiKey}
                onToggle={() => {
                  const next = !form.clearGeminiApiKey;
                  onChange('clearGeminiApiKey', next);
                  if (next) onChange('geminiApiKey', '');
                }}
              />
            </div>
          )}
        </div>

        {/* OpenAI / Proxy */}
        <div
          className={`flex flex-col justify-between rounded-xl border p-4 transition-colors ${
            form.activeLlmProvider === 'openai'
              ? 'border-brand-400 bg-brand-25/40'
              : 'border-slateDark-200 bg-slateDark-25/50'
          }`}
        >
          <div>
            <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
              <h3 className="text-sm font-bold text-slateDark-900">
                OpenAI / Proxy
              </h3>
              <SecretStatusBadge
                status={serverView.providers.openai.apiKey}
                clearRequested={form.clearOpenaiApiKey}
              />
            </div>
            <div className="space-y-3">
              <SecretKeyInput
                id="openai-api-key"
                label="OPENAI_API_KEY"
                status={serverView.providers.openai.apiKey}
                value={form.openaiApiKey}
                clearRequested={form.clearOpenaiApiKey}
                onChange={(val) => onChange('openaiApiKey', val)}
              />
              <div className="space-y-1.5">
                <label
                  htmlFor="openai-base-url"
                  className="text-xs font-semibold text-slateDark-800"
                >
                  OPENAI_BASE_URL
                </label>
                <input
                  id="openai-base-url"
                  type="url"
                  value={form.openaiBaseUrl}
                  onChange={(e) => onChange('openaiBaseUrl', e.target.value)}
                  placeholder="https://api.openai.com/v1"
                  className="w-full rounded-xl border border-slateDark-200 bg-white px-3 py-2 font-mono text-xs text-slateDark-900 placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20"
                />
              </div>
            </div>
          </div>

          {serverView.providers.openai.apiKey.configuredInDb && (
            <div className="mt-4 flex justify-end">
              <SecretClearButton
                configuredInDb={serverView.providers.openai.apiKey.configuredInDb}
                clearRequested={form.clearOpenaiApiKey}
                onToggle={() => {
                  const next = !form.clearOpenaiApiKey;
                  onChange('clearOpenaiApiKey', next);
                  if (next) onChange('openaiApiKey', '');
                }}
              />
            </div>
          )}
        </div>

        {/* Azure OpenAI */}
        <div
          className={`flex flex-col justify-between rounded-xl border p-4 transition-colors ${
            form.activeLlmProvider === 'azure_openai'
              ? 'border-brand-400 bg-brand-25/40'
              : 'border-slateDark-200 bg-slateDark-25/50'
          }`}
        >
          <div>
            <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
              <h3 className="text-sm font-bold text-slateDark-900">
                Microsoft Azure OpenAI
              </h3>
              <SecretStatusBadge
                status={serverView.providers.azureOpenai.apiKey}
                clearRequested={form.clearAzureOpenaiApiKey}
              />
            </div>
            <div className="space-y-3">
              <SecretKeyInput
                id="azure-openai-api-key"
                label="AZURE_OPENAI_API_KEY"
                status={serverView.providers.azureOpenai.apiKey}
                value={form.azureOpenaiApiKey}
                clearRequested={form.clearAzureOpenaiApiKey}
                onChange={(val) => onChange('azureOpenaiApiKey', val)}
              />
              <div className="space-y-1.5">
                <label
                  htmlFor="azure-openai-endpoint"
                  className="text-xs font-semibold text-slateDark-800"
                >
                  AZURE_OPENAI_ENDPOINT
                </label>
                <input
                  id="azure-openai-endpoint"
                  type="url"
                  value={form.azureOpenaiEndpoint}
                  onChange={(e) => onChange('azureOpenaiEndpoint', e.target.value)}
                  placeholder="Nhập endpoint"
                  className="w-full rounded-xl border border-slateDark-200 bg-white px-3 py-2 font-mono text-xs text-slateDark-900 placeholder:font-sans placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20"
                />
              </div>
              <div className="space-y-1.5">
                <label
                  htmlFor="azure-openai-deployment"
                  className="text-xs font-semibold text-slateDark-800"
                >
                  DEPLOYMENT_NAME
                </label>
                <input
                  id="azure-openai-deployment"
                  type="text"
                  value={form.azureOpenaiDeploymentName}
                  onChange={(e) =>
                    onChange('azureOpenaiDeploymentName', e.target.value)
                  }
                  placeholder="Nhập tên deployment"
                  className="w-full rounded-xl border border-slateDark-200 bg-white px-3 py-2 font-mono text-xs text-slateDark-900 placeholder:font-sans placeholder:text-slateDark-400 focus:border-brand-500 focus:outline-none focus:ring-2 focus:ring-brand-500/20"
                />
              </div>
            </div>
          </div>

          {serverView.providers.azureOpenai.apiKey.configuredInDb && (
            <div className="mt-4 flex justify-end">
              <SecretClearButton
                configuredInDb={
                  serverView.providers.azureOpenai.apiKey.configuredInDb
                }
                clearRequested={form.clearAzureOpenaiApiKey}
                onToggle={() => {
                  const next = !form.clearAzureOpenaiApiKey;
                  onChange('clearAzureOpenaiApiKey', next);
                  if (next) onChange('azureOpenaiApiKey', '');
                }}
              />
            </div>
          )}
        </div>
      </div>
    </section>
  );
}
