import 'package:flutter/material.dart';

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
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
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
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  quiz.topic.trim().isNotEmpty
                      ? 'Kiểm tra nhanh · ${quiz.topic.trim()}'
                      : 'Kiểm tra nhanh',
                  style: designText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.primary700,
                  ),
                ),
              ),
              if (quizzes.length > 1)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.grey25,
                    borderRadius: AppRadius.pill,
                    border: Border.all(color: AppColors.grey200),
                  ),
                  child: Text(
                    'Câu ${safeIndex + 1}/${quizzes.length}',
                    style: designText(
                      12,
                      weight: FontWeight.w700,
                      color: AppColors.grey800,
                    ),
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
                const SizedBox(height: 10),
                for (int i = 0; i < quiz.options.length; i++) ...[
                  _QuizOptionButton(
                    label: quiz.options[i],
                    index: i,
                    selectedOption: selectedOption,
                    correctIndex: quiz.correctIndex,
                    onTap: answered ? null : () => onSelectOption(safeIndex, i),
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
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCorrect ? AppColors.success0 : AppColors.error0,
                          borderRadius: AppRadius.cardSm,
                          border: Border.all(
                            color: isCorrect ? AppColors.success100 : AppColors.error100,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCorrect ? 'Chính xác!' : 'Chưa đúng rồi, xem giải thích nhé:',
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
                          text: 'Câu tiếp theo (${safeIndex + 2}/${quizzes.length})',
                          borderRadius: AppRadius.pill,
                          fontSize: 14,
                          onPressed: onNextQuestion,
                        ),
                      ] else if (allAnswered && quizzes.length > 1) ...[
                        AppSpacing.gapMd,
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.grey25,
                            borderRadius: AppRadius.cardSm,
                            border: Border.all(color: AppColors.grey200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hoàn thành: $correctTotal/${quizzes.length} câu đúng!',
                                style: designText(
                                  14,
                                  weight: FontWeight.w700,
                                  color: AppColors.grey900,
                                ),
                              ),
                              if (correctTotal < quizzes.length &&
                                  onAskFollowUp != null) ...[
                                const SizedBox(height: 10),
                                CustomAppButton(
                                  key: const Key('miniQuizExplainWrongButton'),
                                  text: 'Nhờ LingoRoad giải thích các câu sai',
                                  borderRadius: AppRadius.pill,
                                  fontSize: 14,
                                  onPressed: () => onAskFollowUp!(
                                    _buildWrongAnswersPrompt(),
                                  ),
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
      height: 6,
      child: Row(
        children: [
          for (int i = 0; i < quizzes.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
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
    final Widget trailingIcon;
    if (answered && isCorrectOption) {
      trailingIcon = const Icon(
        Icons.check_circle_rounded,
        key: ValueKey('correct'),
        size: 18,
        color: AppColors.success200,
      );
    } else if (answered && isSelected && !isCorrectOption) {
      trailingIcon = const Icon(
        Icons.cancel_rounded,
        key: ValueKey('wrong'),
        size: 18,
        color: AppColors.error100,
      );
    } else {
      trailingIcon = const SizedBox.shrink(key: ValueKey('idle'));
    }

    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardSm,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardSm,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Text(
                    badgeLetter,
                    style: designText(12, weight: FontWeight.w700, color: badgeTextColor, height: 1.0),
                  ),
                ),
                const SizedBox(width: 10),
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
