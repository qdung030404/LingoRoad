import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile/core/learning_sounds.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import 'activity_collector.dart';
import 'learning_attempt_result.dart';
import 'learning_catalogue.dart';
import 'learning_controller.dart';
import 'learning_lesson_intro_page.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'listening_audio.dart';
import 'reading_word_lookup_sheet.dart';

export 'grammar_lesson_launcher.dart';
export 'learning_catalogue.dart';
export 'learning_history_page.dart';
export 'learning_lesson_intro_page.dart';

part 'learning_pages_helpers.dart';
part 'learning_attempt_views.dart';

Future<void> openLearningLesson(
  BuildContext context,
  LearningController controller, {
  String? lessonId,
  String? attemptId,
  bool skipStudy = false,
  bool skipIntro = false,
}) async {
  LearningCue.navigate.play();
  await previewPush<void>(
    context,
    attemptId == null && lessonId != null && !skipIntro
        ? LearningLessonIntroPage(
            owner: controller,
            lessonId: lessonId,
            skipStudy: skipStudy,
          )
        : LearningAttemptPage(
            owner: controller,
            lessonId: lessonId,
            attemptId: attemptId,
            skipStudy: skipStudy,
          ),
  );
  if (controller.active) await controller.refresh();
}

class LearningAttemptPage extends StatefulWidget {
  const LearningAttemptPage({
    super.key,
    required this.owner,
    this.lessonId,
    this.attemptId,
    this.audioEngineFactory,
    this.skipStudy = false,
    @visibleForTesting this.stopwatchFactory,
  });
  final LearningController owner;
  final String? lessonId, attemptId;
  final ListeningAudioEngine Function()? audioEngineFactory;
  final bool skipStudy;
  final Stopwatch Function()? stopwatchFactory;
  @override
  State<LearningAttemptPage> createState() => _LearningAttemptPageState();
}

