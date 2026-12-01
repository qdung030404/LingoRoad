import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_models.dart';
import 'ai_tutor_cards.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_models.dart';

Future<void> showAiTutorSheet({
  required BuildContext context,
  required AiTutorController controller,
  required VocabularyController? vocabularyController,
  required void Function(TutorLessonCard card) onOpenLesson,
  void Function(TutorPracticePromptCard card)? onOpenPracticePrompt,
}) {
  unawaited(controller.loadSuggestions());
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _AiTutorSheetContent(
      controller: controller,
      vocabularyController: vocabularyController,
      onOpenLesson: (card) {
        Navigator.of(sheetContext).pop();
        onOpenLesson(card);
      },
      onOpenPracticePrompt: onOpenPracticePrompt == null
          ? null
          : (card) {
              Navigator.of(sheetContext).pop();
              onOpenPracticePrompt(card);
            },
    ),
  );
}

class _AiTutorSheetContent extends StatefulWidget {
  const _AiTutorSheetContent({
    required this.controller,
    required this.vocabularyController,
    required this.onOpenLesson,
    this.onOpenPracticePrompt,
  });

  final AiTutorController controller;
  final VocabularyController? vocabularyController;
  final void Function(TutorLessonCard card) onOpenLesson;
  final void Function(TutorPracticePromptCard card)? onOpenPracticePrompt;

  @override
  State<_AiTutorSheetContent> createState() => _AiTutorSheetContentState();
}

