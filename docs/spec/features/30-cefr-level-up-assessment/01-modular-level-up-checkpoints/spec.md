# SPEC: Feature 30-01 — Modular 4-Stage CEFR Level-Up Assessment

## 1. Bất biến Hệ thống (System Invariants)
1. **Single Active Session**: Một người dùng chỉ có tối đa một `LevelUpSession` có `activeUserId != null` tại mọi thời điểm (`IN_PROGRESS` hoặc `AWAITING_RETRY`).
2. **Zero Answer Leak**: Khi chặng Reading/Listening ở trạng thái `IN_PROGRESS`, DTO trả về tuyệt đối không bao gồm `correctOption`, `explanation` hay danh sách câu hỏi tương lai chưa được CAT chọn.
3. **Server-Authoritative Timer**: Thời hạn 600 giây của Reading và Listening được ấn định bằng `stage.expiresAt = startedAt + 600s` trên máy chủ; mọi thao tác đọc/nộp sau `expiresAt + 3s` tự động kết thúc chặng với số câu chưa trả lời bằng 0 điểm.
4. **Anti-Replay & Non-Repetition**:
   - Đáp án câu MCQ chỉ được chấp nhận khi `itemId === statePayload.currentItem.id`.
   - Khi làm lại (`retry`), `usedItemIdsHistory` / `usedPromptIdsHistory` đảm bảo không lặp lại câu hỏi/đề đã dùng ở lượt trước nếu ngân hàng còn đề khả dụng (với Listening C1/C2 tạm fallback về tập `B2` có `irtB` cao nhất).
   - `SpeakingSubmission` phải thuộc chính `userId`, đúng `promptId` của chặng, có `createdAt ≥ stage.startedAt - 5s`, và chưa từng được chấm cho lượt khác.
5. **AI Failure Safety**: Lỗi `5xx`/timeout/`FAILED`/`UNKNOWN` từ Speaking AI hoặc Writing AI không bao giờ làm tăng `attemptsUsed` hoặc làm mất tiến độ các chặng khác trong cùng phiên.
6. **Non-Downgrade Floor Sync**: Nâng bậc thành công từ `fromCefr` lên `toCefr` không bao giờ hạ bậc `LearningSkillLevel(READING)` nếu người học đang ở bậc cao hơn `toCefr`.
7. **Placement Retake Precedence**: Nếu người học làm lại `PlacementSession` mới nhất sau lần nâng bậc (`completedAt ≥ currentCefrUpdatedAt`), `UserProfile.currentCefr` được đồng bộ theo kết quả Placement mới nhất đó.

## 2. Giao diện Mobile (`apps/mobile/lib/features/level_up/`)
- Mọi màn hình bọc trong `SafeArea`, dùng 100% Design Tokens (`AppColors`, `AppRadius`, `AppSpacing`, `AppShadows`, `AppTextStyles`, `AppBorders`), bố cục thích ứng không cắt xén thông tin CEFR hay điểm số.
- 3 điểm vào chính:
  1. `LevelUpMilestoneBanner` trên `CefrMilestoneDetailPage`.
  2. Hộp thư thông báo & banner in-app (`LEVEL_UP_READY`, `LEVEL_UP_PASSED` → mở `LevelUpHubPage`).
  3. `LevelUpHomeCard` gọn nhẹ trên `HomeDashboard` (chỉ hiển thị khi có phiên `IN_PROGRESS`/`AWAITING_RETRY` hoặc `MILESTONE_READY` ≥ 80%).
- Tại `LevelUpResultPage`, khi `PASSED` và `currentCefr ≥ targetCefr`, hiển thị nút phụ rõ ràng cho phép người học chủ động nâng `targetCefr` thêm 1 bậc (không tự động ghi đè ngầm).
