# Domain Specification: 09. Content Administration & Analytics

## Mission

Tài liệu Domain Specification định nghĩa ngôn ngữ thống nhất (Ubiquitous Language), các Aggregate Root, Entity, quy trình nhập liệu hàng loạt (Batch Content Import Pipeline), cơ chế ghi vết kiểm toán (Audit Logging) và các chỉ số phân tích hệ thống (System Analytics) trong hệ sinh thái LingoRoad trên nền tảng **NestJS**.

---

# 1. Domain Overview (Tổng quan phân hệ)

Phân hệ Content Administration & Analytics là trung tâm điều hành nội dung và giám sát hệ thống dành cho đội ngũ Quản trị viên (Admin & Content Creators). Phân hệ này cung cấp bộ công cụ quản lý toàn bộ vòng đời chương trình học, nhập xuất dữ liệu hàng loạt an toàn và theo dõi chất lượng học tập của người dùng.

- **Vấn đề giải quyết**: Việc nhập liệu thủ công từng bài học hoặc câu hỏi rất tốn thời gian và dễ xảy ra sai sót dữ liệu. Phân hệ cung cấp quy trình nhập liệu 3 bước (`Validate → Preview → Apply`) có kiểm tra tính toàn vẹn (Integrity Check) và đảm bảo khả năng hoàn tác.
- **Mục tiêu cốt lõi (Core Objectives)**:
  - Cung cấp giao diện quản trị (Admin CMS) cho phép CRUD Kỹ năng, Bài học và Ngân hàng câu hỏi.
  - Triển khai quy trình nhập liệu theo lô an toàn (Idempotent & Transactional Batch Import).
  - Ghi vết mọi thao tác chỉnh sửa nội dung thông qua hệ thống Nhật ký Kiểm toán (Audit Logs).
  - Thống kê phân tích hiệu quả giảng dạy (Tỷ lệ hoàn thành bài, tỷ lệ trả lời sai theo từng câu hỏi).
- **Stack Công nghệ & Tích hợp (Technology Stack & Integrations)**:
  - **Framework**: NestJS (TypeScript) với Clean Architecture / DDD.
  - **Database & ORM**: PostgreSQL qua Prisma ORM (sử dụng Interactive Transactions `$transaction`).
  - **Admin Web Client**: React / Next.js Admin Portal.
  - **Audit Interceptor**: NestJS Interceptors / Middleware tự động ghi log thao tác nhạy cảm.

---

# 2. Sub-systems & Feature Breakdown (Các phân hệ con & Phân rã tính năng)

```
                       ┌──────────────────────────────────────────────┐
                       │     Content Administration & Analytics       │
                       └──────────────────────┬───────────────────────┘
                                              │
         ┌────────────────────────────────────┼────────────────────────────────────┐
         │                                    │                                    │
         ▼                                    ▼                                    ▼
┌────────────────────────┐        ┌────────────────────────┐        ┌────────────────────────┐
│ Content Management     │        │ Batch Import Pipeline  │        │ Audit & System Metrics │
├────────────────────────┤        ├────────────────────────┤        ├────────────────────────┤
│ • Skill Node Editor    │        │ • JSON/CSV Schema Check│        │ • Action Audit Logs    │
│ • Lesson Composer      │        │ • Dry-run Preview Diff │        │ • DAU / MAU Analytics  │
│ • Item Bank Creator    │        │ • Atomic Apply (Tx)    │        │ • Item Difficulty Index│
│ • Prerequisite Mapper  │        │ • Rollback on Failure  │        │ • Drop-off Funnel      │
└────────────────────────┘        └────────────────────────┘        └────────────────────────┘
```

---

# 3. Ubiquitous Language (Ngôn ngữ Thống nhất)

