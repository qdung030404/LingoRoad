import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../../core/l10n/app_localizations.dart';
import 'offline_dictionary_models.dart';

@immutable
class SentenceTranslationResult {
  const SentenceTranslationResult({
    required this.sourceText,
    required this.translatedText,
    required this.resolvedDirection,
  });

  final String sourceText;
  final String translatedText;
  final DictionaryDirection resolvedDirection;

  /// Phần văn bản tiếng Anh (dùng để phát âm TTS và tách từ vựng lưu thẻ).
  String get englishSegment => resolvedDirection == DictionaryDirection.enToVi
      ? sourceText
      : translatedText;
}

abstract class OfflineSentenceTranslator {
  Future<bool> isReady();

  Future<bool> ensureModelsDownloaded({bool requireWifi = false});

  Future<void> deleteModels();

  Future<SentenceTranslationResult> translate(
    String text, {
    DictionaryDirection direction = DictionaryDirection.auto,
  });

  Future<void> dispose();
}

const Set<String> _commonViUnaccentedTokens = <String>{
  'toi',
  'ban',
  'chung',
  'minh',
  'khong',
  'duoc',
  'nhung',
  'ngay',
  'hom',
  'nay',
  'mai',
  'qua',
  'lam',
  'viec',
  'nguoi',
  'viet',
  'nam',
  'tieng',
  'anh',
  'hoc',
  'sinh',
  'cam',
  'xin',
  'chao',
  'muon',
  'thich',
  'rat',
  'nhieu',
  'trong',
  'cua',
  'voi',
  'nhu',
  'sao',
  'bao',
  'dau',
  'nao',
  'cho',
  'roi',
  'chua',
  'dang',
  'phai',
  'nen',
  'nha',
  'truong',
  'di',
  've',
  'den',
  'mot',
  'hai',
  'khac',
  'giup',
  'biet',
  'noi',
  'nghe',
  'doc',
  'xem',
};

const Set<String> _commonEnStopwords = <String>{
  'the',
  'a',
  'an',
  'is',
  'are',
  'was',
  'were',
  'be',
  'been',
  'have',
  'has',
  'had',
  'do',
  'does',
  'did',
  'will',
  'would',
  'could',
  'should',
  'can',
  'may',
  'might',
  'this',
  'that',
  'these',
  'those',
  'there',
  'their',
  'they',
  'them',
  'we',
  'you',
  'your',
  'she',
  'he',
  'it',
  'its',
  'and',
  'or',
  'but',
  'for',
  'from',
  'with',
  'about',
  'into',
  'over',
  'after',
  'before',
  'what',
  'when',
  'where',
  'which',
  'who',
  'how',
  'why',
  'not',
  'very',
  'just',
  'also',
  'more',
  'some',
  'any',
  'all',
  'each',
  'every',
  'because',
  'while',
  'through',
};

