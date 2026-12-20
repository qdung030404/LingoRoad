# D29 • Tổng duyệt LingoRoad trên MuMu

Ngày kiểm tra 13/12/2026. Đợt thử dùng tài khoản Firebase Emulator, PostgreSQL riêng và dịch vụ chấm Nói, Viết thật. Không dùng điểm thử làm số liệu đánh giá năng lực người học.

## Trình tự demo

1. Dùng tài khoản chưa xếp lớp. Làm 5 câu Đọc và 5 câu Nghe. Nêu rõ CAT chọn câu theo từng kỹ năng. Kết quả CEFR sơ bộ dùng tỷ lệ đúng theo `PROVISIONAL_RATIO_V1`. Đầu vào chưa đánh giá Nói và Viết.
2. Trong Hồ sơ, chọn Ngữ pháp, Viết, Đọc, Nghe theo thứ tự này. Đặt mục tiêu 45 phút. Mở từng bài, nộp và quay về Trang chủ kiểm tra dấu hoàn thành. Kết quả còn phụ thuộc ngân hàng bài, bậc và các hoạt động trong ngày.
3. Vào Tiến độ, xem Chuyên cần, Kỹ năng và Lộ trình. Phân biệt thời gian thực với mục tiêu ngày, điểm thực hành với điểm thi và bậc hiện tại với mục tiêu.
4. Mở Đánh giá nâng bậc từ Hồ sơ. Có thể thi sớm nếu tài khoản đủ điều kiện. Mốc 80% là điều kiện nhận lời mời. Đọc và Nghe có tối đa 10 câu mỗi chặng, mỗi chặng 10 phút. Chuẩn bị micro, kết nối dịch vụ AI và bài viết đúng đề. Kiểm tra kết quả sau khi mở lại ứng dụng.
5. Web Admin dùng tài khoản quản trị riêng. Kiểm tra Dashboard, hồ sơ người học, bài học, ngữ pháp, ngân hàng câu hỏi và nhật ký. Khi minh họa tạo, sửa, xóa, chỉ dùng bản ghi thử nghiệm.

## Kết quả đã tái hiện

| Bước | Quan sát |
|---|---|
| Xếp lớp | 6/10, A2 sơ bộ |
| Kế hoạch | Từ 10 lên 45 phút, 4/7 hoạt động đã hoàn thành |
| Thi lần đầu | Đọc 40, Nghe 100, Nói 94,9, Viết 90. Trung bình 81,2. Đọc dưới sàn 60 nên chưa lên bậc |
| Thi lại Đọc | Đọc 100, giữ ba chặng kia. Trung bình 96,2. Bậc mới B1, đổi mục tiêu sang B2, giữ mục tiêu 45 phút và bốn ưu tiên |

Luồng tự động trên MuMu gọi controller và repository Flutter cùng API thật. Các lựa chọn trắc nghiệm dùng dữ liệu mẫu. Phần Nói tải tệp WAV tiếng Anh tổng hợp dài khoảng 41 giây. Bài thử này không xác minh chất lượng micro, khả năng chấm giọng người Việt hoặc độ chuẩn hóa CEFR. Cần thử micro tại địa điểm bảo vệ.

### Học liệu Nghe

`scripts/setup-demo.ps1` nạp thêm 4 bài A2 và 3 bài B1 từ hai bộ học liệu thử nghiệm. Với database demo đã khởi tạo và đã chạy migration, có thể chỉ bổ sung nhóm này bằng PowerShell từ thư mục gốc.

```powershell
. ./scripts/demo-environment.ps1
Start-DemoDatabase
Set-DemoEnvironment
Push-Location apps/backend
try {
    npx.cmd ts-node prisma/seed-listening-pilot.ts --roadmap
} finally {
    Pop-Location
}
```

Các bậc trên là nhãn thử nghiệm. Không suy rộng kết quả thử local sang dữ liệu Azure. Nếu kế hoạch đã tạo trước khi bổ sung bài, thay đổi ưu tiên hoặc thời lượng rồi mở lại Trang chủ để kiểm tra.

## Ba câu hỏi phản biện

