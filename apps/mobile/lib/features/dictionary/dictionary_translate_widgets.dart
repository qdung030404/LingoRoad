import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../shared/figma_widgets.dart';
import 'dictionary_theme.dart';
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
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('offlineDictionaryTranslationCard'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: DictionaryPalette.petrolBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: DictionaryPalette.petrolBorder),
              boxShadow: AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DictionaryPalette.petrol,
                        borderRadius: AppRadius.pill,
                      ),
                      child: Text(
                        result.resolvedDirection == DictionaryDirection.viToEn
                            ? 'Việt → Anh'
                            : 'Anh → Việt',
                        style: designText(
                          11.5,
                          weight: FontWeight.w700,
                          color: AppColors.grey0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Dịch ngoại tuyến',
                      style: designText(
                        11.5,
                        weight: FontWeight.w600,
                        color: DictionaryPalette.petrolInk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SelectableText(
                  result.translatedText,
                  style: designText(
                    16,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _actionChip(
                      icon: speakingText == result.englishSegment
                          ? Icons.volume_up_rounded
                          : Icons.volume_up_outlined,
                      label: 'Nghe tiếng Anh',
                      onTap: speakingText != null
                          ? null
                          : () => unawaited(onSpeak(result.englishSegment)),
                    ),
                    _actionChip(
                      icon: copied ? Icons.check_rounded : Icons.copy_rounded,
                      label: copied ? 'Đã sao chép' : 'Sao chép',
                      highlighted: copied,
                      onTap: () => unawaited(onCopy(result.translatedText)),
                    ),
                    _actionChip(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Đảo chiều',
                      onTap: onSwapDirection,
                    ),
                  ],
                ),
                if (onAskAiUpgrade != null) ...[
                  const SizedBox(height: 10),
                  Material(
                    color: AppColors.primary25,
                    shape: const StadiumBorder(
                      side: BorderSide(color: AppColors.primary300),
                    ),
                    child: InkWell(
                      key: const Key('dictionaryAskAiUpgradeButton'),
                      customBorder: const StadiumBorder(),
                      onTap: onAskAiUpgrade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 15,
                              color: AppColors.primary700,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Nhờ AI nâng cấp & giải thích',
                                style: designText(
                                  12.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.primary800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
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
            const SizedBox(height: 14),
            Text(
              'Tra nhanh từ trong câu',
              style: designText(
                13,
                weight: FontWeight.w700,
                color: AppColors.grey700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final word in lookupKeywords)
                  Material(
                    color: AppColors.grey0,
                    shape: const StadiumBorder(
                      side: BorderSide(color: DictionaryPalette.petrolBorder),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onOpenWordDetail(word),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              word,
                              style: designText(
                                13,
                                weight: FontWeight.w600,
                                color: DictionaryPalette.petrolInk,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: DictionaryPalette.petrol,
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
        side: BorderSide(
          color: highlighted
              ? AppColors.primary300
              : DictionaryPalette.petrolBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: highlighted
                    ? AppColors.primary700
                    : DictionaryPalette.petrolInk,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: designText(
                  12,
                  weight: FontWeight.w600,
                  color: highlighted
                      ? AppColors.primary700
                      : DictionaryPalette.petrolInk,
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

  static const List<({String text, String badge})> _sampleSentences = [
    (
      text: 'Could you recommend a good restaurant nearby?',
      badge: 'Anh → Việt',
    ),
    (
      text: 'Hôm nay tôi muốn luyện nghe và đọc tiếng Anh.',
      badge: 'Việt → Anh',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Thử dịch nhanh',
            style: designText(
              13,
              weight: FontWeight.w700,
              color: AppColors.grey700,
            ),
          ),
          const SizedBox(height: 8),
          for (final sample in _sampleSentences)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.grey0,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelectSample(sample.text),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.grey200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            sample.text,
                            style: designText(
                              13.5,
                              color: AppColors.grey800,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: DictionaryPalette.petrolIconBg,
                            borderRadius: AppRadius.pill,
                          ),
                          child: Text(
                            sample.badge,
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
                ),
              ),
            ),
        ],
      ),
    );
  }
}
