import {
  BadRequestException,
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  UseGuards,
} from '@nestjs/common';
import { AssessmentSkill } from '@prisma/client';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import {
  AnswerLevelUpMcqDto,
  StartLevelUpStageDto,
  SubmitLevelUpSpeakingDto,
  SubmitLevelUpWritingDto,
} from './level-up.dto';
import { LevelUpService } from './level-up.service';

function parseSkillParam(raw: string): AssessmentSkill {
  const upper = raw.trim().toUpperCase();
  if (upper === 'READING') return AssessmentSkill.READING;
  if (upper === 'LISTENING') return AssessmentSkill.LISTENING;
  if (upper === 'SPEAKING') return AssessmentSkill.SPEAKING;
  if (upper === 'WRITING') return AssessmentSkill.WRITING;
  throw new BadRequestException({
    code: 'LEVEL_UP_INVALID_SKILL',
    message: `Kỹ năng không hợp lệ: ${raw}`,
  });
}

@Controller(['api/v1/level-up', 'level-up'])
@UseGuards(JwtAuthGuard)
export class LevelUpController {
  constructor(private readonly levelUpService: LevelUpService) {}

  @Get('overview')
  @HttpCode(HttpStatus.OK)
  async overview(@CurrentUser('sub') userId: string) {
    return {
      success: true,
      data: await this.levelUpService.getOverview(userId),
    };
  }

  @Post('sessions')
  @HttpCode(HttpStatus.CREATED)
  async startSession(@CurrentUser('sub') userId: string) {
    return {
      success: true,
      data: await this.levelUpService.startSession(userId),
    };
  }

  @Get('sessions/:sessionId')
  @HttpCode(HttpStatus.OK)
  async getSession(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
  ) {
    return {
      success: true,
      data: await this.levelUpService.getSession(userId, sessionId),
    };
  }

  @Post('sessions/:sessionId/abandon')
  @HttpCode(HttpStatus.OK)
  async abandonSession(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
  ) {
    return {
      success: true,
      data: await this.levelUpService.abandonSession(userId, sessionId),
    };
  }

  @Post('sessions/:sessionId/finalize')
  @HttpCode(HttpStatus.OK)
  async finalizeSession(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
  ) {
    return {
      success: true,
      data: await this.levelUpService.finalizeSession(userId, sessionId),
    };
  }

  @Post('sessions/:sessionId/stages/:skill/start')
  @HttpCode(HttpStatus.OK)
  async startStage(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
    @Param('skill') skillRaw: string,
    @Body() dto: StartLevelUpStageDto,
  ) {
    return {
      success: true,
      data: await this.levelUpService.startStage(
        userId,
        sessionId,
        parseSkillParam(skillRaw),
        dto,
      ),
    };
  }

  @Post('sessions/:sessionId/stages/:skill/answer')
  @HttpCode(HttpStatus.OK)
  async answerMcq(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
    @Param('skill') skillRaw: string,
    @Body() dto: AnswerLevelUpMcqDto,
  ) {
    return {
      success: true,
      data: await this.levelUpService.answerMcq(
        userId,
        sessionId,
        parseSkillParam(skillRaw),
        dto,
      ),
    };
  }

  @Post('sessions/:sessionId/stages/:skill/timeout')
  @HttpCode(HttpStatus.OK)
  async timeoutStage(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
    @Param('skill') skillRaw: string,
  ) {
    return {
      success: true,
      data: await this.levelUpService.timeoutMcqStage(
        userId,
        sessionId,
        parseSkillParam(skillRaw),
      ),
    };
  }

  @Post('sessions/:sessionId/stages/SPEAKING/submit')
  @HttpCode(HttpStatus.OK)
  async submitSpeaking(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
    @Body() dto: SubmitLevelUpSpeakingDto,
  ) {
    return {
      success: true,
      data: await this.levelUpService.submitSpeakingStage(
        userId,
        sessionId,
        dto,
      ),
    };
  }

  @Get('sessions/:sessionId/stages/SPEAKING/sync')
  @HttpCode(HttpStatus.OK)
  async syncSpeaking(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
  ) {
    return {
      success: true,
      data: await this.levelUpService.syncSpeakingStage(userId, sessionId),
    };
  }

  @Post('sessions/:sessionId/stages/WRITING/submit')
  @HttpCode(HttpStatus.OK)
  async submitWriting(
    @CurrentUser('sub') userId: string,
    @Param('sessionId', ParseUUIDPipe) sessionId: string,
    @Body() dto: SubmitLevelUpWritingDto,
  ) {
    return {
      success: true,
      data: await this.levelUpService.submitWritingStage(
        userId,
        sessionId,
        dto,
      ),
    };
  }
}
