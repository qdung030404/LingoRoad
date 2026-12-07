'use client';

import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  Loader2,
  RefreshCw,
  RotateCcw,
  Save,
  ShieldCheck,
} from 'lucide-react';
import { AdminShell } from '@/components/admin/AdminShell';
import {
  NOOP_ADMIN_TOAST,
  useAdminToast,
  type AdminToastApi,
} from '@/components/admin/AdminToast';
import { ConfirmDialog } from '@/components/admin/ConfirmDialog';
import {
  getAdminAiConfig,
  listAdminAiModels,
  resetAdminAiConfig,
  syncAdminAiConfig,
  testAdminAiConnection,
  updateAdminAiConfig,
} from '@/lib/admin-api';
import type {
  AdminAiConfigView,
  AiConnectionTestResult,
  AiModelsListResult,
  UpdateAdminAiConfigPayload,
} from '@/types/admin';
import { AiModelsSection, type AiModelsFormState } from './AiModelsSection';
import { AzureSpeechSection, type AzureSpeechFormState } from './AzureSpeechSection';
import {
  LlmProvidersSection,
  type LlmProvidersFormState,
} from './LlmProvidersSection';

type AiConfigFormState = LlmProvidersFormState &
  AiModelsFormState &
  AzureSpeechFormState;

const INITIAL_FORM_STATE: AiConfigFormState = {
  activeLlmProvider: 'auto',
  geminiApiKey: '',
  clearGeminiApiKey: false,
  openaiApiKey: '',
  clearOpenaiApiKey: false,
  openaiBaseUrl: '',
  azureOpenaiApiKey: '',
  clearAzureOpenaiApiKey: false,
  azureOpenaiEndpoint: '',
  azureOpenaiDeploymentName: '',
  llmModelVersion: '',
  speakingContentModel: '',
  azureSpeechApiKey: '',
  clearAzureSpeechApiKey: false,
  azureSpeechRegion: '',
};

function mapViewToForm(view: AdminAiConfigView): AiConfigFormState {
  return {
    activeLlmProvider: view.activeLlmProvider,
    geminiApiKey: '',
    clearGeminiApiKey: false,
    openaiApiKey: '',
    clearOpenaiApiKey: false,
    openaiBaseUrl: view.providers.openai.baseUrl,
    azureOpenaiApiKey: '',
    clearAzureOpenaiApiKey: false,
    azureOpenaiEndpoint: view.providers.azureOpenai.endpoint,
    azureOpenaiDeploymentName: view.providers.azureOpenai.deploymentName,
    llmModelVersion: view.models.llmModelVersion,
    speakingContentModel: view.models.speakingContentModel,
    azureSpeechApiKey: '',
    clearAzureSpeechApiKey: false,
    azureSpeechRegion: view.providers.azureSpeech.region,
  };
}

function formatVietnamTimestamp(iso: string | null): string {
  if (!iso) return 'Chưa có';
  const parsed = new Date(iso);
  if (Number.isNaN(parsed.getTime())) return 'Chưa có';
  return new Intl.DateTimeFormat('vi-VN', {
    timeZone: 'Asia/Ho_Chi_Minh',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false,
  }).format(parsed);
}

function buildPayload(form: AiConfigFormState): UpdateAdminAiConfigPayload {
  return {
    activeLlmProvider: form.activeLlmProvider,
    geminiApiKey: form.geminiApiKey.trim() || undefined,
    clearGeminiApiKey: form.clearGeminiApiKey || undefined,
    openaiApiKey: form.openaiApiKey.trim() || undefined,
    clearOpenaiApiKey: form.clearOpenaiApiKey || undefined,
    openaiBaseUrl: form.openaiBaseUrl.trim(),
    azureOpenaiApiKey: form.azureOpenaiApiKey.trim() || undefined,
    clearAzureOpenaiApiKey: form.clearAzureOpenaiApiKey || undefined,
    azureOpenaiEndpoint: form.azureOpenaiEndpoint.trim(),
    azureOpenaiDeploymentName: form.azureOpenaiDeploymentName.trim(),
    llmModelVersion: form.llmModelVersion.trim(),
    speakingContentModel: form.speakingContentModel.trim(),
    azureSpeechApiKey: form.azureSpeechApiKey.trim() || undefined,
    clearAzureSpeechApiKey: form.clearAzureSpeechApiKey || undefined,
    azureSpeechRegion: form.azureSpeechRegion.trim(),
  };
}

