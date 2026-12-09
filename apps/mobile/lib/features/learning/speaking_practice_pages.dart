import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../speaking/speaking_controller.dart';
import 'learning_widgets.dart';
import 'live_speaking_view.dart';
import 'preview_model.dart';
import 'preview_waveform.dart';
import 'sample_audio.dart';

Widget speakingSurface(Widget child, SpeakingController? speaking) =>
    speaking == null ? PreviewSurface(child: child) : child;

Widget previewFlag(BuildContext context) => IconButton(
  tooltip: context.tr('learning.speaking.reportIssueTooltip'),
  onPressed: () => previewMessage(
    context,
    context.tr('learning.speaking.sampleReportNotSent'),
  ),
  icon: const FigmaAsset('speaking/imgVuesaxLinearFlag'),
);

class MicrophonePreviewPage extends StatelessWidget {
  const MicrophonePreviewPage({super.key, required this.model, this.speaking});
  final PreviewModel model;
  final SpeakingController? speaking;
  @override
  Widget build(BuildContext context) => AiTutorScreenPolicy(
    bottomClearance: 164,
    child: speakingSurface(
      FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.speaking.title'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomAppButton(
            text: speaking == null
                ? context.tr('learning.speaking.continueWithSample')
                : context.tr('learning.speaking.allowMicrophone'),
            onPressed: () async {
              final c = speaking;
              if (c != null) {
                if (!await c.recorder.hasPermission()) {
                  if (context.mounted) {
                    previewMessage(
                      context,
                      context.tr('learning.speaking.micPermissionDenied'),
                    );
                  }
                  return;
                }
                if (!c.active || !context.mounted) return;
                if (c.prompt == null && c.prompts.isNotEmpty) {
                  await c.select(c.prompts.first);
                }
              }
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute<void>(
                  settings: const RouteSettings(name: 'SpeakingPreviewPage'),
                  builder: (_) =>
                      SpeakingPreviewPage(model: model, speaking: speaking),
                ),
              );
            },
          ),
          AppSpacing.gapH16,
          CustomAppButton(
            text: context.tr('learning.speaking.notConvenientNow'),
            isSecondary: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      child: ListView(
        padding: AppSpacing.symmetric(horizontal: 24, vertical: 80),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                border: AppBorders.solid(AppColors.grey200, width: 2),
              ),
              child: const FigmaAsset(
                'microphone/imgVuesaxOutlineMicrophone2',
                size: 32,
              ),
            ),
          ),
          AppSpacing.gapH24,
          Text(
            context.tr('learning.speaking.micPermissionHeadline'),
            textAlign: TextAlign.center,
            style: designHeading(24),
          ),
          AppSpacing.gapH28,
          Text(
            speaking == null
                ? context.tr('learning.speaking.micPreviewSubtitle')
                : context.tr('learning.speaking.micLiveSubtitle'),
            textAlign: TextAlign.center,
            style: designText(18, color: AppColors.grey800, height: 1.5),
          ),
          AppSpacing.gapH24,
          for (final s in [
            speaking == null
                ? context.tr('learning.speaking.micBullet1Preview')
                : context.tr('learning.speaking.micBullet1Live'),
            speaking == null
                ? context.tr('learning.speaking.micBullet2Preview')
                : context.tr('learning.speaking.micBullet2Live'),
          ])
            Padding(
              padding: AppSpacing.bottom12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FigmaAsset('microphone/imgCheck', size: 20),
                  AppSpacing.gapW12,
                  Expanded(child: learningBody(s, size: 18)),
                ],
              ),
            ),
        ],
      ),
      ),
      speaking,
    ),
  );
}

enum _SpeakingStage { ready, recording, recorded, feedback }

class SpeakingPreviewPage extends StatefulWidget {
  const SpeakingPreviewPage({super.key, required this.model, this.speaking});
  final PreviewModel model;
  final SpeakingController? speaking;
  @override
  State<SpeakingPreviewPage> createState() => _SpeakingPreviewPageState();
}

