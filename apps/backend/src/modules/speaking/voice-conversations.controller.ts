import { Body, Controller, DefaultValuePipe, Delete, Get, HttpCode, HttpException, Param, ParseBoolPipe, ParseUUIDPipe, Post, Put, Query, UploadedFile, UseGuards, UseInterceptors } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { FileInterceptor } from '@nestjs/platform-express';
import { Throttle, ThrottlerGuard } from '@nestjs/throttler';
import { IsBoolean, IsIn, IsJSON, IsOptional, IsString, IsUUID, Matches, MaxLength } from 'class-validator';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { PrismaService } from '../prisma/prisma.service';
import {
  conversationSpeechRates, conversationTurnPauses, conversationVoices, VoiceLiveConfig,
} from './voice-live.config';
import { VoiceConversationsService } from './voice-conversations.service';
import { conversationPreparation, readingByTopic } from './conversation-preparation';
import { SpeakingService } from './speaking.service';
import { HideSpeakingHistoryDto } from './speaking.dto';

class CreateConversationDto {
  @IsUUID() topicId!: string;
  @IsUUID() clientRequestId!: string;
  @IsOptional() @IsBoolean() deferHistory?: boolean;
  @IsOptional() @IsIn(Object.keys(conversationVoices)) voice?: keyof typeof conversationVoices;
  @IsOptional() @IsIn(Object.keys(conversationSpeechRates)) speechRate?: keyof typeof conversationSpeechRates;
  @IsOptional() @IsIn(Object.keys(conversationTurnPauses)) turnPause?: keyof typeof conversationTurnPauses;
}
class ConversationHistoryChoiceDto {
  @IsBoolean() save!: boolean;
}
class ConversationHistoryQuery {
  @IsOptional() @IsUUID() cursor?: string;
  @IsOptional() @IsIn(['TOPIC', 'ROLEPLAY']) kind?: 'TOPIC' | 'ROLEPLAY';
}
class ConversationAudioDto {
  @IsOptional() @IsJSON() segments?: string;
}
class ConversationSampleDto {
  @IsString() @MaxLength(300) @Matches(/\S/) text!: string;
}
class CreateCustomRoleplayDto {
  @IsString() @MaxLength(600) @Matches(/\S/) prompt!: string;
  @IsOptional() @IsString() @MaxLength(200) learnerRole?: string;
  @IsOptional() @IsString() @MaxLength(200) aiRole?: string;
  @IsOptional() @IsIn(['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) cefrLevel?: 'A1' | 'A2' | 'B1' | 'B2' | 'C1' | 'C2';
  @IsOptional() @IsIn(Object.keys(conversationVoices)) defaultVoice?: keyof typeof conversationVoices;
}

const VOICE_TOPICS_CACHE_TTL_MS = 5 * 60_000;

@Controller('speaking/conversations')
@UseGuards(JwtAuthGuard)
export class VoiceConversationsController {
  private topicsCache: {
    items: Array<{
      id: string;
      code: string;
      title: string;
      text: string;
      hints: unknown;
      imageUrl: string | null;
      contentVersion: number;
    }>;
    expiresAt: number;
  } | null = null;
  private topicsInFlight: Promise<
    Array<{
      id: string;
      code: string;
      title: string;
      text: string;
      hints: unknown;
      imageUrl: string | null;
      contentVersion: number;
    }>
  > | null = null;

  constructor(private readonly prisma: PrismaService, private readonly voice: VoiceLiveConfig,
    private readonly conversations: VoiceConversationsService, private readonly speaking: SpeakingService) { }

  @OnEvent('admin.data.mutated')
  invalidateTopicsCache(): void {
    this.topicsCache = null;
    this.topicsInFlight = null;
  }

  @Get('topics')
  async topics() {
    const nowMs = Date.now();
    if (this.topicsCache && this.topicsCache.expiresAt > nowMs) {
      return { success: true, data: { ...this.voice.readiness(), items: this.topicsCache.items } };
    }
    if (!this.topicsInFlight) {
      const work = this.prisma.speakingPrompt
        .findMany({
          where: { published: true, mode: 'TOPIC', NOT: { code: { startsWith: 'roleplay-' } } },
          orderBy: { sortOrder: 'asc' },
          select: { id: true, code: true, title: true, text: true, hints: true, imageUrl: true, contentVersion: true },
        })
        .then((items) => {
          this.topicsCache = {
            items,
            expiresAt: Date.now() + VOICE_TOPICS_CACHE_TTL_MS,
          };
          return items;
        })
        .finally(() => {
          if (this.topicsInFlight === work) {
            this.topicsInFlight = null;
          }
        });
      this.topicsInFlight = work;
    }
    const items = await this.topicsInFlight;
    return { success: true, data: { ...this.voice.readiness(), items } };
  }

  @Get('roleplays')
  async roleplays(@CurrentUser('sub') userId: string) {
    return { success: true, data: await this.conversations.listRoleplays(userId) };
  }

  @Post('roleplays/custom')
  @UseGuards(ThrottlerGuard)
  @Throttle({ default: { limit: 10, ttl: 60000 } })
  async createCustomRoleplay(@CurrentUser('sub') userId: string, @Body() body: CreateCustomRoleplayDto) {
    return { success: true, data: await this.conversations.createCustomRoleplay(userId, body) };
  }

  @Delete('roleplays/custom/:id')
  async deleteCustomRoleplay(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.deleteCustomRoleplay(userId, id) };
  }

  @Post('roleplays/custom/:id/delete') @HttpCode(200)
  async postDeleteCustomRoleplay(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.deleteCustomRoleplay(userId, id) };
  }

