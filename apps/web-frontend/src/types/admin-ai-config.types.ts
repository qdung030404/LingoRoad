export type ActiveLlmProvider = 'auto' | 'gemini' | 'openai' | 'azure_openai';
export type AiConfigSource = 'database' | 'env' | 'none';
export type AiTestTarget = 'llm' | 'azure_speech';

export interface SecretStatusView {
  configuredInDb: boolean;
  configuredInEnv: boolean;
  effectiveSource: AiConfigSource;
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

export interface UpdateAdminAiConfigPayload {
  activeLlmProvider?: ActiveLlmProvider;
  geminiApiKey?: string;
  clearGeminiApiKey?: boolean;
  geminiBaseUrl?: string;
  openaiApiKey?: string;
  clearOpenaiApiKey?: boolean;
  openaiBaseUrl?: string;
  azureOpenaiApiKey?: string;
  clearAzureOpenaiApiKey?: boolean;
  azureOpenaiEndpoint?: string;
  azureOpenaiDeploymentName?: string;
  azureOpenaiApiVersion?: string;
  llmModelVersion?: string;
  speakingContentModel?: string;
  embeddingModel?: string;
  embeddingBaseUrl?: string;
  azureSpeechApiKey?: string;
  clearAzureSpeechApiKey?: boolean;
  azureSpeechRegion?: string;
}

export interface TestAiConnectionPayload extends UpdateAdminAiConfigPayload {
  target: AiTestTarget;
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
