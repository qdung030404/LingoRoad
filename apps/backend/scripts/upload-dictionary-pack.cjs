#!/usr/bin/env node
'use strict';

/**
 * Tải gói từ điển ngoại tuyến (dictionary-en-vi-<version>.db.gz + manifest.json)
 * lên Private Container Azure Blob Storage (dùng AZURE_STORAGE_CONNECTION_STRING
 * hoặc AZURE_STORAGE_ACCOUNT_NAME + DefaultAzureCredential).
 *
 * Usage:
 *   node apps/backend/scripts/upload-dictionary-pack.cjs [--dir <packsDir>]
 */

const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
require('dotenv').config({ path: path.resolve(__dirname, '..', '.env') });
const { DefaultAzureCredential } = require('@azure/identity');
const { BlobServiceClient } = require('@azure/storage-blob');

function parseDir(argv) {
  let dir = path.resolve(__dirname, '..', 'media', 'dictionary', 'packs');
  for (let i = 0; i < argv.length; i += 1) {
    if (argv[i] === '--dir' && argv[i + 1]) {
      dir = path.resolve(process.cwd(), argv[i + 1].trim());
      i += 1;
    } else if (argv[i].startsWith('--dir=')) {
      dir = path.resolve(process.cwd(), argv[i].slice('--dir='.length).trim());
    }
  }
  return dir;
}

function createContainerClient() {
  const containerName = process.env.AZURE_STORAGE_CONTAINER_NAME?.trim() || 'media';
  const connStr = process.env.AZURE_STORAGE_CONNECTION_STRING?.trim();
  if (connStr) {
    return BlobServiceClient.fromConnectionString(connStr).getContainerClient(containerName);
  }
  const accountName = process.env.AZURE_STORAGE_ACCOUNT_NAME?.trim();
  if (accountName && /^[a-zA-Z0-9-]+$/.test(accountName)) {
    return new BlobServiceClient(
      `https://${accountName}.blob.core.windows.net`,
      new DefaultAzureCredential(),
    ).getContainerClient(containerName);
  }
  throw new Error(
    'Thiếu cấu hình Azure Blob Storage. Cần AZURE_STORAGE_CONNECTION_STRING hoặc AZURE_STORAGE_ACCOUNT_NAME.',
  );
}

async function main() {
  const packsDir = parseDir(process.argv.slice(2));
  const manifestPath = path.join(packsDir, 'manifest.json');
  if (!fs.existsSync(manifestPath)) {
    throw new Error(
      `Không tìm thấy ${manifestPath}. Hãy chạy "npm run dict:build-pack --workspace=apps/backend" trước.`,
    );
  }

  const manifestRaw = fs.readFileSync(manifestPath, 'utf8');
  const manifest = JSON.parse(manifestRaw);
  const filename = String(manifest.filename || '').trim();
  if (!/^dictionary-en-vi-v[0-9]+(?:\.[0-9]+)*\.db\.gz$/.test(filename)) {
    throw new Error(`Tên tệp trong manifest không hợp lệ: "${filename}"`);
  }

  const packPath = path.join(packsDir, filename);
  if (!fs.existsSync(packPath)) {
    throw new Error(`Không tìm thấy tệp gói từ điển: ${packPath}`);
  }

  const packBuffer = fs.readFileSync(packPath);
  const actualSha256 = crypto.createHash('sha256').update(packBuffer).digest('hex');
  if (actualSha256.toLowerCase() !== String(manifest.sha256 || '').toLowerCase()) {
    throw new Error(
      `SHA-256 không khớp (manifest=${manifest.sha256}, actual=${actualSha256}). Hãy build lại gói.`,
    );
  }

  const containerClient = createContainerClient();
  await containerClient.createIfNotExists();

  const packKey = `dictionary/packs/${filename}`;
  const manifestKey = 'dictionary/packs/manifest.json';

  // Upload tệp gói trước, sau đó mới cập nhật manifest.json để đảm bảo tính nguyên tử logic cho client.
  console.log(`Đang tải ${packKey} (${(packBuffer.length / 1048576).toFixed(2)} MB)...`);
  await containerClient.getBlockBlobClient(packKey).uploadData(packBuffer, {
    blobHTTPHeaders: {
      blobContentType: 'application/gzip',
      blobCacheControl: 'public, max-age=31536000, immutable',
    },
    metadata: {
      version: String(manifest.version || 'v1'),
      sha256: actualSha256,
    },
  });

  console.log(`Đang cập nhật ${manifestKey}...`);
  const manifestBuffer = Buffer.from(manifestRaw, 'utf8');
  await containerClient.getBlockBlobClient(manifestKey).uploadData(manifestBuffer, {
    blobHTTPHeaders: {
      blobContentType: 'application/json; charset=utf-8',
      blobCacheControl: 'public, max-age=300',
    },
  });

  console.log(`Hoàn tất tải gói từ điển ${manifest.version} lên Azure Blob Storage.`);
}

main().catch((err) => {
  console.error(err instanceof Error ? err.message : String(err));
  process.exit(1);
});