/// Xác định chiều dịch Anh → Việt hoặc Việt → Anh cho một câu.
DictionaryDirection detectSentenceDirection(
  String text, {
  DictionaryDirection requested = DictionaryDirection.auto,
}) {
  if (requested != DictionaryDirection.auto) return requested;
  final trimmed = text.trim();
  if (trimmed.isEmpty) return DictionaryDirection.enToVi;
  if (hasVietnameseDiacritics(trimmed)) {
    return DictionaryDirection.viToEn;
  }
  final tokens = RegExp(r'[a-zA-Z]+')
      .allMatches(trimmed.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  if (tokens.isEmpty) return DictionaryDirection.enToVi;

  var viHits = 0;
  var enHits = 0;
  for (final token in tokens) {
    if (_commonViUnaccentedTokens.contains(token)) viHits++;
    if (_commonEnStopwords.contains(token)) enHits++;
  }
  if (viHits >= 2 && viHits > enHits) {
    return DictionaryDirection.viToEn;
  }
  return DictionaryDirection.enToVi;
}

/// Nhận diện người dùng đang nhập cả câu/cụm dài thay vì một từ đơn.
bool looksLikeSentenceQuery(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  if (words >= 3) return true;
  if (words >= 2 &&
      (trimmed.length >= 18 || RegExp(r'[.,!?;:]$').hasMatch(trimmed))) {
    return true;
  }
  return false;
}

/// Trích xuất các từ tiếng Anh đáng chú ý trong câu để cho phép chạm tra nhanh / lưu flashcard.
List<String> extractEnglishKeywordsFromSentence(
  String englishText, {
  int maxCount = 10,
}) {
  final matches = RegExp(r"[A-Za-z]+(?:'[A-Za-z]+)?").allMatches(englishText);
  final seen = <String>{};
  final result = <String>[];
  for (final m in matches) {
    final raw = m.group(0)!;
    final lower = raw.toLowerCase();
    if (lower.length < 3 || _commonEnStopwords.contains(lower)) continue;
    if (seen.add(lower)) {
      result.add(lower);
      if (result.length >= maxCount) break;
    }
  }
  return result;
}

/// Bộ dịch câu song chiều 100% ngoại tuyến bằng Google ML Kit On-Device Translation.
class MlKitSentenceTranslator implements OfflineSentenceTranslator {
  OnDeviceTranslatorModelManager? _modelManager;
  OnDeviceTranslator? _enToVi;
  OnDeviceTranslator? _viToEn;
  bool _disposed = false;

  static bool get _isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  OnDeviceTranslatorModelManager get _manager =>
      _modelManager ??= OnDeviceTranslatorModelManager();

  @override
  Future<bool> isReady() async {
    if (!_isSupportedPlatform || _disposed) return false;
    try {
      final hasEn = await _manager.isModelDownloaded(
        TranslateLanguage.english.bcpCode,
      );
      final hasVi = await _manager.isModelDownloaded(
        TranslateLanguage.vietnamese.bcpCode,
      );
      return hasEn && hasVi;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> ensureModelsDownloaded({bool requireWifi = false}) async {
    if (!_isSupportedPlatform || _disposed) return false;
    final enOk =
        await _manager.isModelDownloaded(TranslateLanguage.english.bcpCode) ||
        await _manager.downloadModel(
          TranslateLanguage.english.bcpCode,
          isWifiRequired: requireWifi,
        );
    if (!enOk || _disposed) return false;
    final viOk =
        await _manager.isModelDownloaded(
          TranslateLanguage.vietnamese.bcpCode,
        ) ||
        await _manager.downloadModel(
          TranslateLanguage.vietnamese.bcpCode,
          isWifiRequired: requireWifi,
        );
    return viOk;
  }

  @override
  Future<void> deleteModels() async {
    if (!_isSupportedPlatform) return;
    await _closeTranslators();
    try {
      await _manager.deleteModel(TranslateLanguage.vietnamese.bcpCode);
    } catch (_) {}
  }

  @override
  Future<SentenceTranslationResult> translate(
    String text, {
    DictionaryDirection direction = DictionaryDirection.auto,
  }) async {
    final trimmed = text.trim();
    final resolved = detectSentenceDirection(trimmed, requested: direction);
    if (trimmed.isEmpty) {
      return SentenceTranslationResult(
        sourceText: '',
        translatedText: '',
        resolvedDirection: resolved,
      );
    }
    if (!_isSupportedPlatform) {
      throw UnsupportedError(
        AppLocalizations.current.tr(
          'dictionary.translator.unsupportedPlatform',
        ),
      );
    }

    final translator = resolved == DictionaryDirection.enToVi
        ? (_enToVi ??= OnDeviceTranslator(
            sourceLanguage: TranslateLanguage.english,
            targetLanguage: TranslateLanguage.vietnamese,
          ))
        : (_viToEn ??= OnDeviceTranslator(
            sourceLanguage: TranslateLanguage.vietnamese,
            targetLanguage: TranslateLanguage.english,
          ));

    final translated = (await translator.translateText(trimmed)).trim();
    return SentenceTranslationResult(
      sourceText: trimmed,
      translatedText: translated,
      resolvedDirection: resolved,
    );
  }

  Future<void> _closeTranslators() async {
    final en = _enToVi;
    final vi = _viToEn;
    _enToVi = null;
    _viToEn = null;
    try {
      await en?.close();
    } catch (_) {}
    try {
      await vi?.close();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _closeTranslators();
  }
}
