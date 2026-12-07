import { Injectable, Logger } from '@nestjs/common';
import { AiRuntimeConfig } from '@prisma/client';
import { MlClientService } from '../../ml/ml-client.service';
import { PrismaService } from '../../prisma/prisma.service';
import {
  TestAiConnectionDto,
  UpdateAdminAiConfigDto,
} from '../dto/admin-ai-config.dto';
import { AiSecretCipherService } from './ai-secret-cipher.service';
import {
  AdminAiConfigView,
  AiConfigRowWithAuthor,
  AiConnectionTestResult,
  AiModelsListResult,
  cleanOptionalString,
  ConfigSource,
  MlKeyStatusEntry,
  normalizeProvider,
  readMlKeyEntry,
  SecretStatusView,
} from './admin-ai-config.types';

export type {
  AdminAiConfigView,
  AiConnectionTestResult,
  AiModelsListResult,
  ConfigSource,
  SecretStatusView,
} from './admin-ai-config.types';

const CONFIG_ROW_ID = 'default';

@Injectable()
export class AdminAiConfigService {
  private readonly logger = new Logger(AdminAiConfigService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly cipher: AiSecretCipherService,
    private readonly mlClient: MlClientService,
  ) {}

  private buildSecretStatus(
    encValue: string | null | undefined,
    last4: string | null | undefined,
    mlEntry: MlKeyStatusEntry,
  ): SecretStatusView {
    const configuredInDb = Boolean(encValue);
    const configuredInEnv = Boolean(mlEntry.envConfigured);
    const effectiveSource: ConfigSource = configuredInDb
      ? 'database'
      : configuredInEnv
        ? 'env'
        : 'none';
    return {
      configuredInDb,
      configuredInEnv,
      effectiveSource,
      maskedLast4: configuredInDb ? this.cipher.maskLast4(last4) : null,
    };
  }

  private resolveSecretUpdate(
    incomingPlaintext: string | undefined,
    clearFlag: boolean | undefined,
    existingEnc: string | null | undefined,
    existingLast4: string | null | undefined,
  ): { enc: string | null; last4: string | null } {
    if (clearFlag) {
      return { enc: null, last4: null };
    }
    const trimmed = incomingPlaintext?.trim();
    if (trimmed) {
      const { encrypted, last4 } = this.cipher.encrypt(trimmed);
      return { enc: encrypted, last4 };
    }
    return {
      enc: existingEnc ?? null,
      last4: existingLast4 ?? null,
    };
  }

  private safeDecrypt(enc: string | null | undefined): string | null {
    if (!enc) return null;
    try {
      return this.cipher.decrypt(enc);
    } catch (error) {
      this.logger.warn(
        `Failed to decrypt stored AI secret: ${error instanceof Error ? error.message : 'unknown'}`,
      );
      return null;
    }
  }

  private buildOverridesFromRow(
    row: AiRuntimeConfig | null,
  ): Record<string, string | null> {
    if (!row) {
      return {};
    }
    return {
      ACTIVE_LLM_PROVIDER: row.activeLlmProvider || 'auto',
      GEMINI_API_KEY: this.safeDecrypt(row.geminiApiKeyEnc),
      GEMINI_BASE_URL: row.geminiBaseUrl ?? null,
      OPENAI_API_KEY: this.safeDecrypt(row.openaiApiKeyEnc),
      OPENAI_BASE_URL: row.openaiBaseUrl ?? null,
      AZURE_OPENAI_API_KEY: this.safeDecrypt(row.azureOpenaiApiKeyEnc),
      AZURE_OPENAI_ENDPOINT: row.azureOpenaiEndpoint ?? null,
      AZURE_OPENAI_DEPLOYMENT_NAME: row.azureOpenaiDeploymentName ?? null,
      AZURE_OPENAI_API_VERSION: row.azureOpenaiApiVersion ?? null,
      LINGOROAD_LLM_MODEL_VERSION: row.llmModelVersion ?? null,
      SPEAKING_CONTENT_MODEL: row.speakingContentModel ?? null,
      EMBEDDING_MODEL: row.embeddingModel ?? null,
      EMBEDDING_BASE_URL: row.embeddingBaseUrl ?? null,
      AZURE_SPEECH_KEY: this.safeDecrypt(row.azureSpeechKeyEnc),
      AZURE_SPEECH_REGION: row.azureSpeechRegion ?? null,
    };
  }

