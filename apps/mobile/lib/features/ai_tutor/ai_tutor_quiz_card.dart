import 'package:flutter/material.dart';
import 'package:mobile/core/learning_sounds.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_models.dart';

class TutorMiniQuizView extends StatelessWidget {
  const TutorMiniQuizView({
    super.key,
    required this.quizzes,
    required this.quizAnswers,
    required this.currentIndex,
    required this.onSelectOption,
    required this.onNextQuestion,
    this.onAskFollowUp,
  });

  final List<TutorMiniQuiz> quizzes;
  final Map<int, int> quizAnswers;
  final int currentIndex;
  final void Function(int questionIndex, int optionIndex) onSelectOption;
  final VoidCallback onNextQuestion;
  final ValueChanged<String>? onAskFollowUp;

  String _buildWrongAnswersPrompt() {
    final wrongDetails = <String>[];
    for (int i = 0; i < quizzes.length; i++) {
      final selected = quizAnswers[i];
      final q = quizzes[i];
      if (selected == null || selected == q.correctIndex) continue;
      final chosenText = (selected >= 0 && selected < q.options.length)
          ? q.options[selected]
          : '';
      final correctText =
          (q.correctIndex >= 0 && q.correctIndex < q.options.length)
          ? q.options[q.correctIndex]
          : '';
      wrongDetails.add(
        'Câu ${i + 1} ("${q.question}"): chọn "$chosenText", đáp án đúng là "$correctText"',
      );
    }
    final prompt =
        'Giải thích chi tiết giúp mình các câu làm sai: ${wrongDetails.join('; ')}.';
    if (prompt.length <= 480) return prompt;
    return '${prompt.substring(0, 479)}…';
  }

