import {
  BadRequestException,
  Body,
  Controller,
  Get,
  HttpCode,
  Post,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Throttle } from '@nestjs/throttler';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { TutorChatResponse } from '../ml/interfaces/ml-client.interface';
import { ReadAloudResult } from '../speaking/speaking.dto';
import { ScoreReadAloudDto, TutorChatDto } from './ai-tutor.dto';
import { AiTutorService, TutorSuggestionsResponse } from './ai-tutor.service';

const MAX_READ_ALOUD_BYTES = 3 * 1024 * 1024;

@Controller('ai-tutor')
@UseGuards(JwtAuthGuard)
export class AiTutorController {
  constructor(private readonly aiTutor: AiTutorService) { }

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
  @Throttle({ default: { limit: 12, ttl: 60000 } })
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
