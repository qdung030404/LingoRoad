# Feature Specification: 3-Tier In-App Notifications

## Mission (Sứ mệnh)

Đặc tả hành vi chi tiết của API Thông báo (`NotificationsController`, `NotificationsService`) và giao diện 3 tầng trên Mobile (`apps/mobile/lib/features/notifications/`).

---

# 1. Feature Overview (Tổng quan Tính năng)

- Hệ thống thông báo nội bộ 3 tầng: Banner tức thời trong ứng dụng, Hộp thư thông báo phân trang cursor với badge chưa đọc, và Thẻ thông báo cập nhật ứng dụng.
- Tự động tổng hợp nhắc nhở kế hoạch học ngày và từ vựng FSRS cần ôn mà không tạo thông báo trùng lặp.

---

# 2. User Stories (Câu chuyện Người dùng)

- **Là một học viên**, tôi muốn thấy nhắc nhở rõ ràng khi còn bài học hôm nay hoặc từ vựng sắp quên, và chạm vào thông báo để đi thẳng đến màn hình ôn tập.
- **Là một học viên**, tôi muốn đánh dấu đã đọc hoặc ẩn các thông báo cũ để danh sách luôn gọn gàng.

---

# 3. Detailed Behavior (Hành vi Chi tiết)

### 3.1. Sinh Thông báo Ngày Tự động (`ensureDailyNotifications`)
1. Xác định ngày học hiện tại `date = learningDate(now)`.
2. Kiểm tra `dailyCheckMemo`: nếu còn hạn, bỏ qua truy vấn DB. Nếu đang có promise chạy cho `${userId}:${date}` trong `dailyCheckInFlight`, tái sử dụng promise đó.
3. Kiểm tra 2 `dedupeKey` trong ngày: `daily_plan:${date}` và `vocab_due:${date}`.
   - Với `daily_plan:${date}`: đọc `LearningDayPlan` của ngày, đếm số bài chưa có `LearningAttempt` trạng thái `COMPLETED` trong ngày. Nếu `remainingCount > 0`, tạo thông báo `DAILY_PLAN_READY` trỏ `DAILY_PLAN` (`{ date }`).
   - Với `vocab_due:${date}`: đếm `VocabularyWord` (`deletedAt: null`, `learningState: 'NEEDS_REVIEW'`) và tìm `VocabularyReviewAttempt` đang `IN_PROGRESS`. Nếu có ít nhất 1 trong 2, tạo thông báo `VOCABULARY_REVIEW_DUE` trỏ `VOCABULARY_REVIEW` (`{ needsReviewCount, activeAttemptId? }`).
4. Lưu memo TTL 5 phút (nếu cả 2 đã có) hoặc 1 phút (nếu chưa đủ), tối đa đến hết ngày học hiện tại.

### 3.2. Danh sách & Thao tác Thông báo
1. `GET /notifications?cursor=<uuid>&limit=20`: Chạy `ensureDailyNotifications`, sau đó truy vấn các bản ghi có `hiddenAt: null`, sắp xếp mới nhất trước, trả về danh sách, `nextCursor` và `unreadCount`.
2. `PATCH /notifications/:id/read`: Cập nhật `readAt` nếu chưa đọc (kiểm tra quyền sở hữu `userId`).
3. `POST /notifications/read-all`: Cập nhật `readAt = now()` cho toàn bộ thông báo chưa đọc, chưa ẩn của `userId`.
4. `POST /notifications/hide`: Nhận `ids` (1–100 UUID), cập nhật `hiddenAt = now()` cho các bản ghi thuộc `userId`.

---

# 4. State Machine (Sơ đồ Trạng thái)

### Trạng thái Một Thông báo (`UserNotification`)
`UNREAD (readAt = null, hiddenAt = null)` → `READ (readAt != null, hiddenAt = null)` → `HIDDEN (hiddenAt != null)` (không hiển thị lại).

---

# 5. Business Rules (Quy tắc Nghiệp vụ)

- `dedupeKey` tối đa 160 ký tự, `title` tối đa 200 ký tự; trùng `(userId, dedupeKey)` không tạo bản ghi mới.
- `HideNotificationsDto` bắt buộc mảng không rỗng, các phần tử duy nhất (`ArrayUnique`), tối đa 100 UUID.
- `NotificationListQuery.limit` nằm trong khoảng `1..50` (mặc định `20`).

---

# 6. Edge Cases (Các Trường hợp Ngoại lệ / Biên)

- **Chạm thông báo không thuộc user hoặc ID không tồn tại**: Ném `NotFoundException`.
- **Nhiều request `GET /notifications` song song khi đổi ngày**: `dailyCheckInFlight` gom về 1 lượt kiểm tra DB, đồng thời `createMany({ skipDuplicates: true })` / bắt `P2002` đảm bảo an toàn tuyệt đối.
- **Đổi tài khoản trên Mobile khi request đang chạy**: `NotificationController.active` kiểm tra `!_disposed && isAccountCurrent()` trước khi gọi `notifyListeners()`.

---

# 7. UI/UX Behavior (Hành vi Giao diện Người dùng)

- **Tầng 1 (`InAppNotificationBanner`)**: Hiển thị banner nổi cho thông báo mới chưa nằm trong `_shownBannerKeys`.
- **Tầng 2 (`NotificationsPage`)**: Hỗ trợ kéo làm mới (`refresh`), tải thêm theo `nextCursor`, nút đánh dấu đã đọc tất cả và ẩn thông báo.
- **Tầng 3 (`AppUpdateNoticeCard`)**: Hiển thị thẻ thông báo cập nhật ứng dụng khi `availableUpdate?.release != null` và cho phép đánh dấu đã đọc (`markUpdateRead()`).

---

# 8. API Requirements (Yêu cầu API)

- `GET /notifications` (Query: `cursor`, `limit`) — `JwtAuthGuard`
- `PATCH /notifications/:id/read` — `JwtAuthGuard`
- `POST /notifications/hide` (Body: `{ ids: string[] }`) — `JwtAuthGuard`
- `POST /notifications/read-all` — `JwtAuthGuard`