| Thuật ngữ (English) | Thuật ngữ Tiếng Việt | Định nghĩa & Phạm vi sử dụng |
| :--- | :--- | :--- |
| **Content Batch Import** | Nhập Liệu Hàng Loạt | Quy trình đưa một gói nội dung (nhiều kỹ năng, bài học, câu hỏi) vào hệ thống thông qua một tệp dữ liệu duy nhất. |
| **Import Pipeline Stage** | Giai đoạn Nhập Liệu | Ba bước kiểm soát chất lượng: `VALIDATE` (kiểm tra cú pháp), `PREVIEW` (xem trước thay đổi), `APPLY` (ghi đè vào DB). |
| **Audit Log (Aggregate Root)** | Nhật ký Kiểm toán | Bản ghi lưu vết hành động của Admin: ai thao tác, vào lúc nào, thay đổi dữ liệu gì (Before/After JSON diff). |
| **Item Discrimination Index** | Chỉ số Phân biệt Câu hỏi| Thống kê đánh giá câu hỏi: câu hỏi có quá dễ (100% đúng) hoặc có lỗi đề bài (100% sai) hay không. |

---

# 4. Architecture Design & Core Decisions (Thiết kế Kiến trúc & Quyết định cốt lõi)

### 4.1. Quyết định 1: Quy trình Nhập liệu 3 Bước Giao dịch (Transactional 3-Step Import)
- **Quy trình chuẩn**:
  1. `POST /admin/imports/validate`: Kiểm tra tính hợp lệ cú pháp JSON, kiểm tra liên kết khóa ngoại (`skill_code` có tồn tại không, `options` có chứa `correct_option` không).
  2. `POST /admin/imports/preview`: Phân tích và trả về bản tóm tắt số lượng bản ghi sẽ được tạo mới (`created`), cập nhật (`updated`), hoặc giữ nguyên (`unchanged`).
  3. `POST /admin/imports/apply`: Thực thi toàn bộ thao tác trong một `Prisma Interactive Transaction`. Nếu có bất kỳ lỗi nào xảy ra ở bất kỳ dòng nào, toàn bộ giao dịch sẽ tự động Rollback, không để lại dữ liệu rác dở dang.

### 4.2. Quyết định 2: Bảo mật Phân quyền Tuyệt đối ở Server
- **Giải pháp**: Mọi endpoint bắt đầu bằng `/admin/*` đều được bảo vệ bởi `JwtAuthGuard` và `RolesGuard` với metadata `@Roles(UserRole.ADMIN)`. Server từ chối ngay lập tức mọi request không có quyền với mã lỗi `403 Forbidden`.

### 4.3. Quyết định 3: Trạng thái Triển khai Thực tế (Phase 1 CLI Batch Seed & Validation vs Phase 2 Web Admin Portal)
- **Đã triển khai trong Phase 1 (CLI Batch Seed & Pre-Write Validation Pipeline)**:
  1. **Trình Thẩm định Nội dung & Audio Trước Khi Ghi (`apps/backend/prisma/demo-content/validate.ts`)**:
     - Hàm `validateDemoContent(items)` kiểm tra tính toàn vẹn của gói câu hỏi JSON trước khi mở kết nối DB: đúng 40 câu (5 câu × 2 kỹ năng `READING`/`LISTENING` × 4 bậc `A1`–`B2`), định dạng `externalId`, 4 phương án phân biệt chứa `correctOption`, `explanation` không rỗng.
     - Hàm `waveDurationSeconds(wave: Buffer)` phân tích trực tiếp RIFF/WAVE header & chunks (`fmt `, `data`) để xác thực chuẩn PCM 16-bit mono và thời lượng tệp âm thanh từ 15 đến 45 giây.
  2. **Các Script Batch Seed Giao dịch & Idempotent (`apps/backend/prisma/`)**:
     - `seed-cefr-bank.ts`: Upsert `AssessmentItemGroup` (Reading B1 Part 3, Listening B2 Part 2) và thực thi `prisma.$transaction(itemOperations)` cho 16 câu hỏi chuẩn CEFR 4 kỹ năng (`READING`, `LISTENING`, `WRITING`, `SPEAKING`) với mã phiên bản `CEFR_SEED_VERSION = "cefr-v1"`.
     - `seed-placement.ts`, `seed-learning.ts`, `seed-speaking.ts`: Nạp dữ liệu ngân hàng đề Placement, bài học `LearningLesson` (`GRAMMAR`, `VOCABULARY`, `READING`, `LISTENING`) và danh mục chủ đề luyện nói `SpeakingPrompt` (`READ_ALOUD`, `TONGUE_TWISTER`, `TOPIC`).
     - **Chốt chặn An toàn Cơ sở dữ liệu (Database Name Safety Guard)**: Mọi script seed CLI đều kiểm tra biểu thức chính quy `/^(lingoroad(_(demo|test))?|postgres)$/` trên tên database từ `DATABASE_URL` trước khi ghi dữ liệu.
