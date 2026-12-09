import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../learning/learning_widgets.dart';
import 'speaking_controller.dart';
import 'speaking_history_list.dart';
import 'speaking_repository.dart';
import 'speaking_review_widgets.dart';
import 'speaking_assessment.dart';
import 'assessment_details.dart';
import 'conversation_review_audio.dart';

String speakingStatus(String status) => switch (status) {
  'CREATED' => AppLocalizations.current.tr('speaking.status.created'),
  'PROCESSING' => AppLocalizations.current.tr('speaking.status.processing'),
  'SUCCEEDED' => AppLocalizations.current.tr('speaking.status.succeeded'),
  'FAILED' => AppLocalizations.current.tr('speaking.status.failed'),
  'UNKNOWN' => AppLocalizations.current.tr('speaking.status.unknown'),
  _ => status,
};

String? _submissionMode(Json submission) {
  final prompt = submission['promptSnapshot'];
  final result = submission['result'];
  return (prompt is Map ? prompt['mode']?.toString() : null) ??
      (result is Map ? result['mode']?.toString() : null);
}

class SpeakingSubmissionReviewHeader extends StatelessWidget {
  const SpeakingSubmissionReviewHeader({super.key, required this.submission});

  final Json submission;

  @override
  Widget build(BuildContext context) {
    final mode = _submissionMode(submission);
    final isTopic = mode == 'TOPIC';
    final isPicture = mode == 'PICTURE_DESCRIPTION';
    final prompt = submission['promptSnapshot'];
    final name = prompt is Map ? prompt['title'] : null;
    final imageUrl = prompt is Map ? prompt['imageUrl']?.toString() : null;
    final sentence = speakingSentence(submission).trim();
    final title = name is String && name.trim().isNotEmpty
        ? name.trim()
        : sentence.isNotEmpty
        ? sentence
        : isPicture
        ? context.tr('speaking.submissionHeader.pictureFallback')
        : isTopic
        ? context.tr('speaking.submissionHeader.topicFallback')
        : context.tr('speaking.submissionHeader.readAloudFallback');
    final status = submission['status']?.toString() ?? '';

    return SpeakingReviewHeader(
      title: title,
      icon: isPicture
          ? Icons.collections_outlined
          : isTopic
          ? Icons.mic_none_rounded
          : Icons.headphones_rounded,
      imageUrl: imageUrl,
      statusLabel: speakingStatus(status),
      dateLabel: formatSpeakingHistoryDate(submission['createdAt']?.toString()),
      completed: status == 'SUCCEEDED',
    );
  }
}

String speakingHistoryScore(Json submission) {
  final result = submission['result'];
  if (result is! Map) return '';
  final value = result.containsKey('overall')
      ? result['overall']
      : result['pronunciation'];
  return AppLocalizations.current.tr(
    'speaking.history.scoreLine',
    args: <String, Object?>{'score': assessmentScoreText(value)},
  );
}

class SpeakingCatalogue extends StatefulWidget {
  const SpeakingCatalogue({super.key, required this.controller});
  final SpeakingController controller;
  @override
  State<SpeakingCatalogue> createState() => _SpeakingCatalogueState();
}

