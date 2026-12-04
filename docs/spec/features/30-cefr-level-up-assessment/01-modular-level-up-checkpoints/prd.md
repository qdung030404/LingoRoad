# PRD: Feature 30-01 — Modular 4-Stage CEFR Level-Up Checkpoints

## 1. Mục tiêu Sản phẩm (Product Goal)
Cho phép người học LingoRoad nâng cấp **bậc CEFR tổng quát** (`A1 → A2 → B1 → B2 → C1 → C2`) thông qua mô hình **Đánh giá Nâng bậc 4 Chặng Độc lập (Modular Level-Up Checkpoints)** tối ưu cho trải nghiệm di động:

- **Chia nhỏ bài đánh giá 4 kỹ năng** (`READING`, `LISTENING`, `SPEAKING`, `WRITING`) thành 4 chặng rời, lưu trạng thái trên máy chủ trong **cửa sổ 7 ngày**. Người học không bị ép ngồi liên tục 30–40 phút trên điện thoại để hoàn thành cả bài thi một lần.
- **Hai luồng kích hoạt song song**:
  1. **`MILESTONE_PROGRESS` (≥ 80% mốc học tập)**: Khi hoàn thành ≥ 80% bài học mục tiêu (Grammar + Reading + Listening) tại bậc CEFR hiện tại, hệ thống gửi thông báo `LEVEL_UP_READY` mời người học đánh giá nâng bậc.
  2. **`FAST_TRACK` (< 80%)**: Người học đã tiến bộ bên ngoài app vẫn có thể chủ động vào màn `CefrMilestoneDetailPage` để đăng ký thi thử sức / vượt cấp ngay (có kiểm soát cooldown).

## 2. Yêu cầu Chức năng (Functional Requirements)
- **Reading & Listening**: Mỗi chặng gồm **10 câu trắc nghiệm thích ứng (CAT)** kèm **đồng hồ đếm ngược 10 phút (600 giây)** quản lý uy quyền trên máy chủ (`stage.expiresAt`, cộng 3 giây buffer mạng). Khi hết giờ, máy chủ tự động chốt điểm với các câu chưa làm tính 0 điểm; thoát màn hình không tạm dừng đồng hồ.
- **Speaking**: 1 chủ đề `TOPIC` nói tự do (tối đa 60 giây), chấm điểm kết hợp 50% âm học (Azure) + 50% nội dung (LLM); tự động fallback dùng điểm âm học nếu chấm nội dung không khả dụng.
- **Writing**: 1 bài viết luận ngắn theo bậc mục tiêu (tối thiểu 30 từ), chấm qua `EvaluateCefrWritingUseCase` và quy đổi sang thang điểm 0–100.
- **Quy tắc Đạt / Trượt & Làm lại (Retry)**:
  - Reading / Listening: Đạt ≥ 70/100 (≥ 7/10 câu), Sàn ≥ 60/100 (≥ 6/10 câu).
  - Speaking: Đạt ≥ 65/100, Sàn ≥ 55/100.
  - Writing: Đạt ≥ 70/100, Sàn ≥ 55/100.
  - **Đạt tổng thể (`PASSED`)**: Hoàn thành đủ 4/4 chặng, trung bình 4 chặng ≥ 70/100 và **không có chặng nào dưới điểm sàn**.
  - **Làm lại từng chặng (`AWAITING_RETRY`)**: Mỗi chặng chưa đạt ngưỡng chuẩn được làm lại tối đa **1 lần** (`attemptsUsed < 2`) với bộ câu hỏi / đề bài mới trong cửa sổ 7 ngày.
- **Cooldown & Chống lạm dụng**:
  - Kết thúc với trạng thái `FAILED` → áp dụng thời gian chờ **7 ngày** (`cooldownUntil`).
  - Ngoại lệ thân thiện: Nếu người học trượt ở chế độ `FAST_TRACK` và sau đó cày bài học đạt mốc ≥ 80% của bậc hiện tại, hệ thống **gỡ cooldown một lần** để mở khóa lượt thi `MILESTONE_PROGRESS`.
  - Hết hạn 7 ngày (`EXPIRED`) hoặc hủy phiên (`ABANDONED`) khi **chưa có chặng nào trượt (`FAILED`)** → không phạt cooldown. Nếu hủy *sau khi* đã có ít nhất 1 chặng `FAILED` → áp dụng cooldown 7 ngày.
- **Đồng bộ Bậc CEFR & Miễn nhiễm Lỗi AI**:
  - Khi `PASSED`: cập nhật `UserProfile.currentCefr = toCefr` (`LEVEL_UP_EXAM`), nâng sàn `LearningSkillLevel(READING)` lên ít nhất `toCefr` (không hạ nếu đang cao hơn), tạo thông báo `LEVEL_UP_PASSED`, và làm mới `LearningDayPlan` hôm nay.
  - Khi dịch vụ AI (Speaking/Writing) lỗi tạm thời (`503` / timeout), giữ nguyên trạng thái `IN_PROGRESS` và **không tăng `attemptsUsed`**.

## 3. Ngoài Phạm vi (Out of Scope)
- Giao diện quản trị Web Admin CMS cho phiên nâng bậc (triển khai ở giai đoạn sau).
- Chỉnh sửa cơ chế adaptive tự động hiện có của kỹ năng `READING` sau từng bài học.
