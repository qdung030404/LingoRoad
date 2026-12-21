import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_controller.dart';
import '../ai_tutor/ai_tutor_overlay_host.dart';
import '../ai_tutor/ai_tutor_sheet.dart';
import 'learning_controller.dart';
import 'learning_pages.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'listening_audio.dart';
import 'practice_widgets.dart';
import 'learning_home_navigation.dart';

class LearningAttemptResultView extends StatelessWidget {
  const LearningAttemptResultView({
    super.key,
    required this.owner,
    required this.controller,
    required this.attempt,
    required this.audio,
    required this.onLeave,
    required this.onRetryStandard,
  });

  final LearningController owner;
  final LearningAttemptController controller;
  final LearningAttempt attempt;
  final ListeningAudioController? audio;
  final Future<void> Function() onLeave;
  final Future<void> Function() onRetryStandard;

  int get _wrongCount {
    final result = attempt.json['result'];
    if (result is! Map) return 0;
    final correct = (result['correctCount'] as num?)?.toInt() ?? 0;
    final total = (result['totalQuestions'] as num?)?.toInt() ?? 0;
    return (total - correct).clamp(0, total);
  }

  void _openAiMistakeCoach(BuildContext context, int wrongCount) {
    final tutor = owner.aiTutor;
    if (tutor == null || wrongCount <= 0) return;
    final navContext =
        AiTutorOverlayHost.maybeNavigatorContextOf(context) ?? context;
    unawaited(
      showAiTutorSheet(
        context: navContext,
        controller: tutor,
        vocabularyController: owner.vocabulary,
      ),
    );
    unawaited(
      tutor.explainLessonMistakes(
        attemptId: attempt.id,
        lessonTitle: attempt.lesson.title,
        wrongCount: wrongCount,
      ),
    );
  }

