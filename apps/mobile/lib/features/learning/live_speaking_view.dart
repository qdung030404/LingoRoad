import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../speaking/recording_waveform.dart';
import '../speaking/speaking_controller.dart';
import '../speaking/speaking_recorder.dart';
import '../speaking/speaking_pages.dart'
    show SpeakingHistoryPage, SpeakingResult, SpeakingSubmissionReviewHeader;
import '../speaking/speaking_repository.dart';
import 'learning_widgets.dart';
import 'sample_audio.dart';

/// The speaking practice layout backed by real submissions for signed-in users.
class LiveSpeakingView extends StatefulWidget {
  const LiveSpeakingView({super.key, required this.controller});
  final SpeakingController controller;
  @override
  State<LiveSpeakingView> createState() => _LiveSpeakingViewState();
}

class _LiveSpeakingViewState extends State<LiveSpeakingView>
    with WidgetsBindingObserver {
  SpeakingController get c => widget.controller;
  final player = AudioPlayer();
  late final amplitudes = c.recorder.amplitudes;
  final subscriptions = <StreamSubscription<Object?>>[];
  bool playing = false;
  Duration position = Duration.zero, duration = Duration.zero;
  String? _durationAudioPath;
  int get index {
    final found = c.prompts.indexWhere((p) => p['id'] == c.prompt?['id']);
    return found < 0 ? 0 : found;
  }

  int get total => c.prompts.length;
  bool get feedback => c.status == 'SUCCEEDED' && c.result != null;
  int? get gameStars {
    final score = c.result?['overall'];
    if (score is! num || !score.isFinite) return null;
    if (score >= 90) return 3;
    if (score >= 80) return 2;
    if (score >= 60) return 1;
    return 0;
  }

  bool get locked => c.busy || c.recording || c.processing || !c.active;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(player.setReleaseMode(ReleaseMode.stop));
    subscriptions.add(
      player.onPlayerStateChanged.listen((state) {
        if (mounted) setState(() => playing = state == PlayerState.playing);
      }),
    );
    subscriptions.add(
      player.onPositionChanged.listen((value) {
        if (mounted && player.state != PlayerState.completed) {
          setState(() => position = value);
        }
      }),
    );
    subscriptions.add(
      player.onDurationChanged.listen((value) {
        if (mounted && value > Duration.zero) {
          setState(() => duration = value);
        }
      }),
    );
    subscriptions.add(
      player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            playing = false;
            position = Duration.zero;
          });
        }
      }),
    );
    c.addListener(_syncAudioDuration);
    _syncAudioDuration();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await c.initialize();
      if (!mounted || !c.active || c.prompts.isEmpty) return;
      if (c.prompt == null) await c.select(c.prompts.first);
      if (c.submission != null) await c.check();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(player.stop());
      unawaited(c.stop());
    } else if (c.submission != null) {
      unawaited(c.check());
    }
  }

  void _syncAudioDuration() {
    final path = c.audioPath;
    if (path == _durationAudioPath) return;
    _durationAudioPath = path;
    if (path == null) {
      position = Duration.zero;
      duration = Duration.zero;
      return;
    }
    position = Duration.zero;
    duration = c.seconds > 0 ? Duration(seconds: c.seconds) : Duration.zero;
    unawaited(
      readSpeakingWavDuration(path).then((measured) {
        if (!mounted || c.audioPath != path) return;
        if (measured != null && measured > Duration.zero && measured != duration) {
          setState(() => duration = measured);
        }
      }),
    );
  }

  @override
  void dispose() {
    c.removeListener(_syncAudioDuration);
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(player.dispose());
    unawaited(c.endSession());
    super.dispose();
  }

  Future<void> record() async {
    await player.stop();
    _durationAudioPath = null;
    position = duration = Duration.zero;
    await c.start();
  }

  Future<void> play() async {
    final path = c.audioPath;
    if (path == null) return;
    try {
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
        }
        await player.play(DeviceFileSource(path));
      }
    } catch (_) {
      if (mounted) {
        previewMessage(
          context,
          context.tr('learning.speaking.playRecordingFailed'),
        );
      }
    }
  }

  Future<void> submit() async {
    await player.stop();
    await c.send(newAttempt: c.terminal);
  }

  Future<void> move(int offset) async {
    if (locked) return;
    await player.stop();
    final target = index + offset;
    if (target >= total) {
      await c.finishPractice();
      if (mounted) Navigator.pop(context);
      return;
    }
    if (target >= 0) {
      if (c.mode == 'TONGUE_TWISTER') {
        try {
          await c.refreshGameProgress();
        } catch (_) {
          if (mounted) {
            previewMessage(
              context,
              context.tr('learning.speaking.loadProgressFailed'),
            );
          }
          return;
        }
        if (!c.gameProgress.any(
          (item) =>
              item['id'] == c.prompts[target]['id'] && item['unlocked'] == true,
        )) {
          if (mounted) {
            previewMessage(
              context,
              context.tr('learning.speaking.tongueTwisterUnlockHint'),
            );
          }
          return;
        }
      }
      await c.select(c.prompts[target]);
    }
  }

  String? get sample {
    if (c.prompt?['sampleAsset'] is String) {
      return c.prompt!['sampleAsset'] as String;
    }
    const sentences = [
      'I have lived here for five years',
      'My name is Anna',
      'I am a student from Hanoi',
    ];
    final found = sentences.indexOf(c.sentence);
    return found < 0 ? null : 'speak${found + 1}';
  }

  String time(Duration value, {bool roundUp = false}) {
    final totalSeconds = roundUp && value.inMilliseconds > 0
        ? (value.inMilliseconds / 1000).round().clamp(1, 3600)
        : value.inSeconds;
    return '${(totalSeconds ~/ 60).toString().padLeft(2, '0')}:${(totalSeconds % 60).toString().padLeft(2, '0')}';
  }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) => PopScope(
      canPop: !c.busy,
      child: FigmaPage(
        titleStyle: designHeading(18),
        title: context.tr('learning.speaking.title'),
        leading: IconButton(
          tooltip: context.tr('learning.speaking.backTooltip'),
          onPressed: c.busy ? null : () => Navigator.pop(context),
          icon: const Icon(Icons.chevron_left),
        ),
        trailing: IconButton(
          tooltip: context.tr('learning.speaking.historyTooltip'),
          icon: const Icon(Icons.history),
          onPressed: locked
              ? null
              : () => previewPush(
                  context,
                  SpeakingHistoryPage(controller: c, mode: c.mode),
                ),
        ),
        bottom: total == 0
            ? null
            : feedback
            ? CustomAppButton(
                text: index == total - 1
                    ? context.tr('learning.speaking.finish')
                    : context.tr('learning.speaking.nextSentence'),
                onPressed: locked ? null : () => move(1),
                borderRadius: AppRadius.tagRadius,
              )
            : PreviewToolbar(
                index: index,
                total: total,
                onBack: locked || index == 0 ? null : () => move(-1),
                onNext: locked || !c.enabled || c.serviceUnavailable
                    ? null
                    : c.audioPath == null
                    ? record
                    : submit,
                nextLabel: c.busy || c.processing
                    ? context.tr('learning.speaking.grading')
                    : c.audioPath == null
                    ? context.tr('learning.speaking.start')
                    : c.terminal
                    ? context.tr('learning.speaking.submitNewAttempt')
                    : context.tr('learning.speaking.submitRecording'),
              ),
        child: total == 0
            ? Center(
                child: c.busy
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            c.error ??
                                context.tr('learning.speaking.noPrompts'),
                          ),
                          TextButton(
                            onPressed: c.initialized
                                ? c.loadPrompts
                                : c.initialize,
                            child: Text(context.tr('learning.speaking.retry')),
                          ),
                        ],
                      ),
              )
            : feedback
            ? result(context)
            : LayoutBuilder(
                builder: (context, bounds) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: bounds.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: AppSpacing.allMd,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PreviewProgress(
                              index: index,
                              total: total,
                              label: c.isPictureDescription
                                  ? context.tr(
                                      'learning.speaking.pictureProgress',
                                      args: {'index': index + 1, 'total': total},
                                    )
                                  : c.isTopic
                                  ? context.tr(
                                      'learning.speaking.topicProgress',
                                      args: {'index': index + 1, 'total': total},
                                    )
                                  : context.tr(
                                      'learning.speaking.sentenceProgress',
                                      args: {'index': index + 1, 'total': total},
                                    ),
                            ),
                            if (c.promptImageUrl case final String pictureUrl) ...[
                              FigmaCard(
                                padding: AppSpacing.all12,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    InkWell(
                                      key: const ValueKey(
                                        'speaking-picture-preview',
                                      ),
                                      borderRadius: AppRadius.cardSm,
                                      onTap: () => showZoomableIllustrationDialog(
                                        context,
                                        imageUrl: pictureUrl,
                                        title: c.prompt?['title']?.toString() ??
                                            context.tr(
                                              'learning.speaking.observePictureTitle',
                                            ),
                                        caption: c.sentence,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: AppRadius.cardSm,
                                        child: AspectRatio(
                                          aspectRatio: 4 / 3,
                                          child: LearningMediaImage(
                                            imageUrl: pictureUrl,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            semanticLabel:
                                                c.prompt?['title']?.toString() ??
                                                context.tr(
                                                  'learning.speaking.pictureSemantic',
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    AppSpacing.gapH8,
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.zoom_in_rounded,
                                          size: 16,
                                          color: AppColors.primary700,
                                        ),
                                        AppSpacing.gapW6,
                                        Text(
                                          context.tr(
                                            'learning.speaking.tapToZoomPicture',
                                          ),
                                          style: designText(
                                            13,
                                            weight: FontWeight.w500,
                                            color: AppColors.primary700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              AppSpacing.gapH12,
                            ],
                            FigmaCard(
                              child: Text(
                                c.sentence,
                                textAlign: TextAlign.center,
                                style: designHeading(
                                  c.isPictureDescription
                                      ? 20
                                      : c.isFreeSpeech
                                      ? 28
                                      : 32,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            if (c.isFreeSpeech && c.prompt?['hints'] is List) ...[
                              AppSpacing.gapH12,
                              FigmaCard(
                                padding: AppSpacing.allMd,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    learningHeading(
                                      context.tr(
                                        'learning.speaking.suggestedQuestions',
                                      ),
                                      size: 18,
                                    ),
                                    for (final hint
                                        in c.prompt!['hints'] as List)
                                      Padding(
                                        padding: AppSpacing.top8,
                                        child: learningBody(
                                          '• $hint',
                                          size: 15,
                                        ),
                                      ),
                                    const Divider(
                                      height: 24,
                                      color: AppColors.grey100,
                                    ),
                                    learningBody(
                                      context.tr(
                                        'learning.speaking.freeSpeechDurationHint',
                                      ),
                                      size: 13,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            AppSpacing.gapH12,
                            if (!c.recording &&
                                c.audioPath == null &&
                                sample != null)
                              Center(
                                child: SampleAudio(
                                  key: ValueKey('sample-$index'),
                                  asset: sample!,
                                ),
                              ),
                            if (c.audioPath != null) ...[
                              LearningCard(
                                children: [
                                  learningHeading(
                                    context.tr(
                                      'learning.speaking.yourRecording',
                                    ),
                                    size: 18,
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        key: const Key('speakingPlayback'),
                                        tooltip: context.tr(
                                          'learning.speaking.playYourRecording',
                                        ),
                                        onPressed: c.busy ? null : play,
                                        icon: playing
                                            ? const Icon(Icons.pause)
                                            : const FigmaAsset(
                                                'speaking-recorded/imgVuesaxLinearPlay',
                                                size: 20,
                                              ),
                                      ),
                                      AppSpacing.gapW12,
                                      Expanded(
                                        child: Column(
                                          children: [
                                            LinearProgressIndicator(
                                              value:
                                                  duration.inMilliseconds == 0
                                                  ? 0
                                                  : (position.inMilliseconds /
                                                            duration
                                                                .inMilliseconds)
                                                        .clamp(0, 1),
                                              minHeight: 4,
                                              color: AppColors.primary500,
                                              backgroundColor:
                                                  AppColors.grey200,
                                            ),
                                            AppSpacing.gapH8,
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  time(position),
                                                  style: designText(
                                                    12,
                                                    color: AppColors.grey600,
                                                  ),
                                                ),
                                                Text(
                                                  time(
                                                    duration,
                                                    roundUp: true,
                                                  ),
                                                  style: designText(
                                                    12,
                                                    color: AppColors.grey600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    onPressed: locked ? null : record,
                                    icon: const Icon(Icons.mic_none, size: 20),
                                    label: Text(
                                      context.tr(
                                        'learning.speaking.rerecord',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (c.busy || c.processing) ...[
                              AppSpacing.gapH24,
                              LearningCard(
                                children: [
                                  Row(
                                    children: [
                                      const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 3,
                                        ),
                                      ),
                                      AppSpacing.gapW16,
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              context.tr(
                                                'learning.speaking.gradingTitle',
                                              ),
                                              style: designHeading(18),
                                            ),
                                            AppSpacing.gapH8,
                                            Text(
                                              context.tr(
                                                'learning.speaking.gradingBody',
                                              ),
                                              style: designText(
                                                14,
                                                height: 1.5,
                                                color: AppColors.grey800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                            if (c.error != null) ...[
                              AppSpacing.gapH12,
                              learningBody(c.error!),
                            ],
                            if (c.status == 'FAILED' ||
                                c.status == 'UNKNOWN') ...[
                              AppSpacing.gapH16,
                              learningBody(
                                speakingErrorMessage(
                                  c.submission?['errorCode']?.toString(),
                                ),
                              ),
                              TextButton(
                                onPressed: c.checking ? null : c.check,
                                child: Text(
                                  context.tr('learning.speaking.checkStatus'),
                                ),
                              ),
                            ],
                            const Spacer(flex: 2),
                            AppSpacing.gapH32,
                            if (c.audioPath == null &&
                                !c.busy &&
                                !c.processing) ...[
                              if (c.recording) ...[
                                RecordingWaveform(amplitudes: amplitudes),
                                AppSpacing.gapH24,
                                Center(
                                  child: Text(
                                    context.tr(
                                      'learning.speaking.recordingTimer',
                                      args: {
                                        'seconds': c.seconds.toString().padLeft(
                                          2,
                                          '0',
                                        ),
                                        'maxSeconds': c.maxSeconds,
                                      },
                                    ),
                                    style: designText(
                                      14,
                                      color: AppColors.primary700,
                                    ),
                                  ),
                                ),
                                AppSpacing.gapH16,
                              ],
                              Center(
                                child: Tooltip(
                                  message: c.recording
                                      ? context.tr(
                                          'learning.speaking.stopRecordingTooltip',
                                        )
                                      : context.tr(
                                          'learning.speaking.startRecordingTooltip',
                                        ),
                                  child: InkWell(
                                    key: const Key('previewRecord'),
                                    onTap: !c.active || !c.enabled
                                        ? null
                                        : c.recording
                                        ? c.stop
                                        : record,
                                    borderRadius: AppRadius.buttonRadius,
                                    child: AnimatedContainer(
                                      duration:
                                          MediaQuery.disableAnimationsOf(
                                            context,
                                          )
                                          ? Duration.zero
                                          : const Duration(milliseconds: 180),
                                      width: 96,
                                      height: 96,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: c.recording
                                            ? AppColors.primary700
                                            : AppColors.white,
                                        boxShadow: c.recording
                                            ? AppShadows.recordingRing
                                            : const [],
                                        border: AppBorders.solid(c.recording
                                              ? AppColors.primary700
                                              : AppColors.grey900, width: 2),
                                      ),
                                      child: c.recording
                                          ? const Icon(
                                              Icons.stop_rounded,
                                              size: 40,
                                              color: AppColors.white,
                                            )
                                          : const FigmaAsset(
                                              'speaking/imgVuesaxOutlineMicrophone2',
                                              size: 32,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              AppSpacing.gapH24,
                              Text(
                                c.recording
                                    ? context.tr('learning.speaking.tapToStop')
                                    : context.tr('learning.speaking.tapToRecord'),
                                textAlign: TextAlign.center,
                                style: designText(
                                  c.recording ? 20 : 24,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const Spacer(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );
  Widget result(BuildContext context) => ListView(
    padding: AppSpacing.allMd,
    children: [
      if (c.mode != 'TONGUE_TWISTER' && c.submission != null)
        SpeakingSubmissionReviewHeader(submission: c.submission!),
      PreviewProgress(
        index: index,
        total: total,
        label: context.tr(
          'learning.speaking.reviewSentenceProgress',
          args: {'index': index + 1, 'total': total},
        ),
      ),
      AppSpacing.gapH16,
      if (c.mode == 'TONGUE_TWISTER') ...[
        LearningCard(
          children: [
            learningHeading(
              gameStars == null
                  ? context.tr('learning.speaking.notEnoughStarData')
                  : context.tr(
                      'learning.speaking.starsCount',
                      args: {'count': gameStars},
                    ),
            ),
            learningBody(
              c.result?['overall'] is num &&
                      (c.result!['overall'] as num) >= 60 &&
                      (c.result?['completeness'] as num? ?? 0) >= 80
                  ? context.tr('learning.speaking.levelPassedHint')
                  : context.tr('learning.speaking.levelUnlockHint'),
            ),
          ],
        ),
        AppSpacing.gapH12,
      ],
      SpeakingResult(
        result: c.result!,
        repository: c.repository,
        submissionId: c.submission?['id'] as String?,
        referenceText: c.sentence,
        audioPath: c.resultAudioPath(c.submission?['id'] as String?),
        isCurrent: () => c.active,
      ),
      AppSpacing.gapH16,
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: locked ? null : () => c.select(c.prompt!),
        icon: const Icon(Icons.replay),
        label: Text(context.tr('learning.speaking.practiceAgain')),
      ),
    ],
  );
}
