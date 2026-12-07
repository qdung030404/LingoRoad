import { Logger, ServiceUnavailableException } from '@nestjs/common';
import { DefaultAzureCredential } from '@azure/identity';
import { BlobServiceClient, ContainerClient } from '@azure/storage-blob';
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

function isAzureNotFoundError(err: unknown): boolean {
  if (!err || typeof err !== 'object') return false;
  const candidate = err as {
    statusCode?: number;
    code?: string;
    details?: { errorCode?: string };
  };
  return (
    candidate.statusCode === 404 ||
    candidate.code === 'BlobNotFound' ||
    candidate.details?.errorCode === 'BlobNotFound'
  );
}

export class AzureMediaProvider implements MediaStorageDriver {
  readonly mode = 'azure' as const;
  private blobServiceClient?: BlobServiceClient;
  containerClient?: ContainerClient;
  private containerInitialized = false;

  constructor(
    private readonly getEnv: (key: string) => string | undefined,
    private readonly logger: Logger,
  ) {
    this.initClients();
  }

  private getContainerName(): string {
    return this.getEnv('AZURE_STORAGE_CONTAINER_NAME')?.trim() || 'media';
  }

  isConfigured(): boolean {
    const connStr = this.getEnv('AZURE_STORAGE_CONNECTION_STRING')?.trim();
    const accountName = this.getEnv('AZURE_STORAGE_ACCOUNT_NAME')?.trim();
    return Boolean(connStr || accountName);
  }

  private initClients(): ContainerClient | undefined {
    if (this.containerClient) {
      return this.containerClient;
    }

    const connStr = this.getEnv('AZURE_STORAGE_CONNECTION_STRING')?.trim();
    const accountName = this.getEnv('AZURE_STORAGE_ACCOUNT_NAME')?.trim();
    const containerName = this.getContainerName();

    if (connStr) {
      try {
        this.blobServiceClient =
          BlobServiceClient.fromConnectionString(connStr);
        this.containerClient =
          this.blobServiceClient.getContainerClient(containerName);
        return this.containerClient;
      } catch (err) {
        this.logger.error(
          `Lỗi khởi tạo Azure Blob từ connection string: ${
            err instanceof Error ? err.message : String(err)
          }`,
        );
        return undefined;
      }
    }

    if (accountName) {
      if (!/^[a-zA-Z0-9-]+$/.test(accountName)) {
        this.logger.error('AZURE_STORAGE_ACCOUNT_NAME không hợp lệ.');
        return undefined;
      }
      try {
        const accountUrl = `https://${accountName}.blob.core.windows.net`;
        this.blobServiceClient = new BlobServiceClient(
          accountUrl,
          new DefaultAzureCredential(),
        );
        this.containerClient =
          this.blobServiceClient.getContainerClient(containerName);
        return this.containerClient;
      } catch (err) {
        this.logger.error(
          `Lỗi khởi tạo Azure Blob với DefaultAzureCredential: ${
            err instanceof Error ? err.message : String(err)
          }`,
        );
        return undefined;
      }
    }

    return undefined;
  }

  async onModuleInit(): Promise<void> {
    const client = this.initClients();
    if (client && !this.containerInitialized) {
      try {
        // Luôn tạo private container (không truyền { access: 'blob' }).
        await client.createIfNotExists();
        this.containerInitialized = true;
      } catch (err) {
        this.logger.warn(
          `Không thể khởi tạo private container Azure Blob lúc khởi động: ${
            err instanceof Error ? err.message : String(err)
          }`,
        );
      }
    }
  }

