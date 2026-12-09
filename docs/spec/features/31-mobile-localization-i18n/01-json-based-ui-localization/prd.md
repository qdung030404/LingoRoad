# Product Requirements Document (PRD) - Mobile UI Localization (JSON-based i18n)

## Mission (Sứ mệnh)

PRD định nghĩa YÊU CẦU SẢN PHẨM (WHAT & WHY) cho tính năng đa ngôn ngữ giao diện (UI Localization) trên ứng dụng di động LingoRoad (`apps/mobile`), chuyển toàn bộ văn bản giao diện đang hardcode sang hệ thống tệp JSON chuẩn hóa.

---

# 1. Problem Statement (Phát biểu Bài toán)

- **Thực trạng**: Toàn bộ `apps/mobile/lib` (226 tệp Dart trên 11 phân hệ tính năng, `core/`, `shared/`) hiện đang hardcode chuỗi văn bản hiển thị bằng tiếng Việt trực tiếp trong widget, hàm validator, hằng số enum và thông báo lỗi client. `apps/mobile/pubspec.yaml` chưa cấu hình `flutter_localizations` hay hạ tầng dịch thuật JSON.
- **Tác động**:
  - Không thể chuyển đổi ngôn ngữ giao diện sang tiếng Anh (`en`) hoặc mở rộng thêm ngôn ngữ khác.
  - Vi phạm quy chuẩn đa ngôn ngữ của workspace (`AGENTS.md`: bắt buộc tách chuỗi hiển thị ra tệp JSON như `vi.json` / `en.json`).
  - Khó kiểm soát nhất quán thuật ngữ, lỗi chính tả và xử lý số nhiều / tham số động khi ứng dụng tiếp tục mở rộng.

---

# 2. Goals & Measurable Outcomes (Mục tiêu & Kết quả có thể đo lường)

- **Hỗ trợ song ngữ UI ngay từ đầu**: Hỗ trợ đầy đủ Tiếng Việt (`vi` - mặc định) và Tiếng Anh (`en`) cho toàn bộ thành phần giao diện người dùng (UI Chrome) trên mobile.
- **Đổi ngôn ngữ tức thì**: Người dùng chuyển đổi `vi ↔ en` tại màn hình Cài đặt và màn hình Welcome/Đăng nhập không cần khởi động lại ứng dụng; lựa chọn được lưu cục bộ bền vững.
- **Không hồi quy (Zero Regression)**: Toàn bộ 63 bộ kiểm thử hiện có trong `apps/mobile/test/` tiếp tục pass trong suốt quá trình chuyển đổi cuốn chiếu.
- **Đảm bảo chất lượng tĩnh 100%**: 100% key, cấu trúc thư mục và danh sách placeholder (`{name}`, `{count}`, `{seconds}`…) khớp nhau tuyệt đối giữa bộ JSON `vi` và `en`; 0 chuỗi UI tiếng Việt bị bỏ sót trong các phân hệ đã chuyển đổi.

---

# 3. Non-Goals (Ngoài mục tiêu)

Để giữ phạm vi gọn, an toàn và tránh phình to (scope creep), đợt triển khai này **KHÔNG** bao gồm:
- Tự động đổi ngôn ngữ theo cài đặt hệ điều hành ở lần mở ứng dụng đầu tiên (mặc định luôn là `vi` để không làm bất ngờ người dùng hiện tại).
- Thay đổi database schema (`UserProfile` trong `apps/backend/prisma/schema.prisma`) hoặc API đồng bộ `locale` xuyên thiết bị.
- Bản địa hóa nội dung phản hồi AI Tutor (`reply_vi`), chấm điểm Speaking/Writing từ Backend/ML, thông báo push từ server, hoặc dữ liệu từ điển Anh–Việt offline.
- Dịch nội dung học thuật tiếng Anh (bài đọc Reading, câu mẫu Speaking, transcript Listening, câu ví dụ từ vựng, ký hiệu IPA) hoặc dữ liệu người dùng tự tạo (tên bộ thẻ từ vựng).
- Bản địa hóa cổng Web (`apps/web-frontend`).

---

# 4. Target Users (Người dùng Mục tiêu)

