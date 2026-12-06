# Bản thảo đồ án LingoRoad - đối chiếu 05/12/2026

Tệp bàn giao: `LingoRoad_DATN_D29_BanThao_2026-12-05.docx`.

Bản dựng kiểm tra có 49 trang vật lý, gồm 4 trang bìa/lót/phiếu, 7 trang tiền văn và 38 trang nội dung. Có 6 chương, 17 bảng được đánh số, 13 hình và 9 công thức Word có thể sửa. Bảng chữ viết tắt không tính vào 17 bảng đánh số. Có Heading gốc, bookmark, mục lục dạng trường TOC với nội dung đã tính trang, và liên kết tài liệu tham khảo.

## Nguồn và phạm vi

- Thông tin nhóm, giảng viên, tên đề tài, lớp và phân công: DOCX tiến độ đợt 2 do người dùng cung cấp. Không suy ra tỷ lệ đóng góp từ lịch sử Git.
- Quy cách: 14 trang PDF Phụ lục 3 của QĐ 449/QĐ-HV ngày 09/03/2026 do người dùng cung cấp. A4, lề trái 3 cm, trên/dưới/phải 2 cm, header/footer 1 cm; nội dung Times New Roman 13 pt, bảng 12 pt, giãn dòng nội dung 1,15; số La Mã và Ả Rập tách phần.
- Nguồn kỹ thuật: HEAD `eec1ea6` cộng thay đổi cục bộ đang có; mobile khai báo `1.0.8+4012`. Không sửa mã nguồn ứng dụng hoặc bản thảo có sẵn ngoài thư mục này.
- Đã tra nguồn gốc CEFR, DKT, DKVMN, SAINT+, EdNet, IRT/EAP và tài liệu kỹ thuật; URL nằm trong Word.
- Giữ tài nguyên minh họa cũ với chú thích nguồn, không khẳng định ảnh phản ánh mọi thay đổi mới nhất. Sơ đồ kiến trúc 4.1 được tổng hợp lại cho bản này để khớp tên các thẻ điều hướng.

## Bằng chứng thực hiện trong lượt này

- Jest: `level-up.policy.spec.ts` và `vocabulary-review.service.spec.ts`, 2/2 suite và 32/32 test đạt, đầu ra ghi 14,518 giây.
- `npm run seed:all:validate --workspace apps/backend`: mã thoát 0, Placement/Grammar/Learning payload hợp lệ.
- Đối chiếu 16 thư mục mô-đun và 35 khai báo Prisma model.
- Kiểm tra hình thức qua bản dựng PDF và ảnh từng trang; không có chữ ra ngoài vùng an toàn của trang. Chỉ có một trang lót trắng có chủ ý.
- 97 mục Heading/chú thích định vị đúng trang; liên kết của 11 nguồn trực tuyến tồn tại trong gói DOCX. Có 9 đối tượng công thức OMML.

Không chạy lại toàn bộ bộ test, benchmark CAT, huấn luyện KT, thử tải, dịch vụ Azure hoặc nghiệm thu Android trong lượt này. Số liệu CAT/KT ghi rõ là báo cáo lưu sẵn. Hai dòng SAINT+ không được tự gán là hai thiết lập siêu tham số vì nguồn thiếu run ID/seed. Không coi FSRS simulator là scheduler từ vựng mobile hoặc endpoint KT là bằng chứng KT đang điều khiển lộ trình.

## Khi chỉnh sửa và nộp

1. Thay trang phiếu tham chiếu bằng phiếu giao nhiệm vụ có chữ ký thật; xác nhận phân công và điền ngày ký. Không coi vùng chữ ký trong bản thảo là đã phê duyệt.
2. Đóng băng commit/học liệu, bổ sung log nghiệm thu cuối và thay ảnh cũ nếu cần.
3. Sau khi sửa trong Word, cập nhật mục lục qua References/Update Table hoặc chọn mục lục rồi nhấn F9. Danh mục bảng/hình đang là liên kết với số trang được dựng sẵn; cần cập nhật số trang sau các chỉnh sửa làm đổi phân trang.
4. Kiểm tra lại font, công thức, ngắt trang và chân trang trên máy dùng để in. Bìa cứng đỏ, chữ vàng và gáy thuộc bước in đóng quyển.

## Tái dựng

`report_content.py` chứa nội dung; `build_report.py` tạo Word. Các hình minh họa cũ được lấy tương đối từ `docs/thesis/assets`; hình `architecture-reviewed.png` thuộc riêng bản thảo này.

Quy trình: chạy builder lần đầu, render DOCX bằng renderer tài liệu của Codex, chạy builder với `--pdf <bản-PDF-vừa-render>` để tính trang rồi render và kiểm tra lại. Khi thay tiêu đề, chạy lượt đầu không có `--pdf` vì tiêu đề mới chưa tồn tại trong PDF cũ. Không chạy builder ghi đè file Word sau khi đã chỉnh trực tiếp mà chưa sao lưu bản chỉnh.
