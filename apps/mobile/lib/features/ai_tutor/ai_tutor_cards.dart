import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_tts_helper.dart';
import 'ai_tutor_models.dart';

export 'ai_tutor_practice_cards.dart';
export 'ai_tutor_quiz_card.dart';

class TutorVocabCardView extends StatefulWidget {
  const TutorVocabCardView({
    super.key,
    required this.card,
    this.savedDeckName,
    this.onSaveWord,
    this.onSkipSave,
    this.isSaving = false,
    this.onSpeak,
  });

  final TutorVocabCard card;
  final String? savedDeckName;
  final VoidCallback? onSaveWord;
  final VoidCallback? onSkipSave;
  final bool isSaving;
  final Future<void> Function(String text)? onSpeak;

  @override
  State<TutorVocabCardView> createState() => _TutorVocabCardViewState();
}

class _TutorVocabCardViewState extends State<TutorVocabCardView> {
  VocabularyTtsHelper? _tts;
  String? _speakingTarget;

  @override
  void dispose() {
    _tts?.dispose();
    super.dispose();
  }

  Future<void> _handleSpeak(String target, String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _speakingTarget != null) return;
    setState(() => _speakingTarget = target);
    try {
      if (widget.onSpeak != null) {
        await widget.onSpeak!(text);
      } else if (!await (_tts ??= VocabularyTtsHelper()).speak(text) && mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(VocabularyTtsHelper.unavailableMessage)));
      }
    } finally {
      if (mounted) setState(() => _speakingTarget = null);
    }
  }

  Widget _buildMetaBadges(TutorVocabCard card) {
    final phonetic = card.phonetic.trim();
    final pos = card.partOfSpeech.trim();
    final cefr = card.cefr.trim();
    if (phonetic.isEmpty && pos.isEmpty && cefr.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: AppSpacing.top6,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (phonetic.isNotEmpty)
            _cardPill(
              key: const Key('tutorVocabPhoneticPill'),
              text: phonetic,
              bg: AppColors.grey25,
              border: AppBorders.subtle,
              style: AppTextStyles.ipa(fontSize: AppTextSizes.smPlus, color: AppColors.grey700),
            ),
          if (pos.isNotEmpty)
            _cardPill(
              key: const Key('tutorVocabPosBadge'),
              text: pos,
              bg: AppColors.primary25,
              border: AppBorders.primarySoft,
              style: designText(12, weight: FontWeight.w600, color: AppColors.primary700),
            ),
          if (cefr.isNotEmpty)
            _cardPill(
              text: cefr,
              bg: AppColors.grey25,
              border: AppBorders.outline,
              style: designText(12, weight: FontWeight.w700, color: AppColors.grey800),
            ),
        ],
      ),
    );
  }

  Widget _buildExampleBox(String exampleEn, String exampleVi) {
    final enStyle = designText(
      14,
      weight: FontWeight.w500,
      color: AppColors.grey900,
      height: 1.45,
    );
    return Container(
      key: const Key('tutorVocabExampleBox'),
      width: double.infinity,
      padding: AppSpacing.all12,
      decoration: const BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContextualLookupText.plain(exampleEn, style: enStyle),
                if (exampleVi.isNotEmpty) ...[
                  AppSpacing.gapXs,
                  Text(
                    exampleVi,
                    style: designText(
                      13,
                      color: AppColors.grey700,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          AppSpacing.gapSm,
          _roundSpeakerButton(
            buttonKey: const Key('tutorVocabSpeakExampleButton'),
            tooltip: context.tr('ai_tutor.vocabCard.speakExampleTooltip'),
            size: 30,
            iconSize: 16,
            active: _speakingTarget == 'example',
            onTap: () => _handleSpeak('example', exampleEn),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveActions(BuildContext context, bool isSaved) {
    if (!isSaved && widget.onSkipSave != null && widget.onSaveWord != null) {
      return Row(
        children: [
          Expanded(
            child: CustomAppButton(
              key: const Key('tutorVocabSkipButton'),
              text: context.tr('ai_tutor.vocabCard.later'),
              isSecondary: true,
              borderRadius: AppRadius.pill,
              fontSize: 14,
              onPressed: widget.isSaving ? null : widget.onSkipSave,
            ),
          ),
          AppSpacing.gapSm,
          Expanded(
            child: CustomAppButton(
              key: const Key('tutorVocabSaveButton'),
              text: widget.isSaving
                  ? context.tr('ai_tutor.vocabCard.saving')
                  : context.tr('ai_tutor.vocabCard.saveWord'),
              borderRadius: AppRadius.pill,
              fontSize: 14,
              onPressed: widget.isSaving ? null : widget.onSaveWord,
            ),
          ),
        ],
      );
    }
    return CustomAppButton(
      key: const Key('tutorVocabSaveButton'),
      text: isSaved
          ? context.tr(
              'ai_tutor.vocabCard.savedToDeck',
              args: {'deckName': widget.savedDeckName ?? ''},
            )
          : (widget.isSaving
                ? context.tr('ai_tutor.vocabCard.saving')
                : context.tr('ai_tutor.vocabCard.saveToVocab')),
      isSecondary: isSaved,
      borderRadius: AppRadius.pill,
      fontSize: 14,
      onPressed: (isSaved || widget.isSaving) ? null : widget.onSaveWord,
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final isSaved =
        widget.savedDeckName != null && widget.savedDeckName!.isNotEmpty;
    final exampleEn = card.exampleEn.trim();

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ContextualLookupText.plain(
                      card.word,
                      style: designHeading(18, color: AppColors.grey900),
                    ),
                    _buildMetaBadges(card),
                  ],
                ),
              ),
              AppSpacing.gapSm,
              _roundSpeakerButton(
                buttonKey: const Key('tutorVocabSpeakWordButton'),
                tooltip: context.tr('ai_tutor.vocabCard.speakWordTooltip'),
                size: 36,
                iconSize: 19,
                active: _speakingTarget == 'word',
                onTap: () => _handleSpeak('word', card.word),
              ),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            card.meaningVi,
            style: designText(
              15,
              weight: FontWeight.w600,
              color: AppColors.grey900,
              height: 1.4,
            ),
          ),
          if (exampleEn.isNotEmpty) ...[
            AppSpacing.gapSm,
            _buildExampleBox(exampleEn, card.exampleVi.trim()),
          ],
          if (widget.onSaveWord != null || isSaved) ...[
            AppSpacing.gapMd,
            _buildSaveActions(context, isSaved),
          ],
        ],
      ),
    );
  }
}

