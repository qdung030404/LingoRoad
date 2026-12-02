import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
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

class AiTutorTypingIndicator extends StatelessWidget {
  const AiTutorTypingIndicator({super.key});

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

class AiTutorChatInputBar extends StatelessWidget {
  const AiTutorChatInputBar({
    super.key,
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
