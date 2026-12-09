import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../common.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/figma_widgets.dart' show designText;

class AudioControls extends StatefulWidget {
  const AudioControls({super.key, required this.url});
  final String url;
  @override
  State<AudioControls> createState() => _AudioControlsState();
}

class _AudioControlsState extends State<AudioControls>
    with WidgetsBindingObserver {
  final player = AudioPlayer();
  StreamSubscription<PlayerState>? subscription;
  StreamSubscription<Duration>? positionSubscription, durationSubscription;
  Duration position = Duration.zero, duration = Duration.zero;
  bool playing = false;
  bool loading = false;
  bool loaded = false;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    subscription = player.onPlayerStateChanged.listen(
      (state) {
        if (mounted) setState(() => playing = state == PlayerState.playing);
      },
      onError: (Object _) {
        if (mounted) {
          setState(() {
            loading = false;
            error = 'Không phát được audio. Hãy thử lại.';
          });
        }
      },
    );
    positionSubscription = player.onPositionChanged.listen((value) {
      if (mounted) setState(() => position = value);
    });
    durationSubscription = player.onDurationChanged.listen((value) {
      if (mounted) setState(() => duration = value);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(player.pause());
  }

  Future<void> play({bool replay = false}) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (replay) await player.stop();
      if (playing && !replay) {
        await player.pause();
      } else if (loaded && !replay && player.state == PlayerState.paused) {
        await player.resume();
      } else {
        await player
            .play(UrlSource(widget.url))
            .timeout(const Duration(seconds: 15));
        loaded = true;
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Không tải được audio. Kiểm tra kết nối và thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(subscription?.cancel());
    unawaited(positionSubscription?.cancel());
    unawaited(durationSubscription?.cancel());
    unawaited(player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AssessmentSurfaceCard(
          padding: AppSpacing.all14,
          borderColor: playing ? AppColors.primary200 : AppColors.grey100,
          borderWidth: playing ? 1.4 : 1.0,
          child: Row(
            children: [
              SizedBox(
                width: 46,
                height: 46,
                child: IconButton(
                  tooltip: playing ? 'Tạm dừng' : 'Nghe audio',
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    backgroundColor: playing
                        ? AppColors.primary700
                        : AppColors.mint95,
                    foregroundColor: playing
                        ? AppColors.white
                        : AppColors.primary700,
                    shape: const CircleBorder(),
                    side: AppBorders.side(
                      playing ? AppColors.primary700 : AppColors.mint220,
                    ),
                  ),
                  onPressed: loading ? null : play,
                  icon: loading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: playing
                                ? AppColors.white
                                : AppColors.primary700,
                          ),
                        )
                      : Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 24,
                        ),
                ),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.headphones_rounded,
                          size: 14,
                          color: playing
                              ? AppColors.primary700
                              : AppColors.grey600,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            playing ? 'Đang phát audio' : 'Nhấn để nghe audio',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              12.5,
                              weight: FontWeight.w600,
                              color: playing
                                  ? AppColors.primary700
                                  : AppColors.grey800,
                            ),
                          ),
                        ),
                        AppSpacing.gapW8,
                        Text(
                          '${_time(position)} / ${_time(duration)}',
                          style: designText(
                            11.5,
                            weight: FontWeight.w600,
                            color: AppColors.grey600,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.gapH8,
                    ClipRRect(
                      borderRadius: AppRadius.pill,
                      child: LinearProgressIndicator(
                        key: const Key('audioProgress'),
                        minHeight: 6,
                        value: progress,
                        color: AppColors.primary600,
                        backgroundColor: AppColors.mint150,
                        semanticsLabel:
                            'Tiến độ audio, ${_time(position)} trên ${_time(duration)}',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (loaded && !playing)
          Padding(
            padding: AppSpacing.top6,
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: loading ? null : () => play(replay: true),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary700,
                  padding: AppSpacing.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.replay_rounded, size: 16),
                label: Text(
                  'Nghe lại từ đầu',
                  style: designText(
                    13,
                    weight: FontWeight.w600,
                    color: AppColors.primary700,
                  ),
                ),
              ),
            ),
          ),
        if (error != null) ...[
          AppSpacing.gapH8,
          ErrorNotice(error!, onRetry: () => play(replay: true)),
        ],
      ],
    );
  }

  String _time(Duration value) =>
      '${value.inMinutes.toString().padLeft(2, '0')}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';
}
