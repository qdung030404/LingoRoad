import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/vocabulary/vocabulary_tts_helper.dart';

class _ControllableFakeAudioPlayer extends Fake implements AudioPlayer {
  int setReleaseModeCalls = 0;
  ReleaseMode? lastReleaseMode;
  int setAudioContextCalls = 0;
  AudioContext? lastAudioContext;
  int playCalls = 0;
  Source? lastSource;
  int stopCalls = 0;
  int disposeCalls = 0;
  bool autoCompleteOnPlay = true;
  Object? playError;

  final StreamController<void> _completeController =
      StreamController<void>.broadcast();
  final StreamController<PlayerState> _stateController =
      StreamController<PlayerState>.broadcast();

  @override
  Stream<void> get onPlayerComplete => _completeController.stream;

  @override
  Stream<PlayerState> get onPlayerStateChanged => _stateController.stream;

  void emitComplete() {
    if (!_completeController.isClosed) {
      _completeController.add(null);
    }
  }

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {
    setReleaseModeCalls++;
    lastReleaseMode = releaseMode;
  }

  @override
  Future<void> setAudioContext(AudioContext ctx) async {
    setAudioContextCalls++;
    lastAudioContext = ctx;
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    playCalls++;
    lastSource = source;
    final err = playError;
    if (err != null) {
      throw err;
    }
    _stateController.add(PlayerState.playing);
    if (autoCompleteOnPlay) {
      scheduleMicrotask(emitComplete);
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    if (!_stateController.isClosed) {
      _stateController.add(PlayerState.stopped);
    }
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await _completeController.close();
    await _stateController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioGlobalChannel = MethodChannel('xyz.luan/audioplayers.global');
  const audioGlobalEventsChannel = EventChannel(
    'xyz.luan/audioplayers.global/events',
  );
  const audioChannel = MethodChannel('xyz.luan/audioplayers');
  const ttsChannel = MethodChannel('flutter_tts');

  final sampleMp3Bytes = Uint8List.fromList(const <int>[
    0x49,
    0x44,
    0x33,
    0x04,
    0x00,
    0x00,
    0xFF,
    0xFB,
    0x90,
    0x64,
  ]);

  late List<MethodCall> audioCalls;
  late List<MethodCall> ttsCalls;
  late bool autoCompleteRealAudioPlayer;
  final registeredEventChannels = <EventChannel>[];
  final playerEventSinks = <String, MockStreamHandlerEventSink>{};
  Directory? tempRoot;

  setUpAll(() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioGlobalChannel, (_) async => null);
    messenger.setMockStreamHandler(
      audioGlobalEventsChannel,
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    await AudioPlayer.global.ensureInitialized();
  });

  setUp(() async {
    VocabularyTtsHelper.clearMemoryCache();
    audioCalls = <MethodCall>[];
    ttsCalls = <MethodCall>[];
    autoCompleteRealAudioPlayer = true;
    tempRoot = await Directory.systemTemp.createTemp('lingoroad_vocab_tts_');

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioGlobalChannel, (_) async => null);
    messenger.setMockStreamHandler(
      audioGlobalEventsChannel,
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    messenger.setMockMethodCallHandler(audioChannel, (call) async {
      audioCalls.add(call);
      if (call.method == 'create') {
        final id = (call.arguments as Map)['playerId'] as String;
        final events = EventChannel('xyz.luan/audioplayers/events/$id');
        registeredEventChannels.add(events);
        messenger.setMockStreamHandler(
          events,
          MockStreamHandler.inline(
            onListen: (_, sink) {
              playerEventSinks[id] = sink;
            },
            onCancel: (_) {
              playerEventSinks.remove(id);
            },
          ),
        );
      } else if (call.method == 'setSourceBytes' ||
          call.method == 'setSourceUrl') {
        final id = (call.arguments as Map)['playerId'] as String;
        scheduleMicrotask(() {
          playerEventSinks[id]?.success(const <String, Object>{
            'event': 'audio.onPrepared',
            'value': true,
          });
        });
      } else if (call.method == 'resume') {
        if (autoCompleteRealAudioPlayer) {
          final id = (call.arguments as Map)['playerId'] as String;
          scheduleMicrotask(() {
            playerEventSinks[id]?.success(const <String, Object>{
              'event': 'audio.onComplete',
            });
          });
        }
      }
      return null;
    });

    messenger.setMockMethodCallHandler(ttsChannel, (call) async {
      ttsCalls.add(call);
      return 1;
    });
  });

  tearDown(() async {
    VocabularyTtsHelper.clearMemoryCache();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioGlobalChannel, null);
    messenger.setMockStreamHandler(audioGlobalEventsChannel, null);
    messenger.setMockMethodCallHandler(audioChannel, null);
    messenger.setMockMethodCallHandler(ttsChannel, null);
    for (final channel in registeredEventChannels) {
      messenger.setMockStreamHandler(channel, null);
    }
    registeredEventChannels.clear();
    playerEventSinks.clear();

    final dir = tempRoot;
    tempRoot = null;
    if (dir != null && await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
  });

  group('Test 1: Device FlutterTts primary path (0 network, 0 Azure quota)', () {
    test(
      'locks setPitch(1.0) and setSpeechRate(0.44 single word / 0.48 multi-word), avoids redundant rate setup, and calls fetchNeuralAudio 0 times',
      () async {
        var fetchCalls = 0;
        final helper = VocabularyTtsHelper.withNeural(
          cacheDirectoryProvider: () async => tempRoot,
          fetchNeuralAudio: (_) async {
            fetchCalls++;
            return sampleMp3Bytes;
          },
        );
        addTearDown(helper.dispose);

        // 1) Single word -> rate 0.44, pitch 1.0, 0 neural calls
        expect(await helper.speak('  yourself  '), isTrue);
        expect(fetchCalls, 0);
        expect(audioCalls, isEmpty);
        expect(
          ttsCalls
              .where((c) => c.method == 'setLanguage')
              .map((c) => c.arguments),
          ['en-US'],
        );
        expect(
          ttsCalls
              .where((c) => c.method == 'setSpeechRate')
              .map((c) => c.arguments),
          [0.44],
        );
        expect(
          ttsCalls.where((c) => c.method == 'setPitch').map((c) => c.arguments),
          [1.0],
        );
        expect(
          ttsCalls
              .where((c) => c.method == 'awaitSpeakCompletion')
              .map((c) => c.arguments),
          [true],
        );
        expect(
          ttsCalls.where((c) => c.method == 'speak').map((c) => c.arguments),
          ['yourself'],
        );

        // 2) Consecutive single word -> does NOT re-call setSpeechRate or setLanguage
        expect(await helper.speak('resilient'), isTrue);
        expect(fetchCalls, 0);
        expect(
          ttsCalls.where((c) => c.method == 'setLanguage').length,
          1,
        );
        expect(
          ttsCalls.where((c) => c.method == 'setSpeechRate').length,
          1,
        );

        // 3) Multi-word phrase -> updates setSpeechRate to 0.48 without re-configuring setLanguage/setPitch
        expect(await helper.speak('introduce yourself'), isTrue);
        expect(fetchCalls, 0);
        expect(
          ttsCalls.where((c) => c.method == 'setLanguage').length,
          1,
        );
        expect(
          ttsCalls.where((c) => c.method == 'setPitch').length,
          1,
        );
        expect(
          ttsCalls
              .where((c) => c.method == 'setSpeechRate')
              .map((c) => c.arguments),
          [0.44, 0.48],
        );

        // 4) Single word again -> switches rate back to 0.44, still 0 neural calls
        expect(await helper.speak('comfortable'), isTrue);
        expect(fetchCalls, 0);
        expect(
          ttsCalls
              .where((c) => c.method == 'setSpeechRate')
              .map((c) => c.arguments),
          [0.44, 0.48, 0.44],
        );
        expect(
          ttsCalls.where((c) => c.method == 'speak').map((c) => c.arguments),
          ['yourself', 'resilient', 'introduce yourself', 'comfortable'],
        );
      },
    );
  });

  group('Test 2: Automatic Azure Neural TTS fallback & L1 RAM / L2 Disk cache', () {
    test(
      'when setLanguage returns 0 (MuMu Player), skips FlutterTts speak, fetches neural MP3 once, configures speech AudioContext & ReleaseMode.stop, and awaits onPlayerComplete',
      () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(ttsChannel, (call) async {
          ttsCalls.add(call);
          if (call.method == 'setLanguage') return 0;
          return 1;
        });

        autoCompleteRealAudioPlayer = false;
        final fetchedTexts = <String>[];
        final helper = VocabularyTtsHelper.withNeural(
          fetchNeuralAudio: (text) async {
            fetchedTexts.add(text);
            return sampleMp3Bytes;
          },
        );
        addTearDown(helper.dispose);

        var finished = false;
        final future = helper.speak('  yourself  ').then((ok) {
          finished = true;
          return ok;
        });

        // Allow async FlutterTts check + AudioPlayer setup + play(BytesSource) to reach native resume().
        for (var i = 0; i < 15 && playerEventSinks.isEmpty; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        for (
          var i = 0;
          i < 15 && !audioCalls.any((c) => c.method == 'resume');
          i++
        ) {
          await Future<void>.delayed(Duration.zero);
        }

        // Must have failed fast after setLanguage without calling setSpeechRate/setPitch/speak!
        expect(ttsCalls.map((c) => c.method).toList(), ['setLanguage']);
        expect(fetchedTexts, ['yourself']);
        expect(audioCalls.any((c) => c.method == 'resume'), isTrue);
        // Must still be awaiting onPlayerComplete before resolving true.
        expect(finished, isFalse);

        for (final sink in playerEventSinks.values.toList()) {
          sink.success(const <String, Object>{'event': 'audio.onComplete'});
        }

        expect(await future, isTrue);
        expect(finished, isTrue);

        final releaseCall = audioCalls.firstWhere(
          (c) => c.method == 'setReleaseMode',
        );
        expect(
          (releaseCall.arguments as Map)['releaseMode'],
          ReleaseMode.stop.toString(),
        );

        final ctxCall = audioCalls.firstWhere(
          (c) => c.method == 'setAudioContext',
        );
        final ctxArgs = Map<String, dynamic>.from(ctxCall.arguments as Map);
        expect(ctxArgs['audioMode'], AndroidAudioMode.normal.value);
        expect(ctxArgs['usageType'], AndroidUsageType.media.value);
        expect(ctxArgs['contentType'], AndroidContentType.speech.value);

        final bytesCall = audioCalls.firstWhere(
          (c) => c.method == 'setSourceBytes',
        );
        final bytesArgs = Map<String, dynamic>.from(bytesCall.arguments as Map);
        expect(bytesArgs['bytes'], sampleMp3Bytes);
        expect(bytesArgs['mimeType'], 'audio/mpeg');
      },
    );

    test(
      'when setLanguage throws PlatformException, deduplicates inflight fetches, hits L1 RAM cache, and persists to L2 disk cache so second offline instance plays without network',
      () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(ttsChannel, (call) async {
          ttsCalls.add(call);
          if (call.method == 'setLanguage') {
            throw PlatformException(
              code: 'NO_TTS_ENGINE',
              message: 'No TTS engine installed on emulator',
            );
          }
          return 1;
        });

        final cacheRoot = tempRoot!;
        var networkCalls = 0;
        final fetchGate = Completer<Uint8List?>();

        final player1 = _ControllableFakeAudioPlayer();
        final player2 = _ControllableFakeAudioPlayer();

        final helperA = VocabularyTtsHelper.withNeural(
          cacheDirectoryProvider: () async => cacheRoot,
          playerFactory: () => player1,
          fetchNeuralAudio: (text) {
            networkCalls++;
            return fetchGate.future;
          },
        );
        final helperB = VocabularyTtsHelper.withNeural(
          cacheDirectoryProvider: () async => cacheRoot,
          playerFactory: () => player2,
          fetchNeuralAudio: (text) {
            networkCalls++;
            return fetchGate.future;
          },
        );
        addTearDown(helperA.dispose);
        addTearDown(helperB.dispose);

        // Two concurrent taps with different casing/whitespace share one fetch.
        final concurrent = Future.wait<bool>([
          helperA.speak('  Yourself '),
          helperB.speak('YOURSELF'),
        ]);
        for (var i = 0; i < 10 && networkCalls == 0; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        fetchGate.complete(sampleMp3Bytes);

        expect(await concurrent, [true, true]);
        expect(networkCalls, 1);
        expect(ttsCalls.every((c) => c.method == 'setLanguage'), isTrue);

        // Second tap on helperA hits L1 RAM cache directly without calling network.
        expect(await helperA.speak('yourself'), isTrue);
        expect(networkCalls, 1);
        expect(player1.playCalls, 2);

        // Simulate cold app restart (clear L1 RAM cache) + completely offline device!
        await VocabularyTtsHelper.flushPendingDiskWrites();
        VocabularyTtsHelper.clearMemoryCache();

        final cacheSubdir = Directory(
          '${cacheRoot.path}${Platform.pathSeparator}lingoroad-tts-cache',
        );
        expect(await cacheSubdir.exists(), isTrue);
        final cachedFiles = (await cacheSubdir.list().toList())
            .whereType<File>()
            .where((f) => f.path.endsWith('.mp3'))
            .toList();
        expect(cachedFiles.length, 1);
        expect(await cachedFiles.single.readAsBytes(), sampleMp3Bytes);

        var offlineFetchAttempts = 0;
        final offlinePlayer = _ControllableFakeAudioPlayer();
        final offlineHelper = VocabularyTtsHelper.withNeural(
          cacheDirectoryProvider: () async => cacheRoot,
          playerFactory: () => offlinePlayer,
          fetchNeuralAudio: (_) async {
            offlineFetchAttempts++;
            throw const SocketException('No internet connection');
          },
        );
        addTearDown(offlineHelper.dispose);

        // Hits L2 persistent disk cache -> plays neural MP3 offline when fetchNeuralAudio throws!
        expect(await offlineHelper.speak('yourself'), isTrue);
        expect(offlineFetchAttempts, 0);
        expect(offlinePlayer.playCalls, 1);
        expect(offlinePlayer.lastSource, isA<BytesSource>());
        expect(
          (offlinePlayer.lastSource! as BytesSource).bytes,
          sampleMp3Bytes,
        );

        // Verify L2 disk hit also promoted 'yourself' back into L1 RAM cache:
        await cachedFiles.single.delete();
        expect(await offlineHelper.speak('yourself'), isTrue);
        expect(offlineFetchAttempts, 0);
        expect(offlinePlayer.playCalls, 2);
      },
    );

    test(
      'also falls back to neural AudioPlayer when FlutterTts speak returns 0 or times out',
      () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        var shouldHangSpeak = false;
        final neverCompletes = Completer<int>();
        messenger.setMockMethodCallHandler(ttsChannel, (call) async {
          ttsCalls.add(call);
          if (call.method == 'speak') {
            return shouldHangSpeak ? neverCompletes.future : 0;
          }
          return 1;
        });

        var fetchCalls = 0;
        final fakePlayer = _ControllableFakeAudioPlayer();
        final helper = VocabularyTtsHelper.withNeural(
          speakTimeout: const Duration(milliseconds: 40),
          setupTimeout: const Duration(milliseconds: 40),
          playerFactory: () => fakePlayer,
          fetchNeuralAudio: (_) async {
            fetchCalls++;
            return sampleMp3Bytes;
          },
        );
        addTearDown(() {
          if (!neverCompletes.isCompleted) {
            neverCompletes.complete(0);
          }
          helper.dispose();
        });

        // 1) tts.speak returns 0 -> falls back to neural MP3
        expect(await helper.speak('airport'), isTrue);
        expect(fetchCalls, 1);
        expect(fakePlayer.playCalls, 1);

        // 2) tts.speak times out -> issues tts.stop() and falls back to neural MP3
        shouldHangSpeak = true;
        expect(await helper.speak('passport'), isTrue);
        expect(fetchCalls, 2);
        expect(fakePlayer.playCalls, 2);
      },
    );

    test(
      'caps L1 RAM cache at 64 LRU entries and evicts corrupt cached bytes so next tap recovers',
      () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(ttsChannel, (call) async {
          if (call.method == 'setLanguage') return 0;
          return 1;
        });

        final cacheRoot = tempRoot!;
        final fetched = <String>[];
        final player = _ControllableFakeAudioPlayer();
        final helper = VocabularyTtsHelper.withNeural(
          playerFactory: () => player,
          fetchNeuralAudio: (text) async {
            fetched.add(text);
            return sampleMp3Bytes;
          },
        );
        addTearDown(helper.dispose);

        for (var i = 1; i <= 64; i++) {
          expect(await helper.speak('word-$i'), isTrue);
        }
        expect(fetched.length, 64);

        // Touch word-1 so word-2 becomes least-recently-used.
        expect(await helper.speak('word-1'), isTrue);
        expect(fetched.length, 64);

        // Insert 65th distinct entry -> evicts word-2, retains word-1.
        expect(await helper.speak('word-65'), isTrue);
        expect(fetched.length, 65);
        expect(await helper.speak('word-1'), isTrue);
        expect(fetched.length, 65);
        expect(await helper.speak('word-2'), isTrue);
        expect(fetched.length, 66);

        // Corrupt cache eviction test with L2 disk cache enabled:
        VocabularyTtsHelper.clearMemoryCache();
        var diskFetchCount = 0;
        final diskPlayer = _ControllableFakeAudioPlayer();
        final diskHelper = VocabularyTtsHelper.withNeural(
          cacheDirectoryProvider: () async => cacheRoot,
          playerFactory: () => diskPlayer,
          fetchNeuralAudio: (_) async {
            diskFetchCount++;
            return sampleMp3Bytes;
          },
        );
        addTearDown(diskHelper.dispose);

        expect(await diskHelper.speak('corrupt'), isTrue);
        expect(diskFetchCount, 1);
        await VocabularyTtsHelper.flushPendingDiskWrites();

        // Simulate decode failure on cached bytes -> returns false & evicts both RAM and disk!
        diskPlayer.playError = PlatformException(code: 'MEDIA_ERR_DECODE');
        expect(await diskHelper.speak('corrupt'), isFalse);

        final cacheSubdir = Directory(
          '${cacheRoot.path}${Platform.pathSeparator}lingoroad-tts-cache',
        );
        expect(
          (await cacheSubdir.list().toList())
              .whereType<File>()
              .where((f) => f.path.endsWith('.mp3')),
          isEmpty,
        );

        // Next tap re-fetches clean MP3 bytes and succeeds!
        diskPlayer.playError = null;
        expect(await diskHelper.speak('corrupt'), isTrue);
        expect(diskFetchCount, 2);
      },
    );
  });

  group('Test 3: Clean false return when both FlutterTts and neural fallback fail', () {
    test(
      'returns false cleanly when FlutterTts is unavailable and neural fallback throws, returns null/empty, or text > 300 chars',
      () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(ttsChannel, (call) async {
          ttsCalls.add(call);
          if (call.method == 'setLanguage') return 0;
          return 1;
        });

        var networkCalls = 0;
        Object? fetchError = const SocketException('Offline');
        Uint8List? fetchBytes;
        final fakePlayer = _ControllableFakeAudioPlayer();

        final helper = VocabularyTtsHelper.withNeural(
          cacheDirectoryProvider: () async => tempRoot,
          playerFactory: () => fakePlayer,
          fetchNeuralAudio: (_) async {
            networkCalls++;
            final err = fetchError;
            if (err != null) throw err;
            return fetchBytes;
          },
        );
        addTearDown(helper.dispose);

        // 1) Network offline & uncached -> false
        expect(await helper.speak('unavailable'), isFalse);
        expect(networkCalls, 1);
        expect(fakePlayer.playCalls, 0);

        // 2) Server returns null / empty payload -> false
        fetchError = null;
        fetchBytes = Uint8List(0);
        expect(await helper.speak('empty'), isFalse);
        expect(networkCalls, 2);
        expect(fakePlayer.playCalls, 0);

        // 3) Text > 300 chars skips neural fallback completely -> false (0 extra network calls)
        final longText = List<String>.filled(65, 'vocabulary').join(' ');
        expect(longText.length, greaterThan(300));
        expect(await helper.speak(longText), isFalse);
        expect(networkCalls, 2);
        expect(fakePlayer.playCalls, 0);
      },
    );
  });

  group('Test 4: stop() and dispose() mid-neural-fallback', () {
    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ttsChannel, (call) async {
            ttsCalls.add(call);
            if (call.method == 'setLanguage') return 0;
            return 1;
          });
    });

    test('stop() mid-neural-fallback cancels cleanly and returns false', () async {
      final fakePlayer = _ControllableFakeAudioPlayer()
        ..autoCompleteOnPlay = false;
      final helper = VocabularyTtsHelper.withNeural(
        playerFactory: () => fakePlayer,
        fetchNeuralAudio: (_) async => sampleMp3Bytes,
      );
      addTearDown(helper.dispose);

      final speakFuture = helper.speak('pronunciation');
      for (var i = 0; i < 15 && fakePlayer.playCalls == 0; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(fakePlayer.playCalls, 1);

      await helper.stop();
      expect(await speakFuture, isFalse);
      expect(fakePlayer.stopCalls, greaterThanOrEqualTo(1));
    });

    test(
      'dispose() mid-neural-fallback cancels cleanly, disposes AudioPlayer, and returns false',
      () async {
        final fakePlayer = _ControllableFakeAudioPlayer()
          ..autoCompleteOnPlay = false;
        final helper = VocabularyTtsHelper.withNeural(
          playerFactory: () => fakePlayer,
          fetchNeuralAudio: (_) async => sampleMp3Bytes,
        );

        final speakFuture = helper.speak('dictionary');
        for (var i = 0; i < 15 && fakePlayer.playCalls == 0; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(fakePlayer.playCalls, 1);

        helper.dispose();
        expect(await speakFuture, isFalse);
        await Future<void>.delayed(Duration.zero);
        expect(fakePlayer.stopCalls, greaterThanOrEqualTo(1));
        expect(fakePlayer.disposeCalls, 1);
        expect(await helper.speak('afterwards'), isFalse);
      },
    );
  });

  group('Response envelope decoding', () {
    test('decodes wrapped and top-level audioBase64 payloads safely', () {
      final b64 = base64Encode(sampleMp3Bytes);
      expect(
        VocabularyTtsHelper.extractAudioBytesFromResponse({
          'success': true,
          'data': {'audioBase64': b64},
        }),
        sampleMp3Bytes,
      );
      expect(
        VocabularyTtsHelper.extractAudioBytesFromResponse({
          'audioBase64': b64,
        }),
        sampleMp3Bytes,
      );
      expect(
        VocabularyTtsHelper.extractAudioBytesFromResponse(
          jsonEncode({
            'success': true,
            'data': {'audioBase64': b64},
          }),
        ),
        sampleMp3Bytes,
      );
      expect(
        VocabularyTtsHelper.extractAudioBytesFromResponse({
          'success': true,
          'data': {'audioBase64': ''},
        }),
        isNull,
      );
      expect(
        VocabularyTtsHelper.extractAudioBytesFromResponse('not-json'),
        isNull,
      );
    });
  });
}
