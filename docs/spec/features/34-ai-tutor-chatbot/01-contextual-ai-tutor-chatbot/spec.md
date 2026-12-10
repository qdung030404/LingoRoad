# Feature Specification: Contextual AI Tutor Chatbot

## Mission (Sứ mệnh)

Đặc tả hành vi chi tiết của **AI Tutor Chatbot (`AiTutorController`, `AiTutorService`)** và các thành phần giao diện trên Mobile (`apps/mobile/lib/features/ai_tutor/`).

---

# 1. Feature Overview (Tổng quan Tính năng)

- Trợ lý học tập hội thoại thông minh gắn ngữ cảnh CEFR, lộ trình học, từ vựng FSRS và lỗi sai gần đây của học viên.
- Hỗ trợ streaming SSE, 10 Quick Actions, giải thích từ vựng tại chỗ (`wordContext`), các thẻ bài tập tương tác, đồng bộ phiên, bookmark và báo cáo tuần.

---

# 2. User Stories (Câu chuyện Người dùng)

- **Là một học viên**, tôi muốn hỏi AI Tutor về một từ hoặc cấu trúc ngay trong bài học, để được giải thích sát ngữ cảnh và trình độ CEFR của mình.
- **Là một học viên**, tôi muốn luyện nhanh qua thẻ trắc nghiệm, điền từ truyện ngắn FSRS, luyện dịch, roleplay nhắn tin hoặc đọc to ngay trong khung chat, và lưu lại những điểm hay vào Bookmark.

---

# 3. Detailed Behavior (Hành vi Chi tiết)

### 3.1. Lấy Gợi ý & Hạn mức (`GET /ai-tutor/suggestions`)
1. Gọi song song `contextService.buildUserContext(userId)` và `storage.getRemainingQuota(userId, today)`.
2. Trả về `currentCefr`, `remainingDailyQuota`, `dailyLimit` (`30`) và danh sách `suggestions` (gồm `review_yesterday`, `fsrs_story_drill`, `deck_generate`, `translate_drill`, `text_roleplay` với `quickAction` tương ứng).

### 3.2. Chat & Streaming SSE (`POST /ai-tutor/chat`, `POST /ai-tutor/chat/stream`)
1. Validate `TutorChatDto` (`message` ≤ 500 ký tự, `quickAction` thuộc 10 giá trị `TUTOR_QUICK_ACTIONS`, `history` ≤ 6 lượt, `wordContext`, `attemptId`, `recentLookupWords` ≤ 10).
2. Kiểm tra quota trong ngày (`DAILY_QUOTA_LIMIT = 30`). Nếu hết quota, từ chối theo quy định hạn mức.
3. Dựng ngữ cảnh (`buildWordLookupContext` khi có `wordContext`, hoặc `buildUserContext` đầy đủ).
4. Với `/chat/stream`, thiết lập header `Content-Type: text/event-stream; charset=utf-8`, `Cache-Control: no-cache, no-transform`, `X-Accel-Buffering: no`, phát sự kiện `event: delta` cho từng đoạn text và `event: final` khi hoàn tất kèm `remainingDailyQuota`.

### 3.3. Đồng bộ Phiên & Bookmark
1. `POST /ai-tutor/sessions/sync`: Nhận danh sách phiên từ Mobile (mỗi phiên tối đa 24 tin nhắn), hợp nhất và giữ tối đa 30 phiên mới nhất per user.
2. `DELETE /ai-tutor/sessions/:clientSessionId` & `DELETE /ai-tutor/sessions`: Xóa 1 phiên hoặc toàn bộ phiên của user.
3. `GET/POST/DELETE /ai-tutor/bookmarks`: Lưu hoặc xóa ghi chú theo `messageKey` duy nhất trên từng user.

### 3.4. Weekly Digest & Read-Aloud Practice
1. `GET /ai-tutor/weekly-digest`: Tổng hợp `totalMinutes`, `completedLessons`, `rememberedWords`, `currentCefr`, `targetCefr`, `summaryVi`, `focusNextWeekVi`, `recommendedLesson`.
2. `POST /ai-tutor/speaking/score-read-aloud`: Nhận multipart `file` (≤ 3 MB) + `promptText`, trả về `ReadAloudResult`.

---

# 4. State Machine (Sơ đồ Trạng thái)

### Trạng thái Lượt Chat Mobile (`AiTutorController`)
`IDLE` → `STREAMING` (nhận SSE `delta` cập nhật bong bóng tin nhắn) → `COMPLETED` (nhận `final`, render thẻ tương tác, cập nhật `remainingDailyQuota`) hoặc `OFFLINE_ASSIST` / `ERROR`.

---

# 5. Business Rules (Quy tắc Nghiệp vụ)

- Hạn mức mặc định: `DAILY_QUOTA_LIMIT = 30` lượt/ngày theo `learningDate`.
- Giới hạn lưu trữ: `MAX_STORED_SESSIONS_PER_USER = 30`, `MAX_MESSAGES_PER_SESSION = 24`, `MAX_STORED_WEEKLY_DIGESTS = 8`.
- `scoreReadAloud` từ chối ngay nếu thiếu file hoặc MIME không phải `audio/*` / `application/octet-stream`.

---

# 6. Edge Cases (Các Trường hợp Ngoại lệ / Biên)

- **Người dùng đóng app/sheet giữa lúc SSE đang stream**: `req.on('close')` kích hoạt `abortController.abort()`, dừng đọc stream từ ML service mà không ghi lỗi crash.
- **Mất mạng hoặc ML service tạm gián đoạn**: Mobile chuyển sang `ai_tutor_offline_assist.dart` để hỗ trợ tra cứu/gợi ý cơ bản tại chỗ.
- **Hết hạn mức ngày**: Hiển thị thông báo hạn mức còn lại = 0 và thời điểm reset sang ngày học mới.

---

# 7. UI/UX Behavior (Hành vi Giao diện Người dùng)

- **Bong bóng nổi (`AiTutorFloatingBubble`)**: Có thể bật/tắt trong `AiTutorSettingsTile`, kéo thả bám cạnh màn hình qua `AiTutorOverlayHost`.
- **Khung chat (`AiTutorSheet`)**: Hiển thị chip Quick Actions, lịch sử phiên (`AiTutorHistoryView`), thẻ Quiz/Drill/Roleplay tương tác trực tiếp và nút đọc to (`AiTutorReadAloudPage`).

---

# 8. API Requirements (Yêu cầu API)

- `GET /ai-tutor/suggestions` — `JwtAuthGuard`
- `POST /ai-tutor/chat` — `JwtAuthGuard`, `@Throttle(15/60s)`
- `POST /ai-tutor/chat/stream` — `JwtAuthGuard`, SSE, `@Throttle(15/60s)`
- `GET /ai-tutor/sessions`, `POST /ai-tutor/sessions/sync`, `DELETE /ai-tutor/sessions/:clientSessionId`, `DELETE /ai-tutor/sessions` — `JwtAuthGuard`
- `GET /ai-tutor/bookmarks`, `POST /ai-tutor/bookmarks`, `DELETE /ai-tutor/bookmarks/:keyOrId` — `JwtAuthGuard`
- `GET /ai-tutor/weekly-digest` — `JwtAuthGuard`, `@Throttle(10/60s)`
- `POST /ai-tutor/speaking/score-read-aloud` — `JwtAuthGuard`, multipart ≤ 3 MB, `@Throttle(6/60s)`
