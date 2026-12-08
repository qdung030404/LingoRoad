import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Lightweight disk cache for remote raster learning media built on existing
/// `path_provider`, `crypto`, and `dio` dependencies (zero extra pub packages).
///
/// Features:
/// - SHA-256 content-addressed files under `<tmp>/lingoroad_media_cache/`.
/// - Synchronous RAM LRU path index (`peekSync`) so widget rebuilds render
///   cached files on frame 0 without flashing spinners.
/// - Single-flight request coalescing for concurrent identical URL downloads.
/// - Atomic `.tmp -> rename` writes and bounded eviction (50 MB / 250 files).
/// - Clean no-op fallback on web or inside `flutter test` environments where
///   `path_provider` platform channels are unavailable.
class NetworkMediaDiskCache {
  NetworkMediaDiskCache._();

  static const int _maxMemoryEntries = 200;
  static const int _maxDiskFiles = 250;
  static const int _maxDiskBytes = 50 * 1024 * 1024;
  static const Duration _evictCooldown = Duration(minutes: 5);
  static const Duration _connectTimeout = Duration(seconds: 10);
  static const Duration _receiveTimeout = Duration(seconds: 20);

  static final LinkedHashMap<String, File> _memoryIndex =
      LinkedHashMap<String, File>();
  static final Map<String, Future<File?>> _inFlight =
      <String, Future<File?>>{};
  static Directory? _cacheDir;
  static bool _disabled = false;
  static DateTime? _lastEvictionAt;
  static Dio? _sharedDio;

  /// Test hook: override cache root directory (e.g. `Directory.systemTemp`).
  @visibleForTesting
  static Directory? debugOverrideDir;

  /// Test hook: override Dio client used for downloads.
  @visibleForTesting
  static Dio? debugOverrideDio;

  static bool get isAvailable {
    if (kIsWeb || _disabled) return false;
    if (debugOverrideDir != null) return true;
    // Avoid touching platform channels or real sockets in widget tests unless
    // explicitly opted in via `debugOverrideDir`.
    if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
    return true;
  }

  /// Fast synchronous lookup from the in-memory path index.
  static File? peekSync(String url) {
    if (!isAvailable) return null;
    final key = _cacheKey(url);
    final file = _memoryIndex.remove(key);
    if (file == null) return null;
    if (file.existsSync()) {
      _memoryIndex[key] = file;
      return file;
    }
    return null;
  }

  /// Resolves a cached [File] from disk or downloads and stores it atomically.
  /// Returns `null` when unavailable or if download fails, letting callers fall
  /// back cleanly to [Image.network].
  static Future<File?> getOrFetch(String url) {
    if (!isAvailable) return Future<File?>.value(null);
    final key = _cacheKey(url);
    final memHit = _memoryIndex.remove(key);
    if (memHit != null && memHit.existsSync()) {
      _memoryIndex[key] = memHit;
      return Future<File?>.value(memHit);
    }
    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _resolveOrDownload(url, key).whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = future;
    return future;
  }

  static Future<File?> _resolveOrDownload(String url, String key) async {
    try {
      final dir = await _ensureCacheDir();
      if (dir == null) return null;

      final ext = _safeExtension(url);
      final target = File('${dir.path}${Platform.pathSeparator}$key$ext');
      if (await target.exists()) {
        final len = await target.length();
        if (len > 0) {
          _rememberInMemory(key, target);
          return target;
        }
        await target.delete().catchError((Object _) => target);
      }

      final dio = _getDio();
      final response = await dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (status) => status != null && status >= 200 && status < 300,
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty || bytes.length > 12 * 1024 * 1024) {
        return null;
      }

      final tmp = File(
        '${dir.path}${Platform.pathSeparator}$key.${DateTime.now().microsecondsSinceEpoch}.tmp',
      );
      await tmp.writeAsBytes(bytes, flush: true);
      try {
        if (await target.exists()) {
          await target.delete();
        }
        await tmp.rename(target.path);
      } catch (_) {
        await tmp.copy(target.path);
        await tmp.delete().catchError((Object _) => tmp);
      }

      _rememberInMemory(key, target);
      _scheduleEvictionIfNeeded(dir);
      return target;
    } catch (_) {
      return null;
    }
  }

  static Future<Directory?> _ensureCacheDir() async {
    if (debugOverrideDir != null) {
      if (!await debugOverrideDir!.exists()) {
        await debugOverrideDir!.create(recursive: true);
      }
      return debugOverrideDir;
    }
    if (_cacheDir != null && await _cacheDir!.exists()) {
      return _cacheDir;
    }
    try {
      final tmpRoot = await getTemporaryDirectory();
      final dir = Directory(
        '${tmpRoot.path}${Platform.pathSeparator}lingoroad_media_cache',
      );
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _cacheDir = dir;
      return dir;
    } catch (_) {
      _disabled = true;
      return null;
    }
  }

  static Dio _getDio() {
    if (debugOverrideDio != null) return debugOverrideDio!;
    return _sharedDio ??= Dio(
      BaseOptions(
        connectTimeout: _connectTimeout,
        receiveTimeout: _receiveTimeout,
      ),
    );
  }

  static String _cacheKey(String url) =>
      sha256.convert(utf8.encode(url)).toString();

  static String _safeExtension(String url) {
    final uri = Uri.tryParse(url);
    final path = (uri?.path ?? '').toLowerCase();
    for (final ext in const ['.jpg', '.jpeg', '.png', '.webp', '.gif']) {
      if (path.endsWith(ext)) return ext;
    }
    return '.img';
  }

  static void _rememberInMemory(String key, File file) {
    _memoryIndex.remove(key);
    if (_memoryIndex.length >= _maxMemoryEntries) {
      _memoryIndex.remove(_memoryIndex.keys.first);
    }
    _memoryIndex[key] = file;
  }

  static void _scheduleEvictionIfNeeded(Directory dir) {
    final now = DateTime.now();
    if (_lastEvictionAt != null &&
        now.difference(_lastEvictionAt!) < _evictCooldown) {
      return;
    }
    _lastEvictionAt = now;
    unawaited(_evictOverflow(dir));
  }

  static Future<void> _evictOverflow(Directory dir) async {
    try {
      final entries = <({File file, int size, DateTime modified})>[];
      int totalBytes = 0;
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        if (entity.path.endsWith('.tmp')) {
          await entity.delete().catchError((Object _) => entity);
          continue;
        }
        final stat = await entity.stat();
        totalBytes += stat.size;
        entries.add((file: entity, size: stat.size, modified: stat.modified));
      }
      if (entries.length <= _maxDiskFiles && totalBytes <= _maxDiskBytes) {
        return;
      }
      entries.sort((a, b) => a.modified.compareTo(b.modified));
      var count = entries.length;
      for (final item in entries) {
        if (count <= _maxDiskFiles && totalBytes <= _maxDiskBytes) break;
        await item.file.delete().catchError((Object _) => item.file);
        totalBytes -= item.size;
        count -= 1;
      }
    } catch (_) {
      // Best-effort cache maintenance.
    }
  }

  @visibleForTesting
  static void resetForTest() {
    _memoryIndex.clear();
    _inFlight.clear();
    _cacheDir = null;
    _disabled = false;
    _lastEvictionAt = null;
    debugOverrideDir = null;
    debugOverrideDio = null;
  }
}