  private buildView(
    row: AiConfigRowWithAuthor | null,
    mlStatus: Record<string, unknown> | null,
    syncOverride?: {
      status: 'SYNCED' | 'FAILED';
      error: string | null;
      syncedAt: Date;
    },
  ): AdminAiConfigView {
    const mlReachable = mlStatus !== null;
    const activeProviderEntry = readMlKeyEntry(mlStatus, 'ACTIVE_LLM_PROVIDER');
    const effectiveProvider = normalizeProvider(
      row?.activeLlmProvider ?? activeProviderEntry.value ?? 'auto',
    );

    const geminiUrlEntry = readMlKeyEntry(mlStatus, 'GEMINI_BASE_URL');
    const openaiUrlEntry = readMlKeyEntry(mlStatus, 'OPENAI_BASE_URL');
    const azureEndpointEntry = readMlKeyEntry(mlStatus, 'AZURE_OPENAI_ENDPOINT');
    const azureDeployEntry = readMlKeyEntry(
      mlStatus,
      'AZURE_OPENAI_DEPLOYMENT_NAME',
    );
    const azureVerEntry = readMlKeyEntry(mlStatus, 'AZURE_OPENAI_API_VERSION');
    const speechRegionEntry = readMlKeyEntry(mlStatus, 'AZURE_SPEECH_REGION');
    const llmModelEntry = readMlKeyEntry(mlStatus, 'LINGOROAD_LLM_MODEL_VERSION');
    const speakingModelEntry = readMlKeyEntry(mlStatus, 'SPEAKING_CONTENT_MODEL');
    const embedModelEntry = readMlKeyEntry(mlStatus, 'EMBEDDING_MODEL');
    const embedUrlEntry = readMlKeyEntry(mlStatus, 'EMBEDDING_BASE_URL');

    return {
      hasDatabaseOverride: Boolean(row),
      encryptionKeyMode: this.cipher.isUsingDedicatedKey()
        ? 'dedicated'
        : 'fallback_jwt',
      activeLlmProvider: effectiveProvider,
      providers: {
        gemini: {
          apiKey: this.buildSecretStatus(
            row?.geminiApiKeyEnc,
            row?.geminiApiKeyLast4,
            readMlKeyEntry(mlStatus, 'GEMINI_API_KEY'),
          ),
          baseUrl: row?.geminiBaseUrl ?? geminiUrlEntry.envValue ?? '',
          envBaseUrl: geminiUrlEntry.envValue ?? null,
        },
        openai: {
          apiKey: this.buildSecretStatus(
            row?.openaiApiKeyEnc,
            row?.openaiApiKeyLast4,
            readMlKeyEntry(mlStatus, 'OPENAI_API_KEY'),
          ),
          baseUrl: row?.openaiBaseUrl ?? openaiUrlEntry.envValue ?? '',
          envBaseUrl: openaiUrlEntry.envValue ?? null,
        },
        azureOpenai: {
          apiKey: this.buildSecretStatus(
            row?.azureOpenaiApiKeyEnc,
            row?.azureOpenaiApiKeyLast4,
            readMlKeyEntry(mlStatus, 'AZURE_OPENAI_API_KEY'),
          ),
          endpoint:
            row?.azureOpenaiEndpoint ?? azureEndpointEntry.envValue ?? '',
          envEndpoint: azureEndpointEntry.envValue ?? null,
          deploymentName:
            row?.azureOpenaiDeploymentName ?? azureDeployEntry.envValue ?? '',
          envDeploymentName: azureDeployEntry.envValue ?? null,
          apiVersion:
            row?.azureOpenaiApiVersion ?? azureVerEntry.envValue ?? '',
          envApiVersion: azureVerEntry.envValue ?? null,
        },
        azureSpeech: {
          apiKey: this.buildSecretStatus(
            row?.azureSpeechKeyEnc,
            row?.azureSpeechKeyLast4,
            readMlKeyEntry(mlStatus, 'AZURE_SPEECH_KEY'),
          ),
          region: row?.azureSpeechRegion ?? speechRegionEntry.envValue ?? '',
          envRegion: speechRegionEntry.envValue ?? null,
        },
      },
      models: {
        llmModelVersion:
          row?.llmModelVersion ?? llmModelEntry.envValue ?? '',
        envLlmModelVersion: llmModelEntry.envValue ?? null,
        speakingContentModel:
          row?.speakingContentModel ?? speakingModelEntry.envValue ?? '',
        envSpeakingContentModel: speakingModelEntry.envValue ?? null,
        embeddingModel: row?.embeddingModel ?? embedModelEntry.envValue ?? '',
        envEmbeddingModel: embedModelEntry.envValue ?? null,
        embeddingBaseUrl:
          row?.embeddingBaseUrl ?? embedUrlEntry.envValue ?? '',
        envEmbeddingBaseUrl: embedUrlEntry.envValue ?? null,
      },
      sync: {
        mlReachable,
        hasMlDatabaseOverrides: Boolean(mlStatus?.hasDatabaseOverrides),
        lastSyncedAt: syncOverride
          ? syncOverride.syncedAt.toISOString()
          : row?.lastSyncedAt
            ? row.lastSyncedAt.toISOString()
            : null,
        lastSyncStatus: syncOverride
          ? syncOverride.status
          : (row?.lastSyncStatus ?? null),
        lastSyncError: syncOverride
          ? syncOverride.error
          : (row?.lastSyncError ?? null),
      },
      updatedAt: row?.updatedAt ? row.updatedAt.toISOString() : null,
      updatedBy: row?.updatedBy ?? null,
    };
  }

