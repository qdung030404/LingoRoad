# Task Breakdown: Offline Dictionary & Neural TTS

## Mission (Sứ mệnh)

Danh sách công việc triển khai Từ điển Ngoại tuyến, Dịch câu ML Kit và Neural TTS fallback trên Backend và Mobile.

---

# 1. Context (Ngữ cảnh)

- PRD: [prd.md](prd.md)
- RFC: [rfc.md](rfc.md)
- Feature Spec: [spec.md](spec.md)

---

# 2. Implementation Checklist (Danh sách Công việc)

- [x] **Backend (`apps/backend/src/modules/vocabulary/`)**:
  - [x] Xây dựng `DictionaryPackService` (đọc & cache `manifest.json` 5 phút, lấy metadata/stream từ `MediaStorageService`).
  - [x] Xây dựng `DictionaryPackController` (`GET vocabulary/dictionary-pack/manifest`, `HEAD/GET media/dictionary/packs/:filename` hỗ trợ ETag & Range).
  - [x] Xây dựng `POST /vocabulary/pronounce` (`VocabularyPronounceDto`, `CuratedVocabularyService.pronounce` với LRU cache 400 mục / 24h).
  - [x] Viết unit tests (`dictionary-pack.spec.ts`, `curated-vocabulary.service.spec.ts`).
- [x] **Mobile Offline Dictionary (`apps/mobile/lib/features/dictionary/`)**:
  - [x] Xây dựng `SqliteOfflineDictionaryEngine` (worker Isolate SQLite + `verifyAndExtractPackInIsolate` kiểm tra SHA-256 & giải nén GZip).
  - [x] Xây dựng `MlKitSentenceTranslator` (dịch câu ML Kit song chiều + nhận diện tiếng Việt không dấu).
  - [x] Xây dựng `OfflineDictionaryController`, `offline_dictionary_models.dart`, và toàn bộ UI (`DictionaryFloatingBubble`, `DictionarySearchSheet`, `DictionaryWordDetailView`, `DictionaryTranslatePane`, `DictionaryDownloadDialog`, `DictionarySettingsTile`).
- [x] **Mobile Hybrid TTS (`apps/mobile/lib/features/vocabulary/vocabulary_tts_helper.dart`)**:
  - [x] Chuẩn hóa tốc độ/cao độ `FlutterTts` (`0.44` / `0.48`, pitch `1.0`) và tích hợp fallback Azure Neural TTS MP3 với L1 RAM cache (64 mục) + L2 Disk cache (200 tệp).
