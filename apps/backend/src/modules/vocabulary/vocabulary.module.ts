import { Module } from '@nestjs/common';
import { MediaModule } from '../media/media.module';
import { AzureBlobStorageService } from './azure-storage.service';
import { CuratedVocabularyService } from './curated-vocabulary.service';
import { DictionaryPackController } from './dictionary-pack.controller';
import { DictionaryPackService } from './dictionary-pack.service';
import { VocabularyCommandService } from './vocabulary-command.service';
import { VocabularyController } from './vocabulary.controller';
import { VocabularyReviewService } from './vocabulary-review.service';
import { VocabularyService } from './vocabulary.service';
@Module({
  imports: [MediaModule],
  controllers: [VocabularyController, DictionaryPackController],
  providers: [VocabularyService, VocabularyReviewService, VocabularyCommandService, CuratedVocabularyService, AzureBlobStorageService, DictionaryPackService],
  exports: [VocabularyService, CuratedVocabularyService, AzureBlobStorageService, DictionaryPackService],
})
export class VocabularyModule {}
