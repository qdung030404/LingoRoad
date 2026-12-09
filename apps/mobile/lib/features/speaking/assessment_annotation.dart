import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';

class AssessmentAnnotation extends StatelessWidget {
  const AssessmentAnnotation({
    super.key,
    this.reading = false,
    this.compact = false,
    this.showMonotone = true,
  });
  final bool reading;
  final bool compact;
  final bool showMonotone;
  @override
  Widget build(BuildContext context) {
    final entries = [
      (
        'Aa',
        context.tr('speaking.annotation.needsPractice'),
        AppColors.amber700,
        AppColors.amber40,
        null,
      ),
      if (reading) ...[
        (
          'Aa',
          context.tr('speaking.annotation.omission'),
          AppColors.grey800,
          AppColors.grey50,
          TextDecoration.underline,
        ),
        (
          'Aa',
          context.tr('speaking.annotation.insertion'),
          AppColors.error240,
          AppColors.error20,
          TextDecoration.lineThrough,
        ),
      ],
      (
        compact ? '|' : '│',
        compact
            ? context.tr('speaking.annotation.unexpectedBreakCompact')
            : context.tr('speaking.annotation.unexpectedBreak'),
        AppColors.amber700,
        AppColors.amber40,
        null,
      ),
      (
        compact ? '~' : '⌁',
        context.tr('speaking.annotation.missingBreak'),
        compact ? AppColors.primary700 : AppColors.violet500,
        compact ? AppColors.primary25 : AppColors.violet175,
        null,
      ),
      if (showMonotone)
        (
          compact ? '≈' : '~',
          context.tr('speaking.annotation.monotone'),
          AppColors.violet500,
          AppColors.violet175,
          null,
        ),
    ];
    if (compact) {
      final chips = [
        for (final entry in entries)
          Container(
            padding: AppSpacing.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.s6,
            ),
            decoration: const BoxDecoration(
              border: AppBorders.outline,
              borderRadius: AppRadius.tagRadius,
            ),
            child: Row(
              children: [
                Container(
                  padding: AppSpacing.symmetric(horizontal: AppSpacing.xs),
                  color: entry.$4,
                  child: Text(
                    entry.$1,
                    style: designText(
                      12,
                      color: entry.$3,
                    ).copyWith(decoration: entry.$5),
                  ),
                ),
                AppSpacing.gapW6,
                Expanded(
                  child: Text(
                    entry.$2,
                    style: designText(12, weight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
      ];
      return Column(
        spacing: 6,
        children: [
          for (var index = 0; index < chips.length; index += 2)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Expanded(child: chips[index]),
                  Expanded(
                    child: index + 1 < chips.length
                        ? chips[index + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return Column(
      key: const Key('speakingAnnotation'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr('speaking.annotation.title'), style: designHeading(18)),
        AppSpacing.gapH4,
        Text(
          context.tr('speaking.annotation.subtitle'),
          style: designText(12, color: AppColors.grey800),
        ),
        AppSpacing.gapH12,
        LayoutBuilder(
          builder: (context, bounds) {
            final columns =
                bounds.maxWidth >= 360 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 18
                ? 2
                : 1;
            return Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final entry in entries)
                  SizedBox(
                    width: (bounds.maxWidth - (columns - 1) * 12) / columns,
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: entry.$4,
                            borderRadius: AppRadius.xsRadius,
                          ),
                          child: Text(
                            entry.$1,
                            style: designText(
                              14,
                              weight: FontWeight.w600,
                              color: entry.$3,
                            ).copyWith(decoration: entry.$5),
                          ),
                        ),
                        AppSpacing.gapW8,
                        Expanded(
                          child: Text(
                            entry.$2,
                            style: designText(
                              12,
                              color: AppColors.grey800,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
