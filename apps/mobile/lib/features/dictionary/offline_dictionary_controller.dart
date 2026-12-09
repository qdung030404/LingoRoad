import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import 'offline_dictionary_engine.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';

typedef DictionaryPackDownloader = Future<void> Function(
  String url,
  String savePath, {
  required CancelToken cancelToken,
  required void Function(int received, int total) onProgress,
});

typedef DictionaryPackExtractor = Future<int> Function({
  required String partPath,
  required String expectedSha256,
  required String tmpDbPath,
});

typedef DictionaryManifestFetcher = Future<DictionaryPackManifest> Function();

class OfflineDictionaryController extends ChangeNotifier {
  OfflineDictionaryController({
    this._apiClient,
    OfflineDictionaryEngine? engine,
    OfflineSentenceTranslator? sentenceTranslator,
    Future<SharedPreferences> Function()? preferencesLoader,
    Future<Directory> Function()? storageDirProvider,
    this._manifestFetcher,
    this._downloader,
    DictionaryPackExtractor? extractor,
  }) : _engine = engine ?? SqliteOfflineDictionaryEngine(),
       _sentenceTranslator = sentenceTranslator ?? MlKitSentenceTranslator(),
       _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance,
       _storageDirProvider =
           storageDirProvider ?? getApplicationSupportDirectory,
       _extractor = extractor ?? verifyAndExtractPackInIsolate;

  static const String _prefVersionKey = 'offline_dict.installed_version';
  static const String _prefFileKey = 'offline_dict.installed_file';
  static const String _prefBytesKey = 'offline_dict.installed_bytes';
  static const String _prefWordsKey = 'offline_dict.installed_words';
  static const String _prefEnabledKey = 'offline_dict.bubble_enabled';
  static const String _prefDockedRightKey = 'offline_dict.docked_right';
  static const String _prefEdgeParkedKey = 'offline_dict.edge_parked';
  static const String _prefYFractionKey = 'offline_dict.y_fraction';
  static const String _prefHistoryKey = 'offline_dict.recent_history';
  static const int _maxHistory = 30;

  final ApiClient? _apiClient;
  final OfflineDictionaryEngine _engine;
  final OfflineSentenceTranslator _sentenceTranslator;
  final Future<SharedPreferences> Function() _preferencesLoader;
  final Future<Directory> Function() _storageDirProvider;
  final DictionaryManifestFetcher? _manifestFetcher;
  final DictionaryPackDownloader? _downloader;
  final DictionaryPackExtractor _extractor;

  DictionaryPackState state = DictionaryPackState.notInstalled;
  double downloadProgress = 0.0;
  int downloadedBytes = 0;
  int totalBytes = 0;
  String? installedVersion;
  int installedBytes = 0;
  int installedWordCount = 0;
  DictionaryPackManifest? availableManifest;
  String? errorMessage;

  bool sentenceModelReady = false;
  bool sentenceModelDownloading = false;
  String? sentenceModelError;

  bool bubbleEnabled = false;
  bool isDockedRight = true;
  bool isEdgeParked = true;
  double yFraction = 0.68;
  List<String> recentWords = const <String>[];

  bool _initialized = false;
  bool _disposed = false;
  CancelToken? _activeCancelToken;
  String? _installedDbPath;

  bool get isInstalled =>
      installedVersion != null &&
      _installedDbPath != null &&
      state == DictionaryPackState.ready;

  bool get isBusy =>
      state == DictionaryPackState.checking ||
      state == DictionaryPackState.downloading ||
      state == DictionaryPackState.verifying ||
      state == DictionaryPackState.extracting;

  bool get hasUpdate =>
      availableManifest != null &&
      installedVersion != null &&
      availableManifest!.version != installedVersion;

