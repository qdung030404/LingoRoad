# Feature Specification: Mobile JSON-based UI Localization

## Mission (Sứ mệnh)

Đặc tả hành vi chi tiết (WHAT & HOW AT BEHAVIOR LEVEL) cho tính năng đa ngôn ngữ giao diện (`vi` / `en`) trên ứng dụng Mobile Flutter LingoRoad.

---

# 1. Feature Overview (Tổng quan Tính năng)

- Cung cấp hệ thống dịch thuật UI dựa trên các tệp JSON phân tách theo phân hệ trong `apps/mobile/assets/translations/vi/` và `en/`.
- Cho phép người dùng chuyển đổi giữa Tiếng Việt (`vi`) và Tiếng Anh (`en`) ngay trong ứng dụng tại màn hình Cài đặt Hồ sơ và màn hình Welcome/Đăng nhập.

---

# 2. User Stories (Câu chuyện Người dùng)

- **Là một người học mới**, tôi muốn có thể chuyển nhanh giữa Tiếng Việt và Tiếng Anh ngay ở màn hình Welcome/Đăng nhập để đọc hiểu hướng dẫn và đăng ký tài khoản bằng ngôn ngữ tôi quen thuộc.
- **Là một người học đang sử dụng app**, tôi muốn đổi ngôn ngữ giao diện trong phần Cài đặt & Tài khoản mà không bị đăng xuất hay mất tiến trình học hiện tại.
- **Là một người học tiếng Anh**, tôi muốn khi đổi giao diện sang Tiếng Anh thì nội dung bài học, câu mẫu luyện nói, bài đọc và phần tra từ điển Anh–Việt vẫn giữ nguyên tính chính xác học thuật.

---

# 3. Detailed Behavior (Hành vi Chi tiết)

## 3.1. Khởi tạo Ngôn ngữ lúc Mở App
- Khi ứng dụng khởi động, `LocaleController` đọc key `lingoroad.appLocale` từ `SharedPreferences`.
- Nếu chưa có giá trị hoặc giá trị không nằm trong `['vi', 'en']`, hệ thống mặc định chọn `'vi'`.
- `ApiClient` được cập nhật `localeCode` tương ứng để gắn header `Accept-Language` cho mọi request.

## 3.2. Đổi Ngôn ngữ trong Trang Hồ sơ (`ProfileSettingsSection`)
- Trong danh sách cài đặt tại `apps/mobile/lib/features/profile/profile_settings_page.dart`, hiển thị thêm mục **Ngôn ngữ / Language** (kèm nhãn ngôn ngữ hiện tại: `Tiếng Việt` hoặc `English`).
- Khi người dùng chạm vào mục này, mở `LanguagePickerSheet` (Bottom Sheet dùng `AppRadius.bottomSheetRadius` và bọc `SafeArea`).
- Người dùng chạm vào ngôn ngữ mong muốn → lưu vào `SharedPreferences` → cập nhật `LocaleController` → đóng Bottom Sheet → toàn bộ UI đang mở tự động render lại theo ngôn ngữ mới.

## 3.3. Đổi Ngôn ngữ nhanh ở Màn hình Welcome / Đăng nhập (`WelcomePage`)
- Ở góc trên của `WelcomePage` (`apps/mobile/lib/features/auth/welcome_page.dart`), hiển thị `LanguageToggleChip` nhỏ gọn (`VI | EN`) nằm trong vùng an toàn `SafeArea`.
- Khi chạm, ngôn ngữ chuyển đổi ngay lập tức giữa `vi` và `en`, đồng thời cập nhật toàn bộ slide giới thiệu, nút bấm và form đăng nhập/đăng ký khi chuyển sang `AuthPage`.

## 3.4. Quy tắc Format Chuỗi, Placeholder & Số nhiều
- Placeholder sử dụng cú pháp `{tenThamSo}`, ví dụ:
  - `vi`: `"Đã lưu vào: {deckName}"`, `"Bạn đang thao tác quá nhanh. Vui lòng đợi {seconds}s rồi thử lại."`
  - `en`: `"Saved to: {deckName}"`, `"You are acting too fast. Please wait {seconds}s and try again."`
- Số nhiều (Plural) cho giá trị đếm `count`:
  - Tra cứu `<key>_one` nếu `count == 1` và `<key>_other` nếu `count != 1`; nếu ngôn ngữ hiện tại (ví dụ `vi`) không phân biệt số ít/số nhiều thì dùng trực tiếp `<key>` hoặc `<key>_other`.

---

# 4. State Machine (Sơ đồ Trạng thái Locale)

