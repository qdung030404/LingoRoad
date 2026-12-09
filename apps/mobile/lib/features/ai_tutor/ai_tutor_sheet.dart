import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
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
part 'ai_tutor_sheet_views.dart';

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
    backgroundColor: AppColors.transparent,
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
  void _setState(VoidCallback fn) => setState(fn);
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

  List<TutorSuggestion> _wordFocusSuggestions(
    BuildContext context,
    String word,
  ) => [
    TutorSuggestion(
      id: 'word_grammar',
      label: context.tr('ai_tutor.suggestions.wordGrammarLabel'),
      prompt: context.tr(
        'ai_tutor.suggestions.wordGrammarPrompt',
        args: {'word': word},
      ),
      quickAction: '',
    ),
    TutorSuggestion(
      id: 'word_synonyms',
      label: context.tr('ai_tutor.suggestions.wordSynonymsLabel'),
      prompt: context.tr(
        'ai_tutor.suggestions.wordSynonymsPrompt',
        args: {'word': word},
      ),
      quickAction: 'VOCAB_EXPLAIN',
    ),
    TutorSuggestion(
      id: 'word_pronunciation',
      label: context.tr('ai_tutor.suggestions.wordPronunciationLabel'),
      prompt: context.tr(
        'ai_tutor.suggestions.wordPronunciationPrompt',
        args: {'word': word},
      ),
      quickAction: 'VOCAB_EXPLAIN',
    ),
    TutorSuggestion(
      id: 'word_more_examples',
      label: context.tr('ai_tutor.suggestions.wordMoreExamplesLabel'),
      prompt: context.tr(
        'ai_tutor.suggestions.wordMoreExamplesPrompt',
        args: {'word': word},
      ),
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
      padding: AppSpacing.only(bottom: bottomInset),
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
                      Padding(
                        padding: AppSpacing.only(
                          top: AppSpacing.s10,
                          bottom: AppSpacing.xxs,
                        ),
                        child: const Center(
                          child: SizedBox(
                            key: Key('aiTutorSheetDragHandle'),
                            width: AppSpacing.s20 + AppSpacing.md,
                            height: AppSpacing.xs,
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
                                        context,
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
                                  padding: AppSpacing.allMd,
                                  itemCount:
                                      ctrl.messages.length +
                                      (ctrl.isSending && !ctrl.isStreamingReply
                                          ? 1
                                          : 0),
                                  itemBuilder: (context, index) {
                                    if (index >= ctrl.messages.length) {
                                      return AiTutorTypingIndicator(
                                        label: focused
                                            ? context.tr(
                                                'ai_tutor.sheet.typingExplainingWord',
                                              )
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
                                    final animateEntrance = !_initialMessageIds
                                        .contains(msg.id);
                                    return AiTutorMessageBubble(
                                      key: ValueKey('msg_${msg.id}'),
                                      message: msg,
                                      animateEntrance: animateEntrance,
                                      isBookmarked:
                                          !focused && ctrl.isBookmarked(msg.id),
                                      onToggleBookmark: focused
                                          ? null
                                          : () {
                                              final savedToast = context.tr(
                                                'ai_tutor.bookmark.savedToast',
                                              );
                                              final removedToast = context.tr(
                                                'ai_tutor.bookmark.removedToast',
                                              );
                                              unawaited(
                                                ctrl.toggleBookmark(msg).then((
                                                  pinned,
                                                ) {
                                                  if (mounted) {
                                                    _showToast(
                                                      pinned
                                                          ? savedToast
                                                          : removedToast,
                                                    );
                                                  }
                                                }),
                                              );
                                            },
                                      onSelectQuizOption: (qIdx, opt) => ctrl
                                          .answerMiniQuiz(msg.id, qIdx, opt),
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
                                          ctrl.submitRandomPracticeTopic().then(
                                            (_) => _scrollToBottom(),
                                          ),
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
                                          widget.onApplyScheduleAction ==
                                                  null ||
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
                                                      meaningHint: msg
                                                          .vocabCard
                                                          ?.meaningVi,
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
                                padding: AppSpacing.symmetric(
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
                        hint: focused
                            ? context.tr('ai_tutor.sheet.wordFocusInputHint')
                            : null,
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
                    final slideBegin = Offset(isHistoryChild ? 0.05 : -0.05, 0);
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
