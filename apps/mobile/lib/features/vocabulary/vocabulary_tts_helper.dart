import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';

/// Calibrated on-device [FlutterTts] pronunciation player (`0.44` single-word /
/// `0.48` multi-word speech rate, locked `1.0` pitch) for Vocabulary, Dictionary
/// lookup, Contextual word lookup, and AI Tutor cards, with automatic Azure
/// Neural TTS MP3 fallback (`POST /vocabulary/pronounce` + L1 RAM LRU + L2
/// persistent disk cache) when on-device English TTS is unavailable or fails
/// (e.g. on MuMu Player / emulators without an `en-US` voice).
class VocabularyTtsHelper {
  VocabularyTtsHelper([
    FlutterTts? tts,
    Duration? speakTimeout,
    Duration setupTimeout = const Duration(seconds: 2),
  ]) : this._(tts, speakTimeout, setupTimeout, null, null, null);

  VocabularyTtsHelper.withNeural({
    FlutterTts? tts,
    Duration? speakTimeout,
    Duration setupTimeout = const Duration(seconds: 2),
    Future<Uint8List?> Function(String text)? fetchNeuralAudio,
    AudioPlayer Function()? playerFactory,
    Future<Directory?> Function()? cacheDirectoryProvider,
  }) : this._(
         tts,
         speakTimeout,
         setupTimeout,
         fetchNeuralAudio,
         playerFactory,
         cacheDirectoryProvider,
       );

  VocabularyTtsHelper._(
    this._tts,
    this._speakTimeout,
    this._setupTimeout,
    this._fetchNeuralAudio,
    this._playerFactory,
    this._cacheDirectoryProvider,
  );

  static String get unavailableMessage =>
      AppLocalizations.current.tr('vocabulary.tts.unavailable');

  static const double singleWordSpeechRate = 0.44;
  static const double multiWordSpeechRate = 0.48;
  static const double lockedPitch = 1.0;

  static const int maxNeuralTextLength = 300;
  static const int _maxRamCacheEntries = 64;
  static const int _maxDiskCacheFiles = 200;
  static const String _diskCacheFolderName = 'lingoroad-tts-cache';

  static final AudioContext _speechAudioContext = AudioContext(
    android: const AudioContextAndroid(
      audioMode: AndroidAudioMode.normal,
      usageType: AndroidUsageType.media,
      contentType: AndroidContentType.speech,
    ),
  );

  static final Map<String, Uint8List> _ramCache = <String, Uint8List>{};
  static final Map<String, Future<Uint8List?>> _inflight =
      <String, Future<Uint8List?>>{};
  static final Map<String, Future<void>> _pendingDiskWrites =
      <String, Future<void>>{};
  static Dio? _sharedDio;
  static int _tmpFileSeq = 0;

  FlutterTts? _tts;
  AudioPlayer? _player;
  final Duration? _speakTimeout;
  final Duration _setupTimeout;
  final Future<Uint8List?> Function(String text)? _fetchNeuralAudio;
  final AudioPlayer Function()? _playerFactory;
  final Future<Directory?> Function()? _cacheDirectoryProvider;

  bool _configured = false;
  double? _configuredRate;
  bool _playerConfigured = false;
  bool _disposed = false;
  int _generation = 0;
  Completer<bool>? _neuralCompleter;

  @visibleForTesting
  static void clearMemoryCache() {
    _ramCache.clear();
    _inflight.clear();
  }

  @visibleForTesting
  static Future<void> flushPendingDiskWrites() async {
    final pending = _pendingDiskWrites.values.toList();
    if (pending.isEmpty) return;
    await Future.wait<void>(
      pending.map((f) => f.then<void>((_) {}, onError: (_) {})),
    );
  }

  static bool get _isFlutterTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static bool _isSuccess(Object? result) =>
      result == 1 || result == true || result == null;

