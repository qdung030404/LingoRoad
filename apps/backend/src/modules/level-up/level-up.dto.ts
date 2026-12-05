import {
  IsBoolean,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  MinLength,
} from 'class-validator';
import {
  AssessmentSkill,
  CefrLevel,
  CefrLevelSource,
  LevelUpSessionStatus,
  LevelUpStageStatus,
  LevelUpTriggerType,
} from '@prisma/client';
import { EligibilityReasonCode } from './level-up.policy';

export class StartLevelUpStageDto {
  @IsOptional()
  @IsBoolean()
  retry?: boolean;
}

export class AnswerLevelUpMcqDto {
  @IsUUID()
  itemId: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  selectedOption: string;
}

export class SubmitLevelUpSpeakingDto {
  @IsUUID()
  submissionId: string;
}

export class SubmitLevelUpWritingDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(20)
  @MaxLength(12000)
  essay: string;
}

export interface LevelUpPublicMcqQuestion {
  id: string;
  index: number;
  totalItems: number;
  skill: AssessmentSkill;
  type: string;
  prompt: string;
  passage: string | null;
  options: string[];
  mediaUrl: string | null;
}

export interface LevelUpPublicSpeakingPrompt {
  promptId: string;
  code: string;
  title: string;
  text: string;
  hints: string[];
  maxDurationSeconds: number;
}

export interface LevelUpPublicWritingPrompt {
  itemId: string;
  title: string;
  prompt: string;
  targetGrammars: string[];
  wordCountMin: number;
  wordCountMax: number;
}

export interface LevelUpMcqReviewItem {
  itemId: string;
  index: number;
  prompt: string;
  selectedOption: string | null;
  correctOption: string | null;
  isCorrect: boolean;
  explanation: string | null;
}

export interface LevelUpStageDto {
  id: string;
  skill: AssessmentSkill;
  status: LevelUpStageStatus;
  attemptsUsed: number;
  maxAttempts: number;
  canRetry: boolean;
  score: number | null;
  passed: boolean | null;
  passThreshold: number;
  floorThreshold: number;
  timeLimitSeconds: number | null;
  startedAt: string | null;
  expiresAt: string | null;
  completedAt: string | null;
  currentQuestion: LevelUpPublicMcqQuestion | null;
  answeredCount: number | null;
  totalQuestions: number | null;
  speakingPrompt: LevelUpPublicSpeakingPrompt | null;
  speakingProcessing: boolean;
  writingPrompt: LevelUpPublicWritingPrompt | null;
  resultSummary: Record<string, unknown> | null;
}

export interface LevelUpSessionDto {
  id: string;
  fromCefr: CefrLevel;
  toCefr: CefrLevel;
  triggerType: LevelUpTriggerType;
  status: LevelUpSessionStatus;
  overallScore: number | null;
  passThreshold: number;
  cooldownUntil: string | null;
  startedAt: string;
  expiresAt: string;
  completedAt: string | null;
  stages: LevelUpStageDto[];
}

export interface LevelUpMilestoneProgressDto {
  cefrLevel: CefrLevel;
  completedLessons: number;
  totalLessons: number;
  ratio: number;
  isReady: boolean;
}

export interface LevelUpOverviewDto {
  currentCefr: CefrLevel;
  currentCefrSource: CefrLevelSource | null;
  nextCefr: CefrLevel | null;
  targetCefr: CefrLevel;
  milestoneProgress: LevelUpMilestoneProgressDto | null;
  eligible: boolean;
  reasonCode: EligibilityReasonCode;
  recommendedTriggerType: LevelUpTriggerType | null;
  cooldownUntil: string | null;
  cooldownWaived: boolean;
  activeSession: LevelUpSessionDto | null;
  latestCompletedSession: LevelUpSessionDto | null;
}
