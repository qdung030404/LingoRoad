-- CreateEnum
CREATE TYPE "CefrLevelSource" AS ENUM ('PLACEMENT', 'LEVEL_UP_EXAM', 'ADMIN');

-- CreateEnum
CREATE TYPE "LevelUpTriggerType" AS ENUM ('MILESTONE_PROGRESS', 'FAST_TRACK');

-- CreateEnum
CREATE TYPE "LevelUpSessionStatus" AS ENUM ('IN_PROGRESS', 'AWAITING_RETRY', 'PASSED', 'FAILED', 'EXPIRED', 'ABANDONED');

-- CreateEnum
CREATE TYPE "LevelUpStageStatus" AS ENUM ('PENDING', 'IN_PROGRESS', 'PASSED', 'FAILED');

-- AlterEnum
ALTER TYPE "NotificationType" ADD VALUE 'LEVEL_UP_READY';
ALTER TYPE "NotificationType" ADD VALUE 'LEVEL_UP_PASSED';

-- AlterEnum
ALTER TYPE "NotificationTargetType" ADD VALUE 'LEVEL_UP';

-- AlterTable
ALTER TABLE "user_profiles" ADD COLUMN     "current_cefr" "CefrLevel",
ADD COLUMN     "current_cefr_source" "CefrLevelSource",
ADD COLUMN     "current_cefr_updated_at" TIMESTAMP(3);

-- CreateTable
CREATE TABLE "level_up_sessions" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "active_user_id" UUID,
    "from_cefr" "CefrLevel" NOT NULL,
    "to_cefr" "CefrLevel" NOT NULL,
    "trigger_type" "LevelUpTriggerType" NOT NULL,
    "status" "LevelUpSessionStatus" NOT NULL DEFAULT 'IN_PROGRESS',
    "overall_score" DOUBLE PRECISION,
    "cooldown_until" TIMESTAMP(3),
    "cooldown_waived" BOOLEAN NOT NULL DEFAULT false,
    "started_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "completed_at" TIMESTAMP(3),
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "level_up_sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "level_up_stages" (
    "id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "skill" "AssessmentSkill" NOT NULL,
    "status" "LevelUpStageStatus" NOT NULL DEFAULT 'PENDING',
    "attempts_used" INTEGER NOT NULL DEFAULT 0,
    "max_attempts" INTEGER NOT NULL DEFAULT 2,
    "score" DOUBLE PRECISION,
    "passed" BOOLEAN,
    "time_limit_seconds" INTEGER,
    "state_payload" JSONB,
    "result_payload" JSONB,
    "started_at" TIMESTAMP(3),
    "expires_at" TIMESTAMP(3),
    "completed_at" TIMESTAMP(3),
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "level_up_stages_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "level_up_sessions_active_user_id_key" ON "level_up_sessions"("active_user_id");

-- CreateIndex
CREATE INDEX "level_up_sessions_user_id_status_idx" ON "level_up_sessions"("user_id", "status");

-- CreateIndex
CREATE INDEX "level_up_sessions_user_id_from_cefr_to_cefr_started_at_idx" ON "level_up_sessions"("user_id", "from_cefr", "to_cefr", "started_at");

-- CreateIndex
CREATE INDEX "level_up_stages_session_id_status_idx" ON "level_up_stages"("session_id", "status");

-- CreateIndex
CREATE UNIQUE INDEX "level_up_stages_session_id_skill_key" ON "level_up_stages"("session_id", "skill");

-- AddForeignKey
ALTER TABLE "level_up_sessions" ADD CONSTRAINT "level_up_sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "level_up_stages" ADD CONSTRAINT "level_up_stages_session_id_fkey" FOREIGN KEY ("session_id") REFERENCES "level_up_sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Safe additive backfill: initialize current_cefr from each user's latest completed PlacementSession
UPDATE "user_profiles" AS up
SET
  "current_cefr" = ps."estimated_cefr",
  "current_cefr_source" = 'PLACEMENT'::"CefrLevelSource",
  "current_cefr_updated_at" = COALESCE(ps."completed_at", ps."started_at")
FROM (
  SELECT DISTINCT ON ("user_id")
    "user_id",
    "estimated_cefr",
    "completed_at",
    "started_at"
  FROM "placement_sessions"
  WHERE "status" = 'COMPLETED'::"SessionStatus"
    AND "estimated_cefr" IS NOT NULL
  ORDER BY "user_id", "completed_at" DESC NULLS LAST, "started_at" DESC
) AS ps
WHERE up."user_id" = ps."user_id"
  AND up."current_cefr" IS NULL;
