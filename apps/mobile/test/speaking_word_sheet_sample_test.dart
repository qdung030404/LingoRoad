import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/speaking/conversation_review_audio.dart';
import 'package:mobile/features/speaking/speaking_pages.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:mobile/features/speaking/speaking_word_sound_sheet.dart';
import 'package:mobile/shared/contextual_lookup_text.dart';

class _FakeApiClient extends Fake implements ApiClient {
  String? lastMethod;
  String? lastPath;
  Json? lastData;
  Json response = {};

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    lastMethod = method;
    lastPath = path;
    lastData = data;
    return response;
  }
}

class _SampleTestRepository extends SpeakingRepository {
  final List<String> sampleRequests = [];
  bool shouldFailSample = false;
  Uint8List sampleBytes = Uint8List.fromList(const [0x49, 0x44, 0x33, 0x04]);

  @override
  Future<Uint8List> speakingSample(String text) async {
    sampleRequests.add(text);
    if (shouldFailSample) {
      throw const ApiFailure('Chưa phát được giọng mẫu. Hãy thử lại.');
    }
    return sampleBytes;
  }

  @override
  Future<Json> prompts() async => {'items': <Json>[]};

  @override
  Future<Json> create(String promptId, String requestId) =>
      throw UnimplementedError();

  @override
  Future<Json> submission(String id) => throw UnimplementedError();

  @override
  Future<Json> upload(String id, String path) => throw UnimplementedError();

  @override
  Future<Json> history({String? cursor}) async => {'items': <Json>[]};
}

