import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_tts_helper.dart';
import 'ai_tutor_models.dart';

extension TutorPracticePromptCardSkillX on TutorPracticePromptCard {
  bool get isSpeakingReadAloud =>
      skill.trim().toUpperCase() == 'SPEAKING_READ_ALOUD';
}

class TutorLessonSkillChoiceCard extends StatelessWidget {
  const TutorLessonSkillChoiceCard({super.key, required this.onChooseSkill});
  final void Function(String skillCode, String label) onChooseSkill;

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData)>[
      ('GRAMMAR', context.tr('ai_tutor.lessonCard.kindGrammar'), Icons.rule_rounded),
      ('READING', context.tr('ai_tutor.lessonCard.kindReading'), Icons.menu_book_outlined),
      ('LISTENING', context.tr('ai_tutor.lessonCard.kindListening'), Icons.headphones_outlined),
      ('AUTO', context.tr('ai_tutor.practice.aiAuto'), Icons.tune_rounded),
    ];
    return Padding(
      padding: AppSpacing.top8,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final (code, label, icon) in items)
            _choiceChipButton(label, icon, () => onChooseSkill(code, label)),
        ],
      ),
    );
  }
}

class TutorSkillChoiceCard extends StatelessWidget {
  const TutorSkillChoiceCard({super.key, required this.onChooseSkill});
  final void Function(String skillCode, String label) onChooseSkill;

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData)>[
      ('WRITING', context.tr('ai_tutor.practice.writing'), Icons.edit_note_rounded),
      (
        'SPEAKING_READ_ALOUD',
        context.tr('ai_tutor.practice.speakingReadAloud'),
        Icons.menu_book_outlined,
      ),
      (
        'SPEAKING_CONVERSATION',
        context.tr('ai_tutor.practice.speakingConversation'),
        Icons.mic_none_rounded,
      ),
    ];
    return Padding(
      padding: AppSpacing.top8,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final (code, label, icon) in items)
            _choiceChipButton(label, icon, () => onChooseSkill(code, label)),
        ],
      ),
    );
  }
}

class TutorTopicChoiceCard extends StatelessWidget {
  const TutorTopicChoiceCard({super.key, required this.onRandomTopic});
  final VoidCallback onRandomTopic;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.top8,
    child: _choiceChipButton(
      context.tr('ai_tutor.practice.randomTopic'),
      Icons.shuffle_rounded,
      onRandomTopic,
    ),
  );
}

Widget _choiceChipButton(String label, IconData icon, VoidCallback onTap) =>
    Material(
      color: AppColors.grey0,
      shape: const StadiumBorder(side: AppBorders.outlineSide),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.fromLTRB(
            AppSpacing.sm,
            AppSpacing.s6,
            AppSpacing.s12,
            AppSpacing.s6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 15, color: AppColors.primary700),
              ),
              AppSpacing.gapW7,
              Text(
                label,
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: AppColors.grey900,
                ),
              ),
            ],
          ),
        ),
      ),
    );

class TutorPracticePromptCardView extends StatefulWidget {
  const TutorPracticePromptCardView({
    super.key,
    required this.card,
    required this.onStartPractice,
    this.onSpeak,
  });

  final TutorPracticePromptCard card;
  final VoidCallback onStartPractice;
  final Future<void> Function(String text)? onSpeak;

  @override
  State<TutorPracticePromptCardView> createState() =>
      _TutorPracticePromptCardViewState();
}

