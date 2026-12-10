# Request for Comments (RFC) - 3-Tier In-App Notifications Architecture

## Mission (Sứ mệnh)

RFC định nghĩa kiến trúc kỹ thuật của hệ thống **Thông báo trong ứng dụng 3 tầng (`NotificationsModule` & `features/notifications`)**, bao gồm mô hình dữ liệu `UserNotification`, cơ chế sinh thông báo ngày chống trùng lặp, API phân trang cursor và quản lý trạng thái trên Mobile.

---

# 1. Context (Ngữ cảnh)

- Hiện thực hóa PRD 3-Tier In-App Notifications ([prd.md](prd.md)).
- Tích hợp với `PlanningModule` (`learningDate`, `learningDayStart`, `LearningDayPlan`), `VocabularyModule` (`VocabularyWord`, `VocabularyReviewAttempt`), `LevelUpModule`, `SpeakingModule`, và `AppUpdateService` trên Mobile.

---

# 2. Problem (Bài toán kỹ thuật)

1. **Race condition khi nhiều request đồng thời kích hoạt `ensureDailyNotifications`**: Mở app có thể gọi song song nhiều API; nếu không khóa in-flight và xử lý lỗi unique `P2002`, sẽ gây lỗi hoặc truy vấn dư thừa.
2. **Chi phí kiểm tra DB mỗi lần list**: Kiểm tra `LearningDayPlan`, `LearningAttempt`, `VocabularyWord`, `VocabularyReviewAttempt` liên tục mỗi lần user mở tab sẽ tạo tải không cần thiết.
3. **Phân tách cập nhật ứng dụng (local/release check) và thông báo server**: Bản cập nhật app đến từ `AppUpdateService`, cần gộp mượt mà vào `unreadCount` và danh sách UI mà không cần lưu giả vào DB.

---

# 3. Proposed Architecture (Kiến trúc Đề xuất)

## 3.1. Mô hình Dữ liệu Prisma (`apps/backend/prisma/schema.prisma`)

- **Enum `NotificationType`**: `DAILY_PLAN_READY`, `DAILY_GOAL_MET`, `SKILL_LEVEL_CHANGED`, `PLACEMENT_COMPLETED`, `VOCABULARY_REVIEW_DUE`, `SPEAKING_RESULT_READY`, `LEVEL_UP_READY`, `LEVEL_UP_PASSED`.
- **Enum `NotificationTargetType`**: `DAILY_PLAN`, `LESSON`, `VOCABULARY_REVIEW`, `PROFILE`, `SPEAKING`, `LEVEL_UP`, `NONE`.
- **Model `UserNotification` (`user_notifications`)**:
  - `id` (UUID), `userId` (UUID, cascade delete), `type`, `title` (`VarChar(200)`), `body` (`Text`), `targetType`, `targetPayload` (`JsonB?`), `dedupeKey` (`VarChar(160)`), `readAt` (`DateTime?`), `hiddenAt` (`DateTime?`), `createdAt`.
  - Ràng buộc & Chỉ mục: `@@unique([userId, dedupeKey])`, `@@index([userId, createdAt, id])`, `@@index([userId, readAt])`, `@@index([userId, hiddenAt, readAt])`, `@@index([userId, hiddenAt, createdAt, id])`.

## 3.2. Thành phần Backend (`apps/backend/src/modules/notifications/`)

- **`NotificationsController`** (`@Controller('notifications')`, `@UseGuards(JwtAuthGuard)`):
  - `GET /notifications`: `@Header('Cache-Control', 'private, no-store')`, nhận `NotificationListQuery` (`cursor?: UUID`, `limit?: 1..50` mặc định 20).
  - `PATCH /notifications/:id/read`: Đánh dấu 1 thông báo đã đọc.
  - `POST /notifications/read-all`: Đánh dấu tất cả thông báo chưa đọc thành đã đọc.
  - `POST /notifications/hide`: Nhận `HideNotificationsDto` (`ids: UUID[]`, tối đa 100 phần tử, không rỗng, không trùng lặp).
- **`NotificationsService`**:
  - `createNotification(input, tx?)`: Cắt độ dài an toàn (`dedupeKey` ≤ 160, `title` ≤ 200), ưu tiên `createMany({ skipDuplicates: true })` và fallback bắt `P2002`.
  - `ensureDailyNotifications(userId)`:
    - Single-flight map `dailyCheckInFlight` theo `${userId}:${date}`.
    - LRU memo `dailyCheckMemo` (tối đa `DAILY_CHECK_MAX_ENTRIES = 2000`): TTL 5 phút (`DAILY_CHECK_COMPLETE_TTL_MS`) nếu cả 2 thông báo ngày đã tồn tại, hoặc 1 phút (`DAILY_CHECK_INCOMPLETE_TTL_MS`) nếu chưa đủ, và luôn giới hạn không vượt quá mốc bắt đầu ngày học kế tiếp (`nextDayStartMs`).
    - Phương thức `invalidateDailyCheck(userId?)` cho phép các module khác xóa memo khi trạng thái học tập thay đổi.

## 3.3. Thành phần Mobile (`apps/mobile/lib/features/notifications/`)

- **`NotificationController` (`ChangeNotifier`)**:
  - Giữ `accountId` và `isAccountCurrent` callback để chặn cập nhật trạng thái khi đã đổi tài khoản.
  - Quản lý `_items`, `_unreadCount`, `_nextCursor`, `_currentBanner`, `_shownBannerKeys`, `_availableUpdate`, `_hasUnreadUpdate`.
  - `unreadCount` trả về `_unreadCount + (hasUnreadUpdate ? 1 : 0)`.
- **3 Tầng Giao diện**:
  - Tầng 1: `InAppNotificationBanner` & `NotificationBanners` (banner nổi trong app).
  - Tầng 2: `NotificationsPage` (hộp thư thông báo phân trang, đọc/ẩn).
  - Tầng 3: `AppUpdateNoticeCard` (thẻ thông báo phiên bản mới gắn `AppUpdateService`).

---

# 4. Security & Privacy (Bảo mật & Quyền riêng tư)

- Mọi endpoint yêu cầu `JwtAuthGuard` và lọc truy vấn theo `userId` từ `@CurrentUser('sub')`, chống IDOR khi đọc/ẩn thông báo.
- Header `Cache-Control: private, no-store` ngăn proxy/trình duyệt lưu cache dữ liệu thông báo cá nhân.
