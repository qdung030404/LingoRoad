import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/dictionary/offline_dictionary_controller.dart';
import 'package:mobile/features/dictionary/offline_dictionary_engine.dart';
import 'package:mobile/features/dictionary/offline_dictionary_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeEngine implements OfflineDictionaryEngine {
  bool opened = false;
  String? openedPath;

  @override
  bool get isOpen => opened;

  @override
  Future<void> open(String dbPath) async {
    opened = true;
    openedPath = dbPath;
  }

  @override
  Future<void> close() async {
    opened = false;
  }

  @override
  Future<List<DictionarySearchHit>> search(
    String query, {
    DictionaryDirection direction = DictionaryDirection.auto,
    int limit = 20,
  }) async {
    if (query.trim().isEmpty) return const [];
    return [
      DictionarySearchHit(
        word: 'passport',
        phonetic: '/ˈpɑːspɔːt/',
        partOfSpeech: 'Danh từ',
        shortMeaning: 'Hộ chiếu.',
        matchDirection: direction == DictionaryDirection.viToEn
            ? DictionaryDirection.viToEn
            : DictionaryDirection.enToVi,
      ),
    ];
  }

  @override
  Future<DictionaryWordDetail?> lookupExact(String word) async {
    if (word.toLowerCase() != 'passport') return null;
    return const DictionaryWordDetail(
      word: 'passport',
      phonetic: '/ˈpɑːspɔːt/',
      partOfSpeech: 'Danh từ',
      senses: [
        DictionarySense(
          pos: 'Danh từ',
          definition: 'Hộ chiếu.',
          exampleEn: 'Show your passport.',
          exampleVi: 'Xuất trình hộ chiếu của bạn.',
        ),
      ],
      availablePos: ['Danh từ'],
      source: 'merged',
    );
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('lingoroad_dict_ctrl_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  final testManifest = DictionaryPackManifest(
    version: 'v1',
    schemaVersion: 1,
    filename: 'dictionary-en-vi-v1.db.gz',
    downloadUrl: '/media/dictionary/packs/dictionary-en-vi-v1.db.gz',
    compressedBytes: 1024,
    uncompressedBytes: 2048,
    sha256: 'a' * 64,
    wordCount: 126784,
    meaningCount: 218763,
    aliasCount: 14655,
    builtAt: '2026-12-07T12:00:00Z',
  );

  test('blocks enabling bubble before pack is installed, then enables after install', () async {
    final engine = _FakeEngine();
    final ctrl = OfflineDictionaryController(
      engine: engine,
      storageDirProvider: () async => tempDir,
      manifestFetcher: () async => testManifest,
      downloader: (url, savePath, {required cancelToken, required onProgress}) async {
        onProgress(512, 1024);
        await File(savePath).writeAsBytes([1, 2, 3, 4]);
        onProgress(1024, 1024);
      },
      extractor: ({required partPath, required expectedSha256, required tmpDbPath}) async {
        expect(expectedSha256, testManifest.sha256);
        await File(tmpDbPath).writeAsBytes([9, 8, 7, 6]);
        return 126784;
      },
    );
    addTearDown(ctrl.dispose);

    await ctrl.initialize();
    expect(ctrl.isInstalled, isFalse);
    expect(ctrl.bubbleEnabled, isFalse);
    expect(await ctrl.setBubbleEnabled(true), isFalse);
    expect(ctrl.bubbleEnabled, isFalse);

    final ok = await ctrl.downloadAndInstallPack();
    expect(ok, isTrue);
    expect(ctrl.state, DictionaryPackState.ready);
    expect(ctrl.isInstalled, isTrue);
    expect(ctrl.bubbleEnabled, isTrue);
    expect(engine.isOpen, isTrue);
    expect(ctrl.installedWordCount, 126784);

    // Tắt tạm thời không xóa gói
    expect(await ctrl.setBubbleEnabled(false), isTrue);
    expect(ctrl.bubbleEnabled, isFalse);
    expect(ctrl.isInstalled, isTrue);

    // Bật lại tức thì
    expect(await ctrl.setBubbleEnabled(true), isTrue);
    expect(ctrl.bubbleEnabled, isTrue);

    // Tra cứu và ghi lịch sử
    final detail = await ctrl.lookupWord('passport');
    expect(detail?.word, 'passport');
    expect(ctrl.recentWords, ['passport']);

    // Xóa gói giải phóng file & tắt nút nổi
    await ctrl.deletePack();
    expect(ctrl.isInstalled, isFalse);
    expect(ctrl.bubbleEnabled, isFalse);
    expect(engine.isOpen, isFalse);
    expect(await File(engine.openedPath!).exists(), isFalse);
  });

  test('cleans up temporary files when SHA-256 verification fails', () async {
    final engine = _FakeEngine();
    String? writtenPart;
    final ctrl = OfflineDictionaryController(
      engine: engine,
      storageDirProvider: () async => tempDir,
      manifestFetcher: () async => testManifest,
      downloader: (url, savePath, {required cancelToken, required onProgress}) async {
        writtenPart = savePath;
        await File(savePath).writeAsBytes([1, 2, 3]);
      },
      extractor: ({required partPath, required expectedSha256, required tmpDbPath}) async {
        throw const FormatException('SHA mismatch');
      },
    );
    addTearDown(ctrl.dispose);

    await ctrl.initialize();
    final ok = await ctrl.downloadAndInstallPack();
    expect(ok, isFalse);
    expect(ctrl.state, DictionaryPackState.error);
    expect(ctrl.bubbleEnabled, isFalse);
    expect(writtenPart, isNotNull);
    expect(await File(writtenPart!).exists(), isFalse);
  });

  test('handles download cancellation cleanly', () async {
    final engine = _FakeEngine();
    final ctrl = OfflineDictionaryController(
      engine: engine,
      storageDirProvider: () async => tempDir,
      manifestFetcher: () async => testManifest,
      downloader: (url, savePath, {required cancelToken, required onProgress}) async {
        throw DioException.requestCancelled(
          requestOptions: RequestOptions(path: url),
          reason: 'cancelled',
        );
      },
    );
    addTearDown(ctrl.dispose);

    await ctrl.initialize();
    final ok = await ctrl.downloadAndInstallPack();
    expect(ok, isFalse);
    expect(ctrl.state, DictionaryPackState.notInstalled);
    expect(ctrl.errorMessage, isNull);
  });
}
