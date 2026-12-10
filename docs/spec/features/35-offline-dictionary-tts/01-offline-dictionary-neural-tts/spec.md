# Feature Specification: Offline Dictionary & Neural TTS

## Mission (Sứ mệnh)

Đặc tả hành vi chi tiết của hệ thống **Từ điển Ngoại tuyến (`OfflineDictionaryController`, `DictionaryPackController`)**, **Dịch câu ML Kit (`MlKitSentenceTranslator`)**, và **Phát âm Lai (`VocabularyTtsHelper`)**.

---

# 1. Feature Overview (Tổng quan Tính năng)

- Tra cứu từ điển Anh ↔ Việt ngoại tuyến trên SQLite Isolate độ trễ ~1ms.
- Tải gói từ điển `.db.gz` có kiểm định SHA-256, hỗ trợ HTTP Range/ETag.
- Dịch câu ngoại tuyến bằng Google ML Kit và phát âm 2 tầng (On-device TTS + Azure Neural TTS fallback có cache RAM/Disk).

---

# 2. User Stories (Câu chuyện Người dùng)

- **Là một học viên**, tôi muốn bật bong bóng từ điển để tra nhanh từ vựng bất cứ lúc nào kể cả khi mất mạng.
- **Là một học viên**, tôi muốn nghe phát âm chuẩn của mọi từ hoặc câu mẫu ngay cả khi thiết bị không cài gói giọng đọc tiếng Anh hệ thống.

---

# 3. Detailed Behavior (Hành vi Chi tiết)

### 3.1. Tải & Cài đặt Gói Từ điển
1. Mobile gọi `GET /vocabulary/dictionary-pack/manifest` lấy `version`, `filename`, `downloadUrl`, `compressedBytes`, `uncompressedBytes`, `sha256`, `wordCount`.
2. Tải tệp từ `GET /media/dictionary/packs/:filename` về tệp tạm `.part` kèm callback tiến độ (`downloadedBytes / totalBytes`), hỗ trợ hủy qua `CancelToken`.
3. Gọi `verifyAndExtractPackInIsolate`: tính `sha256` streaming, đối chiếu với manifest; giải nén `gzip` ra `tmpDbPath`; mở `sqlite3` kiểm tra bảng `words` có `COUNT(*) > 0`.
4. Di chuyển vào vị trí chính thức, lưu metadata vào `SharedPreferences` và mở worker Isolate (`SqliteOfflineDictionaryEngine.open`).

### 3.2. Tra cứu & Dịch câu Ngoại tuyến
1. Người dùng nhập từ khóa → `SqliteOfflineDictionaryEngine.search(query, direction: auto, limit: 20)` chạy trên worker Isolate, tự nhận diện hướng Anh–Việt hoặc Việt–Anh.
2. Chạm kết quả → `lookupExact(word)` hiển thị chi tiết nghĩa, phiên âm, ví dụ và lưu vào lịch sử gần đây (tối đa 30 từ).
3. Ở tab Dịch câu, `MlKitSentenceTranslator.translate(text, direction)` kiểm tra nhận diện tiếng Việt (kể cả không dấu qua `_commonViUnaccentedTokens`), dịch sang ngôn ngữ đích và trích `englishSegment` để phát âm/tách từ.

### 3.3. Phát âm Lai (`VocabularyTtsHelper`)
1. Thử phát qua `FlutterTts` (`rate = 0.44` cho từ đơn hoặc `0.48` cho cụm từ, `pitch = 1.0`, timeout setup 2s).
2. Nếu on-device TTS không sẵn sàng hoặc thất bại và độ dài ≤ 300 ký tự:
   - Kiểm tra L1 `_ramCache` → kiểm tra L2 disk `lingoroad-tts-cache` → gọi `POST /vocabulary/pronounce`.
   - Backend chuẩn hóa text, kiểm tra LRU cache 400 mục (TTL 24h), gọi ML service sinh MP3 base64 và trả về.
   - Mobile lưu vào RAM/Disk cache và phát qua `AudioPlayer`.

---

# 4. State Machine (Sơ đồ Trạng thái)

### Trạng thái Gói Từ điển (`DictionaryPackState`)
`notInstalled` → `checking` → `downloading` → `extracting` → `ready` (hoặc `error` khi sai SHA-256 / lỗi mạng / hủy tải).

---

# 5. Business Rules (Quy tắc Nghiệp vụ)

- Tên file gói từ điển phải khớp `^dictionary-en-vi-v[0-9]+(?:\.[0-9]+)*\.db\.gz$`.
- Sai mã SHA-256 phải hủy bỏ tệp tạm và báo lỗi `FormatException`, tuyệt đối không ghi đè DB hiện có.
- Văn bản phát âm Neural TTS không được rỗng và không vượt quá 300 ký tự (`VocabularyPronounceDto`).

---

# 6. Edge Cases (Các Trường hợp Ngoại lệ / Biên)

- **Người dùng hủy tải giữa chừng**: `CancelToken` ngắt tải và dọn tệp `.part` mà không làm hỏng gói cũ (nếu đang nâng cấp).
- **Manifest chưa có trên storage**: Server trả `404 DICTIONARY_PACK_UNAVAILABLE`.
- **ML/Neural TTS tạm lỗi**: Backend trả `503 pronounce_unavailable`; Mobile hiển thị thông báo `vocabulary.tts.unavailable` (i18n).

---

# 7. UI/UX Behavior (Hành vi Giao diện Người dùng)

- **Bong bóng Từ điển (`DictionaryFloatingBubble`)**: Kéo thả linh hoạt, tự neo cạnh trái/phải (`isDockedRight`, `isEdgeParked`, `yFraction`).
- **Sheet Tra cứu (`DictionarySearchSheet`)**: Chuyển mượt giữa tab Tra từ (`DictionaryWordDetailView`) và tab Dịch câu (`DictionaryTranslatePane`), kèm thanh tiến độ tải gói từ điển/ML Kit.

---

# 8. API Requirements (Yêu cầu API)

- `GET /vocabulary/dictionary-pack/manifest` — Public, `@Throttle(30/60s)`
- `HEAD /media/dictionary/packs/:filename` & `GET /media/dictionary/packs/:filename` — Public, `@Throttle(20/60s)`, ETag & Byte Range
- `POST /vocabulary/pronounce` — `JwtAuthGuard`, Body `{ text: string }` (≤ 300 ký tự)
