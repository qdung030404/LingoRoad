import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_cards.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_models.dart';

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
    this.onOpenPracticePrompt,
    this.onSaveVocab,
    this.onSkipVocab,
    this.savedWordDeck,
    this.savingWord = false,
    this.wordSaveError,
  });

  final TutorMessage message;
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

  static TextSpan _buildFormattedAiSpan(String text, TextStyle baseStyle) {
    final pattern = RegExp(r'\*\*(.+?)\*\*', dotAll: true);
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final boldContent = match.group(1);
      if (boldContent != null && boldContent.isNotEmpty) {
        children.add(
          TextSpan(
            text: boldContent,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }
    if (children.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }
    return TextSpan(style: baseStyle, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final aiBaseStyle = designText(14, color: AppColors.grey900, height: 1.45);
    final bubble = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isUser
            ? AppColors.primary600
            : (message.isRefused ? AppColors.warning0 : AppColors.grey0),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isUser ? 18 : 6),
          topRight: Radius.circular(isUser ? 6 : 18),
          bottomLeft: const Radius.circular(18),
          bottomRight: const Radius.circular(18),
        ),
        border: isUser
            ? null
            : Border.all(
                color: message.isRefused
                    ? AppColors.warning200
                    : AppColors.grey200,
              ),
        boxShadow: isUser ? null : AppShadows.level1,
      ),
      child: isUser || message.isRefused
          ? Text(
              message.text,
              style: designText(
                14,
                color: isUser ? AppColors.grey0 : AppColors.grey900,
                height: 1.45,
              ),
            )
          : ContextualLookupText.rich(
              _buildFormattedAiSpan(message.text, aiBaseStyle),
              style: aiBaseStyle,
            ),
    );

    final contentColumn = Column(
      crossAxisAlignment: isUser
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        bubble,
        if (message.vocabCard != null)
          TutorVocabCardView(
            card: message.vocabCard!,
            savedDeckName: savedWordDeck ?? message.savedDeckName,
            onSaveWord: onSaveVocab,
            onSkipSave: onSkipVocab,
            isSaving: savingWord,
          ),
        if (wordSaveError case final String error)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(error, style: designText(12, color: AppColors.error200)),
          ),
        if (message.lessonCard != null && onOpenLesson != null)
          TutorLessonCardView(
            card: message.lessonCard!,
            onStartLesson: () => onOpenLesson!(message.lessonCard!),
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
    );

    if (isUser) {
      return Align(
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
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(top: 2),
            decoration: const BoxDecoration(
              color: AppColors.primary100,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: AppColors.primary700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: contentColumn),
        ],
      ),
    );
  }
}

class AiTutorTypingIndicator extends StatelessWidget {
  const AiTutorTypingIndicator({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.primary100,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: AppColors.primary700,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: AppColors.grey0,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: AppColors.grey200),
            ),
            child: Text(
              label ?? 'Trợ lý AI đang trả lời...',
              style: designText(13, color: AppColors.grey600),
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
              maxLength: maxLength,
              maxLines: 3,
              minLines: 1,
              textAlignVertical: TextAlignVertical.top,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: hint ?? 'Hỏi từ vựng, ngữ pháp hoặc ôn bài...',
                hintStyle: designText(14, color: AppColors.grey600),
                counterText: '',
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.grey200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.grey200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: AppColors.primary500,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          AppSpacing.gapSm,
          IconButton.filled(
            key: const Key('aiTutorSendButton'),
            tooltip: 'Gửi câu hỏi AI',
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