class _SpeakingPreviewPageState extends State<SpeakingPreviewPage>
    with WidgetsBindingObserver {
  int index = 0, seconds = 0;
  _SpeakingStage stage = _SpeakingStage.ready;
  Timer? timer;
  static const prompts = [
    'I have lived here for five years',
    'My name is Anna',
    'I am a student from Hanoi',
    'Describe your daily routine',
    'Talk about your hobbies',
  ];
  String get transcript => index == 3
      ? 'I wake up at seven. Then I go to work by bus'
      : index == 4
      ? 'I like reading books and listening to music.'
      : prompts[index];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed && stage == _SpeakingStage.recording) {
      stop();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void record() {
    timer?.cancel();
    setState(() {
      stage = _SpeakingStage.recording;
      seconds = 0;
    });
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => seconds++);
      if (seconds >= 30) stop();
    });
  }

  void stop() {
    timer?.cancel();
    if (mounted) setState(() => stage = _SpeakingStage.recorded);
  }

  Future<void> next() async {
    if (stage == _SpeakingStage.recording) stop();
    if (stage == _SpeakingStage.recorded) {
      setState(() => stage = _SpeakingStage.feedback);
      return;
    }
    if (index < 4) {
      setState(() {
        index++;
        seconds = 0;
        stage = _SpeakingStage.ready;
      });
    } else {
      await widget.model.finish('speaking');
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.speaking;
    if (c != null) {
      return AnimatedBuilder(
        animation: c,
        builder: (context, child) => AiTutorScreenPolicy(
          visible: !(c.recording || c.busy),
          bottomClearance: 96,
          child: child!,
        ),
        child: LiveSpeakingView(controller: c),
      );
    }
    return AiTutorScreenPolicy(
      visible: stage != _SpeakingStage.recording,
      bottomClearance: 96,
      child: PreviewSurface(
          child: FigmaPage(
            titleStyle: designHeading(18),
            title: context.tr('learning.speaking.title'),
            trailing: previewFlag(context),
            bottom: stage == _SpeakingStage.feedback
                ? CustomAppButton(
                    text: index == 4
                        ? context.tr('learning.speaking.finish')
                        : context.tr('learning.speaking.nextSentence'),
                    onPressed: next,
                    borderRadius: AppRadius.tagRadius,
                  )
                : PreviewToolbar(
                    index: index,
                    total: 5,
                    onBack: index == 0 || stage == _SpeakingStage.recording
                        ? null
                        : () => setState(() {
                            index--;
                            stage = _SpeakingStage.ready;
                          }),
                    onNext: stage == _SpeakingStage.recording
                        ? null
                        : (index >= 3 && stage == _SpeakingStage.ready
                              ? record
                              : next),
                    nextLabel: index >= 3 && stage == _SpeakingStage.ready
                        ? context.tr('learning.speaking.start')
                        : context.tr('learning.speaking.next'),
                  ),
            child: stage == _SpeakingStage.feedback
                ? feedback(context)
                : LayoutBuilder(
                    builder: (context, bounds) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: bounds.maxHeight,
                        ),
                        child: IntrinsicHeight(
                          child: Padding(
                            padding: AppSpacing.allMd,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                PreviewProgress(
                                  index: index,
                                  total: 5,
                                  label: context.tr(
                                    'learning.speaking.sentenceProgress',
                                    args: {'index': index + 1, 'total': 5},
                                  ),
                                ),
                                FigmaCard(
                                  child: Text(
                                    prompts[index],
                                    textAlign: TextAlign.center,
                                    style: designHeading(32, height: 1),
                                  ),
                                ),
                                AppSpacing.gapH12,
                                if (index < 3 && stage == _SpeakingStage.ready)
                                  Center(
                                    child: SampleAudio(
                                      key: ValueKey('sample-$index'),
                                      asset: 'speak${index + 1}',
                                    ),
                                  ),
                                if (index >= 3 &&
                                    stage != _SpeakingStage.recorded) ...[
                                  AppSpacing.gapH24,
                                  Center(
                                    child: _PreparationClock(
                                      recording:
                                          stage == _SpeakingStage.recording,
                                      seconds: seconds,
                                    ),
                                  ),
                                  if (stage == _SpeakingStage.ready) ...[
                                    AppSpacing.gapH24,
                                    learningHeading(
                                      context.tr(
                                        'learning.speaking.wordSuggestions',
                                      ),
                                      size: 18,
                                    ),
                                    AppSpacing.gapH12,
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final t in [
                                          'wake up',
                                          'go to work',
                                          'in the evening',
                                        ])
                                          LearningPill(t),
                                      ],
                                    ),
                                    AppSpacing.gapH12,
                                    learningBody(
                                      context.tr(
                                        'learning.speaking.structureHint',
                                      ),
                                    ),
                                  ],
                                ],
                                if (stage == _SpeakingStage.recorded) ...[
                                  AppSpacing.gapH12,
                                  LearningCard(
                                    children: [
                                      learningHeading(
                                        context.tr(
                                          'learning.speaking.sampleRecording',
                                        ),
                                        size: 18,
                                      ),
                                      SampleAudio(
                                        key: ValueKey('record-$index'),
                                        asset: 'speak${index + 1}',
                                        player: true,
                                      ),
                                      TextButton(
                                        onPressed: record,
                                        child: Text(
                                          context.tr(
                                            'learning.speaking.rerecord',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  learningBody(
                                    context.tr(
                                      'learning.speaking.sampleRecordingNote',
                                    ),
                                    size: 12,
                                  ),
                                ],
                                const Spacer(),
                                AppSpacing.gapH32,
                                if (stage != _SpeakingStage.recorded &&
                                    !(index >= 3 &&
                                        stage == _SpeakingStage.ready)) ...[
                                  if (stage == _SpeakingStage.recording) ...[
                                    const PreviewWaveform(),
                                    AppSpacing.gapH24,
                                  ],
                                  Center(
                                    child: Tooltip(
                                      message: stage == _SpeakingStage.recording
                                          ? context.tr(
                                              'learning.speaking.stopSimulationTooltip',
                                            )
                                          : context.tr(
                                              'learning.speaking.startSimulationTooltip',
                                            ),
                                      child: InkWell(
                                        key: const Key('previewRecord'),
                                        onTap: stage == _SpeakingStage.recording
                                            ? stop
                                            : record,
                                        borderRadius: AppRadius.buttonRadius,
                                        child: Container(
                                          width: 96,
                                          height: 96,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color:
                                                stage ==
                                                    _SpeakingStage.recording
                                                ? AppColors.grey900
                                                : AppColors.white,
                                            border: AppBorders.solid(AppColors.grey900, width: 2),
                                          ),
                                          child: FigmaAsset(
                                            stage == _SpeakingStage.recording
                                                ? 'speaking-recording/imgVuesaxOutlinePause'
                                                : 'speaking/imgVuesaxOutlineMicrophone2',
                                            size:
                                                stage ==
                                                    _SpeakingStage.recording
                                                ? 40
                                                : 32,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  AppSpacing.gapH24,
                                  Text(
                                    stage == _SpeakingStage.recording
                                        ? context.tr(
                                            'learning.speaking.tapToStop',
                                          )
                                        : context.tr(
                                            'learning.speaking.tapToRecord',
                                          ),
                                    textAlign: TextAlign.center,
                                    style: designText(
                                      stage == _SpeakingStage.recording
                                          ? 20
                                          : 24,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  AppSpacing.gapH4,
                                  if (stage == _SpeakingStage.ready)
                                    TextButton(
                                      onPressed: next,
                                      child: Text(
                                        context.tr(
                                          'learning.speaking.notConvenientNow',
                                        ),
                                        style: designText(
                                          18,
                                          color: AppColors.error180,
                                        ),
                                      ),
                                    ),
                                ],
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
  }
  Widget feedback(BuildContext context) => ListView(
    padding: AppSpacing.allMd,
    children: [
      PreviewProgress(
        index: index,
        total: 5,
        label: context.tr(
          'learning.speaking.reviewSentenceProgress',
          args: {'index': index + 1, 'total': 5},
        ),
      ),
      LearningCard(
        children: [
          learningHeading(
            context.tr('learning.speaking.whatWeHeard'),
            size: 24,
          ),
          Text(
            transcript,
            style: designText(18, color: AppColors.grey800, height: 1.5),
          ),
          SampleAudio(
            key: ValueKey('feedback-$index'),
            asset: 'speak${index + 1}',
            player: true,
          ),
        ],
      ),
      AppSpacing.gapH24,
      FeedbackRow(title: context.tr('learning.speaking.feedbackOnTopic')),
      FeedbackRow(
        title: context.tr('learning.speaking.feedbackTwoIdeas'),
        detail: context.tr('learning.speaking.feedbackTwoIdeasDetail'),
      ),
      FeedbackRow(
        title: context.tr('learning.speaking.feedbackConnectors'),
        detail: context.tr('learning.speaking.feedbackConnectorsDetail'),
        warning: true,
      ),
      AppSpacing.gapH12,
      learningBody(
        context.tr('learning.speaking.sampleFeedbackDisclaimer'),
        size: 16,
      ),
    ],
  );
}

class _PreparationClock extends StatelessWidget {
  const _PreparationClock({this.recording = false, this.seconds = 0});
  final bool recording;
  final int seconds;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 140,
    height: 140,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          left: -3,
          top: -3,
          child: FigmaAsset(
            'speaking-prompt/imgEllipse',
            width: 146,
            height: 146,
          ),
        ),
        Positioned(
          left: -3,
          top: -3,
          child: Transform.flip(
            flipX: true,
            child: const FigmaAsset(
              'speaking-prompt/imgEllipse1',
              width: 73,
              height: 146,
            ),
          ),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                recording ? '0:${seconds.toString().padLeft(2, '0')}' : '0:12',
                style: designHeading(32, height: 1),
              ),
              AppSpacing.gapH4,
              Text(
                recording
                    ? context.tr(
                        'learning.speaking.remainingSeconds',
                        args: {'seconds': 30 - seconds},
                      )
                    : context.tr('learning.speaking.prepare'),
                style: designText(16, color: AppColors.grey800, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class FeedbackRow extends StatelessWidget {
  const FeedbackRow({
    super.key,
    required this.title,
    this.detail,
    this.warning = false,
    this.colored = false,
  });
  final String title;
  final String? detail;
  final bool warning, colored;
  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.fromLTRB(8, 16, 16, 16),
    decoration: BoxDecoration(
      border: Border(bottom: AppBorders.side(AppColors.grey500)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FigmaAsset(
          '${colored ? 'writing-result' : 'speaking-feedback'}/${warning ? 'imgVuesaxOutlineInfoCircle' : 'imgVuesaxOutlineTickCircle'}',
          size: 28,
        ),
        AppSpacing.gapW12,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: designText(16, weight: FontWeight.w500)),
              if (detail != null) ...[
                AppSpacing.gapH4,
                learningBody(detail!, size: 14),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
