import { Module } from '@nestjs/common';
import { MlModule } from '../ml/ml.module';
import { PlanningModule } from '../planning/planning.module';
import { PrismaModule } from '../prisma/prisma.module';
import { AiTutorContextService } from './ai-tutor-context.service';
import { AiTutorStorageService } from './ai-tutor-storage.service';
import { AiTutorController } from './ai-tutor.controller';
import { AiTutorService } from './ai-tutor.service';

@Module({
  imports: [PrismaModule, MlModule, PlanningModule],
  controllers: [AiTutorController],
  providers: [AiTutorContextService, AiTutorStorageService, AiTutorService],
  exports: [AiTutorService, AiTutorStorageService],
})
export class AiTutorModule {}
