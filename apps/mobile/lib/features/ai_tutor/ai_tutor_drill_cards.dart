import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_models.dart';
import 'ai_tutor_offline_assist.dart';

export 'ai_tutor_roleplay_card.dart';

class TutorClozeStoryCardView extends StatefulWidget {
  const TutorClozeStoryCardView({
    super.key,
    required this.card,
    this.answers = const <int, int>{},
    required this.onSelectBlank,
  });

  final TutorClozeStoryCard card;
  final Map<int, int> answers;
  final void Function(int blankIndex, int optionIndex) onSelectBlank;

  @override
  State<TutorClozeStoryCardView> createState() =>
      _TutorClozeStoryCardViewState();
}

class _TutorClozeStoryCardViewState extends State<TutorClozeStoryCardView> {
  bool _showVi = false;

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    return Container(
      key: const Key('tutorClozeStoryCard'),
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
            children: [
              _drillPill('Truyện ngắn ôn từ', AppColors.primary25, AppColors.primary700),
              const SizedBox(width: 6),
              _drillPill('CEFR ${card.cefr}', AppColors.grey25, AppColors.grey800, AppColors.grey200),
            ],
          ),
          AppSpacing.gapSm,
          Text(card.title, style: designHeading(16, color: AppColors.grey900)),
          AppSpacing.gapSm,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: Border.all(color: AppColors.grey100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContextualLookupText.plain(
                  card.storyEn,
                  style: designText(14, color: AppColors.grey900, height: 1.5),
                ),
                if (card.storyVi.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => setState(() => _showVi = !_showVi),
                    child: Text(
                      _showVi ? 'Ẩn bản dịch' : 'Xem bản dịch tiếng Việt',
                      style: designText(12.5, weight: FontWeight.w600, color: AppColors.primary700),
                    ),
                  ),
                  if (_showVi) ...[
                    const SizedBox(height: 6),
                    Text(card.storyVi, style: designText(13, color: AppColors.grey700, height: 1.4)),
                  ],
                ] else
                  AiTutorInlineOfflineTranslateToggle(englishText: card.storyEn),
              ],
            ),
          ),
          for (int i = 0; i < card.blanks.length; i++) ...[
            AppSpacing.gapSm,
            _buildBlankItem(i, card.blanks[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildBlankItem(int index, TutorMiniQuiz blank) {
    final chosen = widget.answers[index];
    final isAnswered = chosen != null;
    final isRight = chosen == blank.correctIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chỗ trống [${index + 1}]',
          style: designText(12.5, weight: FontWeight.w700, color: AppColors.grey800),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (int optIdx = 0; optIdx < blank.options.length; optIdx++)
              _buildBlankOption(index, optIdx, blank.options[optIdx], chosen, blank.correctIndex),
          ],
        ),
        if (isAnswered && blank.explanationVi.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '${isRight ? 'Chính xác' : 'Đáp án: ${blank.options[blank.correctIndex]}'} · ${blank.explanationVi}',
            style: designText(
              12,
              color: isRight ? AppColors.primary800 : AppColors.warning300,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBlankOption(int blankIdx, int optIdx, String label, int? chosen, int correctIdx) {
    Color bg = AppColors.grey0;
    Color border = AppColors.grey200;
    Color fg = AppColors.grey900;
    if (chosen != null) {
      if (optIdx == correctIdx) {
        bg = AppColors.primary25;
        border = AppColors.primary500;
        fg = AppColors.primary900;
      } else if (optIdx == chosen) {
        bg = AppColors.warning0;
        border = AppColors.warning300;
        fg = AppColors.warning300;
      }
    }
    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: chosen != null ? null : () => widget.onSelectBlank(blankIdx, optIdx),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(label, style: designText(13, weight: FontWeight.w600, color: fg)),
        ),
      ),
    );
  }
}

class TutorTranslationCardView extends StatelessWidget {
  const TutorTranslationCardView({
    super.key,
    required this.card,
    this.onAskNextPrompt,
  });

  final TutorTranslationCard card;
  final ValueChanged<String>? onAskNextPrompt;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tutorTranslationCard'),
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
          _drillPill(
            card.isEvaluated ? 'Kết quả luyện dịch' : 'Thử thách dịch câu',
            AppColors.primary25,
            AppColors.primary700,
          ),
          AppSpacing.gapSm,
          Text('Câu gốc:', style: designText(12, weight: FontWeight.w600, color: AppColors.grey600)),
          const SizedBox(height: 2),
          Text(card.sourceText, style: designText(14.5, weight: FontWeight.w700, color: AppColors.grey900)),
          if (!card.isEvaluated && card.hintsEn.isNotEmpty) ...[
            AppSpacing.gapSm,
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final hint in card.hintsEn)
                  _drillPill(hint, AppColors.grey25, AppColors.grey800, AppColors.grey200),
              ],
            ),
          ],
          if (card.isEvaluated) ...[
            if (card.learnerText.trim().isNotEmpty) ...[
              AppSpacing.gapSm,
              Text('Câu của bạn: "${card.learnerText}"', style: designText(13, color: AppColors.grey700)),
            ],
            if (card.naturalEn.trim().isNotEmpty) ...[
              AppSpacing.gapSm,
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.cardSm,
                  border: Border.all(color: AppColors.primary200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cách nói tự nhiên:',
                      style: designText(11.5, weight: FontWeight.w700, color: AppColors.primary800),
                    ),
                    const SizedBox(height: 3),
                    ContextualLookupText.plain(
                      card.naturalEn,
                      style: designText(14, weight: FontWeight.w700, color: AppColors.primary900),
                    ),
                    if (card.upgradeEn.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      ContextualLookupText.plain(
                        'Nâng cấp: ${card.upgradeEn}',
                        style: designText(13, color: AppColors.grey800),
                      ),
                    ],
                  ],
                ),
              ),
              AiTutorOfflineKeywordStrip(
                englishText: '${card.naturalEn} ${card.upgradeEn}'.trim(),
              ),
            ],
            for (final fix in card.fixesVi) ...[
              const SizedBox(height: 5),
              Text('• $fix', style: designText(13, color: AppColors.grey800)),
            ],
            if (card.nextSourceText.trim().isNotEmpty) ...[
              AppSpacing.gapSm,
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.cardSm,
                  border: Border.all(color: AppColors.grey200),
                ),
                child: Text(
                  'Dịch tiếp câu sau vào ô chat:\n"${card.nextSourceText}"',
                  style: designText(13, weight: FontWeight.w600, color: AppColors.grey900, height: 1.4),
                ),
              ),
            ] else if (onAskNextPrompt != null) ...[
              AppSpacing.gapMd,
              CustomAppButton(
                text: 'Câu dịch tiếp theo',
                isSecondary: true,
                borderRadius: AppRadius.pill,
                fontSize: 13.5,
                onPressed: () =>
                    onAskNextPrompt!('Cho mình thêm 1 câu tiếng Việt mới để dịch tiếp.'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

Widget _drillPill(String text, Color bg, Color fg, [Color? border]) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pill,
        border: border == null ? null : Border.all(color: border),
      ),
      child: Text(text, style: designText(12, weight: FontWeight.w600, color: fg)),
    );
