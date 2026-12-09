# Request for Comments (RFC) - Mobile JSON-based UI Localization Architecture

## Mission (Sứ mệnh)

RFC định nghĩa KIẾN TRÚC KỸ THUẬT (HOW) cho hệ thống đa ngôn ngữ (i18n/l10n) dựa trên JSON trong ứng dụng Mobile Flutter (`apps/mobile`), đảm bảo tương thích với kiến trúc `ChangeNotifier` hiện hữu, an toàn kiểu, không phá vỡ 63 bộ test hiện tại và dễ mở rộng cuốn chiếu trên 226 tệp Dart.

---

# 1. Context (Ngữ cảnh)

- Hiện thực hóa PRD Mobile UI Localization (`docs/spec/features/31-mobile-localization-i18n/01-json-based-ui-localization/prd.md`).
- Tuân thủ quy chuẩn đa ngôn ngữ JSON trong `AGENTS.md` và quy chuẩn Design Tokens trong Feature 29 (`docs/spec/features/29-mobile-design-system-adaptive-ui/01-design-tokens-shared-components/spec.md`).

---

# 2. Problem (Bài toán kỹ thuật)

1. **Truy cập ngoài tầng Widget**: Nhiều chuỗi hiển thị nằm trong các hàm thuần, validator hoặc tầng mạng không có `BuildContext` (như `requiredName`, `validEmail`, `validPassword`, `errorMessage` ở `apps/mobile/lib/features/common.dart`; `ApiFailure` ở `apps/mobile/lib/core/api/api_client.dart`; `learningPurposes`, `cefrLevelNames`, `learningKindLabelVi` ở `apps/mobile/lib/features/profile/profile_constants.dart`; `kShortGrammarTopicLabels` ở `apps/mobile/lib/features/grammar/grammar_catalogue_labels.dart`).
2. **Quy mô phân tán**: 226 tệp Dart (ước tính 1.500–2.500 key dịch) cần cơ chế chia file JSON gọn nhẹ, tránh xung đột khi nhiều nhánh cùng chỉnh sửa.
3. **Bảo toàn 63 tệp test hiện có**: Nhiều unit/widget test đang gọi trực tiếp hàm thuần (ví dụ `homeGreeting()`) hoặc mount `MaterialApp` đơn lẻ mà không bọc wrapper bên thứ ba.
4. **Tính đúng đắn khi dịch thuật**: Dễ xảy ra lệch key, lệch placeholder (`{count}`, `{seconds}`) giữa `vi` và `en`, hoặc lưu nhầm chuỗi đã dịch vào Controller/Cache khiến UI không đổi ngôn ngữ khi người dùng chuyển `vi ↔ en`.

---

# 3. Goals (Mục tiêu)

- **Khả năng bảo trì (Maintainability)**: Chia JSON theo phân hệ (`common`, `errors`, `enums`, `auth`, `profile`, …) với các tệp gọn 100–400 dòng; sinh hằng số `L10nKeys` để IDE gợi ý và bắt lỗi typo lúc biên dịch.
- **Hiệu năng (Performance)**: Nạp song song các tệp JSON của 1 locale qua `Future.wait` lúc khởi tạo/đổi ngôn ngữ; làm phẳng (flatten) thành `Map<String, String>` để tra cứu O(1).
- **Khả năng mở rộng (Scalability)**: Hỗ trợ thêm ngôn ngữ mới chỉ bằng cách bổ sung thư mục `assets/translations/<locale>/` và khai báo trong danh sách `supportedLocales`.

---

# 4. Non-Goals (Ngoài mục tiêu)

- Không xây dựng cơ chế OTA (Over-The-Air) tải bản dịch từ CDN lúc runtime.
- Không thay đổi cấu trúc backend (`UserProfile`), AI Tutor prompt (`reply_vi`) hay từ điển Anh–Việt offline trong RFC này.

---

# 5. Proposed Architecture (Kiến trúc Đề xuất)

## 5.1. Cấu trúc Thư mục Assets & Mã nguồn

```text
apps/mobile/
├── assets/
│   └── translations/
│       ├── vi/
│       │   ├── common.json
│       │   ├── errors.json
│       │   ├── enums.json
│       │   ├── auth.json
│       │   ├── profile.json
│       │   ├── learning.json
│       │   ├── grammar.json
│       │   ├── speaking.json
│       │   ├── vocabulary.json
│       │   ├── ai_tutor.json
│       │   ├── dictionary.json
│       │   ├── placement.json
│       │   ├── level_up.json
│       │   └── notifications.json
│       └── en/
│           └── (cấu trúc tệp và key 1-1 với vi/)
├── lib/
│   └── core/
│       └── l10n/
│           ├── app_localizations.dart      <-- Nạp JSON, flatten, tra cứu, plural, fallback
│           ├── locale_controller.dart      <-- ChangeNotifier + SharedPreferences persistence
│           ├── l10n_keys.dart              <-- Hằng số key sinh tự động từ vi/*.json
│           ├── language_picker_sheet.dart  <-- Bottom Sheet chọn ngôn ngữ (Profile Settings)
│           └── language_toggle_chip.dart   <-- Nút chuyển nhanh VI/EN (Welcome / Auth)
└── tool/
    └── l10n_tool.dart                      <-- Kiểm tra đồng bộ vi/en, placeholder, sinh l10n_keys.dart
```

