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
              _drillPill(
                context.tr('ai_tutor.cloze.badge'),
                AppColors.primary25,
                AppColors.primary700,
              ),
              AppSpacing.gapW6,
              _drillPill(
                context.tr(
                  'ai_tutor.deck.cefrBadge',
                  args: {'cefr': card.cefr},
                ),
                AppColors.grey25,
                AppColors.grey800,
                AppColors.grey200,
              ),
            ],
          ),
          AppSpacing.gapSm,
          Text(card.title, style: designHeading(16, color: AppColors.grey900)),
          AppSpacing.gapSm,
          Container(
            width: double.infinity,
            padding: AppSpacing.all12,
            decoration: const BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: AppBorders.subtle,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContextualLookupText.plain(
                  card.storyEn,
                  style: designText(14, color: AppColors.grey900, height: 1.5),
                ),
                if (card.storyVi.trim().isNotEmpty) ...[
                  AppSpacing.gapH6,
                  InkWell(
                    onTap: () => setState(() => _showVi = !_showVi),
                    child: Text(
                      _showVi
                          ? context.tr('ai_tutor.cloze.hideTranslation')
                          : context.tr('ai_tutor.cloze.showTranslation'),
                      style: designText(12.5, weight: FontWeight.w600, color: AppColors.primary700),
                    ),
                  ),
                  if (_showVi) ...[
                    AppSpacing.gapH6,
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
          context.tr(
            'ai_tutor.cloze.blankLabel',
            args: {'index': index + 1},
          ),
          style: designText(12.5, weight: FontWeight.w700, color: AppColors.grey800),
        ),
        AppSpacing.gapH6,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (int optIdx = 0; optIdx < blank.options.length; optIdx++)
              _buildBlankOption(index, optIdx, blank.options[optIdx], chosen, blank.correctIndex),
          ],
        ),
        if (isAnswered && blank.explanationVi.trim().isNotEmpty) ...[
          AppSpacing.gapH4,
          Text(
            '${isRight ? context.tr('ai_tutor.cloze.correct') : context.tr('ai_tutor.cloze.answerPrefix', args: {'answer': blank.options[blank.correctIndex]})} · ${blank.explanationVi}',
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
      shape: StadiumBorder(side: AppBorders.side(border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: chosen != null ? null : () => widget.onSelectBlank(blankIdx, optIdx),
        child: Padding(
          padding: AppSpacing.pillLgPadding,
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
          _drillPill(
            card.isEvaluated
                ? context.tr('ai_tutor.translation.evaluatedBadge')
                : context.tr('ai_tutor.translation.challengeBadge'),
            AppColors.primary25,
            AppColors.primary700,
          ),
          AppSpacing.gapSm,
          Text(
            context.tr('ai_tutor.translation.sourceLabel'),
            style: designText(12, weight: FontWeight.w600, color: AppColors.grey600),
          ),
          AppSpacing.gapH2,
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
              Text(
                context.tr(
                  'ai_tutor.translation.learnerLabel',
                  args: {'text': card.learnerText},
                ),
                style: designText(13, color: AppColors.grey700),
              ),
            ],
            if (card.naturalEn.trim().isNotEmpty) ...[
              AppSpacing.gapSm,
              Container(
                width: double.infinity,
                padding: AppSpacing.all11,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.cardSm,
                  border: AppBorders.primaryLight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('ai_tutor.translation.naturalLabel'),
                      style: designText(11.5, weight: FontWeight.w700, color: AppColors.primary800),
                    ),
                    AppSpacing.gapH3,
                    ContextualLookupText.plain(
                      card.naturalEn,
                      style: designText(14, weight: FontWeight.w700, color: AppColors.primary900),
                    ),
                    if (card.upgradeEn.trim().isNotEmpty) ...[
                      AppSpacing.gapH6,
                      ContextualLookupText.plain(
                        context.tr(
                          'ai_tutor.translation.upgradeLabel',
                          args: {'text': card.upgradeEn},
                        ),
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
              AppSpacing.gapH5,
              Text('• $fix', style: designText(13, color: AppColors.grey800)),
            ],
            if (card.nextSourceText.trim().isNotEmpty) ...[
              AppSpacing.gapSm,
              Container(
                width: double.infinity,
                padding: AppSpacing.all10,
                decoration: const BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.cardSm,
                  border: AppBorders.outline,
                ),
                child: Text(
                  context.tr(
                    'ai_tutor.translation.nextPromptBox',
                    args: {'text': card.nextSourceText},
                  ),
                  style: designText(13, weight: FontWeight.w600, color: AppColors.grey900, height: 1.4),
                ),
              ),
            ] else if (onAskNextPrompt != null) ...[
              AppSpacing.gapMd,
              CustomAppButton(
                text: context.tr('ai_tutor.translation.nextButton'),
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
      padding: AppSpacing.pillSmPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pill,
        border: border == null ? null : AppBorders.solid(border),
      ),
      child: Text(text, style: designText(12, weight: FontWeight.w600, color: fg)),
    );
