import { Logger, ServiceUnavailableException } from '@nestjs/common';
import type { Credential } from 'firebase-admin/app';
import type { Storage } from 'firebase-admin/storage';
import { Readable } from 'node:stream';
import {
  MediaBlobProperties,
  MediaBlobStreamResult,
  MediaByteRange,
  MediaManagedBlobEntry,
  MediaStorageDriver,
  MediaUploadResult,
  inferMediaContentType,
  tryNormalizeBlobKey,
} from './media-storage.provider';

type FirebaseBucket = ReturnType<Storage['bucket']>;

function isFirebaseNotFoundError(err: unknown): boolean {
  if (!err || typeof err !== 'object') return false;
  const candidate = err as { code?: number | string; status?: number };
  return (
    candidate.code === 404 ||
    candidate.code === '404' ||
    candidate.status === 404
  );
}

function extractStringRecord(
  raw: unknown,
): Record<string, string> | undefined {
  if (!raw || typeof raw !== 'object') return undefined;
  const result: Record<string, string> = {};
  for (const [k, v] of Object.entries(raw as Record<string, unknown>)) {
    if (v !== undefined && v !== null) {
      result[k] = String(v);
    }
  }
  return Object.keys(result).length > 0 ? result : undefined;
}

export class FirebaseMediaProvider implements MediaStorageDriver {
  readonly mode = 'firebase' as const;
  private bucket?: FirebaseBucket;

  constructor(
    private readonly getEnv: (key: string) => string | undefined,
    private readonly logger: Logger,
  ) {}

