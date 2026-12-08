import { Transform, Type } from 'class-transformer';
import { ArrayMaxSize, ArrayMinSize, IsArray, IsBoolean, IsIn, IsInt, IsISO8601, IsOptional, IsString, IsUUID, isURL, Matches, Max, MaxLength, Min, MinLength, Validate, ValidateNested, ValidatorConstraint, ValidatorConstraintInterface } from 'class-validator';

const trim = ({ value }: { value: unknown }) => typeof value === 'string' ? value.trim() : value;
const BUNDLED_IMAGE_PATH = /^(?:\/media\/learning\/v1\/images|assets\/(?:illustrations|vocabulary\/photos))\/[a-z0-9-]+\.(?:png|webp|jpg|jpeg)$/i;
const UPLOADED_IMAGE_PATH = /^\/media\/vocabulary\/[a-z0-9-]+\.(?:png|webp|jpg|jpeg|gif)$/i;

@ValidatorConstraint({ name: 'vocabularyImageUrl', async: false })
class VocabularyImageUrlConstraint implements ValidatorConstraintInterface {
  validate(value: unknown): boolean {
    if (typeof value !== 'string') return false;
    return isURL(value, { protocols: ['https', 'http'], require_protocol: true })
      || BUNDLED_IMAGE_PATH.test(value)
      || UPLOADED_IMAGE_PATH.test(value);
  }

  defaultMessage(): string {
    return 'Ảnh phải là URL hợp lệ hoặc đường dẫn ảnh của LingoRoad.';
  }
}
export class VocabularyCommandDto { @IsUUID() commandId!: string; }
export class VocabularyVersionDto extends VocabularyCommandDto { @IsInt() @Min(0) expectedVersion!: number; }
export class VocabularyCreateDeckDto extends VocabularyCommandDto {
  @Transform(trim) @IsString() @MinLength(1) @MaxLength(60) name!: string;
}
export class VocabularyUpdateDeckDto extends VocabularyCreateDeckDto {
  @IsInt() @Min(0) expectedVersion!: number;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(500) @Validate(VocabularyImageUrlConstraint) coverImageUrl?: string | null;
}
export class VocabularyCreateWordDto extends VocabularyCommandDto {
  @Transform(trim) @IsString() @MinLength(1) @MaxLength(100) english!: string;
  @Transform(trim) @IsString() @MinLength(1) @MaxLength(500) meaning!: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(100) phonetic?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(50) partOfSpeech?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(1000) example?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(1000) translation?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(500) @Validate(VocabularyImageUrlConstraint) imageUrl?: string | null;
  @IsOptional() @IsArray() @ArrayMaxSize(11) @IsString({ each: true }) @MinLength(1, { each: true }) @MaxLength(100, { each: true }) acceptedAnswers?: string[];
}
export class VocabularyUpdateWordDto extends VocabularyCreateWordDto { @IsInt() @Min(0) expectedVersion!: number; }

export class VocabularyBatchWordItemDto {
  @Transform(trim) @IsString() @MinLength(1) @MaxLength(100) english!: string;
  @Transform(trim) @IsString() @MinLength(1) @MaxLength(500) meaning!: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(100) phonetic?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(50) partOfSpeech?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(1000) example?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(1000) translation?: string;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(500) @Validate(VocabularyImageUrlConstraint) imageUrl?: string | null;
  @IsOptional() @IsArray() @ArrayMaxSize(11) @IsString({ each: true }) @MinLength(1, { each: true }) @MaxLength(100, { each: true }) acceptedAnswers?: string[];
}

export class VocabularyCreateBatchWordsDto extends VocabularyCommandDto {
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @ValidateNested({ each: true })
  @Type(() => VocabularyBatchWordItemDto)
  words!: VocabularyBatchWordItemDto[];
}
export class VocabularyListQuery {
  @IsOptional() @IsUUID() cursor?: string;
  @IsOptional() @IsString() @MaxLength(500) query?: string;
  @IsOptional() @IsInt() @Min(1) @Max(100) limit: number = 20;
  @IsOptional() @IsUUID() deckId?: string;
}
export class VocabularyStartDto extends VocabularyCommandDto {
  @IsOptional() @IsIn(['NEEDS_REVIEW', 'ALL']) scope: 'NEEDS_REVIEW' | 'ALL' = 'NEEDS_REVIEW';
}
export class VocabularyReviewCommandDto extends VocabularyVersionDto {
  @IsIn(['SAVE_PROGRESS', 'CHECK_RECALL', 'RATE', 'ADVANCE', 'SKIP', 'REQUEUE', 'SUBMIT', 'ABANDON']) action!: string;
  @IsOptional() @IsUUID() itemId?: string;
  @IsOptional() @IsIn(['FRONT', 'MEANING', 'RECALL']) phase?: string;
  @IsOptional() @IsString() @MaxLength(1000) draft?: string;
  @IsOptional() @IsString() @MaxLength(1000) answer?: string;
  @IsOptional() @IsIn(['EASY', 'MEDIUM', 'HARD']) rating?: string;
}

export class VocabularyBatchReviewResultDto {
  @IsUUID() itemId!: string;
  @IsIn(['EASY', 'MEDIUM', 'HARD']) rating!: string;
  @IsOptional() @IsString() @MaxLength(1000) checkedAnswer?: string;
  @IsOptional() @IsISO8601() finalizedAt?: string;
}

export class VocabularyBatchSubmitDto extends VocabularyVersionDto {
  @IsOptional() @IsBoolean() isFinal: boolean = true;
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(100)
  @ValidateNested({ each: true })
  @Type(() => VocabularyBatchReviewResultDto)
  results!: VocabularyBatchReviewResultDto[];
}

export class CuratedTopicWordsQueryDto {
  @IsOptional() @IsInt() @Min(1) page: number = 1;
  @IsOptional() @IsInt() @Min(1) @Max(100) limit: number = 50;
  @IsOptional() @Transform(trim) @IsString() @MaxLength(100) search?: string;
}

export class LookupOnlineQueryDto {
  @Transform(trim)
  @IsString()
  @MinLength(1)
  @MaxLength(60)
  word!: string;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(400)
  sentence?: string;

  @IsOptional()
  @Transform(({ value }: { value: unknown }) =>
    value === true || value === 'true' || value === '1',
  )
  @IsBoolean()
  noAi?: boolean;
}

export class VocabularySuggestQueryDto {
  @Transform(trim)
  @IsString()
  @MinLength(1)
  @MaxLength(60)
  query!: string;
}

export class VocabularyPronounceDto {
  @IsString()
  @MaxLength(300)
  @Matches(/\S/)
  text!: string;
}


