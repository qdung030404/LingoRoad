import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_models.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_history_view.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_sheet_widgets.dart';

typedef TutorWordSaveActions = ({
  bool Function(TutorVocabCard) canSave,
  String? Function(TutorVocabCard) savedDeck,
  Future<String> Function(TutorVocabCard) save,
});

Future<void> showAiTutorSheet({
  required BuildContext context,
  required AiTutorController controller,
  required VocabularyController? vocabularyController,
  void Function(TutorLessonCard card)? onOpenLesson,
  void Function(TutorPracticePromptCard card)? onOpenPracticePrompt,
  TutorWordSaveActions? wordSaveActions,
}) {
  if (controller.wordFocus == null) unawaited(controller.loadSuggestions());
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => LookupScope(
      enabled: true,
      defaultSource: 'ai_tutor',
      cefr: controller.currentCefr,
      vocabulary: vocabularyController,
      tutor: controller,
      isInsideAiTutorSheet: true,
      child: _AiTutorSheetContent(
        controller: controller,
        vocabularyController: vocabularyController,
        onOpenLesson: onOpenLesson == null
            ? null
            : (card) {
                Navigator.of(sheetContext).pop();
                onOpenLesson(card);
              },
        onOpenPracticePrompt: onOpenPracticePrompt == null
            ? null
            : (card) {
                Navigator.of(sheetContext).pop();
                onOpenPracticePrompt(card);
              },
        wordSaveActions: wordSaveActions,
      ),
    ),
  );
}

class _AiTutorSheetContent extends StatefulWidget {
  const _AiTutorSheetContent({
    required this.controller,
    required this.vocabularyController,
    this.onOpenLesson,
    this.onOpenPracticePrompt,
    this.wordSaveActions,
  });

  final AiTutorController controller;
  final VocabularyController? vocabularyController;
  final void Function(TutorLessonCard card)? onOpenLesson;
  final void Function(TutorPracticePromptCard card)? onOpenPracticePrompt;
  final TutorWordSaveActions? wordSaveActions;

  @override
  State<_AiTutorSheetContent> createState() => _AiTutorSheetContentState();
}

