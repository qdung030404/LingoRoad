UPDATE "user_notifications"
SET "hidden_at" = CURRENT_TIMESTAMP
WHERE "type" = 'SPEAKING_RESULT_READY'
  AND "dedupe_key" LIKE 'speaking:%'
  AND "hidden_at" IS NULL;
