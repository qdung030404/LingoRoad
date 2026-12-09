part of 'learning_pages.dart';

extension _LearningAttemptPageHelpers on _LearningAttemptPageState {
  Widget _result(LearningAttempt attempt) => LearningAttemptResultView(
    owner: widget.owner,
    controller: controller,
    attempt: attempt,
    audio: _audio,
    onLeave: leave,
    onRetryStandard: () async {
      final lessonId = attempt.lesson.id;
      await _audio?.pause();
      if (!mounted) return;
      await controller.load(lessonId: lessonId);
    },
  );

  Widget _passageCard(
    LearningAttempt attempt,
    String passage, {
    String? highlightText,
  }) {
    final vocabulary = widget.owner.vocabulary;
    final tutor = widget.owner.aiTutor;
    return PassageCard(
      passage: passage,
      highlightText: highlightText,
      practice: true,
      onExpandedChanged: (expanded) => _viewingPassage = expanded,
      onInteraction: () => activity?.touch(),
      onLookupWord: vocabulary == null && tutor == null
          ? null
          : (context, wordRange) async {
              if (_viewingWord || !controller.active) return;
              _viewingWord = true;
              _touchImmediately();
              try {
                await showReadingWordLookup(
                  context: context,
                  passage: passage,
                  wordRange: wordRange,
                  lessonWords: learningItems(attempt.content['keyVocabulary']),
                  cefr: attempt.lesson.cefrLevel,
                  vocabulary: vocabulary,
                  tutor: tutor,
                  onInteraction: _touchImmediately,
                  onTutorChanged: (showing) {
                    _viewingWordTutor = showing;
                    if (!showing && mounted) _touchImmediately();
                  },
                );
              } finally {
                _viewingWord = false;
                if (mounted) _touchImmediately();
              }
            },
    );
  }

  Future<void> _chooseQuestion(LearningAttempt attempt, int current) async {
    final questions = attempt.questions;
    final firstUnchecked = questions.indexWhere(
      (question) =>
          attempt.answer(question['id'] as String)?['checked'] != true,
    );
    final index = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                sheetContext.tr('learning.attempt.questionListTitle'),
                style: designHeading(20),
              ),
              for (final (i, question) in questions.indexed)
                ListTile(
                  title: Text(
                    sheetContext.tr(
                      'learning.attempt.questionNumber',
                      args: {'number': i + 1},
                    ),
                  ),
                  selected: i == current,
                  subtitle: Text(
                    attempt.answer(question['id'] as String)?['checked'] == true
                        ? sheetContext.tr('learning.attempt.checked')
                        : sheetContext.tr('learning.attempt.unchecked'),
                  ),
                  enabled: firstUnchecked < 0 || i <= firstUnchecked,
                  onTap: () => Navigator.pop(sheetContext, i),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && index != null && index != current) {
      await controller.move('QUIZ', index);
    }
  }
}