  Widget _buildAiMistakeCoachButton(BuildContext context) {
    final wrong = _wrongCount;
    if (wrong <= 0 || owner.aiTutor == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: AppSpacing.top12,
      child: CustomAppButton(
        key: const Key('learningAskAiMistakesButton'),
        text: context.tr(
          'learning.attempt.askAiMistakes',
          args: {'count': wrong},
        ),
        isSecondary: true,
        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
        borderRadius: AppRadius.pill,
        fontSize: 14,
        onPressed: () => _openAiMistakeCoach(context, wrong),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final defaultSource = switch (attempt.lesson.kind) {
      'READING' => 'reading',
      'LISTENING' => 'listening',
      'GRAMMAR' => 'grammar',
      _ => 'general',
    };
    final wrong = _wrongCount;
    return AiTutorScreenPolicy(
      visible: true,
      bottomClearance: 164,
      screenContext: wrong > 0
          ? (
              screenLabel: context.tr(
                'learning.attempt.mistakesScreenLabel',
                args: {'title': attempt.lesson.title, 'count': wrong},
              ),
              promptSuggestion: context.tr(
                'learning.attempt.mistakesPromptSuggestion',
                args: {'title': attempt.lesson.title},
              ),
            )
          : null,
      child: LookupScope(
        enabled: true,
        vocabulary: owner.vocabulary,
        tutor: owner.aiTutor,
        defaultSource: defaultSource,
        cefr: attempt.lesson.cefrLevel,
        lessonWords: learningItems(attempt.content['keyVocabulary']),
        child: Builder(
          builder: (scopedContext) => _buildResultContent(scopedContext),
        ),
      ),
    );
  }

  Widget _buildResultContent(BuildContext context) {
    if (attempt.lesson.kind == 'LISTENING' ||
        attempt.lesson.kind == 'READING') {
      return _practiceResult(context);
    }
    final result = attempt.json['result'] as Map;
    final levelChange = attempt.levelChange;
    return FigmaPage(
      title: context.tr('learning.attempt.resultTitle'),
      leading: IconButton(onPressed: onLeave, icon: const Icon(Icons.arrow_back)),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final home = ResultHomeButton(enabled: !controller.loading);
              final retry = CustomAppButton(
                text: context.tr('learning.attempt.retry'),
                fontSize: 15,
                isSecondary: true,
                isLoading: controller.loading,
                onPressed: controller.loading ? null : onRetryStandard,
              );
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(15) > 20) {
                return Column(spacing: 8, children: [home, retry]);
              }
              return Row(
                spacing: 8,
                children: [
                  Expanded(child: home),
                  Expanded(child: retry),
                ],
              );
            },
          ),
        ],
      ),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [
          if (controller.error != null)
            LearningError(
              controller.error!,
              retry: () => controller.load(lessonId: attempt.lesson.id),
            ),
          if (levelChange != null) ...[
            _levelChangeBanner(context, levelChange),
            AppSpacing.gapH16,
          ],
          learningHeading(attempt.lesson.title, size: 28),
          AppSpacing.gapH16,
          if (attempt.content['passage'] case final String passage) ...[
            PassageCard(passage: passage, practice: true),
            AppSpacing.gapH16,
          ],
          LearningCard(
            children: [
              learningHeading(
                context.tr('learning.attempt.completedTitle'),
                size: 24,
              ),
              learningHeading(
                context.tr(
                  'learning.attempt.correctCount',
                  args: {
                    'correct': result['correctCount'],
                    'total': result['totalQuestions'],
                  },
                ),
                size: 28,
              ),
              learningBody(
                context.tr('learning.attempt.standardResultNote'),
              ),
              _buildAiMistakeCoachButton(context),
            ],
          ),
          AppSpacing.gapH16,
          if (attempt.content['transcript'] case final String transcript) ...[
            LearningCard(
              children: [
                learningHeading(context.tr('learning.attempt.transcriptTitle')),
                ContextualLookupText.plain(
                  transcript,
                  style: designText(
                    16,
                    color: AppColors.grey800,
                    height: 1.5,
                  ),
                ),
              ],
            ),
            AppSpacing.gapH16,
          ],
          for (final (qIndex, q) in attempt.questions.indexed) ...[
            LearningResultQuestionCard(
              index: qIndex,
              prompt: q['prompt'] as String,
              options: learningItems(q['options']),
              answer: attempt.answer(q['id'] as String),
            ),
            AppSpacing.gapH12,
          ],
        ],
      ),
    );
  }

  Widget _practiceResult(BuildContext context) {
    final result = attempt.json['result'] as Map;
    final isListening = attempt.lesson.kind == 'LISTENING';
    final nextLessons = owner.lessons.where(
      (lesson) =>
          lesson.kind == attempt.lesson.kind &&
          lesson.id != attempt.lesson.id &&
          lesson.cefrLevel == attempt.lesson.cefrLevel &&
          lesson.state != 'COMPLETED',
    );
    final next = nextLessons.isNotEmpty ? nextLessons.first : null;
    final levelChange = attempt.levelChange;
    return FigmaPage(
      title: context.tr('learning.attempt.resultTitle'),
      titleStyle: designHeading(18),
      leading: IconButton(
        tooltip: context.tr('learning.attempt.backTooltip'),
        onPressed: onLeave,
        icon: isListening
            ? const FigmaAsset('intro/imgVuesaxLinearArrowLeft', size: 24)
            : const Icon(Icons.arrow_back),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final home = ResultHomeButton(enabled: !controller.loading);
              final review = CustomAppButton(
                isSecondary: true,
                fontSize: 14,
                text: context.tr('learning.attempt.reviewAnswers'),
                onPressed: controller.loading
                    ? null
                    : () => previewPush<void>(
                        context,
                        PracticeReviewPage(
                          attempt: attempt,
                          audio: audio,
                          controller: controller,
                        ),
                      ),
              );
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(15) > 20) {
                return Column(spacing: 8, children: [home, review]);
              }
              return Row(
                spacing: 8,
                children: [
                  Expanded(child: home),
                  Expanded(child: review),
                ],
              );
            },
          ),
          AppSpacing.gapH8,
          LayoutBuilder(
            builder: (context, constraints) {
              final retry = CustomAppButton(
                text: context.tr('learning.attempt.retry'),
                fontSize: 14,
                isSecondary: true,
                onPressed: controller.loading
                    ? null
                    : () => controller.load(lessonId: attempt.lesson.id),
              );
              final nextAction = CustomAppButton(
                text: next == null
                    ? context.tr('learning.attempt.backToList')
                    : context.tr('learning.attempt.nextLesson'),
                fontSize: 14,
                isSecondary: true,
                onPressed: controller.loading
                    ? null
                    : () async {
                        if (next == null) {
                          await onLeave();
                          return;
                        }
                        await openLearningLesson(
                          context,
                          owner,
                          lessonId: next.id,
                        );
                      },
              );
              if (constraints.maxWidth < 328 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(spacing: 8, children: [retry, nextAction]);
              }
              return Row(
                spacing: 8,
                children: [
                  Expanded(child: retry),
                  Expanded(child: nextAction),
                ],
              );
            },
          ),
        ],
      ),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [
          if (controller.error != null)
            LearningError(
              controller.error!,
              retry: () => controller.load(lessonId: attempt.lesson.id),
            ),
          if (levelChange != null) ...[
            _levelChangeBanner(context, levelChange),
            AppSpacing.gapH16,
          ],
          learningHeading(attempt.lesson.title, size: 28),
          AppSpacing.gapH6,
          learningBody(
            isListening
                ? context.tr('learning.attempt.listeningResultNote')
                : context.tr('learning.attempt.readingResultNote'),
            size: 14,
          ),
          AppSpacing.gapH16,
          FigmaCard(
            padding: AppSpacing.all20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        shape: BoxShape.circle,
                      ),
                      child: const FigmaAsset('practice/imgFrame74', size: 40),
                    ),
                    AppSpacing.gapW14,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('learning.attempt.completedTitle'),
                            style: designText(
                              14,
                              weight: FontWeight.w500,
                              color: AppColors.primary700,
                            ),
                          ),
                          AppSpacing.gapH4,
                          learningHeading(
                            context.tr(
                              'learning.attempt.correctCount',
                              args: {
                                'correct': result['correctCount'],
                                'total': result['totalQuestions'],
                              },
                            ),
                            size: 26,
                          ),
                        ],
                      ),
                    ),
                    if (attempt.lesson.cefrLevel case final String level) ...[
                      AppSpacing.gapW12,
                      PreviewLevelBadge(label: level),
                    ],
                  ],
                ),
                if (attempt.questions.isNotEmpty) ...[
                  const Padding(
                    padding: AppSpacing.vertical16,
                    child: Divider(height: 1, color: AppColors.grey100),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (qIdx, q) in attempt.questions.indexed)
                        _resultQuestionChip(
                          context,
                          qIdx + 1,
                          attempt.answer(q['id'] as String)?['isCorrect'] ==
                              true,
                        ),
                    ],
                  ),
                ],
                _buildAiMistakeCoachButton(context),
              ],
            ),
          ),
          AppSpacing.gapH16,
          FigmaCard(
            padding: AppSpacing.allMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: isListening
                  ? [
                      _resultGuideRow(
                        'listen-intro/imgVuesaxBulkRefresh',
                        22,
                        context.tr('learning.attempt.listeningGuide1'),
                      ),
                      _resultGuideRow(
                        'practice/imgVuesaxLinearHeadphone',
                        20,
                        context.tr('learning.attempt.listeningGuide2'),
                      ),
                      _resultGuideRow(
                        'reading/imgVuesaxLinearMessageQuestion',
                        20,
                        context.tr('learning.attempt.listeningGuide3'),
                      ),
                    ]
                  : [
                      _resultGuideRow(
                        'home-v2/imgVuesaxBulkBook',
                        22,
                        context.tr('learning.attempt.readingGuide1'),
                      ),
                      _resultGuideRow(
                        'reading/imgVuesaxLinearMessageQuestion',
                        20,
                        context.tr('learning.attempt.readingGuide2'),
                      ),
                    ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultQuestionChip(BuildContext context, int number, bool isRight) =>
      Container(
    padding: AppSpacing.pillPadding,
    decoration: BoxDecoration(
      color: isRight ? AppColors.primary25 : AppColors.warning0,
      borderRadius: AppRadius.tagRadius,
      border: AppBorders.solid(isRight ? AppColors.primary200 : AppColors.amber400),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FigmaAsset(
          isRight
              ? 'review/imgVuesaxLinearTickCircle'
              : 'review/imgVuesaxLinearInfoCircle',
          size: 16,
        ),
        AppSpacing.gapW6,
        Text(
          context.tr(
            'learning.attempt.questionNumber',
            args: {'number': number},
          ),
          style: designText(
            13,
            weight: FontWeight.w500,
            color: isRight ? AppColors.emeraldForest : AppColors.amber600,
          ),
        ),
      ],
    ),
  );

  Widget _resultGuideRow(String asset, double iconSize, String text) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          shape: BoxShape.circle,
        ),
        child: FigmaAsset(asset, size: iconSize),
      ),
      AppSpacing.gapW12,
      Expanded(
        child: Text(
          text,
          style: designText(
            14,
            weight: FontWeight.w500,
            color: AppColors.grey900,
            height: 1.4,
          ),
        ),
      ),
    ],
  );

  Widget _levelChangeBanner(BuildContext context, Json change) {
    final isUp = change['direction'] == 'UP';
    final kindLabel = learningKindLabel(change['kind'] as String? ?? 'READING');
    final toCefr = change['to'] as String? ?? '';
    return Container(
      key: const Key('learningLevelChangeBanner'),
      padding: AppSpacing.allMd,
      decoration: BoxDecoration(
        color: isUp ? AppColors.primary25 : AppColors.amber35,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(isUp ? AppColors.primary300 : AppColors.amber140),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: isUp ? AppColors.primary700 : AppColors.amber800,
          ),
          AppSpacing.gapW12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isUp
                      ? context.tr(
                          'learning.attempt.levelUpTitle',
                          args: {'kind': kindLabel, 'cefr': toCefr},
                        )
                      : context.tr(
                          'learning.attempt.levelDownTitle',
                          args: {'kind': kindLabel, 'cefr': toCefr},
                        ),
                  style: designText(
                    16,
                    weight: FontWeight.w700,
                    color: AppColors.grey900,
                  ),
                ),
                AppSpacing.gapH4,
                Text(
                  isUp
                      ? context.tr(
                          'learning.attempt.levelUpBody',
                          args: {'cefr': toCefr},
                        )
                      : context.tr(
                          'learning.attempt.levelDownBody',
                          args: {'cefr': toCefr},
                        ),
                  style: designText(14, color: AppColors.grey800, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