  static String _normalizeCacheKey(String clean) =>
      clean.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  static String _hashCacheKey64Hex(String cacheKey) {
    final digest = sha256.convert(utf8.encode(cacheKey)).bytes;
    final buffer = StringBuffer();
    for (var i = 0; i < 8; i++) {
      buffer.write(digest[i].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static Uint8List? _getFromRamCache(String cacheKey) {
    final existing = _ramCache.remove(cacheKey);
    if (existing == null) return null;
    _ramCache[cacheKey] = existing;
    return existing;
  }

  static void _putInRamCache(String cacheKey, Uint8List bytes) {
    if (bytes.isEmpty) return;
    _ramCache.remove(cacheKey);
    _ramCache[cacheKey] = bytes;
    while (_ramCache.length > _maxRamCacheEntries) {
      _ramCache.remove(_ramCache.keys.first);
    }
  }

  static Dio _getSharedDio() {
    final existing = _sharedDio;
    if (existing != null) return existing;
    return _sharedDio = Dio(
      BaseOptions(
        baseUrl: AppConfig().apiBaseUrl,
        connectTimeout: const Duration(milliseconds: 4000),
        receiveTimeout: const Duration(milliseconds: 5000),
        headers: const <String, String>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
  }

  @visibleForTesting
  static Uint8List? extractAudioBytesFromResponse(Object? raw) {
    Object? body = raw;
    if (body is String && body.isNotEmpty) {
      try {
        body = jsonDecode(body);
      } catch (_) {
        return null;
      }
    }
    if (body is! Map) return null;
    Object? audioBase64;
    final nested = body['data'];
    if (nested is Map) {
      audioBase64 = nested['audioBase64'];
    }
    audioBase64 ??= body['audioBase64'];
    if (audioBase64 is! String) return null;
    final trimmed = audioBase64.trim();
    if (trimmed.isEmpty) return null;
    try {
      final bytes = base64Decode(trimmed);
      return bytes.isNotEmpty ? bytes : null;
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> _defaultFetchNeuralAudio(String clean) async {
    try {
      final res = await _getSharedDio().post<Object?>(
        '/vocabulary/pronounce',
        data: <String, dynamic>{'text': clean},
      );
      return extractAudioBytesFromResponse(res.data);
    } catch (_) {
      return null;
    }
  }

  Duration _timeoutFor(String text) {
    final override = _speakTimeout;
    if (override != null) return override;
    final ms = (4000 + text.length * 80).clamp(4000, 12000);
    return Duration(milliseconds: ms);
  }

  Future<Directory?> _resolveCacheSubdir() async {
    if (kIsWeb) return null;
    final provider = _cacheDirectoryProvider;
    if (provider == null && _isFlutterTest) return null;
    try {
      final baseDir = provider != null
          ? await provider()
          : await getTemporaryDirectory();
      if (baseDir == null) return null;
      final sep = Platform.pathSeparator;
      final basePath = baseDir.path.endsWith(sep)
          ? baseDir.path.substring(0, baseDir.path.length - sep.length)
          : baseDir.path;
      final dir = Directory('$basePath$sep$_diskCacheFolderName');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _readDiskCache(String cacheKey) async {
    final pendingWrite = _pendingDiskWrites[cacheKey];
    if (pendingWrite != null) {
      try {
        await pendingWrite;
      } catch (_) {}
    }
    final dir = await _resolveCacheSubdir();
    if (dir == null) return null;
    final sep = Platform.pathSeparator;
    final file = File('${dir.path}${sep}v1_${_hashCacheKey64Hex(cacheKey)}.mp3');
    try {
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        unawaited(file.delete().then<void>((_) {}, onError: (_) {}));
        return null;
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }

  void _scheduleDiskCacheWrite(String cacheKey, Uint8List bytes) {
    if (bytes.isEmpty) return;
    late final Future<void> writeFuture;
    writeFuture = _writeDiskCache(cacheKey, bytes).whenComplete(() {
      if (identical(_pendingDiskWrites[cacheKey], writeFuture)) {
        _pendingDiskWrites.remove(cacheKey);
      }
    });
    _pendingDiskWrites[cacheKey] = writeFuture;
  }

  Future<void> _writeDiskCache(String cacheKey, Uint8List bytes) async {
    final dir = await _resolveCacheSubdir();
    if (dir == null) return;
    final sep = Platform.pathSeparator;
    final hash = _hashCacheKey64Hex(cacheKey);
    final targetPath = '${dir.path}${sep}v1_$hash.mp3';
    final tmpFile = File('${dir.path}${sep}v1_$hash.${++_tmpFileSeq}.tmp');
    try {
      await tmpFile.writeAsBytes(bytes, flush: true);
      await tmpFile.rename(targetPath);
      await _pruneDiskCacheIfNeeded(dir);
    } catch (_) {
      try {
        if (await tmpFile.exists()) {
          await tmpFile.delete();
        }
      } catch (_) {}
    }
  }

  static Future<void> _pruneDiskCacheIfNeeded(Directory dir) async {
    try {
      final entities = await dir.list(followLinks: false).toList();
      final mp3Files = <File>[];
      for (final entity in entities) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          mp3Files.add(entity);
        }
      }
      if (mp3Files.length <= _maxDiskCacheFiles) return;
      final stamped = <({File file, DateTime modified})>[];
      for (final file in mp3Files) {
        DateTime modified;
        try {
          modified = await file.lastModified();
        } catch (_) {
          modified = DateTime.fromMillisecondsSinceEpoch(0);
        }
        stamped.add((file: file, modified: modified));
      }
      stamped.sort((a, b) => a.modified.compareTo(b.modified));
      final excess = stamped.length - _maxDiskCacheFiles;
      for (var i = 0; i < excess; i++) {
        try {
          await stamped[i].file.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _evictCacheEntry(String cacheKey) async {
    _ramCache.remove(cacheKey);
    final pendingWrite = _pendingDiskWrites[cacheKey];
    if (pendingWrite != null) {
      try {
        await pendingWrite;
      } catch (_) {}
    }
    final dir = await _resolveCacheSubdir();
    if (dir == null) return;
    final sep = Platform.pathSeparator;
    final file = File('${dir.path}${sep}v1_${_hashCacheKey64Hex(cacheKey)}.mp3');
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<Uint8List?> _loadAndCacheNeuralAudio(
    String clean,
    String cacheKey, {
    required bool canUseDisk,
    required Future<Uint8List?> Function(String text)? customFetcher,
    required bool canUseDefaultNetwork,
  }) async {
    if (canUseDisk) {
      final diskHit = await _readDiskCache(cacheKey);
      if (diskHit != null && diskHit.isNotEmpty) {
        _putInRamCache(cacheKey, diskHit);
        return diskHit;
      }
    }

    Uint8List? fetched;
    if (customFetcher != null) {
      try {
        fetched = await customFetcher(clean);
      } catch (_) {
        fetched = null;
      }
    } else if (canUseDefaultNetwork) {
      fetched = await _defaultFetchNeuralAudio(clean);
    }

    if (fetched == null || fetched.isEmpty) {
      return null;
    }

    _putInRamCache(cacheKey, fetched);
    if (canUseDisk) {
      _scheduleDiskCacheWrite(cacheKey, fetched);
    }
    return fetched;
  }

  Future<Uint8List?> _resolveNeuralAudio(String clean, String cacheKey) async {
    final l1Hit = _getFromRamCache(cacheKey);
    if (l1Hit != null) return l1Hit;

    final inflightExisting = _inflight[cacheKey];
    if (inflightExisting != null) {
      return await inflightExisting;
    }

    final customFetcher = _fetchNeuralAudio;
    final isTest = _isFlutterTest;
    final canUseDisk = !kIsWeb && (_cacheDirectoryProvider != null || !isTest);
    final canUseDefaultNetwork = !kIsWeb && !isTest;
    if (!canUseDisk && customFetcher == null && !canUseDefaultNetwork) {
      return null;
    }

    final future = _loadAndCacheNeuralAudio(
      clean,
      cacheKey,
      canUseDisk: canUseDisk,
      customFetcher: customFetcher,
      canUseDefaultNetwork: canUseDefaultNetwork,
    );
    _inflight[cacheKey] = future;
    try {
      return await future;
    } finally {
      if (identical(_inflight[cacheKey], future)) {
        _inflight.remove(cacheKey);
      }
    }
  }

  Future<bool> _playNeuralBytes(
    Uint8List mp3Bytes, {
    required String clean,
    required String cacheKey,
    required int gen,
  }) async {
    if (_disposed || gen != _generation) {
      return false;
    }

    AudioPlayer player;
    try {
      player = _player ??= (_playerFactory ?? AudioPlayer.new)();
      if (!_playerConfigured) {
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setAudioContext(_speechAudioContext);
        if (_disposed || gen != _generation) {
          return false;
        }
        _playerConfigured = true;
      }
    } catch (_) {
      return false;
    }

    final completer = Completer<bool>();
    _neuralCompleter = completer;
    StreamSubscription<void>? completeSub;
    StreamSubscription<PlayerState>? stateSub;

    void finish(bool value) {
      if (!completer.isCompleted) {
        completer.complete(value);
      }
    }

    try {
      completeSub = player.onPlayerComplete.listen(
        (_) => finish(true),
        onError: (_) => finish(false),
      );
      try {
        stateSub = player.onPlayerStateChanged.listen((state) {
          if (state == PlayerState.stopped) {
            finish(false);
          }
        });
      } on UnimplementedError catch (_) {
        // Minimal test fakes may omit onPlayerStateChanged.
      }

      try {
        await player
            .play(BytesSource(mp3Bytes, mimeType: 'audio/mpeg'))
            .timeout(_timeoutFor(clean));
      } on TimeoutException {
        finish(false);
        unawaited(_safeStopPlayer(player));
        return false;
      } catch (_) {
        finish(false);
        await _evictCacheEntry(cacheKey);
        return false;
      }

      if (_disposed || gen != _generation) {
        finish(false);
        return false;
      }

      var timedOut = false;
      final completed = await completer.future.timeout(
        _timeoutFor(clean),
        onTimeout: () {
          timedOut = true;
          return false;
        },
      );
      if (timedOut) {
        unawaited(_safeStopPlayer(player));
        return false;
      }
      if (_disposed || gen != _generation || !completed) {
        return false;
      }
      return true;
    } finally {
      if (identical(_neuralCompleter, completer)) {
        _neuralCompleter = null;
      }
      if (completeSub != null) {
        unawaited(completeSub.cancel());
      }
      if (stateSub != null) {
        unawaited(stateSub.cancel());
      }
    }
  }

  Future<bool> _trySpeakOnDevice(
    String clean, {
    required int gen,
    required bool stoppedTtsAtEntry,
  }) async {
    try {
      final targetRate = clean.contains(RegExp(r'\s'))
          ? multiWordSpeechRate
          : singleWordSpeechRate;
      final tts = _tts ??= FlutterTts();
      if (!_configured) {
        final langResult = await tts
            .setLanguage('en-US')
            .timeout(_setupTimeout, onTimeout: () => 0);
        if (_disposed || gen != _generation || !_isSuccess(langResult)) {
          return false;
        }
        await tts
            .setSpeechRate(targetRate)
            .timeout(_setupTimeout, onTimeout: () => 1);
        await tts
            .setPitch(lockedPitch)
            .timeout(_setupTimeout, onTimeout: () => 1);
        await tts
            .awaitSpeakCompletion(true)
            .timeout(_setupTimeout, onTimeout: () => 1);
        if (_disposed || gen != _generation) return false;
        _configured = true;
        _configuredRate = targetRate;
      } else if (_configuredRate != targetRate) {
        await tts
            .setSpeechRate(targetRate)
            .timeout(_setupTimeout, onTimeout: () => 1);
        if (_disposed || gen != _generation) return false;
        _configuredRate = targetRate;
      }

      if (!stoppedTtsAtEntry) {
        await tts.stop().timeout(_setupTimeout, onTimeout: () => 0);
      }
      if (_disposed || gen != _generation) return false;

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
      if (_disposed || gen != _generation) return false;
      return _isSuccess(result);
    } catch (_) {
      _configured = false;
      _configuredRate = null;
      return false;
    }
  }

  Future<bool> speak(String text) async {
    final clean = text.trim();
    if (_disposed || clean.isEmpty) return false;

    final gen = ++_generation;
    _cancelPendingNeuralCompleter();

    final existingPlayer = _player;
    final existingTts = _tts;
    var stoppedTtsAtEntry = false;

    if (existingPlayer != null) {
      try {
        await existingPlayer.stop().timeout(_setupTimeout, onTimeout: () {});
      } catch (_) {}
    }
    if (existingTts != null && _configured) {
      stoppedTtsAtEntry = true;
      try {
        await existingTts.stop().timeout(_setupTimeout, onTimeout: () => 0);
      } catch (_) {}
    }
    if (_disposed || gen != _generation) return false;

    // Step 1: Calibrated On-Device FlutterTts FIRST (0 ms network, 0 Azure quota).
    final onDeviceSucceeded = await _trySpeakOnDevice(
      clean,
      gen: gen,
      stoppedTtsAtEntry: stoppedTtsAtEntry,
    );
    if (onDeviceSucceeded) return true;
    if (_disposed || gen != _generation) return false;

    // Step 2: Automatic Cached Azure Neural TTS Fallback when device TTS fails/unavailable.
    if (clean.length > maxNeuralTextLength) return false;
    final canUseNeuralFallback =
        _fetchNeuralAudio != null ||
        _cacheDirectoryProvider != null ||
        (!kIsWeb && !_isFlutterTest);
    if (!canUseNeuralFallback) return false;

    final cacheKey = _normalizeCacheKey(clean);
    final mp3Bytes = await _resolveNeuralAudio(clean, cacheKey);
    if (_disposed || gen != _generation) return false;
    if (mp3Bytes == null || mp3Bytes.isEmpty) return false;

    return _playNeuralBytes(
      mp3Bytes,
      clean: clean,
      cacheKey: cacheKey,
      gen: gen,
    );
  }

  void _cancelPendingNeuralCompleter() {
    final pending = _neuralCompleter;
    _neuralCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(false);
    }
  }

  static Future<void> _safeStopPlayer(AudioPlayer? player) async {
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
  }

  static Future<void> _safeDisposePlayer(AudioPlayer? player) async {
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
  }

  static Future<void> _safeStopTts(FlutterTts? tts) async {
    if (tts == null) return;
    try {
      await tts.stop();
    } catch (_) {}
  }

  Future<void> stop() async {
    if (_disposed) return;
    _generation++;
    _cancelPendingNeuralCompleter();
    final player = _player;
    final tts = _tts;
    await Future.wait<void>([
      if (player != null) _safeStopPlayer(player),
      if (tts != null) _safeStopTts(tts),
    ]);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    _cancelPendingNeuralCompleter();
    _configured = false;
    _configuredRate = null;
    _playerConfigured = false;
    final player = _player;
    _player = null;
    final tts = _tts;
    _tts = null;
    if (player != null) {
      unawaited(_safeDisposePlayer(player));
    }
    if (tts != null) {
      unawaited(_safeStopTts(tts));
    }
  }
}
