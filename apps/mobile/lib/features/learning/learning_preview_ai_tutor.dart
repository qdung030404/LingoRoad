part of 'learning_preview.dart';

extension _LearningPreviewAiTutor on _LearningPreviewState {
  void _syncAiTutorBubbleState() {
    final next = aiTutor?.bubbleEnabled ?? true;
    if (_aiTutorBubbleEnabled.value != next) {
      _aiTutorBubbleEnabled.value = next;
    }
  }

  void _onPreviewScroll(ScrollNotification notification) {
    if (aiTutor == null || !_aiTutorBubbleEnabled.value) return;
    if (notification is ScrollStartNotification ||
        notification is ScrollUpdateNotification) {
      if (!_isTutorScrollDimmed.value) {
        _isTutorScrollDimmed.value = true;
      }
      _tutorScrollDimTimer?.cancel();
      _tutorScrollDimTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) _isTutorScrollDimmed.value = false;
      });
    }
  }

  void _openAiTutorSheet() {
    final ctrl = aiTutor;
    if (ctrl == null) return;
    unawaited(
      showAiTutorSheet(
        context: context,
        controller: ctrl,
        vocabularyController: vocabularyController,
        onOpenLesson: _openTutorLesson,
        onOpenPracticePrompt: _openTutorPracticePrompt,
      ),
    );
  }

  void _openTutorPracticePrompt(TutorPracticePromptCard card) {
    if (card.skill == 'WRITING') {
      final item = WritingPracticeItem(
        id: 'ai-tutor-${DateTime.now().millisecondsSinceEpoch}',
        skillCode: 'writing.ai_tutor',
        cefrLevel: card.cefr,
        prompt: card.promptEn,
        rubricCriteria: const {'minWords': 40, 'maxWords': 150},
        isCustomPrompt: true,
      );
      previewPush<bool>(
        context,
        WritingTaskPage(
          model: model,
          item: item,
          evaluationService: writing,
          onEvaluated: (result, essay) {
            final statusText = '${result.levelEvaluation.labelVi} (${card.cefr})';
            final highlights = <String>[
              ...result.improvementSteps.take(3),
              if (result.feedback.isNotEmpty)
                'Gợi ý sửa: "${result.feedback.first.originalSentence}" → "${result.feedback.first.suggestion}"',
            ];
            final detailedErrors = result.feedback
                .take(5)
                .map(
                  (f) =>
                      '"${f.originalSentence}" (${f.issueVi}) → "${f.suggestion}"',
                )
                .toList();
            aiTutor?.recordEvaluationSummary(
              TutorEvaluationSummaryCard(
                skill: 'WRITING',
                title: card.title,
                scoreLabel: statusText,
                summaryVi: result.levelEvaluation.summaryVi.isNotEmpty
                    ? result.levelEvaluation.summaryVi
                    : result.overallCommentVi,
                highlights: highlights,
                submittedText: essay.trim(),
                detailedErrors: detailedErrors,
                followUpPrompt:
                    'Giải thích kỹ hơn các lỗi ngữ pháp tiếng Anh và cách cải thiện cho bài viết tiếng Anh "${card.title}" giúp mình.',
              ),
            );
          },
        ),
      ).then((reopenChat) {
        if (reopenChat == true && mounted) {
          _openAiTutorSheet();
        }
      });
      return;
    }

    if (card.skill == 'SPEAKING_READ_ALOUD' &&
        aiTutor != null &&
        _accountId != null) {
      previewPush<bool>(
        context,
        AiTutorReadAloudPage(
          card: card,
          controller: aiTutor!,
          accountId: _accountId,
        ),
      ).then((reopenChat) {
        if (reopenChat == true && mounted) {
          _openAiTutorSheet();
        }
      });
      return;
    }

    _updateState(() => skill = PracticeSkill.speaking);
    switchTab(3);
  }

  void _openTutorLesson(TutorLessonCard card) {
    final lc = learning;
    if (lc == null || card.lessonId.isEmpty) return;
    if (card.kind.toUpperCase() == 'GRAMMAR' && lc.grammar != null) {
      openUncompletedGrammarCard(
        context,
        lc,
        lessonId: card.lessonId,
        lessonCode: card.lessonCode.isNotEmpty ? card.lessonCode : null,
        grammarTopicCode: card.grammarTopicCode,
        title: card.title,
      );
      return;
    }
    unawaited(openLearningLesson(context, lc, lessonId: card.lessonId));
  }

  void _hideAiTutorBubbleWithSnackBar() {
    final ctrl = aiTutor;
    if (ctrl == null) return;
    unawaited(ctrl.setBubbleEnabled(false));
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'Đã ẩn Trợ lý AI nổi. Bạn có thể bật lại trong Hồ sơ → Cài đặt.',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => unawaited(ctrl.setBubbleEnabled(true)),
          ),
        ),
      );
  }
}
