import { randomBytes } from 'node:crypto';
import {
  createReadStream,
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  renameSync,
  statSync,
  unlinkSync,
  writeFileSync,
} from 'node:fs';
import { basename, dirname, join, resolve, sep } from 'node:path';
import { Readable } from 'node:stream';
import {
  MediaBlobProperties,
  MediaBlobStreamResult,
  MediaByteRange,
  MediaManagedBlobEntry,
  MediaStorageDriver,
  MediaUploadResult,
  backendMediaRoot,
  inferMediaContentType,
  tryNormalizeBlobKey,
} from './media-storage.provider';

export class LocalMediaProvider implements MediaStorageDriver {
  readonly mode = 'local' as const;

  isConfigured(): boolean {
    return true;
  }

  resolveLocalPath(normalizedKey: string): string {
    const root = resolve(backendMediaRoot());
    const destination = resolve(root, normalizedKey);
    if (destination !== root && !destination.startsWith(`${root}${sep}`)) {
      throw new Error('Đường dẫn media cục bộ không hợp lệ.');
    }
    return destination;
  }

  private writeLocalAtomically(normalizedKey: string, buffer: Buffer): void {
    const destination = this.resolveLocalPath(normalizedKey);
    const parentDir = dirname(destination);
    mkdirSync(parentDir, { recursive: true });
    const tempPath = resolve(
      parentDir,
      `.${basename(destination)}.${randomBytes(4).toString('hex')}.tmp`,
    );
    writeFileSync(tempPath, buffer);
    renameSync(tempPath, destination);
  }

  async uploadBuffer(
    normalizedKey: string,
    buffer: Buffer,
    _contentType: string,
    _metadata?: Record<string, string>,
  ): Promise<MediaUploadResult> {
    this.writeLocalAtomically(normalizedKey, buffer);
    return {
      key: normalizedKey,
      url: `/media/${normalizedKey}`,
      storage: 'local',
      size: buffer.length,
    };
  }

  async exists(normalizedKey: string): Promise<boolean> {
    try {
      return existsSync(this.resolveLocalPath(normalizedKey));
    } catch {
      return false;
    }
  }

  async getProperties(
    normalizedKey: string,
  ): Promise<MediaBlobProperties | null> {
    const localPath = this.resolveLocalPath(normalizedKey);
    if (!existsSync(localPath)) return null;
    const stat = statSync(localPath);
    if (!stat.isFile()) return null;

    return {
      contentLength: stat.size,
      contentType: inferMediaContentType(normalizedKey),
      etag: `"${stat.size.toString(16)}-${Math.floor(stat.mtimeMs).toString(16)}"`,
      lastModified: stat.mtime,
    };
  }

  async downloadBuffer(normalizedKey: string): Promise<Buffer | null> {
    const localPath = this.resolveLocalPath(normalizedKey);
    if (!existsSync(localPath)) return null;
    return readFileSync(localPath);
  }

  async getStream(
    normalizedKey: string,
    range?: MediaByteRange,
    abortSignal?: AbortSignal,
  ): Promise<MediaBlobStreamResult | null> {
    const localPath = this.resolveLocalPath(normalizedKey);
    if (!existsSync(localPath)) return null;
    const stat = statSync(localPath);
    if (!stat.isFile()) return null;

    const etag = `"${stat.size.toString(16)}-${Math.floor(stat.mtimeMs).toString(16)}"`;
    const contentType = inferMediaContentType(normalizedKey);

    if (stat.size === 0) {
      return {
        stream: Readable.from([]),
        contentLength: 0,
        contentType,
        etag,
        lastModified: stat.mtime,
      };
    }

    const start = range?.offset ?? 0;
    const end =
      range?.count !== undefined
        ? Math.min(start + range.count - 1, stat.size - 1)
        : stat.size - 1;

    if (
      start < 0 ||
      start >= stat.size ||
      (range?.count !== undefined && range.count <= 0) ||
      end < start
    ) {
      return {
        stream: Readable.from([]),
        contentLength: 0,
        contentType,
        etag,
        lastModified: stat.mtime,
      };
    }

    if (abortSignal?.aborted) {
      const abortedStream = Readable.from([]);
      abortedStream.destroy();
      return {
        stream: abortedStream,
        contentLength: 0,
        contentType,
        etag,
        lastModified: stat.mtime,
      };
    }

    const stream = createReadStream(localPath, { start, end });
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
      contentLength: end - start + 1,
      contentType,
      etag,
      lastModified: stat.mtime,
    };
  }

  async listBlobs(
    prefixes: readonly string[],
  ): Promise<MediaManagedBlobEntry[]> {
    const root = resolve(backendMediaRoot());
    if (!existsSync(root)) {
      return [];
    }

    const seen = new Set<string>();
    const results: MediaManagedBlobEntry[] = [];

    const walkLocal = (dirPath: string, relPrefix: string): void => {
      if (!existsSync(dirPath)) return;
      const entries = readdirSync(dirPath, { withFileTypes: true });
      for (const entry of entries) {
        if (entry.name.startsWith('.')) continue;
        const fullPath = join(dirPath, entry.name);
        const relKey = relPrefix ? `${relPrefix}/${entry.name}` : entry.name;
        if (entry.isDirectory()) {
          walkLocal(fullPath, relKey);
        } else if (entry.isFile()) {
          const normalized = tryNormalizeBlobKey(relKey);
          if (!normalized || seen.has(normalized)) continue;
          seen.add(normalized);
          const stat = statSync(fullPath);
          results.push({
            key: normalized,
            size: stat.size,
            lastModified: stat.mtime,
          });
        }
      }
    };

    for (const rawPrefix of prefixes) {
      const cleanPrefix = rawPrefix.trim().replace(/^\/+|\/+$/g, '');
      if (!cleanPrefix) continue;
      walkLocal(resolve(root, cleanPrefix), cleanPrefix);
    }

    return results;
  }

  async deleteBlob(normalizedKey: string): Promise<boolean> {
    const localPath = this.resolveLocalPath(normalizedKey);
    if (!existsSync(localPath)) return false;
    try {
      unlinkSync(localPath);
      return true;
    } catch {
      return false;
    }
  }
}