class _SpeakingCatalogueState extends State<SpeakingCatalogue> {
  SpeakingController get controller => widget.controller;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(controller.initialize());
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        learningHeading(
          context.tr('speaking.catalogue.readAloudHeading'),
          size: 24,
        ),
        AppSpacing.gapH8,
        learningBody(
          context.tr('speaking.catalogue.readAloudIntro'),
        ),
        AppSpacing.gapH12,
        OutlinedButton.icon(
          onPressed: () =>
              previewPush(context, SpeakingHistoryPage(controller: controller)),
          icon: const Icon(Icons.history),
          label: Text(context.tr('speaking.catalogue.historyButton')),
        ),
        if (controller.busy && controller.prompts.isEmpty)
          const Center(child: CircularProgressIndicator()),
        if (controller.error != null) ...[
          learningBody(controller.error!),
          TextButton(
            onPressed: controller.initialize,
            child: Text(context.tr('speaking.catalogue.tryReload')),
          ),
        ],
        if (!controller.enabled)
          learningBody(context.tr('speaking.catalogue.speakingPaused')),
        if (controller.submission != null)
          OutlinedButton(
            onPressed: () => previewPush(
              context,
              SpeakingRecordPage(controller: controller),
            ),
            child: Text(
              context.tr(
                'speaking.catalogue.continueStatus',
                args: <String, Object?>{
                  'status': speakingStatus(controller.status),
                },
              ),
            ),
          ),
        for (final prompt in controller.prompts)
          Padding(
            padding: AppSpacing.top12,
            child: LearningCard(
              children: [
                Text(
                  prompt['text']?.toString() ?? '',
                  style: designHeading(20),
                ),
                CustomAppButton(
                  text: context.tr('speaking.catalogue.practiceThisSentence'),
                  onPressed: !controller.enabled || controller.busy
                      ? null
                      : () async {
                          await controller.select(prompt);
                          if (context.mounted && controller.active) {
                            previewPush(
                              context,
                              SpeakingRecordPage(controller: controller),
                            );
                          }
                        },
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class SpeakingRecordPage extends StatefulWidget {
  const SpeakingRecordPage({
    super.key,
    required this.controller,
    this.playerFactory,
  });
  final SpeakingController controller;
  final AudioPlayer Function()? playerFactory;
  @override
  State<SpeakingRecordPage> createState() => _SpeakingRecordPageState();
}

class _SpeakingRecordPageState extends State<SpeakingRecordPage>
    with WidgetsBindingObserver {
  AudioPlayer? _player;
  SpeakingController get c => widget.controller;
  bool get showReviewHeader =>
      c.mode != 'TONGUE_TWISTER' && c.status == 'SUCCEEDED' && c.result != null;
  bool _playing = false;
  StreamSubscription<void>? _completion;

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = (widget.playerFactory ?? AudioPlayer.new)();
    _completion = player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
    return _player = player;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (c.submission != null) unawaited(c.check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      final player = _player;
      if (player != null) {
        unawaited(player.stop());
      }
      _playing = false;
      unawaited(c.stop());
    } else if (c.submission != null) {
      unawaited(c.check());
    }
  }

  Future<void> _record() async {
    await _player?.stop();
    if (mounted) setState(() => _playing = false);
    await c.start();
  }

  Future<void> _play() async {
    final path = c.audioPath;
    if (path == null) return;
    try {
      if (_playing) {
        await _player?.stop();
      } else {
        await _ensurePlayer().play(DeviceFileSource(path));
      }
      if (mounted) setState(() => _playing = !_playing);
    } catch (_) {
      if (mounted) {
        previewMessage(context, context.tr('speaking.record.playError'));
      }
    }
  }

  Future<void> _send({bool newAttempt = false}) async {
    await _player?.stop();
    if (mounted) setState(() => _playing = false);
    await c.send(newAttempt: newAttempt);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_completion?.cancel());
    final player = _player;
    if (player != null) {
      unawaited(player.dispose());
    }
    unawaited(c.endSession());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) => AiTutorScreenPolicy(
      visible: !(c.recording || c.busy),
      bottomClearance: 24,
      child: LookupScope(
        enabled: !(c.recording || c.busy),
      defaultSource: 'speaking',
      vocabulary: c.vocabulary,
      child: PopScope(
      canPop: !c.busy,
      child: SizedBox.expand(
        child: FigmaPage(
          title: context.tr('speaking.modes.title'),
          leading: IconButton(
            tooltip: context.tr('common.actions.back'),
            onPressed: c.busy ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.chevron_left),
          ),
          child: ListView(
            padding: AppSpacing.allMd,
            children: [
              if (showReviewHeader)
                SpeakingSubmissionReviewHeader(submission: c.submission!)
              else ...[
                if (c.promptImageUrl case final String pictureUrl) ...[
                  LearningCard(
                    children: [
                      InkWell(
                        key: const ValueKey('speaking-record-picture-preview'),
                        borderRadius: AppRadius.cardSm,
                        onTap: () => showZoomableIllustrationDialog(
                          context,
                          imageUrl: pictureUrl,
                          title:
                              c.prompt?['title']?.toString() ??
                              context.tr('speaking.record.observePicture'),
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
                                  context.tr('speaking.record.pictureSemantic'),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.gapH12,
                ],
                LearningCard(
                  children: [
                    ContextualLookupText.plain(
                      c.sentence,
                      style: designHeading(26),
                    ),
                  ],
                ),
                AppSpacing.gapH16,
              ],
              if (!c.active)
                learningBody(context.tr('speaking.record.sessionChanged')),
              if (c.recording) ...[
                Text(
                  context.tr(
                    'speaking.record.recordingTimer',
                    args: <String, Object?>{
                      'seconds': c.seconds,
                      'maxSeconds': c.maxSeconds,
                    },
                  ),
                  style: designHeading(20),
                ),
                AppSpacing.gapH16,
                CustomAppButton(
                  text: context.tr('speaking.record.stopRecording'),
                  onPressed: c.stop,
                ),
              ] else if (c.busy)
                Center(
                  child: Column(
                    children: [
                      const CircularProgressIndicator(),
                      AppSpacing.gapH12,
                      Text(context.tr('speaking.record.processingRecording')),
                    ],
                  ),
                )
              else ...[
                if (c.submission != null) ...[
                  if (!showReviewHeader) ...[
                    Text(speakingStatus(c.status), style: designHeading(20)),
                    AppSpacing.gapH12,
                  ],
                  if (c.status == 'SUCCEEDED' && c.result != null)
                    SpeakingResult(
                      result: c.result!,
                      repository: c.repository,
                      submissionId: c.submission?['id'] as String?,
                      referenceText: c.sentence,
                      audioPath: c.resultAudioPath(
                        c.submission?['id'] as String?,
                      ),
                      isCurrent: () => c.active,
                    ),
                  if (c.status == 'FAILED')
                    learningBody(
                      speakingErrorMessage(
                        c.submission?['errorCode']?.toString(),
                      ),
                    ),
                  if (c.status == 'UNKNOWN')
                    learningBody(context.tr('speaking.record.serverUnknown')),
                  if (c.status != 'SUCCEEDED')
                    OutlinedButton.icon(
                      onPressed: c.checking ? null : c.check,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.tr('speaking.record.checkStatus')),
                    ),
                ],
                if (c.audioPath != null) ...[
                  OutlinedButton.icon(
                    onPressed: _play,
                    icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
                    label: Text(
                      _playing
                          ? context.tr('speaking.record.stopListening')
                          : context.tr('speaking.record.listenRecording'),
                    ),
                  ),
                  if (!c.processing &&
                      c.status != 'SUCCEEDED' &&
                      !c.serviceUnavailable)
                    CustomAppButton(
                      text: c.terminal
                          ? context.tr('speaking.record.submitNewAttempt')
                          : context.tr('speaking.record.submitRecording'),
                      onPressed: !c.enabled || !c.active
                          ? null
                          : () => _send(newAttempt: c.terminal),
                    ),
                  AppSpacing.gapH12,
                ],
                if (!c.processing)
                  CustomAppButton(
                    text: c.audioPath == null
                        ? context.tr('speaking.record.record')
                        : context.tr('speaking.record.reRecord'),
                    onPressed: c.enabled && c.active ? _record : null,
                  ),
              ],
              if (c.error != null)
                Padding(
                  padding: AppSpacing.top16,
                  child: Text(
                    c.error!,
                    style: designText(14, color: AppColors.error220),
                  ),
                ),
              AppSpacing.gapH20,
              learningBody(
                context.tr('speaking.record.privacyNote'),
                size: 14,
              ),
            ],
          ),
        ),
      ),
      ),
      ),
    ),
  );
}

class SpeakingResult extends StatefulWidget {
  const SpeakingResult({
    super.key,
    required this.result,
    this.referenceText,
    this.audioPath,
    this.isCurrent,
    this.repository,
    this.submissionId,
  });
  final SpeakingRepository? repository;
  final String? submissionId;
  final Json result;
  final String? referenceText;
  final String? audioPath;
  final bool Function()? isCurrent;
  @override
  State<SpeakingResult> createState() => _SpeakingResultState();
}

class _SpeakingResultState extends State<SpeakingResult> {
  Json? updatedResult;
  String? error;
  bool retrying = false;
  late ConversationReviewAudio _sampleAudio = _buildSampleAudio();

  ConversationReviewAudio _buildSampleAudio() => ConversationReviewAudio(
    () => mounted && (widget.isCurrent?.call() ?? true),
    fetchSample: widget.repository == null
        ? null
        : (text) => widget.repository!.speakingSample(text),
  );

  Future<void> _playSample(String text) async {
    try {
      await _sampleAudio.playSample(text);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.tr('speaking.record.sampleNetworkError'),
            ),
          ),
        );
    }
  }

  @override
  void didUpdateWidget(covariant SpeakingResult oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.repository == null) != (widget.repository == null)) {
      _sampleAudio.dispose();
      _sampleAudio = _buildSampleAudio();
    }
    if (oldWidget.submissionId != widget.submissionId) {
      unawaited(_sampleAudio.stop());
      updatedResult = null;
      error = null;
      retrying = false;
    }
  }

  @override
  void dispose() {
    _sampleAudio.dispose();
    super.dispose();
  }

  Future<void> retryContent() async {
    final id = widget.submissionId;
    final repository = widget.repository;
    if (retrying ||
        id == null ||
        repository == null ||
        widget.isCurrent?.call() == false) {
      return;
    }
    bool current() =>
        mounted &&
        widget.submissionId == id &&
        widget.isCurrent?.call() != false;
    setState(() {
      retrying = true;
      error = null;
    });
    try {
      var row = await repository.retrySubmissionContent(id);
      while (row['status'] == 'PROCESSING' && current()) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!current()) return;
        row = await repository.submission(id);
      }
      if (current() && row['result'] is Map) {
        setState(
          () => updatedResult = Map<String, dynamic>.from(row['result'] as Map),
        );
      }
    } catch (_) {
      if (current()) {
        setState(
          () => error = AppLocalizations.current.tr(
            'speaking.record.retryContentError',
          ),
        );
      }
    } finally {
      if (current()) setState(() => retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = updatedResult ?? widget.result;
    final content = result['content'] as Map?;
    final canRetry =
        (result['mode'] == 'TOPIC' ||
            result['mode'] == 'PICTURE_DESCRIPTION') &&
        result['transcript'] is String &&
        (result['transcript'] as String).trim().isNotEmpty &&
        widget.submissionId != null &&
        widget.repository != null &&
        (content?['status'] == 'unavailable' ||
            content?['status'] == 'processing' ||
            content == null);
    return SpeakingAssessment(
      result: result,
      useSharedScoreLayout: result['mode'] != 'TONGUE_TWISTER',
      referenceText: widget.referenceText,
      audioPath: widget.audioPath,
      isCurrent: widget.isCurrent,
      onSample: _playSample,
      onSheetClosed: _sampleAudio.stop,
      contentAction: canRetry
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSpacing.gapH8,
                if (error != null) learningBody(error!),
                OutlinedButton.icon(
                  onPressed: retrying ? null : retryContent,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(
                    retrying
                        ? context.tr('speaking.record.retryingContent')
                        : context.tr('speaking.record.retryContent'),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            )
          : null,
    );
  }
}

class SpeakingHistoryPage extends StatefulWidget {
  const SpeakingHistoryPage({super.key, required this.controller, this.mode});
  final String? mode;
  final SpeakingController controller;
  @override
  State<SpeakingHistoryPage> createState() => _SpeakingHistoryPageState();
}

class _SpeakingHistoryPageState extends State<SpeakingHistoryPage> {
  late String? _mode = widget.mode;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final repository = controller.repository;
    final mode = _mode;
    final title = switch (widget.mode) {
      'READ_ALOUD' => context.tr('speaking.history.readAloudTitle'),
      'TOPIC' => context.tr('speaking.history.topicTitle'),
      'PICTURE_DESCRIPTION' => context.tr('speaking.history.pictureTitle'),
      'TONGUE_TWISTER' => context.tr('speaking.history.tongueTwisterTitle'),
      _ => context.tr('speaking.history.allTitle'),
    };
    return AiTutorScreenPolicy(
      bottomClearance: 24,
      child: SpeakingHistoryList(
        key: ValueKey(mode),
      title: title,
      emptyMessage: context.tr('speaking.history.emptyMessage'),
      active: () => controller.active,
      loadPage: (cursor) =>
          repository.historyForMode(cursor: cursor, mode: mode),
      hide: repository.hideSpeakingHistory,
      describe: (row) {
        final status = row['status']?.toString() ?? '';
        final content = (row['result'] as Map?)?['content'];
        final contentStatus = content is Map ? content['status'] : null;
        return SpeakingHistoryEntry(
          id: row['id'] as String,
          title: speakingSentence(row),
          date: row['createdAt']?.toString(),
          canHide: const {'SUCCEEDED', 'FAILED', 'UNKNOWN'}.contains(status),
          details: [
            if (row['result'] is Map) speakingHistoryScore(row),
            speakingStatus(status),
            if (contentStatus == 'unavailable')
              context.tr('speaking.history.contentUnavailable'),
            if (contentStatus == 'insufficient_data')
              context.tr('speaking.history.contentInsufficient'),
          ],
        );
      },
      open: (id) async {
        await previewPush<void>(
          context,
          SpeakingHistoryDetail(controller: controller, id: id),
        );
      },
      filter: widget.mode != null
          ? null
          : (enabled) => DropdownButtonFormField<String>(
              initialValue: mode ?? 'ALL',
              decoration: InputDecoration(
                labelText: context.tr('speaking.history.modeLabel'),
              ),
              items: [
                DropdownMenuItem(
                  value: 'ALL',
                  child: Text(context.tr('common.actions.all')),
                ),
                DropdownMenuItem(
                  value: 'READ_ALOUD',
                  child: Text(context.tr('speaking.modes.readAloudTitle')),
                ),
                DropdownMenuItem(
                  value: 'TOPIC',
                  child: Text(context.tr('speaking.modes.topicTitle')),
                ),
                DropdownMenuItem(
                  value: 'PICTURE_DESCRIPTION',
                  child: Text(context.tr('speaking.modes.pictureTitle')),
                ),
                DropdownMenuItem(
                  value: 'TONGUE_TWISTER',
                  child: Text(
                    context.tr('speaking.modes.tongueTwisterTitle'),
                  ),
                ),
              ],
              onChanged: enabled
                  ? (value) =>
                        setState(() => _mode = value == 'ALL' ? null : value)
                  : null,
            ),
      ),
    );
  }
}

