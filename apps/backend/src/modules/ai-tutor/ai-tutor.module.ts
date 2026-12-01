import { Module } from '@nestjs/common';
import { MlModule } from '../ml/ml.module';
import { PrismaModule } from '../prisma/prisma.module';
import { AiTutorContextService } from './ai-tutor-context.service';
import { AiTutorController } from './ai-tutor.controller';
import { AiTutorService } from './ai-tutor.service';

@Module({
  imports: [PrismaModule, MlModule],
  controllers: [AiTutorController],
  providers: [AiTutorContextService, AiTutorService],
  exports: [AiTutorService],
})
export class AiTutorModule {}