  bool get active => !_disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<Directory> _packDirectory() async {
    final base = await _storageDirProvider();
    final dir = Directory('${base.path}${Platform.pathSeparator}dictionary');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    try {
      final prefs = await _preferencesLoader();
      if (_disposed) return;

      isDockedRight = prefs.getBool(_prefDockedRightKey) ?? true;
      isEdgeParked = prefs.getBool(_prefEdgeParkedKey) ?? true;
      yFraction = (prefs.getDouble(_prefYFractionKey) ?? 0.68).clamp(0.12, 0.96);

      final rawHistory = prefs.getString(_prefHistoryKey);
      if (rawHistory != null && rawHistory.isNotEmpty) {
        final decoded = jsonDecode(rawHistory);
        if (decoded is List) {
          recentWords = decoded
              .map((e) => e.toString().trim())
              .where((s) => s.isNotEmpty)
              .take(_maxHistory)
              .toList();
        }
      }

      final storedVer = prefs.getString(_prefVersionKey)?.trim();
      final storedFile = prefs.getString(_prefFileKey)?.trim();
      final storedBytes = prefs.getInt(_prefBytesKey) ?? 0;
      final storedWords = prefs.getInt(_prefWordsKey) ?? 0;
      final storedEnabled = prefs.getBool(_prefEnabledKey) ?? false;

      if (storedVer != null &&
          storedVer.isNotEmpty &&
          storedFile != null &&
          storedFile.isNotEmpty) {
        final dir = await _packDirectory();
        final dbFile = File('${dir.path}${Platform.pathSeparator}$storedFile');
        if (await dbFile.exists() && await dbFile.length() > 0) {
          await _engine.open(dbFile.path);
          if (_disposed) return;
          installedVersion = storedVer;
          _installedDbPath = dbFile.path;
          installedBytes = storedBytes > 0 ? storedBytes : await dbFile.length();
          installedWordCount = storedWords;
          state = DictionaryPackState.ready;
          bubbleEnabled = storedEnabled;
          notifyListeners();
          unawaited(_refreshSentenceModelState());
          return;
        }
        // Tệp bị xóa khỏi bộ nhớ ngoài ý muốn -> đặt lại trạng thái chưa cài
        await _clearInstalledPrefs(prefs);
      }
      state = DictionaryPackState.notInstalled;
      bubbleEnabled = false;
      notifyListeners();
    } catch (_) {
      if (!_disposed) {
        state = DictionaryPackState.notInstalled;
        bubbleEnabled = false;
        notifyListeners();
      }
    }
  }

  Future<DictionaryPackManifest> fetchManifest() async {
    if (_manifestFetcher != null) {
      final manifest = await _manifestFetcher();
      availableManifest = manifest;
      notifyListeners();
      return manifest;
    }
    final client = _apiClient;
    if (client == null) {
      throw ApiFailure(
        AppLocalizations.current.tr('dictionary.controller.cannotConnectServer'),
      );
    }
    final res = await client.request(
      'GET',
      '/vocabulary/dictionary-pack/manifest',
      auth: false,
    );
    final manifest = DictionaryPackManifest.fromJson(res);
    if (manifest.filename.isEmpty ||
        manifest.downloadUrl.isEmpty ||
        manifest.sha256.length != 64) {
      throw ApiFailure(
        AppLocalizations.current.tr('dictionary.controller.invalidManifest'),
      );
    }
    availableManifest = manifest;
    notifyListeners();
    return manifest;
  }

