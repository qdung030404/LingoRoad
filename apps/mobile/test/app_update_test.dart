import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/profile/app_update.dart';

const _repo = 'qdung030404/LingoRoad';
final _sha = List.filled(64, 'a').join();

Map<String, Object> _asset(
  String abi, {
  String version = '1.10.0',
  String digest = '',
}) {
  final name = 'LingoRoad-v$version-$abi-release.apk';
  return {
    'name': name,
    'state': 'uploaded',
    'size': 3,
    'digest': digest.isEmpty ? 'sha256:$_sha' : digest,
    'browser_download_url':
        'https://github.com/$_repo/releases/download/v$version/$name',
  };
}

Map<String, dynamic> _release(List<Map<String, Object>> assets) => {
  'tag_name': 'v1.10.0',
  'draft': false,
  'prerelease': false,
  'assets': assets,
};

class _UpdateAdapter implements HttpClientAdapter {
  _UpdateAdapter({required this.downloadHost});

  final String downloadHost;
  final requestedHosts = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedHosts.add(options.uri.host);
    if (options.uri.host == 'api.github.com') {
      return ResponseBody.fromString(
        jsonEncode(_release([_asset('arm64-v8a')])),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.uri.host == 'github.com') {
      return ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['https://$downloadHost/update.apk'],
        },
      );
    }
    return ResponseBody.fromBytes([1, 2, 3], 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('compares versions numerically and prefers the matching ABI', () {
    final latest = _release([
      _asset('universal'),
      _asset('arm64-v8a'),
      _asset('x86_64'),
    ]);
    final release = AppUpdateService.selectRelease(
      latest,
      currentVersion: '1.9.8',
      supportedAbis: ['x86_64', 'arm64-v8a'],
    );
    expect(release?.version, '1.10.0');
    expect(release?.url.path, endsWith('-x86_64-release.apk'));
    expect(
      AppUpdateService.selectRelease(
        latest,
        currentVersion: '1.10.0',
        supportedAbis: ['x86_64'],
      ),
      isNull,
    );
    expect(
      AppUpdateService.selectRelease(
        latest,
        currentVersion: '1.11.0',
        supportedAbis: ['x86_64'],
      ),
      isNull,
    );
  });

  test(
    'uses universal only for supported devices and requires a SHA-256 digest',
    () {
      final latest = _release([_asset('arm64-v8a'), _asset('universal')]);
      expect(
        AppUpdateService.selectRelease(
          latest,
          currentVersion: '1.0.2',
          supportedAbis: ['armeabi-v7a'],
        )?.url.path,
        endsWith('-universal-release.apk'),
      );
      expect(
        () => AppUpdateService.selectRelease(
          _release([_asset('universal', digest: 'unverified')]),
          currentVersion: '1.0.2',
          supportedAbis: ['armeabi-v7a'],
        ),
        throwsFormatException,
      );
    },
  );

  group('downloads APK from GitHub', () {
    const channel = MethodChannel('lingoroad/app_update');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late Directory cache;

    setUp(() async {
      cache = await Directory.systemTemp.createTemp('lingoroad-update-test-');
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getInfo');
        return {
          'version': '1.0.2',
          'cacheDirectory': cache.path,
          'abis': ['arm64-v8a'],
        };
      });
    });

    tearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await cache.delete(recursive: true);
    });

    test(
      'follows the release asset redirect and reports download progress',
      () async {
        final dio = Dio()
          ..httpClientAdapter = _UpdateAdapter(
            downloadHost: 'release-assets.githubusercontent.com',
          );
        final service = AppUpdateService(dio: dio);
        addTearDown(service.dispose);
        final update = await service.check();
        final progress = <int>[];
        final file = await service.download(update.release!, progress.add);
        expect(await file.readAsBytes(), [1, 2, 3]);
        expect(progress, [100]);
        await service.discard(file);
        expect(await cache.list().isEmpty, isTrue);
      },
    );

    test(
      'rejects other download hosts and removes the temporary directory',
      () async {
        final adapter = _UpdateAdapter(downloadHost: 'example.com');
        final service = AppUpdateService(
          dio: Dio()..httpClientAdapter = adapter,
        );
        addTearDown(service.dispose);
        final update = await service.check();
        await expectLater(
          service.download(update.release!, (_) {}),
          throwsFormatException,
        );
        expect(adapter.requestedHosts, ['api.github.com', 'github.com']);
        expect(await cache.list().isEmpty, isTrue);
      },
    );
  });
}
