import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import 'learning_controller.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'listening_audio.dart';
import 'learning_home_navigation.dart';

class PracticeLessonFacts extends StatelessWidget {
  const PracticeLessonFacts({super.key, required this.lesson});

  final LearningLesson lesson;

  @override
  Widget build(BuildContext context) {
    final isReading = lesson.kind == 'READING';
    final intro = isReading ? 'read-intro' : 'listen-intro';
    final duration = lesson.json['audioDurationMs'] as num?;
    final replay = duration == null
        ? context.tr('learning.practice.unlimitedReplay')
        : context.tr(
            'learning.practice.audioSecondsUnlimited',
            args: {'seconds': (duration / 1000).ceil()},
          );
    return Container(
      width: double.infinity,
      padding: AppSpacing.allMd,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.cardElevated,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _fact(
            intro,
            'Timer',
            context.tr(
              'learning.practice.aboutMinutes',
              args: {'minutes': lesson.minutes},
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.grey100),
          _fact(
            intro,
            'Task',
            context.tr(
              'learning.practice.questionsCount',
              args: {'count': lesson.questionCount},
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.grey100),
          _fact(
            intro,
            isReading ? 'BookSquare' : 'Refresh',
            isReading ? context.tr('learning.practice.readingFact') : replay,
          ),
        ],
      ),
    );
  }

