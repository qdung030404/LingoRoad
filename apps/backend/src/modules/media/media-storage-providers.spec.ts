import { ServiceUnavailableException } from '@nestjs/common';
import { HealthController } from '../../health.controller';
import { PrismaService } from '../prisma/prisma.service';
import { MediaStorageService } from './media-storage.service';
import {
  buildMono16kWav,
  makeConfig,
  makeListeningContent,
} from './media-storage.test-helpers';
import { AzureMediaProvider } from './providers/azure-media.provider';
import { LocalMediaProvider } from './providers/local-media.provider';

describe('MediaStorage Providers & HealthController', () => {
  describe('HealthController', () => {
    it('returns service, version, storage, database, schema, and timestamp', async () => {
      const prisma = {
        $queryRaw: jest.fn(async () => [{ ok: 1 }]),
      } as unknown as PrismaService;
      const config = makeConfig({ APP_VERSION: '2.4.1' });
      const azureStorage = new MediaStorageService(
        makeConfig({ AZURE_STORAGE_ACCOUNT_NAME: 'lingoroadprod' }),
      );

      const controller = new HealthController(prisma, config, azureStorage);
      const result = await controller.health();

      expect(result.success).toBe(true);
      expect(result.data).toMatchObject({
        status: 'ok',
        service: 'backend',
        version: '2.4.1',
        storage: 'azure',
        database: 'ready',
        schema: 'ready',
      });
      expect(typeof result.data.timestamp).toBe('string');
      expect(Number.isNaN(Date.parse(result.data.timestamp))).toBe(false);

      // Defaults when ConfigService / MediaStorageService omitted
      const prevVersion = process.env.APP_VERSION;
      delete process.env.APP_VERSION;
      try {
        const defaultController = new HealthController(prisma);
        const defaultRes = await defaultController.health();
        expect(defaultRes.data).toMatchObject({
          status: 'ok',
          service: 'backend',
          version: '1.0.0',
          storage: 'local',
        });
      } finally {
        if (prevVersion !== undefined) {
          process.env.APP_VERSION = prevVersion;
        }
      }
    });

    it('reports storage: "firebase" when Firebase Storage is active', async () => {
      const prisma = {
        $queryRaw: jest.fn(async () => [{ ok: 1 }]),
      } as unknown as PrismaService;
      const config = makeConfig({ APP_VERSION: '2.5.0' });
      const firebaseStorage = new MediaStorageService(
        makeConfig({
          MEDIA_STORAGE_PROVIDER: 'firebase',
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
        }),
      );

      const controller = new HealthController(prisma, config, firebaseStorage);
      const result = await controller.health();
      expect(result.data).toMatchObject({
        status: 'ok',
        service: 'backend',
        version: '2.5.0',
        storage: 'firebase',
      });
    });
  });

  describe('Provider Selection (auto | firebase | azure | local)', () => {
    it('auto mode prioritizes firebase -> azure -> local and explicit provider overrides auto', () => {
      const autoFirebase = new MediaStorageService(
        makeConfig({
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
          AZURE_STORAGE_ACCOUNT_NAME: 'lingoroadprod',
        }),
      );
      expect(autoFirebase.providerSetting()).toBe('auto');
      expect(autoFirebase.isFirebaseConfigured()).toBe(true);
      expect(autoFirebase.isAzureConfigured()).toBe(true);
      expect(autoFirebase.isCloudConfigured()).toBe(true);
      expect(autoFirebase.storageMode()).toBe('firebase');

      const explicitAzure = new MediaStorageService(
        makeConfig({
          MEDIA_STORAGE_PROVIDER: 'azure',
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
          AZURE_STORAGE_ACCOUNT_NAME: 'lingoroadprod',
        }),
      );
      expect(explicitAzure.providerSetting()).toBe('azure');
      expect(explicitAzure.storageMode()).toBe('azure');

      const explicitLocal = new MediaStorageService(
        makeConfig({
          MEDIA_STORAGE_PROVIDER: 'local',
          FIREBASE_STORAGE_BUCKET: 'lingoroad-7fb29.firebasestorage.app',
        }),
      );
      expect(explicitLocal.providerSetting()).toBe('local');
      expect(explicitLocal.storageMode()).toBe('local');
    });

    it('fails closed with 503 MEDIA_STORAGE_UNAVAILABLE when MEDIA_STORAGE_PROVIDER=firebase lacks bucket', async () => {
      const misconfigured = new MediaStorageService(
        makeConfig({
          MEDIA_STORAGE_PROVIDER: 'firebase',
        }),
      );
      expect(misconfigured.storageMode()).toBe('firebase');
      expect(misconfigured.isFirebaseConfigured()).toBe(false);

      await expect(
        misconfigured.uploadBuffer(
          'vocabulary/fail.png',
          Buffer.from([0x89, 0x50, 0x4e, 0x47]),
          'image/png',
        ),
      ).rejects.toMatchObject({
        response: expect.objectContaining({ code: 'MEDIA_STORAGE_UNAVAILABLE' }),
      });
    });

    it('verifies listening audio via Firebase bucket metadata and fallback buffer download', async () => {
      const svc = new MediaStorageService(
        makeConfig({
          MEDIA_STORAGE_PROVIDER: 'firebase',
          FIREBASE_STORAGE_BUCKET: 'lingoroad-test.firebasestorage.app',
        }),
      );
      const mockFile = {
        getMetadata: jest.fn(async () => [
          {
            size: '100',
            contentType: 'audio/wav',
            etag: '"fb-etag"',
            updated: '2026-12-05T10:00:00.000Z',
            metadata: { durationms: '45000' },
          },
        ]),
        download: jest.fn(async () => [buildMono16kWav(45)]),
      };
      svc.setFirebaseBucketForTesting({
        name: 'lingoroad-test.firebasestorage.app',
        file: jest.fn(() => mockFile),
      } as unknown as Parameters<
        MediaStorageService['setFirebaseBucketForTesting']
      >[0]);

      const content = makeListeningContent(
        '/media/learning/v1/firebase-track.wav',
        45000,
      );
      await expect(
        svc.verifyListeningAudio(content, '/non-existent-media-root'),
      ).resolves.toBeUndefined();
      expect(mockFile.getMetadata).toHaveBeenCalledTimes(1);
      expect(mockFile.download).not.toHaveBeenCalled();

      // Fallback download when metadata lacks durationms
      mockFile.getMetadata.mockResolvedValueOnce([
        {
          size: '100',
          contentType: 'audio/wav',
          etag: '"fb-etag-2"',
          updated: '2026-12-05T10:00:00.000Z',
          metadata: {},
        },
      ] as never);
      const contentFallback = makeListeningContent(
        '/media/learning/v1/firebase-fallback.wav',
        45000,
      );
      await expect(
        svc.verifyListeningAudio(contentFallback, '/non-existent-media-root'),
      ).resolves.toBeUndefined();
      expect(mockFile.download).toHaveBeenCalledTimes(1);
    });
  });

  describe('LocalMediaProvider edge cases', () => {
    it('guards out-of-bounds ranges and honors pre-aborted AbortSignal safely', async () => {
      const provider = new LocalMediaProvider();
      const key = `vocabulary/local-edge-${Date.now()}.png`;
      await provider.uploadBuffer(key, Buffer.from('0123456789'), 'image/png');
      try {
        const outOfBounds = await provider.getStream(key, { offset: 99, count: 5 });
        expect(outOfBounds?.contentLength).toBe(0);

        const controller = new AbortController();
        controller.abort();
        const aborted = await provider.getStream(key, undefined, controller.signal);
        expect(aborted?.contentLength).toBe(0);
      } finally {
        await provider.deleteBlob(key);
      }
    });
  });

  describe('AzureMediaProvider error handling', () => {
    it('returns null on 404 and throws ServiceUnavailableException on non-404 downloadBuffer errors', async () => {
      const provider = new AzureMediaProvider(
        () => undefined,
        { error: jest.fn(), warn: jest.fn() } as never,
      );
      const downloadToBuffer = jest
        .fn()
        .mockRejectedValueOnce({ statusCode: 404 })
        .mockRejectedValueOnce(new Error('Azure timeout'));
      provider.containerClient = {
        getBlockBlobClient: jest.fn(() => ({ downloadToBuffer })),
      } as never;

      await expect(
        provider.downloadBuffer('learning/v1/missing.wav'),
      ).resolves.toBeNull();
      await expect(
        provider.downloadBuffer('learning/v1/fail.wav'),
      ).rejects.toThrow(ServiceUnavailableException);
    });
  });
});
