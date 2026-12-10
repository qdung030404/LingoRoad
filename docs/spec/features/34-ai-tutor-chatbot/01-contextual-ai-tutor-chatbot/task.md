# Task Breakdown: Contextual AI Tutor Chatbot

## Mission (Sứ mệnh)

Danh sách công việc triển khai hệ thống AI Tutor Chatbot trên Backend, Prisma và Mobile.

---

# 1. Context (Ngữ cảnh)

- PRD: [prd.md](prd.md)
- RFC: [rfc.md](rfc.md)
- Feature Spec: [spec.md](spec.md)

---

# 2. Implementation Checklist (Danh sách Công việc)

- [x] **Database Schema (`apps/backend/prisma/schema.prisma`)**:
  - [x] Định nghĩa model `AiTutorDailyQuota` (`ai_tutor_daily_quotas`), `AiTutorSession` (`ai_tutor_sessions`), và `AiTutorBookmark` (`ai_tutor_bookmarks`).
- [x] **Backend (`apps/backend/src/modules/ai-tutor/`)**:
  - [x] Xây dựng `ai-tutor.dto.ts` với `TUTOR_QUICK_ACTIONS` (10 actions) và validation chặt chẽ.
  - [x] Xây dựng `AiTutorContextService` (`buildWordLookupContext`, `buildUserContext`).
  - [x] Xây dựng `AiTutorStorageService` (quota ngày, đồng bộ phiên 30×24, bookmark, weekly digest).
  - [x] Xây dựng `AiTutorService` & `AiTutorController` (suggestions, chat, SSE stream + AbortController, sessions, bookmarks, weekly-digest, score-read-aloud).
  - [x] Viết unit test (`ai-tutor.service.spec.ts`).
- [x] **Mobile (`apps/mobile/lib/features/ai_tutor/`)**:
  - [x] Xây dựng `AiTutorController`, persistence, repository, models và `ai_tutor_offline_assist.dart`.
  - [x] Xây dựng `AiTutorFloatingBubble`, `AiTutorOverlayHost`, `AiTutorSheet`, `AiTutorHistoryView`, `AiTutorSettingsTile`.
  - [x] Xây dựng các thẻ tương tác (`AiTutorActionCards`, `AiTutorQuizCard`, `AiTutorRoleplayCard`, `AiTutorDrillCards`, `AiTutorPracticeCards`, `AiTutorReadAloudPage`).