class _TutorPracticePromptCardViewState
    extends State<TutorPracticePromptCardView> {
  VocabularyTtsHelper? _tts;
  bool _isSpeaking = false;

  @override
  void dispose() {
    _tts?.dispose();
    super.dispose();
  }

  String _skillLabel(BuildContext context) =>
      switch (widget.card.skill.trim().toUpperCase()) {
        'WRITING' => context.tr('ai_tutor.practice.tagWriting'),
        'SPEAKING_READ_ALOUD' =>
          context.tr('ai_tutor.practice.tagSpeakingReadAloud'),
        'SPEAKING_CONVERSATION' =>
          context.tr('ai_tutor.practice.tagSpeakingConversation'),
        'SPEAKING' => context.tr('ai_tutor.practice.tagSpeaking'),
        _ => context.tr('ai_tutor.practice.tagDefault'),
      };

  Future<void> _playPromptAudio() async {
    final text = widget.card.promptEn.trim();
    if (text.isEmpty || _isSpeaking) return;
    setState(() => _isSpeaking = true);
    try {
      if (widget.onSpeak != null) {
        await widget.onSpeak!(text);
      } else {
        await (_tts ??= VocabularyTtsHelper()).speak(text);
      }
    } finally {
      if (mounted) setState(() => _isSpeaking = false);
    }
  }

  Widget _buildSpeakSampleButton() => Material(
    color: _isSpeaking ? AppColors.primary25 : AppColors.grey0,
    shape: const StadiumBorder(side: AppBorders.outlineSide),
    child: InkWell(
      key: const Key('tutorPracticePromptSpeakButton'),
      customBorder: const StadiumBorder(),
      onTap: _playPromptAudio,
      child: Padding(
        padding: AppSpacing.pillPadding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.volume_up_rounded,
              size: 16,
              color: AppColors.primary700,
            ),
            AppSpacing.gapW5,
            Text(
              context.tr('ai_tutor.practice.listenSample'),
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: AppColors.grey900,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final rawCefr = card.cefr.trim();
    final cefrText = rawCefr.toUpperCase().startsWith('CEFR')
        ? rawCefr
        : 'CEFR ${rawCefr.isEmpty ? 'A1' : rawCefr}';

    return Container(
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _pillTag(
                      _skillLabel(context),
                      AppColors.primary25,
                      AppColors.primary700,
                    ),
                    _pillTag(
                      cefrText,
                      AppColors.grey25,
                      AppColors.grey800,
                      AppColors.grey200,
                    ),
                  ],
                ),
              ),
              if (card.isSpeakingReadAloud && card.promptEn.trim().isNotEmpty)
                _buildSpeakSampleButton(),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            card.title,
            style: designHeading(16, color: AppColors.grey900, height: 1.3),
          ),
          AppSpacing.gapSm,
          Container(
            width: double.infinity,
            padding: AppSpacing.all12,
            decoration: const BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: AppBorders.subtle,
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
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final word in card.suggestedWords)
                  _pillTag(
                    word,
                    AppColors.grey0,
                    AppColors.grey800,
                    AppColors.grey200,
                  ),
              ],
            ),
          ],
          if (card.hintsVi.isNotEmpty) ...[
            AppSpacing.gapSm,
            for (final hint in card.hintsVi) _bulletHintRow(hint),
          ],
          AppSpacing.gapMd,
          CustomAppButton(
            text: context.tr('ai_tutor.practice.startNow'),
            borderRadius: AppRadius.pill,
            fontSize: 14,
            onPressed: widget.onStartPractice,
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
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _pillTag(
                card.scoreLabel,
                AppColors.success0,
                AppColors.success300,
                AppColors.success100,
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Text(
                  card.title,
                  style: designHeading(15, color: AppColors.grey900),
                ),
              ),
            ],
          ),
          if (card.summaryVi.trim().isNotEmpty) ...[
            AppSpacing.gapSm,
            Text(
              card.summaryVi.trim(),
              style: designText(14, color: AppColors.grey800, height: 1.45),
            ),
          ],
          if (card.highlights.isNotEmpty) ...[
            AppSpacing.gapSm,
            for (final item in card.highlights) _bulletHintRow(item),
          ],
          if (onAskFollowUp != null && card.followUpPrompt.isNotEmpty) ...[
            AppSpacing.gapMd,
            CustomAppButton(
              text: context.tr('ai_tutor.practice.askImprovement'),
              isSecondary: true,
              borderRadius: AppRadius.pill,
              fontSize: 14,
              onPressed: onAskFollowUp,
            ),
          ],
        ],
      ),
    );
  }
}

Widget _pillTag(String label, Color bg, Color fg, [Color? borderColor]) =>
    Container(
      padding: AppSpacing.pillSmPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pill,
        border: borderColor == null ? null : AppBorders.solid(borderColor),
      ),
      child: Text(
        label,
        style: designText(12, weight: FontWeight.w600, color: fg),
      ),
    );

Widget _bulletHintRow(String text) => Padding(
  padding: AppSpacing.bottom4,
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 5,
        height: 5,
        margin: AppSpacing.only(top: AppSpacing.s7, right: AppSpacing.sm),
        decoration: const BoxDecoration(
          color: AppColors.primary600,
          shape: BoxShape.circle,
        ),
      ),
      Expanded(
        child: Text(
          text,
          style: designText(13, color: AppColors.grey700, height: 1.4),
        ),
      ),
    ],
  ),
);