- **Người học (Learner)**: Người dùng quen giao diện tiếng Việt (mặc định) và người dùng muốn sử dụng app bằng giao diện tiếng Anh (`en`).
- **Kỹ sư phát triển (Developers / AI Agents)**: Cần cấu trúc JSON rõ ràng theo phân hệ, key có kiểu an toàn (autocomplete) và công cụ kiểm tra tự động để tránh hardcode text mới.

---

# 5. User Journey (Hành trình Người dùng)

1. **Người dùng mới tại màn hình Welcome / Đăng nhập (`WelcomePage` / `AuthPage`)**:
   - Mặc định app hiển thị Tiếng Việt (`vi`).
   - Người dùng chạm nút chuyển nhanh `VI / EN` → toàn bộ tiêu đề, mô tả, nút bấm, nhãn form và thông báo validation chuyển tức thì sang Tiếng Anh (`en`) và được lưu lại.
2. **Người dùng đã đăng nhập tại trang Hồ sơ (`ProfileSettingsSection`)**:
   - Người dùng mở mục **Ngôn ngữ / Language** trong phần *Cài đặt & Tài khoản*.
   - Bottom Sheet hiển thị danh sách ngôn ngữ (`Tiếng Việt`, `English`) kèm trạng thái đang chọn.
   - Người dùng chọn ngôn ngữ mới → Bottom Sheet đóng, toàn bộ ứng dụng (tab bar, màn hình hiện tại, widget hệ thống như TimePicker) cập nhật tức thì mà không mất phiên đăng nhập hoặc dữ liệu đang học.

---

# 6. Functional Requirements (Yêu cầu Chức năng)

- **FR-01**: Cung cấp 2 ngôn ngữ giao diện `vi` (mặc định) và `en` từ các tệp JSON phân tách theo phân hệ trong `apps/mobile/assets/translations/`.
- **FR-02**: Lưu lựa chọn ngôn ngữ cục bộ trên thiết bị qua `SharedPreferences` và khôi phục ngay khi khởi động ứng dụng.
- **FR-03**: Cho phép đổi ngôn ngữ tại runtime qua `ProfileSettingsSection` (Bottom Sheet) và `WelcomePage` (nút chuyển nhanh `VI/EN`).
- **FR-04**: Tích hợp `flutter_localizations` để các thành phần gốc của Flutter (`Material`, `Cupertino`, `TimePicker`, menu ngữ cảnh) tự động đổi ngôn ngữ đồng bộ.
- **FR-05**: Gửi sẵn header `Accept-Language` (`vi` hoặc `en`) trong mọi request của `ApiClient` để sẵn sàng cho giai đoạn mở rộng Backend sau này.
- **FR-06**: Bản địa hóa các thông báo lỗi chuẩn phía client (`NETWORK`, `TIMEOUT`, `RATE_LIMITED`, `401`, generic) và lỗi validation form; giữ nguyên thông báo nghiệp vụ chi tiết từ server nếu có.

---

# 7. Business Rules (Quy tắc Nghiệp vụ)

- **BR-01 (Ranh giới ngôn ngữ học thuật)**: Tuyệt đối không dịch nội dung tiếng Anh mục tiêu (Target Language), mã CEFR (`A1`–`C2`), mã enum giao tiếp API (`GRAMMAR`, `READ_ALOUD`, `DAILY_COMMUNICATION`), và tên thương hiệu `LingoRoad`.
- **BR-02 (Fallback an toàn)**: Nếu một key chưa có trong tệp `en`, hệ thống phải tự động lùi về giá trị của `vi`, tuyệt đối không hiển thị chuỗi rỗng hoặc làm crash giao diện.
- **BR-03 (Đơn vị & Múi giờ)**: Giữ nguyên quy chuẩn hiển thị thời gian theo múi giờ `Asia/Ho_Chi_Minh` (GMT+7); chỉ bản địa hóa nhãn ngày/tháng và đơn vị thời gian (`Hôm nay` / `Today`, `phút` / `min`).
- **BR-04 (Số nhiều & Tham số)**: Các chuỗi có số đếm trong tiếng Anh phải hỗ trợ dạng số ít/số nhiều (`_one` / `_other`); các tham số động phải dùng named placeholder (`{count}`, `{name}`, `{seconds}`) thay vì nối chuỗi rời.
