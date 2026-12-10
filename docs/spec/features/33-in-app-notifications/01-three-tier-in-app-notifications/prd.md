# Product Requirements Document (PRD) - 3-Tier In-App Notifications

## Mission (Sứ mệnh)

PRD định nghĩa hệ thống **Thông báo trong ứng dụng 3 tầng (`In-App Notifications`)**, giúp học viên không bỏ lỡ kế hoạch học trong ngày, từ vựng cần ôn FSRS, kết quả chấm Speaking, cột mốc kỹ năng/CEFR Level-Up và thông báo cập nhật ứng dụng mà không phụ thuộc push notification ngoài.

---

# 1. Problem Statement (Phát biểu Bài toán)

- Học viên thường quên quay lại hoàn thành bài học trong ngày (`DAILY_PLAN_READY`), bỏ lỡ phiên ôn tập từ vựng FSRS đến hạn (`VOCABULARY_REVIEW_DUE`), hoặc không biết khi nào bài thi Speaking / Level-Up đã có kết quả.
- Nếu sinh thông báo lặp lại mỗi lần người dùng mở app sẽ gây spam; ngược lại, nếu truy vấn DB nặng mỗi lần chuyển tab sẽ ảnh hưởng hiệu năng Backend.
- Cần một cơ chế thông báo **3 tầng** (1: Banner nổi bật trong app, 2: Hộp thư thông báo có badge chưa đọc + phân trang cursor, 3: Thẻ thông báo cập nhật phiên bản ứng dụng `AppUpdateNoticeCard`) có khử trùng lặp (`dedupeKey`) và ẩn/đọc mượt mà.

---

# 2. Goals & Measurable Outcomes (Mục tiêu & Kết quả có thể đo lường)

- **Zero Spam (Khử trùng lặp 100%)**: Mọi thông báo có `dedupeKey` duy nhất trên từng `userId` (`@@unique([userId, dedupeKey])`), đảm bảo cùng một sự kiện trong ngày không tạo bản sao.
- **Điều hướng sâu (Deep-Link Actionable)**: 100% thông báo gắn `targetType` (`DAILY_PLAN`, `LESSON`, `VOCABULARY_REVIEW`, `PROFILE`, `SPEAKING`, `LEVEL_UP`, `NONE`) và `targetPayload` để chạm vào là mở đúng màn hình đích.
- **Hiệu năng truy vấn cao**: Danh sách thông báo dùng cursor-based pagination (`limit` 1–50, mặc định 20), tắt cache trình duyệt (`Cache-Control: private, no-store`), kết hợp memoization phía server (`dailyCheckMemo`).

---

# 3. Non-Goals (Ngoài mục tiêu)

- Không bao gồm gửi Push Notification qua FCM/APNs nền hoặc Email marketing trong phạm vi tính năng này.
- Không cho phép người dùng tự tạo hoặc gửi thông báo cho người dùng khác.

---

# 4. Target Users (Người dùng Mục tiêu)

- **Người học (Learner)**: Nhận nhắc nhở học tập, xem danh sách thông báo, đánh dấu đã đọc từng mục hoặc tất cả, ẩn thông báo không còn cần thiết, và xem thông báo cập nhật app.

---

# 5. User Journey (Hành trình Người dùng)

1. Học viên mở ứng dụng hoặc làm mới bảng tin; hệ thống tự động kiểm tra thông báo ngày (`ensureDailyNotifications`) và trả về danh sách thông báo kèm số lượng chưa đọc (`unreadCount`).
2. Nếu có thông báo mới quan trọng chưa hiện trong phiên, `InAppNotificationBanner` hiển thị banner nổi phía trên để học viên chạm điều hướng nhanh.
3. Học viên bấm chuông thông báo để mở `NotificationsPage`, xem thẻ cập nhật ứng dụng (`AppUpdateNoticeCard` nếu có bản mới) và danh sách thông báo từ server.
4. Học viên chạm một thông báo → hệ thống gọi `PATCH /notifications/:id/read` và điều hướng tới màn hình tương ứng; hoặc chọn "Đọc tất cả" (`POST /notifications/read-all`) / ẩn bớt (`POST /notifications/hide`).

---

# 6. Functional Requirements (Yêu cầu Chức năng)

- **8 loại thông báo (`NotificationType`)**: `DAILY_PLAN_READY`, `DAILY_GOAL_MET`, `SKILL_LEVEL_CHANGED`, `PLACEMENT_COMPLETED`, `VOCABULARY_REVIEW_DUE`, `SPEAKING_RESULT_READY`, `LEVEL_UP_READY`, `LEVEL_UP_PASSED`.
- **Tự động sinh thông báo hàng ngày**: Kiểm tra kế hoạch ngày (`LearningDayPlan` vs `LearningAttempt` hoàn thành trong ngày theo `learningDate`) và từ vựng cần ôn (`VocabularyWord` trạng thái `NEEDS_REVIEW` hoặc `VocabularyReviewAttempt` đang `IN_PROGRESS`).
- **Đánh dấu đã đọc & Ẩn hàng loạt**: Hỗ trợ `PATCH /notifications/:id/read`, `POST /notifications/read-all`, và `POST /notifications/hide` (tối đa 100 UUID mỗi lần).
- **Tích hợp App Update**: `NotificationController` cộng thêm 1 vào `unreadCount` khi `hasUnreadUpdate = true` và hiển thị `AppUpdateNoticeCard`.

---

# 7. Business Rules (Quy tắc Nghiệp vụ)

- Thời gian ngày học tính theo helper `learningDate(now)` / `learningDayStart(date)` (`Asia/Ho_Chi_Minh`).
- Thông báo đã bị ẩn (`hiddenAt != null`) không hiển thị lại trong danh sách `GET /notifications`.
- Khi người dùng chuyển tài khoản trên Mobile, `NotificationController` kiểm tra `isAccountCurrent` để không cập nhật UI từ response của tài khoản cũ.

---

# 8. Success Criteria (Tiêu chí Thành công)

- Không phát sinh thông báo trùng lặp khi nhiều request đồng thời gọi `GET /notifications` (`dailyCheckInFlight` + `skipDuplicates` + `P2002` handling).
- Mọi thao tác đọc/ẩn đồng bộ ngay trên badge số lượng chưa đọc ở thanh điều hướng Mobile.