- **Mở rộng trong Phase 2 (Web Admin Portal & HTTP Endpoints)**:
  - Các HTTP endpoint `/api/v1/admin/*` (`POST /admin/imports/validate`, `POST /admin/imports/apply`, `GET /admin/audit-logs`, `GET /api/v1/admin/analytics/dashboard`), bảng `AuditLog` và `ContentImportJob`.

### 4.4. Quyết định 4: Quản trị Cấu hình AI Runtime (`/admin/ai-config`) & Lưu trữ Media Đa nhà cung cấp
- **Cấu hình AI Runtime động (`AiRuntimeConfig`)**:
  - Lưu trữ trong bảng `ai_runtime_configs` (migration `20261205173000_add_ai_runtime_config`) cho phép Admin cấu hình trực tiếp LLM provider (`auto`, `gemini`, `openai`, `azure_openai`), model versions, Embedding và Azure Speech từ giao diện Web Admin `/admin/ai-config`.
  - **Bảo mật Secret at-rest & Audit**: Các API key (`GEMINI_API_KEY`, `OPENAI_API_KEY`, `AZURE_OPENAI_API_KEY`, `AZURE_SPEECH_KEY`) được mã hóa **AES-256-GCM** qua `AiSecretCipherService` (dùng `AI_CONFIG_ENCRYPTION_KEY`, fallback `JWT_SECRET`), chỉ trả về trạng thái nguồn hiệu lực (`database` | `env` | `none`) + `last4`, và được redaction tự động trong `AdminAuditInterceptor`.
  - **Đồng bộ 2 chiều Backend ↔ ML Service**: Mọi route `/internal/*` của ML Service và `/internal/ai-config/runtime` của Backend đều áp dụng xác thực **fail-closed** qua header `x-internal-token` (`ML_INTERNAL_TOKEN` / `LINGOROAD_ML_INTERNAL_TOKEN`). ML Service hỗ trợ hot-reload nguyên tử qua `get_env_snapshot()`, kéo cấu hình lúc cold-start có retry/backoff 3 lần, kiểm tra chống SSRF (`is_safe_ai_url`, chặn IP nội bộ và tắt redirect khi probe) và che secret trong thông báo lỗi (`sanitize_error_detail`).
- **Lưu trữ Media đa provider (`MediaStorageService`)**:
  - Tách biệt logic lưu trữ thành các provider độc lập trong `apps/backend/src/modules/media/providers/`: `FirebaseMediaProvider`, `AzureMediaProvider`, `LocalMediaProvider`.
  - Kiểm tra đầy đủ cặp credential (`FIREBASE_STORAGE_BUCKET` kèm đủ `FIREBASE_CLIENT_EMAIL`/`FIREBASE_PRIVATE_KEY` hoặc ADC) trước khi báo trạng thái sẵn sàng trên `/admin/system`.

---

# 5. Domain Model & Entities (Mô hình Miền & Thực thể)

## 5.1 Class Diagram (Mermaid)