  getBucketName(): string | undefined {
    const raw = this.getEnv('FIREBASE_STORAGE_BUCKET')?.trim();
    if (!raw) return undefined;
    const stripped = raw.replace(/^gs:\/\//i, '').replace(/\/+$/, '');
    return stripped || undefined;
  }

  getPrefix(): string {
    const raw = this.getEnv('FIREBASE_STORAGE_PREFIX');
    if (raw === undefined) return 'media';
    return raw.trim().replace(/^\/+|\/+$/g, '');
  }

  isConfigured(): boolean {
    if (!this.getBucketName()) {
      return false;
    }
    const clientEmail = this.getEnv('FIREBASE_CLIENT_EMAIL')?.trim();
    const rawPrivateKey = this.getEnv('FIREBASE_PRIVATE_KEY')?.trim();
    if (Boolean(clientEmail) !== Boolean(rawPrivateKey)) {
      return false;
    }
    return true;
  }

  setBucketForTesting(bucket: FirebaseBucket | undefined): void {
    this.bucket = bucket;
  }

  toObjectPath(normalizedKey: string): string {
    const prefix = this.getPrefix();
    return prefix ? `${prefix}/${normalizedKey}` : normalizedKey;
  }

  fromObjectPath(objectName: string): string {
    const clean = objectName.replace(/^\/+/, '');
    const prefix = this.getPrefix();
    if (!prefix) return clean;
    const prefixSlash = `${prefix}/`;
    return clean.startsWith(prefixSlash)
      ? clean.slice(prefixSlash.length)
      : clean;
  }

  private initBucket(): FirebaseBucket | undefined {
    if (this.bucket) {
      return this.bucket;
    }

    const bucketName = this.getBucketName();
    if (!bucketName) {
      return undefined;
    }

    const projectId = this.getEnv('FIREBASE_PROJECT_ID')?.trim();
    const clientEmail = this.getEnv('FIREBASE_CLIENT_EMAIL')?.trim();
    const rawPrivateKey = this.getEnv('FIREBASE_PRIVATE_KEY');

    try {
      const {
        applicationDefault,
        cert,
        getApps,
        initializeApp,
      } = require('firebase-admin/app') as typeof import('firebase-admin/app');

      let credential: Credential | undefined;
      if (clientEmail && rawPrivateKey) {
        let sanitizedKey = rawPrivateKey.trim();
        if (
          !sanitizedKey.includes('-----BEGIN') &&
          /^[A-Za-z0-9+/=\s]+$/.test(sanitizedKey)
        ) {
          try {
            const decoded = Buffer.from(sanitizedKey, 'base64').toString(
              'utf8',
            );
            if (decoded.includes('-----BEGIN')) {
              sanitizedKey = decoded;
            }
          } catch {
            // fallback to raw key
          }
        }
        sanitizedKey = sanitizedKey
          .replace(/^["']|["']$/g, '')
          .replace(/\\n/g, '\n');

        credential = cert({
          ...(projectId ? { projectId } : {}),
          clientEmail,
          privateKey: sanitizedKey,
        });
      } else if (clientEmail || rawPrivateKey) {
        this.logger.error(
          'Cấu hình Firebase Storage thiếu FIREBASE_CLIENT_EMAIL hoặc FIREBASE_PRIVATE_KEY.',
        );
        return undefined;
      } else {
        credential = applicationDefault();
      }

      const appName = `lingoroad-storage-${projectId || bucketName}`;
      const app =
        getApps().find((a) => a.name === appName) ??
        initializeApp(
          {
            ...(projectId ? { projectId } : {}),
            ...(credential ? { credential } : {}),
            storageBucket: bucketName,
          },
          appName,
        );

      const {
        getStorage,
      } = require('firebase-admin/storage') as typeof import('firebase-admin/storage');
      this.bucket = getStorage(app).bucket(bucketName);
      return this.bucket;
    } catch (err) {
      this.logger.error(
        `Lỗi khởi tạo Firebase Storage bucket (${bucketName}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      return undefined;
    }
  }

  private requireBucket(): FirebaseBucket {
    const bucket = this.initBucket();
    if (!bucket) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể kết nối dịch vụ lưu trữ Firebase Storage.',
      });
    }
    return bucket;
  }

  async uploadBuffer(
    normalizedKey: string,
    buffer: Buffer,
    contentType: string,
    metadata?: Record<string, string>,
  ): Promise<MediaUploadResult> {
    const bucket = this.requireBucket();
    const bucketName = this.getBucketName() ?? bucket.name;
    const objectPath = this.toObjectPath(normalizedKey);
    const file = bucket.file(objectPath);

    try {
      await file.save(buffer, {
        resumable: false,
        contentType,
        metadata: {
          contentType,
          ...(metadata ? { metadata } : {}),
        },
      });
      return {
        key: normalizedKey,
        url: `/media/${normalizedKey}`,
        blobUrl: `gs://${bucketName}/${objectPath}`,
        storage: 'firebase',
        size: buffer.length,
      };
    } catch (err) {
      this.logger.error(
        `Lỗi upload Firebase Storage (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể tải tệp media lên dịch vụ lưu trữ đám mây.',
      });
    }
  }

  async exists(normalizedKey: string): Promise<boolean> {
    const bucket = this.initBucket();
    if (!bucket) return false;

    try {
      const [found] = await bucket.file(this.toObjectPath(normalizedKey)).exists();
      return Boolean(found);
    } catch (err) {
      this.logger.warn(
        `Không thể kiểm tra tồn tại Firebase Storage (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      return false;
    }
  }

  async getProperties(
    normalizedKey: string,
  ): Promise<MediaBlobProperties | null> {
    const bucket = this.requireBucket();
    const file = bucket.file(this.toObjectPath(normalizedKey));

    try {
      const [meta] = await file.getMetadata();
      const rawSize = meta.size !== undefined ? Number(meta.size) : 0;
      const contentLength = Number.isFinite(rawSize) && rawSize >= 0 ? rawSize : 0;
      const customMeta = extractStringRecord(meta.metadata);

      return {
        contentLength,
        contentType:
          (typeof meta.contentType === 'string' && meta.contentType) ||
          inferMediaContentType(normalizedKey),
        ...(typeof meta.etag === 'string' ? { etag: meta.etag } : {}),
        ...(typeof meta.updated === 'string'
          ? { lastModified: new Date(meta.updated) }
          : {}),
        ...(customMeta ? { metadata: customMeta } : {}),
      };
    } catch (err) {
      if (isFirebaseNotFoundError(err)) {
        return null;
      }
      this.logger.error(
        `Lỗi đọc thuộc tính Firebase Storage (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Dịch vụ lưu trữ media tạm thời không khả dụng.',
      });
    }
  }

  async downloadBuffer(normalizedKey: string): Promise<Buffer | null> {
    const bucket = this.requireBucket();
    const file = bucket.file(this.toObjectPath(normalizedKey));

    try {
      const [buffer] = await file.download();
      return buffer;
    } catch (err) {
      if (isFirebaseNotFoundError(err)) {
        return null;
      }
      this.logger.error(
        `Lỗi tải buffer Firebase Storage (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Dịch vụ lưu trữ media tạm thời không khả dụng.',
      });
    }
  }

  async getStream(
    normalizedKey: string,
    range?: MediaByteRange,
    abortSignal?: AbortSignal,
  ): Promise<MediaBlobStreamResult | null> {
    const props = await this.getProperties(normalizedKey);
    if (!props) {
      return null;
    }

    if (props.contentLength === 0) {
      return {
        stream: Readable.from([]),
        contentLength: 0,
        contentType: props.contentType,
        etag: props.etag,
        lastModified: props.lastModified,
      };
    }

    const start = range?.offset ?? 0;
    const end =
      range?.count !== undefined
        ? Math.min(start + range.count - 1, props.contentLength - 1)
        : props.contentLength - 1;

    if (
      start < 0 ||
      start >= props.contentLength ||
      (range?.count !== undefined && range.count <= 0) ||
      end < start
    ) {
      return {
        stream: Readable.from([]),
        contentLength: 0,
        contentType: props.contentType,
        etag: props.etag,
        lastModified: props.lastModified,
      };
    }

    if (abortSignal?.aborted) {
      const abortedStream = Readable.from([]);
      abortedStream.destroy();
      return {
        stream: abortedStream,
        contentLength: 0,
        contentType: props.contentType,
        etag: props.etag,
        lastModified: props.lastModified,
      };
    }

    const bucket = this.requireBucket();
    const file = bucket.file(this.toObjectPath(normalizedKey));
    const stream = file.createReadStream({ start, end });

    if (abortSignal) {
      const onAbort = () => {
        stream.destroy();
      };
      abortSignal.addEventListener('abort', onAbort, { once: true });
      const cleanup = () => {
        abortSignal.removeEventListener('abort', onAbort);
      };
      stream.once('close', cleanup);
      stream.once('end', cleanup);
      stream.once('error', cleanup);
    }

    return {
      stream,
      contentLength: Math.max(0, end - start + 1),
      contentType: props.contentType,
      etag: props.etag,
      lastModified: props.lastModified,
    };
  }

  async listBlobs(
    prefixes: readonly string[],
  ): Promise<MediaManagedBlobEntry[]> {
    const bucket = this.requireBucket();
    const seen = new Set<string>();
    const results: MediaManagedBlobEntry[] = [];

    try {
      for (const rawPrefix of prefixes) {
        const cleanPrefix = rawPrefix.trim().replace(/^\/+/, '');
        if (!cleanPrefix) continue;
        const objectPrefix = this.toObjectPath(cleanPrefix);
        const [files] = await bucket.getFiles({ prefix: objectPrefix });
        for (const file of files) {
          const relativeKey = this.fromObjectPath(file.name);
          const normalized = tryNormalizeBlobKey(relativeKey);
          if (!normalized || seen.has(normalized)) continue;
          seen.add(normalized);
          const rawSize =
            file.metadata?.size !== undefined ? Number(file.metadata.size) : 0;
          const updated =
            typeof file.metadata?.updated === 'string'
              ? new Date(file.metadata.updated)
              : null;
          results.push({
            key: normalized,
            size: Number.isFinite(rawSize) && rawSize >= 0 ? rawSize : 0,
            lastModified: updated,
          });
        }
      }
      return results;
    } catch (err) {
      if (err instanceof ServiceUnavailableException) throw err;
      this.logger.error(
        `Lỗi liệt kê danh sách Firebase Storage: ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Dịch vụ lưu trữ media tạm thời không khả dụng.',
      });
    }
  }

  async deleteBlob(normalizedKey: string): Promise<boolean> {
    const bucket = this.requireBucket();
    const file = bucket.file(this.toObjectPath(normalizedKey));

    try {
      await file.delete({ ignoreNotFound: false });
      return true;
    } catch (err) {
      if (isFirebaseNotFoundError(err)) {
        return false;
      }
      this.logger.error(
        `Lỗi xoá Firebase Storage (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể xoá tệp media trên đám mây lúc này.',
      });
    }
  }
}