  private async findConfigRow(): Promise<AiConfigRowWithAuthor | null> {
    return this.prisma.aiRuntimeConfig.findUnique({
      where: { id: CONFIG_ROW_ID },
      include: {
        updatedBy: {
          select: { id: true, email: true, name: true },
        },
      },
    });
  }

  async getConfig(): Promise<AdminAiConfigView> {
    const [row, mlStatus] = await Promise.all([
      this.findConfigRow(),
      this.mlClient.getAiConfigStatus(),
    ]);
    return this.buildView(row, mlStatus);
  }

  private async pushRowToMl(row: AiRuntimeConfig | null): Promise<{
    status: 'SYNCED' | 'FAILED';
    error: string | null;
    mlStatus: Record<string, unknown> | null;
  }> {
    try {
      const payload = row
        ? { reset: false, overrides: this.buildOverridesFromRow(row) }
        : { reset: true, overrides: {} };
      const response = await this.mlClient.reloadAiConfig(payload);
      const mlStatus =
        response &&
        typeof response.status === 'object' &&
        !Array.isArray(response.status)
          ? (response.status as Record<string, unknown>)
          : null;
      return { status: 'SYNCED', error: null, mlStatus };
    } catch (error) {
      const message =
        error instanceof Error
          ? error.message
          : 'Không thể đẩy cấu hình sang ML Service.';
      this.logger.warn(`ML AI config sync failed: ${message}`);
      return { status: 'FAILED', error: message.slice(0, 500), mlStatus: null };
    }
  }

