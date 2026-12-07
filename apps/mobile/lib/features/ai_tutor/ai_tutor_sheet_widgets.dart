import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../dictionary/dictionary_theme.dart';
import 'ai_tutor_action_cards.dart';
import 'ai_tutor_brand_avatar.dart';
import 'ai_tutor_cards.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_drill_cards.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_rich_text.dart';

class AiTutorQuickActionChips extends StatelessWidget {
  const AiTutorQuickActionChips({
    super.key,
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
      key: const Key('aiTutorQuickActionChips'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 2, AppSpacing.md, 8),
      child: Row(
        children: [
          for (int i = 0; i < suggestions.length; i++) ...[
            if (i > 0) AppSpacing.gapSm,
            Material(
              color: AppColors.grey0,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.pill,
                side: BorderSide(color: AppColors.grey200),
              ),
              child: InkWell(
                borderRadius: AppRadius.pill,
                onTap: enabled ? () => onTapChip(suggestions[i]) : null,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.tagRadius,
                        ),
                        child: Icon(
                          iconForTutorSuggestion(suggestions[i]),
                          size: 14,
                          color: AppColors.primary700,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        suggestions[i].label,
                        style: designText(
                          13,
                          weight: FontWeight.w600,
                          color: enabled
                              ? AppColors.grey900
                              : AppColors.grey500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AiTutorMessageBubble extends StatelessWidget {
  const AiTutorMessageBubble({
    super.key,
    required this.message,
    required this.onSelectQuizOption,
    required this.onNextQuiz,
    required this.onOpenLesson,
    required this.onChooseLessonSkill,
    required this.onChooseSkill,
    required this.onRandomTopic,
    required this.onAskFollowUp,
    this.animateEntrance = false,
    this.isBookmarked = false,
    this.onToggleBookmark,
    this.onOpenPracticePrompt,
    this.onSaveVocab,
    this.onSkipVocab,
    this.savedWordDeck,
    this.savingWord = false,
    this.wordSaveError,
    this.onToggleDeckWord,
    this.onSaveDeckDraft,
    this.savingDeckDraft = false,
    this.onApplyScheduleAction,
    this.applyingScheduleAction = false,
    this.onSelectClozeBlank,
    this.onChooseRoleplayScenario,
    this.onAskDeepAi,
  });

  final TutorMessage message;
  final bool animateEntrance;
  final bool isBookmarked;
  final VoidCallback? onToggleBookmark;
  final void Function(int questionIndex, int optionIndex) onSelectQuizOption;
  final VoidCallback onNextQuiz;
  final void Function(TutorLessonCard card)? onOpenLesson;
  final void Function(String skillCode, String label) onChooseLessonSkill;
  final void Function(String skillCode, String label) onChooseSkill;
  final VoidCallback onRandomTopic;
  final ValueChanged<String> onAskFollowUp;
  final void Function(TutorPracticePromptCard card)? onOpenPracticePrompt;
  final VoidCallback? onSaveVocab;
  final VoidCallback? onSkipVocab;
  final String? savedWordDeck;
  final bool savingWord;
  final String? wordSaveError;
  final ValueChanged<int>? onToggleDeckWord;
  final Future<void> Function(String deckName, List<TutorVocabCard> words)?
      onSaveDeckDraft;
  final bool savingDeckDraft;
  final VoidCallback? onApplyScheduleAction;
  final bool applyingScheduleAction;
  final void Function(int blankIndex, int optionIndex)? onSelectClozeBlank;
  final void Function(String scenarioCode, String label)?
      onChooseRoleplayScenario;
  final VoidCallback? onAskDeepAi;

  Widget _buildBubbleCard() {
    if (message.isUser) {
      return Container(
        key: ValueKey('aiTutorUserBubble_${message.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: AppColors.primary500),
        ),
        child: Text(
          message.text,
          style: designText(14, color: AppColors.primary900, height: 1.5),
        ),
      );
    }

    if (message.isRefused) {
      return Container(
        key: ValueKey('aiTutorRefusedBubble_${message.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.warning0,
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: AppColors.warning25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 15,
                  color: AppColors.warning300,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Ngoài phạm vi hỗ trợ học tập',
                    style: designText(
                      12,
                      weight: FontWeight.w700,
                      color: AppColors.warning300,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              message.text,
              style: designText(14, color: AppColors.grey900, height: 1.5),
            ),
          ],
        ),
      );
    }

    final aiBaseStyle = designText(14, color: AppColors.grey900, height: 1.5);
    final showCopy =
        !message.isStreaming &&
        AiTutorRichMessageBody.shouldShowCopyAction(message.text);
    final showPin =
        !message.isStreaming &&
        onToggleBookmark != null &&
        message.promptStep == TutorPromptStep.none &&
        message.text.trim().isNotEmpty;
    return Container(
      key: ValueKey('aiTutorAiBubble_${message.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.isOfflineAnswer) ...[
            Container(
              key: ValueKey('aiTutorOfflineBadge_${message.id}'),
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: DictionaryPalette.petrolBg,
                borderRadius: AppRadius.pill,
                border: Border.all(color: DictionaryPalette.petrolBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.offline_bolt_rounded,
                    size: 13,
                    color: DictionaryPalette.petrolInk,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Từ điển ngoại tuyến · 0 lượt AI',
                      style: designText(
                        11,
                        weight: FontWeight.w700,
                        color: DictionaryPalette.petrolInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          AiTutorRichMessageBody(text: message.text, baseStyle: aiBaseStyle),
          if (showCopy || showPin) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (showPin)
                  _AiMessagePinButton(
                    messageId: message.id,
                    isPinned: isBookmarked,
                    onTap: onToggleBookmark!,
                  ),
                if (showPin && showCopy) const SizedBox(width: 6),
                if (showCopy) _AiMessageCopyButton(text: message.text),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final contentColumn = Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (message.text.trim().isNotEmpty || isUser || message.isRefused)
          _buildBubbleCard(),
        if (message.vocabCard != null)
          TutorVocabCardView(
            card: message.vocabCard!,
            savedDeckName: savedWordDeck ?? message.savedDeckName,
            onSaveWord: onSaveVocab,
            onSkipSave: onSkipVocab,
            isSaving: savingWord,
          ),
        if (onAskDeepAi != null &&
            message.deepAiFollowUpWord != null &&
            message.deepAiFollowUpWord!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Material(
              color: AppColors.primary25,
              shape: const StadiumBorder(
                side: BorderSide(color: AppColors.primary300),
              ),
              child: InkWell(
                key: ValueKey('aiTutorAskDeepAiButton_${message.id}'),
                customBorder: const StadiumBorder(),
                onTap: onAskDeepAi,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: AppColors.primary700,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Phân tích sâu bằng AI (cách dùng & đồng nghĩa)',
                          style: designText(
                            12,
                            weight: FontWeight.w700,
                            color: AppColors.primary800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (wordSaveError case final String error)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(error, style: designText(12, color: AppColors.error200)),
          ),
        if (message.lessonCard != null)
          TutorLessonCardView(
            card: message.lessonCard!,
            onStartLesson: onOpenLesson == null
                ? null
                : () => onOpenLesson!(message.lessonCard!),
          ),
        if (message.effectiveQuizzes.isNotEmpty)
          TutorMiniQuizView(
            quizzes: message.effectiveQuizzes,
            quizAnswers: message.quizAnswers,
            currentIndex: message.currentQuizIndex,
            onSelectOption: onSelectQuizOption,
            onNextQuestion: onNextQuiz,
            onAskFollowUp: onAskFollowUp,
          ),
        if (message.promptStep == TutorPromptStep.chooseLessonSkill)
          TutorLessonSkillChoiceCard(onChooseSkill: onChooseLessonSkill),
        if (message.promptStep == TutorPromptStep.chooseSkill)
          TutorSkillChoiceCard(onChooseSkill: onChooseSkill),
        if (message.promptStep == TutorPromptStep.chooseTopic)
          TutorTopicChoiceCard(onRandomTopic: onRandomTopic),
        if (message.promptStep == TutorPromptStep.chooseRoleplayScenario &&
            onChooseRoleplayScenario != null)
          TutorRoleplayScenarioChoiceCard(
            onChooseScenario: onChooseRoleplayScenario!,
          ),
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
        if (message.deckDraftCard != null)
          TutorDeckDraftCardView(
            card: message.deckDraftCard!,
            excludedIndices: message.excludedDraftWordIndices,
            savedDeckName: message.savedDeckName,
            isSaving: savingDeckDraft,
            onToggleWord: onToggleDeckWord,
            onSaveDeck: onSaveDeckDraft,
          ),
        if (message.scheduleActionCard != null)
          TutorScheduleActionCardView(
            card: message.scheduleActionCard!,
            isApplied: message.actionApplied,
            isApplying: applyingScheduleAction,
            onApply: onApplyScheduleAction,
          ),
        if (message.weeklyDigestCard != null)
          TutorWeeklyDigestCardView(
            card: message.weeklyDigestCard!,
            onOpenLesson: onOpenLesson,
          ),
        if (message.clozeStoryCard != null && onSelectClozeBlank != null)
          TutorClozeStoryCardView(
            card: message.clozeStoryCard!,
            answers: message.clozeAnswers,
            onSelectBlank: onSelectClozeBlank!,
          ),
        if (message.translationCard != null)
          TutorTranslationCardView(
            card: message.translationCard!,
            onAskNextPrompt: onAskFollowUp,
          ),
        if (message.roleplayCard != null)
          TutorRoleplayCardView(
            card: message.roleplayCard!,
            onSendReply: onAskFollowUp,
          ),
      ],
    );

    final Widget bubble;
    if (isUser) {
      bubble = Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.82,
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            child: contentColumn,
          ),
        ),
      );
    } else {
      bubble = Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: AiTutorBrandAvatar(size: 32),
            ),
            const SizedBox(width: 10),
            Expanded(child: contentColumn),
          ],
        ),
      );
    }

    if (!animateEntrance ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return bubble;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: Transform.scale(
            scale: 0.97 + 0.03 * t,
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: child,
          ),
        ),
      ),
      child: bubble,
    );
  }
}

class _AiMessagePinButton extends StatelessWidget {
  const _AiMessagePinButton({
    required this.messageId,
    required this.isPinned,
    required this.onTap,
  });

  final String messageId;
  final bool isPinned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isPinned ? AppColors.primary700 : AppColors.grey700;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isPinned ? AppColors.primary25 : AppColors.grey25,
        borderRadius: AppRadius.pill,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pill,
        child: InkWell(
          key: ValueKey('aiTutorPinBtn_$messageId'),
          borderRadius: AppRadius.pill,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPinned
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 13,
                  color: fg,
                ),
                const SizedBox(width: 4),
                Text(
                  isPinned ? 'Đã ghim' : 'Ghim',
                  style: designText(11.5, weight: FontWeight.w600, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AiMessageCopyButton extends StatefulWidget {
  const _AiMessageCopyButton({required this.text});
  final String text;

  @override
  State<_AiMessageCopyButton> createState() => _AiMessageCopyButtonState();
}

class _AiMessageCopyButtonState extends State<_AiMessageCopyButton> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleCopy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    _resetTimer?.cancel();
    setState(() => _copied = true);
    _resetTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final fg = _copied ? AppColors.primary700 : AppColors.grey700;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: _copied ? AppColors.primary25 : AppColors.grey25,
        borderRadius: AppRadius.pill,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pill,
        child: InkWell(
          borderRadius: AppRadius.pill,
          onTap: _handleCopy,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: AnimatedSwitcher(
              duration: dur,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: Row(
                key: ValueKey(_copied),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 13,
                    color: fg,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _copied ? 'Đã chép' : 'Sao chép',
                    style: designText(11.5, weight: FontWeight.w600, color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AiTutorTypingIndicator extends StatefulWidget {
  const AiTutorTypingIndicator({super.key, this.label, this.secondaryLabel});
  final String? label;
  final String? secondaryLabel;

  @override
  State<AiTutorTypingIndicator> createState() => _AiTutorTypingIndicatorState();
}

class _AiTutorTypingIndicatorState extends State<AiTutorTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  Timer? _stepTimer;
  bool _isSecondStep = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _stepTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _isSecondStep = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      if (_waveController.isAnimating) _waveController.stop();
    } else if (!_waveController.isAnimating) {
      _waveController.repeat();
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final statusText = _isSecondStep
        ? (widget.secondaryLabel ?? 'Đang soạn lời giải theo trình độ của bạn…')
        : (widget.label ?? 'LingoRoad đang phân tích câu hỏi…');

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AiTutorBrandAvatar(size: 30),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.cardRadius,
                border: Border.all(color: AppColors.grey100),
                boxShadow: AppShadows.level1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (index) {
                        final phase =
                            (_waveController.value * 2 * math.pi) -
                            (index * 0.9);
                        final dy = reduceMotion
                            ? 0.0
                            : -2.6 * math.max(0.0, math.sin(phase));
                        final opacity = reduceMotion
                            ? 0.85
                            : (0.45 + 0.55 * (0.5 + 0.5 * math.sin(phase)))
                                  .clamp(0.35, 1.0);
                        return Padding(
                          padding: EdgeInsets.only(right: index < 2 ? 4 : 0),
                          child: Transform.translate(
                            offset: Offset(0, dy),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: AppColors.primary600.withValues(
                                  alpha: opacity,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        statusText,
                        key: ValueKey(statusText),
                        style: designText(
                          13,
                          weight: FontWeight.w500,
                          color: AppColors.grey700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AiTutorChatInputBar extends StatelessWidget {
  const AiTutorChatInputBar({
    super.key,
    required this.controller,
    required this.isSending,
    required this.onSend,
    this.maxLength = AiTutorController.maxInputChars,
    this.hint,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final int maxLength;
  final String? hint;

  static final OutlineInputBorder _enabledBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: const BorderSide(color: AppColors.grey200),
  );

  static final OutlineInputBorder _focusedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: const BorderSide(color: AppColors.primary500, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 10, AppSpacing.md, 10),
      decoration: const BoxDecoration(
        color: AppColors.grey0,
        border: Border(top: BorderSide(color: AppColors.grey100)),
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final charCount = value.text.length;
          final isActive = !isSending && value.text.trim().isNotEmpty;
          final counterColor = charCount >= maxLength
              ? AppColors.error200
              : (charCount >= 460 ? AppColors.warning300 : AppColors.grey600);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      maxLength: maxLength,
                      maxLines: 4,
                      minLines: 1,
                      style: designText(14, color: AppColors.grey900, height: 1.4),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(
                        hintText: hint ?? 'Hỏi từ vựng, ngữ pháp hoặc ôn bài…',
                        hintStyle: designText(14, color: AppColors.grey500),
                        counterText: '',
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.grey25,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: _enabledBorder,
                        enabledBorder: _enabledBorder,
                        focusedBorder: _focusedBorder,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedScale(
                    scale: isActive ? 1.0 : 0.94,
                    duration: (MediaQuery.maybeDisableAnimationsOf(context) ??
                            false)
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: IconButton(
                        key: const Key('aiTutorSendButton'),
                        tooltip: 'Gửi cho LingoRoad',
                        onPressed: isSending ? null : onSend,
                        style: IconButton.styleFrom(
                          backgroundColor: isActive
                              ? AppColors.grey900
                              : AppColors.grey100,
                          foregroundColor: isActive
                              ? AppColors.grey0
                              : AppColors.grey500,
                          disabledBackgroundColor: AppColors.grey100,
                          disabledForegroundColor: AppColors.grey500,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          shape: const CircleBorder(),
                          animationDuration: const Duration(milliseconds: 180),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 19),
                      ),
                    ),
                  ),
                ],
              ),
              if (charCount >= 350)
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 52),
                  child: Text(
                    '$charCount/$maxLength',
                    key: const Key('aiTutorCharCounter'),
                    style: designText(
                      11.5,
                      weight: FontWeight.w600,
                      color: counterColor,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
