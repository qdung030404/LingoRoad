import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import type { TutorQuickAction } from '../ml/interfaces/ml-client.interface';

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
  @IsIn(['VOCAB_EXPLAIN', 'LESSON_RECOMMEND', 'REVIEW_YESTERDAY', 'PRACTICE_PROMPT'])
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
}

export class ScoreReadAloudDto {
  @IsString({ message: 'Đoạn văn mẫu không hợp lệ.' })
  @IsNotEmpty({ message: 'Đoạn văn mẫu không được để trống.' })
  @MaxLength(1500, { message: 'Đoạn văn mẫu tối đa 1500 ký tự.' })
  promptText!: string;
}
