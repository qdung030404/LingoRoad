import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import {
  MediaBlobProperties,
  MediaBlobStreamResult,
  MediaByteRange,
  MediaStorageService,
} from '../media/media-storage.service';

export const DICTIONARY_PACK_FILENAME_REGEX =
  /^dictionary-en-vi-v[0-9]+(?:\.[0-9]+)*\.db\.gz$/;
const MANIFEST_BLOB_KEY = 'dictionary/packs/manifest.json';
const SHA256_HEX_REGEX = /^[a-f0-9]{64}$/i;
const MANIFEST_CACHE_TTL_MS = 5 * 60 * 1000;

export interface DictionaryPackManifest {
  version: string;
  schemaVersion: number;
  filename: string;
  blobKey: string;
  downloadUrl: string;
  compressedBytes: number;
  uncompressedBytes: number;
  sha256: string;
  wordCount: number;
  meaningCount: number;
  aliasCount: number;
  builtAt: string;
  attribution?: {
    name: string;
    sourceUrl: string;
    licenseUrl: string;
  };
}

@Injectable()
export class DictionaryPackService {
  private readonly logger = new Logger(DictionaryPackService.name);
  private manifestCache: {
    value: DictionaryPackManifest;
    expiresAt: number;
  } | null = null;

  constructor(private readonly mediaStorage: MediaStorageService) {}

  invalidateCache(): void {
    this.manifestCache = null;
  }

  async getManifest(): Promise<DictionaryPackManifest> {
    if (this.manifestCache && this.manifestCache.expiresAt > Date.now()) {
      return this.manifestCache.value;
    }

    const buffer = await this.mediaStorage.downloadBuffer(MANIFEST_BLOB_KEY);
    if (!buffer || buffer.length === 0) {
      throw new NotFoundException({
        code: 'DICTIONARY_PACK_UNAVAILABLE',
        message: 'Gói từ điển ngoại tuyến hiện chưa sẵn sàng trên máy chủ.',
      });
    }

    const parsed = this.parseManifest(buffer);
    this.manifestCache = {
      value: parsed,
      expiresAt: Date.now() + MANIFEST_CACHE_TTL_MS,
    };
    return parsed;
  }

  async getPackProperties(
    filename: string,
  ): Promise<MediaBlobProperties | null> {
    return this.mediaStorage.getBlobProperties(`dictionary/packs/${filename}`);
  }

  async getPackStream(
    filename: string,
    range?: MediaByteRange,
    abortSignal?: AbortSignal,
  ): Promise<MediaBlobStreamResult | null> {
    return this.mediaStorage.getBlobStream(
      `dictionary/packs/${filename}`,
      range,
      abortSignal,
    );
  }

  private parseManifest(buffer: Buffer): DictionaryPackManifest {
    let raw: Record<string, unknown>;
    try {
      const json = JSON.parse(buffer.toString('utf8'));
      if (!json || typeof json !== 'object' || Array.isArray(json)) {
        throw new Error('Manifest is not a JSON object');
      }
      raw = json as Record<string, unknown>;
    } catch (err) {
      this.logger.warn(
        `Manifest từ điển không hợp lệ: ${err instanceof Error ? err.message : String(err)}`,
      );
      throw new NotFoundException({
        code: 'DICTIONARY_PACK_UNAVAILABLE',
        message: 'Dữ liệu gói từ điển trên máy chủ không hợp lệ.',
      });
    }

    const version = typeof raw.version === 'string' ? raw.version.trim() : '';
    const filename =
      typeof raw.filename === 'string' ? raw.filename.trim() : '';
    const sha256 =
      typeof raw.sha256 === 'string' ? raw.sha256.trim().toLowerCase() : '';
    const compressedBytes = Number(raw.compressedBytes);
    const uncompressedBytes = Number(raw.uncompressedBytes);
    const schemaVersion = Number(raw.schemaVersion ?? 1);
    const wordCount = Number(raw.wordCount ?? 0);
    const meaningCount = Number(raw.meaningCount ?? 0);
    const aliasCount = Number(raw.aliasCount ?? 0);
    const builtAt =
      typeof raw.builtAt === 'string'
        ? raw.builtAt.trim()
        : new Date(0).toISOString();

    if (
      !version ||
      !DICTIONARY_PACK_FILENAME_REGEX.test(filename) ||
      !SHA256_HEX_REGEX.test(sha256) ||
      !Number.isSafeInteger(compressedBytes) ||
      compressedBytes <= 0 ||
      !Number.isSafeInteger(uncompressedBytes) ||
      uncompressedBytes <= 0
    ) {
      this.logger.warn('Manifest từ điển thiếu trường bắt buộc hoặc sai định dạng.');
      throw new NotFoundException({
        code: 'DICTIONARY_PACK_UNAVAILABLE',
        message: 'Thông tin gói từ điển trên máy chủ chưa hợp lệ.',
      });
    }

    const attrRaw =
      raw.attribution && typeof raw.attribution === 'object'
        ? (raw.attribution as Record<string, unknown>)
        : null;
    const attribution =
      attrRaw &&
      typeof attrRaw.name === 'string' &&
      typeof attrRaw.sourceUrl === 'string' &&
      typeof attrRaw.licenseUrl === 'string'
        ? {
            name: attrRaw.name,
            sourceUrl: attrRaw.sourceUrl,
            licenseUrl: attrRaw.licenseUrl,
          }
        : undefined;

    return {
      version,
      schemaVersion: Number.isInteger(schemaVersion) && schemaVersion > 0 ? schemaVersion : 1,
      filename,
      blobKey: `dictionary/packs/${filename}`,
      downloadUrl: `/media/dictionary/packs/${filename}`,
      compressedBytes,
      uncompressedBytes,
      sha256,
      wordCount: Number.isFinite(wordCount) ? wordCount : 0,
      meaningCount: Number.isFinite(meaningCount) ? meaningCount : 0,
      aliasCount: Number.isFinite(aliasCount) ? aliasCount : 0,
      builtAt,
      ...(attribution ? { attribution } : {}),
    };
  }
}
