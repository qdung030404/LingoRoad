import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_models.dart';

class TutorVocabCardView extends StatelessWidget {
  const TutorVocabCardView({
    super.key,
    required this.card,
    this.savedDeckName,
    this.onSaveWord,
    this.onSkipSave,
    this.isSaving = false,
  });

  final TutorVocabCard card;
  final String? savedDeckName;
  final VoidCallback? onSaveWord;
  final VoidCallback? onSkipSave;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final isSaved = savedDeckName != null && savedDeckName!.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary100),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ContextualLookupText.plain(
                      card.word,
                      style: designHeading(18, color: AppColors.grey900),
                    ),
                    if (card.phonetic.isNotEmpty)
                      Text(
                        card.phonetic,
                        style: designText(
                          13,
                          color: AppColors.grey600,
                        ).copyWith(fontFamily: 'Inter'),
                      ),
                    if (card.partOfSpeech.isNotEmpty)
                      Text(
                        '(${card.partOfSpeech})',
                        style: designText(13, color: AppColors.grey600),
                      ),
                  ],
                ),
              ),
              AppSpacing.gapSm,
              _CefrPill(label: card.cefr),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            card.meaningVi,
            style: designText(
              15,
              weight: FontWeight.w600,
              color: AppColors.grey900,
            ),
          ),
          if (card.exampleEn.isNotEmpty) ...[
            AppSpacing.gapSm,
            Container(
              width: double.infinity,
              padding: AppSpacing.allSm,
              decoration: BoxDecoration(
                color: AppColors.primary25,
                borderRadius: AppRadius.cardSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ContextualLookupText.plain(
                    card.exampleEn,
                    style: designText(
                      14,
                      weight: FontWeight.w600,
                      color: AppColors.primary800,
                    ),
                  ),
                  if (card.exampleVi.isNotEmpty) ...[
                    AppSpacing.gapXs,
                    Text(
                      card.exampleVi,
                      style: designText(13, color: AppColors.grey700),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (onSaveWord != null || isSaved) ...[
            AppSpacing.gapMd,
            if (onSkipSave != null && !isSaved) ...[
              Text(
                'Bạn có muốn lưu từ này để ôn lại không?',
                style: designText(14),
              ),
              AppSpacing.gapSm,
            ],
            CustomAppButton(
              text: isSaved
                  ? 'Đã lưu vào: $savedDeckName'
                  : isSaving
                  ? 'Đang lưu…'
                  : onSkipSave != null
                  ? 'Lưu từ'
                  : 'Lưu vào từ vựng',
              isSecondary: isSaved,
              onPressed: isSaved || isSaving ? null : onSaveWord,
            ),
            if (onSkipSave != null && !isSaved)
              TextButton(
                onPressed: isSaving ? null : onSkipSave,
                child: const Text('Để sau'),
              ),
          ],
        ],
      ),
    );
  }
}

class TutorLessonCardView extends StatelessWidget {
  const TutorLessonCardView({
    super.key,
    required this.card,
    required this.onStartLesson,
  });

  final TutorLessonCard card;
  final VoidCallback onStartLesson;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary200),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CefrPill(label: card.cefr),
              AppSpacing.gapSm,
              Flexible(
                child: Text(
                  card.kind,
                  style: designText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.primary700,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            card.title,
            style: designHeading(16, color: AppColors.grey900),
          ),
          if (card.reasonVi.isNotEmpty) ...[
            AppSpacing.gapXs,
            Text(
              card.reasonVi,
              style: designText(14, color: AppColors.grey700, height: 1.4),
            ),
          ],
          AppSpacing.gapMd,
          CustomAppButton(
            text: 'Học ngay',
            onPressed: onStartLesson,
          ),
        ],
      ),
    );
  }
}

class TutorMiniQuizView extends StatelessWidget {
  const TutorMiniQuizView({
    super.key,
    required this.quizzes,
    required this.quizAnswers,
    required this.currentIndex,
    required this.onSelectOption,
    required this.onNextQuestion,
  });

  final List<TutorMiniQuiz> quizzes;
  final Map<int, int> quizAnswers;
  final int currentIndex;
  final void Function(int questionIndex, int optionIndex) onSelectOption;
  final VoidCallback onNextQuestion;

