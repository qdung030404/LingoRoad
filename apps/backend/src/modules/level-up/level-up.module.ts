import { Module } from '@nestjs/common';
import { AssessmentModule } from '../assessment/assessment.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { PlanningModule } from '../planning/planning.module';
import { SpeakingModule } from '../speaking/speaking.module';
import { LevelUpController } from './level-up.controller';
import { LevelUpMcqRunnerService } from './level-up-mcq-runner.service';
import { LevelUpSessionHelper } from './level-up-session.helper';
import { LevelUpStageHelper } from './level-up-stage.helper';
import { LevelUpStageRunnerService } from './level-up-stage-runner.service';
import { LevelUpService } from './level-up.service';

@Module({
  imports: [
    PlanningModule,
    SpeakingModule,
    AssessmentModule,
    NotificationsModule,
  ],
  controllers: [LevelUpController],
  providers: [
    LevelUpService,
    LevelUpSessionHelper,
    LevelUpStageHelper,
    LevelUpMcqRunnerService,
    LevelUpStageRunnerService,
  ],
  exports: [LevelUpService],
})
export class LevelUpModule {}