## 5.2. Thành phần Cốt lõi

1. **`LocaleController` (`ChangeNotifier`)**:
   - Đọc/lưu mã ngôn ngữ vào `SharedPreferences` với key `lingoroad.appLocale` (mặc định `'vi'`).
   - Hỗ trợ `supportedLocales = [Locale('vi'), Locale('en')]`.
   - Cung cấp `Future<void> setLocale(Locale next)` để cập nhật `locale`, lưu xuống bộ nhớ, đồng bộ `ApiClient.localeCode` và gọi `notifyListeners()`.
2. **`AppLocalizations` & `AppLocalizationsDelegate`**:
   - Nạp song song toàn bộ danh sách module JSON của locale mục tiêu qua `rootBundle.loadString(...)` và `Future.wait`.
   - Nạp thêm bộ `vi` làm bản dự phòng (fallback) nếu locale hiện tại khác `vi` để đảm bảo mọi key thiếu ở `en` đều lùi về `vi`.
   - Làm phẳng JSON lồng nhau thành `Map<String, String>` với khóa dạng `<module>.<section>.<key>` (ví dụ `common.actions.retry`, `errors.api.timeout`).
   - Hỗ trợ **named placeholders** (`{name}`, `{count}`, `{seconds}`) và **plural** cho tiếng Anh qua hậu tố `_one` / `_other` khi truyền tham số `count`.
   - Cung cấp 2 kênh truy cập:
     - **Trong Widget**: `context.tr(L10nKeys.commonActionsRetry, args: ...)` (lắng nghe `Localizations.of<AppLocalizations>(context, AppLocalizations)` để tự rebuild khi đổi ngôn ngữ).
     - **Ngoài Widget** (validator, helper thuần, unit test): `AppLocalizations.current.tr(...)` với bản mặc định khởi tạo sẵn dữ liệu `vi` hoặc từ bundle test.
3. **Kết nối tại `MyApp` (`apps/mobile/lib/main.dart`)**:
   - Khởi tạo `LocaleController` (nạp preference trước khi render hoặc đồng bộ với `_SwrStartupShell`).
   - Bọc `MaterialApp` bằng `ListenableBuilder(listenable: localeController, ...)`.
   - Cấu hình `locale`, `supportedLocales` và `localizationsDelegates` gồm `AppLocalizations.delegate`, `GlobalMaterialLocalizations.delegate`, `GlobalWidgetsLocalizations.delegate`, `GlobalCupertinoLocalizations.delegate`.
4. **Script Kiểm định & Sinh mã (`tool/l10n_tool.dart`)**:
   - Chạy qua `dart run tool/l10n_tool.dart`:
     - So sánh 100% danh sách file và danh sách key phẳng giữa `vi/` và `en/`.
     - Đối chiếu tập placeholder `{...}` của từng key giữa `vi/` và `en/`.
     - Sinh lại `lib/core/l10n/l10n_keys.dart` từ `assets/translations/vi/`.
     - Hỗ trợ cờ `--check` (trả về exit code khác 0 nếu có sai lệch hoặc phát hiện chuỗi tiếng Việt có dấu hardcode ở các thư mục đã khóa).

## 5.3. Luồng Dữ liệu (Data Flow)

```text
User chọn "English" (Settings Sheet / Welcome Chip)
  → LocaleController.setLocale(Locale('en'))
  → SharedPreferences.setString('lingoroad.appLocale', 'en')
  → ApiClient.localeCode = 'en' (gắn header Accept-Language: en)
  → notifyListeners()
  → MaterialApp rebuild với locale = Locale('en')
  → AppLocalizationsDelegate.load(Locale('en')) nạp song song assets/translations/en/*.json
  → Toàn bộ Widget gọi context.tr(...) cập nhật văn bản tức thì
```

---

# 6. Domain Impact (Tác động tới các Phân hệ)

