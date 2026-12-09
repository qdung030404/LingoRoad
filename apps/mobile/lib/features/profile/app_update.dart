import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';

typedef UpdateCheck = ({String currentVersion, AppUpdateRelease? release});

class AppUpdateRelease {
  const AppUpdateRelease({
    required this.version,
    required this.url,
    required this.size,
    required this.sha256,
    this.releaseNotes,
  });

  final String version;
  final Uri url;
  final int size;
  final String sha256;
  final String? releaseNotes;

  String get downloadSize => '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class AppUpdateService {
  AppUpdateService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 30),
              followRedirects: false,
            ),
          );

  static const _platform = MethodChannel('lingoroad/app_update');
  static const _repository = 'qdung030404/LingoRoad';
  static const _maxApkBytes = 256 * 1024 * 1024;
  static final _versionPattern = RegExp(r'^\d{1,6}\.\d{1,6}\.\d{1,6}$');
  static final _shaPattern = RegExp(r'^sha256:([0-9a-f]{64})$');
  static const _downloadHosts = {
    'github.com',
    'release-assets.githubusercontent.com',
    'objects.githubusercontent.com',
  };

  final Dio _dio;
  final _cancel = CancelToken();
  String? _cacheDirectory;

  Future<UpdateCheck> check() async {
    final info = await _platform.invokeMapMethod<String, Object?>('getInfo');
    final version = info?['version'];
    final cacheDirectory = info?['cacheDirectory'];
    final abis = info?['abis'];
    if (version is! String || cacheDirectory is! String || abis is! List) {
      throw FormatException(
        AppLocalizations.current.tr('profile.update.errorReadDevice'),
      );
    }
    _cacheDirectory = cacheDirectory;
    final response = await _dio.get<Map<String, dynamic>>(
      'https://api.github.com/repos/$_repository/releases/latest',
      cancelToken: _cancel,
      options: Options(headers: {'Accept': 'application/vnd.github+json'}),
    );
    final release = selectRelease(
      response.data ?? const {},
      currentVersion: version,
      supportedAbis: abis.whereType<String>(),
    );
    return (currentVersion: version, release: release);
  }

  static List<int> _versionParts(String version) {
    if (!_versionPattern.hasMatch(version)) {
      throw FormatException(
        AppLocalizations.current.tr('profile.update.errorInvalidVersion'),
      );
    }
    return version.split('.').map(int.parse).toList();
  }

  static AppUpdateRelease? selectRelease(
    Map<String, dynamic> json, {
    required String currentVersion,
    required Iterable<String> supportedAbis,
  }) {
    final tag = json['tag_name'];
    if (json['draft'] != false ||
        json['prerelease'] != false ||
        tag is! String ||
        !tag.startsWith('v')) {
      throw FormatException(
        AppLocalizations.current.tr('profile.update.errorInvalidRelease'),
      );
    }
    final version = tag.substring(1);
    final available = _versionParts(version);
    final installed = _versionParts(currentVersion);
    var comparison = 0;
    for (var i = 0; i < available.length; i++) {
      comparison = available[i].compareTo(installed[i]);
      if (comparison != 0) break;
    }
    if (comparison <= 0) return null;

    final assets = (json['assets'] as List? ?? const []).whereType<Map>();
    const knownAbis = {'arm64-v8a', 'armeabi-v7a', 'x86_64'};
    final compatible = supportedAbis.where(knownAbis.contains).toList();
    for (final abi in [...compatible, if (compatible.isNotEmpty) 'universal']) {
      final filename = 'LingoRoad-$tag-$abi-release.apk';
      final url = Uri.https(
        'github.com',
        '/$_repository/releases/download/$tag/$filename',
      );
      for (final asset in assets) {
        if (asset['name'] != filename ||
            asset['state'] != 'uploaded' ||
            asset['browser_download_url'] != url.toString()) {
          continue;
        }
        final size = asset['size'];
        final digest = _shaPattern.firstMatch(
          asset['digest']?.toString() ?? '',
        );
        if (digest != null && size is int && size > 0 && size <= _maxApkBytes) {
          return AppUpdateRelease(
            version: version,
            url: url,
            size: size,
            sha256: digest.group(1)!,
            releaseNotes: _extractReleaseNotes(json['body']),
          );
        }
      }
    }
    throw FormatException(
      AppLocalizations.current.tr('profile.update.errorNoCompatibleApk'),
    );
  }

  static String? _extractReleaseNotes(Object? raw) {
    if (raw is! String) return null;
    final lines = raw
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^#{1,6}\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;
    final joined = lines.take(4).join('\n');
    if (joined.length <= 240) {
      return lines.length > 4 ? '$joined\n…' : joined;
    }
    return '${joined.substring(0, 239).trimRight()}…';
  }

  Future<String> _resolveCacheDirectory() async {
    final cached = _cacheDirectory;
    if (cached != null && cached.isNotEmpty) return cached;
    final info = await _platform.invokeMapMethod<String, Object?>('getInfo');
    final cacheDirectory = info?['cacheDirectory'];
    if (cacheDirectory is! String || cacheDirectory.isEmpty) {
      throw FormatException(
        AppLocalizations.current.tr('profile.update.errorReadDevice'),
      );
    }
    _cacheDirectory = cacheDirectory;
    return cacheDirectory;
  }

  Future<ResponseBody> _openDownload(Uri url) async {
    const redirects = {301, 302, 303, 307, 308};
    for (var step = 0; step < 5; step++) {
      if (url.scheme != 'https' ||
          url.userInfo.isNotEmpty ||
          url.port != 443 ||
          !_downloadHosts.contains(url.host)) {
        break;
      }
      final response = await _dio.getUri<ResponseBody>(
        url,
        cancelToken: _cancel,
        options: Options(
          responseType: ResponseType.stream,
          validateStatus: (status) =>
              status == 200 || redirects.contains(status),
        ),
      );
      if (response.statusCode == 200 && response.data != null) {
        return response.data!;
      }
      await response.data?.stream.listen(null).cancel();
      final location = response.headers.value('location');
      if (location == null) break;
      url = url.resolve(location);
    }
    throw FormatException(
      AppLocalizations.current.tr('profile.update.errorInvalidDownloadUrl'),
    );
  }

  Future<File> download(
    AppUpdateRelease release,
    void Function(int) progress,
  ) async {
    final root = Directory(await _resolveCacheDirectory());
    await root.create(recursive: true);
    final directory = await root.createTemp('release-');
    final file = File('${directory.path}/update.apk');
    try {
      final response = await _openDownload(release.url);
      final sink = file.openWrite();
      var written = 0;
      var percent = 0;
      try {
        await sink.addStream(
          response.stream.map((chunk) {
            written += chunk.length;
            if (written > release.size) {
              throw FormatException(
                AppLocalizations.current.tr('profile.update.errorSizeMismatch'),
              );
            }
            final next = written * 100 ~/ release.size;
            if (next != percent) {
              percent = next;
              progress(percent);
            }
            return chunk;
          }),
        );
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (written != release.size) {
        throw FormatException(
          AppLocalizations.current.tr('profile.update.errorSizeMismatch'),
        );
      }
      return file;
    } catch (_) {
      await discard(file);
      rethrow;
    }
  }

  Future<bool> install(File apk, AppUpdateRelease release) async =>
      await _platform.invokeMethod<bool>('install', {
        'path': apk.path,
        'version': release.version,
        'sha256': release.sha256,
      }) ??
      false;

  Future<bool> showSystemNotification(AppUpdateRelease release) async {
    try {
      return await _platform.invokeMethod<bool>('showUpdateNotification', {
            'version': release.version,
            'downloadSize': release.downloadSize,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> cancelSystemNotification() async {
    try {
      await _platform.invokeMethod<void>('cancelUpdateNotification');
    } on MissingPluginException {
      // Native channel is unavailable in widget tests or non-Android platforms.
    } on PlatformException {
      // Ignore best-effort notification dismissal errors.
    }
  }

  Future<void> discard(File apk) async {
    try {
      await apk.parent.delete(recursive: true);
    } on FileSystemException {
      // The operating system can also clear the app's cache.
    }
  }

  void dispose() {
    _cancel.cancel();
    _dio.close(force: true);
  }
}
