import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

enum LearningCue {
  navigate,
  select,
  flip,
  advance,
  save,
  correct,
  retry,
  lesson,
  promotion;

  void play() => unawaited(LearningSounds.instance.play(this));
}

/// Optional device feedback. Never delay or invalidate a submitted result.
class LearningSounds {
  LearningSounds({this.player});

  static final instance = LearningSounds();
  final Future<void> Function(LearningCue)? player;
  bool _playing = false;
  final _cache = <LearningCue, AudioPlayer>{};
  AudioPlayer? _last;
  final _gap = Stopwatch();
  Future<void> play(LearningCue cue) async {
    if (_playing) return;
    _playing = true;
    try {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final customPlayer = player;
      if (customPlayer != null) {
        await customPlayer(cue);
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _playAndroid(cue);
      } else {
        await _playAsset(cue);
      }
    } catch (_) {
      // Feedback is optional, including on devices without an audio output.
    } finally {
      _playing = false;
    }
  }

  static final _context = AudioContext(
    android: const AudioContextAndroid(
      audioFocus: AndroidAudioFocus.none,
      usageType: AndroidUsageType.assistanceSonification,
      contentType: AndroidContentType.sonification,
    ),
  );

  // SoundPool does not report completion. Reuse one loaded sample per cue,
  // stopping the last stream before restarting, even on consecutive taps.
  Future<void> _playAndroid(LearningCue cue) async {
    if (_gap.isRunning &&
        _gap.elapsedMilliseconds < 65 &&
        (cue == LearningCue.navigate || cue == LearningCue.select)) {
      return;
    }
    var player = _cache[cue];
    if (player == null) {
      player = AudioPlayer();
      try {
        await player.setAudioContext(_context);
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(.62);
        await player.setSource(AssetSource('audio/feedback/${cue.name}.wav'));
        _cache[cue] = player;
      } catch (_) {
        player.dispose().ignore();
        rethrow;
      }
    }
    await _last?.stop();
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _last = player;
    await player.resume();
    _gap
      ..reset()
      ..start();
  }

  static Future<void> _playAsset(LearningCue cue) async {
    final player = AudioPlayer();
    try {
      final done = Completer<void>();
      player.onPlayerComplete.take(1).listen((_) => done.complete());
      await player.play(
        AssetSource('audio/feedback/${cue.name}.wav'),
        volume: 0.5,
        ctx: _context,
      );
      await done.future.timeout(const Duration(seconds: 2), onTimeout: () {});
    } finally {
      await player.dispose();
    }
  }
}
