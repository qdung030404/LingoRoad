import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_models.dart';
import 'ai_tutor_brand_avatar.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_history_view.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_offline_assist.dart';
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
  OfflineDictionaryController? offlineDictionary,
  void Function(TutorLessonCard card)? onOpenLesson,
  void Function(TutorPracticePromptCard card)? onOpenPracticePrompt,
  Future<void> Function(TutorScheduleActionCard card)? onApplyScheduleAction,
  TutorWordSaveActions? wordSaveActions,
  ({String screenLabel, String promptSuggestion})? screenContext,
}) {
  if (controller.wordFocus == null) {
    unawaited(controller.ensureRemoteSynced());
    unawaited(controller.loadSuggestions());
  }
  final effectiveDict = offlineDictionary ?? controller.offlineDictionary;
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.grey900.withValues(alpha: 0.36),
    sheetAnimationStyle: reduceMotion
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 320),
            reverseDuration: Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
    builder: (sheetContext) => LookupScope(
      enabled: true,
      defaultSource: 'ai_tutor',
      cefr: controller.currentCefr,
      vocabulary: vocabularyController,
      tutor: controller,
      offlineDictionary: effectiveDict,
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
        onApplyScheduleAction: onApplyScheduleAction,
        wordSaveActions: wordSaveActions,
        screenContext: screenContext,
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
    this.onApplyScheduleAction,
    this.wordSaveActions,
    this.screenContext,
  });

  final AiTutorController controller;
  final VocabularyController? vocabularyController;
  final void Function(TutorLessonCard card)? onOpenLesson;
  final void Function(TutorPracticePromptCard card)? onOpenPracticePrompt;
  final Future<void> Function(TutorScheduleActionCard card)?
      onApplyScheduleAction;
  final TutorWordSaveActions? wordSaveActions;
  final ({String screenLabel, String promptSuggestion})? screenContext;

  @override
  State<_AiTutorSheetContent> createState() => _AiTutorSheetContentState();
}