class _AiTutorSheetContentState extends State<_AiTutorSheetContent> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _showHistory = false;
  bool _dismissedWordSave = false;
  bool _savingContextWord = false;
  String? _contextSaveError;

  @override
  void initState() {
    super.initState();
    if (widget.controller.wordFocus != null) _scrollToBottom();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _handleChipTap(TutorSuggestion s) {
    if (widget.controller.wordFocus != null) {
      _send(
        s.prompt,
        s.quickAction.isEmpty ? null : s.quickAction,
        s.label,
      );
      return;
    }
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

  List<TutorSuggestion> _wordFocusSuggestions(String word) => [
    TutorSuggestion(
      id: 'word_grammar',
      label: 'Ngữ pháp trong câu',
      prompt: 'Phân tích ngắn gọn vai trò ngữ pháp của "$word" trong câu này.',
      quickAction: '',
    ),
    TutorSuggestion(
      id: 'word_synonyms',
      label: 'Từ đồng nghĩa',
      prompt: 'Gợi ý 2–3 từ đồng nghĩa hoặc cách nói tương đương cho "$word".',
      quickAction: 'VOCAB_EXPLAIN',
    ),
    TutorSuggestion(
      id: 'word_pronunciation',
      label: 'Mẹo phát âm',
      prompt: 'Hướng dẫn cách phát âm, trọng âm và nối âm cho "$word".',
      quickAction: 'VOCAB_EXPLAIN',
    ),
    TutorSuggestion(
      id: 'word_more_examples',
      label: 'Thêm ví dụ',
      prompt:
          'Cho mình thêm 2 câu ví dụ tiếng Anh ngắn dùng "$word" kèm dịch tiếng Việt.',
      quickAction: '',
    ),
  ];

  void _send([
    String? overrideText,
    String? quickAction,
    String? displayOverride,
  ]) {
    final text = (overrideText ?? _input.text).trim();
    if (text.isEmpty || widget.controller.isSending) return;
    if (overrideText == null) {
      _input.clear();
    }
    unawaited(
      widget.controller
          .sendMessage(
            text,
            quickAction: quickAction,
            displayOverride: displayOverride,
          )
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

  Future<void> _handleSaveVocab(String messageId, TutorVocabCard card) async {
    final wordActions = widget.wordSaveActions;
    if (wordActions != null) {
      if (_savingContextWord) return;
      setState(() {
        _savingContextWord = true;
        _contextSaveError = null;
      });
      try {
        final name = await wordActions.save(card);
        if (mounted) widget.controller.markVocabSaved(messageId, name);
      } catch (error) {
        if (mounted) {
          _contextSaveError =
              widget.vocabularyController?.message(error) ??
              'Không lưu được từ. Hãy thử lại.';
        }
      } finally {
        if (mounted) setState(() => _savingContextWord = false);
      }
      return;
    }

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
                final focused = ctrl.wordFocus != null;
                if (_showHistory && !focused) {
                  return AiTutorHistoryView(
                    sessions: ctrl.sessions,
                    activeSessionId: ctrl.activeSessionId,
                    isSending: ctrl.isSending,
                    onBack: () => setState(() => _showHistory = false),
                    onClose: () => Navigator.of(context).pop(),
                    onNewChat: () {
                      ctrl.startNewChat();
                      setState(() => _showHistory = false);
                    },
                    onSelectSession: (sessionId) {
                      ctrl.selectSession(sessionId);
                      setState(() => _showHistory = false);
                      _scrollToBottom();
                    },
                    onDeleteSession: ctrl.deleteSession,
                    onClearAll: ctrl.clearAllSessions,
                  );
                }
                final wordActions = widget.wordSaveActions;
                final wordSaveIndex = wordActions == null
                    ? -1
                    : ctrl.messages.indexWhere(
                        (message) =>
                            !message.isRefused &&
                            message.vocabCard != null &&
                            wordActions.canSave(message.vocabCard!),
                      );
                return Column(
                  children: [
                    _SheetHeader(
                      cefr: ctrl.currentCefr,
                      focusedWord: ctrl.wordFocus?.word,
                      remainingQuota: ctrl.remainingDailyQuota,
                      dailyLimit: ctrl.dailyLimit,
                      isSending: ctrl.isSending,
                      onOpenHistory: focused
                          ? null
                          : () => setState(() => _showHistory = true),
                      onClose: () => Navigator.of(context).pop(),
                    ),
                    _QuickActionChips(
                      suggestions: focused
                          ? _wordFocusSuggestions(ctrl.wordFocus!.word)
                          : ctrl.suggestions,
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
                                  ctrl.messages.length +
                                  (ctrl.isSending ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index >= ctrl.messages.length) {
                                  return AiTutorTypingIndicator(
                                    label: focused
                                        ? 'Trợ lý AI đang giải thích…'
                                        : null,
                                  );
                                }
                                final msg = ctrl.messages[index];
                                final contextCard = index == wordSaveIndex
                                    ? msg.vocabCard
                                    : null;
                                final showWordSave =
                                    contextCard != null && !_dismissedWordSave;
                                return AiTutorMessageBubble(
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
                                  savedWordDeck: contextCard == null
                                      ? null
                                      : wordActions!.savedDeck(contextCard),
                                  onSaveVocab:
                                      msg.vocabCard != null &&
                                          (!focused || showWordSave)
                                      ? () => _handleSaveVocab(
                                          msg.id,
                                          msg.vocabCard!,
                                        )
                                      : null,
                                  onSkipVocab: showWordSave
                                      ? () => setState(() {
                                          _dismissedWordSave = true;
                                          _contextSaveError = null;
                                        })
                                      : null,
                                  savingWord:
                                      showWordSave && _savingContextWord,
                                  wordSaveError: showWordSave
                                      ? _contextSaveError
                                      : null,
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
                    AiTutorChatInputBar(
                      controller: _input,
                      isSending: ctrl.isSending,
                      maxLength: ctrl.inputLimit,
                      hint: focused ? 'Hỏi thêm về từ này…' : null,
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
    this.focusedWord,
    required this.remainingQuota,
    required this.dailyLimit,
    required this.isSending,
    this.onOpenHistory,
    required this.onClose,
  });

  final String cefr;
  final String? focusedWord;
  final int remainingQuota;
  final int dailyLimit;
  final bool isSending;
  final VoidCallback? onOpenHistory;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isWordChat = focusedWord != null && focusedWord!.trim().isNotEmpty;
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
                  isWordChat ? 'Giải thích “$focusedWord”' : 'Trợ lý Học tập AI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designHeading(16, color: AppColors.grey900),
                ),
                Text(
                  isWordChat
                      ? 'Trợ lý AI · Còn $remainingQuota/$dailyLimit lượt hôm nay'
                      : 'Trình độ $cefr · Còn $remainingQuota/$dailyLimit lượt hôm nay',
                  style: designText(12, color: AppColors.grey600),
                ),
              ],
            ),
          ),
          if (onOpenHistory != null)
            IconButton(
              tooltip: 'Lịch sử hội thoại',
              onPressed: isSending ? null : onOpenHistory,
              icon: Icon(
                Icons.history_rounded,
                color: isSending ? AppColors.grey400 : AppColors.grey700,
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
