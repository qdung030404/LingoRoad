import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';

/// Shared on-device English TTS fallback for vocabulary playback when remote
/// audio URLs are missing or unreachable.
class VocabularyTtsHelper {
  VocabularyTtsHelper([
    this._tts,
    this._speakTimeout,
    this._setupTimeout = const Duration(seconds: 2),
  ]);

  static const String unavailableMessage =
      'Không thể phát âm thanh. Thiết bị chưa có bộ đọc tiếng Anh (TTS).';

  FlutterTts? _tts;
  final Duration? _speakTimeout;
  final Duration _setupTimeout;
  bool _configured = false;
  bool _disposed = false;

  static bool _isSuccess(Object? result) =>
      result == 1 || result == true || result == null;

  Duration _timeoutFor(String text) {
    final override = _speakTimeout;
    if (override != null) return override;
    final ms = (4000 + text.length * 80).clamp(4000, 12000);
    return Duration(milliseconds: ms);
  }

  Future<bool> speak(String text) async {
    final clean = text.trim();
    if (_disposed || clean.isEmpty) return false;
    try {
      final tts = _tts ??= FlutterTts();
      if (!_configured) {
        final langResult = await tts
            .setLanguage('en-US')
            .timeout(_setupTimeout, onTimeout: () => 0);
        if (_disposed || !_isSuccess(langResult)) return false;
        await tts
            .setSpeechRate(0.48)
            .timeout(_setupTimeout, onTimeout: () => 1);
        await tts
            .awaitSpeakCompletion(true)
            .timeout(_setupTimeout, onTimeout: () => 1);
        if (_disposed) return false;
        _configured = true;
      }
      await tts.stop().timeout(_setupTimeout, onTimeout: () => 0);
      if (_disposed) return false;
      var timedOut = false;
      final result = await tts
          .speak(clean)
          .timeout(
            _timeoutFor(clean),
            onTimeout: () {
              timedOut = true;
              return 0;
            },
          );
      if (timedOut) {
        unawaited(tts.stop().then<void>((_) {}, onError: (_) {}));
        return false;
      }
      if (_disposed) return false;
      return _isSuccess(result);
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    final tts = _tts;
    if (_disposed || tts == null) return;
    try {
      await tts.stop();
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _configured = false;
    final tts = _tts;
    _tts = null;
    if (tts != null) {
      unawaited(tts.stop().then<void>((_) {}, onError: (_) {}));
    }
  }
}
