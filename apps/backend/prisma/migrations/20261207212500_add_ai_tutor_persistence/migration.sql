-- CreateTable
CREATE TABLE "ai_tutor_daily_quotas" (
    "user_id" UUID NOT NULL,
    "date" VARCHAR(10) NOT NULL,
    "used_count" INTEGER NOT NULL DEFAULT 0,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ai_tutor_daily_quotas_pkey" PRIMARY KEY ("user_id","date")
);

-- CreateTable
CREATE TABLE "ai_tutor_sessions" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "client_session_id" VARCHAR(80) NOT NULL,
    "title" VARCHAR(120) NOT NULL,
    "messages" JSONB NOT NULL DEFAULT '[]',
    "is_weekly_digest" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ai_tutor_sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ai_tutor_bookmarks" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "message_key" VARCHAR(100) NOT NULL,
    "session_title" VARCHAR(120) NOT NULL DEFAULT '',
    "note_text" TEXT NOT NULL,
    "card_type" VARCHAR(40),
    "card_snapshot" JSONB,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ai_tutor_bookmarks_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "ai_tutor_sessions_user_id_updated_at_idx" ON "ai_tutor_sessions"("user_id", "updated_at");

-- CreateIndex
CREATE UNIQUE INDEX "ai_tutor_sessions_user_id_client_session_id_key" ON "ai_tutor_sessions"("user_id", "client_session_id");

-- CreateIndex
CREATE INDEX "ai_tutor_bookmarks_user_id_created_at_idx" ON "ai_tutor_bookmarks"("user_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "ai_tutor_bookmarks_user_id_message_key_key" ON "ai_tutor_bookmarks"("user_id", "message_key");

-- AddForeignKey
ALTER TABLE "ai_tutor_daily_quotas" ADD CONSTRAINT "ai_tutor_daily_quotas_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ai_tutor_sessions" ADD CONSTRAINT "ai_tutor_sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ai_tutor_bookmarks" ADD CONSTRAINT "ai_tutor_bookmarks_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
