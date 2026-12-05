import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';

/// Shared on-device English TTS fallback for vocabulary playback when remote
/// audio URLs are missing or unreachable.
class VocabularyTtsHelper {
  VocabularyTtsHelper([this._tts]);

  FlutterTts? _tts;
  bool _configured = false;
  bool _disposed = false;

  Future<bool> speak(String text) async {
    final clean = text.trim();
    if (_disposed || clean.isEmpty) return false;
    try {
      final tts = _tts ??= FlutterTts();
      if (!_configured) {
        await tts.setLanguage('en-US');
        await tts.setSpeechRate(0.48);
        await tts.awaitSpeakCompletion(true);
        if (_disposed) return false;
        _configured = true;
      }
      await tts.stop();
      if (_disposed) return false;
      final result = await tts
          .speak(clean)
          .timeout(const Duration(seconds: 6), onTimeout: () => 1);
      if (_disposed) return false;
      return result == 1 || result == true || result == null;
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
