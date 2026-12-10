# Feature Specification: CEFR Grammar Tree & Practice

## Mission (Sứ mệnh)

Đặc tả hành vi chi tiết của hệ thống **Cây Ngữ pháp CEFR (`GrammarController`, `GrammarAdminController`)** và giao diện **Tra cứu & Luyện tập Ngữ pháp (`apps/mobile/lib/features/grammar/`)**.

---

# 1. Feature Overview (Tổng quan Tính năng)

- Cung cấp danh mục ngữ pháp phân cấp theo 6 bậc CEFR (`A1` → `C2`) dạng cây nhóm cha – chủ điểm lá.
- Hỗ trợ lọc theo CEFR, tìm kiếm theo từ khóa tiếng Anh/Việt/mã chủ điểm, xem chi tiết công thức – ghi chú – ví dụ, và luyện tập câu hỏi gắn với chủ điểm.

---

# 2. User Stories (Câu chuyện Người dùng)

- **Là một học viên**, tôi muốn duyệt cây ngữ pháp theo trình độ CEFR hiện tại và xem công thức kèm ví dụ rõ ràng, để củng cố kiến thức ngữ pháp có hệ thống.
- **Là một quản trị viên**, tôi muốn thêm/sửa chủ điểm ngữ pháp và thiết lập điều kiện tiên quyết giữa các chủ điểm mà không lo tạo vòng lặp phụ thuộc.

---

# 3. Detailed Behavior (Hành vi Chi tiết)

### 3.1. Tải Tổng quan & Cây Ngữ pháp (`GET /grammar/levels`, `GET /grammar/tree`)
1. `GrammarCatalogService.loadStaticContext()` kiểm tra cache tĩnh 5 phút (`STATIC_CACHE_TTL_MS`). Nếu hết hạn, tải song song:
   - `grammarTopic.findMany({ where: { published: true }, orderBy: [{ orderIndex: 'asc' }, { code: 'asc' }] })`
   - `grammarPrerequisite.findMany()`
   - `learningLesson.findMany({ where: { published: true, kind: 'GRAMMAR', grammarTopicId: { not: null } } })`
   - `assessmentItem.groupBy({ by: ['skillCode'], where: { skillCode: { startsWith: 'grammar.' }, usageScope: { in: ['PRACTICE', 'ALL'] } } })`
2. Nếu có `userId`, dịch vụ nạp thêm `LearnerGrammarStatus` cho từng chủ điểm.
3. Trên Mobile, `GrammarController` lưu `_levels`, `_groups`, `_detailCache` với TTL 10 phút, hỗ trợ lọc theo `_selectedCefr`, `_minimumVisibleCefr` và debounce tìm kiếm.

### 3.2. Xem Chi tiết Chủ điểm (`GET /grammar/topics/:code`)
1. Tra cứu chủ điểm theo `code` (hoặc UUID). Nếu không tồn tại hoặc chưa `published`, trả về `404 NotFoundException`.
2. Trả về `GrammarTopicDetailDto`: `summaryVi`, `formulas`, `usageNotes`, `examples`, danh sách `prerequisites`, `dependents`, `linkedLessons`, và `practiceItemCount`.

### 3.3. Luyện tập Chủ điểm (`GET /grammar/topics/:code/practice-items`)
1. Yêu cầu `JwtAuthGuard`.
2. Truy vấn các `AssessmentItem` thuộc `skillCode` của chủ điểm với `usageScope` là `PRACTICE` hoặc `ALL`, chuyển đổi qua `AssessmentSafeMapper`.

### 3.4. Quản trị Chủ điểm & Tiên quyết (`GrammarAdminController`)
1. `GET /admin/grammar/topics`: Lọc theo `cefrLevel`, `search`, `published`, `isLeaf`.
2. `POST /admin/grammar/topics`, `PATCH /admin/grammar/topics/:id`, `DELETE /admin/grammar/topics/:id`: Quản lý nội dung và cấu trúc cây.
3. `POST /admin/grammar/prerequisites`, `DELETE /admin/grammar/prerequisites`: Thêm/xóa cạnh tiên quyết và kiểm tra chu trình DAG trong `GrammarDagService`.

---

# 4. State Machine (Sơ đồ Trạng thái)

### Trạng thái Tải Danh mục Mobile (`GrammarController`)
`INITIAL` → `LOADING` (`loading = true`, `error = null`) → `LOADED` (`loaded = true`, có `_loadedAt`) hoặc `ERROR` (`error != null`).

---

# 5. Business Rules (Quy tắc Nghiệp vụ)

- Chỉ trả về các chủ điểm có `published = true` trên API người học.
- Mối quan hệ cha-con sử dụng `onDelete: Restrict`; không xóa được node cha khi vẫn còn node con.
- Mọi thay đổi từ Admin phát sự kiện làm mới cache tĩnh của `GrammarCatalogService`.

---

# 6. Edge Cases (Các Trường hợp Ngoại lệ / Biên)

- **Người dùng chưa đăng nhập**: `OptionalJwtAuthGuard` trả về `userId = null`; API vẫn trả về cây ngữ pháp đầy đủ nhưng không kèm trạng thái tiến độ cá nhân.
- **Chủ điểm không có câu hỏi thực hành**: `practiceItemCount = 0`; UI ẩn hoặc vô hiệu hóa nút luyện tập câu hỏi trực tiếp.
- **Tạo cạnh tiên quyết gây chu trình hoặc tự trỏ**: `GrammarDagService` từ chối với `BadRequestException` / `ConflictException`.

---

# 7. UI/UX Behavior (Hành vi Giao diện Người dùng)

- **Tìm kiếm & Lọc**: Thanh điều khiển (`GrammarCatalogueControls`, `GrammarCatalogueFilters`) cho phép lọc nhanh theo chip CEFR và gõ từ khóa có debounce.
- **Cây nhóm thu gọn/mở rộng**: `GrammarCatalogueTree` lưu trạng thái mở nhóm qua `_expandedGroupCodes`.
- **Chi tiết chủ điểm**: `GrammarTopicDetailPage` trình bày có cấu trúc qua `GrammarDetailSections` (Công thức, Lưu ý, Ví dụ, Liên kết bài học).

---

# 8. API Requirements (Yêu cầu API)

- `GET /api/v1/grammar/levels` (alias `/grammar/levels`) — `OptionalJwtAuthGuard`
- `GET /api/v1/grammar/tree` (alias `/grammar/tree`) — `OptionalJwtAuthGuard`
- `GET /api/v1/grammar/topics` (alias `/grammar/topics`) — `OptionalJwtAuthGuard`
- `GET /api/v1/grammar/topics/:code` (alias `/grammar/topics/:code`) — `OptionalJwtAuthGuard`
- `GET /api/v1/grammar/topics/:code/practice-items` (alias `/grammar/topics/:code/practice-items`) — `JwtAuthGuard`
- `GET/POST/PATCH/DELETE /api/v1/admin/grammar/topics*` & `POST/DELETE /api/v1/admin/grammar/prerequisites` — `AdminJwtGuard`
