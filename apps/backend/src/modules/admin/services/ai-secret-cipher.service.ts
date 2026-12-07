import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  createCipheriv,
  createDecipheriv,
  createHash,
  randomBytes,
} from 'node:crypto';

const CIPHER_PREFIX = 'v1';
const ALGORITHM = 'aes-256-gcm';
const IV_LENGTH_BYTES = 12;
const AUTH_TAG_LENGTH_BYTES = 16;

export interface EncryptedSecretResult {
  encrypted: string;
  last4: string;
}

@Injectable()
export class AiSecretCipherService {
  private readonly logger = new Logger(AiSecretCipherService.name);
  private readonly derivedKey: Buffer;
  private readonly dedicatedKeyConfigured: boolean;

  constructor(private readonly configService: ConfigService) {
    const dedicated = this.configService
      .get<string>('AI_CONFIG_ENCRYPTION_KEY')
      ?.trim();
    const jwtSecret = this.configService.get<string>('JWT_SECRET')?.trim();
    const nodeEnv = this.configService.get<string>('NODE_ENV');
    if (nodeEnv === 'production' && !dedicated && !jwtSecret) {
      throw new Error(
        'AI_CONFIG_ENCRYPTION_KEY or JWT_SECRET must be set in production for AI secret encryption.',
      );
    }
    const rawSecret =
      dedicated || jwtSecret || 'lingoroad-dev-fallback-ai-cipher-key';

    this.dedicatedKeyConfigured = Boolean(dedicated);
    if (!dedicated) {
      if (nodeEnv === 'production') {
        this.logger.warn(
          'AI_CONFIG_ENCRYPTION_KEY is not set in production; falling back to JWT_SECRET for AI secret encryption.',
        );
      } else {
        this.logger.warn(
          'AI_CONFIG_ENCRYPTION_KEY is not set; using fallback key for local development.',
        );
      }
    }

    this.derivedKey = createHash('sha256')
      .update(`lingoroad-ai-config:${rawSecret}`, 'utf8')
      .digest();
  }

  isUsingDedicatedKey(): boolean {
    return this.dedicatedKeyConfigured;
  }

  encrypt(plaintext: string): EncryptedSecretResult {
    const trimmed = plaintext.trim();
    const iv = randomBytes(IV_LENGTH_BYTES);
    const cipher = createCipheriv(ALGORITHM, this.derivedKey, iv);
    const ciphertext = Buffer.concat([
      cipher.update(trimmed, 'utf8'),
      cipher.final(),
    ]);
    const authTag = cipher.getAuthTag();
    const encrypted = [
      CIPHER_PREFIX,
      iv.toString('base64'),
      authTag.toString('base64'),
      ciphertext.toString('base64'),
    ].join(':');

    const last4 = trimmed.length >= 4 ? trimmed.slice(-4) : trimmed;
    return { encrypted, last4 };
  }

  decrypt(payload: string): string {
    const parts = payload.split(':');
    if (parts.length !== 4 || parts[0] !== CIPHER_PREFIX) {
      throw new Error('Invalid encrypted AI secret format.');
    }
    const [, ivB64, tagB64, dataB64] = parts;
    const iv = Buffer.from(ivB64, 'base64');
    const authTag = Buffer.from(tagB64, 'base64');
    const ciphertext = Buffer.from(dataB64, 'base64');

    if (
      iv.length !== IV_LENGTH_BYTES ||
      authTag.length !== AUTH_TAG_LENGTH_BYTES
    ) {
      throw new Error('Invalid encrypted AI secret IV or auth tag length.');
    }

    const decipher = createDecipheriv(ALGORITHM, this.derivedKey, iv, {
      authTagLength: AUTH_TAG_LENGTH_BYTES,
    });
    decipher.setAuthTag(authTag);
    const decrypted = Buffer.concat([
      decipher.update(ciphertext),
      decipher.final(),
    ]);
    return decrypted.toString('utf8');
  }

  maskLast4(last4: string | null | undefined): string | null {
    if (!last4 || !last4.trim()) {
      return null;
    }
    return `••••••••${last4.trim()}`;
  }
}