class _AiTutorSheetContentState extends State<_AiTutorSheetContent> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _handleChipTap(TutorSuggestion s) {
    if (s.quickAction == 'VOCAB_EXPLAIN') {
      widget.controller.startVocabExplainFlow();
      _scrollToBottom();
      return;
    }
    if (s.quickAction == 'LESSON_RECOMMEND') {
      widget.controller.startLessonRecommendFlow();
      _scrollToBottom();
      return;
    }
    if (s.quickAction == 'PRACTICE_PROMPT') {
      widget.controller.startPracticePromptFlow();
      _scrollToBottom();
      return;
    }
    _send(s.prompt, s.quickAction);
  }

  void _send([String? overrideText, String? quickAction]) {
    final text = (overrideText ?? _input.text).trim();
    if (text.isEmpty || widget.controller.isSending) return;
    if (overrideText == null) {
      _input.clear();
    }
    unawaited(
      widget.controller
          .sendMessage(text, quickAction: quickAction)
          .then((_) => _scrollToBottom()),
    );
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _handleSaveVocab(
    String messageId,
    TutorVocabCard card,
  ) async {
    final vocab = widget.vocabularyController;
    if (vocab == null) {
      _showToast('Vui lòng đăng nhập để lưu từ vựng.');
      return;
    }

    try {
      await vocab.loadDecks();
    } catch (_) {
      // Proceed with cached decks if refresh fails
    }
    if (!mounted) return;

    final selectedDeck = await _pickOrCreateDeck(vocab);
    if (selectedDeck == null || !mounted) return;

    try {
      await vocab.createWord(selectedDeck.id, {
        'english': card.word,
        'meaning': card.meaningVi,
        'partOfSpeech': card.partOfSpeech,
        'example': card.exampleEn,
        if (card.phonetic.isNotEmpty) 'phonetic': card.phonetic,
        if (card.exampleVi.isNotEmpty) 'translation': card.exampleVi,
        'acceptedAnswers': <String>[],
      });
      widget.controller.markVocabSaved(messageId, selectedDeck.name);
      if (!mounted) return;
      _showToast('Đã lưu "${card.word}" vào bộ "${selectedDeck.name}".');
    } catch (e) {
      if (!mounted) return;
      _showToast(vocab.message(e));
    }
  }

  Future<VocabularyDeck?> _pickOrCreateDeck(VocabularyController vocab) async {
    final decks = vocab.decks;
    return showDialog<VocabularyDeck>(
      context: context,
      builder: (dialogContext) {
        var creating = false;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.dialogRadius,
            ),
            title: Text(
              'Chọn bộ từ vựng để lưu',
              style: designHeading(18, color: AppColors.grey900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: decks.isEmpty
                  ? Text(
                      'Bạn chưa có bộ từ vựng nào. Bấm "Tạo bộ mới" để tạo bộ "Từ vựng AI Tutor" nhé.',
                      style: designText(
                        14,
                        color: AppColors.grey700,
                        height: 1.45,
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: decks.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final deck = decks[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            deck.name,
                            style: designText(
                              15,
                              weight: FontWeight.w600,
                              color: AppColors.grey900,
                            ),
                          ),
                          subtitle: Text(
                            '${deck.totalWords} từ',
                            style: designText(12, color: AppColors.grey600),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.grey500,
                          ),
                          onTap: () => Navigator.of(dialogContext).pop(deck),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: creating
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Hủy'),
              ),
              if (decks.isEmpty)
                TextButton(
                  onPressed: creating
                      ? null
                      : () async {
                          setDialogState(() => creating = true);
                          try {
                            final created = await vocab.createDeck(
                              'Từ vựng AI Tutor',
                            );
                            await vocab.loadDecks();
                            if (!dialogContext.mounted) return;
                            if (vocab.decks.isEmpty) {
                              Navigator.of(dialogContext).pop();
                              _showToast(
                                'Không tải được bộ từ vựng vừa tạo. Vui lòng thử lại.',
                              );
                              return;
                            }
                            final createdId = created['id']?.toString();
                            final target = vocab.decks.firstWhere(
                              (d) => d.id == createdId,
                              orElse: () => vocab.decks.first,
                            );
                            Navigator.of(dialogContext).pop(target);
                          } catch (e) {
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            _showToast(vocab.message(e));
                          }
                        },
                  child: Text(creating ? 'Đang tạo...' : 'Tạo bộ mới'),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showToast(String msg) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.cardRadius,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, sheetScrollController) => SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.bottomSheetRadius,
              boxShadow: AppShadows.level2,
            ),
            child: AnimatedBuilder(
              animation: widget.controller,
              builder: (context, _) {
                final ctrl = widget.controller;
                return Column(
                  children: [
                    _SheetHeader(
                      cefr: ctrl.currentCefr,
                      remainingQuota: ctrl.remainingDailyQuota,
                      dailyLimit: ctrl.dailyLimit,
                      hasMessages: ctrl.messages.isNotEmpty,
                      onClear: ctrl.clearHistory,
                      onClose: () => Navigator.of(context).pop(),
                    ),
                    _QuickActionChips(
                      suggestions: ctrl.suggestions,
                      enabled: !ctrl.isSending,
                      onTapChip: _handleChipTap,
                    ),
                    const Divider(height: 1, color: AppColors.grey200),
                    Expanded(
                      child: ctrl.messages.isEmpty
                          ? _EmptyTutorState(
                              cefr: ctrl.currentCefr,
                              onSelectSuggestion: _handleChipTap,
                              suggestions: ctrl.suggestions,
                            )
                          : ListView.builder(
                              controller: _scroll,
                              padding: const EdgeInsets.all(AppSpacing.md),
                              itemCount:
                                  ctrl.messages.length + (ctrl.isSending ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index >= ctrl.messages.length) {
                                  return const _TypingIndicator();
                                }
                                final msg = ctrl.messages[index];
                                return _MessageBubble(
                                  message: msg,
                                  onSelectQuizOption: (qIdx, opt) =>
                                      ctrl.answerMiniQuiz(msg.id, qIdx, opt),
                                  onNextQuiz: () => ctrl.nextMiniQuiz(msg.id),
                                  onOpenLesson: widget.onOpenLesson,
                                  onChooseLessonSkill: (code, label) {
                                    unawaited(
                                      ctrl
                                          .selectLessonSkill(code, label)
                                          .then((_) => _scrollToBottom()),
                                    );
                                    _scrollToBottom();
                                  },
                                  onChooseSkill: (code, label) {
                                    ctrl.selectPracticeSkill(code, label);
                                    _scrollToBottom();
                                  },
                                  onRandomTopic: () {
                                    unawaited(
                                      ctrl
                                          .submitRandomPracticeTopic()
                                          .then((_) => _scrollToBottom()),
                                    );
                                    _scrollToBottom();
                                  },
                                  onOpenPracticePrompt:
                                      widget.onOpenPracticePrompt,
                                  onAskFollowUp: (prompt) => _send(prompt),
                                  onSaveVocab: msg.vocabCard == null
                                      ? null
                                      : () => _handleSaveVocab(
                                          msg.id,
                                          msg.vocabCard!,
                                        ),
                                );
                              },
                            ),
                    ),
                    if (ctrl.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(
                          ctrl.errorMessage!,
                          style: designText(12, color: AppColors.error100),
                        ),
                      ),
                    _ChatInputBar(
                      controller: _input,
                      isSending: ctrl.isSending,
                      onSend: () => _send(),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.cefr,
    required this.remainingQuota,
    required this.dailyLimit,
    required this.hasMessages,
    required this.onClear,
    required this.onClose,
  });

  final String cefr;
  final int remainingQuota;
  final int dailyLimit;
  final bool hasMessages;
  final VoidCallback onClear;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primary100,
              borderRadius: AppRadius.pill,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.primary700,
              size: 20,
            ),
          ),
          AppSpacing.gapSm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trợ lý Học tập AI',
                  style: designHeading(16, color: AppColors.grey900),
                ),
                Text(
                  'Trình độ $cefr · Còn $remainingQuota/$dailyLimit lượt hôm nay',
                  style: designText(12, color: AppColors.grey600),
                ),
              ],
            ),
          ),
          if (hasMessages)
            IconButton(
              tooltip: 'Xóa hội thoại',
              onPressed: onClear,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.grey600,
              ),
            ),
          IconButton(
            tooltip: 'Đóng',
            onPressed: onClose,
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.grey700,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionChips extends StatelessWidget {
  const _QuickActionChips({
    required this.suggestions,
    required this.enabled,
    required this.onTapChip,
  });

  final List<TutorSuggestion> suggestions;
  final bool enabled;
  final ValueChanged<TutorSuggestion> onTapChip;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          for (int index = 0; index < suggestions.length; index++) ...[
            if (index > 0) AppSpacing.gapSm,
            ActionChip(
              label: Text(
                suggestions[index].label,
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: AppColors.primary700,
                ),
              ),
              backgroundColor: AppColors.primary50,
              side: const BorderSide(color: AppColors.primary200),
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.pill),
              onPressed: enabled ? () => onTapChip(suggestions[index]) : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyTutorState extends StatelessWidget {
  const _EmptyTutorState({
    required this.cefr,
    required this.suggestions,
    required this.onSelectSuggestion,
  });

  final String cefr;
  final List<TutorSuggestion> suggestions;
  final ValueChanged<TutorSuggestion> onSelectSuggestion;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Chào bạn! Mình là Trợ lý AI bám sát trình độ $cefr của bạn.',
            style: designHeading(17, color: AppColors.grey900),
          ),
          AppSpacing.gapSm,
          Text(
            'Bạn có thể gõ từ vựng tiếng Anh cần giải thích hoặc chọn nhanh một gợi ý bên dưới:',
            style: designText(14, color: AppColors.grey700, height: 1.45),
          ),
          AppSpacing.gapMd,
          for (final s in suggestions) ...[
            CustomAppButton(
              text: s.label,
              isSecondary: true,
              onPressed: () => onSelectSuggestion(s),
            ),
            AppSpacing.gapSm,
          ],
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onSelectQuizOption,
    required this.onNextQuiz,
    required this.onOpenLesson,
    required this.onChooseLessonSkill,
    required this.onChooseSkill,
    required this.onRandomTopic,
    required this.onAskFollowUp,
    this.onOpenPracticePrompt,
    this.onSaveVocab,
  });

  final TutorMessage message;
  final void Function(int questionIndex, int optionIndex) onSelectQuizOption;
  final VoidCallback onNextQuiz;
  final void Function(TutorLessonCard card) onOpenLesson;
  final void Function(String skillCode, String label) onChooseLessonSkill;
  final void Function(String skillCode, String label) onChooseSkill;
  final VoidCallback onRandomTopic;
  final ValueChanged<String> onAskFollowUp;
  final void Function(TutorPracticePromptCard card)? onOpenPracticePrompt;
  final VoidCallback? onSaveVocab;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment:
                isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isUser
                      ? AppColors.primary600
                      : (message.isRefused
                          ? AppColors.warning0
                          : AppColors.grey0),
                  borderRadius: AppRadius.cardRadius,
                  border: isUser
                      ? null
                      : Border.all(
                          color: message.isRefused
                              ? AppColors.warning200
                              : AppColors.grey200,
                        ),
                  boxShadow: isUser ? null : AppShadows.level1,
                ),
                child: Text(
                  message.text,
                  style: designText(
                    14,
                    color: isUser ? AppColors.grey0 : AppColors.grey900,
                    height: 1.45,
                  ),
                ),
              ),
              if (message.vocabCard != null)
                TutorVocabCardView(
                  card: message.vocabCard!,
                  savedDeckName: message.savedDeckName,
                  onSaveWord: onSaveVocab,
                ),
              if (message.lessonCard != null)
                TutorLessonCardView(
                  card: message.lessonCard!,
                  onStartLesson: () => onOpenLesson(message.lessonCard!),
                ),
              if (message.effectiveQuizzes.isNotEmpty)
                TutorMiniQuizView(
                  quizzes: message.effectiveQuizzes,
                  quizAnswers: message.quizAnswers,
                  currentIndex: message.currentQuizIndex,
                  onSelectOption: onSelectQuizOption,
                  onNextQuestion: onNextQuiz,
                ),
              if (message.promptStep == TutorPromptStep.chooseLessonSkill)
                TutorLessonSkillChoiceCard(onChooseSkill: onChooseLessonSkill),
              if (message.promptStep == TutorPromptStep.chooseSkill)
                TutorSkillChoiceCard(onChooseSkill: onChooseSkill),
              if (message.promptStep == TutorPromptStep.chooseTopic)
                TutorTopicChoiceCard(onRandomTopic: onRandomTopic),
              if (message.practicePromptCard != null)
                TutorPracticePromptCardView(
                  card: message.practicePromptCard!,
                  onStartPractice: () =>
                      onOpenPracticePrompt?.call(message.practicePromptCard!),
                ),
              if (message.evaluationCard != null)
                TutorEvaluationSummaryCardView(
                  card: message.evaluationCard!,
                  onAskFollowUp: () =>
                      onAskFollowUp(message.evaluationCard!.followUpPrompt),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.grey0,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: AppColors.grey200),
        ),
        child: Text(
          'Trợ lý AI đang trả lời...',
          style: designText(13, color: AppColors.grey600),
        ),
      ),
    );
  }
}

class _ChatInputBar extends StatelessWidget {
  const _ChatInputBar({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.grey0,
        border: Border(top: BorderSide(color: AppColors.grey200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              maxLength: AiTutorController.maxInputChars,
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Hỏi từ vựng, ngữ pháp hoặc ôn bài...',
                hintStyle: designText(14, color: AppColors.grey500),
                counterText: '',
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                border: const OutlineInputBorder(
                  borderRadius: AppRadius.inputRadius,
                  borderSide: BorderSide(color: AppColors.grey200),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.inputRadius,
                  borderSide: BorderSide(color: AppColors.grey200),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.inputRadius,
                  borderSide: BorderSide(color: AppColors.primary500),
                ),
              ),
            ),
          ),
          AppSpacing.gapSm,
          IconButton.filled(
            key: const Key('aiTutorSendButton'),
            onPressed: isSending ? null : onSend,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary600,
              foregroundColor: AppColors.grey0,
            ),
            icon: const Icon(Icons.send_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
