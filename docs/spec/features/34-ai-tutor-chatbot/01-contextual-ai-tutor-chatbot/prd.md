# Product Requirements Document (PRD) - Contextual AI Tutor Chatbot

## Mission (Sứ mệnh)

PRD định nghĩa hệ thống **Trợ lý AI Tutor theo ngữ cảnh (`AiTutorChatbot`)** trên toàn hệ sinh thái LingoRoad, cho phép học viên trò chuyện streaming (SSE), giải thích từ/cụm từ ngay trong ngữ cảnh câu, luyện tập tương tác qua các thẻ hành động (Quiz, Story Drill, Translate Drill, Roleplay nhắn tin, Read-Aloud), đồng bộ lịch sử phiên, lưu bookmark và nhận báo cáo tổng kết tuần (`Weekly Digest`).

---

# 1. Problem Statement (Phát biểu Bài toán)

- Trợ lý học tập cũ (Feature 18: `/llm/advisor`, `/llm/exercises`) hoạt động phi trạng thái (stateless), chỉ trả lời đơn lẻ, chưa nắm được ngữ cảnh đầy đủ của học viên (từ vựng FSRS đến hạn, từ hay quên, bài học hôm qua, lỗi sai gần đây, lịch học hiện tại) và chưa có giao diện hội thoại đa phiên trên Mobile.
- Học viên khi đọc bài học hoặc tra từ thường cần giải thích nhanh một từ trong đúng câu đang đọc (`wordContext`), hoặc muốn luyện ngay bằng mini-drill (truyện ngắn FSRS, luyện dịch, roleplay, đọc to chấm phát âm) mà không phải rời ngữ cảnh học.
- Cần kiểm soát hạn mức sử dụng LLM hàng ngày (`DAILY_QUOTA_LIMIT`) để đảm bảo chi phí vận hành ổn định, đồng thời có chế độ hỗ trợ ngoại tuyến (`ai_tutor_offline_assist`) khi mất mạng hoặc hết quota.

---

# 2. Goals & Measurable Outcomes (Mục tiêu & Kết quả có thể đo lường)

- **Phản hồi thời gian thực (Streaming SSE)**: Endpoint `POST /ai-tutor/chat/stream` trả sự kiện `delta` và `final` qua Server-Sent Events, giảm thời gian cảm nhận chờ đợi của học viên.
- **Cá nhân hóa 100% theo ngữ cảnh học tập**: `AiTutorContextService` tự động tổng hợp `current_cefr`, `target_cefr`, `weak_skills`, `yesterday_lessons`, `due_vocab`, `hard_vocab`, `recent_lookup_words`, `recent_mistakes`, `current_schedule`, và `recommended_lessons`.
- **10 Quick Actions chuyên sâu**: Hỗ trợ `VOCAB_EXPLAIN`, `LESSON_RECOMMEND`, `REVIEW_YESTERDAY`, `PRACTICE_PROMPT`, `ERROR_REVIEW`, `FSRS_STORY_DRILL`, `DECK_GENERATE`, `SCHEDULE_ACTION`, `TRANSLATE_DRILL`, `TEXT_ROLEPLAY`.
- **Quản lý phiên, Bookmark & Hạn mức**: Giới hạn `DAILY_QUOTA_LIMIT = 30` lượt/ngày/học viên, đồng bộ tối đa 30 phiên (`MAX_STORED_SESSIONS_PER_USER = 30`), mỗi phiên tối đa 24 tin nhắn (`MAX_MESSAGES_PER_SESSION = 24`).

---

# 3. Non-Goals (Ngoài mục tiêu)

- Không thay thế luồng đàm thoại WebRTC thời gian thực (thuộc Feature 16-04 `AI Voice Live Conversation`).
- Không lưu trữ file ghi âm luyện đọc to (`score-read-aloud`) vĩnh viễn trên ổ đĩa (xử lý in-memory theo Feature 23-02).

---

# 4. Target Users (Người dùng Mục tiêu)

- **Người học (Learner)**: Trao đổi với AI Tutor qua bong bóng nổi (`AiTutorFloatingBubble`) hoặc bottom sheet (`AiTutorSheet`), thực hành các thẻ tương tác, lưu ghi chú bookmark và xem Weekly Digest.

