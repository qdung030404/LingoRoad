import 'package:flutter/material.dart';

import '../theme/app_borders.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_localizations.dart';
import 'l10n_keys.dart';
import 'locale_controller.dart';

Future<void> showLanguagePickerSheet(
  BuildContext context, {
  required LocaleController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceLight,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.bottomSheetRadius,
    ),
    builder: (BuildContext sheetContext) => _LanguagePickerSheet(
      controller: controller,
    ),
  );
}

class _LanguagePickerSheet extends StatelessWidget {
  const _LanguagePickerSheet({required this.controller});

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    final String activeCode = controller.languageCode;
    return SafeArea(
      top: false,
      child: Padding(
        padding: AppSpacing.fromLTRB(
          AppSpacing.horizontal(context),
          AppSpacing.md,
          AppSpacing.horizontal(context),
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: AppSpacing.xl,
                height: AppSpacing.xs,
                decoration: const BoxDecoration(
                  color: AppColors.grey200,
                  borderRadius: AppRadius.pill,
                ),
              ),
            ),
            AppSpacing.gapH16,
            Text(
              context.tr(L10nKeys.commonLanguageChooseTitle),
              style: AppTextStyles.heading2,
            ),
            AppSpacing.gapH6,
            Text(
              context.tr(L10nKeys.commonLanguageChooseSubtitle),
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondaryLight,
              ),
            ),
            AppSpacing.gapH16,
            _LanguageOptionTile(
              key: const Key('languageOptionVi'),
              code: 'VI',
              label: context.tr(L10nKeys.commonLanguageVi),
              selected: activeCode == 'vi',
              onTap: () async {
                Navigator.of(context).pop();
                await controller.setLocale(const Locale('vi'));
              },
            ),
            AppSpacing.gapH10,
            _LanguageOptionTile(
              key: const Key('languageOptionEn'),
              code: 'EN',
              label: context.tr(L10nKeys.commonLanguageEn),
              selected: activeCode == 'en',
              onTap: () async {
                Navigator.of(context).pop();
                await controller.setLocale(const Locale('en'));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    super.key,
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.grey25,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        borderRadius: AppRadius.cardSm,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardSm,
            border: AppBorders.solid(
              selected ? AppColors.primary : AppColors.grey200,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.grey100,
                  borderRadius: AppRadius.controlSmRadius,
                ),
                child: Text(
                  code,
                  style: AppTextStyles.label.copyWith(
                    color: selected ? AppColors.white : AppColors.grey800,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMdStrong.copyWith(
                    color: selected ? AppColors.primary800 : AppColors.grey900,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