class _AiTutorSheetContentState extends State<_AiTutorSheetContent> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final Set<String> _initialMessageIds = <String>{};
  final Set<String> _savingDeckDraftIds = <String>{};
  final Set<String> _applyingScheduleIds = <String>{};
  bool _showHistory = false;
  bool _dismissedWordSave = false;
  bool _savingContextWord = false;
  String? _contextSaveError;

  @override
  void initState() {
    super.initState();
    _initialMessageIds.addAll(widget.controller.messages.map((m) => m.id));
    if (widget.controller.wordFocus != null) _scrollToBottom();
  }

  void _snapshotCurrentMessages() {
    _initialMessageIds
      ..clear()
      ..addAll(widget.controller.messages.map((m) => m.id));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _handleChipTap(TutorSuggestion s) {
    if (widget.controller.wordFocus != null) {
      _send(s.prompt, s.quickAction.isEmpty ? null : s.quickAction, s.label);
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
    if (s.quickAction == 'DECK_GENERATE') {
      widget.controller.startDeckGenerateFlow();
      _scrollToBottom();
      return;
    }
    if (s.quickAction == 'TEXT_ROLEPLAY') {
      widget.controller.startRoleplayFlow();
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
    if (overrideText == null) _input.clear();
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
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      final target = _scroll.position.maxScrollExtent;
      if (reduceMotion) {
        _scroll.jumpTo(target);
        return;
      }
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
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

    final selectedDeck = await showDialog<VocabularyDeck>(
      context: context,
      builder: (_) => AiTutorPickOrCreateDeckDialog(
        vocabulary: vocab,
        onError: _showToast,
      ),
    );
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

  Future<void> _handleSaveDraftDeck(
    String messageId,
    String deckName,
    List<TutorVocabCard> words,
  ) async {
    final vocab = widget.vocabularyController;
    if (vocab == null) {
      _showToast('Vui lòng đăng nhập để lưu bộ từ vựng.');
      return;
    }
    if (_savingDeckDraftIds.contains(messageId) || words.isEmpty) return;
    setState(() => _savingDeckDraftIds.add(messageId));
    try {
      final created = await vocab.createDeck(deckName);
      final deckMap = created['deck'];
      final deckId =
          (created['id'] ?? (deckMap is Map ? deckMap['id'] : null))
              ?.toString() ??
          '';
      if (deckId.isEmpty) {
        throw const FormatException('Không tạo được mã bộ từ vựng.');
      }
      await vocab.createBatchWords(deckId, [
        for (final w in words)
          <String, dynamic>{
            'english': w.word,
            'meaning': w.meaningVi,
            if (w.phonetic.isNotEmpty) 'phonetic': w.phonetic,
            if (w.partOfSpeech.isNotEmpty) 'partOfSpeech': w.partOfSpeech,
            if (w.exampleEn.isNotEmpty) 'example': w.exampleEn,
            if (w.exampleVi.isNotEmpty) 'translation': w.exampleVi,
            'acceptedAnswers': <String>[],
          },
      ]);
      unawaited(vocab.loadDecks().catchError((Object _) => <String, dynamic>{}));
      unawaited(vocab.refresh(force: true).catchError((Object _) {}));
      if (!mounted) return;
      widget.controller.markActionCardApplied(
        messageId,
        savedDeckName: deckName,
      );
      _showToast('Đã lưu ${words.length} từ vào bộ "$deckName".');
    } catch (e) {
      if (mounted) _showToast(vocab.message(e));
    } finally {
      if (mounted) setState(() => _savingDeckDraftIds.remove(messageId));
    }
  }

  Future<void> _handleApplySchedule(
    String messageId,
    TutorScheduleActionCard card,
  ) async {
    final handler = widget.onApplyScheduleAction;
    if (handler == null || _applyingScheduleIds.contains(messageId)) return;
    setState(() => _applyingScheduleIds.add(messageId));
    try {
      await handler(card);
      if (!mounted) return;
      widget.controller.markActionCardApplied(messageId);
      _showToast('Đã cập nhật mục tiêu & lịch nhắc học.');
    } catch (e) {
      if (mounted) {
        _showToast(
          e is Exception
              ? e.toString().replaceFirst('Exception: ', '')
              : 'Không thể cập nhật lịch học. Hãy thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _applyingScheduleIds.remove(messageId));
    }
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
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final switchDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return AnimatedPadding(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.84,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        snap: true,
        snapSizes: const [0.84, 0.94],
        expand: false,
        builder: (context, _) => SafeArea(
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
                final showingHistory = _showHistory && !focused;

                Widget activeBody;
                if (showingHistory) {
                  activeBody = AiTutorHistoryView(
                    key: const ValueKey('aiTutorHistoryPane'),
                    sessions: ctrl.sessions,
                    activeSessionId: ctrl.activeSessionId,
                    isSending: ctrl.isSending,
                    onBack: () => setState(() => _showHistory = false),
                    onClose: () => Navigator.of(context).pop(),
                    onNewChat: () {
                      ctrl.startNewChat();
                      _snapshotCurrentMessages();
                      setState(() => _showHistory = false);
                    },
                    onSelectSession: (sessionId) {
                      ctrl.selectSession(sessionId);
                      _snapshotCurrentMessages();
                      setState(() => _showHistory = false);
                      _scrollToBottom();
                    },
                    onDeleteSession: ctrl.deleteSession,
                    onClearAll: ctrl.clearAllSessions,
                    bookmarks: ctrl.bookmarks,
                    onRemoveBookmark: ctrl.removeBookmarkByKey,
                  );
                } else {
                  final wordActions = widget.wordSaveActions;
                  final wordSaveIndex = wordActions == null
                      ? -1
                      : ctrl.messages.indexWhere(
                          (m) =>
                              !m.isRefused &&
                              m.vocabCard != null &&
                              wordActions.canSave(m.vocabCard!),
                        );
                  final showWelcomeHero =
                      ctrl.messages.isEmpty && !ctrl.isSending && !focused;
                  final showQuickChips = focused || ctrl.messages.isNotEmpty;
                  final activeScreenCtx = widget.screenContext;
                  final showScreenBanner =
                      !focused &&
                      activeScreenCtx != null &&
                      activeScreenCtx.screenLabel.trim().isNotEmpty;
                  final showQuoteBar =
                      focused && ctrl.wordFocus!.sentence.trim().isNotEmpty;

                  activeBody = Column(
                    key: const ValueKey('aiTutorChatPane'),
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 10, bottom: 2),
                        child: Center(
                          child: SizedBox(
                            key: Key('aiTutorSheetDragHandle'),
                            width: 36,
                            height: 4,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.grey300,
                                borderRadius: AppRadius.pill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      _SheetHeader(
                        cefr: ctrl.currentCefr,
                        focusedWord: ctrl.wordFocus?.word,
                        remainingQuota: ctrl.remainingDailyQuota,
                        dailyLimit: ctrl.dailyLimit,
                        isSending: ctrl.isSending,
                        onNewChat: focused
                            ? null
                            : () {
                                ctrl.startNewChat();
                                _snapshotCurrentMessages();
                              },
                        onOpenHistory: focused
                            ? null
                            : () => setState(() => _showHistory = true),
                        onClose: () => Navigator.of(context).pop(),
                      ),
                      if (showQuoteBar)
                        AiTutorWordFocusQuoteBar(
                          word: ctrl.wordFocus!.word,
                          sentence: ctrl.wordFocus!.sentence,
                        ),
                      if (showScreenBanner)
                        AiTutorScreenContextBanner(
                          screenLabel: activeScreenCtx.screenLabel,
                          enabled: !ctrl.isSending,
                          onTap: () => _send(activeScreenCtx.promptSuggestion),
                        ),
                      AnimatedSize(
                        duration: switchDuration,
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: showQuickChips
                            ? AiTutorQuickActionChips(
                                suggestions: focused
                                    ? _wordFocusSuggestions(
                                        ctrl.wordFocus!.word,
                                      )
                                    : ctrl.effectiveSuggestions,
                                enabled: !ctrl.isSending,
                                onTapChip: _handleChipTap,
                              )
                            : const SizedBox.shrink(),
                      ),
                      const Divider(height: 1, color: AppColors.grey200),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: switchDuration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.025),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: showWelcomeHero
                              ? AiTutorWelcomeHeroBento(
                                  key: const ValueKey('aiTutorWelcomeView'),
                                  cefr: ctrl.currentCefr,
                                  suggestions:
                                      ctrl.effectiveSuggestions.length > 6
                                      ? ctrl.effectiveSuggestions.sublist(0, 6)
                                      : ctrl.effectiveSuggestions,
                                  onSelectSuggestion: _handleChipTap,
                                )
                              : ListView.builder(
                                  key: const ValueKey('aiTutorMessagesView'),
                                  controller: _scroll,
                                  physics: const BouncingScrollPhysics(
                                    parent: AlwaysScrollableScrollPhysics(),
                                  ),
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  itemCount:
                                      ctrl.messages.length +
                                      (ctrl.isSending && !ctrl.isStreamingReply
                                          ? 1
                                          : 0),
                                  itemBuilder: (context, index) {
                                    if (index >= ctrl.messages.length) {
                                      return AiTutorTypingIndicator(
                                        label: focused
                                            ? 'LingoRoad đang giải thích từ vựng…'
                                            : null,
                                      );
                                    }
                                    final msg = ctrl.messages[index];
                                    final contextCard = index == wordSaveIndex
                                        ? msg.vocabCard
                                        : null;
                                    final showWordSave =
                                        contextCard != null &&
                                        !_dismissedWordSave;
                                    final animateEntrance =
                                        !_initialMessageIds.contains(msg.id);
                                    return AiTutorMessageBubble(
                                      key: ValueKey('msg_${msg.id}'),
                                      message: msg,
                                      animateEntrance: animateEntrance,
                                      isBookmarked:
                                          !focused && ctrl.isBookmarked(msg.id),
                                      onToggleBookmark: focused
                                          ? null
                                          : () => unawaited(
                                              ctrl.toggleBookmark(msg).then((
                                                pinned,
                                              ) {
                                                if (mounted) {
                                                  _showToast(
                                                    pinned
                                                        ? 'Đã lưu vào Sổ tay AI.'
                                                        : 'Đã bỏ ghim khỏi Sổ tay AI.',
                                                  );
                                                }
                                              }),
                                            ),
                                      onSelectQuizOption: (qIdx, opt) =>
                                          ctrl.answerMiniQuiz(
                                            msg.id,
                                            qIdx,
                                            opt,
                                          ),
                                      onNextQuiz: () =>
                                          ctrl.nextMiniQuiz(msg.id),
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
                                      onChooseRoleplayScenario: (code, label) {
                                        unawaited(
                                          ctrl
                                              .selectRoleplayScenario(
                                                code,
                                                label,
                                              )
                                              .then((_) => _scrollToBottom()),
                                        );
                                        _scrollToBottom();
                                      },
                                      onOpenPracticePrompt:
                                          widget.onOpenPracticePrompt,
                                      onAskFollowUp: (prompt) => _send(prompt),
                                      onToggleDeckWord: (wIdx) => ctrl
                                          .toggleDeckDraftWord(msg.id, wIdx),
                                      onSaveDeckDraft:
                                          widget.vocabularyController == null
                                          ? null
                                          : (deckName, words) =>
                                                _handleSaveDraftDeck(
                                                  msg.id,
                                                  deckName,
                                                  words,
                                                ),
                                      savingDeckDraft: _savingDeckDraftIds
                                          .contains(msg.id),
                                      onApplyScheduleAction:
                                          widget.onApplyScheduleAction == null ||
                                              msg.scheduleActionCard == null
                                          ? null
                                          : () => unawaited(
                                              _handleApplySchedule(
                                                msg.id,
                                                msg.scheduleActionCard!,
                                              ),
                                            ),
                                      applyingScheduleAction:
                                          _applyingScheduleIds.contains(msg.id),
                                      onSelectClozeBlank: (bIdx, optIdx) =>
                                          ctrl.answerClozeBlank(
                                            msg.id,
                                            bIdx,
                                            optIdx,
                                          ),
                                      onAskDeepAi:
                                          msg.deepAiFollowUpWord != null &&
                                              !ctrl.isSending
                                          ? () {
                                              unawaited(
                                                ctrl
                                                    .requestDeepWordExplain(
                                                      msg.deepAiFollowUpWord!,
                                                      meaningHint:
                                                          msg.vocabCard?.meaningVi,
                                                    )
                                                    .then(
                                                      (_) => _scrollToBottom(),
                                                    ),
                                              );
                                              _scrollToBottom();
                                            }
                                          : null,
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
                      ),
                      AnimatedSize(
                        duration: switchDuration,
                        curve: Curves.easeOutCubic,
                        child: ctrl.errorMessage != null
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                child: Text(
                                  ctrl.errorMessage!,
                                  style: designText(
                                    12,
                                    color: AppColors.error200,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (!focused)
                        AiTutorInputOfflineAssistBar(
                          inputController: _input,
                          pendingVocabExplain: ctrl.pendingVocabExplain,
                          isRoleplayTurn: ctrl.isRoleplayTurn,
                          isSending: ctrl.isSending,
                          onPickVocabWord: (word) {
                            _input.clear();
                            _send(word);
                          },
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
                }

                return AnimatedSwitcher(
                  duration: switchDuration,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final isHistoryChild =
                        child.key == const ValueKey('aiTutorHistoryPane');
                    final slideBegin = Offset(
                      isHistoryChild ? 0.05 : -0.05,
                      0,
                    );
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: slideBegin,
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: activeBody,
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
    this.onNewChat,
    this.onOpenHistory,
    required this.onClose,
  });

  final String cefr;
  final String? focusedWord;
  final int remainingQuota;
  final int dailyLimit;
  final bool isSending;
  final VoidCallback? onNewChat;
  final VoidCallback? onOpenHistory;
  final VoidCallback onClose;

  Color get _quotaColor {
    if (remainingQuota <= 0) return AppColors.error200;
    if (remainingQuota <= 5) return AppColors.warning300;
    return AppColors.grey700;
  }

  @override
  Widget build(BuildContext context) {
    final isWordChat = focusedWord != null && focusedWord!.trim().isNotEmpty;
    final actionColor = isSending ? AppColors.grey400 : AppColors.grey800;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.xs, 8),
      child: Row(
        children: [
          const AiTutorBrandAvatar(size: 38, showOnlineDot: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isWordChat ? 'Giải thích “$focusedWord”' : 'Trợ lý LingoRoad',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designHeading(17, color: AppColors.grey900),
                ),
                const SizedBox(height: 2),
                Text(
                  'Trình độ $cefr · Còn $remainingQuota/$dailyLimit lượt hôm nay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12,
                    weight:
                        remainingQuota <= 5 ? FontWeight.w600 : FontWeight.w400,
                    color: _quotaColor,
                  ),
                ),
              ],
            ),
          ),
          if (onNewChat != null)
            IconButton(
              key: const Key('aiTutorHeaderNewChat'),
              tooltip: 'Đoạn chat mới',
              visualDensity: VisualDensity.compact,
              onPressed: isSending ? null : onNewChat,
              icon: Icon(Icons.edit_note_rounded, size: 22, color: actionColor),
            ),
          if (onOpenHistory != null)
            IconButton(
              tooltip: 'Lịch sử hội thoại',
              visualDensity: VisualDensity.compact,
              onPressed: isSending ? null : onOpenHistory,
              icon: Icon(Icons.history_rounded, size: 21, color: actionColor),
            ),
          IconButton(
            tooltip: 'Đóng',
            visualDensity: VisualDensity.compact,
            onPressed: onClose,
            icon: const Icon(
              Icons.close_rounded,
              size: 21,
              color: AppColors.grey700,
            ),
          ),
        ],
      ),
    );
  }
}