class _LearningAttemptPageState extends State<LearningAttemptPage>
    with WidgetsBindingObserver {
  late final controller = LearningAttemptController(owner: widget.owner);
  ActivityCollector? activity;
  final ValueNotifier<ActivityCollector?> _activityNotifier =
      ValueNotifier<ActivityCollector?>(null);
  ListeningAudioController? _audio;
  final ValueNotifier<bool> _audioLoaded = ValueNotifier<bool>(false);
  late final Stopwatch _moveTouchWatch;
  late final Stopwatch _audioTouchWatch;
  String? _audioIdentity;
  bool _leaving = false;
  bool _viewingPassage = false;
  bool _viewingWord = false;
  bool _viewingWordTutor = false;
  @override
  void initState() {
    super.initState();
    _moveTouchWatch = widget.stopwatchFactory?.call() ?? Stopwatch();
    _audioTouchWatch = widget.stopwatchFactory?.call() ?? Stopwatch();
    WidgetsBinding.instance.addObserver(this);
    controller.addListener(_attemptChanged);
    controller.load(lessonId: widget.lessonId, attemptId: widget.attemptId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      controller.flush();
      activity?.pause();
      unawaited(_audio?.pause());
    } else {
      activity?.resume();
    }
  }

  void _touchImmediately() {
    _moveTouchWatch
      ..reset()
      ..start();
    unawaited(activity?.touch());
  }

  void _touchThrottled() {
    if (!_moveTouchWatch.isRunning ||
        _moveTouchWatch.elapsedMilliseconds >= 500) {
      _touchImmediately();
    }
  }

  void _handleAudioProgress() {
    if (controller.attempt?.completed != false) return;
    if (!_audioTouchWatch.isRunning ||
        _audioTouchWatch.elapsedMilliseconds >= 500) {
      _audioTouchWatch
        ..reset()
        ..start();
      unawaited(activity?.audioAdvanced());
    }
  }

  void _handleAudioStopped() {
    _audioTouchWatch.reset();
    activity?.audioStopped();
  }

  void _attemptChanged() {
    final attempt = controller.attempt;
    if (attempt == null || controller.loading) return;
    _syncAudio(attempt);
    if (attempt.completed) {
      activity?.finish();
      return;
    }
    if (activity?.attemptId == attempt.id) return;
    activity?.dispose();
    final outbox = widget.owner.activity;
    if (outbox == null) return;
    activity = ActivityCollector(
      outbox: outbox,
      attemptId: attempt.id,
      isEligible: () =>
          mounted &&
          !_viewingWordTutor &&
          (_viewingPassage ||
              _viewingWord ||
              ModalRoute.of(context)?.isCurrent == true) &&
          !controller.loading &&
          controller.attempt?.completed == false,
    );
    _activityNotifier.value = activity;
    activity!.start();
  }

  void _syncAudio(LearningAttempt attempt) {
    final url = attempt.content['audioUrl'];
    if (attempt.lesson.kind != 'LISTENING' || url is! String) return;
    final identity = '${attempt.id}-${attempt.completed}-$url';
    if (_audioIdentity == identity) return;
    _audio?.removeListener(_audioChanged);
    _audio?.dispose();
    _audioTouchWatch.reset();
    _audioIdentity = identity;
    _audio = ListeningAudioController(
      url: widget.owner.repository.audioUrl(url),
      isCurrent: () => mounted && widget.owner.active,
      engine: widget.audioEngineFactory?.call(),
      durationMs: (attempt.content['audioDurationMs'] as num?)?.toInt(),
      onProgress: _handleAudioProgress,
      onStopped: _handleAudioStopped,
    )..addListener(_audioChanged);
    _audioLoaded.value = _audio!.loaded;
    if (attempt.completed) unawaited(widget.owner.refresh());
  }

  void _audioChanged() {
    if (!mounted || !widget.owner.active) return;
    final loaded = _audio?.loaded ?? false;
    if (_audioLoaded.value != loaded) {
      _audioLoaded.value = loaded;
    }
  }

  Future<void> _checkpointActivity() async {
    try {
      await activity?.checkpoint().timeout(const Duration(seconds: 2));
    } on TimeoutException {
      /* Durable outbox continues uploading independently. */
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.removeListener(_attemptChanged);
    _audio?.removeListener(_audioChanged);
    _audio?.dispose();
    activity?.dispose();
    _activityNotifier.dispose();
    _audioLoaded.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> leave() async {
    if (_leaving) return;
    final current = controller.attempt;
    if (current == null || current.completed) {
      _leaving = true;
      try {
        unawaited(_audio?.pause());
        if (current?.completed == true) {
          unawaited(activity?.finish());
          unawaited(widget.owner.activity?.flush(refreshOnAck: false));
        }
        if (mounted) Navigator.pop(context);
      } finally {
        _leaving = false;
      }
      return;
    }
    await _audio?.pause();
    if (!mounted) return;
    _leaving = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.tr('learning.attempt.cancelDialogTitle')),
          content: Text(
            dialogContext.tr('learning.attempt.cancelDialogContent'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(dialogContext.tr('learning.attempt.stay')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(dialogContext.tr('learning.attempt.cancelAndExit')),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await activity?.discard();
      final cancelled = await controller.cancel();
      if (!mounted) return;
      if (!cancelled) {
        if (controller.attempt?.completed == true) return;
        activity?.dispose();
        activity = null;
        _activityNotifier.value = null;
        _attemptChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              controller.error ??
                  context.tr('learning.attempt.cancelFailed'),
            ),
          ),
        );
        return;
      }
      Navigator.pop(context);
    } finally {
      _leaving = false;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final attempt = controller.attempt;
      if (attempt == null) {
        return AiTutorScreenPolicy(
          visible: false,
          child: FigmaPage(
            title: context.tr('learning.attempt.lessonTitle'),
            leading: IconButton(
              onPressed: leave,
              icon: const Icon(Icons.arrow_back),
            ),
            child: Center(
              child: controller.loading
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LearningError(
                          controller.error ??
                              context.tr('learning.attempt.loadLessonFailed'),
                          retry: () => controller.load(
                            lessonId: widget.lessonId,
                            attemptId: widget.attemptId,
                          ),
                        ),
                        if (widget.attemptId == null &&
                            widget.owner.lessons.any(
                              (l) =>
                                  l.id == widget.lessonId &&
                                  l.kind == 'LISTENING',
                            ))
                          Padding(
                            padding: AppSpacing.allMd,
                            child: Text(
                              context.tr('learning.attempt.listeningRetryHint'),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        );
      }
      if (attempt.completed) return _result(attempt);
      final study =
          !widget.skipStudy &&
          controller.phase == 'STUDY' &&
          attempt.steps.isNotEmpty;
      final items = study ? attempt.steps : attempt.questions;
      final index = controller.index.clamp(0, items.length - 1);
      final item = items[index];
      final passage = study ? null : attempt.content['passage'] as String?;
      final isReadingLesson = attempt.lesson.kind == 'READING';
      final isGrammarQuiz = !study && attempt.lesson.kind == 'GRAMMAR';
      final listening = attempt.lesson.kind == 'LISTENING';
      final reading = passage != null && isReadingLesson;
      final options = study ? const <Json>[] : learningItems(item['options']);
      final questionId = study ? null : item['id'] as String;
      final answer = questionId == null ? null : attempt.answer(questionId);
      final checked = answer?['checked'] == true;
      final blocked = controller.busy;
      final last = index == items.length - 1;
      final defaultSource = switch (attempt.lesson.kind) {
        'READING' => 'reading',
        'LISTENING' => 'listening',
        'GRAMMAR' => 'grammar',
        _ => 'general',
      };
      return AiTutorScreenPolicy(
        visible: study,
        bottomClearance: 108,
        child: LookupScope(
          enabled: true,
        vocabulary: widget.owner.vocabulary,
        tutor: widget.owner.aiTutor,
        defaultSource: defaultSource,
        cefr: attempt.lesson.cefrLevel,
        lessonWords: learningItems(attempt.content['keyVocabulary']),
        onInteraction: _touchImmediately,
        onLookupOpenChanged: (open) {
          _viewingWord = open;
          if (!open && mounted) _touchImmediately();
        },
        onTutorOpenChanged: (showing) {
          _viewingWordTutor = showing;
          if (!showing && mounted) _touchImmediately();
        },
        child: Listener(
        onPointerDown: (_) => _touchImmediately(),
        onPointerMove: (_) => _touchThrottled(),
        onPointerSignal: (_) => _touchThrottled(),
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) leave();
          },
          child: FigmaPage(
            title: listening
                ? context.tr('learning.attempt.listeningTitle')
                : reading
                ? context.tr('learning.attempt.readingTitle')
                : isGrammarQuiz
                ? context.tr('learning.attempt.grammarTitle')
                : attempt.lesson.title,
            titleStyle: designHeading(18),
            leading: IconButton(
              tooltip: context.tr('learning.attempt.exitTooltip'),
              onPressed: leave,
              icon: listening || reading
                  ? FigmaAsset(
                      listening
                          ? 'listening/imgVuesaxLinearArrowLeft'
                          : 'reading/imgVuesaxLinearArrowLeft',
                      size: 24,
                    )
                  : const Icon(Icons.arrow_back),
            ),
            bottom: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isReadingLesson &&
                    !listening &&
                    controller.unsynced &&
                    controller.error != null)
                  Text(
                    context.tr('learning.attempt.unsyncedDraft'),
                    style: designText(12, color: AppColors.grey800),
                  ),
                _AttemptActivityStatus(
                  activityNotifier: _activityNotifier,
                  outbox: widget.owner.activity,
                  isReadingLesson: isReadingLesson,
                  listening: listening,
                  hasControllerError: controller.error != null,
                ),
                if (controller.error != null)
                  LearningError(controller.error!, retry: controller.retry),
                if (controller.notice != null)
                  Padding(
                    padding: AppSpacing.bottom8,
                    child: Text(
                      listening
                          ? context.tr('learning.attempt.listeningNoticeUpdated')
                          : controller.notice!,
                      style: designText(12, color: AppColors.grey800),
                    ),
                  ),
                Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: CustomAppButton(
                        text: '',
                        isSecondary: true,
                        borderRadius: reading || listening
                            ? AppRadius.tagRadius
                            : null,
                        icon: listening || reading
                            ? Opacity(
                                opacity: blocked || index == 0 ? 0.35 : 1,
                                child: FigmaAsset(
                                  listening
                                      ? 'listening/imgVuesaxLinearArrowLeft1'
                                      : 'reading/imgVuesaxLinearArrowLeft1',
                                  size: 20,
                                ),
                              )
                            : const Icon(Icons.chevron_left),
                        onPressed: blocked || index == 0
                            ? null
                            : () => controller.move(
                                study ? 'STUDY' : 'QUIZ',
                                index - 1,
                              ),
                      ),
                    ),
                    AppSpacing.gapW8,
                    if (reading && !study) ...[
                      Expanded(
                        child: CustomAppButton(
                          text: '${index + 1}/${items.length}',
                          isSecondary: true,
                          borderRadius: AppRadius.tagRadius,
                          icon: const FigmaAsset(
                            'reading/imgVuesaxBoldCategory',
                            size: 20,
                          ),
                          onPressed: blocked
                              ? null
                              : () => _chooseQuestion(attempt, index),
                        ),
                      ),
                      AppSpacing.gapW8,
                    ],
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _audioLoaded,
                        builder: (context, audioLoaded, _) => CustomAppButton(
                          key: const Key('learningPrimaryAction'),
                          isLoading: controller.busy,
                          borderRadius: reading || listening
                              ? AppRadius.tagRadius
                              : null,
                          text: study
                              ? (last
                                    ? context.tr('learning.attempt.startPractice')
                                    : context.tr('learning.attempt.next'))
                              : (!checked
                                    ? context.tr('learning.attempt.check')
                                    : (last
                                          ? context.tr('learning.attempt.submit')
                                          : context.tr('learning.attempt.next'))),
                          onPressed:
                              blocked ||
                                  (!study &&
                                      !checked &&
                                      (controller.selected(questionId!) ==
                                              null ||
                                          (attempt.lesson.kind == 'LISTENING' &&
                                              !audioLoaded))) ||
                                  (!study &&
                                      checked &&
                                      last &&
                                      !attempt.allChecked)
                              ? null
                              : () async {
                                  if (study) {
                                    unawaited(activity?.touch());
                                    controller.move(
                                      last ? 'QUIZ' : 'STUDY',
                                      last ? 0 : index + 1,
                                    );
                                  } else if (!checked) {
                                    unawaited(activity?.touch());
                                    controller.check(questionId!);
                                  } else if (last) {
                                    await activity?.touch();
                                    await _checkpointActivity();
                                    await controller.submit();
                                  } else {
                                    unawaited(activity?.touch());
                                    controller.move('QUIZ', index + 1);
                                  }
                                },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            child: ListView(
              key: reading || listening ? ValueKey(questionId) : null,
              padding: reading
                  ? AppSpacing.fromLTRB(16, 10, 16, 16)
                  : AppSpacing.allMd,
              children: [
                if (listening || reading || isGrammarQuiz) ...[
                  ClipRRect(
                    borderRadius: AppRadius.pill,
                    child: LinearProgressIndicator(
                      value: (index + 1) / items.length,
                      minHeight: 4,
                      backgroundColor: AppColors.grey200,
                      color: AppColors.primary500,
                      semanticsLabel: context.tr(
                        'learning.attempt.progressSemantics',
                        args: {'index': index + 1, 'total': items.length},
                      ),
                    ),
                  ),
                  AppSpacing.gapH10,
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          attempt.lesson.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            14,
                            weight: FontWeight.w500,
                            color: AppColors.grey800,
                          ),
                        ),
                      ),
                      AppSpacing.gapW12,
                      Text(
                        context.tr(
                          'learning.attempt.questionProgress',
                          args: {'index': index + 1, 'total': items.length},
                        ),
                        style: designText(13, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                  AppSpacing.gapH10,
                ] else
                  PreviewProgress(
                    index: index,
                    total: items.length,
                    label: study
                        ? context.tr(
                            'learning.attempt.studyProgress',
                            args: {'index': index + 1, 'total': items.length},
                          )
                        : context.tr(
                            'learning.attempt.questionProgress',
                            args: {'index': index + 1, 'total': items.length},
                          ),
                  ),
                if (study)
                  LearningCard(
                    children: [
                      ContextualLookupText.plain(
                        item['word'] as String? ?? item['title'] as String,
                        style: designHeading(28),
                      ),
                      if (item['phonetic'] case final String text)
                        learningBody(text),
                      if (item['audioUrl'] case final String url)
                        LearningAudio(
                          key: ValueKey('${attempt.id}-step-${item['id']}'),
                          url: widget.owner.repository.audioUrl(url),
                          onProgress: _handleAudioProgress,
                          onStopped: _handleAudioStopped,
                        ),
                      if (item['meaning'] case final String text)
                        learningHeading(text),
                      ContextualLookupText.plain(
                        item['body'] as String? ?? '',
                        style: designText(
                          18,
                          color: AppColors.grey800,
                          height: 1.5,
                        ),
                      ),
                      if (item['example'] case final String text)
                        ContextualLookupText.plain(
                          text,
                          style: designText(
                            18,
                            color: AppColors.grey800,
                            height: 1.5,
                          ),
                        ),
                    ],
                  )
                else ...[
                  if (reading) ...[
                    if ((attempt.content['coverImageUrl'] as String? ??
                            attempt.lesson.coverImageUrl)
                        case final String cover when cover.trim().isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: AppRadius.cardSm,
                        child: LearningMediaImage(
                          key: const ValueKey('reading-attempt-scene-strip'),
                          imageUrl: cover,
                          width: double.infinity,
                          height: 80,
                          fit: BoxFit.cover,
                          semanticLabel: attempt.lesson.title,
                        ),
                      ),
                      AppSpacing.gapH8,
                    ],
                    _passageCard(
                      attempt,
                      passage,
                      highlightText: checked
                          ? (answer!['evidence'] as String?)
                          : null,
                    ),
                    AppSpacing.gapH10,
                  ],
                  if (listening)
                    if ((attempt.content['coverImageUrl'] as String? ??
                            attempt.lesson.coverImageUrl)
                        case final String cover when cover.trim().isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: AppRadius.cardSm,
                        child: LearningMediaImage(
                          key: const ValueKey('listening-attempt-scene-strip'),
                          imageUrl: cover,
                          width: double.infinity,
                          height: 112,
                          fit: BoxFit.cover,
                          semanticLabel: attempt.lesson.title,
                        ),
                      ),
                      AppSpacing.gapH12,
                    ],
                  if (attempt.content['audioUrl'] case final String url) ...[
                    if (listening && _audio != null)
                      FigmaCard(
                        padding: AppSpacing.allMd,
                        child: ListeningAudioControls(controller: _audio!),
                      )
                    else
                      LearningCard(
                        children: [
                          LearningAudio(
                            key: ValueKey('${attempt.id}-$questionId'),
                            url: widget.owner.repository.audioUrl(url),
                            onProgress: _handleAudioProgress,
                            onStopped: _handleAudioStopped,
                          ),
                          learningBody(
                            context.tr('learning.attempt.unlimitedReplay'),
                            size: 12,
                          ),
                        ],
                      ),
                    AppSpacing.gapH16,
                  ],
                  if (reading || listening || isGrammarQuiz)
                    ContextualLookupText.plain(
                      item['prompt'] as String,
                      style: designHeading(18, height: 1.4),
                    )
                  else
                    ContextualLookupText.plain(
                      item['prompt'] as String,
                      style: designHeading(22),
                    ),
                  AppSpacing.gapH(reading ? 10 : 16),
                  if ((reading || listening) &&
                      hasVisualImageOptions(options)) ...[
                    PracticeImageAnswerGrid(
                      options: options,
                      checked: checked,
                      selectedOptionId: checked
                          ? answer!['optionId'] as String?
                          : controller.selected(questionId!),
                      correctOptionId: answer?['correctOptionId'] as String?,
                      onSelect: checked || blocked
                          ? null
                          : (optionId) => controller.select(
                                questionId!,
                                optionId,
                              ),
                    ),
                    AppSpacing.gapH8,
                  ] else
                    for (final (optionIndex, option) in options.indexed) ...[
                      if (reading)
                        AnswerOption(
                          key: ValueKey('learning-option-${option['id']}'),
                          index: optionIndex,
                          text: option['text'] as String,
                          selected:
                              controller.selected(questionId!) == option['id'],
                          showSelectionCheck: false,
                          compact: true,
                          chosen: answer?['optionId'] == option['id'],
                          correct: checked
                              ? answer!['correctOptionId'] == option['id']
                              : null,
                          onTap: checked || blocked
                              ? null
                              : () => controller.select(
                                    questionId,
                                    option['id'] as String,
                                  ),
                        )
                      else if (listening)
                        _listeningAnswerOption(
                          option,
                          optionIndex,
                          questionId!,
                          answer,
                          blocked,
                        )
                      else
                        _answerOption(option, questionId!, answer, blocked),
                      AppSpacing.gapH(reading || listening ? 8 : 12),
                    ],
                  if (checked) ...[
                    ReadingAnswerFeedbackCard(
                      isCorrect: answer!['isCorrect'] == true,
                      explanation: answer['explanation'] as String? ?? '',
                      evidence: answer['evidence'] as String?,
                    ),
                    if (reading) ...[
                      AppSpacing.gapH12,
                      PracticeAiExplainCard(
                        questionId: questionId!,
                        originalExplanation:
                            answer['explanation'] as String? ?? '',
                        ai: controller.aiExplanation(questionId),
                        explaining: controller.isExplaining(questionId),
                        errorText: controller.explainError(questionId),
                        onExplain: () => controller.explainQuestion(questionId),
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
        ),
        ),
        ),
      );
    },
  );

}