function AdminToastBridge({
  toastRef,
}: {
  toastRef: React.MutableRefObject<AdminToastApi>;
}): null {
  const toast = useAdminToast();
  useEffect(() => {
    toastRef.current = toast;
  }, [toast, toastRef]);
  return null;
}

export default function AdminAiConfigPage(): React.ReactElement {
  const toastRef = useRef<AdminToastApi>(NOOP_ADMIN_TOAST);
  const [authReady, setAuthReady] = useState(false);
  const [view, setView] = useState<AdminAiConfigView | null>(null);
  const [form, setForm] = useState<AiConfigFormState>(INITIAL_FORM_STATE);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [syncing, setSyncing] = useState(false);
  const [resetting, setResetting] = useState(false);
  const [confirmResetOpen, setConfirmResetOpen] = useState(false);
  const [testingLlm, setTestingLlm] = useState(false);
  const [loadingModels, setLoadingModels] = useState(false);
  const [testingSpeech, setTestingSpeech] = useState(false);
  const [llmTestResult, setLlmTestResult] =
    useState<AiConnectionTestResult | null>(null);
  const [modelsListResult, setModelsListResult] =
    useState<AiModelsListResult | null>(null);
  const [speechTestResult, setSpeechTestResult] =
    useState<AiConnectionTestResult | null>(null);
  const [error, setError] = useState<string | null>(null);

  const loadConfig = useCallback(async (): Promise<void> => {
    setLoading(true);
    setError(null);
    try {
      const res = await getAdminAiConfig();
      setView(res);
      setForm(mapViewToForm(res));
    } catch (err) {
      setError(
        err instanceof Error ? err.message : 'Không thể tải cấu hình AI.',
      );
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    if (!authReady) return;
    void loadConfig();
  }, [authReady, loadConfig]);

  const handleSave = async (e: React.FormEvent): Promise<void> => {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      const updated = await updateAdminAiConfig(buildPayload(form));
      setView(updated);
      setForm(mapViewToForm(updated));
      if (updated.sync.lastSyncStatus === 'SYNCED') {
        toastRef.current.success(
          'Đã lưu cấu hình AI và đồng bộ ngay sang ML Service.',
        );
      } else {
        toastRef.current.error(
          updated.sync.lastSyncError ||
            'Đã lưu vào DB nhưng ML Service chưa nhận đồng bộ. Hãy kiểm tra lại kết nối ML.',
        );
      }
    } catch (err) {
      const msg =
        err instanceof Error ? err.message : 'Lưu cấu hình AI thất bại.';
      setError(msg);
      toastRef.current.error(msg);
    } finally {
      setSaving(false);
    }
  };

  const handleSync = async (): Promise<void> => {
    setSyncing(true);
    setError(null);
    try {
      const updated = await syncAdminAiConfig();
      setView(updated);
      if (updated.sync.lastSyncStatus === 'FAILED') {
        toastRef.current.error(
          updated.sync.lastSyncError || 'Đồng bộ sang ML Service thất bại.',
        );
      } else {
        toastRef.current.success('Đã đồng bộ cấu hình AI sang ML Service.');
      }
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Đồng bộ thất bại.';
      setError(msg);
      toastRef.current.error(msg);
    } finally {
      setSyncing(false);
    }
  };

  const handleConfirmReset = async (): Promise<void> => {
    setResetting(true);
    setError(null);
    try {
      const resetView = await resetAdminAiConfig();
      setView(resetView);
      setForm(mapViewToForm(resetView));
      setLlmTestResult(null);
      setModelsListResult(null);
      setSpeechTestResult(null);
      setConfirmResetOpen(false);
      if (resetView.sync.lastSyncStatus === 'FAILED') {
        toastRef.current.error(
          resetView.sync.lastSyncError ||
            'Đã xóa cấu hình ghi đè trong DB nhưng đồng bộ khôi phục sang ML Service thất bại.',
        );
      } else {
        toastRef.current.success(
          'Đã xóa cấu hình ghi đè trong DB và khôi phục về biến môi trường (.env).',
        );
      }
    } catch (err) {
      const msg =
        err instanceof Error ? err.message : 'Khôi phục cấu hình thất bại.';
      setError(msg);
      toastRef.current.error(msg);
    } finally {
      setResetting(false);
    }
  };

  const handleTestConnection = async (
    target: 'llm' | 'azure_speech',
  ): Promise<void> => {
    if (target === 'llm') {
      setTestingLlm(true);
      setLlmTestResult(null);
    } else {
      setTestingSpeech(true);
      setSpeechTestResult(null);
    }

    try {
      const result = await testAdminAiConnection({
        target,
        ...buildPayload(form),
      });
      if (target === 'llm') {
        setLlmTestResult(result);
      } else {
        setSpeechTestResult(result);
      }
    } catch (err) {
      const fallbackResult: AiConnectionTestResult = {
        ok: false,
        target,
        provider: target === 'azure_speech' ? 'azure_speech' : 'unknown',
        model: null,
        latencyMs: 0,
        message:
          err instanceof Error ? err.message : 'Không thể kiểm tra kết nối.',
      };
      if (target === 'llm') {
        setLlmTestResult(fallbackResult);
      } else {
        setSpeechTestResult(fallbackResult);
      }
    } finally {
      if (target === 'llm') {
        setTestingLlm(false);
      } else {
        setTestingSpeech(false);
      }
    }
  };

  const handleFetchModels = async (): Promise<void> => {
    setLoadingModels(true);
    setModelsListResult(null);
    try {
      const result = await listAdminAiModels(buildPayload(form));
      setModelsListResult(result);
    } catch (err) {
      setModelsListResult({
        ok: false,
        provider: 'unknown',
        models: [],
        message:
          err instanceof Error
            ? err.message
            : 'Không thể tải danh sách model.',
      });
    } finally {
      setLoadingModels(false);
    }
  };

  return (
    <AdminShell
      title="Cấu hình AI & API Keys"
      subtitle="Quản lý tập trung các khóa API (Gemini, OpenAI, Azure OpenAI, Azure Speech), chọn Provider đang chạy và đồng bộ tức thời sang ML Service."
      onAuthenticated={() => setAuthReady(true)}
      actions={
        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            disabled={loading || syncing || saving || resetting}
            onClick={() => void handleSync()}
            className="inline-flex items-center gap-1.5 rounded-xl border border-slateDark-200 bg-white px-3.5 py-2.5 text-xs font-semibold text-slateDark-800 shadow-sm transition-colors hover:bg-slateDark-50 disabled:opacity-50"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${syncing ? 'animate-spin' : ''}`} />
            <span>{syncing ? 'Đang đồng bộ...' : 'Đồng bộ lại ML'}</span>
          </button>

          {view?.hasDatabaseOverride && (
            <button
              type="button"
              disabled={loading || saving || resetting}
              onClick={() => setConfirmResetOpen(true)}
              className="inline-flex items-center gap-1.5 rounded-xl border border-red-200 bg-red-50 px-3.5 py-2.5 text-xs font-semibold text-red-700 transition-colors hover:bg-red-100 disabled:opacity-50"
            >
              <RotateCcw className="h-3.5 w-3.5" />
              <span>Khôi phục cấu hình gốc</span>
            </button>
          )}
        </div>
      }
    >
      {() => (
        <div className="space-y-6">
          <AdminToastBridge toastRef={toastRef} />

          {error && (
            <div className="rounded-2xl border border-red-200 bg-red-50 px-5 py-3.5 text-sm font-medium text-red-700">
              {error}
            </div>
          )}

          {loading && !view ? (
            <div className="rounded-2xl border border-slateDark-100 bg-white px-6 py-16 text-center shadow-sm">
              <div className="mx-auto mb-3 h-8 w-8 animate-spin rounded-full border-2 border-brand-500 border-t-transparent" />
              <p className="text-sm font-medium text-slateDark-700">
                Đang tải cấu hình AI và trạng thái ML Service...
              </p>
            </div>
          ) : view ? (
            <form onSubmit={(e) => void handleSave(e)} className="space-y-6">
              {/* Top status bar */}
              <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-slateDark-100 bg-white px-5 py-3.5 shadow-sm">
                <div className="flex flex-wrap items-center gap-2.5 text-xs">
                  <span
                    className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 font-semibold ${view.sync.mlReachable
                      ? 'border-emerald-200 bg-emerald-50 text-emerald-700'
                      : 'border-red-200 bg-red-50 text-red-700'
                      }`}
                  >
                    {view.sync.mlReachable ? (
                      <CheckCircle2 className="h-3.5 w-3.5" />
                    ) : (
                      <AlertTriangle className="h-3.5 w-3.5" />
                    )}
                    <span>
                      {view.sync.mlReachable
                        ? 'ML Service đang kết nối'
                        : 'ML Service không phản hồi'}
                    </span>
                  </span>

                  <span className="inline-flex items-center gap-1 rounded-full border border-slateDark-200 bg-slateDark-25 px-2.5 py-1 font-medium text-slateDark-700">
                    <ShieldCheck className="h-3.5 w-3.5 text-brand-600" />
                    <span>
                      Mã hóa AES-256-GCM (
                      {view.encryptionKeyMode === 'dedicated'
                        ? 'AI_CONFIG_ENCRYPTION_KEY'
                        : 'fallback JWT_SECRET'}
                      )
                    </span>
                  </span>
                </div>

                <div className="text-right text-xs text-slateDark-600">
                  <span>Đồng bộ gần nhất: </span>
                  <span className="font-semibold text-slateDark-800">
                    {formatVietnamTimestamp(view.sync.lastSyncedAt)}
                  </span>
                  {view.updatedBy && (
                    <span className="ml-2 text-slateDark-500">
                      ({view.updatedBy.email})
                    </span>
                  )}
                </div>
              </div>

              {view.sync.lastSyncStatus === 'FAILED' && view.sync.lastSyncError && (
                <div className="rounded-2xl border border-amber-200 bg-amber-50 px-5 py-3 text-xs font-medium text-amber-900">
                  Lỗi đồng bộ ML gần nhất: {view.sync.lastSyncError}
                </div>
              )}

              <LlmProvidersSection
                serverView={view}
                form={form}
                onChange={(k, v) => setForm((prev) => ({ ...prev, [k]: v }))}
              />

              <AiModelsSection
                form={form}
                busy={saving || resetting}
                testingLlm={testingLlm}
                loadingModels={loadingModels}
                testResult={llmTestResult}
                modelsResult={modelsListResult}
                onChange={(k, v) => setForm((prev) => ({ ...prev, [k]: v }))}
                onTestLlm={() => void handleTestConnection('llm')}
                onFetchModels={() => void handleFetchModels()}
              />

              <AzureSpeechSection
                serverView={view}
                form={form}
                busy={saving || resetting}
                testingSpeech={testingSpeech}
                testResult={speechTestResult}
                onChange={(k, v) => setForm((prev) => ({ ...prev, [k]: v }))}
                onTestSpeech={() => void handleTestConnection('azure_speech')}
              />

              <div className="flex flex-wrap items-center justify-end gap-3 rounded-2xl border border-slateDark-100 bg-white px-6 py-4 shadow-sm">
                <p className="mr-auto text-xs text-slateDark-600">
                  Các ô API Key để trống sẽ tự động giữ nguyên khóa đang lưu.
                </p>
                <button
                  type="submit"
                  disabled={saving || resetting}
                  className="btn-primary inline-flex items-center gap-2 rounded-xl px-5 py-2.5 text-xs font-semibold !text-white shadow-sm hover:!text-white active:!text-white disabled:opacity-50"
                >
                  {saving ? (
                    <Loader2 className="h-4 w-4 animate-spin" />
                  ) : (
                    <Save className="h-4 w-4" />
                  )}
                  <span>
                    {saving
                      ? 'Đang lưu & đồng bộ...'
                      : 'Lưu cấu hình & Đồng bộ ML'}
                  </span>
                </button>
              </div>
            </form>
          ) : null}

          <ConfirmDialog
            open={confirmResetOpen}
            title="Khôi phục cấu hình AI?"
            description="Toàn bộ API Key và cấu hình model ghi đè trong cơ sở dữ liệu sẽ bị xóa. ML Service sẽ quay lại sử dụng các biến môi trường mặc định"
            confirmLabel="Khôi phục về cấu hình gốc"
            tone="danger"
            busy={resetting}
            onConfirm={() => void handleConfirmReset()}
            onCancel={() => setConfirmResetOpen(false)}
          />
        </div>
      )}
    </AdminShell>
  );
}