```mermaid
classDiagram
    class AuditLog {
        +UUID id
        +UUID adminUserId
        +String action
        +String resourceType
        +String resourceId
        +Json beforeState
        +Json afterState
        +String ipAddress
        +DateTime createdAt
    }

    class ContentImportJob {
        +UUID id
        +UUID adminUserId
        +ImportStatus status
        +Int totalRecords
        +Int createdCount
        +Int updatedCount
        +Json validationErrors
        +DateTime createdAt
        +DateTime completedAt
    }

    class ImportStatus {
        <<enumeration>>
        PENDING
        VALIDATED
        APPLIED
        FAILED
    }

    AuditLog --> User : executed by
    ContentImportJob --> User : created by
    ContentImportJob --> ImportStatus : state
```

## 5.2 Prisma Schema Draft (NestJS Infrastructure)

```prisma
enum ImportStatus {
  PENDING
  VALIDATED
  APPLIED
  FAILED
}

model AuditLog {
  id           String   @id @default(uuid()) @db.Uuid
  adminUserId  String   @map("admin_user_id") @db.Uuid
  action       String   @db.VarChar(100)
  resourceType String   @map("resource_type") @db.VarChar(100)
  resourceId   String?  @map("resource_id") @db.VarChar(100)
  beforeState  Json?    @map("before_state") @db.JsonB
  afterState   Json?    @map("after_state") @db.JsonB
  ipAddress    String?  @map("ip_address") @db.VarChar(45)
  createdAt    DateTime @default(now()) @map("created_at")

  adminUser    User     @relation(fields: [adminUserId], references: [id], onDelete: Restrict)

  @@index([adminUserId, resourceType, createdAt])
  @@map("audit_logs")
}

model ContentImportJob {
  id               String       @id @default(uuid()) @db.Uuid
  adminUserId      String       @map("admin_user_id") @db.Uuid
  status           ImportStatus @default(PENDING)
  totalRecords     Int          @default(0) @map("total_records")
  createdCount     Int          @default(0) @map("created_count")
  updatedCount     Int          @default(0) @map("updated_count")
  validationErrors Json?        @map("validation_errors") @db.JsonB
  createdAt        DateTime     @default(now()) @map("created_at")
  completedAt      DateTime?    @map("completed_at")

  adminUser        User         @relation(fields: [adminUserId], references: [id], onDelete: Restrict)

  @@map("content_import_jobs")
}
```

---

# 6. Core Workflows (Quy trình Vận hành Cốt lõi)

## 6.1 Quy trình Nhập liệu Nội dung theo Lô (Batch Import Pipeline)

```mermaid
sequenceDiagram
    autonumber
    actor Admin as Quản trị viên (Admin Portal)
    participant Ctrl as AdminImportController
    participant UseCase as ApplyContentImportUseCase
    participant Repo as ContentRepository
    participant DB as PostgreSQL

    Admin->>Ctrl: POST /admin/imports/apply (importPayloadJson)
    Ctrl->>UseCase: execute(adminUserId, payload)
    UseCase->>UseCase: Validate All Foreign Keys & Schemas
    UseCase->>DB: BEGIN TRANSACTION
    loop For each item/lesson in bundle
        UseCase->>Repo: upsertSkill(skillData)
        UseCase->>Repo: upsertLesson(lessonData)
        UseCase->>Repo: upsertItem(itemData)
    end
    DB-->>UseCase: Transaction Success
    UseCase->>DB: COMMIT TRANSACTION
    UseCase->>DB: INSERT INTO audit_logs (Action: 'BATCH_IMPORT')
    UseCase-->>Ctrl: Return { success: true, createdCount: 25, updatedCount: 4 }
    Ctrl-->>Admin: 200 OK (Import Complete)
```

---

# 7. Business Rules (Quy tắc Nghiệp vụ)

1. **Bắt buộc Giao dịch Nguyên tử (Atomic Import Rule)**:
   - Nếu trong một tệp nhập liệu có 100 câu hỏi mà câu hỏi thứ 99 bị lỗi dữ liệu, toàn bộ 98 câu hỏi trước đó KHÔNG ĐƯỢC phép ghi vào cơ sở dữ liệu.
