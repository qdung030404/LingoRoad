import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../core/api/api_client.dart';

/// Playback for the open review, including learner audio when available locally.
class ConversationReviewAudio with WidgetsBindingObserver {
  ConversationReviewAudio(
    this.isCurrent, {
    this.fetchSample,
    this.playerFactory,
    this.ttsFactory,
  }) {
    WidgetsBinding.instance.addObserver(this);
  }

  static const int _maxCachedSamples = 24;
  static final AudioContext _speechAudioContext = AudioContext(
    android: const AudioContextAndroid(
      audioMode: AndroidAudioMode.normal,
      usageType: AndroidUsageType.media,
      contentType: AndroidContentType.speech,
    ),
  );

  final bool Function() isCurrent;
  final Future<Uint8List> Function(String)? fetchSample;
  final AudioPlayer Function()? playerFactory;
  final FlutterTts Function()? ttsFactory;
  final _samples = <String, Future<Uint8List>>{};
  Uint8List? _wav;
  AudioPlayer? _player;
  FlutterTts? _voice;
  int _generation = 0;
  bool _disposed = false;

  void setRecording(Uint8List? bytes) {
    if (!_disposed && isCurrent()) _wav = bytes;
  }

  bool hasTurn(List<Json> segments, String? id) =>
      _wav != null && id != null && segments.any((s) => s['itemId'] == id);

  Future<void> playSample(String text) async {
    final generation = ++_generation;
    await Future.wait([
      if (_voice != null) _voice!.stop(),
      if (_player != null) _player!.stop(),
    ]);
    if (!_active(generation)) return;

    final load = fetchSample;
    Object? neuralError;
    StackTrace? neuralStack;
    if (load != null) {
      final request = _samples.putIfAbsent(text, () => load(text));
      while (_samples.length > _maxCachedSamples) {
        final oldest = _samples.keys.first;
        if (oldest == text && _samples.length == 1) break;
        _samples.remove(oldest);
      }
      try {
        final bytes = await request;
        if (!_active(generation)) return;
        final player = _player ??= (playerFactory ?? AudioPlayer.new)();
        await player.setAudioContext(_speechAudioContext);
        if (!_active(generation)) return;
        await player.play(BytesSource(bytes, mimeType: 'audio/mpeg'));
        return;
      } catch (error, stackTrace) {
        if (identical(_samples[text], request)) _samples.remove(text);
        if (!_active(generation)) return;
        neuralError = error;
        neuralStack = stackTrace;
      }
    }

    try {
      await _playSystemSample(
        text,
        () => _active(generation),
      ).timeout(const Duration(seconds: 10));
    } catch (ttsError, ttsStack) {
      if (!_active(generation)) return;
      if (neuralError != null && neuralStack != null) {
        Error.throwWithStackTrace(neuralError, neuralStack);
      }
      Error.throwWithStackTrace(ttsError, ttsStack);
    }
  }

  Future<void> _playSystemSample(String text, bool Function() isActive) async {
    final voice = _voice ?? (ttsFactory ?? FlutterTts.new)();
    if (Platform.isAndroid) {
      final engines = await voice.getEngines.timeout(
        const Duration(seconds: 4),
      );
      if (engines is! List || engines.isEmpty) {
        throw const FormatException('No TTS engine');
      }
    }
    if (!isActive()) return;
    _voice = voice;
    await voice.stop();
    if (!isActive()) return;
    final available = await voice.isLanguageAvailable('en-US');
    if (available != true && available != 1) {
      throw const FormatException('English voice unavailable');
    }
    await voice.setLanguage('en-US');
    final isSingleWord = !text.trim().contains(RegExp(r'\s'));
    await voice.setSpeechRate(isSingleWord ? 0.40 : 0.46);
    await voice.setPitch(1.0);
    await voice.awaitSpeakCompletion(true);
    if (!isActive()) return;
    final spoken = await voice.speak(text);
    if (isActive() && spoken != 1 && spoken != true) {
      throw StateError('Sample playback failed');
    }
  }