  @override
  Widget build(BuildContext context) {
    if (quizzes.isEmpty) return const SizedBox.shrink();
    final safeIndex = currentIndex.clamp(0, quizzes.length - 1);
    final quiz = quizzes[safeIndex];
    final selectedOption = quizAnswers[safeIndex];
    final answered = selectedOption != null;
    final isCorrect = answered && selectedOption == quiz.correctIndex;
    final isLast = safeIndex >= quizzes.length - 1;
    final allAnswered = quizzes.length > 1 && quizAnswers.length >= quizzes.length;
    int correctTotal = 0;
    if (allAnswered) {
      for (int i = 0; i < quizzes.length; i++) {
        if (quizAnswers[i] == quizzes[i].correctIndex) correctTotal++;
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey200),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quiz.topic.isNotEmpty
                      ? 'Kiểm tra nhanh · ${quiz.topic}'
                      : 'Kiểm tra nhanh',
                  style: designText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.primary700,
                  ),
                ),
              ),
              if (quizzes.length > 1)
                _CefrPill(label: 'Câu ${safeIndex + 1}/${quizzes.length}'),
            ],
          ),
          AppSpacing.gapXs,
          Text(
            quiz.question,
            style: designText(
              15,
              weight: FontWeight.w600,
              color: AppColors.grey900,
              height: 1.4,
            ),
          ),
          AppSpacing.gapSm,
          for (int i = 0; i < quiz.options.length; i++) ...[
            _QuizOptionButton(
              label: quiz.options[i],
              index: i,
              selectedOption: selectedOption,
              correctIndex: quiz.correctIndex,
              onTap: answered ? null : () => onSelectOption(safeIndex, i),
            ),
            if (i < quiz.options.length - 1) AppSpacing.gapSm,
          ],
          if (answered) ...[
            AppSpacing.gapMd,
            Container(
              width: double.infinity,
              padding: AppSpacing.allSm,
              decoration: BoxDecoration(
                color: isCorrect ? AppColors.success0 : AppColors.warning0,
                borderRadius: AppRadius.cardSm,
                border: Border.all(
                  color: isCorrect ? AppColors.success100 : AppColors.warning200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isCorrect ? 'Chính xác!' : 'Chưa đúng rồi, xem giải thích nhé:',
                    style: designText(
                      13,
                      weight: FontWeight.w700,
                      color: isCorrect ? AppColors.success300 : AppColors.warning300,
                    ),
                  ),
                  if (quiz.explanationVi.isNotEmpty) ...[
                    AppSpacing.gapXs,
                    Text(
                      quiz.explanationVi,
                      style: designText(
                        13,
                        color: AppColors.grey800,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!isLast) ...[
              AppSpacing.gapMd,
              CustomAppButton(
                text: 'Câu tiếp theo (${safeIndex + 2}/${quizzes.length})',
                onPressed: onNextQuestion,
              ),
            ] else if (allAnswered) ...[
              AppSpacing.gapMd,
              Container(
                width: double.infinity,
                padding: AppSpacing.allSm,
                decoration: BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.cardSm,
                  border: Border.all(color: AppColors.primary200),
                ),
                child: Text(
                  'Hoàn thành: $correctTotal/${quizzes.length} câu đúng!',
                  style: designText(
                    14,
                    weight: FontWeight.w700,
                    color: AppColors.primary800,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _QuizOptionButton extends StatelessWidget {
  const _QuizOptionButton({
    required this.label,
    required this.index,
    required this.selectedOption,
    required this.correctIndex,
    required this.onTap,
  });

  final String label;
  final int index;
  final int? selectedOption;
  final int correctIndex;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final answered = selectedOption != null;
    final isSelected = selectedOption == index;
    final isCorrectOption = index == correctIndex;

    Color bg = AppColors.grey50;
    Color border = AppColors.grey200;
    Color textColor = AppColors.grey900;

    if (answered) {
      if (isCorrectOption) {
        bg = AppColors.success0;
        border = AppColors.success100;
        textColor = AppColors.success300;
      } else if (isSelected) {
        bg = AppColors.error0;
        border = AppColors.error100;
        textColor = AppColors.error200;
      }
    }

    return Material(
      color: bg,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardSm,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardSm,
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: designText(
                    14,
                    weight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ),
              if (answered && isCorrectOption)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: AppColors.success200,
                )
              else if (answered && isSelected && !isCorrectOption)
                const Icon(
                  Icons.cancel_rounded,
                  size: 18,
                  color: AppColors.error100,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CefrPill extends StatelessWidget {
  const _CefrPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: AppRadius.tagRadius,
        border: Border.all(color: AppColors.primary200),
      ),
      child: Text(
        label,
        style: designText(
          12,
          weight: FontWeight.w700,
          color: AppColors.primary700,
        ),
      ),
    );
  }
}

class TutorLessonSkillChoiceCard extends StatelessWidget {
  const TutorLessonSkillChoiceCard({
    super.key,
    required this.onChooseSkill,
  });

  final void Function(String skillCode, String label) onChooseSkill;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _ChoiceChipButton(
            label: 'Ngữ pháp',
            icon: Icons.rule_rounded,
            onTap: () => onChooseSkill('GRAMMAR', 'Ngữ pháp'),
          ),
          _ChoiceChipButton(
            label: 'Đọc hiểu',
            icon: Icons.menu_book_rounded,
            onTap: () => onChooseSkill('READING', 'Đọc hiểu'),
          ),
          _ChoiceChipButton(
            label: 'Nghe hiểu',
            icon: Icons.headphones_rounded,
            onTap: () => onChooseSkill('LISTENING', 'Nghe hiểu'),
          ),
          _ChoiceChipButton(
            label: 'AI tự chọn',
            icon: Icons.auto_awesome_rounded,
            onTap: () => onChooseSkill('AUTO', 'AI tự chọn'),
          ),
        ],
      ),
    );
  }
}

class TutorSkillChoiceCard extends StatelessWidget {
  const TutorSkillChoiceCard({
    super.key,
    required this.onChooseSkill,
  });

  final void Function(String skillCode, String label) onChooseSkill;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _ChoiceChipButton(
            label: 'Luyện Viết',
            icon: Icons.edit_note_rounded,
            onTap: () => onChooseSkill('WRITING', 'Luyện Viết'),
          ),
          _ChoiceChipButton(
            label: 'Nói: Đọc đoạn văn',
            icon: Icons.menu_book_rounded,
            onTap: () => onChooseSkill(
              'SPEAKING_READ_ALOUD',
              'Nói: Đọc đoạn văn',
            ),
          ),
          _ChoiceChipButton(
            label: 'Nói: Hội thoại AI',
            icon: Icons.mic_rounded,
            onTap: () => onChooseSkill(
              'SPEAKING_CONVERSATION',
              'Nói: Hội thoại AI',
            ),
          ),
        ],
      ),
    );
  }
}

