import {
  IsBoolean,
  IsIn,
  IsOptional,
  IsString,
  IsUrl,
  Matches,
  MaxLength,
  registerDecorator,
  ValidateIf,
  ValidationOptions,
} from 'class-validator';

const BLOCKED_METADATA_HOSTS = new Set([
  '169.254.169.254',
  'metadata.google.internal',
  'metadata.goog',
  'metadata',
  '100.100.100.200',
  'fd00:ec2::254',
]);

function isBlockedIpv4MappedMetadataHost(host: string): boolean {
  // Node URL normalizes IPv4-mapped IPv6 like [::ffff:169.254.169.254] -> ::ffff:a9fe:a9fe
  // and [::ffff:100.100.100.200] -> ::ffff:6464:64c8
  const normalized = host.replace(/^(?:0:){0,5}:?ffff:/, '::ffff:');
  if (!normalized.startsWith('::ffff:')) {
    return false;
  }
  const suffix = normalized.slice('::ffff:'.length);
  return (
    suffix.startsWith('169.254.') ||
    suffix.startsWith('a9fe:') ||
    suffix === '100.100.100.200' ||
    suffix === '6464:64c8'
  );
}

function isSafeExternalOrLocalAiUrl(value: string): boolean {
  try {
    const parsed = new URL(value);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
      return false;
    }
    if (parsed.username || parsed.password) {
      return false;
    }
    const host = parsed.hostname
      .toLowerCase()
      .replace(/^\[|\]$/g, '')
      .replace(/\.+$/, '');
    if (!host || BLOCKED_METADATA_HOSTS.has(host)) {
      return false;
    }
    if (
      host.startsWith('169.254.') ||
      host.startsWith('fe80:') ||
      isBlockedIpv4MappedMetadataHost(host)
    ) {
      return false;
    }
    return true;
  } catch {
    return false;
  }
}

function IsSafeAiUrl(validationOptions?: ValidationOptions) {
  return function (object: object, propertyName: string): void {
    registerDecorator({
      name: 'isSafeAiUrl',
      target: object.constructor,
      propertyName,
      options: {
        message:
          'URL không hợp lệ hoặc không được phép trỏ tới địa chỉ metadata nội bộ.',
        ...validationOptions,
      },
      validator: {
        validate(value: unknown): boolean {
          if (typeof value !== 'string' || value.trim().length === 0) {
            return true;
          }
          return isSafeExternalOrLocalAiUrl(value.trim());
        },
      },
    });
  };
}

export const ACTIVE_LLM_PROVIDERS = [
  'auto',
  'gemini',
  'openai',
  'azure_openai',
] as const;

export type ActiveLlmProvider = (typeof ACTIVE_LLM_PROVIDERS)[number];

export const AI_TEST_TARGETS = ['llm', 'azure_speech'] as const;
export type AiTestTarget = (typeof AI_TEST_TARGETS)[number];

function shouldValidateOptionalNonEmptyString(value: unknown): boolean {
  if (value === undefined || value === null) {
    return false;
  }
  if (typeof value !== 'string') {
    return true;
  }
  return value.trim().length > 0;
}

export class UpdateAdminAiConfigDto {
  @IsOptional()
  @IsIn(ACTIVE_LLM_PROVIDERS)
  activeLlmProvider?: ActiveLlmProvider;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  geminiApiKey?: string;

  @IsOptional()
  @IsBoolean()
  clearGeminiApiKey?: boolean;

  @IsOptional()
  @ValidateIf((o: UpdateAdminAiConfigDto) =>
    shouldValidateOptionalNonEmptyString(o.geminiBaseUrl),
  )
  @IsString()
  @IsUrl({
    protocols: ['http', 'https'],
    require_protocol: true,
    require_tld: false,
  })
  @IsSafeAiUrl()
  @MaxLength(500)
  geminiBaseUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  openaiApiKey?: string;

  @IsOptional()
  @IsBoolean()
  clearOpenaiApiKey?: boolean;

  @IsOptional()
  @ValidateIf((o: UpdateAdminAiConfigDto) =>
    shouldValidateOptionalNonEmptyString(o.openaiBaseUrl),
  )
  @IsString()
  @IsUrl({
    protocols: ['http', 'https'],
    require_protocol: true,
    require_tld: false,
  })
  @IsSafeAiUrl()
  @MaxLength(500)
  openaiBaseUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  azureOpenaiApiKey?: string;

  @IsOptional()
  @IsBoolean()
  clearAzureOpenaiApiKey?: boolean;

  @IsOptional()
  @ValidateIf((o: UpdateAdminAiConfigDto) =>
    shouldValidateOptionalNonEmptyString(o.azureOpenaiEndpoint),
  )
  @IsString()
  @IsUrl({
    protocols: ['http', 'https'],
    require_protocol: true,
    require_tld: false,
  })
  @IsSafeAiUrl()
  @MaxLength(500)
  azureOpenaiEndpoint?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  azureOpenaiDeploymentName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  azureOpenaiApiVersion?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  llmModelVersion?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  speakingContentModel?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  embeddingModel?: string;

  @IsOptional()
  @ValidateIf((o: UpdateAdminAiConfigDto) =>
    shouldValidateOptionalNonEmptyString(o.embeddingBaseUrl),
  )
  @IsString()
  @IsUrl({
    protocols: ['http', 'https'],
    require_protocol: true,
    require_tld: false,
  })
  @IsSafeAiUrl()
  @MaxLength(500)
  embeddingBaseUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  azureSpeechApiKey?: string;

  @IsOptional()
  @IsBoolean()
  clearAzureSpeechApiKey?: boolean;

  @IsOptional()
  @ValidateIf((o: UpdateAdminAiConfigDto) =>
    shouldValidateOptionalNonEmptyString(o.azureSpeechRegion),
  )
  @IsString()
  @Matches(/^[a-z0-9]+$/i, {
    message: 'azureSpeechRegion chỉ được chứa chữ cái và số (ví dụ: southeastasia).',
  })
  @MaxLength(64)
  azureSpeechRegion?: string;
}

export class TestAiConnectionDto extends UpdateAdminAiConfigDto {
  @IsIn(AI_TEST_TARGETS)
  target!: AiTestTarget;
}
