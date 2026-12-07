-- CreateTable
CREATE TABLE IF NOT EXISTS "ai_runtime_configs" (
    "id" VARCHAR(32) NOT NULL DEFAULT 'default',
    "active_llm_provider" VARCHAR(32) NOT NULL DEFAULT 'auto',
    "gemini_api_key_enc" TEXT,
    "gemini_api_key_last4" VARCHAR(8),
    "gemini_base_url" VARCHAR(500),
    "openai_api_key_enc" TEXT,
    "openai_api_key_last4" VARCHAR(8),
    "openai_base_url" VARCHAR(500),
    "azure_openai_api_key_enc" TEXT,
    "azure_openai_api_key_last4" VARCHAR(8),
    "azure_openai_endpoint" VARCHAR(500),
    "azure_openai_deployment_name" VARCHAR(150),
    "azure_openai_api_version" VARCHAR(64),
    "llm_model_version" VARCHAR(150),
    "speaking_content_model" VARCHAR(150),
    "embedding_model" VARCHAR(150),
    "embedding_base_url" VARCHAR(500),
    "azure_speech_key_enc" TEXT,
    "azure_speech_key_last4" VARCHAR(8),
    "azure_speech_region" VARCHAR(64),
    "updated_by_id" UUID,
    "last_synced_at" TIMESTAMP(3),
    "last_sync_status" VARCHAR(32),
    "last_sync_error" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ai_runtime_configs_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'ai_runtime_configs_updated_by_id_fkey'
    ) THEN
        ALTER TABLE "ai_runtime_configs"
        ADD CONSTRAINT "ai_runtime_configs_updated_by_id_fkey"
        FOREIGN KEY ("updated_by_id") REFERENCES "users"("id")
        ON DELETE SET NULL ON UPDATE CASCADE;
    END IF;
END $$;
