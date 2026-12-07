import {
  Injectable,
  Logger,
  OnModuleInit,
  Optional,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { ContainerClient } from '@azure/storage-blob';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { LearningContent } from '../learning/learning.types';
import {
  listeningWaveDurationMs,
  validateListeningAudio,
} from '../learning/listening-media';
import { AzureMediaProvider } from './providers/azure-media.provider';
import { FirebaseMediaProvider } from './providers/firebase-media.provider';
import { LocalMediaProvider } from './providers/local-media.provider';
import {
  MediaBlobProperties,
  MediaBlobStreamResult,
  MediaByteRange,
  MediaManagedBlobEntry,
  MediaStorageDriver,
  MediaStorageMode,
  MediaStorageProviderSetting,
  MediaUploadResult,
  backendMediaRoot,
  inferMediaContentType,
  tryNormalizeBlobKey,
} from './providers/media-storage.provider';

export {
  MediaBlobProperties,
  MediaBlobStreamResult,
  MediaByteRange,
  MediaManagedBlobEntry,
  MediaStorageMode,
  MediaStorageProviderSetting,
  MediaUploadResult,
  backendMediaRoot,
  inferMediaContentType,
};

interface MediaCacheEntry {
  exists: boolean;
  durationMs?: number;
  properties?: MediaBlobProperties;
  expiresAt: number;
}

function cloneBlobProperties(props: MediaBlobProperties): MediaBlobProperties {
  return {
    ...props,
    ...(props.lastModified
      ? { lastModified: new Date(props.lastModified.getTime()) }
      : {}),
    ...(props.metadata ? { metadata: { ...props.metadata } } : {}),
  };
}

const CACHE_MAX_ENTRIES = 500;
const CACHE_TTL_MS = 5 * 60 * 1000;
const LISTENING_V1_AUDIO_REGEX =
  /^\/media\/learning\/v1\/([a-z0-9]+(?:-[a-z0-9]+)*\.wav)$/;

@Injectable()
export class MediaStorageService implements OnModuleInit {
  private readonly logger = new Logger(MediaStorageService.name);
  private readonly metadataCache = new Map<string, MediaCacheEntry>();
  private readonly firebaseProvider: FirebaseMediaProvider;
  private readonly azureProvider: AzureMediaProvider;
  private readonly localProvider: LocalMediaProvider;

  constructor(@Optional() private readonly configService?: ConfigService) {
    const getEnv = (key: string): string | undefined => this.getEnv(key);
    this.firebaseProvider = new FirebaseMediaProvider(getEnv, this.logger);
    this.azureProvider = new AzureMediaProvider(getEnv, this.logger);
    this.localProvider = new LocalMediaProvider();
  }

  private getEnv(key: string): string | undefined {
    return this.configService
      ? this.configService.get<string>(key)
      : process.env[key];
  }

  /** Backward-compatible test hook for existing Azure specs. */
  get containerClient(): ContainerClient | undefined {
    return this.azureProvider.containerClient;
  }

  set containerClient(client: ContainerClient | undefined) {
    this.azureProvider.containerClient = client;
  }

  setFirebaseBucketForTesting(
    bucket: Parameters<FirebaseMediaProvider['setBucketForTesting']>[0],
  ): void {
    this.firebaseProvider.setBucketForTesting(bucket);
  }

  providerSetting(): MediaStorageProviderSetting {
    const raw = this.getEnv('MEDIA_STORAGE_PROVIDER')?.trim().toLowerCase();
    if (raw === 'firebase' || raw === 'azure' || raw === 'local') {
      return raw;
    }
    return 'auto';
  }

  isFirebaseConfigured(): boolean {
    return this.firebaseProvider.isConfigured();
  }

  isAzureConfigured(): boolean {
    return this.azureProvider.isConfigured();
  }

  isCloudConfigured(): boolean {
    return this.isFirebaseConfigured() || this.isAzureConfigured();
  }

  storageMode(): MediaStorageMode {
    const setting = this.providerSetting();
    if (setting !== 'auto') {
      return setting;
    }
    if (this.isFirebaseConfigured()) {
      return 'firebase';
    }
    if (this.isAzureConfigured()) {
      return 'azure';
    }
    return 'local';
  }

  isAzureRequired(): boolean {
    const requireFlag = this.getEnv('MEDIA_STORAGE_REQUIRE_AZURE')
      ?.trim()
      .toLowerCase();
    return (
      requireFlag === 'true' ||
      (this.storageMode() === 'azure' && this.isAzureConfigured())
    );
  }

  private activeDriver(): MediaStorageDriver {
    const mode = this.storageMode();
    if (mode === 'firebase') return this.firebaseProvider;
    if (mode === 'azure') return this.azureProvider;
    return this.localProvider;
  }

  private requireActiveDriver(): MediaStorageDriver {
    const driver = this.activeDriver();
    if (driver.mode === 'firebase' && !driver.isConfigured()) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message:
          'Hệ thống yêu cầu Firebase Storage nhưng chưa cấu hình FIREBASE_STORAGE_BUCKET.',
      });
    }
    if (driver.mode === 'azure' && !driver.isConfigured()) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Hệ thống yêu cầu Azure Blob Storage nhưng chưa được cấu hình.',
      });
    }
    if (driver.mode === 'local' && this.isAzureRequired()) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Hệ thống yêu cầu Azure Blob Storage nhưng chưa được cấu hình.',
      });
    }
    return driver;
  }

  async onModuleInit(): Promise<void> {
    await this.activeDriver().onModuleInit?.();
  }

  private getCached(key: string): MediaCacheEntry | undefined {
    const entry = this.metadataCache.get(key);
    if (!entry) return undefined;
    if (entry.expiresAt <= Date.now()) {
      this.metadataCache.delete(key);
      return undefined;
    }
    // Refresh LRU position
    this.metadataCache.delete(key);
    this.metadataCache.set(key, entry);
    return entry;
  }

  private setCached(
    key: string,
    value: {
      exists: boolean;
      durationMs?: number;
      properties?: MediaBlobProperties;
    },
    replace = false,
  ): void {
    const existing = replace ? undefined : this.getCached(key);
    if (this.metadataCache.has(key)) {
      this.metadataCache.delete(key);
    }
    while (this.metadataCache.size >= CACHE_MAX_ENTRIES) {
      const oldestKey = this.metadataCache.keys().next().value;
      if (oldestKey === undefined) break;
      this.metadataCache.delete(oldestKey);
    }
    const durationMs = value.durationMs ?? existing?.durationMs;
    const properties = value.properties
      ? cloneBlobProperties(value.properties)
      : existing?.properties;
    this.metadataCache.set(key, {
      exists: value.exists,
      ...(durationMs !== undefined ? { durationMs } : {}),
      ...(properties !== undefined ? { properties } : {}),
      expiresAt: Date.now() + CACHE_TTL_MS,
    });
  }

  async uploadBuffer(
    key: string,
    buffer: Buffer,
    contentType: string,
    metadata?: Record<string, string>,
  ): Promise<MediaUploadResult> {
    const normalizedKey = tryNormalizeBlobKey(key);
    if (!normalizedKey) {
      throw new Error('Khóa tệp media không hợp lệ.');
    }

    let normalizedMeta: Record<string, string> | undefined;
    if (metadata) {
      normalizedMeta = {};
      for (const [k, v] of Object.entries(metadata)) {
        if (v !== undefined && v !== null) {
          normalizedMeta[k.toLowerCase()] = String(v);
        }
      }
    }

    const parsedDuration =
      normalizedMeta?.durationms !== undefined
        ? Number(normalizedMeta.durationms)
        : Number.NaN;
    const durationMs =
      Number.isFinite(parsedDuration) && parsedDuration > 0
        ? parsedDuration
        : undefined;

    const driver = this.requireActiveDriver();
    const result = await driver.uploadBuffer(
      normalizedKey,
      buffer,
      contentType,
      normalizedMeta,
    );
    this.setCached(normalizedKey, { exists: true, durationMs }, true);
    return result;
  }

  async exists(mediaRelativePath: string): Promise<boolean> {
    const normalizedKey = tryNormalizeBlobKey(mediaRelativePath);
    if (!normalizedKey) return false;

    if (await this.localProvider.exists(normalizedKey)) {
      return true;
    }

    const cached = this.getCached(normalizedKey);
    if (cached?.exists) {
      return true;
    }

    const driver = this.activeDriver();
    if (driver.mode === 'local' || !driver.isConfigured()) {
      return false;
    }

    const found = await driver.exists(normalizedKey);
    if (found) {
      this.setCached(normalizedKey, { exists: true });
    }
    return found;
  }

  async verifyListeningAudio(
    content: LearningContent,
    mediaRoot = join(backendMediaRoot(), 'learning'),
  ): Promise<void> {
    if (content.listeningVersion !== 1) return;

    const match = LISTENING_V1_AUDIO_REGEX.exec(content.audioUrl ?? '');
    if (!match) {
      throw new Error('Invalid Listening curriculum audio path.');
    }

    const filename = match[1];
    const localFile = join(mediaRoot, 'v1', filename);
    if (existsSync(localFile)) {
      validateListeningAudio(content, mediaRoot);
      return;
    }

    const key = `learning/v1/${filename}`;
    const cached = this.getCached(key);
    let durationMs = cached?.durationMs;

    if (durationMs === undefined) {
      const driver = this.activeDriver();
      if (driver.mode === 'local' || !driver.isConfigured()) {
        throw new Error('Listening curriculum audio file not found.');
      }

      const props = await driver.getProperties(key);
      if (!props) {
        throw new Error('Listening curriculum audio file not found.');
      }

      const rawMetaDuration =
        props.metadata?.durationms ?? props.metadata?.durationMs;
      const parsedMetaDuration =
        rawMetaDuration !== undefined ? Number(rawMetaDuration) : Number.NaN;

      if (Number.isFinite(parsedMetaDuration) && parsedMetaDuration > 0) {
        durationMs = parsedMetaDuration;
      } else {
        // Fallback 1 lần tải buffer cho tệp được tải lên ngoài luồng CMS chưa có metadata.
        const downloaded = await driver.downloadBuffer(key);
        if (!downloaded) {
          throw new Error('Listening curriculum audio file not found.');
        }
        durationMs = listeningWaveDurationMs(downloaded);
      }

      this.setCached(key, {
        exists: true,
        durationMs,
        properties: props,
      });
    }

    if (
      typeof content.audioDurationMs !== 'number' ||
      !Number.isFinite(content.audioDurationMs) ||
      durationMs < 30000 ||
      durationMs > 90000 ||
      Math.abs(durationMs - content.audioDurationMs) > 250
    ) {
      throw new Error('Listening audio duration does not match content.');
    }
  }

  async getBlobProperties(key: string): Promise<MediaBlobProperties | null> {
    const normalizedKey = tryNormalizeBlobKey(key);
    if (!normalizedKey) return null;

    const cached = this.getCached(normalizedKey);
    if (cached?.properties) {
      return cloneBlobProperties(cached.properties);
    }

    const driver = this.requireActiveDriver();
    const props = await driver.getProperties(normalizedKey);
    if (!props) {
      this.metadataCache.delete(normalizedKey);
      return null;
    }

    const rawMetaDuration =
      props.metadata?.durationms ?? props.metadata?.durationMs;
    const parsedMetaDuration =
      rawMetaDuration !== undefined ? Number(rawMetaDuration) : Number.NaN;
    const durationMs =
      Number.isFinite(parsedMetaDuration) && parsedMetaDuration > 0
        ? parsedMetaDuration
        : undefined;

    this.setCached(normalizedKey, {
      exists: true,
      ...(durationMs !== undefined ? { durationMs } : {}),
      properties: props,
    });
    return cloneBlobProperties(props);
  }

  async downloadBuffer(key: string): Promise<Buffer | null> {
    const normalizedKey = tryNormalizeBlobKey(key);
    if (!normalizedKey) return null;

    const driver = this.requireActiveDriver();
    return driver.downloadBuffer(normalizedKey);
  }

  async getBlobStream(
    key: string,
    range?: MediaByteRange,
    abortSignal?: AbortSignal,
  ): Promise<MediaBlobStreamResult | null> {
    const normalizedKey = tryNormalizeBlobKey(key);
    if (!normalizedKey) return null;

    const driver = this.requireActiveDriver();
    const result = await driver.getStream(normalizedKey, range, abortSignal);
    if (!result && driver.mode !== 'local') {
      this.metadataCache.delete(normalizedKey);
    }
    return result;
  }

  async listManagedBlobs(
    prefixes: readonly string[] = ['learning/v1/', 'placement/'],
  ): Promise<MediaManagedBlobEntry[]> {
    const driver = this.requireActiveDriver();
    return driver.listBlobs(prefixes);
  }

  async deleteBlob(key: string): Promise<boolean> {
    const normalizedKey = tryNormalizeBlobKey(key);
    if (!normalizedKey) return false;

    this.metadataCache.delete(normalizedKey);
    const driver = this.requireActiveDriver();
    return driver.deleteBlob(normalizedKey);
  }
}