```text
UNINITIALIZED (Khởi động app)
  ──(Đọc SharedPreferences)──> READY (vi | en)
  ──(Người dùng chọn ngôn ngữ mới)──> UPDATING (Lưu prefs & nạp JSON)
  ──(Hoàn tất nạp)──> READY (ngôn ngữ mới)
```

---

# 5. Business Rules (Quy tắc Nghiệp vụ)

- **Phân loại nội dung**:
  - **Được dịch**: Toàn bộ nhãn điều hướng, tiêu đề, nút bấm, nhãn form, empty state, dialog, thông báo lỗi client/validation, nhãn enum (`learningPurposes`, `cefrLevelNames`, `learningKind`, nhãn chủ điểm ngữ pháp tĩnh).
  - **Không dịch**: Nội dung bài học tiếng Anh, câu mẫu Speaking, transcript Listening, IPA, tên thương hiệu `LingoRoad`, mã CEFR (`A1`–`C2`), tên deck/từ vựng do người dùng nhập.
- **Không lưu text đã dịch trong State/Cache**: Các controller (`LearningController`, `HomeCache`, `SpeakingController`, v.v.) chỉ lưu enum/mã lỗi/dữ liệu thô; việc ánh xạ sang chuỗi hiển thị thực hiện tại tầng Presentation (`build()`).
- **Xử lý lỗi API (`ApiFailure`)**:
  - Các mã chuẩn (`NETWORK`, `TIMEOUT`, `RATE_LIMITED`, `AUTH_SESSION_CHANGED`, `401`) luôn hiển thị theo bản dịch client trong `errors.json`.
  - Lỗi nghiệp vụ chi tiết từ server (`error.message` khác rỗng) được giữ nguyên hiển thị cho tới khi Backend hỗ trợ đa ngôn ngữ.

---

# 6. Edge Cases (Các Trường hợp Ngoại lệ / Biên)

- **Thiếu key trong `en/*.json`**: Tự động lấy chuỗi tương ứng từ `vi/*.json`; không hiển thị `null` hoặc chuỗi rỗng.
- **Bấm chọn lại đúng ngôn ngữ đang dùng**: `setLocale` bỏ qua việc ghi đè và nạp lại không cần thiết, chỉ đóng Bottom Sheet.
- **Màn hình hẹp (< 340dp) khi chuyển sang Tiếng Anh**: Chuỗi tiếng Anh có thể dài hơn tiếng Việt (hoặc ngược lại). Mọi nút bấm, chip CEFR, tab và thẻ bài học phải tuân thủ 7 bước Adaptive UI trong Feature 29 (không dùng `TextOverflow.ellipsis` làm cắt mất điểm số, trạng thái bài học hay cấp độ CEFR).
- **Widget Test không bọc `AppLocalizations.delegate`**: Khi `Localizations.of<AppLocalizations>(context, AppLocalizations)` trả về `null` (như trong các unit/widget test cũ), helper `context.tr(...)` phải fallback an toàn về `AppLocalizations.current` (mặc định `vi`).

---

# 7. UI/UX Behavior (Hành vi Giao diện Người dùng)

- **Bottom Sheet chọn ngôn ngữ**: Tuân thủ `AppRadius.bottomSheetRadius`, `AppSpacing`, `AppColors`, hiển thị tên bản địa của từng ngôn ngữ (`Tiếng Việt`, `English`) kèm biểu tượng check ở ngôn ngữ đang chọn.
- **Nút chuyển nhanh trên `WelcomePage`**: Đảm bảo độ tương phản rõ ràng trên nền tối/gradient của màn hình Welcome, kích thước vùng chạm tối thiểu `44×44` dp theo chuẩn khả năng tiếp cận.

---

# 8. API Requirements (Yêu cầu API)

- Mọi request từ `ApiClient` (`apps/mobile/lib/core/api/api_client.dart`) đính kèm header:
  - `Accept-Language: <vi|en>`
- Không thay đổi endpoint hoặc payload của Backend.

---

# 9. Event Requirements (Yêu cầu về Sự kiện)

- Không phát sự kiện phân tích hoặc hàng đợi mới trong phạm vi đợt này.

---

# 10. Acceptance Criteria (Tiêu chí Nghiệm thu)

- Chuyển đổi `vi ↔ en` hoạt động tức thì tại `ProfileSettingsSection` và `WelcomePage`, được giữ nguyên sau khi tắt mở lại app.
- Các thành phần Flutter gốc (`TimePicker`, dialog mặc định, copy/paste menu) đổi ngôn ngữ đồng bộ với app.
- `dart run tool/l10n_tool.dart --check` pass 100% (0 key thiếu, 0 placeholder lệch).
- `dart analyze` trên `apps/mobile` đạt 0 error, 0 warning mới.
- Toàn bộ 63 bộ test hiện có + bộ test mới cho `core/l10n` pass 100%.
