import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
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
part 'ai_tutor_sheet_input_widgets.dart';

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
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.xxs,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          for (int i = 0; i < suggestions.length; i++) ...[
            if (i > 0) AppSpacing.gapSm,
            Material(
              color: AppColors.grey0,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.pill,
                side: AppBorders.outlineSide,
              ),
              child: InkWell(
                borderRadius: AppRadius.pill,
                onTap: enabled ? () => onTapChip(suggestions[i]) : null,
                child: Padding(
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.s6,
                    AppSpacing.s5,
                    AppSpacing.s12,
                    AppSpacing.s5,
                  ),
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
                      AppSpacing.gapW7,
                      Text(
                        localizedTutorSuggestionLabel(context, suggestions[i]),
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

  Widget _buildBubbleCard(BuildContext context) {
    if (message.isUser) {
      return Container(
        key: ValueKey('aiTutorUserBubble_${message.id}'),
        padding: AppSpacing.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s11,
        ),
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.cardRadius,
          border: Border.fromBorderSide(AppBorders.primarySide),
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
        padding: AppSpacing.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s12,
        ),
        decoration: const BoxDecoration(
          color: AppColors.warning0,
          borderRadius: AppRadius.cardRadius,
          border: AppBorders.warningSoft,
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
                AppSpacing.gapW6,
                Flexible(
                  child: Text(
                    context.tr('ai_tutor.bubble.refusedTitle'),
                    style: designText(
                      12,
                      weight: FontWeight.w700,
                      color: AppColors.warning300,
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.gapH6,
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
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.s14,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.isOfflineAnswer) ...[
            Container(
              key: ValueKey('aiTutorOfflineBadge_${message.id}'),
              margin: AppSpacing.bottom6,
              padding: AppSpacing.pillSmPadding,
              decoration: BoxDecoration(
                color: DictionaryPalette.petrolBg,
                borderRadius: AppRadius.pill,
                border: AppBorders.solid(DictionaryPalette.petrolBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.offline_bolt_rounded,
                    size: 13,
                    color: DictionaryPalette.petrolInk,
                  ),
                  AppSpacing.gapW4,
                  Flexible(
                    child: Text(
                      context.tr('ai_tutor.bubble.offlineBadge'),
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
            AppSpacing.gapH8,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (showPin)
                  _AiMessagePinButton(
                    messageId: message.id,
                    isPinned: isBookmarked,
                    onTap: onToggleBookmark!,
                  ),
                if (showPin && showCopy) AppSpacing.gapW6,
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
          _buildBubbleCard(context),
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
            padding: AppSpacing.top4,
            child: Material(
              color: AppColors.primary25,
              shape: StadiumBorder(
                side: AppBorders.side(AppColors.primary300),
              ),
              child: InkWell(
                key: ValueKey('aiTutorAskDeepAiButton_${message.id}'),
                customBorder: const StadiumBorder(),
                onTap: onAskDeepAi,
                child: Padding(
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: AppColors.primary700,
                      ),
                      AppSpacing.gapW6,
                      Flexible(
                        child: Text(
                          context.tr('ai_tutor.bubble.askDeepAi'),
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
            padding: AppSpacing.top6,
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
            margin: AppSpacing.bottom16,
            child: contentColumn,
          ),
        ),
      );
    } else {
      bubble = Container(
        margin: AppSpacing.bottom16,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: AppSpacing.top2,
              child: AiTutorBrandAvatar(size: 32),
            ),
            AppSpacing.gapW10,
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
            padding: AppSpacing.badgePadding,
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
                AppSpacing.gapW4,
                Text(
                  isPinned
                      ? context.tr('ai_tutor.bubble.pinned')
                      : context.tr('ai_tutor.bubble.pin'),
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
            padding: AppSpacing.badgePadding,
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
                  AppSpacing.gapW4,
                  Text(
                    _copied
                        ? context.tr('ai_tutor.bubble.copied')
                        : context.tr('ai_tutor.bubble.copy'),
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