  async uploadBuffer(
    normalizedKey: string,
    buffer: Buffer,
    contentType: string,
    metadata?: Record<string, string>,
  ): Promise<MediaUploadResult> {
    const client = this.initClients();
    if (!client) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể kết nối dịch vụ lưu trữ Azure Blob.',
      });
    }

    try {
      if (!this.containerInitialized) {
        await client.createIfNotExists();
        this.containerInitialized = true;
      }
      const blockBlobClient = client.getBlockBlobClient(normalizedKey);
      await blockBlobClient.uploadData(buffer, {
        blobHTTPHeaders: {
          blobContentType: contentType,
        },
        ...(metadata ? { metadata } : {}),
      });
      return {
        key: normalizedKey,
        url: `/media/${normalizedKey}`,
        blobUrl: blockBlobClient.url,
        storage: 'azure',
        size: buffer.length,
      };
    } catch (err) {
      this.logger.error(
        `Lỗi upload Azure Blob (${normalizedKey}): ${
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
    const client = this.initClients();
    if (!client) {
      return false;
    }

    try {
      return await client.getBlockBlobClient(normalizedKey).exists();
    } catch (err) {
      this.logger.warn(
        `Không thể kiểm tra tồn tại Blob (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      return false;
    }
  }

  async getProperties(
    normalizedKey: string,
  ): Promise<MediaBlobProperties | null> {
    const client = this.initClients();
    if (!client) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể kết nối dịch vụ lưu trữ media.',
      });
    }

    try {
      const props = await client
        .getBlockBlobClient(normalizedKey)
        .getProperties();
      return {
        contentLength: props.contentLength ?? 0,
        contentType: props.contentType || inferMediaContentType(normalizedKey),
        etag: props.etag,
        lastModified: props.lastModified,
        metadata: props.metadata,
      };
    } catch (err) {
      if (isAzureNotFoundError(err)) {
        return null;
      }
      this.logger.error(
        `Lỗi đọc thuộc tính Blob (${normalizedKey}): ${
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
    const client = this.initClients();
    if (!client) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Azure Blob Storage client is unavailable.',
      });
    }

    try {
      return await client.getBlockBlobClient(normalizedKey).downloadToBuffer();
    } catch (err) {
      if (isAzureNotFoundError(err)) {
        return null;
      }
      this.logger.error(
        `Lỗi tải buffer Azure Blob (${normalizedKey}): ${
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
    const client = this.initClients();
    if (!client) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể kết nối dịch vụ lưu trữ media.',
      });
    }

    try {
      const response = await client
        .getBlockBlobClient(normalizedKey)
        .download(
          range?.offset ?? 0,
          range?.count,
          abortSignal ? { abortSignal } : undefined,
        );
      if (!response.readableStreamBody) {
        throw new ServiceUnavailableException({
          code: 'MEDIA_STORAGE_UNAVAILABLE',
          message: 'Không thể đọc luồng dữ liệu media.',
        });
      }
      return {
        stream: response.readableStreamBody,
        contentLength: response.contentLength,
        contentType:
          response.contentType || inferMediaContentType(normalizedKey),
        etag: response.etag,
        lastModified: response.lastModified,
      };
    } catch (err) {
      if (err instanceof ServiceUnavailableException) throw err;
      if (isAzureNotFoundError(err)) {
        return null;
      }
      this.logger.error(
        `Lỗi đọc luồng Blob (${normalizedKey}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Dịch vụ lưu trữ media tạm thời không khả dụng.',
      });
    }
  }

  async listBlobs(
    prefixes: readonly string[],
  ): Promise<MediaManagedBlobEntry[]> {
    const client = this.initClients();
    if (!client) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể kết nối dịch vụ lưu trữ media.',
      });
    }

    const seen = new Set<string>();
    const results: MediaManagedBlobEntry[] = [];

    try {
      for (const rawPrefix of prefixes) {
        const cleanPrefix = rawPrefix.trim().replace(/^\/+/, '');
        if (!cleanPrefix) continue;
        for await (const blob of client.listBlobsFlat({ prefix: cleanPrefix })) {
          const normalized = tryNormalizeBlobKey(blob.name);
          if (!normalized || seen.has(normalized)) continue;
          seen.add(normalized);
          results.push({
            key: normalized,
            size: blob.properties.contentLength ?? 0,
            lastModified: blob.properties.lastModified ?? null,
          });
        }
      }
      return results;
    } catch (err) {
      if (err instanceof ServiceUnavailableException) throw err;
      this.logger.error(
        `Lỗi liệt kê danh sách Blob: ${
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
    const client = this.initClients();
    if (!client) {
      throw new ServiceUnavailableException({
        code: 'MEDIA_STORAGE_UNAVAILABLE',
        message: 'Không thể kết nối dịch vụ lưu trữ media.',
      });
    }

    try {
      const res = await client
        .getBlockBlobClient(normalizedKey)
        .deleteIfExists();
      return Boolean(res.succeeded);
    } catch (err) {
      if (isAzureNotFoundError(err)) return false;
      this.logger.error(
        `Lỗi xoá Blob (${normalizedKey}): ${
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
