import { existsSync } from 'node:fs';
import { extname, join } from 'node:path';

export type MediaStorageMode = 'azure' | 'firebase' | 'local';
export type MediaStorageProviderSetting = 'auto' | MediaStorageMode;

export interface MediaUploadResult {
  key: string;
  url: string;
  blobUrl?: string;
  storage: MediaStorageMode;
  size: number;
}

export interface MediaByteRange {
  offset: number;
  count?: number;
}

export interface MediaBlobProperties {
  contentLength: number;
  contentType: string;
  etag?: string;
  lastModified?: Date;
  metadata?: Record<string, string>;
}

export interface MediaBlobStreamResult {
  stream: NodeJS.ReadableStream;
  contentLength?: number;
  contentType: string;
  etag?: string;
  lastModified?: Date;
}

export interface MediaManagedBlobEntry {
  key: string;
  size: number;
  lastModified: Date | null;
}

export interface MediaStorageDriver {
  readonly mode: MediaStorageMode;
  isConfigured(): boolean;
  onModuleInit?(): Promise<void>;
  uploadBuffer(
    normalizedKey: string,
    buffer: Buffer,
    contentType: string,
    metadata?: Record<string, string>,
  ): Promise<MediaUploadResult>;
  exists(normalizedKey: string): Promise<boolean>;
  getProperties(normalizedKey: string): Promise<MediaBlobProperties | null>;
  downloadBuffer(normalizedKey: string): Promise<Buffer | null>;
  getStream(
    normalizedKey: string,
    range?: MediaByteRange,
    abortSignal?: AbortSignal,
  ): Promise<MediaBlobStreamResult | null>;
  listBlobs(prefixes: readonly string[]): Promise<MediaManagedBlobEntry[]>;
  deleteBlob(normalizedKey: string): Promise<boolean>;
}

export const CONTENT_TYPE_BY_EXT: Record<string, string> = {
  '.wav': 'audio/wav',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml',
  '.gz': 'application/gzip',
  '.json': 'application/json',
};

export function backendMediaRoot(): string {
  return existsSync(join(process.cwd(), 'prisma', 'schema.prisma'))
    ? join(process.cwd(), 'media')
    : join(process.cwd(), 'apps', 'backend', 'media');
}

export function inferMediaContentType(key: string): string {
  return (
    CONTENT_TYPE_BY_EXT[extname(key).toLowerCase()] ??
    'application/octet-stream'
  );
}

export function tryNormalizeBlobKey(rawPathOrKey: string): string | null {
  if (typeof rawPathOrKey !== 'string') return null;
  const trimmed = rawPathOrKey.trim();
  if (
    !trimmed ||
    trimmed.includes('..') ||
    trimmed.includes('\\') ||
    /[\s\u0000-\u001f]/.test(trimmed)
  ) {
    return null;
  }

  let normalized = trimmed;
  if (normalized.startsWith('/media/')) {
    normalized = normalized.slice('/media/'.length);
  } else if (normalized.startsWith('media/')) {
    normalized = normalized.slice('media/'.length);
  } else if (normalized.startsWith('/')) {
    normalized = normalized.slice(1);
  }

  if (
    !normalized ||
    normalized.startsWith('/') ||
    normalized.endsWith('/') ||
    normalized.includes('//')
  ) {
    return null;
  }

  const segments = normalized.split('/');
  if (
    segments.some(
      (seg) =>
        !seg || seg === '.' || seg === '..' || !/^[a-zA-Z0-9._-]+$/.test(seg),
    )
  ) {
    return null;
  }

  return normalized;
}
