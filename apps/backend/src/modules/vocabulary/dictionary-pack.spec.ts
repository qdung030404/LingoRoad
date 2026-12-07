import { BadRequestException, HttpStatus, NotFoundException } from '@nestjs/common';
import { EventEmitter } from 'node:events';
import { PassThrough, Readable } from 'node:stream';
import { MediaStorageService } from '../media/media-storage.service';
import { DictionaryPackController } from './dictionary-pack.controller';
import { DictionaryPackService } from './dictionary-pack.service';

const VALID_SHA = 'a'.repeat(64);
const VALID_MANIFEST = {
  version: 'v1',
  schemaVersion: 1,
  filename: 'dictionary-en-vi-v1.db.gz',
  blobKey: 'dictionary/packs/dictionary-en-vi-v1.db.gz',
  compressedBytes: 12_000_000,
  uncompressedBytes: 32_000_000,
  sha256: VALID_SHA,
  wordCount: 126784,
  meaningCount: 218763,
  aliasCount: 14655,
  builtAt: '2026-12-07T12:00:00.000Z',
};

interface MockExpressRes extends PassThrough {
  headersSent: boolean;
  setHeader: jest.Mock;
  status: jest.Mock;
  getStatus: () => number;
  getHeaders: () => Record<string, string>;
  getBody: () => Buffer;
  isEnded: () => boolean;
}

function createMockRes(): MockExpressRes {
  const stream = new PassThrough();
  const headers: Record<string, string> = {};
  const chunks: Buffer[] = [];
  let statusCode = 200;
  let ended = false;
  stream.on('data', (c: Buffer) => chunks.push(c));
  const rawEnd = stream.end.bind(stream);
  const res = stream as unknown as MockExpressRes;
  res.headersSent = false;
  res.setHeader = jest.fn((k: string, v: string) => {
    headers[k.toLowerCase()] = v;
  });
  res.status = jest.fn((code: number) => {
    statusCode = code;
    res.headersSent = true;
    return res;
  });
  res.end = jest.fn((chunk?: Buffer | string) => {
    if (chunk) chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
    ended = true;
    rawEnd();
    return res;
  }) as unknown as MockExpressRes['end'];
  res.getStatus = () => statusCode;
  res.getHeaders = () => headers;
  res.getBody = () => Buffer.concat(chunks);
  res.isEnded = () => ended;
  return res;
}

describe('DictionaryPackService & DictionaryPackController', () => {
  let mediaStorage: jest.Mocked<Pick<MediaStorageService, 'downloadBuffer' | 'getBlobProperties' | 'getBlobStream'>>;
  let service: DictionaryPackService;
  let controller: DictionaryPackController;

  beforeEach(() => {
    mediaStorage = {
      downloadBuffer: jest.fn(),
      getBlobProperties: jest.fn(),
      getBlobStream: jest.fn(),
    };
    service = new DictionaryPackService(mediaStorage as unknown as MediaStorageService);
    controller = new DictionaryPackController(service);
  });

  it('loads, validates, and caches dictionary pack manifest', async () => {
    mediaStorage.downloadBuffer.mockResolvedValueOnce(
      Buffer.from(JSON.stringify(VALID_MANIFEST), 'utf8'),
    );

    const first = await controller.getManifest();
    expect(first.success).toBe(true);
    expect(first.data).toMatchObject({
      version: 'v1',
      filename: 'dictionary-en-vi-v1.db.gz',
      downloadUrl: '/media/dictionary/packs/dictionary-en-vi-v1.db.gz',
      sha256: VALID_SHA,
      wordCount: 126784,
    });

    const second = await service.getManifest();
    expect(second.version).toBe('v1');
    expect(mediaStorage.downloadBuffer).toHaveBeenCalledTimes(1);
  });

  it('throws NotFoundException when manifest is missing or malformed', async () => {
    mediaStorage.downloadBuffer.mockResolvedValueOnce(null);
    await expect(service.getManifest()).rejects.toThrow(NotFoundException);

    mediaStorage.downloadBuffer.mockResolvedValueOnce(
      Buffer.from(JSON.stringify({ version: 'v1', filename: '../evil.gz', sha256: 'bad' })),
    );
    await expect(service.getManifest()).rejects.toThrow(NotFoundException);
  });

  it('rejects invalid or traversal filenames on pack download', async () => {
    const req = Object.assign(new EventEmitter(), { headers: {} }) as any;
    const res = createMockRes() as any;

    await expect(controller.downloadPack('../secret.db.gz', req, res)).rejects.toThrow(
      BadRequestException,
    );
    await expect(controller.downloadPack('other.zip', req, res)).rejects.toThrow(
      BadRequestException,
    );
  });

  it('serves 304 Not Modified when ETag matches and supports HEAD', async () => {
    mediaStorage.getBlobProperties.mockResolvedValue({
      contentLength: 100,
      contentType: 'application/gzip',
      etag: '"v1-etag"',
    });

    const req304 = Object.assign(new EventEmitter(), {
      headers: { 'if-none-match': '"v1-etag"' },
    }) as any;
    const res304 = createMockRes();
    await controller.downloadPack('dictionary-en-vi-v1.db.gz', req304, res304 as any);
    expect(res304.getStatus()).toBe(HttpStatus.NOT_MODIFIED);
    expect(mediaStorage.getBlobStream).not.toHaveBeenCalled();

    const reqHead = Object.assign(new EventEmitter(), { headers: {} }) as any;
    const resHead = createMockRes();
    await controller.headPack('dictionary-en-vi-v1.db.gz', reqHead, resHead as any);
    expect(resHead.getStatus()).toBe(HttpStatus.OK);
    expect(resHead.getHeaders()['content-length']).toBe('100');
  });

  it('streams 206 Partial Content for valid HTTP Byte-Range requests', async () => {
    mediaStorage.getBlobProperties.mockResolvedValueOnce({
      contentLength: 10,
      contentType: 'application/gzip',
      etag: '"abc"',
    });
    mediaStorage.getBlobStream.mockResolvedValueOnce({
      stream: Readable.from([Buffer.from('2345')]),
      contentLength: 4,
      contentType: 'application/gzip',
    });

    const req = Object.assign(new EventEmitter(), {
      headers: { range: 'bytes=2-5' },
    }) as any;
    const res = createMockRes();

    await controller.downloadPack('dictionary-en-vi-v1.db.gz', req, res as any);
    await new Promise<void>((resolve) => res.once('finish', resolve));

    expect(res.getStatus()).toBe(HttpStatus.PARTIAL_CONTENT);
    expect(res.getHeaders()['content-range']).toBe('bytes 2-5/10');
    expect(res.getHeaders()['content-length']).toBe('4');
    expect(res.getBody().toString('utf8')).toBe('2345');
    expect(mediaStorage.getBlobStream).toHaveBeenCalledWith(
      'dictionary/packs/dictionary-en-vi-v1.db.gz',
      { offset: 2, count: 4 },
      expect.any(AbortSignal),
    );
  });
});