Uint8List _buildPcm16Mono16kWav({
  required int frames,
  required int Function(int frame) sampleAt,
}) {
  final dataBytes = frames * 2;
  final wav = Uint8List(44 + dataBytes);
  final view = ByteData.sublistView(wav);
  wav.setRange(0, 4, 'RIFF'.codeUnits);
  view.setUint32(4, 36 + dataBytes, Endian.little);
  wav.setRange(8, 16, 'WAVEfmt '.codeUnits);
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, 1, Endian.little);
  view.setUint32(24, 16000, Endian.little);
  view.setUint32(28, 32000, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  wav.setRange(36, 40, 'data'.codeUnits);
  view.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < frames; i++) {
    view.setInt16(44 + i * 2, sampleAt(i), Endian.little);
  }
  return wav;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioGlobalChannel = MethodChannel('xyz.luan/audioplayers.global');
  const audioGlobalEventsChannel = EventChannel(
    'xyz.luan/audioplayers.global/events',
  );
  const audioChannel = MethodChannel('xyz.luan/audioplayers');
  const ttsChannel = MethodChannel('flutter_tts');

  late List<MethodCall> audioCalls;
  late List<MethodCall> ttsCalls;
  late bool ttsAvailable;
  final registeredEventChannels = <EventChannel>[];
  final playerEventSinks = <String, MockStreamHandlerEventSink>{};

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

  setUp(() {
    audioCalls = [];
    ttsCalls = [];
    ttsAvailable = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioGlobalChannel, (_) async => null);
    messenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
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
          playerEventSinks[id]?.success(const {
            'event': 'audio.onPrepared',
            'value': true,
          });
        });
      } else if (call.method == 'resume') {
        final id = (call.arguments as Map)['playerId'] as String;
        scheduleMicrotask(() {
          playerEventSinks[id]?.success(const {'event': 'audio.onComplete'});
        });
      }
      return null;
    });
    messenger.setMockMethodCallHandler(ttsChannel, (call) async {
      ttsCalls.add(call);
      switch (call.method) {
        case 'getEngines':
          return ttsAvailable ? ['com.google.android.tts'] : <String>[];
        case 'isLanguageAvailable':
          return ttsAvailable;
        case 'setLanguage':
        case 'setSpeechRate':
        case 'setPitch':
        case 'awaitSpeakCompletion':
        case 'stop':
          return 1;
        case 'speak':
          return ttsAvailable ? 1 : 0;
        default:
          return 1;
      }
    });
  });

  tearDown(() {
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
  });

  group('ApiSpeakingRepository.speakingSample', () {
    test('posts to /speaking/sample and decodes base64 MP3 bytes', () async {
      final expected = Uint8List.fromList([1, 2, 3, 4, 5]);
      final api = _FakeApiClient()
        ..response = {'audioBase64': base64Encode(expected)};
      final repository = ApiSpeakingRepository(api);

      final actual = await repository.speakingSample('pronunciation');

      expect(api.lastMethod, 'POST');
      expect(api.lastPath, '/speaking/sample');
      expect(api.lastData, {'text': 'pronunciation'});
      expect(actual, expected);
    });

    test('throws ApiFailure when audioBase64 is empty or missing', () async {
      final api = _FakeApiClient()..response = {'audioBase64': ''};
      final repository = ApiSpeakingRepository(api);

      await expectLater(
        () => repository.speakingSample('world'),
        throwsA(isA<ApiFailure>()),
      );
    });
  });

  group('Unified Word Pronunciation Sheet & SpeakingResult sample wiring', () {
    testWidgets(
      'showCompactWordSheet omits Nghĩa nhanh and renders pronunciation + playback actions',
      (tester) async {
        String? sampled;
        (num, num)? learnerSlice;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: LookupScope(
              enabled: true,
              defaultSource: 'speaking',
              child: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => showCompactWordSheet(
                      context,
                      word: const {
                        'word': 'world',
                        'accuracy': 82.4,
                        'offsetMs': 320,
                        'durationMs': 410,
                        'syllables': [
                          {'syllable': 'wɜːrld', 'accuracy': 82.4},
                        ],
                        'phonemes': [
                          {'phoneme': 'w', 'accuracy': 95},
                          {'phoneme': 'ɜːr', 'accuracy': 76},
                          {'phoneme': 'l', 'accuracy': 80},
                          {'phoneme': 'd', 'accuracy': 79},
                        ],
                      },
                      issues: const {},
                      isIpa: true,
                      inlineDetails: false,
                      useSharedScoreLayout: true,
                      canPlayLocal: true,
                      onSample: (text) async => sampled = text,
                      onPlayLocalSegment: (start, len) async =>
                          learnerSlice = (start, len),
                    ),
                    child: const Text('Open sheet'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open sheet'));
        await tester.pumpAndSettle();

        expect(find.text('Nghĩa nhanh'), findsNothing);
        expect(find.text('Lưu vào Từ vựng Bài nói'), findsNothing);
        expect(find.text('Hỏi AI'), findsNothing);
        expect(find.text('world'), findsOneWidget);
        expect(find.text('82.4'), findsOneWidget);
        expect(find.text('/wɜːrld/ · Anh-Mỹ'), findsOneWidget);
        expect(find.text('Âm tiết & âm vị'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Nghe mẫu'));
        await tester.pump();
        expect(sampled, 'world');

        await tester.tap(find.widgetWithText(OutlinedButton, 'Giọng của bạn'));
        await tester.pump();
        expect(learnerSlice, (320, 410));
      },
    );

    for (final mode in [
      'READ_ALOUD',
      'TOPIC',
      'PICTURE_DESCRIPTION',
      'TONGUE_TWISTER',
    ]) {
      testWidgets(
        'SpeakingResult ($mode) opens unified compact sheet with Nghe mẫu wired to speakingSample',
        (tester) async {
          final repo = _SampleTestRepository();
          final isFreeSpeech =
              mode == 'TOPIC' || mode == 'PICTURE_DESCRIPTION';
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SpeakingResult(
                    repository: repo,
                    submissionId: 'sub-$mode',
                    referenceText: 'Hello world',
                    result: {
                      'schemaVersion': 3,
                      'mode': mode,
                      'assessmentConfig': {'phonemeAlphabet': 'IPA'},
                      'overall': 78.5,
                      'pronunciation': 78.5,
                      'accuracy': 80.0,
                      'fluency': 77.0,
                      'prosody': 75.0,
                      if (!isFreeSpeech) 'completeness': 100.0,
                      if (!isFreeSpeech) 'referenceText': 'Hello world',
                      'transcript': 'Hello world',
                      'words': [
                        {
                          'word': 'Hello',
                          'accuracy': 92,
                          'errorType': 'None',
                          'offsetMs': 120,
                          'durationMs': 310,
                          'phonemes': [
                            {'phoneme': 'h', 'accuracy': 95},
                            {'phoneme': 'ə', 'accuracy': 90},
                          ],
                        },
                        {
                          'word': 'world',
                          'accuracy': 64,
                          'errorType': 'Mispronunciation',
                          'offsetMs': 460,
                          'durationMs': 380,
                          'phonemes': [
                            {'phoneme': 'w', 'accuracy': 70},
                            {'phoneme': 'ɜːr', 'accuracy': 58},
                          ],
                        },
                      ],
                    },
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final secondWord = find.byKey(const ValueKey('speaking-reference-1'));
          await tester.ensureVisible(secondWord);
          await tester.tap(secondWord);
          await tester.pumpAndSettle();

          expect(find.text('Nghĩa nhanh'), findsNothing);
          expect(find.text('Nghe đoạn của từ'), findsNothing);
          expect(find.widgetWithText(FilledButton, 'Nghe mẫu'), findsOneWidget);
          expect(
            find.widgetWithText(OutlinedButton, 'Giọng của bạn'),
            findsOneWidget,
          );

          await tester.tap(find.widgetWithText(FilledButton, 'Nghe mẫu'));
          await tester.pump();
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          expect(repo.sampleRequests, ['world']);
          expect(
            audioCalls.map((c) => c.method),
            containsAll(['setAudioContext', 'setSourceBytes', 'resume']),
          );
          expect(ttsCalls.where((c) => c.method == 'speak'), isEmpty);

          await tester.tap(find.byTooltip('Đóng chi tiết'));
          await tester.pumpAndSettle();
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }

    testWidgets(
      'SpeakingResult shows SnackBar when both neural sample and offline TTS fail',
      (tester) async {
        final repo = _SampleTestRepository()..shouldFailSample = true;
        ttsAvailable = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SpeakingResult(
                  repository: repo,
                  submissionId: 'sub-err',
                  referenceText: 'world',
                  result: const {
                    'schemaVersion': 3,
                    'mode': 'READ_ALOUD',
                    'referenceText': 'world',
                    'words': [
                      {'word': 'world', 'accuracy': 55},
                    ],
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('speaking-reference-0')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Nghe mẫu'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Chưa phát được giọng mẫu. Kiểm tra kết nối mạng rồi thử lại.',
          ),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });

  group('ConversationReviewAudio neural-first & calibrated TTS fallback', () {
    test(
      'prefers fetchSample over local FlutterTts, sets normal speech AudioContext, and caches up to 24 entries',
      () async {
        final fetched = <String>[];
        final audio = ConversationReviewAudio(
          () => true,
          fetchSample: (text) async {
            fetched.add(text);
            return Uint8List.fromList([0xFF, 0xFB, 0x90, 0x64]);
          },
        );
        addTearDown(audio.dispose);

        await audio.playSample('schedule');
        await audio.playSample('schedule');

        expect(fetched, ['schedule']);
        expect(ttsCalls.where((c) => c.method == 'speak'), isEmpty);
        final ctxCall = audioCalls.firstWhere(
          (c) => c.method == 'setAudioContext',
        );
        final ctxArgs = Map<String, dynamic>.from(ctxCall.arguments as Map);
        expect(ctxArgs['audioMode'], AndroidAudioMode.normal.value);
        expect(ctxArgs['usageType'], AndroidUsageType.media.value);
        expect(ctxArgs['contentType'], AndroidContentType.speech.value);

        // Fill up to 25 distinct words -> cap is 24, so 'schedule' (oldest) is evicted
        // while 'word-1' remains cached.
        for (var i = 1; i <= 24; i++) {
          await audio.playSample('word-$i');
        }
        final countBeforeReplay = fetched.length;
        await audio.playSample('word-1');
        expect(fetched.length, countBeforeReplay);

        await audio.playSample('schedule');
        expect(fetched.length, countBeforeReplay + 1);
      },
    );

    test(
      'falls back to calibrated FlutterTts (0.40 single word, 0.46 sentence) on fetch failure and evicts failed entry',
      () async {
        var failNetwork = true;
        var fetchCount = 0;
        final audio = ConversationReviewAudio(
          () => true,
          fetchSample: (text) async {
            fetchCount++;
            if (failNetwork) throw StateError('offline');
            return Uint8List.fromList([0x49, 0x44, 0x33]);
          },
        );
        addTearDown(audio.dispose);

        await audio.playSample('comfortable');
        expect(fetchCount, 1);
        final wordRates = ttsCalls
            .where((c) => c.method == 'setSpeechRate')
            .map((c) => c.arguments)
            .toList();
        expect(wordRates, [0.40]);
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
          ['comfortable'],
        );

        ttsCalls.clear();
        await audio.playSample('I find math difficult.');
        expect(fetchCount, 2);
        expect(
          ttsCalls
              .where((c) => c.method == 'setSpeechRate')
              .map((c) => c.arguments),
          [0.46],
        );

        // Once network recovers, evicted 'comfortable' fetches neural MP3 instead of TTS.
        failNetwork = false;
        ttsCalls.clear();
        await audio.playSample('comfortable');
        expect(fetchCount, 3);
        expect(ttsCalls.where((c) => c.method == 'speak'), isEmpty);
      },
    );
  });

  group('conversationClip word padding & fade', () {
    test(
      'padForDevicePlayback expands margins, applies 8ms fade, and pads 90ms/45ms silence while default stays raw',
      () {
        // 500ms at 16kHz = 8000 samples of amplitude 10000.
        final wav = _buildPcm16Mono16kWav(
          frames: 8000,
          sampleAt: (_) => 10000,
        );
        final segments = [
          {'offsetMs': 0, 'durationMs': 500},
        ];

        final raw = conversationClip(
          wav,
          segments,
          offset: 100,
          duration: 100,
        );
        expect(raw.length - 44, 100 * 32);

        final padded = conversationClip(
          wav,
          segments,
          offset: 100,
          duration: 100,
          padForDevicePlayback: true,
        );
        // 15ms pre + 100ms word + 30ms post = 145ms = 2320 samples (4640 bytes)
        // + 90ms leading (2880 bytes) + 45ms trailing (1440 bytes) = 8960 data bytes
        const leadingBytes = 2880;
        const sliceBytes = 145 * 32;
        const trailingBytes = 1440;
        const expectedDataBytes = leadingBytes + sliceBytes + trailingBytes;
        expect(padded.length, 44 + expectedDataBytes);

        final view = ByteData.sublistView(padded);
        expect(view.getUint32(4, Endian.little), padded.length - 8);
        expect(view.getUint32(40, Endian.little), expectedDataBytes);

        // Leading 2880 bytes are strictly zero.
        for (var i = 44; i < 44 + leadingBytes; i++) {
          expect(padded[i], 0);
        }
        // Trailing 1440 bytes are strictly zero.
        for (var i = padded.length - trailingBytes; i < padded.length; i++) {
          expect(padded[i], 0);
        }

        // First faded sample is 0, mid-fade (~sample 64 of 128) is ~5000, body is 10000, last sample is 0.
        const sliceOffset = 44 + leadingBytes;
        expect(view.getInt16(sliceOffset, Endian.little), 0);
        expect(
          view.getInt16(sliceOffset + 64 * 2, Endian.little),
          closeTo(5000, 150),
        );
        expect(view.getInt16(sliceOffset + 400 * 2, Endian.little), 10000);
        expect(
          view.getInt16(sliceOffset + sliceBytes - 2, Endian.little),
          0,
        );
      },
    );
  });
}