  Future<bool> downloadAndInstallPack({DictionaryPackManifest? manifest}) async {
    if (isBusy || _disposed) return false;
    final previousReady = installedVersion != null && _installedDbPath != null;

    state = DictionaryPackState.checking;
    errorMessage = null;
    downloadProgress = 0.0;
    downloadedBytes = 0;
    totalBytes = 0;
    notifyListeners();

    String? partPath;
    String? tmpDbPath;
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    try {
      final target = manifest ?? await fetchManifest();
      if (_disposed || cancelToken.isCancelled) return false;

      final dir = await _packDirectory();
      partPath = '${dir.path}${Platform.pathSeparator}pack_${target.version}.db.gz.part';
      tmpDbPath = '${dir.path}${Platform.pathSeparator}dictionary_${target.version}.db.tmp';
      final finalName = 'dictionary_${target.version}.db';
      final finalPath = '${dir.path}${Platform.pathSeparator}$finalName';

      await _deleteIfExists(partPath);
      await _deleteIfExists(tmpDbPath);

      state = DictionaryPackState.downloading;
      totalBytes = target.compressedBytes;
      notifyListeners();

      final resolvedUrl = _resolveDownloadUrl(target.downloadUrl);
      if (_downloader != null) {
        await _downloader(
          resolvedUrl,
          partPath,
          cancelToken: cancelToken,
          onProgress: _onDownloadProgress,
        );
      } else {
        final dio = _apiClient?.dio ?? Dio();
        await dio.download(
          resolvedUrl,
          partPath,
          cancelToken: cancelToken,
          options: Options(
            receiveTimeout: const Duration(minutes: 5),
            sendTimeout: const Duration(seconds: 30),
          ),
          onReceiveProgress: _onDownloadProgress,
        );
      }
      if (_disposed || cancelToken.isCancelled) return false;

      state = DictionaryPackState.verifying;
      downloadProgress = 1.0;
      notifyListeners();

      state = DictionaryPackState.extracting;
      notifyListeners();

      final wordCount = await _extractor(
        partPath: partPath,
        expectedSha256: target.sha256,
        tmpDbPath: tmpDbPath,
      );
      if (_disposed) return false;

      final oldPath = _installedDbPath;
      await _engine.close();

      final tmpFile = File(tmpDbPath);
      final finalFile = File(finalPath);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await tmpFile.rename(finalPath);
      await _deleteIfExists(partPath);
      if (oldPath != null && oldPath != finalPath) {
        await _deleteIfExists(oldPath);
      }

      await _engine.open(finalPath);
      if (_disposed) return false;

      final diskBytes = await File(finalPath).length();
      installedVersion = target.version;
      _installedDbPath = finalPath;
      installedBytes = diskBytes;
      installedWordCount = wordCount > 0 ? wordCount : target.wordCount;
      state = DictionaryPackState.ready;
      bubbleEnabled = true;
      errorMessage = null;

      final prefs = await _preferencesLoader();
      await prefs.setString(_prefVersionKey, target.version);
      await prefs.setString(_prefFileKey, finalName);
      await prefs.setInt(_prefBytesKey, installedBytes);
      await prefs.setInt(_prefWordsKey, installedWordCount);
      await prefs.setBool(_prefEnabledKey, true);

      notifyListeners();
      unawaited(ensureSentenceModelReady());
      return true;
    } on DioException catch (e) {
      await _deleteIfExists(partPath);
      await _deleteIfExists(tmpDbPath);
      if (CancelToken.isCancel(e)) {
        state = previousReady
            ? DictionaryPackState.ready
            : DictionaryPackState.notInstalled;
        errorMessage = null;
      } else {
        state = DictionaryPackState.error;
        errorMessage = AppLocalizations.current.tr(
          'dictionary.controller.downloadFailed',
        );
      }
      notifyListeners();
      return false;
    } catch (e) {
      await _deleteIfExists(partPath);
      await _deleteIfExists(tmpDbPath);
      if (cancelToken.isCancelled) {
        state = previousReady
            ? DictionaryPackState.ready
            : DictionaryPackState.notInstalled;
        errorMessage = null;
      } else {
        state = DictionaryPackState.error;
        errorMessage = e is ApiFailure
            ? e.message
            : AppLocalizations.current.tr('dictionary.controller.installFailed');
      }
      notifyListeners();
      return false;
    } finally {
      if (identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
      }
    }
  }

  void cancelDownload() {
    _activeCancelToken?.cancel('user_cancelled');
  }

