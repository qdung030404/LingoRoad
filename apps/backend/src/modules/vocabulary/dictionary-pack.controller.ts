import {
  BadRequestException,
  Controller,
  Get,
  Head,
  HttpStatus,
  Logger,
  NotFoundException,
  Param,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import { Throttle, ThrottlerGuard } from '@nestjs/throttler';
import { Request, Response } from 'express';
import { Readable } from 'node:stream';
import { Public } from '../../common/decorators/public.decorator';
import { parseByteRange } from '../media/media-proxy.controller';
import {
  DICTIONARY_PACK_FILENAME_REGEX,
  DictionaryPackService,
} from './dictionary-pack.service';

function etagMatches(
  ifNoneMatch: string | undefined,
  etag: string | undefined,
): boolean {
  if (!ifNoneMatch || !etag) return false;
  const trimmed = ifNoneMatch.trim();
  if (trimmed === '*') return true;
  const stripWeak = (value: string) => value.trim().replace(/^W\//i, '');
  const target = stripWeak(etag);
  return trimmed.split(',').some((candidate) => stripWeak(candidate) === target);
}

@Controller()
@Public()
export class DictionaryPackController {
  private readonly logger = new Logger(DictionaryPackController.name);

  constructor(private readonly packs: DictionaryPackService) {}

  @UseGuards(ThrottlerGuard)
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  @Get('vocabulary/dictionary-pack/manifest')
  async getManifest() {
    return {
      success: true,
      data: await this.packs.getManifest(),
    };
  }

  @UseGuards(ThrottlerGuard)
  @Throttle({ default: { limit: 20, ttl: 60000 } })
  @Head('media/dictionary/packs/:filename')
  async headPack(
    @Param('filename') filename: string,
    @Req() req: Request,
    @Res() res: Response,
  ): Promise<void> {
    await this.servePack(filename, req, res, true);
  }

  @UseGuards(ThrottlerGuard)
  @Throttle({ default: { limit: 20, ttl: 60000 } })
  @Get('media/dictionary/packs/:filename')
  async downloadPack(
    @Param('filename') filename: string,
    @Req() req: Request,
    @Res() res: Response,
  ): Promise<void> {
    await this.servePack(filename, req, res, false);
  }

  private async servePack(
    filename: string,
    req: Request,
    res: Response,
    headOnly: boolean,
  ): Promise<void> {
    if (
      !filename ||
      filename.includes('..') ||
      filename.includes('/') ||
      filename.includes('\\') ||
      !DICTIONARY_PACK_FILENAME_REGEX.test(filename)
    ) {
      throw new BadRequestException({
        code: 'DICTIONARY_PACK_INVALID_FILENAME',
        message: 'Tên tệp gói từ điển không hợp lệ.',
      });
    }

    const props = await this.packs.getPackProperties(filename);
    if (!props) {
      throw new NotFoundException({
        code: 'DICTIONARY_PACK_NOT_FOUND',
        message: 'Không tìm thấy gói từ điển.',
      });
    }

    res.setHeader('Content-Type', 'application/gzip');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin');
    res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
    res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
    res.setHeader('Accept-Ranges', 'bytes');
    if (props.etag) {
      res.setHeader('ETag', props.etag);
    }
    if (props.lastModified) {
      res.setHeader('Last-Modified', props.lastModified.toUTCString());
    }

    const ifNoneMatch =
      typeof req.headers['if-none-match'] === 'string'
        ? req.headers['if-none-match']
        : undefined;
    if (etagMatches(ifNoneMatch, props.etag)) {
      res.status(HttpStatus.NOT_MODIFIED).end();
      return;
    }

    if (headOnly) {
      res.setHeader('Content-Length', String(props.contentLength));
      res.status(HttpStatus.OK).end();
      return;
    }

    const rangeHeader =
      typeof req.headers.range === 'string' ? req.headers.range : undefined;
    const parsedRange = parseByteRange(rangeHeader, props.contentLength);
    if (parsedRange.kind === 'invalid') {
      res.setHeader('Content-Range', `bytes */${props.contentLength}`);
      res.status(HttpStatus.REQUESTED_RANGE_NOT_SATISFIABLE).end();
      return;
    }

    const abortController = new AbortController();
    const byteRange =
      parsedRange.kind === 'valid'
        ? {
            offset: parsedRange.start,
            count: parsedRange.end - parsedRange.start + 1,
          }
        : undefined;

    const streamResult = await this.packs.getPackStream(
      filename,
      byteRange,
      abortController.signal,
    );
    if (!streamResult) {
      throw new NotFoundException({
        code: 'DICTIONARY_PACK_NOT_FOUND',
        message: 'Không tìm thấy gói từ điển.',
      });
    }

    if (parsedRange.kind === 'valid') {
      const length = parsedRange.end - parsedRange.start + 1;
      res.setHeader(
        'Content-Range',
        `bytes ${parsedRange.start}-${parsedRange.end}/${props.contentLength}`,
      );
      res.setHeader('Content-Length', String(length));
      res.status(HttpStatus.PARTIAL_CONTENT);
    } else {
      res.setHeader(
        'Content-Length',
        String(streamResult.contentLength ?? props.contentLength),
      );
      res.status(HttpStatus.OK);
    }

    const readable = streamResult.stream;
    const cleanup = () => {
      if (!res.writableEnded) {
        abortController.abort();
        if (typeof (readable as Readable).destroy === 'function') {
          (readable as Readable).destroy();
        }
      }
    };

    req.on('close', cleanup);
    readable.on('error', (err) => {
      this.logger.warn(
        `Lỗi truyền luồng gói từ điển (${filename}): ${
          err instanceof Error ? err.message : String(err)
        }`,
      );
      if (!res.headersSent) {
        res.status(HttpStatus.BAD_GATEWAY).end();
      } else if (!res.writableEnded) {
        res.end();
      }
    });

    readable.pipe(res);
  }
}
