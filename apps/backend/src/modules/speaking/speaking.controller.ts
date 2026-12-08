import { Controller, Get, Post, Put, Body, HttpCode, Param, Query, UploadedFile, UseGuards, UseInterceptors, ParseUUIDPipe } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Throttle, ThrottlerGuard } from '@nestjs/throttler';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { SpeakingService } from './speaking.service';
import { CreateSpeakingDto, HideSpeakingHistoryDto, SpeakingHistoryQuery, SpeakingPromptsQuery, SpeakingSampleDto } from './speaking.dto';
import { MAX_SPEAKING_BYTES } from './wav';

@Controller('speaking')
@UseGuards(JwtAuthGuard)
export class SpeakingController {
  constructor(private readonly speaking: SpeakingService) {}
  @Get('prompts') async prompts(@Query() query: SpeakingPromptsQuery) { return { success: true, data: await this.speaking.prompts(query.mode) }; }
  @Get('game/progress') async gameProgress(@CurrentUser('sub') userId: string) { return { success: true, data: await this.speaking.gameProgress(userId) }; }
  @Post('sample')
  @UseGuards(ThrottlerGuard)
  @Throttle({ default: { limit: 30, ttl: 60000 } })
  async sample(@Body() body: SpeakingSampleDto) {
    return { success: true, data: await this.speaking.sample(body.text.trim()) };
  }
  @Post('submissions') async create(@CurrentUser('sub') userId: string, @Body() dto: CreateSpeakingDto) {
    return { success: true, data: await this.speaking.create(userId, dto) };
  }
  @Get('history') async history(@CurrentUser('sub') userId: string, @Query() query: SpeakingHistoryQuery) {
    return { success: true, data: await this.speaking.history(userId, query.cursor, query.mode) };
  }
  @Post('history/hide') @HttpCode(200)
  async hideHistory(@CurrentUser('sub') userId: string, @Body() dto: HideSpeakingHistoryDto) {
    return { success: true, data: await this.speaking.hideHistory(userId, dto.ids) };
  }
  @Get('submissions/:id') async detail(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.speaking.detail(userId, id, true) };
  }
  @Post('submissions/:id/content')
  async retryContent(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.speaking.retryContent(userId, id) };
  }
  @Put('submissions/:id/audio')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_SPEAKING_BYTES, files: 1, fields: 0 } }))
  async upload(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string, @UploadedFile() file?: { buffer: Buffer }) {
    return { success: true, data: await this.speaking.upload(userId, id, file?.buffer) };
  }
}