2. **Quy định Ghi vết Kiểm toán (Audit Invariant)**:
   - Mọi thao tác Thêm, Sửa, Xóa (`POST`, `PUT`, `PATCH`, `DELETE`) trên các tài nguyên nội dung trong `/admin/*` BẮT BUỘC phải ghi nhận một bản ghi `AuditLog`.

---

# 8. Draft API Requirements (Dự thảo Yêu cầu API)

## 8.1 Thẩm định gói nội dung (Validate Import)
- **Endpoint**: `POST /admin/imports/validate`
- **Headers**: `Authorization: Bearer <adminAccessToken>`
- **Request Body**:
  ```json
  {
    "bundleVersion": "1.0",
    "skills": [
      {
        "code": "GRAM-B1-01",
        "name": "Past Continuous vs Past Simple",
        "cefrLevel": "B1"
      }
    ]
  }
  ```
- **Response**: `200 OK`
  ```json
  {
    "success": true,
    "data": {
      "isValid": true,
      "errors": []
    }
  }
  ```

## 8.2 Lấy báo cáo phân tích hệ thống (Get System Analytics)
- **Endpoint**: `GET /api/v1/admin/analytics/dashboard`
- **Headers**: `Authorization: Bearer <adminAccessToken>`
- **Response**: `200 OK`
  ```json
  {
    "success": true,
    "data": {
      "summary": {
        "totalUsers": 1250,
        "activeLearnersToday": 412,
        "totalAttempts": 8940,
        "averageCompletionRate": 84.2
      },
      "attemptsByLevel": {
        "A1": 3400,
        "A2": 2800,
        "B1": 1800,
        "B2": 940
      },
      "learningTrend": []
    }
  }
  ```

## 8.3 Quản trị Cấu hình AI Runtime (`/admin/ai-config` & `/internal/ai-config`)
- **Admin Endpoints (`AdminAiConfigController`, bảo vệ bởi `AdminJwtGuard` + `AdminAuditInterceptor`)**:
  - `GET /admin/ai-config` (và `/api/v1/admin/ai-config`): Lấy trạng thái cấu hình hiện tại (masked secrets, nguồn `database` / `env` / `none`, trạng thái đồng bộ ML).
  - `PUT /admin/ai-config`: Lưu cấu hình mã hóa AES-256-GCM vào DB (có guard `updatedAt` chống race condition) và đẩy sang ML Service (`POST /internal/ai-config/reload`).
  - `POST /admin/ai-config/test`: Kiểm thử kết nối trực tiếp tới LLM hoặc Azure Speech qua ML Service (`POST /internal/ai-config/test`).
  - `POST /admin/ai-config/models`: Lấy danh sách model khả dụng từ provider qua ML Service (`POST /internal/ai-config/models`).
  - `POST /admin/ai-config/sync`: Đồng bộ lại cấu hình DB hiện hành sang ML Service.
  - `DELETE /admin/ai-config/reset`: Xóa override trong DB và khôi phục ML Service về biến môi trường `.env`.
- **Internal Sync Endpoint (`InternalAiConfigController`, bảo vệ bởi `x-internal-token`)**:
  - `GET /internal/ai-config/runtime`: Cho phép ML Service kéo bản cấu hình giải mã lúc khởi động / cold-start.

---

# 9. Product Recommendations & Future Improvements

1. **A/B Testing Content Variations**: Hỗ trợ gắn 2 phiên bản câu hỏi khác nhau cho cùng một vị trí bài học để đo lường phiên bản nào giúp người học hiểu nhanh hơn.
2. **Automated Error Flagging**: Khi tỷ lệ trả lời sai của một câu hỏi vượt quá 80%, hệ thống tự động gắn cờ cảnh báo (Flag for Review) gửi tới dashboard của Admin.

# End