class SpeakingHistoryDetail extends StatefulWidget {
  const SpeakingHistoryDetail({
    super.key,
    required this.controller,
    required this.id,
  });
  final SpeakingController controller;
  final String id;
  @override
  State<SpeakingHistoryDetail> createState() => _SpeakingHistoryDetailState();
}

class _SpeakingHistoryDetailState extends State<SpeakingHistoryDetail> {
  Json? submission;
  String? error;
  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  Future<void> load() async {
    try {
      final value = await widget.controller.repository.submission(widget.id);
      if (mounted && widget.controller.active) {
        setState(() {
          submission = value;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = AppLocalizations.current.tr(
            'speaking.history.detailLoadError',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AiTutorScreenPolicy(
    bottomClearance: 24,
    child: SizedBox.expand(
      child: FigmaPage(
        title: context.tr('speaking.history.detailTitle'),
      leading: IconButton(
        tooltip: context.tr('common.actions.back'),
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.chevron_left),
      ),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [
          if (error != null) ...[
            learningBody(error!),
            TextButton(
              onPressed: load,
              child: Text(context.tr('common.actions.retry')),
            ),
          ] else if (submission == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            if (_submissionMode(submission!) == 'TONGUE_TWISTER') ...[
              Text(speakingSentence(submission!), style: designHeading(24)),
              AppSpacing.gapH16,
              learningBody(
                speakingStatus(submission!['status']?.toString() ?? ''),
              ),
            ] else
              SpeakingSubmissionReviewHeader(submission: submission!),
            if (submission!['status'] == 'FAILED')
              learningBody(
                speakingErrorMessage(submission!['errorCode']?.toString()),
              ),
            if (submission!['result'] is Map)
              SpeakingResult(
                result: Map<String, dynamic>.from(submission!['result'] as Map),
                repository: widget.controller.repository,
                submissionId: widget.id,
                referenceText: speakingSentence(submission!),
                audioPath: widget.controller.resultAudioPath(widget.id),
                isCurrent: () => widget.controller.active,
              ),
          ],
        ],
      ),
      ),
    ),
  );
}
