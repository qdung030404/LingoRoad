# Task Breakdown: CEFR Grammar Tree & Practice

## Mission (Sứ mệnh)

Danh sách công việc triển khai phân hệ Ngữ pháp CEFR (`GrammarModule` + `features/grammar`) trên Backend và Mobile.

---

# 1. Context (Ngữ cảnh)

- PRD: [prd.md](prd.md)
- RFC: [rfc.md](rfc.md)
- Feature Spec: [spec.md](spec.md)

---

# 2. Implementation Checklist (Danh sách Công việc)

- [x] **Database Schema (`apps/backend/prisma/schema.prisma`)**:
  - [x] Định nghĩa model `GrammarTopic` (`grammar_topics`) và `GrammarPrerequisite` (`grammar_prerequisites`) kèm các chỉ mục truy vấn.
  - [x] Liên kết `LearningLesson.grammarTopicId` với `GrammarTopic`.
- [x] **Backend (`apps/backend/src/modules/grammar/`)**:
  - [x] Xây dựng `GrammarCatalogService` với static cache 5 phút, single-flight deduplication và invalidation qua `@OnEvent('admin.data.mutated')`.
  - [x] Xây dựng `GrammarDagService` với kiểm tra DAG chống chu trình và CRUD quản trị.
  - [x] Xây dựng `GrammarController` (`OptionalJwtAuthGuard` cho danh mục, `JwtAuthGuard` cho `practice-items`) và `GrammarAdminController` (`AdminJwtGuard` + `AdminAuditInterceptor`).
  - [x] Viết unit tests (`grammar.controller.spec.ts`, `grammar-catalog.service.spec.ts`, `grammar-dag.service.spec.ts`).
- [x] **Mobile (`apps/mobile/lib/features/grammar/`)**:
  - [x] Xây dựng `GrammarRepository` và `GrammarController` (`ChangeNotifier`, cache 10 phút, lọc CEFR, tìm kiếm debounce).
  - [x] Xây dựng `GrammarCatalogueView`, `GrammarCatalogueTree`, `GrammarCatalogueControls`, `GrammarCatalogueFilters`, `GrammarCatalogueLabels`.
  - [x] Xây dựng `GrammarTopicDetailPage`, `GrammarDetailSections`, `GrammarDetailWidgets`.
