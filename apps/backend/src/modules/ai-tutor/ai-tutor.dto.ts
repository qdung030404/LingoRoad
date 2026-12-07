import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsNotEmpty,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import type { TutorQuickAction } from '../ml/interfaces/ml-client.interface';

export const TUTOR_QUICK_ACTIONS = [
  'VOCAB_EXPLAIN',
  'LESSON_RECOMMEND',
  'REVIEW_YESTERDAY',
  'PRACTICE_PROMPT',
  'ERROR_REVIEW',
  'FSRS_STORY_DRILL',
  'DECK_GENERATE',
  'SCHEDULE_ACTION',
  'TRANSLATE_DRILL',
  'TEXT_ROLEPLAY',
] as const;

export class TutorHistoryTurnDto {
  @IsIn(['user', 'assistant'])
  role!: 'user' | 'assistant';

  @IsString()
  @IsNotEmpty()
  @MaxLength(1600)
  content!: string;
}

export class TutorWordContextDto {
  @IsString()
  @IsNotEmpty({ message: 'Vui lòng chọn từ hoặc cụm từ cần giải thích.' })
  @MaxLength(80, { message: 'Từ hoặc cụm từ được chọn tối đa 80 ký tự.' })
  selectedText!: string;

  @IsOptional()
  @IsString()
  @MaxLength(600, { message: 'Câu ngữ cảnh tối đa 600 ký tự.' })
  sentence?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  surfaceKind?: string;

  @IsOptional()
  @IsString()
  @MaxLength(10)
  cefr?: string;
}

export class TutorChatDto {
  @IsString()
  @IsNotEmpty({ message: 'Vui lòng nhập câu hỏi hoặc từ vựng cần giải thích.' })
  @MaxLength(500, { message: 'Tin nhắn tối đa 500 ký tự.' })
  message!: string;

  @IsOptional()
  @IsIn(TUTOR_QUICK_ACTIONS)
  quickAction?: TutorQuickAction;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(6)
  @ValidateNested({ each: true })
  @Type(() => TutorHistoryTurnDto)
  history?: TutorHistoryTurnDto[];

  @IsOptional()
  @ValidateNested()
  @Type(() => TutorWordContextDto)
  wordContext?: TutorWordContextDto;

  @IsOptional()
  @IsUUID()
  attemptId?: string;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @MaxLength(50, { each: true })
  recentLookupWords?: string[];
}

export class TutorSessionPayloadDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  id!: string;

  @IsString()
  @MaxLength(120)
  title!: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  createdAtUtc?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  updatedAtUtc?: string;

  @IsArray()
  @ArrayMaxSize(24)
  messages!: unknown[];
}

export class SyncTutorSessionsDto {
  @IsArray()
  @ArrayMaxSize(30)
  @ValidateNested({ each: true })
  @Type(() => TutorSessionPayloadDto)
  sessions!: TutorSessionPayloadDto[];
}

export class UpsertTutorBookmarkDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  messageKey!: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  sessionTitle?: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(4000)
  noteText!: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  cardType?: string | null;

  @IsOptional()
  @IsObject()
  cardSnapshot?: Record<string, unknown> | null;
}

export class ScoreReadAloudDto {
  @IsString({ message: 'Đoạn văn mẫu không hợp lệ.' })
  @IsNotEmpty({ message: 'Đoạn văn mẫu không được để trống.' })
  @MaxLength(1500, { message: 'Đoạn văn mẫu tối đa 1500 ký tự.' })
  promptText!: string;
}