Widget _cardPill({
  Key? key,
  required String text,
  required Color bg,
  required TextStyle style,
  Border? border,
}) => Container(
  key: key,
  padding: AppSpacing.pillSmPadding,
  decoration: BoxDecoration(
    color: bg,
    borderRadius: AppRadius.pill,
    border: border,
  ),
  child: Text(text, style: style),
);

Widget _roundSpeakerButton({
  required Key buttonKey,
  required String tooltip,
  required double size,
  required double iconSize,
  required bool active,
  required VoidCallback onTap,
}) => Tooltip(
  message: tooltip,
  child: Material(
    color: active ? AppColors.primary100 : AppColors.primary25,
    shape: const CircleBorder(),
    child: InkWell(
      key: buttonKey,
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(
          Icons.volume_up_rounded,
          size: iconSize,
          color: AppColors.primary700,
        ),
      ),
    ),
  ),
);

class TutorLessonCardView extends StatelessWidget {
  const TutorLessonCardView({
    super.key,
    required this.card,
    this.onStartLesson,
  });

  final TutorLessonCard card;
  final VoidCallback? onStartLesson;

  static ({String label, IconData icon}) _resolveKindMeta(
    BuildContext context,
    String rawKind,
  ) => switch (rawKind.trim().toUpperCase()) {
    'GRAMMAR' => (label: context.tr('ai_tutor.lessonCard.kindGrammar'), icon: Icons.rule_rounded),
    'READING' => (label: context.tr('ai_tutor.lessonCard.kindReading'), icon: Icons.menu_book_outlined),
    'LISTENING' => (label: context.tr('ai_tutor.lessonCard.kindListening'), icon: Icons.headphones_outlined),
    'SPEAKING' || 'SPEAKING_READ_ALOUD' || 'SPEAKING_CONVERSATION' => (
      label: context.tr('ai_tutor.lessonCard.kindSpeaking'),
      icon: Icons.mic_none_rounded,
    ),
    'WRITING' => (label: context.tr('ai_tutor.lessonCard.kindWriting'), icon: Icons.edit_note_rounded),
    'VOCABULARY' => (label: context.tr('ai_tutor.lessonCard.kindVocabulary'), icon: Icons.translate_rounded),
    _ => (label: context.tr('ai_tutor.lessonCard.kindDefault'), icon: Icons.school_outlined),
  };

  @override
  Widget build(BuildContext context) {
    final meta = _resolveKindMeta(context, card.kind);
    final rawCefr = card.cefr.trim();
    final cefrText = rawCefr.toUpperCase().startsWith('CEFR')
        ? rawCefr
        : 'CEFR ${rawCefr.isEmpty ? 'A1' : rawCefr}';

    return Container(
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: const BoxDecoration(
        color: AppColors.grey5,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.smRadius,
                ),
                child: Icon(meta.icon, size: 20, color: AppColors.primary700),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _cardPill(
                          text: meta.label,
                          bg: AppColors.primary25,
                          style: designText(12, weight: FontWeight.w600, color: AppColors.primary700),
                        ),
                        _cardPill(
                          text: cefrText,
                          bg: AppColors.grey25,
                          border: AppBorders.solid(AppColors.grey100),
                          style: designText(12, weight: FontWeight.w600, color: AppColors.grey800),
                        ),
                      ],
                    ),
                    AppSpacing.gapSm,
                    Text(
                      card.title,
                      style: designHeading(
                        16,
                        color: AppColors.grey900,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (card.reasonVi.trim().isNotEmpty) ...[
            AppSpacing.gapSm,
            Text(
              card.reasonVi.trim(),
              style: designText(14, color: AppColors.grey700, height: 1.45),
            ),
          ],
          if (onStartLesson != null) ...[
            AppSpacing.gapMd,
            CustomAppButton(
              key: const Key('tutorLessonStartButton'),
              text: context.tr('ai_tutor.lessonCard.openLesson'),
              borderRadius: AppRadius.pill,
              fontSize: 14,
              onPressed: onStartLesson,
            ),
          ],
        ],
      ),
    );
  }
}
