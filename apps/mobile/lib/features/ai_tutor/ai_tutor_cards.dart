import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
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
          ..showSnackBar(const SnackBar(content: Text(VocabularyTtsHelper.unavailableMessage)));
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
    const pad = EdgeInsets.symmetric(horizontal: 8, vertical: 3);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (phonetic.isNotEmpty)
            Container(
              key: const Key('tutorVocabPhoneticPill'),
              padding: pad,
              decoration: BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.pill,
                border: Border.all(color: AppColors.grey100),
              ),
              child: Text(
                phonetic,
                style: designText(
                  12.5,
                  color: AppColors.grey700,
                ).copyWith(fontFamily: 'Inter'),
              ),
            ),
          if (pos.isNotEmpty)
            Container(
              key: const Key('tutorVocabPosBadge'),
              padding: pad,
              decoration: BoxDecoration(
                color: AppColors.primary25,
                borderRadius: AppRadius.pill,
                border: Border.all(color: AppColors.primary100),
              ),
              child: Text(
                pos,
                style: designText(
                  12,
                  weight: FontWeight.w600,
                  color: AppColors.primary700,
                ),
              ),
            ),
          if (cefr.isNotEmpty)
            Container(
              padding: pad,
              decoration: BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.pill,
                border: Border.all(color: AppColors.grey200),
              ),
              child: Text(
                cefr,
                style: designText(
                  12,
                  weight: FontWeight.w700,
                  color: AppColors.grey800,
                ),
              ),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: AppColors.grey100),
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
            tooltip: 'Nghe câu ví dụ',
            size: 30,
            iconSize: 16,
            active: _speakingTarget == 'example',
            onTap: () => _handleSpeak('example', exampleEn),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveActions(bool isSaved) {
    if (!isSaved && widget.onSkipSave != null && widget.onSaveWord != null) {
      return Row(
        children: [
          Expanded(
            child: CustomAppButton(
              key: const Key('tutorVocabSkipButton'),
              text: 'Để sau',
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
              text: widget.isSaving ? 'Đang lưu…' : 'Lưu từ',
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
          ? 'Đã lưu vào: ${widget.savedDeckName}'
          : (widget.isSaving ? 'Đang lưu…' : 'Lưu vào từ vựng'),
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
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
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
                tooltip: 'Nghe phát âm từ',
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
            _buildSaveActions(isSaved),
          ],
        ],
      ),
    );
  }
}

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

  static ({String label, IconData icon}) _resolveKindMeta(String rawKind) =>
      switch (rawKind.trim().toUpperCase()) {
        'GRAMMAR' => (label: 'Ngữ pháp', icon: Icons.rule_rounded),
        'READING' => (label: 'Đọc hiểu', icon: Icons.menu_book_outlined),
        'LISTENING' => (label: 'Nghe hiểu', icon: Icons.headphones_outlined),
        'SPEAKING' ||
        'SPEAKING_READ_ALOUD' ||
        'SPEAKING_CONVERSATION' =>
          (label: 'Luyện nói', icon: Icons.mic_none_rounded),
        'WRITING' => (label: 'Luyện viết', icon: Icons.edit_note_rounded),
        'VOCABULARY' => (label: 'Từ vựng', icon: Icons.translate_rounded),
        _ => (label: 'Bài học', icon: Icons.school_outlined),
      };

  Widget _pill(String text, Color bg, Color fg, [Color? border]) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: AppRadius.pill,
      border: border == null ? null : Border.all(color: border),
    ),
    child: Text(text, style: designText(12, weight: FontWeight.w600, color: fg)),
  );

  @override
  Widget build(BuildContext context) {
    final meta = _resolveKindMeta(card.kind);
    final rawCefr = card.cefr.trim();
    final cefrText = rawCefr.toUpperCase().startsWith('CEFR')
        ? rawCefr
        : 'CEFR ${rawCefr.isEmpty ? 'A1' : rawCefr}';

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey5,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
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
                decoration: BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(meta.icon, size: 20, color: AppColors.primary700),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _pill(meta.label, AppColors.primary25, AppColors.primary700),
                        _pill(
                          cefrText,
                          AppColors.grey25,
                          AppColors.grey800,
                          AppColors.grey100,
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
              text: 'Mở bài học',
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