  async updateConfig(
    dto: UpdateAdminAiConfigDto,
    actorId: string,
  ): Promise<AdminAiConfigView> {
    const existing = await this.prisma.aiRuntimeConfig.findUnique({
      where: { id: CONFIG_ROW_ID },
    });

    const geminiSecret = this.resolveSecretUpdate(
      dto.geminiApiKey,
      dto.clearGeminiApiKey,
      existing?.geminiApiKeyEnc,
      existing?.geminiApiKeyLast4,
    );
    const openaiSecret = this.resolveSecretUpdate(
      dto.openaiApiKey,
      dto.clearOpenaiApiKey,
      existing?.openaiApiKeyEnc,
      existing?.openaiApiKeyLast4,
    );
    const azureOpenaiSecret = this.resolveSecretUpdate(
      dto.azureOpenaiApiKey,
      dto.clearAzureOpenaiApiKey,
      existing?.azureOpenaiApiKeyEnc,
      existing?.azureOpenaiApiKeyLast4,
    );
    const azureSpeechSecret = this.resolveSecretUpdate(
      dto.azureSpeechApiKey,
      dto.clearAzureSpeechApiKey,
      existing?.azureSpeechKeyEnc,
      existing?.azureSpeechKeyLast4,
    );

    const pickString = (
      incoming: string | undefined,
      prev: string | null | undefined,
      transform?: (val: string) => string,
    ): string | null => {
      const cleaned = cleanOptionalString(incoming);
      if (cleaned === undefined) return prev ?? null;
      if (cleaned === null) return null;
      return transform ? transform(cleaned) : cleaned;
    };

    const data = {
      activeLlmProvider:
        dto.activeLlmProvider ?? existing?.activeLlmProvider ?? 'auto',
      geminiApiKeyEnc: geminiSecret.enc,
      geminiApiKeyLast4: geminiSecret.last4,
      geminiBaseUrl: pickString(dto.geminiBaseUrl, existing?.geminiBaseUrl),
      openaiApiKeyEnc: openaiSecret.enc,
      openaiApiKeyLast4: openaiSecret.last4,
      openaiBaseUrl: pickString(dto.openaiBaseUrl, existing?.openaiBaseUrl),
      azureOpenaiApiKeyEnc: azureOpenaiSecret.enc,
      azureOpenaiApiKeyLast4: azureOpenaiSecret.last4,
      azureOpenaiEndpoint: pickString(
        dto.azureOpenaiEndpoint,
        existing?.azureOpenaiEndpoint,
      ),
      azureOpenaiDeploymentName: pickString(
        dto.azureOpenaiDeploymentName,
        existing?.azureOpenaiDeploymentName,
      ),
      azureOpenaiApiVersion: pickString(
        dto.azureOpenaiApiVersion,
        existing?.azureOpenaiApiVersion,
      ),
      llmModelVersion: pickString(
        dto.llmModelVersion,
        existing?.llmModelVersion,
      ),
      speakingContentModel: pickString(
        dto.speakingContentModel,
        existing?.speakingContentModel,
      ),
      embeddingModel: pickString(dto.embeddingModel, existing?.embeddingModel),
      embeddingBaseUrl: pickString(
        dto.embeddingBaseUrl,
        existing?.embeddingBaseUrl,
      ),
      azureSpeechKeyEnc: azureSpeechSecret.enc,
      azureSpeechKeyLast4: azureSpeechSecret.last4,
      azureSpeechRegion: pickString(
        dto.azureSpeechRegion,
        existing?.azureSpeechRegion,
        (v) => v.toLowerCase(),
      ),
      updatedById: actorId,
    };

    const saved = await this.prisma.aiRuntimeConfig.upsert({
      where: { id: CONFIG_ROW_ID },
      create: { id: CONFIG_ROW_ID, ...data },
      update: data,
    });

    const syncResult = await this.pushRowToMl(saved);
    const syncedAt = new Date();
    const syncUpdate = await this.prisma.aiRuntimeConfig.updateMany({
      where: { id: CONFIG_ROW_ID, updatedAt: saved.updatedAt },
      data: {
        lastSyncedAt: syncedAt,
        lastSyncStatus: syncResult.status,
        lastSyncError: syncResult.error,
      },
    });

    const latestRow = await this.findConfigRow();
    const mlStatus =
      syncResult.mlStatus ?? (await this.mlClient.getAiConfigStatus());
    if (syncUpdate.count === 0) {
      return this.buildView(latestRow, mlStatus);
    }
    return this.buildView(latestRow, mlStatus, {
      status: syncResult.status,
      error: syncResult.error,
      syncedAt,
    });
  }

  async syncToMl(): Promise<AdminAiConfigView> {
    const existing = await this.findConfigRow();
    const syncResult = await this.pushRowToMl(existing);

    if (existing) {
      const updated = await this.prisma.aiRuntimeConfig.update({
        where: { id: CONFIG_ROW_ID },
        data: {
          lastSyncedAt: new Date(),
          lastSyncStatus: syncResult.status,
          lastSyncError: syncResult.error,
        },
        include: {
          updatedBy: { select: { id: true, email: true, name: true } },
        },
      });
      const mlStatus =
        syncResult.mlStatus ?? (await this.mlClient.getAiConfigStatus());
      return this.buildView(updated, mlStatus);
    }

    const mlStatus =
      syncResult.mlStatus ?? (await this.mlClient.getAiConfigStatus());
    return this.buildView(null, mlStatus, {
      status: syncResult.status,
      error: syncResult.error,
      syncedAt: new Date(),
    });
  }

