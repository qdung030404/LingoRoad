import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'figma_widgets.dart';

/// Components / Dropdown / Radio Button from LingoRoad2.
class FigmaDropdown extends StatelessWidget {
  const FigmaDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    this.validator,
    this.fillColor = AppColors.grey50,
    this.border,
  });
  final String label;
  final Map<String, String> items;
  final String? value;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final Color fillColor;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: value,
    validator: validator,
    enabled: onChanged != null,
    builder: (field) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: designText(
            AppTextSizes.base,
            weight: FontWeight.w500,
            height: 1.5,
          ),
        ),
        AppSpacing.gapH6,
        Builder(
          builder: (anchorContext) => Material(
            color: fillColor,
            borderRadius: AppRadius.buttonRadius,
            child: InkWell(
              borderRadius: AppRadius.buttonRadius,
              onTap: onChanged == null
                  ? null
                  : () async {
                      FocusManager.instance.primaryFocus?.unfocus();
                      final box =
                          anchorContext.findRenderObject()! as RenderBox;
                      final overlay =
                          Navigator.of(
                                context,
                              ).overlay!.context.findRenderObject()!
                              as RenderBox;
                      final rect =
                          box.localToGlobal(Offset.zero, ancestor: overlay) &
                          box.size;
                      final media = MediaQuery.of(context);
                      final menuHeight =
                          16 +
                          items.length *
                              math.max(40.0, media.textScaler.scale(24));
                      final spaceBelow =
                          overlay.size.height -
                          media.padding.bottom -
                          rect.bottom -
                          16;
                      final openAbove =
                          spaceBelow < menuHeight &&
                          rect.top - media.padding.top > menuHeight + 16;
                      final chosen = await showMenu<String>(
                        context: context,
                        position: RelativeRect.fromRect(
                          Rect.fromLTWH(
                            rect.left,
                            openAbove
                                ? rect.top - menuHeight - 8
                                : rect.bottom + 8,
                            rect.width,
                            0,
                          ),
                          Offset.zero & overlay.size,
                        ),
                        constraints: BoxConstraints.tightFor(width: rect.width),
                        color: AppColors.grey0,
                        surfaceTintColor: AppColors.transparent,
                        elevation: 8,
                        shadowColor: AppColors.darkScrim15,
                        menuPadding: AppSpacing.allSm,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.cardSm,
                          side: AppBorders.outlineSide,
                        ),
                        items: [
                          for (final entry in items.entries)
                            PopupMenuItem<String>(
                              value: entry.key,
                              height: 40,
                              padding: AppSpacing.horizontal12,
                              child: Semantics(
                                selected: entry.key == field.value,
                                child: Row(
                                  children: [
                                    entry.key == field.value
                                        ? SvgPicture.asset(
                                            'assets/figma/dropdown_radio_active.svg',
                                            width: 20,
                                            height: 20,
                                          )
                                        : Container(
                                            width: 20,
                                            height: 20,
                                            decoration: const BoxDecoration(
                                              color: AppColors.white,
                                              shape: BoxShape.circle,
                                              border: AppBorders.subtle,
                                            ),
                                          ),
                                    AppSpacing.gapW12,
                                    Expanded(
                                      child: Text(
                                        entry.value,
                                        style: designText(
                                          AppTextSizes.xl,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                      if (!field.mounted || chosen == null) return;
                      field.didChange(chosen);
                      onChanged?.call(chosen);
                    },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: AppSpacing.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.s12,
                  AppSpacing.md,
                  AppSpacing.s12,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.buttonRadius,
                  border: field.hasError
                      ? AppBorders.solid(AppColors.error100)
                      : border,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[field.value] ??
                            context.tr(L10nKeys.commonActionsSelectItem),
                        style: designText(
                          AppTextSizes.xl,
                          color: onChanged == null
                              ? AppColors.grey300
                              : field.value == null
                              ? AppColors.grey500
                              : AppColors.grey900,
                        ),
                      ),
                    ),
                    AppSpacing.gapW8,
                    SvgPicture.asset(
                      'assets/figma/dropdown_chevron.svg',
                      width: 16,
                      height: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (field.hasError)
          Padding(
            padding: AppSpacing.top6,
            child: Text(
              field.errorText!,
              style: designText(AppTextSizes.base, color: AppColors.error100),
            ),
          ),
      ],
    ),
  );
}