---

# 5. User Journey (Hành trình Người dùng)

1. Học viên mở AI Tutor từ bong bóng nổi (`AiTutorFloatingBubble`), thanh cài đặt hoặc chọn từ vựng trong bài học (`wordContext`).
2. Hệ thống tải gợi ý thông minh (`GET /ai-tutor/suggestions`) kèm hạn mức còn lại (`remainingDailyQuota`) và danh sách phiên đã lưu (`GET /ai-tutor/sessions`).
3. Học viên chọn một Quick Action hoặc nhập câu hỏi (tối đa 500 ký tự). Mobile kết nối `POST /ai-tutor/chat/stream` để hiển thị chữ chạy dần (SSE) và render các thẻ tương tác (`AiTutorQuizCard`, `AiTutorRoleplayCard`, `AiTutorDrillCards`, `AiTutorActionCards`).
4. Học viên có thể bấm "Đọc to" (`AiTutorReadAloudPage`) để chấm phát âm (`POST /ai-tutor/speaking/score-read-aloud`), lưu câu trả lời quan trọng vào Bookmark (`POST /ai-tutor/bookmarks`), hoặc xem báo cáo tuần (`GET /ai-tutor/weekly-digest`).

---

# 6. Functional Requirements (Yêu cầu Chức năng)

- **Gợi ý ngữ cảnh (`GET /ai-tutor/suggestions`)**: Trả về 5+ gợi ý động dựa trên bài học hôm qua và trình độ CEFR.
- **Chat & Streaming SSE (`POST /ai-tutor/chat`, `POST /ai-tutor/chat/stream`)**: Giới hạn `@Throttle({ default: { limit: 15, ttl: 60000 } })`, hỗ trợ `history` (tối đa 6 lượt), `wordContext`, `attemptId`, `recentLookupWords` (tối đa 10 từ).
- **Đồng bộ Phiên (`GET /ai-tutor/sessions`, `POST /ai-tutor/sessions/sync`, `DELETE /ai-tutor/sessions/:clientSessionId`, `DELETE /ai-tutor/sessions`)**: Đồng bộ phiên giữa thiết bị và PostgreSQL.
- **Bookmark (`GET /ai-tutor/bookmarks`, `POST /ai-tutor/bookmarks`, `DELETE /ai-tutor/bookmarks/:keyOrId`)**: Lưu ghi chú và snapshot thẻ tương tác.
- **Weekly Digest (`GET /ai-tutor/weekly-digest`)**: Tổng kết phút học, số bài hoàn thành, từ đã nhớ và đề xuất bài học tuần tới.
- **Chấm Read-Aloud trong Tutor (`POST /ai-tutor/speaking/score-read-aloud`)**: Nhận file âm thanh ≤ 3 MB (`MAX_READ_ALOUD_BYTES`) và `promptText`, trả về `ReadAloudResult`.

---

# 7. Business Rules (Quy tắc Nghiệp vụ)

- Mỗi học viên có tối đa 30 lượt chat AI Tutor mỗi ngày học (`DAILY_QUOTA_LIMIT = 30`).
- Tin nhắn người dùng tối đa 500 ký tự; `selectedText` tối đa 80 ký tự; `sentence` ngữ cảnh tối đa 600 ký tự.
- Lưu tối đa 30 phiên (`MAX_STORED_SESSIONS_PER_USER`), mỗi phiên tối đa 24 tin nhắn (`MAX_MESSAGES_PER_SESSION`), và tối đa 8 Weekly Digest (`MAX_STORED_WEEKLY_DIGESTS`).

---

# 8. Success Criteria (Tiêu chí Thành công)

- Streaming SSE hủy kết nối sạch sẽ khi client đóng request (`AbortController` trên `req.on('close')`).
- Dữ liệu phiên và bookmark đồng bộ nhất quán giữa bộ nhớ cục bộ Mobile và PostgreSQL.
- Chấm phát âm trong Tutor giới hạn dung lượng ≤ 3 MB và kiểm tra MIME `audio/*`.