  /// Trả về `false` nếu gói chưa tải (gọi hộp thoại tải gói trước khi kích hoạt).
  Future<bool> setBubbleEnabled(bool enabled) async {
    if (_disposed) return false;
    if (enabled && !isInstalled) {
      return false;
    }
    if (bubbleEnabled == enabled) return true;
    bubbleEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_prefEnabledKey, enabled);
    } catch (_) {}
    return true;
  }

  Future<void> updateBubblePosition({
    required bool dockedRight,
    required double yFraction,
    required bool edgeParked,
  }) async {
    if (_disposed) return;
    final clampedY = yFraction.clamp(0.12, 0.96).toDouble();
    final changed =
        isDockedRight != dockedRight ||
        isEdgeParked != edgeParked ||
        (this.yFraction - clampedY).abs() > 0.001;
    if (!changed) return;
    isDockedRight = dockedRight;
    isEdgeParked = edgeParked;
    this.yFraction = clampedY;
    notifyListeners();
    try {
      final prefs = await _preferencesLoader();
      await prefs.setBool(_prefDockedRightKey, dockedRight);
      await prefs.setBool(_prefEdgeParkedKey, edgeParked);
      await prefs.setDouble(_prefYFractionKey, clampedY);
    } catch (_) {}
  }

  Future<void> deletePack() async {
    if (isBusy || _disposed) return;
    await _engine.close();
    final path = _installedDbPath;
    _installedDbPath = null;
    installedVersion = null;
    installedBytes = 0;
    installedWordCount = 0;
    bubbleEnabled = false;
    state = DictionaryPackState.notInstalled;
    errorMessage = null;
    sentenceModelReady = false;
    sentenceModelDownloading = false;
    sentenceModelError = null;
    await _deleteIfExists(path);
    try {
      await _sentenceTranslator.deleteModels();
    } catch (_) {}
    try {
      final prefs = await _preferencesLoader();
      await _clearInstalledPrefs(prefs);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _refreshSentenceModelState() async {
    try {
      final ready = await _sentenceTranslator.isReady();
      if (_disposed) return;
      if (sentenceModelReady != ready) {
        sentenceModelReady = ready;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> ensureSentenceModelReady() async {
    if (_disposed) return false;
    if (sentenceModelReady) return true;
    if (sentenceModelDownloading) return false;
    sentenceModelDownloading = true;
    sentenceModelError = null;
    notifyListeners();
    try {
      final ok = await _sentenceTranslator.ensureModelsDownloaded(
        requireWifi: false,
      );
      if (_disposed) return false;
      sentenceModelReady = ok;
      if (!ok) {
        sentenceModelError = AppLocalizations.current.tr(
          'dictionary.controller.sentenceModelDownloadFailed',
        );
      }
      return ok;
    } catch (_) {
      if (!_disposed) {
        sentenceModelError = AppLocalizations.current.tr(
          'dictionary.controller.sentenceModelUnsupported',
        );
      }
      return false;
    } finally {
      if (!_disposed) {
        sentenceModelDownloading = false;
        notifyListeners();
      }
    }
  }

  Future<SentenceTranslationResult> translateSentence(
    String text, {
    DictionaryDirection direction = DictionaryDirection.auto,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return SentenceTranslationResult(
        sourceText: '',
        translatedText: '',
        resolvedDirection: detectSentenceDirection(
          trimmed,
          requested: direction,
        ),
      );
    }
    if (!sentenceModelReady) {
      final ok = await ensureSentenceModelReady();
      if (!ok) {
        throw ApiFailure(
          sentenceModelError ??
              AppLocalizations.current.tr(
                'dictionary.controller.sentenceModelRequired',
              ),
        );
      }
    }
    return _sentenceTranslator.translate(trimmed, direction: direction);
  }

  Future<List<DictionarySearchHit>> search(
    String query, {
    DictionaryDirection direction = DictionaryDirection.auto,
    int limit = 20,
  }) async {
    if (!isInstalled || !_engine.isOpen) return const [];
    return _engine.search(query, direction: direction, limit: limit);
  }

  Future<DictionaryWordDetail?> lookupWord(
    String word, {
    bool recordHistory = true,
  }) async {
    if (!isInstalled || !_engine.isOpen) return null;
    final detail = await _engine.lookupExact(word);
    if (detail != null && recordHistory) {
      await _recordHistory(detail.word);
    }
    return detail;
  }

  Future<void> removeHistoryItem(String word) async {
    final target = word.trim().toLowerCase();
    final next = recentWords
        .where((w) => w.toLowerCase() != target)
        .toList();
    if (next.length == recentWords.length) return;
    recentWords = next;
    notifyListeners();
    await _persistHistory();
  }

  Future<void> clearHistory() async {
    if (recentWords.isEmpty) return;
    recentWords = const <String>[];
    notifyListeners();
    await _persistHistory();
  }

  Future<void> _recordHistory(String word) async {
    final clean = word.trim();
    if (clean.isEmpty) return;
    final next = <String>[
      clean,
      ...recentWords.where((w) => w.toLowerCase() != clean.toLowerCase()),
    ].take(_maxHistory).toList();
    recentWords = next;
    notifyListeners();
    await _persistHistory();
  }

  Future<void> _persistHistory() async {
    try {
      final prefs = await _preferencesLoader();
      await prefs.setString(_prefHistoryKey, jsonEncode(recentWords));
    } catch (_) {}
  }

  void _onDownloadProgress(int received, int total) {
    if (_disposed) return;
    downloadedBytes = received;
    if (total > 0) {
      totalBytes = total;
      downloadProgress = (received / total).clamp(0.0, 1.0);
    } else if (totalBytes > 0) {
      downloadProgress = (received / totalBytes).clamp(0.0, 1.0);
    }
    notifyListeners();
  }

  String _resolveDownloadUrl(String downloadUrl) {
    if (downloadUrl.startsWith('http://') || downloadUrl.startsWith('https://')) {
      return downloadUrl;
    }
    final client = _apiClient;
    if (client != null) {
      return client.config.resolve(downloadUrl).toString();
    }
    return downloadUrl;
  }

  Future<void> _clearInstalledPrefs(SharedPreferences prefs) async {
    await prefs.remove(_prefVersionKey);
    await prefs.remove(_prefFileKey);
    await prefs.remove(_prefBytesKey);
    await prefs.remove(_prefWordsKey);
    await prefs.setBool(_prefEnabledKey, false);
  }

  Future<void> _deleteIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _activeCancelToken?.cancel('disposed');
    unawaited(_engine.close());
    unawaited(_sentenceTranslator.dispose());
    super.dispose();
  }
}
