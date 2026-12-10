# Request for Comments (RFC) - Contextual AI Tutor Chatbot Architecture

## Mission (Sứ mệnh)

RFC định nghĩa kiến trúc kỹ thuật cho **AI Tutor Chatbot (`AiTutorModule`)** trên Backend NestJS/Prisma và **Giao diện Tutor Đa năng (`features/ai_tutor`)** trên Flutter Mobile.

---

# 1. Context (Ngữ cảnh)

- Hiện thực hóa PRD Contextual AI Tutor Chatbot ([prd.md](prd.md)).
- Kết nối với `MlClientService` (streaming & non-streaming LLM endpoints trên ML service), `PlanningService`, `SpeakingModule` (`ReadAloudResult`), và `PrismaService`.

---

# 2. Problem (Bài toán kỹ thuật)

1. **Streaming SSE qua NestJS & Express**: Cần flush header `text/event-stream` kịp thời, tắt buffering proxy (`X-Accel-Buffering: no`), và hủy request xuống ML service ngay khi client ngắt kết nối (`req.on('close')` → `AbortController.abort()`).
2. **Xây dựng ngữ cảnh học tập phong phú nhưng nhanh**: `AiTutorContextService` phải gom dữ liệu từ nhiều bảng (`UserProfile`, `PlacementSession`, `LearningAttempt`, `LearningDayPlan`, `VocabularyWord`, v.v.); riêng tra cứu từ đơn (`wordContext`) dùng `buildWordLookupContext` nhẹ hơn để giảm độ trễ.
3. **Đồng bộ lịch sử đa thiết bị không phình DB**: Cần giới hạn số phiên, số tin nhắn mỗi phiên và kích thước payload lưu trữ (`JsonB`).

---

# 3. Proposed Architecture (Kiến trúc Đề xuất)

## 3.1. Mô hình Dữ liệu Prisma (`apps/backend/prisma/schema.prisma`)

- **`AiTutorDailyQuota` (`ai_tutor_daily_quotas`)**:
  - Khóa chính tổng hợp `@@id([userId, date])`, lưu `usedCount` (Int) và `updatedAt`.
- **`AiTutorSession` (`ai_tutor_sessions`)**:
  - `id` (UUID), `userId`, `clientSessionId` (`VarChar(80)`), `title` (`VarChar(120)`), `messages` (`JsonB`), `isWeeklyDigest` (Boolean), `createdAt`, `updatedAt`.
  - Ràng buộc: `@@unique([userId, clientSessionId])`, `@@index([userId, updatedAt])`.
- **`AiTutorBookmark` (`ai_tutor_bookmarks`)**:
  - `id` (UUID), `userId`, `messageKey` (`VarChar(100)`), `sessionTitle` (`VarChar(120)`), `noteText` (`Text`), `cardType` (`VarChar(40)?`), `cardSnapshot` (`JsonB?`), `createdAt`.
  - Ràng buộc: `@@unique([userId, messageKey])`, `@@index([userId, createdAt])`.

## 3.2. Thành phần Backend (`apps/backend/src/modules/ai-tutor/`)

- **`AiTutorController`** (`@Controller('ai-tutor')`, `@UseGuards(JwtAuthGuard)`):
  - `GET suggestions`, `POST chat` (Throttle 15/60s), `POST chat/stream` (SSE + `AbortController`, Throttle 15/60s).
  - `GET sessions`, `POST sessions/sync` (Throttle 20/60s), `DELETE sessions/:clientSessionId`, `DELETE sessions`.
  - `GET bookmarks`, `POST bookmarks`, `DELETE bookmarks/:keyOrId`.
  - `GET weekly-digest` (Throttle 10/60s).
  - `POST speaking/score-read-aloud` (`FileInterceptor('file', { limits: { fileSize: 3MB, files: 1, fields: 1, fieldSize: 4096 } })`, Throttle 6/60s).
- **`AiTutorService`**:
  - Điều phối quota, dựng context qua `AiTutorContextService`, gọi `MlClientService` (hỗ trợ SSE `onDelta` / `onFinal` với `StringDecoder`), và xử lý chấm phát âm in-memory.
- **`AiTutorContextService`**:
  - `buildWordLookupContext(userId, cefrHint?)`: Nhẹ, ưu tiên `cefrHint` → `profile.currentCefr` → `placement.estimatedCefr` → `selfAssessedCefr` → `'A1'`.
  - `buildUserContext(userId, now, options)`: Đầy đủ ngữ cảnh học tập cá nhân.
- **`AiTutorStorageService`**:
  - Quản lý `AiTutorDailyQuota` (có fallback in-memory map nếu model chưa khả dụng trong unit test), `AiTutorSession` (giới hạn 30 phiên × 24 tin nhắn), `AiTutorBookmark`, và `WeeklyDigestPayload` (tối đa 8 bản lưu).

## 3.3. Thành phần Mobile (`apps/mobile/lib/features/ai_tutor/`)

- **Quản lý trạng thái & Lưu trữ**: `AiTutorController`, `ai_tutor_controller_flows.dart`, `ai_tutor_controller_persistence.dart`, `AiTutorRepository`, `ai_tutor_models.dart`, `ai_tutor_message_models.dart`, `ai_tutor_offline_assist.dart`.
- **UI Shell & Overlay**: `AiTutorFloatingBubble`, `AiTutorOverlayHost`, `AiTutorOverlayWidgets`, `AiTutorSheet`, `AiTutorSheetViews`, `AiTutorSheetWidgets`, `AiTutorSheetInputWidgets`, `AiTutorHistoryView`, `AiTutorHistoryDialogs`, `AiTutorSettingsTile`.
- **Thẻ Tương tác & Luyện tập**: `AiTutorActionCards`, `AiTutorCards`, `AiTutorDrillCards`, `AiTutorPracticeCards`, `AiTutorQuizCard`, `AiTutorRoleplayCard`, `AiTutorReadAloudPage`, `AiTutorRichText`, `AiTutorBrandAvatar`.

---

# 4. Security & Reliability (Bảo mật & Độ tin cậy)

- Toàn bộ endpoint được bảo vệ bởi `JwtAuthGuard` và `@Throttle` chống lạm dụng LLM/Speech.
- Upload âm thanh `score-read-aloud` kiểm tra chặt kích thước ≤ 3 MB, số lượng file = 1, và MIME `audio/*` hoặc `application/octet-stream`.
- `TutorChatDto` giới hạn chặt độ dài `message` (500), `history` (6 lượt × 1600 ký tự), `recentLookupWords` (10 từ × 50 ký tự) để chống prompt bloat / DoS.
