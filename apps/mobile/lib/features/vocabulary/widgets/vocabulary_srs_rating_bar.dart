import 'package:flutter/material.dart';
import 'package:mobile/core/l10n/app_localizations.dart';
import 'package:mobile/core/theme/app_borders.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_radius.dart';
import 'package:mobile/core/theme/app_spacing.dart';
import 'package:mobile/core/theme/app_typography.dart';
import 'package:mobile/shared/figma_widgets.dart';

class VocabularySrsRatingBar extends StatelessWidget {
  const VocabularySrsRatingBar({
    super.key,
    required this.enabled,
    required this.onRateEasy,
    required this.onRateMedium,
    required this.onRateHard,
    this.selectedRating,
  });

  final bool enabled;
  final VoidCallback onRateEasy;
  final VoidCallback onRateMedium;
  final VoidCallback onRateHard;
  final String? selectedRating;

  Widget _button({
    required String label,
    required String ratingKey,
    required Color activeColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    final selected = selectedRating == ratingKey;
    return Expanded(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.45,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: OutlinedButton(
            key: Key('vocabularyRate$ratingKey'),
            onPressed: enabled ? onTap : null,
            style: OutlinedButton.styleFrom(
              padding: AppSpacing.allXs,
              backgroundColor: selected ? activeColor : bgColor,
              foregroundColor: selected ? AppColors.grey0 : activeColor,
              disabledForegroundColor: activeColor,
              side: AppBorders.side(
                activeColor,
                width: selected ? 2 : 1,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.buttonRadius,
              ),
            ),
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.visible,
              style: designText(
                AppTextSizes.lg,
                weight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? AppColors.grey0 : activeColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _button(
          label: context.tr('vocabulary.review.ratingEasy'),
          ratingKey: 'EASY',
          activeColor: AppColors.success200,
          bgColor: AppColors.success0,
          onTap: onRateEasy,
        ),
        AppSpacing.gapW8,
        _button(
          label: context.tr('vocabulary.review.ratingMedium'),
          ratingKey: 'MEDIUM',
          activeColor: AppColors.warning300,
          bgColor: AppColors.warning0,
          onTap: onRateMedium,
        ),
        AppSpacing.gapW8,
        _button(
          label: context.tr('vocabulary.review.ratingHard'),
          ratingKey: 'HARD',
          activeColor: AppColors.error200,
          bgColor: AppColors.error0,
          onTap: onRateHard,
        ),
      ],
    );
  }
}
