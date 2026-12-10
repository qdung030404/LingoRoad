# Product Requirements Document (PRD) - CEFR Grammar Tree & Practice

## Mission (Sứ mệnh)

PRD định nghĩa hệ thống **Cây Ngữ pháp theo chuẩn CEFR (A1 → C2) và Luyện tập Ngữ pháp (`GrammarTree`)**, giúp học viên tra cứu cấu trúc ngữ pháp có hệ thống theo lộ trình tiên quyết (DAG), xem công thức/lưu ý/ví dụ song ngữ và luyện tập ngay bằng câu hỏi thực hành gắn với chủ điểm.

---

# 1. Problem Statement (Phát biểu Bài toán)

- Trong ứng dụng học tiếng Anh thích ứng, bài học được phân phối theo lộ trình ngày, nhưng học viên thường cần **tra cứu chủ động một chủ điểm ngữ pháp cụ thể** (ví dụ: Thì Hiện tại hoàn thành, Câu điều kiện loại 2) theo đúng cấp độ CEFR của mình.
- Nếu không có cây ngữ pháp phân cấp và đồ thị tiên quyết (DAG), nội dung ngữ pháp dễ bị rời rạc, trùng lặp hoặc người học nhảy cóc vào chủ điểm nâng cao khi chưa nắm kiến thức nền.
- Quản trị viên (Admin/Content Creator) cần công cụ CRUD chủ điểm ngữ pháp và quản lý cạnh tiên quyết an toàn, không tạo chu trình (cycle).

---

# 2. Goals & Measurable Outcomes (Mục tiêu & Kết quả có thể đo lường)

- **Cấu trúc hóa 100% chủ điểm ngữ pháp theo 6 bậc CEFR (`A1` → `C2`)**: Mỗi bậc có danh sách nhóm cha (`isLeaf = false`) và chủ điểm lá (`isLeaf = true`).
- **Tích hợp tiến độ học viên theo thời gian thực**: Hiển thị trạng thái học tập của từng chủ điểm khi người dùng đã đăng nhập (`OptionalJwtAuthGuard`), đồng bộ với hệ thống bài học `LearningLesson` (`kind = GRAMMAR`).
- **Hiệu năng truy vấn danh mục**: Cache ngữ cảnh tĩnh phía server (`STATIC_CACHE_TTL_MS = 5 phút`) và cache phía Mobile (`GrammarController.cacheTtl = 10 phút`), tự động invalidate khi dữ liệu Admin thay đổi (`admin.data.mutated`).
- **Toàn vẹn đồ thị DAG**: 100% cạnh tiên quyết được kiểm tra chống chu trình trước khi lưu vào CSDL.

---

# 3. Non-Goals (Ngoài mục tiêu)

- Không thay thế công cụ sinh lộ trình học hàng ngày (`PlanningModule` / Feature 09).
- Không tự động chấm bài tự luận dài trong màn chi tiết ngữ pháp (việc chấm viết thuộc Feature 17).

---

# 4. Target Users (Người dùng Mục tiêu)

- **Người học (Learner)**: Tra cứu cây ngữ pháp theo CEFR, tìm kiếm chủ điểm, xem công thức/ví dụ và làm bài luyện tập ngữ pháp (`practice-items`).
- **Quản trị viên (Admin)**: Quản lý danh mục chủ điểm ngữ pháp, phiên bản nội dung (`contentVersion`) và quan hệ tiên quyết qua API quản trị (`/admin/grammar`).

---

# 5. User Journey (Hành trình Người dùng)

1. Học viên mở tab/màn **Ngữ pháp** (`GrammarCatalogueView`), chọn cấp độ CEFR (`A1`..`C2`) hoặc lọc theo từ khóa tìm kiếm.
2. Hệ thống hiển thị cây nhóm chủ điểm (`GrammarCatalogueTree`) kèm số lượng chủ điểm và trạng thái tiến độ.
3. Học viên chạm vào một chủ điểm lá để mở `GrammarTopicDetailPage`, xem tóm tắt tiếng Việt (`summaryVi`), công thức (`formulas`), ghi chú sử dụng (`usageNotes`), ví dụ (`examples`), bài học liên kết (`LearningLesson`) và chủ điểm liên quan.
4. Học viên bấm luyện tập để tải bộ câu hỏi thực hành (`GET /grammar/topics/:code/practice-items`) hoặc mở bài học `GRAMMAR` liên kết.

---

# 6. Functional Requirements (Yêu cầu Chức năng)

- **Tổng quan theo cấp độ (`GET /grammar/levels`)**: Trả về thống kê chủ điểm theo từng bậc CEFR và tiến độ người học (nếu có JWT).
- **Cây ngữ pháp (`GET /grammar/tree`) & Danh sách (`GET /grammar/topics`)**: Hỗ trợ lọc theo CEFR, tìm kiếm, phân cấp cha-con và ẩn/hiện theo cấp độ tối thiểu trên Mobile (`_minimumVisibleCefr`).
- **Chi tiết chủ điểm (`GET /grammar/topics/:code`)**: Trả về đầy đủ công thức, lưu ý, ví dụ, danh sách tiên quyết/phụ thuộc và bài học `GRAMMAR` liên kết.
- **Câu hỏi thực hành (`GET /grammar/topics/:code/practice-items`)**: Yêu cầu `JwtAuthGuard`, trả về các `AssessmentSafeItemDto` có `skillCode` bắt đầu bằng `grammar.` và `usageScope` thuộc `PRACTICE` hoặc `ALL`.
- **Quản trị DAG (`GrammarAdminController`)**: CRUD `GrammarTopic` và thêm/xóa cạnh `GrammarPrerequisite` có bảo vệ `AdminJwtGuard` + `AdminAuditInterceptor`.

---

# 7. Business Rules (Quy tắc Nghiệp vụ)

- Chủ điểm chỉ hiển thị cho học viên khi `published = true`.
- Đồ thị tiên quyết `GrammarPrerequisite` phải là DAG hợp lệ (không tự trỏ, không tạo chu trình).
- Không cho phép xóa `GrammarTopic` nếu vẫn còn chủ điểm con (`onDelete: Restrict`).
- Chỉ tài khoản đã xác thực (`JwtAuthGuard`) mới được tải câu hỏi thực hành `practice-items`.

---

# 8. Success Criteria (Tiêu chí Thành công)

- Người học tìm kiếm và mở chi tiết chủ điểm ngữ pháp mượt mà trên Mobile với cache 10 phút và debounce tìm kiếm.
- API public danh mục hoạt động cả khi chưa đăng nhập và bổ sung tiến độ khi có JWT (`OptionalJwtAuthGuard`).
- Toàn bộ thao tác Admin tạo/sửa/xóa chủ điểm hoặc cạnh tiên quyết được ghi nhận qua `AdminAuditInterceptor` và làm mới cache danh mục.
