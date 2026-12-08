import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/speaking/conversation_audio.dart';
import 'package:mobile/features/speaking/speaking_result_audio.dart';

Uint8List _buildPcm16MonoWav(
  List<int> samples, {
  int sampleRate = 16000,
  int channels = 1,
}) {
  final dataBytes = samples.length * 2;
  final out = Uint8List(44 + dataBytes);
  final view = ByteData.sublistView(out);
  final byteRate = sampleRate * channels * 2;
  final blockAlign = channels * 2;
  out.setRange(0, 4, 'RIFF'.codeUnits);
  view.setUint32(4, 36 + dataBytes, Endian.little);
  out.setRange(8, 16, 'WAVEfmt '.codeUnits);
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, channels, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, byteRate, Endian.little);
  view.setUint16(32, blockAlign, Endian.little);
  view.setUint16(34, 16, Endian.little);
  out.setRange(36, 40, 'data'.codeUnits);
  view.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    view.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return out;
}

List<int> _readPcm16Samples(Uint8List wav) {
  final view = ByteData.sublistView(wav);
  final dataBytes = view.getUint32(40, Endian.little);
  final count = dataBytes ~/ 2;
  return List<int>.generate(
    count,
    (i) => view.getInt16(44 + i * 2, Endian.little),
  );
}

class _RecordedPlayerCall {
  const _RecordedPlayerCall(this.method, this.playerId, this.args);
  final String method;
  final String playerId;
  final Map<Object?, Object?> args;
}