- **Core (`lib/core/api/api_client.dart`)**:
  - Thêm thuộc tính `String localeCode` (mặc định `'vi'`) và đính kèm header `'Accept-Language': localeCode` vào mọi request HTTP và SSE.
  - Cập nhật `ApiFailure` để mang thêm `Map<String, dynamic> params` (ví dụ `{'seconds': retrySeconds}` cho HTTP 429) thay vì chỉ ghép chuỗi cứng tiếng Việt.
- **Common & Shared (`lib/features/common.dart`, `lib/features/demo_shell.dart`, `lib/shared/*`)**:
  - `errorMessage(Object error, AppLocalizations l10n)` ánh xạ các `ApiFailure.code` chuẩn (`NETWORK`, `TIMEOUT`, `RATE_LIMITED`, `AUTH_SESSION_CHANGED`, `401`) sang `errors.*`; nếu server trả về `error.message` nghiệp vụ chi tiết và không thuộc nhóm lỗi mạng/hạ tầng chuẩn thì tạm giữ nguyên message đó.
- **11 Feature Modules (`lib/features/*`)**:
  - Chuyển đổi dần theo từng đợt, gỡ `const` tại các widget đang gắn text cố định, thay chuỗi trong `profile_constants.dart` và `grammar_catalogue_labels.dart` bằng hàm nhận `AppLocalizations` (hoặc `BuildContext`).

---

# 7. Data Model Changes (Thay đổi Mô hình Dữ liệu)

- Không thay đổi PostgreSQL / Prisma schema trên Backend.
- Lưu trữ cục bộ trên Mobile qua `SharedPreferences`:
  - Key: `'lingoroad.appLocale'`
  - Kiểu: `String` (`'vi'` | `'en'`)

---

# 8. API Design (Thiết kế API)

- Không thêm hoặc sửa endpoint Backend.
- Bổ sung HTTP Request Header trên `ApiClient`:
  - `Accept-Language: vi` hoặc `Accept-Language: en` (tùy thuộc vào `LocaleController.locale.languageCode`).

---

# 9. Failure Handling (Xử lý Sự cố)

- **Thiếu key ở ngôn ngữ phụ (`en`)**: Tự động fallback về giá trị tương ứng trong bộ `vi`; chỉ trả về chính chuỗi `key` nếu cả `vi` cũng không có (và ghi nhận cảnh báo ở chế độ debug).
- **Thiếu tham số placeholder**: Nếu `args` thiếu key placeholder, giữ nguyên `{placeholder}` thay vì ném `RangeError` hoặc crash UI.
- **Lỗi đọc `SharedPreferences` lúc khởi động**: Bắt ngoại lệ an toàn và mặc định sử dụng `Locale('vi')`.

---

# 10. Security Considerations (Cân nhắc về Bảo mật)

- Không nội suy dữ liệu nhạy cảm (token, email, mật khẩu) vào key dịch hoặc log cảnh báo thiếu key.
- Kiểm soát giá trị đọc từ `SharedPreferences` bằng whitelist `supportedLocales`; mọi giá trị lạ sẽ bị bỏ qua và đưa về `'vi'`.

---

# 11. Performance Considerations (Cân nhắc về Hiệu năng)

- **Thời gian nạp**: Đọc song song ~14 tệp JSON nhỏ (tổng ~150–250KB) bằng `Future.wait` mất < 15ms trên thiết bị thật, không chặn khung hình đầu tiên.
- **Bộ nhớ & Tra cứu**: Chỉ giữ tối đa bản dịch của locale đang active và bản fallback `vi` trong RAM dưới dạng `Map<String, String>` phẳng; tra cứu đạt O(1).
- **Tránh giật khung hình khi đổi ngôn ngữ**: Không khởi tạo lại `SessionController` hay tải lại API Home khi đổi ngôn ngữ (trừ phần UI tự rebuild qua `Localizations`).

---

# 12. Alternatives Considered (Các Giải pháp Thay thế)

- **Lựa chọn A (Đã chọn)**: Tự xây `AppLocalizations` + `LocaleController` đọc JSON chia theo phân hệ + `flutter_localizations` + `tool/l10n_tool.dart`.
  - *Ưu điểm*: Khớp 100% chuẩn JSON của `AGENTS.md`, không cần package bên thứ ba, dùng được ở nơi không có `BuildContext`, không làm gãy 63 tệp test hiện có.
- **Lựa chọn B**: Dùng package `easy_localization`.
  - *Nhược điểm*: Phải bọc root widget bằng `EasyLocalization` và cấu hình async init trong hàng loạt widget test cũ; phụ thuộc thư viện ngoài cho một logic khá đơn giản.
- **Lựa chọn C**: Dùng `flutter gen-l10n` với tệp `.arb`.
  - *Nhược điểm*: Dùng định dạng `.arb` phẳng thay vì JSON phân cấp theo phân hệ; khó dùng ở các hàm thuần và validator không có `BuildContext`.
