import { AiRuntimeConfig } from '@prisma/client';
import {
  ACTIVE_LLM_PROVIDERS,
  ActiveLlmProvider,
  AiTestTarget,
} from '../dto/admin-ai-config.dto';

export type ConfigSource = 'database' | 'env' | 'none';

export interface SecretStatusView {
  configuredInDb: boolean;
  configuredInEnv: boolean;
  effectiveSource: ConfigSource;
  maskedLast4: string | null;
}

export interface AdminAiConfigView {
  hasDatabaseOverride: boolean;
  encryptionKeyMode: 'dedicated' | 'fallback_jwt';
  activeLlmProvider: ActiveLlmProvider;
  providers: {
    gemini: {
      apiKey: SecretStatusView;
      baseUrl: string;
      envBaseUrl: string | null;
    };
    openai: {
      apiKey: SecretStatusView;
      baseUrl: string;
      envBaseUrl: string | null;
    };
    azureOpenai: {
      apiKey: SecretStatusView;
      endpoint: string;
      envEndpoint: string | null;
      deploymentName: string;
      envDeploymentName: string | null;
      apiVersion: string;
      envApiVersion: string | null;
    };
    azureSpeech: {
      apiKey: SecretStatusView;
      region: string;
      envRegion: string | null;
    };
  };
  models: {
    llmModelVersion: string;
    envLlmModelVersion: string | null;
    speakingContentModel: string;
    envSpeakingContentModel: string | null;
    embeddingModel: string;
    envEmbeddingModel: string | null;
    embeddingBaseUrl: string;
    envEmbeddingBaseUrl: string | null;
  };
  sync: {
    mlReachable: boolean;
    hasMlDatabaseOverrides: boolean;
    lastSyncedAt: string | null;
    lastSyncStatus: string | null;
    lastSyncError: string | null;
  };
  updatedAt: string | null;
  updatedBy: { id: string; email: string; name: string } | null;
}

export interface AiConnectionTestResult {
  ok: boolean;
  target: AiTestTarget;
  provider: string;
  model: string | null;
  latencyMs: number;
  message: string;
}

export interface AiModelsListResult {
  ok: boolean;
  provider: string;
  models: string[];
  message: string;
}

export interface MlKeyStatusEntry {
  configured?: boolean;
  envConfigured?: boolean;
  activeSource?: ConfigSource;
  value?: string | null;
  envValue?: string | null;
}

export type AiConfigRowWithAuthor = AiRuntimeConfig & {
  updatedBy: { id: string; email: string; name: string } | null;
};

export function normalizeProvider(
  raw: string | null | undefined,
): ActiveLlmProvider {
  const val = (raw ?? 'auto').trim().toLowerCase();
  if ((ACTIVE_LLM_PROVIDERS as readonly string[]).includes(val)) {
    return val as ActiveLlmProvider;
  }
  return 'auto';
}

export function cleanOptionalString(
  raw: string | undefined,
): string | null | undefined {
  if (raw === undefined) return undefined;
  const trimmed = raw.trim();
  return trimmed.length > 0 ? trimmed : null;
}

export function readMlKeyEntry(
  mlStatus: Record<string, unknown> | null,
  key: string,
): MlKeyStatusEntry {
  if (!mlStatus || typeof mlStatus.keys !== 'object' || !mlStatus.keys) {
    return {};
  }
  const entry = (mlStatus.keys as Record<string, unknown>)[key];
  if (!entry || typeof entry !== 'object' || Array.isArray(entry)) {
    return {};
  }
  return entry as MlKeyStatusEntry;
}