class _MockAudioPlayersHarness {
  _MockAudioPlayersHarness(this.messenger) {
    for (final name in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
    messenger.setMockMethodCallHandler(_channel, _handleCall);
  }

  static const _channel = MethodChannel('xyz.luan/audioplayers');
  static const _codec = StandardMethodCodec();

  final TestDefaultBinaryMessenger messenger;
  final calls = <_RecordedPlayerCall>[];
  final createdPlayers = <String>[];
  final currentPositionMsByPlayer = <String, int>{};

  Future<Object?> _handleCall(MethodCall call) async {
    final args = (call.arguments as Map?)?.cast<Object?, Object?>() ?? const {};
    final playerId = args['playerId']?.toString() ?? '';
    calls.add(_RecordedPlayerCall(call.method, playerId, args));
    switch (call.method) {
      case 'create':
        createdPlayers.add(playerId);
        messenger.setMockMethodCallHandler(
          MethodChannel('xyz.luan/audioplayers/events/$playerId'),
          (_) async => null,
        );
        return null;
      case 'setSourceUrl':
      case 'setSourceBytes':
        unawaited(
          Future<void>.microtask(
            () => emitEvent(playerId, const {
              'event': 'audio.onPrepared',
              'value': true,
            }),
          ),
        );
        return null;
      case 'seek':
        final target = args['position'] as int? ?? 0;
        currentPositionMsByPlayer[playerId] = target;
        unawaited(
          Future<void>.microtask(
            () => emitEvent(playerId, const {'event': 'audio.onSeekComplete'}),
          ),
        );
        return null;
      case 'stop':
        currentPositionMsByPlayer[playerId] = 0;
        return null;
      case 'getCurrentPosition':
        return currentPositionMsByPlayer[playerId] ?? 0;
      default:
        return null;
    }
  }

  Future<void> emitEvent(String playerId, Map<String, Object?> event) {
    final completer = Completer<void>();
    messenger.handlePlatformMessage(
      'xyz.luan/audioplayers/events/$playerId',
      _codec.encodeSuccessEnvelope(event),
      (_) => completer.complete(),
    );
    return completer.future;
  }

  void dispose() {
    messenger.setMockMethodCallHandler(_channel, null);
    for (final name in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      for (final id in createdPlayers) 'xyz.luan/audioplayers/events/$id',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sliceSpeakingWordWav', () {
    test(
      'slices exact 16kHz PCM samples with 15ms/30ms margins and 90ms/45ms zero silence padding',
      () {
        final sourceSamples = List<int>.generate(
          16000,
          (index) => 1000 + (index % 4000),
        );
        final wav = _buildPcm16MonoWav(sourceSamples);

        final clip = sliceSpeakingWordWav(wav, startMs: 200, lengthMs: 300);

        // Window: [200 - 15, 200 + 300 + 30] = [185ms, 530ms] -> 345ms = 5520 samples.
        // Leading silence: 90ms = 1440 samples (2880 bytes).
        // Trailing silence: 45ms = 720 samples (1440 bytes).
        const leadingSamples = 1440;
        const sliceSamples = 5520;
        const trailingSamples = 720;
        const expectedTotalSamples =
            leadingSamples + sliceSamples + trailingSamples;
        const expectedDataBytes = expectedTotalSamples * 2;

        expect(clip.length, 44 + expectedDataBytes);
        final header = ByteData.sublistView(clip, 0, 44);
        expect(String.fromCharCodes(clip.sublist(0, 4)), 'RIFF');
        expect(header.getUint32(4, Endian.little), 36 + expectedDataBytes);
        expect(String.fromCharCodes(clip.sublist(8, 16)), 'WAVEfmt ');
        expect(header.getUint16(20, Endian.little), 1);
        expect(header.getUint16(22, Endian.little), 1);
        expect(header.getUint32(24, Endian.little), 16000);
        expect(header.getUint32(28, Endian.little), 32000);
        expect(header.getUint16(32, Endian.little), 2);
        expect(header.getUint16(34, Endian.little), 16);
        expect(String.fromCharCodes(clip.sublist(36, 40)), 'data');
        expect(header.getUint32(40, Endian.little), expectedDataBytes);

        final outputSamples = _readPcm16Samples(clip);
        expect(outputSamples.length, expectedTotalSamples);

        // Exact 90ms (1440 samples = 2880 bytes) leading zero padding.
        expect(
          outputSamples.sublist(0, leadingSamples),
          everyElement(equals(0)),
        );

        // Exact 45ms (720 samples = 1440 bytes) trailing zero padding.
        expect(
          outputSamples.sublist(leadingSamples + sliceSamples),
          everyElement(equals(0)),
        );

        // Unfaded middle region matches exact source samples starting at 185ms (sample 2960).
        const startSample = 185 * 16;
        const fadeSamples = 8 * 16; // 128 samples
        for (var i = fadeSamples; i < sliceSamples - fadeSamples; i++) {
          expect(
            outputSamples[leadingSamples + i],
            sourceSamples[startSample + i],
          );
        }
      },
    );

    test(
      'applies linear fade-in and fade-out and caps fade to quarter of very short slices',
      () {
        final wav = _buildPcm16MonoWav(List<int>.filled(16000, 12000));
        final clip = sliceSpeakingWordWav(
          wav,
          startMs: 100,
          lengthMs: 100,
          preMarginMs: 0,
          postMarginMs: 0,
          leadingSilenceMs: 0,
          trailingSilenceMs: 0,
          fadeMs: 8,
        );
        final samples = _readPcm16Samples(clip);
        expect(samples.length, 1600);

        const fadeSamples = 128;
        expect(samples.first, 0);
        expect(samples.last, 0);
        for (var i = 0; i < fadeSamples; i++) {
          final expected = (12000 * i / fadeSamples).round();
          expect(samples[i], expected);
          expect(samples[samples.length - 1 - i], expected);
        }
        expect(samples[fadeSamples], 12000);
        expect(samples[samples.length - 1 - fadeSamples], 12000);

        // Short 10ms slice (160 samples): fade is capped at min(128, 160 ~/ 4) = 40 samples.
        final shortClip = sliceSpeakingWordWav(
          wav,
          startMs: 100,
          lengthMs: 10,
          preMarginMs: 0,
          postMarginMs: 0,
          leadingSilenceMs: 0,
          trailingSilenceMs: 0,
          fadeMs: 8,
        );
        final shortSamples = _readPcm16Samples(shortClip);
        expect(shortSamples.length, 160);
        expect(shortSamples[0], 0);
        expect(shortSamples[20], 6000);
        expect(shortSamples[40], 12000);
        expect(shortSamples[119], 12000);
        expect(shortSamples[139], 6000);
        expect(shortSamples[159], 0);
      },
    );

    test(
      'clamps margins at file boundaries and tolerates +50ms duration rounding',
      () {
        final source = List<int>.generate(16000, (i) => i + 1); // 1000ms total
        final wav = _buildPcm16MonoWav(source);

        // Near start (5ms - 15ms clamps to 0ms) and near end within +50ms tolerance (800 + 235 = 1035ms <= 1050ms).
        final startClip = sliceSpeakingWordWav(
          wav,
          startMs: 5,
          lengthMs: 50,
          fadeMs: 0,
          leadingSilenceMs: 0,
          trailingSilenceMs: 0,
        );
        // [max(0, 5 - 15), min(1000, 5 + 50 + 30)] = [0, 85ms] -> 1360 samples.
        final startSamples = _readPcm16Samples(startClip);
        expect(startSamples.length, 85 * 16);
        expect(startSamples.first, source.first);

        final endClip = sliceSpeakingWordWav(
          wav,
          startMs: 800,
          lengthMs: 235,
          fadeMs: 0,
          leadingSilenceMs: 0,
          trailingSilenceMs: 0,
        );
        // [785ms, 1000ms] -> 215ms = 3440 samples.
        final endSamples = _readPcm16Samples(endClip);
        expect(endSamples.length, 215 * 16);
        expect(endSamples.last, source.last);

        // Beyond +50ms tolerance (1060ms > 1050ms) throws FormatException.
        expect(
          () => sliceSpeakingWordWav(wav, startMs: 800, lengthMs: 260),
          throwsFormatException,
        );
        expect(
          () => sliceSpeakingWordWav(wav, startMs: -1, lengthMs: 100),
          throwsFormatException,
        );
        expect(
          () => sliceSpeakingWordWav(wav, startMs: 0, lengthMs: 0),
          throwsFormatException,
        );
      },
    );

    test(
      'parses non-44-byte WAV headers with odd-padded extra RIFF chunks',
      () {
        final pcmSamples = List<int>.generate(3200, (i) => 500 + i); // 200ms
        final builder = BytesBuilder();

        // Placeholder RIFF header (12 bytes).
        builder.add('RIFF'.codeUnits);
        builder.add(const [0, 0, 0, 0]);
        builder.add('WAVE'.codeUnits);

        // Odd-sized JUNK chunk (7 bytes + 1 alignment pad byte) before fmt.
        builder.add('JUNK'.codeUnits);
        builder.add((ByteData(4)..setUint32(0, 7, Endian.little)).buffer.asUint8List());
        builder.add(List<int>.filled(7, 0x2A));
        builder.add(const [0]); // RIFF word-alignment pad byte

        // Extended 18-byte fmt chunk (PCM16 mono 16kHz with cbSize=0).
        final fmt = ByteData(8 + 18);
        fmt.buffer.asUint8List().setRange(0, 4, 'fmt '.codeUnits);
        fmt.setUint32(4, 18, Endian.little);
        fmt.setUint16(8, 1, Endian.little);
        fmt.setUint16(10, 1, Endian.little);
        fmt.setUint32(12, 16000, Endian.little);
        fmt.setUint32(16, 32000, Endian.little);
        fmt.setUint16(20, 2, Endian.little);
        fmt.setUint16(22, 16, Endian.little);
        fmt.setUint16(24, 0, Endian.little);
        builder.add(fmt.buffer.asUint8List());

        // LIST metadata chunk (12 bytes) between fmt and data.
        final listChunk = ByteData(8 + 12);
        listChunk.buffer.asUint8List().setRange(0, 4, 'LIST'.codeUnits);
        listChunk.setUint32(4, 12, Endian.little);
        builder.add(listChunk.buffer.asUint8List());

        // data chunk (6400 bytes).
        final dataHeader = ByteData(8);
        dataHeader.buffer.asUint8List().setRange(0, 4, 'data'.codeUnits);
        dataHeader.setUint32(4, pcmSamples.length * 2, Endian.little);
        builder.add(dataHeader.buffer.asUint8List());
        final pcmBytes = ByteData(pcmSamples.length * 2);
        for (var i = 0; i < pcmSamples.length; i++) {
          pcmBytes.setInt16(i * 2, pcmSamples[i], Endian.little);
        }
        builder.add(pcmBytes.buffer.asUint8List());

        // Trailing metadata chunk after data.
        final tail = ByteData(12);
        tail.buffer.asUint8List().setRange(0, 4, 'id3 '.codeUnits);
        tail.setUint32(4, 4, Endian.little);
        builder.add(tail.buffer.asUint8List());

        final nonStandardWav = builder.toBytes();
        ByteData.sublistView(
          nonStandardWav,
        ).setUint32(4, nonStandardWav.length - 8, Endian.little);

        final clip = sliceSpeakingWordWav(
          nonStandardWav,
          startMs: 50,
          lengthMs: 100,
          preMarginMs: 0,
          postMarginMs: 0,
          leadingSilenceMs: 0,
          trailingSilenceMs: 0,
          fadeMs: 0,
        );
        final slicedSamples = _readPcm16Samples(clip);
        expect(slicedSamples.length, 1600);
        expect(slicedSamples, pcmSamples.sublist(50 * 16, 150 * 16));

        // Rejects non-16kHz WAV.
        final wrongRate = _buildPcm16MonoWav(pcmSamples, sampleRate: 44100);
        expect(
          () => sliceSpeakingWordWav(wrongRate, startMs: 10, lengthMs: 50),
          throwsFormatException,
        );
      },
    );
  });

  group('SpeakingResultAudio multi-replay & word segment playback', () {
    testWidgets(
      'replays 4 consecutive times cleanly when position stops 28ms shy of duration',
      (tester) async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final harness = _MockAudioPlayersHarness(messenger);
        addTearDown(harness.dispose);

        final key = GlobalKey<SpeakingResultAudioState>();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SpeakingResultAudio(
                key: key,
                path: 'learner-recording.wav',
                durationSeconds: 5.04,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final state = key.currentState!;
        final mainPlayerId = state.player.playerId;
        expect(
          harness.calls.any(
            (c) =>
                c.playerId == mainPlayerId &&
                c.method == 'setReleaseMode' &&
                c.args['releaseMode'] == ReleaseMode.stop.toString(),
          ),
          isTrue,
        );

        for (var replay = 1; replay <= 4; replay++) {
          final callStartIndex = harness.calls.length;
          await tester.tap(find.byKey(const Key('speakingResultPlayback')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 20));

          expect(state.playing, isTrue, reason: 'Replay #$replay should play');
          final replayCalls = harness.calls
              .sublist(callStartIndex)
              .where((c) => c.playerId == mainPlayerId)
              .toList();
          expect(
            replayCalls.map((c) => c.method),
            containsAllInOrder(['setSourceUrl', 'resume']),
          );
          // Starting from 0 must NEVER issue a redundant seek(0).
          expect(
            replayCalls.where((c) => c.method == 'seek'),
            isEmpty,
            reason: 'Replay #$replay must not seek when starting from 0',
          );

          // Simulate Android MediaPlayer polling freezing 28ms short of 5040ms right before completion.
          harness.currentPositionMsByPlayer[mainPlayerId] = 5012;
          await tester.pump(const Duration(milliseconds: 250));
          expect(state.position, const Duration(milliseconds: 5012));

          // Emit native completion while getCurrentPosition still reports 5012ms.
          await harness.emitEvent(mainPlayerId, const {
            'event': 'audio.onComplete',
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 20));

          expect(state.playing, isFalse);
          expect(state.position, Duration.zero);
        }

        // Also verify fallback: if paused/stopped 30ms shy of duration (5010ms / 5040ms) without onComplete,
        // tapping play resets to 0 and restarts cleanly instead of playing the last 30ms of silence.
        await tester.tap(find.byKey(const Key('speakingResultPlayback')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        harness.currentPositionMsByPlayer[mainPlayerId] = 5010;
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.byKey(const Key('speakingResultPlayback'))); // pause at 5010ms
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        expect(state.playing, isFalse);
        expect(state.position, const Duration(milliseconds: 5010));

        final nearEndStartIndex = harness.calls.length;
        await tester.tap(find.byKey(const Key('speakingResultPlayback')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        final nearEndCalls = harness.calls
            .sublist(nearEndStartIndex)
            .where((c) => c.playerId == mainPlayerId)
            .map((c) => c.method)
            .toList();
        expect(nearEndCalls, containsAllInOrder(['stop', 'setSourceUrl', 'resume']));
        expect(nearEndCalls, isNot(contains('seek')));
        expect(state.playing, isTrue);

        // Unmount first instance, then verify word segment PCM slicing, caching,
        // and sentence slider preservation on a real WAV file.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        final tempDir = Directory.systemTemp.createTempSync(
          'speaking-word-slice-test-',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final wavFile = File('${tempDir.path}/sentence.wav');
        final pcm = List<int>.generate(16000, (i) => 2000 + (i % 1000));
        wavFile.writeAsBytesSync(_buildPcm16MonoWav(pcm));

        var diskReads = 0;
        final sliceKey = GlobalKey<SpeakingResultAudioState>();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SpeakingResultAudio(
                key: sliceKey,
                path: wavFile.path,
                durationSeconds: 1.0,
                readBytes: (path) async {
                  diskReads++;
                  return File(path).readAsBytesSync();
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sliceState = sliceKey.currentState!;
        final sliceMainPlayerId = sliceState.player.playerId;

        // Start full sentence playback and advance slider to 420ms.
        await tester.tap(find.byKey(const Key('speakingResultPlayback')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        harness.currentPositionMsByPlayer[sliceMainPlayerId] = 420;
        await tester.pump(const Duration(milliseconds: 250));
        expect(sliceState.playing, isTrue);
        expect(sliceState.position, const Duration(milliseconds: 420));

        // Play word segment [200ms, 500ms]: pauses main player without corrupting slider position,
        // and plays BytesSource WAV on dedicated _segmentPlayer.
        final beforeSegmentCalls = harness.calls.length;
        final firstSegment = sliceState.playSegment(200, 500);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        await firstSegment;

        expect(diskReads, 1);
        expect(sliceState.playing, isFalse);
        expect(sliceState.position, const Duration(milliseconds: 420));

        final byteCalls = harness.calls
            .sublist(beforeSegmentCalls)
            .where((c) => c.method == 'setSourceBytes')
            .toList();
        expect(byteCalls, hasLength(1));
        expect(byteCalls.single.playerId, isNot(equals(sliceMainPlayerId)));
        expect(byteCalls.single.args['mimeType'], 'audio/wav');
        final sentBytes = byteCalls.single.args['bytes'] as Uint8List;
        // Window: [185ms, 730ms] = 545ms (8720 samples) + 90ms (1440) + 45ms (720) = 10880 samples.
        expect(sentBytes.length, 44 + 10880 * 2);

        // Delete disk file to prove repeated word taps use cached WAV bytes in memory!
        wavFile.deleteSync();
        final secondSegment = sliceState.playSegment(100, 200);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        await secondSegment;
        expect(diskReads, 1);
        expect(sliceState.error, isNull);
        expect(
          harness.calls
              .sublist(beforeSegmentCalls)
              .where((c) => c.method == 'setSourceBytes'),
          hasLength(2),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });

  group('ConversationAudio.restoreNormalAudioMode', () {
    test('invokes native restoreNormalAudioMode and ignores platform errors', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('lingoroad/conversation_audio');
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final audio = ConversationAudio();
      // Unmocked channel -> MissingPluginException swallowed gracefully.
      await audio.restoreNormalAudioMode();

      var invoked = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'restoreNormalAudioMode') {
          invoked++;
          if (invoked == 2) {
            throw PlatformException(code: 'audio_error');
          }
        }
        return null;
      });

      await audio.restoreNormalAudioMode();
      await audio.restoreNormalAudioMode();
      expect(invoked, 2);
    });
  });
}