  @Get('roleplays/:id')
  async roleplay(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.getRoleplay(userId, id) };
  }

  @Get('topics/:id')
  async topic(@Param('id', ParseUUIDPipe) id: string) {
    const topic = await this.prisma.speakingPrompt.findFirst({
      where: { id, published: true, mode: 'TOPIC' },
    });
    if (!topic) throw new HttpException({ code: 'conversation_topic_not_found', message: 'Chủ đề chưa khả dụng.' }, 404);
    const { id: topicId, code, title, text, hints, imageUrl, contentVersion, preparation, linkedReadAloudCodes } = topic;
    const readAloudCodes = linkedReadAloudCodes.length > 0 ? linkedReadAloudCodes : (readingByTopic[code] ?? []);
    const readAloud = await this.speaking.prompts('READ_ALOUD', readAloudCodes);
    const defaultPrep = conversationPreparation(code);
    const dbPrep =
      preparation && typeof preparation === 'object' && !Array.isArray(preparation)
        ? (preparation as Record<string, unknown>)
        : null;
    const mergedPreparation = dbPrep
      ? {
          ...defaultPrep,
          ...(typeof dbPrep.goal === 'string' && dbPrep.goal.trim() ? { goal: dbPrep.goal } : {}),
          ...(typeof dbPrep.sceneImageUrl === 'string' && dbPrep.sceneImageUrl.trim()
            ? { sceneImageUrl: dbPrep.sceneImageUrl }
            : {}),
          ...(Array.isArray(dbPrep.vocabulary) && dbPrep.vocabulary.length > 0
            ? { vocabulary: dbPrep.vocabulary }
            : {}),
          ...(Array.isArray(dbPrep.phrases) && dbPrep.phrases.length > 0
            ? { phrases: dbPrep.phrases }
            : {}),
        }
      : defaultPrep;
    return {
      success: true, data: {
        ...this.voice.readiness(), id: topicId, code, title, text, hints, imageUrl, contentVersion, maxDurationSeconds: 180,
        practice: {
          readAloud: { enabled: readAloud.enabled, items: readAloud.items },
          topic: { enabled: this.speaking.modeEnabled('TOPIC'), prompt: topic },
        },
        preparation: mergedPreparation,
      }
    };
  }

  @Post()
  async create(@CurrentUser('sub') userId: string, @Body() body: CreateConversationDto) {
    const { topicId, clientRequestId, deferHistory, voice, speechRate, turnPause } = body;
    return {
      success: true, data: await this.conversations.create(
        userId, topicId, clientRequestId, deferHistory, { voice, speechRate, turnPause },
      )
    };
  }

  @Get()
  async history(@CurrentUser('sub') userId: string, @Query() query: ConversationHistoryQuery) {
    return { success: true, data: await this.conversations.history(userId, query.cursor, query.kind) };
  }

  @Post('history/hide') @HttpCode(200)
  async hideHistory(@CurrentUser('sub') userId: string, @Body() dto: HideSpeakingHistoryDto) {
    return { success: true, data: await this.conversations.hideHistory(userId, dto.ids) };
  }

  @Get(':id')
  async detail(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.detail(userId, id, true) };
  }

  @Get(':id/summary')
  async summary(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.summary(userId, id) };
  }

  @Get(':id/turns')
  async transcript(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.transcript(userId, id) };
  }

  @Put(':id/history')
  async chooseHistory(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string,
    @Body() body: ConversationHistoryChoiceDto) {
    return { success: true, data: await this.conversations.chooseHistory(userId, id, body.save) };
  }

  @Post(':id/finish')
  async finish(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.finish(userId, id) };
  }

  @Post(':id/turns/:itemId/translation')
  async translate(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string, @Param('itemId') itemId: string) {
    return { success: true, data: await this.conversations.translate(userId, id, itemId) };
  }

  @Put(':id/assessment/audio')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: 6 * 1024 * 1024, files: 1, fields: 1, fieldSize: 32768 } }))
  async assessAudio(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string,
    @UploadedFile() file: { buffer: Buffer } | undefined, @Body() body: ConversationAudioDto,
    @Query('retryPronunciation', new DefaultValuePipe(false), ParseBoolPipe) retryPronunciation: boolean) {
    if (!file?.buffer) throw new HttpException({ code: 'audio_empty', message: 'Chưa có bản thu để chấm.' }, 422);
    return { success: true, data: await this.conversations.assess(userId, id, file.buffer, body.segments, retryPronunciation) };
  }

  @Post(':id/assessment')
  async assessContent(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.assess(userId, id) };
  }

  @Post(':id/assessment/content')
  async retryContent(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return { success: true, data: await this.conversations.retryContent(userId, id) };
  }

  @Post(':id/assessment/sample')
  @UseGuards(ThrottlerGuard)
  @Throttle({ default: { limit: 20, ttl: 60000 } })
  async sample(@CurrentUser('sub') userId: string, @Param('id', ParseUUIDPipe) id: string,
    @Body() body: ConversationSampleDto) {
    return { success: true, data: await this.conversations.sample(userId, id, body.text.trim()) };
  }

}
