# Task Breakdown: 3-Tier In-App Notifications

## Mission (Sứ mệnh)

Danh sách công việc triển khai hệ thống Thông báo trong ứng dụng 3 tầng trên Backend và Mobile.

---

# 1. Context (Ngữ cảnh)

- PRD: [prd.md](prd.md)
- RFC: [rfc.md](rfc.md)
- Feature Spec: [spec.md](spec.md)

---

# 2. Implementation Checklist (Danh sách Công việc)

- [x] **Database Schema (`apps/backend/prisma/schema.prisma`)**:
  - [x] Định nghĩa enum `NotificationType`, `NotificationTargetType` và model `UserNotification` (`user_notifications`) với `@@unique([userId, dedupeKey])` và các index đọc/ẩn.
- [x] **Backend (`apps/backend/src/modules/notifications/`)**:
  - [x] Xây dựng `NotificationsDto` (`NotificationListQuery`, `HideNotificationsDto`, `CreateNotificationInput`, `NotificationView`).
  - [x] Xây dựng `NotificationsService` (`createNotification` chống trùng lặp `P2002`, `ensureDailyNotifications` với `dailyCheckMemo` + `dailyCheckInFlight`, `list`, `markRead`, `markAllRead`, `hide`, `invalidateDailyCheck`).
  - [x] Xây dựng `NotificationsController` (`GET /notifications`, `PATCH /:id/read`, `POST /hide`, `POST /read-all`) với `JwtAuthGuard` và `Cache-Control: private, no-store`.
  - [x] Viết unit test (`notifications.service.spec.ts`).
- [x] **Mobile (`apps/mobile/lib/features/notifications/`)**:
  - [x] Xây dựng `notification_models.dart` và `notification_repository.dart`.
  - [x] Xây dựng `NotificationController` (`ChangeNotifier`, đồng bộ `unreadCount` + `hasUnreadUpdate`, bảo vệ đổi tài khoản).
  - [x] Xây dựng UI 3 tầng: `InAppNotificationBanner` / `NotificationBanners`, `NotificationsPage`, và `AppUpdateNoticeCard`.
