# 🛠️ Hướng dẫn Cài đặt & Khởi chạy Nhanh (Developer Setup Guide)

> Tài liệu hướng dẫn thiết lập môi trường phát triển và khởi chạy toàn bộ các dịch vụ trong hệ thống monorepo LingoRoad.

---

## 📌 Yêu cầu Tiên quyết (Prerequisites)

- [Node.js](https://nodejs.org/) 22.12 trở lên (khuyến nghị Node 22)
- [Flutter SDK](https://flutter.dev/) 3.44.6, Android SDK và JDK 17 để build Android
- [Python](https://www.python.org/) 3.12 cho ML
- [PostgreSQL](https://www.postgresql.org/) (>= v16.x) & [Redis](https://redis.io/)
- [Docker & Docker Compose](https://www.docker.com/) (Khuyến nghị)

---

## 🚀 Khởi chạy Nhanh từ Root (Root Monorepo Scripts)

Nếu chỉ cần chạy app với API demo đã triển khai, dùng [hướng dẫn bản online](../apps/mobile/README.md#chạy-với-backend-online). Để phát triển backend hoặc web cục bộ, cài dependencies từ lockfile tại thư mục gốc.

```powershell
npm ci
```

Sử dụng các script tiện ích trực tiếp từ thư mục gốc:

| Thành phần | Lệnh phát triển (Dev) | Lệnh đóng gói (Build) |
|---|---|---|
| **Backend API (NestJS)** | `npm run backend:dev` | `npm run backend:build` |
| **AI/ML Service (FastAPI)** | `npm run ml:dev` *(hoặc `.\run_ml.ps1`)* | — |
| **Web Admin (Next.js)** | `npm run frontend:dev` | `npm run frontend:build` |
| **Mobile App (Flutter)** | `.\run_mobile.ps1 -emu` *(hỗ trợ `-dev` / `-staging` / `-prod`)* | `.\build_mobile.ps1 -prod` *(hỗ trợ `-aab`, `-splitPerAbi`)* |

---

## 🛠️ Chi tiết từng bước Khởi chạy Cục bộ

### 1. Khởi chạy Cơ sở dữ liệu & Cache với Docker Compose (Khuyến nghị)

```powershell
# Khởi chạy PostgreSQL & Redis ở chế độ ngầm:
docker compose up -d postgres redis
```

> 💡 **Thông số kết nối mặc định:**
> - **PostgreSQL:** `localhost:5432` (User: `postgres`, Password: `postgrespassword`, Database: `lingoroad`)
> - **Redis:** `localhost:6380` (Port host `6380` → container `6379`)

---

### 2. Cấu hình & Chạy Backend API (NestJS)

```powershell
# Bước 1: Tạo file .env từ template (trong apps/backend)
cd apps/backend
cp .env.example .env   # (hoặc: Copy-Item .env.example .env trên PowerShell)
# Lưu ý: đặt `ML_INTERNAL_TOKEN` trùng khớp với `LINGOROAD_ML_INTERNAL_TOKEN` trong `apps/ml/.env`
# và tùy chọn `AI_CONFIG_ENCRYPTION_KEY` (khuyến nghị 32 bytes hex) để mã hóa API keys lưu trong DB.

# Bước 2: Áp dụng migration cho database local
npx prisma generate
npm run prisma:migrate

# Nạp dữ liệu khi khởi tạo database demo mới
npm run seed:demo
npm run seed:learning
npm run seed:grammar
npm run seed:topic-vocab -- --from-json

# Tạo tài khoản Quản trị viên (Admin Portal) nếu chưa có:
node scripts/create-admin.cjs

# Bước 3: Khởi chạy ứng dụng Backend:
# Cách A - Từ thư mục apps/backend:
npm run start:dev

# Cách B - Từ thư mục gốc Monorepo:
npm run backend:dev
```

> 🚀 **Backend API hoạt động tại:** `http://localhost:3000`
> Để đăng nhập từ Flutter, cấu hình backend và app cùng Firebase project hoặc cùng [Firebase Auth Emulator](firebase-auth-setup.md#chạy-thử-cục-bộ-khi-chưa-có-project).
> 🧪 **Kiểm thử API với Postman Collection (tại thư mục gốc repo):**
> - **Xác thực & Quản lý phiên:** Nhập file `LingoRoad_Auth_API.postman_collection.json` để test `Register`, `Login`, `Refresh Token`, `Logout`, `Change Password`.
> - **Kiểm tra trình độ thích ứng (Placement Test):** Nhập file `LingoRoad_Placement_API.postman_collection.json` để test `GET /placement/status`, `POST /placement/start`, `POST /placement/:sessionId/answer` (thuật toán CAT IRT), `GET /placement/:sessionId/result`.

---

### 3. Khởi chạy AI/ML Microservice (Python FastAPI)

Chạy trực tiếp từ thư mục gốc monorepo bằng một trong 2 cách:

```powershell
# Cách A - Dùng NPM script từ thư mục gốc:
npm run ml:dev

# Cách B - Dùng PowerShell launcher script:
.\run_ml.ps1
```

Hoặc thiết lập thủ công từ thư mục `apps/ml`:
```powershell
cd apps/ml
Copy-Item .env.example .env   # Đặt LINGOROAD_ML_INTERNAL_TOKEN khớp với ML_INTERNAL_TOKEN của Backend (bắt buộc cho /internal/*)
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install torch --index-url https://download.pytorch.org/whl/cpu
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m nltk.downloader wordnet
.\.venv\Scripts\python.exe -m uvicorn lingoroad_ml.serving.app:app --host 0.0.0.0 --port 8001 --reload
```

> 🧠 **AI/ML Service hoạt động tại:** `http://localhost:8001`
> 📖 **Swagger API Docs:** `http://localhost:8001/docs`

---

### 4. Cấu hình & Chạy Web Admin Portal (Next.js)

```powershell
Copy-Item apps/web-frontend/.env.example apps/web-frontend/.env.local
npm run frontend:dev
```

> 🌐 **Web Admin Portal chạy tại:** `http://localhost:3001` (quản trị cấu hình AI runtime tại `/admin/ai-config`).

---

### 5. Khởi chạy Ứng dụng Mobile (Flutter)

#### 5.1. Cấu hình đăng nhập trên Android

Android có thể build từ checkout sạch bằng cấu hình Firebase trong Flutter. Với backend local, dùng [Firebase Auth Emulator](firebase-auth-setup.md#chạy-thử-cục-bộ-khi-chưa-có-project) hoặc cấu hình một Firebase project riêng cho cả backend và app.

- **Để kiểm thử đăng nhập Google thật**
  1. **Lấy mã băm SHA-1 của Debug Keystore trên máy:**
     ```powershell
     cd apps/mobile/android
     ./gradlew signingReport
     ```
     *(Hoặc dùng lệnh keytool: `keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android`)*. Copy giá trị `SHA1` của biến thể `debug` (ví dụ: `2D:97:52:0F:...`).
  2. **Tạo / Đăng ký ứng dụng trên Firebase Console:**
     - Truy cập [Firebase Console](https://console.firebase.google.com/) và mở/tạo project (ví dụ: `lingoroad-7fb29`).
     - Thêm ứng dụng Android với **Package name**: `com.example.mobile` (khớp với `applicationId` và `namespace` trong `apps/mobile/android/app/build.gradle.kts`).
     - Dán mã **SHA-1** vừa lấy ở bước 1 vào mục cấu hình chứng chỉ ký của ứng dụng.
  3. **Bật Google Sign-In trên Firebase Console:**
     - Vào menu **Build** > **Authentication** > thẻ **Sign-in method** > bật **Google**.
     - Điền email hỗ trợ dự án và lưu lại. Ghi nhớ mã **Web SDK configuration / Web client ID** (chuỗi có dạng `...apps.googleusercontent.com`).
  4. **Tải tệp và đặt vào đúng vị trí:**
     - Tải tệp `google-services.json` từ mục **Project settings** > **Your apps** > **Android app**.
     - Đặt tệp vào: `apps/mobile/android/app/google-services.json` (ghi đè nếu tệp đã tồn tại).
  5. **Cấu hình Backend & Khởi chạy:**
     - Cấu hình Firebase Admin trong `apps/backend/.env` (`FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL`, `FIREBASE_PRIVATE_KEY`) để backend NestJS xác thực Google ID Token.
     - Khi chạy mobile, truyền Web Client ID qua biến `--dart-define=GOOGLE_SERVER_CLIENT_ID=<WEB_CLIENT_ID>` (hoặc dùng tham số `-GoogleServerClientId` trong launcher script `run_mobile.ps1`).

---

#### 5.2. Khởi chạy & Build Ứng dụng Mobile (`run_mobile.ps1` & `build_mobile.ps1`)

Hai script PowerShell ở thư mục gốc tự động phát hiện thiết bị (`adb`), tự cấu hình `adb reverse tcp:3000` cho thiết bị thật/MuMu, nạp `firebase-config.<env>.json` (hoặc `firebase-config.local.json` ở `dev`), và gắn `--dart-define`:

- **Môi trường mặc định (`APP_ENV` → `API_BASE_URL`)**:
  - `dev` (mặc định): `http://10.0.2.2:3000` (tự chuyển thành `http://127.0.0.1:3000` qua `adb reverse` nếu chạy trên thiết bị thật hoặc MuMu).
  - `staging`: `https://lingoroad-api-staging.web.app`
  - `prod`: `https://lingoroad-api.web.app`

```powershell
# Chạy dev trên thiết bị đang kết nối hoặc tự mở Android Emulator (-emu)
.\run_mobile.ps1
.\run_mobile.ps1 -emu
.\run_mobile.ps1 -dev -device <adb-serial> -clean

# Chạy trỏ vào backend Staging hoặc Production
.\run_mobile.ps1 -staging -emu
.\run_mobile.ps1 -prod -device <adb-serial>

# Khởi chạy kèm Web Client ID tùy chỉnh cho Google Sign-In
.\run_mobile.ps1 -emu -GoogleServerClientId "YOUR_WEB_CLIENT_ID.apps.googleusercontent.com"

# Build bản phát hành (APK / App Bundle AAB)
.\build_mobile.ps1 -dev                     # Release APK trỏ dev
.\build_mobile.ps1 -prod                    # Release APK trỏ prod (bắt buộc HTTPS)
.\build_mobile.ps1 -prod -splitPerAbi       # Tách APK theo từng kiến trúc ABI
.\build_mobile.ps1 -prod -aab -clean        # Build Android App Bundle (.aab) sạch

# Chạy thủ công từ thư mục apps/mobile
cd apps/mobile
flutter pub get
flutter run --dart-define=APP_ENV=dev --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

> Lưu ý: `build_mobile.ps1` tự động chặn `FIREBASE_AUTH_EMULATOR_HOST` trong `FirebaseConfig` khi build release và bắt buộc `API_BASE_URL` phải dùng `https://` ở môi trường `prod`. Sản phẩm xuất ra tại `apps/mobile/build/app/outputs/flutter-apk/` (`.apk`) hoặc `apps/mobile/build/app/outputs/bundle/release/` (`.aab`).

---

### 6. Triển khai Cloud Run & Firebase Hosting

Hệ thống cung cấp bộ script và cấu hình triển khai tự động lên Google Cloud Run (Backend + ML Service) và Firebase Hosting (Web Admin):

- **Script điều phối**: `deploy_cloud.ps1` / `deploy_cloud.cmd` (tự động build qua `cloudbuild.backend.yaml` và `apps/ml/cloudbuild.ml.yaml`, kiểm tra `/health` và hỗ trợ `--WithHosting` với `firebase.json` / `.firebaserc`).
- **Docker Compose**: Dùng `docker-compose.yml` để chạy đồng bộ `postgres`, `redis`, `ml` (có healthcheck) và `backend` trên máy chủ VM/Cloud bất kỳ (Azure, Oracle Cloud, VPS).

---

## 📋 Tài liệu liên quan

- 📘 [Tài liệu Kiến trúc Toàn Hệ thống](system-architecture.md)
- 📱 [Hướng dẫn phát triển Mobile trên máy Local](mobile-local-development.md)
- 🚀 [Hướng dẫn Deploy môi trường thực tế](production-deployment.md)
- 🔍 [Báo cáo Trạng thái First Demo & Audit](demo-status-and-audit.md)
