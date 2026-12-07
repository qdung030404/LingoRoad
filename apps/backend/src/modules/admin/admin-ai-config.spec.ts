import { UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import { InternalAiConfigController } from './controllers/admin-ai-config.controller';
import { UpdateAdminAiConfigDto } from './dto/admin-ai-config.dto';
import { AdminAiConfigService } from './services/admin-ai-config.service';
import { AdminAuditService } from './services/admin-audit.service';
import { AiSecretCipherService } from './services/ai-secret-cipher.service';

describe('Admin AI Config Security & Service', () => {
  const buildConfigService = (overrides: Record<string, string> = {}) =>
    ({
      get: (key: string) =>
        overrides[key] ??
        ({
          NODE_ENV: 'test',
          AI_CONFIG_ENCRYPTION_KEY: 'unit-test-encryption-key-32-chars-min',
          ML_INTERNAL_TOKEN: 'internal-secret-token-for-unit-tests',
        }[key]),
    }) as unknown as ConfigService;

  it('AiSecretCipherService round-trips AES-256-GCM with unique IVs and detects tampering', () => {
    const cipher = new AiSecretCipherService(buildConfigService());
    expect(cipher.isUsingDedicatedKey()).toBe(true);

    const enc1 = cipher.encrypt('AIzaSyTestKey123456');
    const enc2 = cipher.encrypt('AIzaSyTestKey123456');
    expect(enc1.encrypted).not.toEqual(enc2.encrypted);
    expect(enc1.last4).toBe('3456');
    expect(cipher.decrypt(enc1.encrypted)).toBe('AIzaSyTestKey123456');
    expect(cipher.maskLast4(enc1.last4)).toBe('••••••••3456');

    const tampered = enc1.encrypted.slice(0, -2) + 'XX';
    expect(() => cipher.decrypt(tampered)).toThrow();
  });

  it('AdminAiConfigService preserves existing keys on blank input, clears on flag, and never leaks secrets', async () => {
    const cipher = new AiSecretCipherService(buildConfigService());
    let storedRow: Record<string, unknown> | null = null;

    const prismaMock = {
      aiRuntimeConfig: {
        findUnique: jest.fn(async () => storedRow),
        upsert: jest.fn(async ({ create, update }) => {
          storedRow = storedRow
            ? { ...storedRow, ...update, updatedAt: new Date() }
            : {
                ...create,
                createdAt: new Date(),
                updatedAt: new Date(),
                updatedBy: { id: 'admin-1', email: 'admin@lingoroad.vn', name: 'Admin' },
              };
          return storedRow;
        }),
        update: jest.fn(async ({ data }) => {
          storedRow = {
            ...(storedRow ?? {}),
            ...data,
            updatedAt: new Date(),
            updatedBy: { id: 'admin-1', email: 'admin@lingoroad.vn', name: 'Admin' },
          };
          return storedRow;
        }),
        updateMany: jest.fn(async ({ where, data }) => {
          if (
            !storedRow ||
            storedRow.id !== where?.id ||
            (where?.updatedAt &&
              (storedRow.updatedAt as Date)?.getTime?.() !==
                (where.updatedAt as Date)?.getTime?.())
          ) {
            return { count: 0 };
          }
          storedRow = {
            ...storedRow,
            ...data,
            updatedBy: { id: 'admin-1', email: 'admin@lingoroad.vn', name: 'Admin' },
          };
          return { count: 1 };
        }),
        deleteMany: jest.fn(async () => {
          storedRow = null;
          return { count: 1 };
        }),
      },
    };

    const reloadPayloads: Array<Record<string, unknown>> = [];
    const testPayloads: Array<Record<string, unknown>> = [];
    const mlClientMock = {
      getAiConfigStatus: jest.fn(async () => ({
        activeProvider: 'gemini',
        hasDatabaseOverrides: Boolean(storedRow),
        keys: {
          GEMINI_API_KEY: { configured: Boolean(storedRow), envConfigured: false },
          OPENAI_API_KEY: { configured: false, envConfigured: true },
          AZURE_OPENAI_API_KEY: { configured: false, envConfigured: false },
          AZURE_SPEECH_KEY: { configured: false, envConfigured: true },
        },
      })),
      reloadAiConfig: jest.fn(async (payload: Record<string, unknown>) => {
        reloadPayloads.push(payload);
        return { synced: true, status: { hasDatabaseOverrides: !payload.reset } };
      }),
      testAiConfig: jest.fn(async (payload: Record<string, unknown>) => {
        testPayloads.push(payload);
        return {
          ok: true,
          target: payload.target,
          provider: 'gemini',
          model: 'gemini-2.5-flash',
          latencyMs: 42,
          message: 'OK',
        };
      }),
      listAiModels: jest.fn(async () => ({
        ok: true,
        provider: 'gemini',
        models: ['gemini-2.5-flash', 'gemini-2.5-pro'],
        message: 'Đã tải 2 model từ gemini.',
      })),
    };

    const service = new AdminAiConfigService(
      prismaMock as never,
      cipher,
      mlClientMock as never,
    );

    // 1. Save initial Gemini key + model
    const createdView = await service.updateConfig(
      {
        activeLlmProvider: 'gemini',
        geminiApiKey: 'AIzaSySecretKey9876',
        speakingContentModel: 'gemini-2.5-flash',
      },
      'admin-1',
    );

    expect(createdView.providers.gemini.apiKey.configuredInDb).toBe(true);
    expect(createdView.providers.gemini.apiKey.maskedLast4).toBe('••••••••9876');
    expect(JSON.stringify(createdView)).not.toContain('AIzaSySecretKey9876');
    expect(reloadPayloads).toHaveLength(1);
    expect((reloadPayloads[0].overrides as Record<string, unknown>).GEMINI_API_KEY).toBe(
      'AIzaSySecretKey9876',
    );

    // 2. Update without sending geminiApiKey -> must preserve old encrypted key
    const preservedView = await service.updateConfig(
      {
        activeLlmProvider: 'gemini',
        llmModelVersion: 'gemini-2.5-pro',
      },
      'admin-1',
    );
    expect(preservedView.providers.gemini.apiKey.maskedLast4).toBe('••••••••9876');
    expect(
      (reloadPayloads[1].overrides as Record<string, unknown>).GEMINI_API_KEY,
    ).toBe('AIzaSySecretKey9876');

    // 3. Test connection with draft override (does not overwrite DB)
    await service.testConnection({
      target: 'llm',
      geminiApiKey: 'AIzaSyDraftKey1111',
    });
    expect(
      (testPayloads[0].overrides as Record<string, unknown>).GEMINI_API_KEY,
    ).toBe('AIzaSyDraftKey1111');

    // 3b. List available models using draft key
    const modelsResult = await service.listAvailableModels({
      geminiApiKey: 'AIzaSyDraftList1111',
    });
    expect(modelsResult.ok).toBe(true);
    expect(modelsResult.models).toEqual(['gemini-2.5-flash', 'gemini-2.5-pro']);

    // 4. Clear Gemini key explicitly
    const clearedView = await service.updateConfig(
      { clearGeminiApiKey: true },
      'admin-1',
    );
    expect(clearedView.providers.gemini.apiKey.configuredInDb).toBe(false);
    expect(clearedView.providers.gemini.apiKey.maskedLast4).toBeNull();

    // 5. Reset to .env
    const resetView = await service.resetToEnv();
    expect(resetView.hasDatabaseOverride).toBe(false);
    expect(reloadPayloads[reloadPayloads.length - 1]).toEqual({
      reset: true,
      overrides: {},
    });
  });

  it('InternalAiConfigController rejects missing or invalid x-internal-token', async () => {
    const serviceMock = {
      getInternalRuntimeConfig: jest.fn(async () => ({
        active: true,
        overrides: { GEMINI_API_KEY: 'secret' },
      })),
    };
    const controller = new InternalAiConfigController(
      serviceMock as never,
      buildConfigService(),
    );

    await expect(controller.getRuntimeConfig(undefined)).rejects.toThrow(
      UnauthorizedException,
    );
    await expect(controller.getRuntimeConfig('wrong-token')).rejects.toThrow(
      UnauthorizedException,
    );

    const valid = await controller.getRuntimeConfig(
      'internal-secret-token-for-unit-tests',
    );
    expect(valid.active).toBe(true);
    expect(serviceMock.getInternalRuntimeConfig).toHaveBeenCalledTimes(1);
  });

  it('AdminAuditService redacts all AI key and speech key fields', async () => {
    const createdPayloads: Array<Record<string, unknown>> = [];
    const prismaMock = {
      auditLog: {
        create: jest.fn(async ({ data }: { data: Record<string, unknown> }) => {
          createdPayloads.push(data);
          return data;
        }),
      },
    };
    const audit = new AdminAuditService(prismaMock as never);
    await audit.record({
      adminUserId: 'admin-1',
      adminEmail: 'admin@lingoroad.vn',
      action: 'UPDATE_AI_CONFIG',
      resourceType: 'AI_CONFIG',
      resourceId: 'default',
      method: 'PUT',
      path: '/admin/ai-config',
      statusCode: 200,
      payloadSnapshot: {
        geminiApiKeyEnc: 'v1:iv:tag:cipher',
        geminiApiKey: 'AIzaSyPlaintext',
        openaiApiKey: 'sk-plaintext',
        azureOpenaiApiKey: 'az-plaintext',
        azureSpeechApiKey: 'speech-plaintext',
        activeLlmProvider: 'gemini',
      },
    });

    const serialized = JSON.stringify(createdPayloads[0]);
    expect(serialized).not.toContain('AIzaSyPlaintext');
    expect(serialized).not.toContain('sk-plaintext');
    expect(serialized).not.toContain('az-plaintext');
    expect(serialized).not.toContain('speech-plaintext');
    expect(serialized).not.toContain('v1:iv:tag:cipher');
    expect(serialized).toContain('[REDACTED]');
  });

  it('UpdateAdminAiConfigDto blocks cloud metadata SSRF URLs and allows valid HTTPS URLs', async () => {
    const ssrfMetadata = plainToInstance(UpdateAdminAiConfigDto, {
      openaiBaseUrl: 'http://169.254.169.254/latest/meta-data/',
      azureOpenaiEndpoint: 'http://metadata.google.internal/computeMetadata/v1/',
    });
    const ssrfErrors = await validate(ssrfMetadata);
    expect(ssrfErrors.length).toBeGreaterThanOrEqual(2);

    const validDto = plainToInstance(UpdateAdminAiConfigDto, {
      openaiBaseUrl: 'https://api.openai.com/v1',
      azureOpenaiEndpoint: 'https://example-resource.openai.azure.com',
    });
    const validErrors = await validate(validDto);
    expect(validErrors).toHaveLength(0);
  });

  it('AdminAiConfigService clears non-secret draft overrides on blank string and falls back Azure OpenAI env values', async () => {
    const cipher = new AiSecretCipherService(buildConfigService());
    const storedRow = {
      id: 'default',
      activeLlmProvider: 'gemini',
      llmModelVersion: 'gemini-2.5-pro',
      speakingContentModel: null,
      embeddingModel: null,
      embeddingBaseUrl: null,
      geminiApiKeyEnc: cipher.encrypt('AIzaSySavedKey1234').encrypted,
      geminiApiKeyLast4: '1234',
      geminiBaseUrl: null,
      openaiApiKeyEnc: null,
      openaiApiKeyLast4: null,
      openaiBaseUrl: null,
      azureOpenaiApiKeyEnc: null,
      azureOpenaiApiKeyLast4: null,
      azureOpenaiEndpoint: null,
      azureOpenaiDeploymentName: null,
      azureOpenaiApiVersion: null,
      azureSpeechKeyEnc: null,
      azureSpeechKeyLast4: null,
      azureSpeechRegion: null,
      updatedById: null,
      lastSyncedAt: null,
      lastSyncStatus: null,
      lastSyncError: null,
      createdAt: new Date(),
      updatedAt: new Date(),
      updatedBy: null,
    };

    const prismaMock = {
      aiRuntimeConfig: {
        findUnique: jest.fn(async () => storedRow),
      },
    };
    const capturedTestPayloads: Array<Record<string, unknown>> = [];
    const mlClientMock = {
      getAiConfigStatus: jest.fn(async () => ({
        activeProvider: 'gemini',
        hasDatabaseOverrides: true,
        keys: {
          AZURE_OPENAI_ENDPOINT: {
            configured: true,
            envConfigured: true,
            envValue: 'https://env-azure.openai.azure.com',
          },
          AZURE_OPENAI_DEPLOYMENT_NAME: {
            configured: true,
            envConfigured: true,
            envValue: 'gpt-4o-mini-deploy',
          },
        },
      })),
      testAiConfig: jest.fn(async (payload: Record<string, unknown>) => {
        capturedTestPayloads.push(payload);
        return {
          ok: true,
          target: 'llm',
          provider: 'gemini',
          model: 'gemini-2.5-flash',
          latencyMs: 12,
          message: 'OK',
        };
      }),
    };

    const service = new AdminAiConfigService(
      prismaMock as never,
      cipher,
      mlClientMock as never,
    );

    const view = await service.getConfig();
    expect(view.providers.azureOpenai.endpoint).toBe(
      'https://env-azure.openai.azure.com',
    );
    expect(view.providers.azureOpenai.deploymentName).toBe(
      'gpt-4o-mini-deploy',
    );

    await service.testConnection({
      target: 'llm',
      llmModelVersion: '',
    });
    expect(
      (capturedTestPayloads[0].overrides as Record<string, unknown>)
        .LINGOROAD_LLM_MODEL_VERSION,
    ).toBeNull();
  });

  it('UpdateAdminAiConfigDto rejects non-string URL/region inputs and advanced SSRF bypass URLs', async () => {
    const nonStringDto = plainToInstance(UpdateAdminAiConfigDto, {
      openaiBaseUrl: 12345,
      azureOpenaiEndpoint: { bad: true },
      azureSpeechRegion: 999,
    });
    const nonStringErrors = await validate(nonStringDto);
    expect(nonStringErrors.length).toBeGreaterThanOrEqual(3);

    const bypassDto = plainToInstance(UpdateAdminAiConfigDto, {
      geminiBaseUrl: 'http://[::ffff:169.254.169.254]/latest/meta-data/',
      openaiBaseUrl: 'http://metadata.google.internal./computeMetadata/v1/',
      azureOpenaiEndpoint: 'http://[fd00:ec2::254]/latest/meta-data/',
      embeddingBaseUrl: 'https://user:pass@api.openai.com/v1',
    });
    const bypassErrors = await validate(bypassDto);
    expect(bypassErrors.length).toBeGreaterThanOrEqual(4);
  });

  it('AiSecretCipherService rejects truncated GCM authTag/IV and fails closed in production without keys', () => {
    const cipher = new AiSecretCipherService(buildConfigService());
    const encrypted = cipher.encrypt('AIzaSyHardeningTest');
    const [prefix, ivB64, , dataB64] = encrypted.encrypted.split(':');
    const shortTagB64 = Buffer.alloc(4).toString('base64');
    const shortIvB64 = Buffer.alloc(4).toString('base64');

    expect(() =>
      cipher.decrypt([prefix, ivB64, shortTagB64, dataB64].join(':')),
    ).toThrow();
    expect(() =>
      cipher.decrypt(
        [prefix, shortIvB64, Buffer.alloc(16).toString('base64'), dataB64].join(
          ':',
        ),
      ),
    ).toThrow();

    const prodConfigWithoutSecrets = {
      get: (key: string) => (key === 'NODE_ENV' ? 'production' : undefined),
    } as unknown as ConfigService;
    expect(() => new AiSecretCipherService(prodConfigWithoutSecrets)).toThrow(
      /production/i,
    );
  });

  it('AdminAiConfigService surfaces FAILED sync status when syncToMl (no DB row) or resetToEnv cannot reach ML', async () => {
    const cipher = new AiSecretCipherService(buildConfigService());
    const prismaMock = {
      aiRuntimeConfig: {
        findUnique: jest.fn(async () => null),
        deleteMany: jest.fn(async () => ({ count: 1 })),
      },
    };
    const mlClientMock = {
      getAiConfigStatus: jest.fn(async () => null),
      reloadAiConfig: jest.fn(async () => {
        throw new Error('connect ECONNREFUSED ml:8001');
      }),
    };

    const service = new AdminAiConfigService(
      prismaMock as never,
      cipher,
      mlClientMock as never,
    );

    const syncView = await service.syncToMl();
    expect(syncView.sync.mlReachable).toBe(false);
    expect(syncView.sync.lastSyncStatus).toBe('FAILED');
    expect(syncView.sync.lastSyncError).toContain('ECONNREFUSED');

    const resetView = await service.resetToEnv();
    expect(resetView.sync.mlReachable).toBe(false);
    expect(resetView.sync.lastSyncStatus).toBe('FAILED');
    expect(resetView.sync.lastSyncError).toContain('ECONNREFUSED');
  });

  it('AdminAiConfigService guards post-sync update against stale concurrent saves', async () => {
    const cipher = new AiSecretCipherService(buildConfigService());
    const savedAt = new Date('2026-12-06T10:00:00.000Z');
    const newerAt = new Date('2026-12-06T10:01:00.000Z');
    const newerRow = {
      id: 'default',
      activeLlmProvider: 'openai',
      lastSyncStatus: 'SYNCED',
      lastSyncError: null,
      lastSyncedAt: newerAt,
      updatedAt: newerAt,
      updatedBy: { id: 'admin-2', email: 'admin2@lingoroad.vn', name: 'Admin 2' },
    };

    const prismaMock = {
      aiRuntimeConfig: {
        findUnique: jest
          .fn()
          .mockResolvedValueOnce(null)
          .mockResolvedValueOnce(newerRow),
        upsert: jest.fn(async ({ create }) => ({
          ...create,
          createdAt: savedAt,
          updatedAt: savedAt,
        })),
        updateMany: jest.fn(async () => ({ count: 0 })),
      },
    };
    const mlClientMock = {
      reloadAiConfig: jest.fn(async () => {
        throw new Error('ML timeout');
      }),
      getAiConfigStatus: jest.fn(async () => ({
        activeProvider: 'openai',
        hasDatabaseOverrides: true,
        keys: {},
      })),
    };

    const service = new AdminAiConfigService(
      prismaMock as never,
      cipher,
      mlClientMock as never,
    );
    const view = await service.updateConfig(
      { activeLlmProvider: 'gemini' },
      'admin-1',
    );
    expect(prismaMock.aiRuntimeConfig.updateMany).toHaveBeenCalledWith({
      where: { id: 'default', updatedAt: savedAt },
      data: expect.objectContaining({ lastSyncStatus: 'FAILED' }),
    });
    expect(view.activeLlmProvider).toBe('openai');
    expect(view.sync.lastSyncStatus).toBe('SYNCED');
  });
});