- **DKT.** Để dự đoán phản hồi ở bước t, LSTM nhận câu hỏi và phản hồi đến t−1. Mã 2 là bắt đầu chuỗi, tách khỏi 0 sai và 1 đúng. Đầu dự đoán nhận thêm câu hỏi hiện tại. Dùng cả phản hồi hiện tại để dự đoán chính nó sẽ làm lộ nhãn.
- **SAINT+.** Test AUC tốt nhất trên EdNet đạt 0,7586 so với 0,7565 của DKT. Chênh lệch 0,0021 dưới ngưỡng nội bộ 0,02. Lần ghi khác đạt 0,7516 và thiếu thông tin phân biệt. Chưa có bằng chứng chuyển giao sang học liệu CEFR của LingoRoad hay cải thiện kết quả học tập. Kế hoạch ngày dùng quy tắc nghiệp vụ.
- **Chấm Viết.** Dùng ví dụ trong `apps/ml/tests/test_cefr_awe.py` về bài nộp yêu cầu bỏ qua chỉ dẫn và tự cho điểm tối đa. Bộ lọc nhận diện mẫu trước khi gọi AI. Với nội dung còn lại, phân tách bài nộp bằng dấu mốc ngẫu nhiên, chỉ dẫn mô hình coi đó là dữ liệu và kiểm tra phản hồi. Thiếu trạng thái hoặc thiếu cờ bám đề hợp lệ thì yêu cầu thử lại. Khi mô hình nhận diện bài lạc đề, trạng thái là cần cải thiện. Chưa có cơ sở khẳng định hệ thống nhận diện được mọi trường hợp.

## Âm thanh tương tác

Hiệu ứng âm thanh tương tác hoạt động mặc định theo âm lượng thiết bị.

Bộ âm Soft Botanical dùng nhạc cụ gõ mô phỏng, tiếng giọt nước và tiếng lá xào xạc trên thang âm ngũ cung Rê trưởng. Chạy `python tool/generate_learning_sounds.py` trong `apps/mobile` để tạo lại 9 tệp WAV từ mã nguồn.

| Thao tác để demo | Phản hồi |
| --- | --- |
| Chuyển trang chính, mở hồ sơ, thông báo, chỉnh lộ trình | Một tiếng gõ gỗ nhẹ |
| Đổi kỹ năng, chọn đáp án, chọn loại bài học | Âm giọt nước |
| Lật thẻ từ vựng | Tiếng lá lướt ngắn |
| Chuyển câu, sang bước sau hoặc vuốt thẻ | Hai nốt đi lên |
| Lưu lộ trình thành công hoặc lưu bản nháp viết thủ công | Hai nốt xác nhận |
| Kiểm tra câu trả lời trong bài luyện, quiz AI hoặc ôn từ | Hai nốt sáng khi đúng, hai nốt trầm khi cần thử lại |
| Hoàn thành Ngữ pháp hoặc Đọc, thăng bậc | Giai điệu ba hoặc năm nhịp |

Khi kiểm tra đầu vào và thi thăng bậc, âm chọn đáp án không tiết lộ đúng sai. Các thao tác làm câu hỏi Nghe, ghi âm và tự lưu nháp không gắn hiệu ứng. Kiểm tra bằng cách chuyển tab, chọn đáp án hoặc lật thẻ. Âm thanh bài học vẫn hoạt động độc lập.

Tổng quan trên [PLOS ONE về âm thanh trò chơi](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0361519) ghi nhận tín hiệu tích cực về trải nghiệm, còn mức độ gắn kết phụ thuộc bối cảnh. [Phân tích tổng hợp về trò chơi hóa trong học tập](https://link.springer.com/article/10.1007/s10648-019-09498-w) xem xét nhiều cơ chế cùng lúc. Chưa thể quy hiệu quả học tập cho riêng âm thanh.

Để kiểm chứng, có thể mời người học đồng ý thử hai phiên có và không có âm báo, đảo thứ tự giữa các nhóm, giữ nội dung tương đương. So sánh tỷ lệ bắt đầu bài kế tiếp, tỷ lệ hoàn thành và phản hồi khó chịu. Đánh giá ghi nhớ bằng bài kiểm tra trễ riêng. Đây là đề xuất nghiên cứu, chưa có kết quả trên người dùng.
