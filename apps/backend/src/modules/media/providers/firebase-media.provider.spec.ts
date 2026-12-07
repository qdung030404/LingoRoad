import { Logger, ServiceUnavailableException } from '@nestjs/common';
import { EventEmitter } from 'node:events';
import { PassThrough } from 'node:stream';
import { FirebaseMediaProvider } from './firebase-media.provider';

interface MockFileEntry {
  save: jest.Mock;
  exists: jest.Mock;
  getMetadata: jest.Mock;
  download: jest.Mock;
  createReadStream: jest.Mock;
  delete: jest.Mock;
}

function createProviderWithMockBucket(
  envValues: Record<string, string | undefined>,
) {
  const files = new Map<string, MockFileEntry>();
  const mockBucket = {
    name: 'lingoroad-test.firebasestorage.app',
    file: jest.fn((objectPath: string) => {
      let entry = files.get(objectPath);
      if (!entry) {
        entry = {
          save: jest.fn(async () => undefined),
          exists: jest.fn(async () => [true]),
          getMetadata: jest.fn(async () => [
            {
              size: '10',
              contentType: 'audio/wav',
              etag: '"fb-etag-1"',
              updated: '2026-12-05T10:00:00.000Z',
              metadata: { durationms: '45000', scope: 'learning' },
            },
          ]),
          download: jest.fn(async () => [Buffer.from('0123456789')]),
          createReadStream: jest.fn(() => {
            const stream = new PassThrough();
            process.nextTick(() => {
              stream.end(Buffer.from('0123456789'));
            });
            return stream;
          }),
          delete: jest.fn(async () => undefined),
        };
        files.set(objectPath, entry);
      }
      return entry;
    }),
    getFiles: jest.fn(async () => [[]]),
  };

  const logger = new Logger('FirebaseMediaProviderTest');
  const provider = new FirebaseMediaProvider((key) => envValues[key], logger);
  provider.setBucketForTesting(
    mockBucket as unknown as Parameters<
      FirebaseMediaProvider['setBucketForTesting']
    >[0],
  );

  return { provider, mockBucket, files };
}