  Widget _fact(String intro, String icon, String text) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          shape: BoxShape.circle,
        ),
        child: FigmaAsset('$intro/imgVuesaxBulk$icon', size: 20),
      ),
      AppSpacing.gapW12,
      Expanded(
        child: Text(
          text,
          style: designText(
            15,
            weight: FontWeight.w500,
            color: AppColors.grey900,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}

class PracticeReviewPage extends StatefulWidget {
  const PracticeReviewPage({
    super.key,
    required this.attempt,
    this.audio,
    this.controller,
  });

  final LearningAttempt attempt;
  final ListeningAudioController? audio;
  final LearningAttemptController? controller;

  @override
  State<PracticeReviewPage> createState() => _PracticeReviewPageState();
}

class _PracticeReviewPageState extends State<PracticeReviewPage> {
  final _scroll = ScrollController();
  bool _wrongOnly = false;
  int _position = 0;

  void _showQuestion(int position, {required bool wrongOnly}) {
    unawaited(widget.audio?.stopEvidence());
    setState(() {
      _position = position;
      _wrongOnly = wrongOnly;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.attempt;
    final questions = attempt.questions;
    if (questions.isEmpty) {
      return FigmaPage(
        title: context.tr('learning.practice.reviewAnswersTitle'),
        child: Center(
          child: Text(context.tr('learning.practice.noReviewQuestions')),
        ),
      );
    }
    final incorrect = [
      for (final (index, question) in questions.indexed)
        if (attempt.answer(question['id'] as String)?['isCorrect'] == false)
          index,
    ];
    final index = _wrongOnly ? incorrect[_position] : _position;
    final question = questions[index];
    final questionId = question['id'] as String;
    final answer = attempt.answer(questionId);
    final last =
        _position == (_wrongOnly ? incorrect.length : questions.length) - 1;
    final evidenceIds = (answer?['evidenceSegmentIds'] as List? ?? []).toSet();
    final evidence = learningItems(
      attempt.content['transcriptSegments'],
    ).where((segment) => evidenceIds.contains(segment['id'])).toList();
    final passage = attempt.content['passage'] as String?;
    final hasPassage = passage != null && passage.trim().isNotEmpty;
    final explanation = (answer?['explanation'] as String? ?? '').trim();
    final audio = widget.audio;
    final controller = widget.controller;
    final defaultSource = switch (attempt.lesson.kind) {
      'READING' => 'reading',
      'LISTENING' => 'listening',
      'GRAMMAR' => 'grammar',
      _ => 'general',
    };
    return LookupScope(
      defaultSource: defaultSource,
      cefr: attempt.lesson.cefrLevel,
      lessonWords: learningItems(attempt.content['keyVocabulary']),
      child: Builder(
        builder: (context) => PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(audio?.pause());
      },
      child: FigmaPage(
        title: context.tr(
          'learning.practice.reviewQuestionTitle',
          args: {'index': index + 1, 'total': questions.length},
        ),
        titleStyle: designHeading(18),
        trailing: IconButton(
          tooltip: context.tr('learning.practice.backHome'),
          onPressed: () => LearningHomeNavigation.go(context),
          icon: const Icon(Icons.home_outlined),
        ),
        bottom: Row(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton.outlined(
                tooltip: context.tr('learning.practice.prevQuestionTooltip'),
                onPressed: _position == 0
                    ? null
                    : () => _showQuestion(_position - 1, wrongOnly: _wrongOnly),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.grey0,
                  disabledBackgroundColor: AppColors.grey25,
                  side: AppBorders.side(_position == 0
                        ? AppColors.grey100
                        : AppColors.grey200),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.tagRadius,
                  ),
                ),
                icon: Opacity(
                  opacity: _position == 0 ? 0.35 : 1,
                  child: const FigmaAsset(
                    'listening/imgVuesaxLinearArrowLeft1',
                    size: 20,
                  ),
                ),
              ),
            ),
            AppSpacing.gapW8,
            Expanded(
              child: CustomAppButton(
                text: last
                    ? context.tr('learning.practice.backToResult')
                    : _wrongOnly
                    ? context.tr('learning.practice.nextWrongQuestion')
                    : context.tr('learning.practice.nextQuestion'),
                borderRadius: AppRadius.tagRadius,
                onPressed: last
                    ? () => Navigator.pop(context)
                    : () => _showQuestion(_position + 1, wrongOnly: _wrongOnly),
              ),
            ),
          ],
        ),
        child: ListView(
          controller: _scroll,
          padding: AppSpacing.fromLTRB(16, 8, 16, 8),
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(context.tr('learning.practice.filterAll')),
                  padding: AppSpacing.tileSmPadding,
                  shape: const StadiumBorder(),
                  showCheckmark: false,
                  backgroundColor: AppColors.grey0,
                  selectedColor: AppColors.primary25,
                  side: AppBorders.side(!_wrongOnly
                        ? AppColors.primary500
                        : AppColors.grey200),
                  labelStyle: designText(
                    14,
                    weight: FontWeight.w500,
                    color: !_wrongOnly
                        ? AppColors.primary500
                        : AppColors.grey900,
                  ),
                  selected: !_wrongOnly,
                  onSelected: (selected) {
                    if (selected) _showQuestion(index, wrongOnly: false);
                  },
                ),
                ChoiceChip(
                  label: Text(
                    context.tr(
                      'learning.practice.filterWrong',
                      args: {'count': incorrect.length},
                    ),
                  ),
                  padding: AppSpacing.tileSmPadding,
                  shape: const StadiumBorder(),
                  showCheckmark: false,
                  backgroundColor: AppColors.grey0,
                  selectedColor: AppColors.primary25,
                  side: AppBorders.side(_wrongOnly
                        ? AppColors.primary500
                        : AppColors.grey200),
                  labelStyle: designText(
                    14,
                    weight: FontWeight.w500,
                    color: _wrongOnly
                        ? AppColors.primary500
                        : (incorrect.isEmpty
                              ? AppColors.grey700
                              : AppColors.grey900),
                  ),
                  selected: _wrongOnly,
                  onSelected: incorrect.isEmpty
                      ? null
                      : (selected) {
                          if (selected) _showQuestion(0, wrongOnly: true);
                        },
                ),
              ],
            ),
            if (hasPassage) ...[
              AppSpacing.gapH8,
              PassageCard(
                passage: passage,
                highlightText: answer?['evidence'] as String?,
                practice: true,
                evidencePreview: true,
              ),
            ],
            if (evidence.isNotEmpty && audio != null) ...[
              AppSpacing.gapH8,
              FigmaCard(
                padding: AppSpacing.allMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Row(
                      children: [
                        const FigmaAsset(
                          'practice/imgVuesaxLinearHeadphone',
                          size: 18,
                        ),
                        AppSpacing.gapW8,
                        Expanded(
                          child: learningHeading(
                            context.tr('learning.practice.evidenceSection'),
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                    for (final segment in evidence)
                      Container(
                        width: double.infinity,
                        padding: AppSpacing.tilePadding,
                        decoration: BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.cardSm,
                          border: AppBorders.primarySoft,
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                width: 3,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary500,
                                  borderRadius: BorderRadius.all(
                                    AppRadius.microPoint,
                                  ),
                                ),
                              ),
                              AppSpacing.gapW10,
                              Align(
                                alignment: Alignment.topCenter,
                                child: LearningMediaImage(
                                  imageUrl: speakerAvatarAsset(
                                    segment['speaker']?.toString() ?? '',
                                    avatarUrl:
                                        segment['speakerAvatar'] as String?,
                                  ),
                                  width: 24,
                                  height: 24,
                                  borderRadius: AppRadius.cardSm,
                                ),
                              ),
                              AppSpacing.gapW8,
                              Expanded(
                                child: ContextualLookupText.plain(
                                  '${segment['speaker']} · ${segment['text']}',
                                  sentenceContext: segment['text'] as String? ?? '',
                                  style: designText(
                                    14,
                                    weight: FontWeight.w500,
                                    color: AppColors.grey900,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ListenableBuilder(
                      listenable: audio,
                      builder: (context, _) {
                        final playing =
                            audio.playing &&
                            audio.evidenceIds.length == evidenceIds.length &&
                            audio.evidenceIds.containsAll(evidenceIds);
                        return OutlinedButton.icon(
                          onPressed: audio.busy
                              ? null
                              : playing
                              ? audio.pause
                              : () => audio.playSegments(evidence),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary800,
                            side: AppBorders.side(playing
                                  ? AppColors.primary500
                                  : AppColors.grey200),
                            backgroundColor: playing
                                ? AppColors.primary25
                                : AppColors.grey0,
                            minimumSize: const Size(0, 48),
                            padding: AppSpacing.listTileSmPadding,
                            shape: const StadiumBorder(),
                          ),
                          icon: Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            playing
                                ? context.tr(
                                    'learning.practice.pauseEvidenceAudio',
                                  )
                                : context.tr(
                                    'learning.practice.playEvidenceAudio',
                                    args: {'number': index + 1},
                                  ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
            if (audio != null)
              ListenableBuilder(
                listenable: audio,
                builder: (context, _) => audio.error == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: AppSpacing.top8,
                        child: Text(
                          audio.error!,
                          style: designText(13, color: AppColors.error200),
                        ),
                      ),
              ),
            AppSpacing.gapH20,
            ContextualLookupText.plain(
              question['prompt'] as String,
              style: designHeading(18, height: 1.35),
            ),
            AppSpacing.gapH12,
            if (hasVisualImageOptions(learningItems(question['options']))) ...[
              PracticeImageAnswerGrid(
                options: learningItems(question['options']),
                checked: true,
                selectedOptionId: answer?['optionId'] as String?,
                correctOptionId: answer?['correctOptionId'] as String?,
                keyPrefix: 'review-option-',
                showReviewLabels: true,
              ),
              AppSpacing.gapH8,
            ] else
              for (final (optionIndex, option) in learningItems(
                question['options'],
              ).indexed) ...[
                PracticeAnswerTile(
                  index: optionIndex,
                  text: option['text'] as String,
                  correct: option['id'] == answer?['correctOptionId'],
                  selected: option['id'] == answer?['optionId'],
                  wrong:
                      option['id'] == answer?['optionId'] &&
                      answer?['isCorrect'] == false,
                  label: switch ((
                    option['id'] == answer?['correctOptionId'],
                    option['id'] == answer?['optionId'],
                  )) {
                    (true, true) => context.tr(
                      'learning.practice.correctAndChosen',
                    ),
                    (true, false) => context.tr(
                      'learning.practice.correctAnswer',
                    ),
                    (false, true) => context.tr(
                      'learning.practice.chosenAnswer',
                    ),
                    _ => null,
                  },
                ),
                AppSpacing.gapH8,
              ],
            if (explanation.isNotEmpty)
              FigmaCard(
                padding: AppSpacing.allMd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    learningHeading(
                      context.tr('learning.practice.solutionTitle'),
                      size: 16,
                    ),
                    ContextualLookupText.plain(
                      explanation,
                      style: designText(
                        14,
                        color: AppColors.grey800,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            if (attempt.lesson.kind == 'LISTENING' &&
                attempt.completed &&
                answer?['checked'] == true &&
                controller != null) ...[
              AppSpacing.gapH12,
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) => PracticeAiExplainCard(
                  questionId: questionId,
                  originalExplanation: explanation,
                  ai: controller.aiExplanation(questionId),
                  explaining: controller.isExplaining(questionId),
                  errorText: controller.explainError(questionId),
                  onExplain: () => controller.explainQuestion(questionId),
                  listening: true,
                ),
              ),
            ],
            if ((attempt.content['transcript'] as String? ?? '').isNotEmpty ||
                learningItems(
                  attempt.content['transcriptSegments'],
                ).isNotEmpty) ...[
              AppSpacing.gapH12,
              CustomAppButton(
                text: context.tr('learning.practice.transcriptButton'),
                isSecondary: true,
                icon: const Icon(Icons.receipt_long_outlined, size: 20),
                borderRadius: AppRadius.cardSm,
                onPressed: () => previewPush<void>(
                  context,
                  ListeningTranscript(
                    controller: audio,
                    content: attempt.content,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      ),
      ),
    );
  }
}
