# Product Requirements Document (PRD) - Offline Dictionary & Neural TTS

## Mission (Sứ mệnh)

PRD định nghĩa hệ thống **Từ điển Song ngữ Ngoại tuyến (Anh ↔ Việt) kèm Dịch câu ML Kit và Phát âm Neural TTS (`OfflineDictionary & NeuralTTS`)**, giúp học viên tra cứu từ vựng với độ trễ ~1ms ngay cả khi không có Internet, dịch câu song chiều trên thiết bị, lưu trực tiếp từ tra cứu vào bộ thẻ FSRS và nghe phát âm chuẩn trên mọi thiết bị Android.

---

# 1. Problem Statement (Phát biểu Bài toán)

- Học viên thường cần tra nghĩa từ vựng nhanh khi đang học bài, ôn tập hoặc ngoại tuyến; việc gọi API tra cứu trực tuyến liên tục gây độ trễ mạng và phụ thuộc kết nối.
- Dịch câu dài cần mô hình dịch ngữ cảnh thay vì tra từng từ đơn lẻ.
- Trên một số thiết bị hoặc trình giả lập Android (ví dụ MuMu Player) không có sẵn gói giọng đọc `en-US` hệ thống, `FlutterTts` phát âm thất bại hoặc không phát ra tiếng, làm gián đoạn trải nghiệm học từ vựng và từ điển.

---

# 2. Goals & Measurable Outcomes (Mục tiêu & Kết quả có thể đo lường)

- **Tra cứu Từ điển ~1ms không nghẽn UI**: Chạy SQLite (`sqlite3`) trên Isolate nền riêng biệt (`SqliteOfflineDictionaryEngine`), hỗ trợ tra cứu song chiều tự động (`DictionaryDirection.auto`).
- **Tải & Kiểm định Gói Từ điển An toàn**: Gói nén GZip (`dictionary-en-vi-v*.db.gz`) phục vụ qua Backend (`DictionaryPackController`) với HTTP Range/ETag, kiểm tra SHA-256 streaming và giải nén trong Isolate trước khi kích hoạt.
- **Dịch Câu Ngoại tuyến Song chiều**: Tích hợp `MlKitSentenceTranslator` (`google_mlkit_translation`) kèm nhận diện tiếng Việt không dấu (`_commonViUnaccentedTokens`).
- **Phát âm 2 tầng Tin cậy 100% (`VocabularyTtsHelper`)**: Ưu tiên `FlutterTts` với tốc độ chuẩn hóa (`0.44` từ đơn / `0.48` cụm từ, cao độ khóa `1.0`), tự động fallback sang Azure Neural TTS MP3 (`POST /vocabulary/pronounce`) có cache 2 tầng (L1 RAM LRU 64 mục + L2 ổ đĩa 200 tệp).

---

# 3. Non-Goals (Ngoài mục tiêu)

- Không thay thế kho từ vựng cá nhân hóa FSRS (Feature 14 & 15); từ điển chỉ cung cấp tra cứu, dịch câu và nút lưu nhanh sang bộ thẻ FSRS.
- Không hỗ trợ cặp ngôn ngữ ngoài Anh–Việt trong phiên bản v1.

---

# 4. Target Users (Người dùng Mục tiêu)

- **Người học (Learner)**: Bật bong bóng từ điển nổi (`DictionaryFloatingBubble`), tải gói từ điển offline, tra từ Anh ↔ Việt, dịch câu, nghe phát âm và lưu từ vào bộ thẻ ôn tập.

---

# 5. User Journey (Hành trình Người dùng)

1. Học viên bật bong bóng từ điển trong cài đặt (`DictionarySettingsTile`) hoặc mở `DictionarySearchSheet`.
2. Nếu chưa cài gói từ điển, `DictionaryDownloadDialog` tải `manifest.json` (`GET /vocabulary/dictionary-pack/manifest`), tải tệp `.db.gz` (`GET /media/dictionary/packs/:filename`), kiểm tra SHA-256 và giải nén trong Isolate.
3. Học viên gõ từ tiếng Anh hoặc tiếng Việt: `SqliteOfflineDictionaryEngine` trả danh sách gợi ý tức thì (~1ms); chạm vào từ để mở `DictionaryWordDetailView` (phiên âm, nghĩa, ví dụ, nút phát âm, lưu thẻ).
4. Học viên chuyển sang tab dịch câu (`DictionaryTranslatePane`) để dịch đoạn văn bản dài bằng ML Kit offline và nghe phát âm phần tiếng Anh (`englishSegment`).

---

# 6. Functional Requirements (Yêu cầu Chức năng)

- **Phân phối Gói Từ điển Backend (`DictionaryPackController`)**:
  - `GET /vocabulary/dictionary-pack/manifest` (Public, cache 5 phút trên server).
  - `HEAD/GET /media/dictionary/packs/:filename` (Public, hỗ trợ ETag `If-None-Match` và `Range` byte streaming).
- **Engine Từ điển SQLite Isolate (`OfflineDictionaryController`)**:
  - Quản lý trạng thái tải/kiểm tra SHA-256/giải nén/sẵn sàng, lưu metadata vào `SharedPreferences` và lịch sử tra gần đây tối đa 30 từ (`_maxHistory = 30`).
- **Dịch câu Offline (`MlKitSentenceTranslator`)**: Tải model ML Kit on-device, xóa model giải phóng dung lượng và dịch song chiều.
- **Neural TTS Fallback (`POST /vocabulary/pronounce` & `VocabularyTtsHelper`)**:
  - Backend nhận `VocabularyPronounceDto` (`text` không rỗng, ≤ 300 ký tự), cache LRU 400 mục trong 24 giờ (`CuratedVocabularyService.pronounce`), ném `503 pronounce_unavailable` nếu ML/TTS không khả dụng.
  - Mobile giữ `VocabularyTtsHelper` với RAM cache 64 mục và disk cache `lingoroad-tts-cache` tối đa 200 tệp.

---

# 7. Business Rules (Quy tắc Nghiệp vụ)

- Tên file gói từ điển phải khớp regex `^dictionary-en-vi-v[0-9]+(?:\.[0-9]+)*\.db\.gz$`, chặn path traversal (`..`, `/`, `\`).
- Kiểm tra SHA-256 phải khớp 100% với manifest trước khi thay thế file `.db` chính thức.
- Văn bản gửi `POST /vocabulary/pronounce` tối đa 300 ký tự (`maxNeuralTextLength = 300`).

---

# 8. Success Criteria (Tiêu chí Thành công)

- Tải và giải nén gói từ điển không làm giật/treo UI thread.
- Tìm kiếm từ điển và dịch câu hoạt động hoàn toàn ngoại tuyến sau khi đã tải gói và model ML Kit.
- Thiết bị thiếu `en-US` TTS vẫn phát âm bình thường qua Azure Neural TTS fallback và không gọi lại server cho các từ đã cache ở RAM/ổ đĩa.