  @override
  Widget build(BuildContext context) {
    if (quizzes.isEmpty) return const SizedBox.shrink();
    final safeIndex = currentIndex.clamp(0, quizzes.length - 1);
    final quiz = quizzes[safeIndex];
    final selectedOption = quizAnswers[safeIndex];
    final answered = selectedOption != null;
    final isCorrect = answered && selectedOption == quiz.correctIndex;
    final isLast = safeIndex >= quizzes.length - 1;

    var answeredCount = 0;
    var correctTotal = 0;
    for (int i = 0; i < quizzes.length; i++) {
      if (quizAnswers.containsKey(i)) {
        answeredCount++;
        if (quizAnswers[i] == quizzes[i].correctIndex) {
          correctTotal++;
        }
      }
    }
    final allAnswered = answeredCount >= quizzes.length;

    return Container(
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (quizzes.length > 1) ...[
            _SegmentedQuizProgressBar(
              quizzes: quizzes,
              quizAnswers: quizAnswers,
              currentIndex: safeIndex,
            ),
            AppSpacing.gapH10,
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  quiz.topic.trim().isNotEmpty
                      ? context.tr('ai_tutor.quiz.headerWithTopic', args: {'topic': quiz.topic.trim()})
                      : context.tr('ai_tutor.quiz.header'),
                  style: designText(12, weight: FontWeight.w700, color: AppColors.primary700),
                ),
              ),
              if (quizzes.length > 1)
                Container(
                  padding: AppSpacing.pillSmPadding,
                  decoration: const BoxDecoration(
                    color: AppColors.grey25,
                    borderRadius: AppRadius.pill,
                    border: AppBorders.outline,
                  ),
                  child: Text(
                    context.tr(
                      'ai_tutor.quiz.questionCounter',
                      args: {'current': safeIndex + 1, 'total': quizzes.length},
                    ),
                    style: designText(12, weight: FontWeight.w700, color: AppColors.grey800),
                  ),
                ),
            ],
          ),
          AppSpacing.gapSm,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Column(
              key: ValueKey<int>(safeIndex),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quiz.question,
                  style: designText(
                    15,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.4,
                  ),
                ),
                AppSpacing.gapH10,
                for (int i = 0; i < quiz.options.length; i++) ...[
                  _QuizOptionButton(
                    label: quiz.options[i],
                    index: i,
                    selectedOption: selectedOption,
                    correctIndex: quiz.correctIndex,
                    onTap: answered ? null : () {
                      final correct = i == quiz.correctIndex;
                      (correct ? LearningCue.correct : LearningCue.retry).play();
                      onSelectOption(safeIndex, i);
                    },
                  ),
                  if (i < quiz.options.length - 1) AppSpacing.gapSm,
                ],
              ],
            ),
          ),
          AnimatedSize(
            duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: answered
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSpacing.gapMd,
                      Container(
                        width: double.infinity,
                        padding: AppSpacing.all12,
                        decoration: BoxDecoration(
                          color: isCorrect ? AppColors.success0 : AppColors.error0,
                          borderRadius: AppRadius.cardSm,
                          border: AppBorders.solid(
                            isCorrect ? AppColors.success100 : AppColors.error100,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCorrect
                                  ? context.tr('ai_tutor.quiz.correct')
                                  : context.tr('ai_tutor.quiz.incorrect'),
                              style: designText(
                                13,
                                weight: FontWeight.w700,
                                color: isCorrect ? AppColors.success300 : AppColors.error200,
                              ),
                            ),
                            if (quiz.explanationVi.trim().isNotEmpty) ...[
                              AppSpacing.gapXs,
                              Text(
                                quiz.explanationVi.trim(),
                                style: designText(13, color: AppColors.grey800, height: 1.4),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!isLast) ...[
                        AppSpacing.gapMd,
                        CustomAppButton(
                          text: context.tr(
                            'ai_tutor.quiz.nextQuestion',
                            args: {'next': safeIndex + 2, 'total': quizzes.length},
                          ),
                          borderRadius: AppRadius.pill,
                          fontSize: 14,
                          onPressed: () {
                            LearningCue.advance.play();
                            onNextQuestion();
                          },
                        ),
                      ] else if (allAnswered && quizzes.length > 1) ...[
                        AppSpacing.gapMd,
                        Container(
                          width: double.infinity,
                          padding: AppSpacing.all12,
                          decoration: const BoxDecoration(
                            color: AppColors.grey25,
                            borderRadius: AppRadius.cardSm,
                            border: AppBorders.outline,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'ai_tutor.quiz.completedSummary',
                                  args: {'correct': correctTotal, 'total': quizzes.length},
                                ),
                                style: designText(14, weight: FontWeight.w700, color: AppColors.grey900),
                              ),
                              if (correctTotal < quizzes.length && onAskFollowUp != null) ...[
                                AppSpacing.gapH10,
                                CustomAppButton(
                                  key: const Key('miniQuizExplainWrongButton'),
                                  text: context.tr('ai_tutor.quiz.explainWrongButton'),
                                  borderRadius: AppRadius.pill,
                                  fontSize: 14,
                                  onPressed: () => onAskFollowUp!(_buildWrongAnswersPrompt()),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _SegmentedQuizProgressBar extends StatelessWidget {
  const _SegmentedQuizProgressBar({
    required this.quizzes,
    required this.quizAnswers,
    required this.currentIndex,
  });

  final List<TutorMiniQuiz> quizzes;
  final Map<int, int> quizAnswers;
  final int currentIndex;

  Color _segmentColor(int index) {
    final answer = quizAnswers[index];
    if (answer != null) {
      return answer == quizzes[index].correctIndex
          ? AppColors.success100
          : AppColors.error100;
    }
    if (index == currentIndex) {
      return AppColors.primary500;
    }
    return AppColors.grey100;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('miniQuizSegmentedProgressBar'),
      height: AppSpacing.s6,
      child: Row(
        children: [
          for (int i = 0; i < quizzes.length; i++) ...[
            if (i > 0) AppSpacing.gapW4,
            Expanded(
              child: AnimatedContainer(
                key: Key('miniQuizSegment_$i'),
                duration: const Duration(milliseconds: 180),
                height: 6,
                decoration: BoxDecoration(
                  color: _segmentColor(i),
                  borderRadius: AppRadius.pill,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuizOptionButton extends StatelessWidget {
  const _QuizOptionButton({
    required this.label,
    required this.index,
    required this.selectedOption,
    required this.correctIndex,
    required this.onTap,
  });

  final String label;
  final int index;
  final int? selectedOption;
  final int correctIndex;
  final VoidCallback? onTap;

  static const List<String> _optionLetters = ['A', 'B', 'C', 'D', 'E', 'F'];

  @override
  Widget build(BuildContext context) {
    final answered = selectedOption != null;
    final isSelected = selectedOption == index;
    final isCorrectOption = index == correctIndex;
    final badgeLetter = index < _optionLetters.length
        ? _optionLetters[index]
        : '${index + 1}';

    Color bg = AppColors.grey0;
    Color border = AppColors.grey200;
    Color textColor = AppColors.grey900;
    Color badgeBg = AppColors.grey25;
    Color badgeBorder = AppColors.grey200;
    Color badgeTextColor = AppColors.grey800;

    if (answered) {
      if (isCorrectOption) {
        bg = AppColors.success0;
        border = AppColors.success100;
        textColor = AppColors.success300;
        badgeBg = AppColors.success0;
        badgeBorder = AppColors.success100;
        badgeTextColor = AppColors.success300;
      } else if (isSelected) {
        bg = AppColors.error0;
        border = AppColors.error100;
        textColor = AppColors.error200;
        badgeBg = AppColors.error0;
        badgeBorder = AppColors.error100;
        badgeTextColor = AppColors.error200;
      }
    }

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dur = reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final Widget trailingIcon = answered && isCorrectOption
        ? const Icon(Icons.check_circle_rounded, key: ValueKey('correct'), size: 18, color: AppColors.success200)
        : answered && isSelected && !isCorrectOption
        ? const Icon(Icons.cancel_rounded, key: ValueKey('wrong'), size: 18, color: AppColors.error100)
        : const SizedBox.shrink(key: ValueKey('idle'));

    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardSm,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardSm,
          child: Padding(
            padding: AppSpacing.tilePadding,
            child: Row(
              children: [
                AnimatedContainer(
                  key: Key('miniQuizOptionBadge_$index'),
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                    border: AppBorders.solid(badgeBorder),
                  ),
                  child: Text(
                    badgeLetter,
                    style: designText(12, weight: FontWeight.w700, color: badgeTextColor, height: 1.0),
                  ),
                ),
                AppSpacing.gapW10,
                Expanded(
                  child: Text(
                    label,
                    style: designText(14, weight: FontWeight.w500, color: textColor),
                  ),
                ),
                AnimatedSwitcher(
                  duration: dur,
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: trailingIcon,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
