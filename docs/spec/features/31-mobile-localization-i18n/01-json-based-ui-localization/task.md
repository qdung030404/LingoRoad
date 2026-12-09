# Task Breakdown: Mobile JSON-based UI Localization (Rollout Plan)

## Mission (Sứ mệnh)

Danh sách các đợt công việc (Tasks) triển khai cuốn chiếu tính năng đa ngôn ngữ UI (`vi` / `en`) cho `apps/mobile`, đảm bảo mỗi đợt độc lập, dễ kiểm chứng và luôn giữ toàn bộ test suite pass.

---

# 1. Context (Ngữ cảnh)

Liên kết tài liệu:
- PRD: [prd.md](prd.md)
- RFC: [rfc.md](rfc.md)
- Feature Spec: [spec.md](spec.md)

---

# 2. Danh sách Các Đợt Triển khai (Phased Tasks)

## Đợt 1: Hạ tầng `core/l10n`, Công cụ `tool/l10n_tool.dart` & Nút chuyển Ngôn ngữ
- **Phạm vi IN**:
  - Thêm `flutter_localizations` (sdk: flutter) và khai báo `assets/translations/vi/`, `assets/translations/en/` trong `apps/mobile/pubspec.yaml`.
  - Xây dựng `apps/mobile/lib/core/l10n/`: `locale_controller.dart`, `app_localizations.dart`, `l10n_keys.dart`, `language_picker_sheet.dart`, `language_toggle_chip.dart`.
  - Xây dựng `apps/mobile/tool/l10n_tool.dart` (kiểm tra đồng bộ key/placeholder giữa `vi` và `en`, sinh `l10n_keys.dart`).
  - Tạo các tệp JSON khởi đầu: `common.json`, `errors.json`, `enums.json`, `auth.json`, `profile.json` (phần chọn ngôn ngữ).
  - Kết nối `LocaleController` vào `MyApp` (`apps/mobile/lib/main.dart`), gắn `Accept-Language` vào `ApiClient` (`apps/mobile/lib/core/api/api_client.dart`).
  - Thêm mục chọn ngôn ngữ vào `ProfileSettingsSection` (`apps/mobile/lib/features/profile/profile_settings_page.dart`) và nút `VI/EN` vào `WelcomePage` (`apps/mobile/lib/features/auth/welcome_page.dart`).
  - Viết test mới cho `LocaleController`, `AppLocalizations` (placeholder, plural, fallback `en → vi`) và widget test chuyển ngôn ngữ.
- **Tiêu chí hoàn thành**: `l10n_tool.dart --check` pass, `dart analyze` sạch, 63 test cũ + test mới pass.

## Đợt 2: Tầng Lõi & Thành phần Dùng chung (`core`, `common`, `demo_shell`, `shared`)
- **Phạm vi IN**:
  - Refactor `ApiFailure` trong `apps/mobile/lib/core/api/api_client.dart` để mang `code` + `params` (`retryAfterSeconds`), dịch lỗi chuẩn qua `errors.json` tại `apps/mobile/lib/features/common.dart`.
  - Chuyển đổi `apps/mobile/lib/features/common.dart`, `apps/mobile/lib/features/demo_shell.dart`, `apps/mobile/lib/features/profile/profile_constants.dart` (các nhãn `learningPurposes`, `cefrLevelNames`, `learningKindLabelVi`, `formatKindsSummary`).
  - Chuyển đổi toàn bộ 13 tệp trong `apps/mobile/lib/shared/`.
- **Phạm vi OUT**: Chưa động vào các màn hình chi tiết của 11 feature.

## Đợt 3: Nhóm Feature Nhỏ (29 tệp Dart)
- **Phạm vi IN**: Chuyển đổi theo thứ tự:
  1. `auth` (3 tệp) + `auth.json`
  2. `placement` (4 tệp) + `placement.json`
  3. `grammar` (6 tệp, bao gồm `grammar_catalogue_labels.dart`) + `grammar.json`
  4. `notifications` (7 tệp) + `notifications.json`
  5. `level_up` (9 tệp) + `level_up.json`
- **Tiêu chí hoàn thành**: Sau mỗi feature chạy `l10n_tool.dart --check`, `dart analyze` và các test liên quan của feature đó.

## Đợt 4: Nhóm Feature Trung bình (47 tệp Dart)
- **Phạm vi IN**: Chuyển đổi theo thứ tự:
  1. `dictionary` (12 tệp) + `dictionary.json` (giữ nguyên dữ liệu nghĩa từ điển Anh–Việt)
  2. `profile` (16 tệp) + `profile.json`
  3. `ai_tutor` (19 tệp) + `ai_tutor.json` (chỉ dịch UI chrome, giữ nguyên `reply_vi` từ server)

## Đợt 5: Nhóm Feature Lớn (118 tệp Dart)
- **Phạm vi IN**: Chia nhỏ theo sub-domain để review gọn:
  1. `vocabulary` (27 tệp) + `vocabulary.json`
  2. `speaking` (34 tệp) + `speaking.json` (giữ nguyên câu đọc mẫu tiếng Anh và IPA)
  3. `learning` (57 tệp, chia 3 đợt con: Home & Progress → Lesson, Practice & SRS → Writing, Reading & Listening) + `learning.json`

## Đợt 6: Kiểm định Toàn diện & Rà soát Adaptive UI
- **Phạm vi IN**:
  - Bật chế độ quét chuỗi tiếng Việt hardcode trong `tool/l10n_tool.dart --check` trên toàn bộ `apps/mobile/lib/`.
  - Kiểm tra hiển thị ở cả `vi` và `en` trên màn hình hẹp (`< 340dp`) tại các khu vực dễ tràn chữ (Chip CEFR, Tab bar, Bottom nav, Card lộ trình, Nút bấm).
  - Chạy toàn bộ `dart analyze` và full test suite (`apps/mobile/test/`).

---

# 3. Dependencies (Sự phụ thuộc)

- Đợt 2 phụ thuộc hoàn toàn vào Đợt 1 (`core/l10n`).
- Các Đợt 3, 4, 5 có thể thực hiện song song theo từng feature độc lập sau khi Đợt 2 hoàn tất.
- Đợt 6 là cổng nghiệm thu cuối cùng trước khi hoàn tất tính năng.
