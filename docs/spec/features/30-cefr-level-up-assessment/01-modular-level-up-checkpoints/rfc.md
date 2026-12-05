# RFC: Feature 30-01 — Kiến trúc Kỹ thuật Đánh giá Nâng bậc CEFR 4 Chặng

## 1. Thiết kế Cơ sở Dữ liệu (PostgreSQL / Prisma)
- Mở rộng `UserProfile`:
  - `currentCefr` (`CefrLevel?`), `currentCefrSource` (`CefrLevelSource?`: `PLACEMENT | LEVEL_UP_EXAM | ADMIN`), `currentCefrUpdatedAt` (`DateTime?`).
  - Migration đi kèm backfill an toàn từ `PlacementSession` hoàn thành gần nhất nếu `currentCefr IS NULL`.
- Bảng `level_up_sessions` (`LevelUpSession`):
  - Giữ tối đa **1 phiên đang hoạt động** trên mỗi người dùng bằng trường `activeUserId String? @unique` (`VoiceConversation` pattern).
  - Các trạng thái: `IN_PROGRESS`, `AWAITING_RETRY`, `PASSED`, `FAILED`, `EXPIRED`, `ABANDONED`.
- Bảng `level_up_stages` (`LevelUpStage`):
  - Ràng buộc duy nhất `[sessionId, skill]` cho 4 kỹ năng `READING | LISTENING | SPEAKING | WRITING`.
  - Lưu `timeLimitSeconds` (600 cho Reading/Listening), `startedAt`, `expiresAt`, `attemptsUsed`, `maxAttempts` (= 2), `statePayload` (câu hỏi CAT đang làm / prompt Speaking & Writing / danh sách `usedItemIdsHistory` chống lặp đề), `resultPayload`.
- Mở rộng `NotificationType` (`LEVEL_UP_READY`, `LEVEL_UP_PASSED`) và `NotificationTargetType` (`LEVEL_UP`).

## 2. Kiểm soát Đồng thời & Đồng hồ Uy quyền Máy chủ
- Mọi thao tác mutate trên `LevelUpService` đều thực hiện bên trong Prisma transaction kèm `SELECT "id" FROM "users" WHERE "id" = $1::uuid FOR UPDATE`.
- Trước khi trả về hoặc xử lý bất kỳ request nào, `reconcileActiveSession` tự động:
  1. Đóng phiên nếu `session.expiresAt <= now` → `EXPIRED` (xóa `activeUserId`, không cooldown).
  2. Kiểm tra các chặng MCQ đang `IN_PROGRESS`: nếu `now > stage.expiresAt + 3s` → gọi `finalizeMcqStageInTx(..., timedOut = true)` tính điểm các câu đã trả lời trên tổng số 10 câu và cập nhật trạng thái phiên.
- Riêng các lời gọi AI Speaking/Writing bên ngoài (`speakingService.detail`, `writingUseCase.execute`) chạy **ngoài** transaction khóa DB, chỉ mở transaction ngắn để ghi điểm sau khi AI trả kết quả hợp lệ. Nếu AI trả lỗi ≥ 500 hoặc timeout, ném `503 ServiceUnavailableException` và **không tăng `attemptsUsed`**.

## 3. Chính sách Quy đổi Điểm (`level-up.policy.ts`)
- Reading / Listening (10 câu CAT): `score = round1((correctCount ÷ 10) × 100)`. Đạt ≥ 70, Sàn ≥ 60.
- Speaking (`TOPIC` 60s):
  - Nếu `content.status === 'succeeded'` và có `content.overall`: `score = round1(0.5 × acoustic.overall + 0.5 × content.overall)`.
  - Nếu thiếu content scoring: fallback `score = round1(acoustic.overall)`.
  - Đạt ≥ 65, Sàn ≥ 55.
- Writing (`EvaluateCefrWritingUseCase`, ≥ 30 từ):
  - `EXCEEDS_EXPECTATIONS` → 90
  - `MEETS_EXPECTATIONS` → 75
  - `NEEDS_IMPROVEMENT` → `40 + round(18 × masteredGrammarRatio)`
  - Đạt ≥ 70, Sàn ≥ 55.
- Điểm trung bình tổng thể = `(Reading + Listening + Speaking + Writing) ÷ 4`. Đạt khi trung bình ≥ 70 và mọi kỹ năng đều ≥ sàn tương ứng.

## 4. API Endpoints (`@Controller(['api/v1/level-up', 'level-up'])`)
- `GET /overview`: Trạng thái CEFR hiện tại, điều kiện mở khóa, tiến độ mốc, cooldown và phiên active/gần nhất.
- `POST /sessions`: Tạo phiên mới (hoặc trả lại phiên active hiện có).
- `GET /sessions/:sessionId`: Chi tiết phiên và 4 chặng (Zero Leak — ẩn `correctOption` & `explanation` khi chặng chưa hoàn thành).
- `POST /stages/:skill/start`: Khởi tạo hoặc làm lại (`retry: true`) một chặng cụ thể.
- `POST /stages/:skill/answer`: Nộp đáp án từng câu MCQ và nhận câu CAT kế tiếp (hoặc tự chốt chặng ở câu 10).
- `POST /stages/:skill/timeout`: Đồng bộ chốt chặng khi hết 10 phút.
- `POST /stages/SPEAKING/submit` & `GET /stages/SPEAKING/sync`: Gắn kết quả `SpeakingSubmission` vào chặng và chấm điểm / đồng bộ trạng thái xử lý.
- `POST /stages/WRITING/submit`: Chấm bài viết luận CEFR qua AI và cập nhật điểm chặng.
- `POST /sessions/:sessionId/finalize`: Tổng kết ngay ở trạng thái `AWAITING_RETRY`.
- `POST /sessions/:sessionId/abandon`: Hủy phiên và tính cooldown theo quy tắc đã duyệt.
