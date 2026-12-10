# Request for Comments (RFC) - CEFR Grammar Tree & DAG Architecture

## Mission (Sứ mệnh)

RFC định nghĩa kiến trúc kỹ thuật cho phân hệ **Ngữ pháp (`GrammarModule`)** trên Backend NestJS/Prisma và **Giao diện Cây Ngữ pháp (`features/grammar`)** trên Flutter Mobile.

---

# 1. Context (Ngữ cảnh)

- Hiện thực hóa PRD CEFR Grammar Tree & Practice ([prd.md](prd.md)).
- Tái sử dụng `AssessmentSafeMapper` và `AssessmentSafeItemDto` từ `AssessmentModule` để phục vụ câu hỏi luyện tập ngữ pháp an toàn (không lộ đáp án thô trước khi nộp).
- Tích hợp với `LearningLesson` (`kind = GRAMMAR`, `grammarTopicId`) trong CSDL Prisma.

---

# 2. Problem (Bài toán kỹ thuật)

1. **Truy vấn cây ngữ pháp nhiều tầng + đếm số bài thực hành**: Nếu truy vấn trực tiếp toàn bộ quan hệ cha-con, cạnh tiên quyết và `groupBy` bảng `AssessmentItem` mỗi lần mở màn hình sẽ gây tải lớn lên PostgreSQL.
2. **Hỗ trợ cả khách (Guest) lẫn học viên đã đăng nhập**: Danh mục ngữ pháp cần xem được ngay cả khi chưa gắn trạng thái cá nhân, nhưng khi có JWT phải ghép thêm trạng thái tiến độ người học (`LearnerGrammarStatus`).
3. **Đảm bảo tính không chu trình (DAG)**: Admin thêm cạnh tiên quyết có thể vô tình tạo vòng lặp `A → B → A`.

---

# 3. Proposed Architecture (Kiến trúc Đề xuất)

## 3.1. Mô hình Dữ liệu Prisma (`apps/backend/prisma/schema.prisma`)

- **`GrammarTopic` (`grammar_topics`)**:
  - `id` (UUID), `code` (unique, `VarChar(100)`), `parentId` (self-relation `GrammarHierarchy`, `onDelete: Restrict`), `cefrLevel` (`CefrLevel`), `isLeaf` (Boolean), `titleEn`, `titleVi`, `summaryVi`, `formulas` (JsonB), `usageNotes` (JsonB), `examples` (JsonB), `orderIndex`, `published`, `contentVersion`.
  - Chỉ mục: `[cefrLevel, published, orderIndex]`, `[parentId, orderIndex]`, `[published, isLeaf, orderIndex]`.
- **`GrammarPrerequisite` (`grammar_prerequisites`)**:
  - Khóa chính tổng hợp `@@id([prerequisiteId, targetId])` tham chiếu `GrammarTopic` với `onDelete: Cascade`.

## 3.2. Thành phần Backend (`apps/backend/src/modules/grammar/`)

- **`GrammarController`** (`@Controller(['api/v1/grammar', 'grammar'])`, `@UseGuards(ThrottlerGuard)`):
  - `GET levels`, `GET tree`, `GET topics`, `GET topics/:code` dùng `OptionalJwtAuthGuard` và `@Throttle({ default: { limit: 120, ttl: 60000 } })`.
  - `GET topics/:code/practice-items` dùng `JwtAuthGuard`.
- **`GrammarAdminController`** (`@Controller(['api/v1/admin/grammar', 'admin/grammar'])`, `@UseGuards(AdminJwtGuard)`, `@UseInterceptors(AdminAuditInterceptor)`):
  - CRUD `topics` và `POST/DELETE prerequisites`.
- **`GrammarCatalogService`**:
  - Lưu `StaticCatalogContext` trong RAM với `STATIC_CACHE_TTL_MS = 5 * 60 * 1000` (5 phút) và khử trùng lặp request đồng thời qua `staticInFlight`.
  - Lắng nghe sự kiện `@OnEvent('admin.data.mutated')` để tăng `staticCacheGeneration` và xóa cache tức thì.
- **`GrammarDagService`**:
  - Kiểm tra dữ liệu đầu vào bằng `validateGrammarTopicPayload` và phát hiện chu trình DAG trước khi ghi `GrammarPrerequisite`.

## 3.3. Thành phần Mobile (`apps/mobile/lib/features/grammar/`)

- **`GrammarRepository`**: Gọi API danh mục, cây, chi tiết chủ điểm và câu hỏi luyện tập.
- **`GrammarController` (`ChangeNotifier`)**:
  - Quản lý trạng thái `_levels`, `_groups`, `_expandedGroupCodes`, `_detailCache`, bộ lọc `_selectedCefr`, `_minimumVisibleCefr` và `_searchDebounce`.
  - Cache dữ liệu với `cacheTtl = Duration(minutes: 10)` và chống race condition bằng `_loadEpoch` + `_inFlight`.
- **UI Views**:
  - `GrammarCatalogueView`, `GrammarCatalogueControls`, `GrammarCatalogueFilters`, `GrammarCatalogueTree`, `GrammarCatalogueLabels`.
  - `GrammarTopicDetailPage`, `GrammarDetailSections`, `GrammarDetailWidgets`.

---

# 4. Security & Data Integrity (Bảo mật & Toàn vẹn)

- `OptionalJwtAuthGuard` giải mã JWT nếu có header hợp lệ, trả về `null` nếu không có token để không chặn luồng xem danh mục.
- Câu hỏi luyện tập `/practice-items` bắt buộc `JwtAuthGuard` và ánh xạ qua `AssessmentSafeMapper` để không lộ trường đáp án nhạy cảm.
- Mọi thay đổi ở `GrammarAdminController` được bảo vệ bởi `AdminJwtGuard` và ghi log kiểm toán qua `AdminAuditInterceptor`.
