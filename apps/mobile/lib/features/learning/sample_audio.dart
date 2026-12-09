import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';

/// Bundled synthetic examples, not a user's recording or microphone input.
class SampleAudio extends StatefulWidget {
  const SampleAudio({
    super.key,
    required this.asset,
    this.label,
    this.player = false,
    this.dark = false,
    this.minimal = false,
  });
  final String asset;
  final String? label;
  final bool player, dark, minimal;
  @override
  State<SampleAudio> createState() => _SampleAudioState();
}

class _SampleAudioState extends State<SampleAudio> with WidgetsBindingObserver {
  final audio = AudioPlayer();
  final subscriptions = <StreamSubscription<dynamic>>[];
  bool playing = false, busy = false;
  Duration position = Duration.zero, duration = Duration.zero;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    subscriptions.add(
      audio.onPlayerStateChanged.listen((s) {
        if (mounted) setState(() => playing = s == PlayerState.playing);
      }),
    );
    subscriptions.add(
      audio.onPositionChanged.listen((p) {
        if (mounted) setState(() => position = p);
      }),
    );
    subscriptions.add(
      audio.onDurationChanged.listen((d) {
        if (mounted) setState(() => duration = d);
      }),
    );
  }

  @override
  void didUpdateWidget(SampleAudio old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) {
      audio.stop();
      position = Duration.zero;
      duration = Duration.zero;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) audio.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in subscriptions) {
      s.cancel();
    }
    audio.dispose();
    super.dispose();
  }

  Future<void> toggle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (playing) {
        await audio.pause();
      } else if (audio.state == PlayerState.paused) {
        await audio.resume();
      } else {
        await audio.play(AssetSource('audio/preview/${widget.asset}.wav'));
      }
      final loadedDuration = await audio.getDuration();
      if (mounted && loadedDuration != null) {
        setState(() => duration = loadedDuration);
      }
    } catch (_) {
      if (mounted) {
        previewMessage(context, context.tr('learning.audio.samplePlayFailed'));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String time(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) {
    final effectiveLabel =
        widget.label ?? context.tr('learning.audio.listenSample');
    if (widget.minimal) {
      return IconButton(
        tooltip: playing
            ? context.tr('learning.audio.pauseSample')
            : effectiveLabel,
        onPressed: busy ? null : toggle,
        padding: AppSpacing.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        icon: playing
            ? const Icon(Icons.pause, size: 20, color: AppColors.warmBrown)
            : const FigmaAsset('srs/imgContainer6', size: 20),
      );
    }
    final icon = playing
        ? const FigmaAsset('listening-playing/imgVuesaxLinearPause', size: 20)
        : FigmaAsset(
            widget.player
                ? 'speaking-recorded/imgVuesaxLinearPlay'
                : 'speaking/imgVuesaxLinearVolumeHigh',
            size: 20,
          );
    final button = Tooltip(
      message: playing
          ? context.tr('learning.audio.pauseSample')
          : effectiveLabel,
      child: InkWell(
        onTap: busy ? null : toggle,
        borderRadius: AppRadius.buttonRadius,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.dark ? AppColors.grey900 : AppColors.white,
            border: AppBorders.outline,
          ),
          child: widget.dark
              ? const FigmaAsset(
                  'vocabulary-word/imgVuesaxLinearVolumeHigh',
                  size: 20,
                )
              : icon,
        ),
      ),
    );
    if (!widget.player) {
      if (widget.dark) return button;
      return Tooltip(
        message: playing
            ? context.tr('learning.audio.pauseSample')
            : effectiveLabel,
        child: Material(
          color: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.buttonRadius,
            side: AppBorders.outlineSide,
          ),
          child: InkWell(
            onTap: busy ? null : toggle,
            borderRadius: AppRadius.buttonRadius,
            child: Padding(
              padding: AppSpacing.symmetric(horizontal: 24, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  AppSpacing.gapW8,
                  Text(
                    effectiveLabel,
                    style: designText(16, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Row(
      children: [
        button,
        AppSpacing.gapW12,
        Expanded(
          child: Column(
            children: [
              LinearProgressIndicator(
                key: const Key('sampleAudioProgress'),
                value: duration.inMilliseconds == 0
                    ? 0
                    : (position.inMilliseconds / duration.inMilliseconds).clamp(
                        0,
                        1,
                      ),
                minHeight: 4,
                color: AppColors.primary500,
                backgroundColor: AppColors.grey200,
              ),
              AppSpacing.gapH8,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    time(position),
                    style: designText(12, color: AppColors.grey600),
                  ),
                  Text(
                    time(duration),
                    style: designText(12, color: AppColors.grey600),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