class TutorTopicChoiceCard extends StatelessWidget {
  const TutorTopicChoiceCard({
    super.key,
    required this.onRandomTopic,
  });

  final VoidCallback onRandomTopic;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: _ChoiceChipButton(
        label: 'Chủ đề ngẫu nhiên',
        icon: Icons.shuffle_rounded,
        onTap: onRandomTopic,
      ),
    );
  }
}

class _ChoiceChipButton extends StatelessWidget {
  const _ChoiceChipButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: AppColors.primary700),
      label: Text(
        label,
        style: designText(
          13,
          weight: FontWeight.w600,
          color: AppColors.primary700,
        ),
      ),
      backgroundColor: AppColors.primary50,
      side: const BorderSide(color: AppColors.primary200),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.pill),
      onPressed: onTap,
    );
  }
}

class TutorPracticePromptCardView extends StatelessWidget {
  const TutorPracticePromptCardView({
    super.key,
    required this.card,
    required this.onStartPractice,
  });

  final TutorPracticePromptCard card;
  final VoidCallback onStartPractice;

  String get _skillLabel => switch (card.skill) {
    'WRITING' => 'LUYỆN VIẾT',
    'SPEAKING_READ_ALOUD' => 'NÓI · ĐỌC ĐOẠN VĂN',
    'SPEAKING_CONVERSATION' => 'NÓI · HỘI THOẠI AI',
    _ => card.skill,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary200),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CefrPill(label: card.cefr),
              AppSpacing.gapSm,
              Flexible(
                child: Text(
                  _skillLabel,
                  style: designText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.primary700,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            card.title,
            style: designHeading(16, color: AppColors.grey900),
          ),
          AppSpacing.gapSm,
          Container(
            width: double.infinity,
            padding: AppSpacing.allSm,
            decoration: BoxDecoration(
              color: AppColors.primary25,
              borderRadius: AppRadius.cardSm,
            ),
            child: ContextualLookupText.plain(
              card.promptEn,
              style: designText(
                14,
                weight: FontWeight.w500,
                color: AppColors.grey900,
                height: 1.45,
              ),
            ),
          ),
          if (card.suggestedWords.isNotEmpty) ...[
            AppSpacing.gapSm,
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final word in card.suggestedWords)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      borderRadius: AppRadius.tagRadius,
                      border: Border.all(color: AppColors.grey200),
                    ),
                    child: Text(
                      word,
                      style: designText(
                        12,
                        weight: FontWeight.w600,
                        color: AppColors.grey800,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (card.hintsVi.isNotEmpty) ...[
            AppSpacing.gapSm,
            for (final hint in card.hintsVi)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '• $hint',
                  style: designText(13, color: AppColors.grey700, height: 1.4),
                ),
              ),
          ],
          AppSpacing.gapMd,
          CustomAppButton(
            text: 'Luyện ngay',
            onPressed: onStartPractice,
          ),
        ],
      ),
    );
  }
}

class TutorEvaluationSummaryCardView extends StatelessWidget {
  const TutorEvaluationSummaryCardView({
    super.key,
    required this.card,
    this.onAskFollowUp,
  });

  final TutorEvaluationSummaryCard card;
  final VoidCallback? onAskFollowUp;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.success100),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CefrPill(label: card.scoreLabel),
              AppSpacing.gapSm,
              Expanded(
                child: Text(
                  card.title,
                  style: designHeading(15, color: AppColors.grey900),
                ),
              ),
            ],
          ),
          if (card.summaryVi.isNotEmpty) ...[
            AppSpacing.gapSm,
            Text(
              card.summaryVi,
              style: designText(14, color: AppColors.grey800, height: 1.45),
            ),
          ],
          if (card.highlights.isNotEmpty) ...[
            AppSpacing.gapSm,
            for (final item in card.highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '• $item',
                  style: designText(13, color: AppColors.grey700, height: 1.4),
                ),
              ),
          ],
          if (onAskFollowUp != null && card.followUpPrompt.isNotEmpty) ...[
            AppSpacing.gapMd,
            CustomAppButton(
              text: 'Hỏi AI cách cải thiện',
              isSecondary: true,
              onPressed: onAskFollowUp,
            ),
          ],
        ],
      ),
    );
  }
}
