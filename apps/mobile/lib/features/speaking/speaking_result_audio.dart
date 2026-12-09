import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';

/// Slices an exact word clip from a 16 kHz PCM16 mono WAV buffer in memory,
/// adding gentle speech margins, click-free linear fades, 90 ms leading silence
/// for real-device DAC wake-up, and 45 ms trailing silence for buffer drain.
Uint8List sliceSpeakingWordWav(
  Uint8List wavBytes, {
  required double startMs,
  required double lengthMs,
  int preMarginMs = 15,
  int postMarginMs = 30,
  int leadingSilenceMs = 90,
  int trailingSilenceMs = 45,
  int fadeMs = 8,
}) {
  if (!startMs.isFinite ||
      !lengthMs.isFinite ||
      startMs < 0 ||
      lengthMs <= 0 ||
      preMarginMs < 0 ||
      postMarginMs < 0 ||
      leadingSilenceMs < 0 ||
      trailingSilenceMs < 0 ||
      fadeMs < 0) {
    throw const FormatException('Invalid word audio interval');
  }
  if (wavBytes.length < 44) {
    throw const FormatException('Invalid WAV');
  }
  final input = ByteData.sublistView(wavBytes);
  String tag(int offset) =>
      String.fromCharCodes(wavBytes.sublist(offset, offset + 4));
  if (tag(0) != 'RIFF' || tag(8) != 'WAVE') {
    throw const FormatException('Invalid WAV');
  }
  var hasFmt = false;
  var validFormat = false;
  int? dataOffset;
  int? dataLength;
  for (var pos = 12; pos + 8 <= wavBytes.length;) {
    final chunkId = tag(pos);
    final chunkLength = input.getUint32(pos + 4, Endian.little);
    final chunkDataStart = pos + 8;
    final chunkEnd = chunkDataStart + chunkLength;
    if (chunkEnd > wavBytes.length) {
      throw const FormatException('Truncated WAV');
    }
    if (chunkId == 'fmt ') {
      if (chunkLength < 16) {
        throw const FormatException('Invalid WAV fmt chunk');
      }
      hasFmt = true;
      final audioFormat = input.getUint16(chunkDataStart, Endian.little);
      final channels = input.getUint16(chunkDataStart + 2, Endian.little);
      final sampleRate = input.getUint32(chunkDataStart + 4, Endian.little);
      final byteRate = input.getUint32(chunkDataStart + 8, Endian.little);
      final blockAlign = input.getUint16(chunkDataStart + 12, Endian.little);
      final bitsPerSample = input.getUint16(chunkDataStart + 14, Endian.little);
      validFormat =
          audioFormat == 1 &&
          channels == 1 &&
          sampleRate == 16000 &&
          byteRate == 32000 &&
          blockAlign == 2 &&
          bitsPerSample == 16;
    } else if (chunkId == 'data') {
      dataOffset = chunkDataStart;
      dataLength = chunkLength;
    }
    if (hasFmt && dataOffset != null) {
      break;
    }
    pos = chunkEnd + (chunkLength.isOdd ? 1 : 0);
  }
  if (!hasFmt ||
      !validFormat ||
      dataOffset == null ||
      dataLength == null ||
      dataLength < 2) {
    throw const FormatException('Expected PCM16 mono 16kHz WAV');
  }

  const samplesPerMs = 16; // 16000 Hz / 1000 ms
  final totalSamples = dataLength ~/ 2;
  final totalMs = totalSamples / samplesPerMs;
  if (startMs + lengthMs > totalMs + 50.0) {
    throw const FormatException('Word interval exceeds WAV duration');
  }

  final windowStartMs = math.max(0.0, startMs - preMarginMs);
  final windowEndMs = math.min(totalMs, startMs + lengthMs + postMarginMs);
  final startSample = (windowStartMs * samplesPerMs).round().clamp(
    0,
    totalSamples,
  );
  final endSample = (windowEndMs * samplesPerMs).round().clamp(0, totalSamples);
  if (startSample >= endSample) {
    throw const FormatException('Empty word audio slice');
  }

  final sliceSamples = endSample - startSample;
  final leadingSamples = leadingSilenceMs * samplesPerMs;
  final trailingSamples = trailingSilenceMs * samplesPerMs;
  final outputSamples = leadingSamples + sliceSamples + trailingSamples;
  final outputDataLength = outputSamples * 2;

  final out = Uint8List(44 + outputDataLength);
  final header = ByteData.sublistView(out, 0, 44);
  out.setRange(0, 4, 'RIFF'.codeUnits);
  header.setUint32(4, 36 + outputDataLength, Endian.little);
  out.setRange(8, 16, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, 16000, Endian.little);
  header.setUint32(28, 32000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  out.setRange(36, 40, 'data'.codeUnits);
  header.setUint32(40, outputDataLength, Endian.little);

  final sliceByteOffset = 44 + leadingSamples * 2;
  final sliceByteLength = sliceSamples * 2;
  final srcByteOffset = dataOffset + startSample * 2;
  out.setRange(
    sliceByteOffset,
    sliceByteOffset + sliceByteLength,
    wavBytes,
    srcByteOffset,
  );

  final fadeSamples = math.min(fadeMs * samplesPerMs, sliceSamples ~/ 4);
  if (fadeSamples > 0) {
    final sliceView = ByteData.sublistView(
      out,
      sliceByteOffset,
      sliceByteOffset + sliceByteLength,
    );
    for (var i = 0; i < fadeSamples; i++) {
      final inByteOffset = i * 2;
      final inSample = sliceView.getInt16(inByteOffset, Endian.little);
      final fadedIn = (inSample * i / fadeSamples).round().clamp(-32768, 32767);
      sliceView.setInt16(inByteOffset, fadedIn, Endian.little);

      final outSampleIndex = sliceSamples - 1 - i;
      final outByteOffset = outSampleIndex * 2;
      final outSample = sliceView.getInt16(outByteOffset, Endian.little);
      final fadedOut = (outSample * i / fadeSamples).round().clamp(
        -32768,
        32767,
      );
      sliceView.setInt16(outByteOffset, fadedOut, Endian.little);
    }
  }

  return out;
}

class SpeakingResultAudio extends StatefulWidget {
  const SpeakingResultAudio({
    super.key,
    required this.path,
    this.isCurrent,
    this.durationSeconds,
    @visibleForTesting this.readBytes,
  });
  final String path;
  final bool Function()? isCurrent;
  final double? durationSeconds;
  @visibleForTesting
  final Future<Uint8List> Function(String path)? readBytes;
  @override
  State<SpeakingResultAudio> createState() => SpeakingResultAudioState();
}

class SpeakingResultAudioState extends State<SpeakingResultAudio>
    with WidgetsBindingObserver {
  final player = AudioPlayer();
  AudioPlayer? _segmentPlayer;
  Uint8List? _cachedWavBytes;
  Future<Uint8List>? _loadingWavBytes;
  final subscriptions = <StreamSubscription<dynamic>>[];
  Duration position = Duration.zero, duration = Duration.zero;
  double? segmentEndMs;
  bool playing = false;
  bool foreground = true;
  int playbackGeneration = 0;
  String? error;
  bool get active => mounted && (widget.isCurrent?.call() ?? true);
  bool get canPlay => active && foreground;

  AudioPlayer _ensureSegmentPlayer() {
    final existing = _segmentPlayer;
    if (existing != null) return existing;
    final created = AudioPlayer();
    unawaited(created.setReleaseMode(ReleaseMode.stop));
    return _segmentPlayer = created;
  }

  Future<Uint8List> _loadWavBytes() {
    final cached = _cachedWavBytes;
    if (cached != null) return Future<Uint8List>.value(cached);
    final inFlight = _loadingWavBytes;
    if (inFlight != null) return inFlight;
    final targetPath = widget.path;
    final loader = widget.readBytes;
    late final Future<Uint8List> request;
    request =
        (loader != null ? loader(targetPath) : File(targetPath).readAsBytes())
            .then(
      (bytes) {
        if (mounted && widget.path == targetPath) {
          _cachedWavBytes = bytes;
        }
        if (identical(_loadingWavBytes, request)) {
          _loadingWavBytes = null;
        }
        return bytes;
      },
      onError: (Object err, StackTrace st) {
        if (identical(_loadingWavBytes, request)) {
          _loadingWavBytes = null;
        }
        Error.throwWithStackTrace(err, st);
      },
    );
    _loadingWavBytes = request;
    return request;
  }

  @override
  void initState() {
    super.initState();
    final seconds = widget.durationSeconds;
    if (seconds != null && seconds.isFinite && seconds > 0) {
      duration = Duration(milliseconds: (seconds * 1000).round());
    }
    WidgetsBinding.instance.addObserver(this);
    unawaited(player.setReleaseMode(ReleaseMode.stop));
    subscriptions.add(
      player.onPositionChanged.listen((value) {
        if (!active) {
          unawaited(player.stop());
          return;
        }
        if (player.state == PlayerState.completed) return;
        setState(() => position = value);
      }),
    );
    subscriptions.add(
      player.onDurationChanged.listen((value) {
        if (active && value > Duration.zero) {
          setState(() => duration = value);
        }
      }),
    );
    subscriptions.add(
      player.onPlayerStateChanged.listen((value) {
        if (active) setState(() => playing = value == PlayerState.playing);
      }),
    );
    subscriptions.add(
      player.onPlayerComplete.listen((_) {
        if (!active) return;
        setState(() {
          playing = false;
          position = Duration.zero;
          segmentEndMs = null;
        });
      }),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) {
      playbackGeneration++;
      unawaited(player.pause());
      unawaited(_segmentPlayer?.stop());
    }
  }

  @override
  void didUpdateWidget(SpeakingResultAudio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      playbackGeneration++;
      _cachedWavBytes = null;
      _loadingWavBytes = null;
      unawaited(player.stop());
      unawaited(_segmentPlayer?.stop());
      final seconds = widget.durationSeconds;
      duration = seconds != null && seconds.isFinite && seconds > 0
          ? Duration(milliseconds: (seconds * 1000).round())
          : Duration.zero;
      position = Duration.zero;
      playing = false;
      segmentEndMs = null;
      error = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      playbackGeneration++;
      unawaited(player.pause());
      unawaited(_segmentPlayer?.pause());
    }
  }

  Future<void> playSegment(double startMs, double lengthMs) async {
    if (!canPlay ||
        !startMs.isFinite ||
        !lengthMs.isFinite ||
        startMs < 0 ||
        lengthMs <= 0) {
      return;
    }
    final generation = ++playbackGeneration;
    segmentEndMs = null;
    try {
      if (playing) {
        await player.pause();
      }
      final segmentPlayer = _ensureSegmentPlayer();
      await segmentPlayer.stop();
      if (!canPlay || generation != playbackGeneration) return;
      final wavBytes = await _loadWavBytes();
      if (!canPlay || generation != playbackGeneration) return;
      final clip = sliceSpeakingWordWav(
        wavBytes,
        startMs: startMs,
        lengthMs: lengthMs,
      );
      if (active && error != null) {
        setState(() => error = null);
      }
      await segmentPlayer.play(BytesSource(clip, mimeType: 'audio/wav'));
      if (!canPlay || generation != playbackGeneration) {
        await segmentPlayer.stop();
      }
    } catch (_) {
      if (active) {
        setState(
          () => error = AppLocalizations.current.tr(
            'speaking.resultAudio.playError',
          ),
        );
      }
    }
  }

  Future<void> stopSegment() async {
    playbackGeneration++;
    segmentEndMs = null;
    if (!active) {
      unawaited(_segmentPlayer?.stop());
      return;
    }
    await _segmentPlayer?.stop();
  }

  Future<void> toggle() async {
    if (!canPlay) return;
    final generation = ++playbackGeneration;
    segmentEndMs = null;
    try {
      await _segmentPlayer?.stop();
      if (!canPlay || generation != playbackGeneration) return;
      if (playing) {
        await player.pause();
      } else {
        final atEnd =
            player.state == PlayerState.completed ||
            (duration.inMilliseconds > 0 &&
                position.inMilliseconds >= duration.inMilliseconds - 150);
        if (atEnd) {
          setState(() => position = Duration.zero);
          await player.stop();
          if (!canPlay || generation != playbackGeneration) return;
        }
        if (active && error != null) {
          setState(() => error = null);
        }
        if (!atEnd && position > Duration.zero) {
          await player.play(
            DeviceFileSource(widget.path),
            position: position,
          );
        } else {
          await player.play(DeviceFileSource(widget.path));
        }
        if (!canPlay || generation != playbackGeneration) await player.pause();
      }
    } catch (_) {
      if (active) {
        setState(
          () => error = AppLocalizations.current.tr(
            'speaking.resultAudio.playError',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    playbackGeneration++;
    _cachedWavBytes = null;
    _loadingWavBytes = null;
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_segmentPlayer?.dispose());
    unawaited(player.dispose());
    super.dispose();
  }

  String time(Duration value) =>
      '${value.inMinutes.toString().padLeft(2, '0')}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.tileSmPadding,
    decoration: const BoxDecoration(
      color: AppColors.white,
      borderRadius: AppRadius.cardRadius,
      border: AppBorders.subtle,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('speakingResultPlayback'),
              tooltip: playing
                  ? context.tr('speaking.resultAudio.pauseTooltip')
                  : context.tr('speaking.resultAudio.playTooltip'),
              onPressed: active ? toggle : null,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary25,
                foregroundColor: AppColors.primary700,
              ),
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            AppSpacing.gapW12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('speaking.resultAudio.replayTitle'),
                    style: designText(14, weight: FontWeight.w600),
                  ),
                  AppSpacing.gapH2,
                  Text(
                    '${time(position)} / ${time(duration)}',
                    style: designText(12, color: AppColors.grey800),
                  ),
                ],
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          ),
          child: Slider(
            value: position.inMilliseconds.toDouble().clamp(
              0,
              duration.inMilliseconds.toDouble(),
            ),
            max: duration.inMilliseconds > 0
                ? duration.inMilliseconds.toDouble()
                : 1,
            onChanged:
                duration.inMilliseconds == 0 || player.source == null || !active
                ? null
                : (value) {
                    segmentEndMs = null;
                    unawaited(
                      player.seek(Duration(milliseconds: value.round())),
                    );
                  },
          ),
        ),
        if (error != null)
          Text(error!, style: designText(12, color: AppColors.error200)),
      ],
    ),
  );
}
