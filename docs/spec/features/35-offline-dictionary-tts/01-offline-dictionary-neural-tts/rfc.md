# Request for Comments (RFC) - Offline Dictionary & Neural TTS Architecture

## Mission (Sứ mệnh)

RFC định nghĩa kiến trúc kỹ thuật cho **Từ điển Ngoại tuyến (`DictionaryPackService`, `features/dictionary`)** và **Hệ thống Phát âm Lai (`VocabularyTtsHelper` + `POST /vocabulary/pronounce`)**.

---

# 1. Context (Ngữ cảnh)

- Hiện thực hóa PRD Offline Dictionary & Neural TTS ([prd.md](prd.md)).
- Tái sử dụng `MediaStorageService` và `parseByteRange` từ `MediaModule` để stream gói từ điển lớn có hỗ trợ resume/ETag.
- Phục vụ chung cho cả `vocabulary`, `dictionary`, và `ai_tutor` trên Mobile.

---

# 2. Problem (Bài toán kỹ thuật)

1. **Giải nén & Kiểm tra SHA-256 tệp lớn trên Mobile**: Tệp `.db.gz` hàng chục MB nếu giải nén trên main isolate sẽ gây drop frame hoặc ANR.
2. **Truy vấn SQLite lặp liên tục khi người dùng gõ từng ký tự**: Mở/đóng kết nối SQLite mỗi keystroke quá chậm.
3. **Phát âm ổn định trên thiết bị thiếu TTS engine**: Cần cơ chế fallback trong suốt sang Neural TTS MP3 mà không lặp lại request mạng cho cùng một từ.

---

# 3. Proposed Architecture (Kiến trúc Đề xuất)

## 3.1. Backend (`apps/backend/src/modules/vocabulary/`)

- **`DictionaryPackController`** (`@Public()`):
  - `GET vocabulary/dictionary-pack/manifest` (`@Throttle(30/60s)`): Đọc `dictionary/packs/manifest.json` từ `MediaStorageService` (cache 5 phút).
  - `HEAD/GET media/dictionary/packs/:filename` (`@Throttle(20/60s)`): Validate tên file bằng `DICTIONARY_PACK_FILENAME_REGEX`, hỗ trợ `If-None-Match` (ETag) và `Range` (`parseByteRange`).
- **`CuratedVocabularyService.pronounce` (`POST /vocabulary/pronounce`)**:
  - Chuẩn hóa khóa cache (trim + collapse whitespace + lowercase).
  - Cache LRU in-memory (`MAX_PRONOUNCE_CACHE_SIZE = 400`, `PRONOUNCE_CACHE_TTL_MS = 24h`).
  - Gọi `MlClientService` sinh MP3 base64; nếu thất bại/rỗng ném `ServiceUnavailableException` (`code: 'pronounce_unavailable'`).

## 3.2. Mobile Offline Dictionary (`apps/mobile/lib/features/dictionary/`)

- **`OfflineDictionaryEngine` / `SqliteOfflineDictionaryEngine`**:
  - `verifyAndExtractPackInIsolate(...)`: Chạy `Isolate.run` để tính `sha256` streaming, giải nén `gzip.decoder` ra `tmpDbPath`, mở `sqlite3` read-only kiểm tra `SELECT COUNT(*) AS c FROM words LIMIT 1`.
  - `_dictionaryWorkerMain`: Giữ 1 background `Isolate` duy nhất với kết nối `sqlite3` read-only để đạt độ trễ tìm kiếm ~1ms qua `SendPort`/`ReceivePort`.
- **`OfflineDictionaryController` (`ChangeNotifier`)**:
  - Quản lý `DictionaryPackState`, tiến độ tải (`CancelToken`), lưu trạng thái cài đặt và vị trí bong bóng (`docked_right`, `edge_parked`, `y_fraction`), lịch sử 30 từ gần nhất.
- **`MlKitSentenceTranslator` (`OfflineSentenceTranslator`)**:
  - Dùng `google_mlkit_translation`, tự nhận diện hướng Anh→Việt / Việt→Anh (có bảng `_commonViUnaccentedTokens` cho tiếng Việt không dấu).
- **UI Components**: `DictionaryFloatingBubble`, `DictionarySearchSheet`, `DictionarySearchSheetViews`, `DictionaryWordDetailView`, `DictionaryTranslatePane`, `DictionaryDownloadDialog`, `DictionarySettingsTile`, `DictionaryTheme`.

## 3.3. Mobile Hybrid TTS (`apps/mobile/lib/features/vocabulary/vocabulary_tts_helper.dart`)

- **`VocabularyTtsHelper`**:
  - Cấu hình `FlutterTts`: `singleWordSpeechRate = 0.44`, `multiWordSpeechRate = 0.48`, `lockedPitch = 1.0`.
  - Fallback sang `POST /vocabulary/pronounce` (giới hạn `maxNeuralTextLength = 300`):
    - **L1 Cache**: `_ramCache` LRU tối đa 64 mục (`_maxRamCacheEntries = 64`), khử trùng lặp request song song qua `_inflight`.
    - **L2 Cache**: Thư mục `lingoroad-tts-cache` tối đa 200 tệp (`_maxDiskCacheFiles = 200`).
    - Phát bằng `AudioPlayer` với `AndroidUsageType.media`, `AndroidContentType.speech`.

---

# 4. Security & Reliability (Bảo mật & Độ tin cậy)

- Chặn path traversal trên `:filename` ở `DictionaryPackController` (`..`, `/`, `\`, và regex strict).
- Xác thực SHA-256 bắt buộc trước khi kích hoạt file SQLite đã tải.
- Giới hạn `VocabularyPronounceDto` tối đa 300 ký tự và chống cache phình vô hạn bằng LRU eviction ở cả Backend (400 mục) và Mobile (64 RAM / 200 disk).