  Future<void> playTurn(
    List<Json> segments,
    String id, {
    num? offset,
    num? duration,
  }) async {
    final clip = conversationClip(
      _wav!,
      segments.where((s) => s['itemId'] == id),
      offset: offset,
      duration: duration,
      padForDevicePlayback: offset != null && duration != null,
    );
    final generation = ++_generation;
    await _voice?.stop();
    if (!_active(generation)) return;
    final player = _player ??= (playerFactory ?? AudioPlayer.new)();
    await player.stop();
    if (!_active(generation)) return;
    await player.setAudioContext(_speechAudioContext);
    if (_active(generation)) {
      await player.play(BytesSource(clip, mimeType: 'audio/wav'));
    }
  }

  bool _active(int generation) =>
      !_disposed && isCurrent() && _generation == generation;

  Future<void> stop() async {
    if (_disposed) return;
    _generation++;
    await Future.wait([
      if (_player != null) _player!.stop(),
      if (_voice != null) _voice!.stop(),
    ]);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(stop());
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _wav = null;
    _samples.clear();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_player?.dispose());
    _voice?.stop();
  }
}

/// The Android capture writes a 44-byte WAV header and mono 16 kHz PCM.
/// Word offsets refer to the joined segments of this reply, as on the server.
Uint8List conversationClip(
  Uint8List wav,
  Iterable<Json> segments, {
  num? offset,
  num? duration,
  bool padForDevicePlayback = false,
}) {
  final pcm = BytesBuilder(copy: false);
  for (final segment in segments) {
    final start = 44 + ((segment['offsetMs'] as num) * 32).round();
    final end = start + ((segment['durationMs'] as num) * 32).round();
    pcm.add(Uint8List.sublistView(wav, start, end));
  }
  final joined = pcm.takeBytes();
  final start = ((offset ?? 0) * 16).round() * 2;
  final end = duration == null
      ? joined.length
      : (start + (duration * 16).round() * 2).clamp(0, joined.length);
  if (start < 0 || start >= end) {
    throw const FormatException('Invalid audio interval');
  }
  if (!padForDevicePlayback) {
    final clip = Uint8List(44 + end - start)
      ..setRange(0, 44, wav)
      ..setRange(44, 44 + end - start, joined, start);
    ByteData.sublistView(clip)
      ..setUint32(4, clip.length - 8, Endian.little)
      ..setUint32(40, clip.length - 44, Endian.little);
    return clip;
  }

  const preMarginSamples = 15 * 16;
  const postMarginSamples = 30 * 16;
  const leadingSilenceSamples = 90 * 16; // 2880 zero bytes
  const trailingSilenceSamples = 45 * 16; // 1440 zero bytes
  const maxFadeSamples = 8 * 16;

  final totalSamples = joined.length ~/ 2;
  final rawStartSample = start ~/ 2;
  final rawEndSample = (end ~/ 2).clamp(0, totalSamples);
  if (rawStartSample >= rawEndSample) {
    throw const FormatException('Invalid audio interval');
  }
  final sliceStartSample =
      (rawStartSample - preMarginSamples).clamp(0, totalSamples);
  final sliceEndSample =
      (rawEndSample + postMarginSamples).clamp(0, totalSamples);
  final sliceSamples = sliceEndSample - sliceStartSample;
  final leadingBytes = leadingSilenceSamples * 2;
  final sliceBytes = sliceSamples * 2;
  final trailingBytes = trailingSilenceSamples * 2;
  final dataBytes = leadingBytes + sliceBytes + trailingBytes;

  final clip = Uint8List(44 + dataBytes)
    ..setRange(0, 44, wav)
    ..setRange(
      44 + leadingBytes,
      44 + leadingBytes + sliceBytes,
      joined,
      sliceStartSample * 2,
    );
  final view = ByteData.sublistView(clip);
  final fadeSamples = sliceSamples < maxFadeSamples * 2
      ? sliceSamples ~/ 2
      : maxFadeSamples;
  for (var i = 0; i < fadeSamples; i++) {
    final gain = i / fadeSamples;
    final inOffset = 44 + leadingBytes + i * 2;
    final inSample = (view.getInt16(inOffset, Endian.little) * gain).round();
    view.setInt16(inOffset, inSample.clamp(-32768, 32767), Endian.little);

    final outOffset = 44 + leadingBytes + (sliceSamples - 1 - i) * 2;
    final outSample = (view.getInt16(outOffset, Endian.little) * gain).round();
    view.setInt16(outOffset, outSample.clamp(-32768, 32767), Endian.little);
  }
  view
    ..setUint32(4, clip.length - 8, Endian.little)
    ..setUint32(40, dataBytes, Endian.little);
  return clip;
}
