import { Response } from 'express';

export const LEARNING_IMAGE_FILENAME_REGEX =
  /^[a-z0-9-]+\.(?:jpg|jpeg|png|webp|svg)$/;
export const LEARNING_AUDIO_FILENAME_REGEX = /^[a-z0-9]+(?:-[a-z0-9]+)*\.wav$/;
export const PLACEMENT_AUDIO_FILENAME_REGEX = /^[a-zA-Z0-9._-]+\.wav$/;
export const VOCABULARY_IMAGE_FILENAME_REGEX =
  /^[a-z0-9-]+\.(?:jpg|jpeg|png|webp|gif)$/;

export type ParsedByteRange =
  | { kind: 'none' }
  | { kind: 'invalid' }
  | { kind: 'valid'; start: number; end: number };

export function parseByteRange(
  rangeHeader: string | undefined,
  totalLength: number,
): ParsedByteRange {
  if (!rangeHeader) return { kind: 'none' };
  const trimmed = rangeHeader.trim();
  if (!trimmed) return { kind: 'none' };

  const match = /^bytes=(\d*)-(\d*)$/i.exec(trimmed);
  if (!match) return { kind: 'invalid' };

  const [, startStr, endStr] = match;
  if (!startStr && !endStr) return { kind: 'invalid' };
  if (totalLength <= 0) return { kind: 'invalid' };

  if (!startStr && endStr) {
    const suffixLength = Number.parseInt(endStr, 10);
    if (!Number.isSafeInteger(suffixLength) || suffixLength <= 0) {
      return { kind: 'invalid' };
    }
    const start = Math.max(0, totalLength - suffixLength);
    return { kind: 'valid', start, end: totalLength - 1 };
  }

  const start = Number.parseInt(startStr, 10);
  if (!Number.isSafeInteger(start) || start < 0 || start >= totalLength) {
    return { kind: 'invalid' };
  }

  if (!endStr) {
    return { kind: 'valid', start, end: totalLength - 1 };
  }

  const parsedEnd = Number.parseInt(endStr, 10);
  if (!Number.isSafeInteger(parsedEnd) || parsedEnd < start) {
    return { kind: 'invalid' };
  }

  return { kind: 'valid', start, end: Math.min(parsedEnd, totalLength - 1) };
}

export function etagMatches(
  ifNoneMatch: string | undefined,
  etag: string | undefined,
): boolean {
  if (!ifNoneMatch || !etag) return false;
  const trimmed = ifNoneMatch.trim();
  if (trimmed === '*') return true;
  const stripWeak = (value: string): string =>
    value.trim().replace(/^W\//i, '');
  const target = stripWeak(etag);
  return trimmed.split(',').some((candidate) => stripWeak(candidate) === target);
}

export function setMediaSecurityAndCacheHeaders(
  res: Response,
  contentType: string,
  etag?: string,
  lastModified?: Date,
): void {
  res.setHeader('Content-Type', contentType);
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin');
  res.setHeader('Content-Disposition', 'inline');
  res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
  res.setHeader('Accept-Ranges', 'bytes');
  if (contentType === 'image/svg+xml') {
    res.setHeader('Content-Security-Policy', "default-src 'none'; sandbox");
  }
  if (etag) {
    res.setHeader('ETag', etag);
  }
  if (lastModified) {
    res.setHeader('Last-Modified', lastModified.toUTCString());
  }
}
