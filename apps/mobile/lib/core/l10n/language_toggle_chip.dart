import 'package:flutter/material.dart';

import '../theme/app_borders.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_localizations.dart';
import 'l10n_keys.dart';
import 'locale_controller.dart';

class LanguageToggleChip extends StatelessWidget {
  const LanguageToggleChip({
    super.key,
    required this.controller,
  });

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final bool isEn = controller.isEnglish;
        return Semantics(
          button: true,
          label: context.tr(L10nKeys.commonLanguageTitle),
          child: Material(
            color: AppColors.white,
            borderRadius: AppRadius.pill,
            child: InkWell(
              key: const Key('welcomeLanguageToggle'),
              borderRadius: AppRadius.pill,
              onTap: controller.toggleLocale,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.pill,
                  border: AppBorders.solid(AppColors.grey200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _ChipSegment(
                      label: context.tr(L10nKeys.commonLanguageViShort),
                      active: !isEn,
                    ),
                    AppSpacing.gapW4,
                    Text(
                      '/',
                      style: AppTextStyles.custom(
                        size: AppTextSizes.sm,
                        color: AppColors.grey400,
                      ),
                    ),
                    AppSpacing.gapW4,
                    _ChipSegment(
                      label: context.tr(L10nKeys.commonLanguageEnShort),
                      active: isEn,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ChipSegment extends StatelessWidget {
  const _ChipSegment({
    required this.label,
    required this.active,
  });

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: AppTextStyles.custom(
      size: AppTextSizes.sm,
      weight: active ? FontWeight.w700 : FontWeight.w500,
      color: active ? AppColors.primary700 : AppColors.grey500,
    ),
  );
}
