-- Drop redundant non-unique index already covered by refresh_sessions_token_hash_key
DROP INDEX "refresh_sessions_token_hash_idx";

-- Replace (user_id, status) with composite (user_id, status, completed_at) covering latest completed placement lookup
DROP INDEX "placement_sessions_user_id_status_idx";
CREATE INDEX "placement_sessions_user_id_status_completed_at_idx" ON "placement_sessions"("user_id", "status", "completed_at");

-- Composite indexes for completed attempts, analytics timeframe counts, speaking, voice, level-up cooldowns, and notifications
CREATE INDEX "learning_attempts_user_id_status_submitted_at_idx" ON "learning_attempts"("user_id", "status", "submitted_at");
CREATE INDEX "learning_attempts_status_started_at_idx" ON "learning_attempts"("status", "started_at");
CREATE INDEX "speaking_submissions_user_id_status_completed_at_idx" ON "speaking_submissions"("user_id", "status", "completed_at");
CREATE INDEX "voice_conversations_user_id_ended_at_idx" ON "voice_conversations"("user_id", "ended_at");
CREATE INDEX "level_up_sessions_user_id_from_cefr_cooldown_until_idx" ON "level_up_sessions"("user_id", "from_cefr", "cooldown_until");
CREATE INDEX "user_notifications_user_id_hidden_at_read_at_idx" ON "user_notifications"("user_id", "hidden_at", "read_at");
CREATE INDEX "user_notifications_user_id_hidden_at_created_at_id_idx" ON "user_notifications"("user_id", "hidden_at", "created_at", "id");