describe('FirebaseMediaProvider', () => {
  it('normalizes gs:// bucket URIs and applies/strips FIREBASE_STORAGE_PREFIX', () => {
    const logger = new Logger('FirebaseMediaProviderTest');
    const provider = new FirebaseMediaProvider(
      (key) =>
        ({
          FIREBASE_STORAGE_BUCKET: 'gs://lingoroad-7fb29.firebasestorage.app/',
        })[key],
      logger,
    );

    expect(provider.isConfigured()).toBe(true);
    expect(provider.getBucketName()).toBe(
      'lingoroad-7fb29.firebasestorage.app',
    );
    expect(provider.getPrefix()).toBe('media');
    expect(provider.toObjectPath('vocabulary/abc.jpg')).toBe(
      'media/vocabulary/abc.jpg',
    );
    expect(provider.fromObjectPath('media/vocabulary/abc.jpg')).toBe(
      'vocabulary/abc.jpg',
    );

    const customPrefixProvider = new FirebaseMediaProvider(
      (key) =>
        ({
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
          FIREBASE_STORAGE_PREFIX: '/custom/root/',
        })[key],
      logger,
    );
    expect(customPrefixProvider.getPrefix()).toBe('custom/root');
    expect(customPrefixProvider.toObjectPath('placement/q1.wav')).toBe(
      'custom/root/placement/q1.wav',
    );
    expect(
      customPrefixProvider.fromObjectPath('custom/root/placement/q1.wav'),
    ).toBe('placement/q1.wav');

    const emptyPrefixProvider = new FirebaseMediaProvider(
      (key) =>
        ({
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
          FIREBASE_STORAGE_PREFIX: '',
        })[key],
      logger,
    );
    expect(emptyPrefixProvider.getPrefix()).toBe('');
    expect(emptyPrefixProvider.toObjectPath('vocabulary/a.png')).toBe(
      'vocabulary/a.png',
    );

    const partialEmailOnly = new FirebaseMediaProvider(
      (key) =>
        ({
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
          FIREBASE_CLIENT_EMAIL: 'svc@lingoroad.iam.gserviceaccount.com',
        })[key],
      logger,
    );
    expect(partialEmailOnly.isConfigured()).toBe(false);

    const partialKeyOnly = new FirebaseMediaProvider(
      (key) =>
        ({
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
          FIREBASE_PRIVATE_KEY: '-----BEGIN PRIVATE KEY-----\nabc\n-----END PRIVATE KEY-----',
        })[key],
      logger,
    );
    expect(partialKeyOnly.isConfigured()).toBe(false);
  });

  it('uploads buffer with contentType and metadata and returns firebase result', async () => {
    const { provider, mockBucket, files } = createProviderWithMockBucket({
      FIREBASE_STORAGE_BUCKET: 'lingoroad-test.firebasestorage.app',
    });

    const payload = Buffer.from('hello-firebase');
    const result = await provider.uploadBuffer(
      'vocabulary/item-1.png',
      payload,
      'image/png',
      { scope: 'vocabulary' },
    );

    expect(mockBucket.file).toHaveBeenCalledWith('media/vocabulary/item-1.png');
    const fileEntry = files.get('media/vocabulary/item-1.png');
    expect(fileEntry?.save).toHaveBeenCalledWith(payload, {
      resumable: false,
      contentType: 'image/png',
      metadata: {
        contentType: 'image/png',
        metadata: { scope: 'vocabulary' },
      },
    });
    expect(result).toEqual({
      key: 'vocabulary/item-1.png',
      url: '/media/vocabulary/item-1.png',
      blobUrl:
        'gs://lingoroad-test.firebasestorage.app/media/vocabulary/item-1.png',
      storage: 'firebase',
      size: payload.length,
    });
  });

  it('supports exists, getProperties, downloadBuffer, and returns null on 404', async () => {
    const { provider, mockBucket, files } = createProviderWithMockBucket({
      FIREBASE_STORAGE_BUCKET: 'lingoroad-test.firebasestorage.app',
    });

    expect(await provider.exists('learning/v1/track.wav')).toBe(true);
    const props = await provider.getProperties('learning/v1/track.wav');
    expect(props).toMatchObject({
      contentLength: 10,
      contentType: 'audio/wav',
      etag: '"fb-etag-1"',
      metadata: { durationms: '45000', scope: 'learning' },
    });
    expect(props?.lastModified).toBeInstanceOf(Date);

    const buf = await provider.downloadBuffer('learning/v1/track.wav');
    expect(buf?.toString()).toBe('0123456789');

    // Trigger 404 on a missing file
    mockBucket.file('media/learning/v1/missing.wav');
    const missingEntry = files.get('media/learning/v1/missing.wav')!;
    missingEntry.getMetadata.mockRejectedValueOnce({ code: 404 });
    missingEntry.download.mockRejectedValueOnce({ code: '404' });

    expect(await provider.getProperties('learning/v1/missing.wav')).toBeNull();
    expect(await provider.downloadBuffer('learning/v1/missing.wav')).toBeNull();
  });

  it('streams full content, inclusive byte ranges, 0-byte files, and handles abortSignal', async () => {
    const { provider, mockBucket, files } = createProviderWithMockBucket({
      FIREBASE_STORAGE_BUCKET: 'lingoroad-test.firebasestorage.app',
    });

    const ranged = await provider.getStream('learning/v1/track.wav', {
      offset: 2,
      count: 4,
    });
    const entry = files.get('media/learning/v1/track.wav')!;
    expect(entry.createReadStream).toHaveBeenCalledWith({ start: 2, end: 5 });
    expect(ranged?.contentLength).toBe(4);
    expect(ranged?.contentType).toBe('audio/wav');

    // 0-byte file returns empty stream without calling createReadStream
    mockBucket.file('media/learning/v1/empty.wav');
    const emptyEntry = files.get('media/learning/v1/empty.wav')!;
    emptyEntry.getMetadata.mockResolvedValueOnce([
      { size: '0', contentType: 'audio/wav' },
    ]);
    const emptyStream = await provider.getStream('learning/v1/empty.wav');
    expect(emptyStream?.contentLength).toBe(0);
    expect(emptyEntry.createReadStream).not.toHaveBeenCalled();

    // AbortSignal destroys active stream
    const fakeStream = new EventEmitter() as EventEmitter & {
      destroy: jest.Mock;
    };
    fakeStream.destroy = jest.fn();
    entry.createReadStream.mockReturnValueOnce(fakeStream);
    const controller = new AbortController();
    await provider.getStream('learning/v1/track.wav', undefined, controller.signal);
    controller.abort();
    expect(fakeStream.destroy).toHaveBeenCalledTimes(1);

    // Out-of-bounds range and pre-aborted signal avoid opening GCS stream
    const callsBefore = entry.createReadStream.mock.calls.length;
    const outOfBounds = await provider.getStream('learning/v1/track.wav', {
      offset: 50,
      count: 4,
    });
    expect(outOfBounds?.contentLength).toBe(0);

    const preAborted = new AbortController();
    preAborted.abort();
    const abortedStream = await provider.getStream(
      'learning/v1/track.wav',
      undefined,
      preAborted.signal,
    );
    expect(abortedStream?.contentLength).toBe(0);
    expect(entry.createReadStream).toHaveBeenCalledTimes(callsBefore);
  });

  it('lists blobs by prefix with relative keys and deletes blobs cleanly', async () => {
    const { provider, mockBucket, files } = createProviderWithMockBucket({
      FIREBASE_STORAGE_BUCKET: 'lingoroad-test.firebasestorage.app',
    });

    mockBucket.getFiles.mockResolvedValueOnce([
      [
        {
          name: 'media/learning/v1/a.wav',
          metadata: { size: '120', updated: '2026-12-05T08:00:00.000Z' },
        },
        {
          name: 'media/learning/v1/a.wav',
          metadata: { size: '120', updated: '2026-12-05T08:00:00.000Z' },
        },
      ],
    ] as never);

    const listed = await provider.listBlobs(['learning/v1/']);
    expect(mockBucket.getFiles).toHaveBeenCalledWith({
      prefix: 'media/learning/v1/',
    });
    expect(listed).toHaveLength(1);
    expect(listed[0]).toMatchObject({
      key: 'learning/v1/a.wav',
      size: 120,
    });

    expect(await provider.deleteBlob('learning/v1/a.wav')).toBe(true);
    const entry = files.get('media/learning/v1/a.wav')!;
    entry.delete.mockRejectedValueOnce({ code: 404 });
    expect(await provider.deleteBlob('learning/v1/a.wav')).toBe(false);

    entry.delete.mockRejectedValueOnce(new Error('Permission denied'));
    await expect(provider.deleteBlob('learning/v1/a.wav')).rejects.toThrow(
      ServiceUnavailableException,
    );
  });
});
