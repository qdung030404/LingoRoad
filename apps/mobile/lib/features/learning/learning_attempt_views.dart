part of 'learning_pages.dart';

extension _LearningAttemptPageViews on _LearningAttemptPageState {
  Widget _listeningAnswerOption(
    Json option,
    int optionIndex,
    String questionId,
    Json? answer,
    bool blocked,
  ) {
    final selected = controller.selected(questionId) == option['id'];
    final checked = answer?['checked'] == true;
    final correct = checked && answer?['correctOptionId'] == option['id'];
    final wrong = checked && selected && answer?['isCorrect'] != true;
    return PracticeAnswerTile(
      key: ValueKey('learning-option-${option['id']}'),
      index: optionIndex,
      text: option['text'] as String,
      selected: selected,
      correct: correct,
      wrong: wrong,
      label: correct
          ? context.tr('learning.attempt.optionCorrect')
          : wrong
          ? context.tr('learning.attempt.optionWrong')
          : null,
      onTap: checked || blocked
          ? null
          : () => controller.select(questionId, option['id'] as String),
    );
  }

  Widget _answerOption(
    Json option,
    String questionId,
    Json? answer,
    bool blocked,
  ) {
    final selected = controller.selected(questionId) == option['id'];
    final checked = answer?['checked'] == true;
    final correct = checked && answer?['correctOptionId'] == option['id'];
    final wrong = checked && selected && answer?['isCorrect'] != true;
    return Material(
      color: correct
          ? AppColors.primary25
          : wrong
          ? AppColors.error10
          : selected
          ? AppColors.grey50
          : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardSm,
        side: AppBorders.side(correct
              ? AppColors.primary500
              : wrong
              ? AppColors.materialRedAccent
              : selected
              ? AppColors.grey900
              : AppColors.grey200),
      ),
      child: InkWell(
        key: ValueKey('learning-option-${option['id']}'),
        borderRadius: AppRadius.cardSm,
        onTap: checked || blocked
            ? null
            : () => controller.select(questionId, option['id'] as String),
        child: Padding(
          padding: AppSpacing.allMd,
          child: Row(
            children: [
              Icon(
                correct
                    ? Icons.check_circle
                    : selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: correct ? AppColors.primary500 : AppColors.grey800,
              ),
              AppSpacing.gapW12,
              Expanded(
                child: ContextualLookupText.plain(
                  option['text'] as String,
                  style: designText(16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _AttemptActivityStatus extends StatelessWidget {
  const _AttemptActivityStatus({
    required this.activityNotifier,
    required this.outbox,
    required this.isReadingLesson,
    required this.listening,
    required this.hasControllerError,
  });

  final ValueNotifier<ActivityCollector?> activityNotifier;
  final ActivityOutbox? outbox;
  final bool isReadingLesson;
  final bool listening;
  final bool hasControllerError;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ActivityCollector?>(
      valueListenable: activityNotifier,
      builder: (context, activity, _) {
        if (activity == null && outbox == null) {
          return const SizedBox.shrink();
        }
        return AnimatedBuilder(
          animation: Listenable.merge([activity, outbox]),
          builder: (context, _) {
            final activityError = activity?.error;
            final outboxError = outbox?.error;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (listening &&
                    !hasControllerError &&
                    (activityError != null || outboxError != null))
                  LearningError(
                    context.tr('learning.attempt.activitySavePending'),
                    retry: () {
                      if (activityError != null) {
                        activity?.start();
                      } else {
                        outbox?.flush();
                      }
                    },
                  ),
                if (!listening && activityError != null)
                  LearningError(activityError, retry: activity!.start),
                if (!listening && outboxError != null)
                  LearningError(
                    outboxError,
                    retry: () => outbox!.flush(),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
