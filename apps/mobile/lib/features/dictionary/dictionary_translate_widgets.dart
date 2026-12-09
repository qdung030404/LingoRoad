import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';

class DictionaryTranslateResultSection extends StatelessWidget {
  const DictionaryTranslateResultSection({
    super.key,
    required this.result,
    required this.lookupKeywords,
    required this.speakingText,
    required this.copied,
    required this.onSpeak,
    required this.onCopy,
    required this.onSwapDirection,
    required this.onOpenWordDetail,
    this.onAskAiUpgrade,
  });

  final SentenceTranslationResult result;
  final List<String> lookupKeywords;
  final String? speakingText;
  final bool copied;
  final Future<void> Function(String text) onSpeak;
  final Future<void> Function(String text) onCopy;
  final VoidCallback onSwapDirection;
  final ValueChanged<String> onOpenWordDetail;
  final VoidCallback? onAskAiUpgrade;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.only(top: AppSpacing.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('offlineDictionaryTranslationCard'),
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.petrolBg,
              borderRadius: AppRadius.cardLgRadius,
              border: AppBorders.solid(AppColors.petrolBorder),
              boxShadow: AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: AppSpacing.chipMdPadding,
                      decoration: const BoxDecoration(
                        color: AppColors.petrol,
                        borderRadius: AppRadius.pill,
                      ),
                      child: Text(
                        result.resolvedDirection == DictionaryDirection.viToEn
                            ? context.tr('dictionary.direction.viToEn')
                            : context.tr('dictionary.direction.enToVi'),
                        style: designText(
                          AppTextSizes.xsLg,
                          weight: FontWeight.w700,
                          color: AppColors.grey0,
                        ),
                      ),
                    ),
                    AppSpacing.gapW8,
                    Text(
                      context.tr('dictionary.translate.offlineBadge'),
                      style: designText(
                        AppTextSizes.xsLg,
                        weight: FontWeight.w600,
                        color: AppColors.petrolInk,
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH12,
                SelectableText(
                  result.translatedText,
                  style: designText(
                    AppTextSizes.xl,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.5,
                  ),
                ),
                AppSpacing.gapH12,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _actionChip(
                      icon: speakingText == result.englishSegment
                          ? Icons.volume_up_rounded
                          : Icons.volume_up_outlined,
                      label: context.tr('dictionary.translate.listenEnglish'),
                      onTap: speakingText != null
                          ? null
                          : () => unawaited(onSpeak(result.englishSegment)),
                    ),
                    _actionChip(
                      icon: copied ? Icons.check_rounded : Icons.copy_rounded,
                      label: copied
                          ? context.tr('dictionary.translate.copied')
                          : context.tr('dictionary.translate.copy'),
                      highlighted: copied,
                      onTap: () => unawaited(onCopy(result.translatedText)),
                    ),
                    _actionChip(
                      icon: Icons.swap_horiz_rounded,
                      label: context.tr('dictionary.translate.swapDirection'),
                      onTap: onSwapDirection,
                    ),
                  ],
                ),
                if (onAskAiUpgrade != null) ...[
                  AppSpacing.gapH10,
                  Material(
                    color: AppColors.primary25,
                    shape: StadiumBorder(
                      side: AppBorders.side(AppColors.primary300),
                    ),
                    child: InkWell(
                      key: const Key('dictionaryAskAiUpgradeButton'),
                      customBorder: const StadiumBorder(),
                      onTap: onAskAiUpgrade,
                      child: Padding(
                        padding: AppSpacing.symmetric(
                          horizontal: AppSpacing.s13,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 15,
                              color: AppColors.primary700,
                            ),
                            AppSpacing.gapW6,
                            Flexible(
                              child: Text(
                                context.tr(
                                  'dictionary.translate.askAiUpgrade',
                                ),
                                style: designText(
                                  AppTextSizes.smPlus,
                                  weight: FontWeight.w700,
                                  color: AppColors.primary800,
                                ),
                              ),
                            ),
                            AppSpacing.gapW4,
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: AppColors.primary700,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (lookupKeywords.isNotEmpty) ...[
            AppSpacing.gapH14,
            Text(
              context.tr('dictionary.translate.keywordsTitle'),
              style: designText(
                AppTextSizes.mdSm,
                weight: FontWeight.w700,
                color: AppColors.grey700,
              ),
            ),
            AppSpacing.gapH8,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final word in lookupKeywords)
                  Material(
                    color: AppColors.grey0,
                    shape: StadiumBorder(
                      side: AppBorders.side(AppColors.petrolBorder),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onOpenWordDetail(word),
                      child: Padding(
                        padding: AppSpacing.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: AppSpacing.s7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              word,
                              style: designText(
                                AppTextSizes.mdSm,
                                weight: FontWeight.w600,
                                color: AppColors.petrolInk,
                              ),
                            ),
                            AppSpacing.gapW4,
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: AppColors.petrol,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool highlighted = false,
  }) {
    return Material(
      color: highlighted ? AppColors.primary25 : AppColors.grey0,
      shape: StadiumBorder(
        side: AppBorders.side(
          highlighted ? AppColors.primary300 : AppColors.petrolBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.s11,
            vertical: AppSpacing.s6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: highlighted
                    ? AppColors.primary700
                    : AppColors.petrolInk,
              ),
              AppSpacing.gapW5,
              Text(
                label,
                style: designText(
                  AppTextSizes.sm,
                  weight: FontWeight.w600,
                  color: highlighted
                      ? AppColors.primary700
                      : AppColors.petrolInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DictionaryTranslateSamplesSection extends StatelessWidget {
  const DictionaryTranslateSamplesSection({
    super.key,
    required this.onSelectSample,
  });

  final ValueChanged<String> onSelectSample;

  static const List<({String text, bool isViToEn})> _sampleSentences = [
    (
      text: 'Could you recommend a good restaurant nearby?',
      isViToEn: false,
    ),
    (
      text: 'Hôm nay tôi muốn luyện nghe và đọc tiếng Anh.',
      isViToEn: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.only(top: AppSpacing.s18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('dictionary.translate.samplesTitle'),
            style: designText(
              AppTextSizes.mdSm,
              weight: FontWeight.w700,
              color: AppColors.grey700,
            ),
          ),
          AppSpacing.gapH8,
          for (final sample in _sampleSentences)
            Padding(
              padding: AppSpacing.bottom8,
              child: Material(
                color: AppColors.grey0,
                borderRadius: AppRadius.mdRadius,
                child: InkWell(
                  borderRadius: AppRadius.mdRadius,
                  onTap: () => onSelectSample(sample.text),
                  child: Container(
                    padding: AppSpacing.cardCompactSymPadding,
                    decoration: const BoxDecoration(
                      borderRadius: AppRadius.mdRadius,
                      border: AppBorders.outline,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            sample.text,
                            style: designText(
                              AppTextSizes.md,
                              color: AppColors.grey800,
                              height: 1.35,
                            ),
                          ),
                        ),
                        AppSpacing.gapW8,
                        Container(
                          padding: AppSpacing.pillSmPadding,
                          decoration: const BoxDecoration(
                            color: AppColors.petrolIconBg,
                            borderRadius: AppRadius.pill,
                          ),
                          child: Text(
                            sample.isViToEn
                                ? context.tr('dictionary.direction.viToEn')
                                : context.tr('dictionary.direction.enToVi'),
                            style: designText(
                              AppTextSizes.xs,
                              weight: FontWeight.w700,
                              color: AppColors.petrolInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
