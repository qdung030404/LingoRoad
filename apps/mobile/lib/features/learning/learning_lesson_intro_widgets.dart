part of 'learning_lesson_intro_page.dart';

class _LessonCoverHeroBackdrop extends StatelessWidget {
  const _LessonCoverHeroBackdrop({
    required this.imageKey,
    required this.coverImageUrl,
    required this.photoHeight,
  });

  final Key imageKey;
  final String coverImageUrl;
  final double photoHeight;

  static const double _dissolveHeight = 190;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: photoHeight + _dissolveHeight - 1,
    width: double.infinity,
    child: Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: photoHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              LearningMediaImage(
                key: imageKey,
                imageUrl: coverImageUrl,
                width: double.infinity,
                height: photoHeight,
                fit: BoxFit.cover,
                semanticLabel: context.tr('learning.intro.coverSemanticLabel'),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.forestInk48,
                      AppColors.forestInk04,
                      AppColors.emeraldGlass24,
                      AppColors.emeraldGlass74Alt,
                      AppColors.emeraldGlass95,
                      AppColors.emeraldDeep550,
                    ],
                    stops: [0.0, 0.24, 0.48, 0.70, 0.88, 1.0],
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: photoHeight - 1,
          left: 0,
          right: 0,
          height: _dissolveHeight,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.emeraldDeep550,
                  AppColors.emeraldDeep350,
                  AppColors.emeraldSoft500,
                  AppColors.emeraldMint350,
                  AppColors.mint200,
                  AppColors.mint100,
                  AppColors.grey25,
                ],
                stops: [0.0, 0.20, 0.40, 0.58, 0.75, 0.89, 1.0],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LessonFallbackHeroBackdrop extends StatelessWidget {
  const _LessonFallbackHeroBackdrop();

  @override
  Widget build(BuildContext context) => const Stack(
    fit: StackFit.expand,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.emeraldDeep700,
              AppColors.emeraldDeep500,
              AppColors.emeraldDeep300,
              AppColors.emeraldSoft520,
              AppColors.emeraldMint340,
              AppColors.mint195,
              AppColors.mint100,
              AppColors.grey25,
            ],
            stops: [0.0, 0.24, 0.43, 0.57, 0.71, 0.84, 0.93, 1.0],
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.72, -0.82),
            radius: 0.72,
            colors: [AppColors.heroGlowMint21, AppColors.heroGlowMint00],
          ),
        ),
      ),
    ],
  );
}

/// Curriculum audio only: reopen paused at zero; no microphone or play counter.
class LearningAudio extends StatefulWidget {
  const LearningAudio({
    super.key,
    required this.url,
    this.onProgress,
    this.onStopped,
  });
  final String url;
  final VoidCallback? onProgress, onStopped;
  @override
  State<LearningAudio> createState() => _LearningAudioState();
}

class _LearningAudioState extends State<LearningAudio>
    with WidgetsBindingObserver {
  final player = AudioPlayer();
  final subscriptions = <StreamSubscription<dynamic>>[];
  Duration position = Duration.zero, duration = Duration.zero;
  bool busy = false, playing = false;
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    subscriptions.add(
      player.onPositionChanged.listen((p) {
        if (playing &&
            p > position &&
            p - position < const Duration(seconds: 3)) {
          widget.onProgress?.call();
        }
        if (mounted) setState(() => position = p);
      }),
    );
    subscriptions.add(
      player.onDurationChanged.listen((d) {
        if (mounted) setState(() => duration = d);
      }),
    );
    subscriptions.add(
      player.onPlayerStateChanged.listen((s) {
        if (s != PlayerState.playing) widget.onStopped?.call();
        if (mounted) setState(() => playing = s == PlayerState.playing);
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) player.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.onStopped?.call();
    for (final s in subscriptions) {
      s.cancel();
    }
    player.dispose();
    super.dispose();
  }

  Future<void> toggle() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (playing) {
        await player.pause();
      } else if (player.state == PlayerState.paused) {
        await player.resume();
      } else {
        await player.play(UrlSource(widget.url));
      }
      final d = await player.getDuration();
      if (mounted && d != null) setState(() => duration = d);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = context.tr('learning.intro.audioLoadFailed'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          IconButton(
            tooltip: playing
                ? context.tr('learning.intro.audioPause')
                : context.tr('learning.intro.audioPlay'),
            onPressed: busy ? null : toggle,
            icon: Icon(
              playing ? Icons.pause_circle : Icons.play_circle,
              size: 40,
              color: AppColors.grey900,
            ),
          ),
          Expanded(
            child: Slider(
              value: position.inMilliseconds.toDouble().clamp(
                0,
                duration.inMilliseconds.toDouble(),
              ),
              max: duration.inMilliseconds > 0
                  ? duration.inMilliseconds.toDouble()
                  : 1,
              onChanged: busy || duration == Duration.zero
                  ? null
                  : (value) async {
                      try {
                        await player.seek(
                          Duration(milliseconds: value.round()),
                        );
                      } catch (_) {
                        if (mounted) {
                          setState(
                            () => error = context.tr(
                              'learning.intro.audioSeekFailed',
                            ),
                          );
                        }
                      }
                    },
            ),
          ),
          Text(
            '${position.inSeconds}s / ${duration.inSeconds}s',
            style: designText(12),
          ),
        ],
      ),
      if (error != null) Text(error!, style: designText(12)),
    ],
  );
}