  private async buildEffectiveOverridesWithDraft(
    dto: UpdateAdminAiConfigDto,
  ): Promise<Record<string, string | null>> {
    const existing = await this.prisma.aiRuntimeConfig.findUnique({
      where: { id: CONFIG_ROW_ID },
    });
    const overrides = this.buildOverridesFromRow(existing);

    const applyDraftSecret = (
      envKey: string,
      draftValue: string | undefined,
      clearFlag?: boolean,
    ): void => {
      if (clearFlag) {
        overrides[envKey] = null;
        return;
      }
      if (draftValue !== undefined) {
        const trimmed = draftValue.trim();
        if (trimmed.length > 0) {
          overrides[envKey] = trimmed;
        }
      }
    };

    const applyDraftSetting = (
      envKey: string,
      draftValue: string | undefined,
      transform?: (v: string) => string,
    ): void => {
      if (draftValue === undefined) return;
      const trimmed = draftValue.trim();
      overrides[envKey] =
        trimmed.length > 0 ? (transform ? transform(trimmed) : trimmed) : null;
    };

    if (dto.activeLlmProvider) {
      overrides.ACTIVE_LLM_PROVIDER = dto.activeLlmProvider;
    }
    applyDraftSecret('GEMINI_API_KEY', dto.geminiApiKey, dto.clearGeminiApiKey);
    applyDraftSetting('GEMINI_BASE_URL', dto.geminiBaseUrl);
    applyDraftSecret('OPENAI_API_KEY', dto.openaiApiKey, dto.clearOpenaiApiKey);
    applyDraftSetting('OPENAI_BASE_URL', dto.openaiBaseUrl);
    applyDraftSecret(
      'AZURE_OPENAI_API_KEY',
      dto.azureOpenaiApiKey,
      dto.clearAzureOpenaiApiKey,
    );
    applyDraftSetting('AZURE_OPENAI_ENDPOINT', dto.azureOpenaiEndpoint);
    applyDraftSetting(
      'AZURE_OPENAI_DEPLOYMENT_NAME',
      dto.azureOpenaiDeploymentName,
    );
    applyDraftSetting('AZURE_OPENAI_API_VERSION', dto.azureOpenaiApiVersion);
    applyDraftSetting('LINGOROAD_LLM_MODEL_VERSION', dto.llmModelVersion);
    applyDraftSetting('SPEAKING_CONTENT_MODEL', dto.speakingContentModel);
    applyDraftSetting('EMBEDDING_MODEL', dto.embeddingModel);
    applyDraftSetting('EMBEDDING_BASE_URL', dto.embeddingBaseUrl);
    applyDraftSecret(
      'AZURE_SPEECH_KEY',
      dto.azureSpeechApiKey,
      dto.clearAzureSpeechApiKey,
    );
    applyDraftSetting('AZURE_SPEECH_REGION', dto.azureSpeechRegion, (v) =>
      v.toLowerCase(),
    );

    return overrides;
  }

  async testConnection(
    dto: TestAiConnectionDto,
  ): Promise<AiConnectionTestResult> {
    const overrides = await this.buildEffectiveOverridesWithDraft(dto);

    try {
      return await this.mlClient.testAiConfig({
        target: dto.target,
        overrides,
      });
    } catch (error) {
      return {
        ok: false,
        target: dto.target,
        provider: dto.target === 'azure_speech' ? 'azure_speech' : 'unknown',
        model: null,
        latencyMs: 0,
        message: `Không thể kết nối tới ML Service để kiểm tra: ${error instanceof Error ? error.message : 'unknown error'}`,
      };
    }
  }

  async listAvailableModels(
    dto: UpdateAdminAiConfigDto,
  ): Promise<AiModelsListResult> {
    const overrides = await this.buildEffectiveOverridesWithDraft(dto);
    try {
      return await this.mlClient.listAiModels({ overrides });
    } catch (error) {
      return {
        ok: false,
        provider: 'unknown',
        models: [],
        message: `Không thể tải danh sách model từ ML Service: ${error instanceof Error ? error.message : 'unknown error'}`,
      };
    }
  }

  async resetToEnv(): Promise<AdminAiConfigView> {
    await this.prisma.aiRuntimeConfig.deleteMany({
      where: { id: CONFIG_ROW_ID },
    });
    const syncResult = await this.pushRowToMl(null);
    const mlStatus =
      syncResult.mlStatus ?? (await this.mlClient.getAiConfigStatus());
    return this.buildView(null, mlStatus, {
      status: syncResult.status,
      error: syncResult.error,
      syncedAt: new Date(),
    });
  }

  async getInternalRuntimeConfig(): Promise<{
    active: boolean;
    overrides: Record<string, string | null>;
  }> {
    const row = await this.prisma.aiRuntimeConfig.findUnique({
      where: { id: CONFIG_ROW_ID },
    });
    if (!row) {
      return { active: false, overrides: {} };
    }
    return {
      active: true,
      overrides: this.buildOverridesFromRow(row),
    };
  }
}
