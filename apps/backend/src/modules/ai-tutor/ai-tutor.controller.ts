import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Post,
  Req,
  Res,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Throttle } from '@nestjs/throttler';
import { Request, Response } from 'express';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { TutorChatResponse } from '../ml/interfaces/ml-client.interface';
import { ReadAloudResult } from '../speaking/speaking.dto';
import {
  ScoreReadAloudDto,
  SyncTutorSessionsDto,
  TutorChatDto,
  UpsertTutorBookmarkDto,
} from './ai-tutor.dto';
import {
  StoredTutorBookmarkDto,
  StoredTutorSessionDto,
  WeeklyDigestPayload,
} from './ai-tutor-storage.service';
import { AiTutorService, TutorSuggestionsResponse } from './ai-tutor.service';

const MAX_READ_ALOUD_BYTES = 3 * 1024 * 1024;

@Controller('ai-tutor')
@UseGuards(JwtAuthGuard)
export class AiTutorController {
  constructor(private readonly aiTutor: AiTutorService) {}

  @Get('suggestions')
  async suggestions(
    @CurrentUser('sub') userId: string,
  ): Promise<{ success: true; data: TutorSuggestionsResponse }> {
    return {
      success: true,
      data: await this.aiTutor.getSuggestions(userId),
    };
  }

  @Post('chat')
  @HttpCode(200)
  @Throttle({ default: { limit: 15, ttl: 60000 } })
  async chat(
    @CurrentUser('sub') userId: string,
    @Body() dto: TutorChatDto,
  ): Promise<{
    success: true;
    data: TutorChatResponse & { remainingDailyQuota: number };
  }> {
    return {
      success: true,
      data: await this.aiTutor.chat(userId, dto),
    };
  }

  @Post('chat/stream')
  @Throttle({ default: { limit: 15, ttl: 60000 } })
  async streamChat(
    @CurrentUser('sub') userId: string,
    @Body() dto: TutorChatDto,
    @Req() req: Request,
    @Res() res: Response,
  ): Promise<void> {
    const abortController = new AbortController();
    const onClose = () => abortController.abort();
    req.on('close', onClose);

    let headersFlushed = false;
    const ensureSseHeaders = () => {
      if (headersFlushed || res.headersSent) return;
      headersFlushed = true;
      res.status(200);
      res.setHeader('Content-Type', 'text/event-stream; charset=utf-8');
      res.setHeader('Cache-Control', 'no-cache, no-transform');
      res.setHeader('Connection', 'keep-alive');
      res.setHeader('X-Accel-Buffering', 'no');
      if (typeof res.flushHeaders === 'function') {
        res.flushHeaders();
      }
    };

    try {
      await this.aiTutor.streamChat(
        userId,
        dto,
        {
          onDelta: (delta) => {
            if (res.writableEnded || res.destroyed) return;
            ensureSseHeaders();
            res.write(`event: delta\ndata: ${JSON.stringify({ delta })}\n\n`);
          },
          onFinal: (payload) => {
            if (res.writableEnded || res.destroyed) return;
            ensureSseHeaders();
            res.write(`event: final\ndata: ${JSON.stringify(payload)}\n\n`);
          },
        },
        abortController.signal,
      );
      if (!res.writableEnded && !res.destroyed) {
        ensureSseHeaders();
        res.end();
      }
    } finally {
      req.off('close', onClose);
    }
  }

  @Get('sessions')
  async listSessions(
    @CurrentUser('sub') userId: string,
  ): Promise<{ success: true; data: { sessions: StoredTutorSessionDto[] } }> {
    return {
      success: true,
      data: { sessions: await this.aiTutor.listSessions(userId) },
    };
  }

  @Post('sessions/sync')
  @HttpCode(200)
  @Throttle({ default: { limit: 20, ttl: 60000 } })
  async syncSessions(
    @CurrentUser('sub') userId: string,
    @Body() dto: SyncTutorSessionsDto,
  ): Promise<{ success: true; data: { sessions: StoredTutorSessionDto[] } }> {
    return {
      success: true,
      data: { sessions: await this.aiTutor.syncSessions(userId, dto) },
    };
  }

  @Delete('sessions/:clientSessionId')
  async deleteSession(
    @CurrentUser('sub') userId: string,
    @Param('clientSessionId') clientSessionId: string,
  ): Promise<{ success: true; data: { deleted: boolean } }> {
    return {
      success: true,
      data: await this.aiTutor.deleteSession(userId, clientSessionId),
    };
  }

  @Delete('sessions')
  async clearAllSessions(
    @CurrentUser('sub') userId: string,
  ): Promise<{ success: true; data: { deletedCount: number } }> {
    return {
      success: true,
      data: await this.aiTutor.clearAllSessions(userId),
    };
  }

  @Get('bookmarks')
  async listBookmarks(
    @CurrentUser('sub') userId: string,
  ): Promise<{ success: true; data: { bookmarks: StoredTutorBookmarkDto[] } }> {
    return {
      success: true,
      data: { bookmarks: await this.aiTutor.listBookmarks(userId) },
    };
  }

  @Post('bookmarks')
  @HttpCode(200)
  async upsertBookmark(
    @CurrentUser('sub') userId: string,
    @Body() dto: UpsertTutorBookmarkDto,
  ): Promise<{ success: true; data: { bookmark: StoredTutorBookmarkDto } }> {
    return {
      success: true,
      data: { bookmark: await this.aiTutor.upsertBookmark(userId, dto) },
    };
  }

  @Delete('bookmarks/:keyOrId')
  async deleteBookmark(
    @CurrentUser('sub') userId: string,
    @Param('keyOrId') keyOrId: string,
  ): Promise<{ success: true; data: { deleted: boolean } }> {
    return {
      success: true,
      data: await this.aiTutor.deleteBookmark(userId, keyOrId),
    };
  }

  @Get('weekly-digest')
  @Throttle({ default: { limit: 10, ttl: 60000 } })
  async weeklyDigest(
    @CurrentUser('sub') userId: string,
  ): Promise<{ success: true; data: WeeklyDigestPayload }> {
    return {
      success: true,
      data: await this.aiTutor.getWeeklyDigest(userId),
    };
  }

  @Post('speaking/score-read-aloud')
  @HttpCode(200)
  @Throttle({ default: { limit: 6, ttl: 60000 } })
  @UseInterceptors(
    FileInterceptor('file', {
      limits: {
        fileSize: MAX_READ_ALOUD_BYTES,
        files: 1,
        fields: 1,
        fieldSize: 4096,
      },
    }),
  )
  async scoreReadAloud(
    @CurrentUser('sub') _userId: string,
    @UploadedFile() file: { buffer?: Buffer; mimetype?: string } | undefined,
    @Body() dto: ScoreReadAloudDto,
  ): Promise<{ success: true; data: ReadAloudResult }> {
    if (!file?.buffer?.length) {
      throw new BadRequestException('Thiếu tệp ghi âm để chấm phát âm.');
    }
    const mime = (file.mimetype ?? '').toLowerCase();
    if (
      mime &&
      !mime.startsWith('audio/') &&
      mime !== 'application/octet-stream'
    ) {
      throw new BadRequestException(
        'Định dạng tệp không hợp lệ. Vui lòng gửi tệp âm thanh.',
      );
    }
    return {
      success: true,
      data: await this.aiTutor.scoreReadAloudPractice(
        file.buffer,
        dto.promptText,
      ),
    };
  }
}
