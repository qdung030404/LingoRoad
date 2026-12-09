import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';

/// One destination order and geometry for every preview navigation bar.
class PreviewNavigationBar extends StatelessWidget {
  const PreviewNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  static const horizontalInset = 24.0;
  static const height = 56.0;
  static const minimumBottomInset = 24.0;
  static const bottomPadding = 8.0;

  static double bottomInsetOf(BuildContext context) =>
      math.max(minimumBottomInset, MediaQuery.paddingOf(context).bottom);

  static double feedbackInsetOf(BuildContext context) =>
      bottomInsetOf(context) + height + bottomPadding;
  static const _labelKeys = [
    'learning.preview.navHome',
    'learning.preview.navLearn',
    'learning.preview.navMyWords',
    'learning.preview.navPractice',
    'learning.preview.navProgress',
  ];
  static List<String> get labels => [
    for (final key in _labelKeys) AppLocalizations.current.tr(key),
  ];
  static const icons = ['home', 'book', 'words', 'practice', 'progress'];

  @override
  Widget build(BuildContext context) {
    final localizedLabels = [
      for (final key in _labelKeys) context.tr(key),
    ];
    return Padding(
    padding: AppSpacing.symmetric(horizontal: horizontalInset),
    child: Container(
      key: const Key('previewNavigationBar'),
      width: double.infinity,
      height: height,
      padding: AppSpacing.horizontalSm,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.orbSmRadius,
        boxShadow: AppShadows.single(
          color: AppColors.scrimLight,
          blurRadius: 6,
          offset: const Offset(0, 4),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < localizedLabels.length; i++)
            SizedBox(
              width: 48,
              child: Semantics(
                key: Key('previewDestination$i'),
                selected: selectedIndex == i,
                button: true,
                label: localizedLabels[i],
                excludeSemantics: true,
                onTap: () => onSelected(i),
                child: Tooltip(
                  message: localizedLabels[i],
                  child: InkWell(
                    key: Key('previewTab$i'),
                    onTap: () => onSelected(i),
                    borderRadius: AppRadius.buttonRadius,
                    child: SizedBox(
                      height: 48,
                      child: Center(
                        child: AnimatedOpacity(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          opacity: selectedIndex == i ? 1 : .5,
                          child: FigmaAsset(
                            'nav/${icons[i]}',
                            size: 32,
                            colorFilter: ColorFilter.mode(
                              selectedIndex == i
                                  ? AppColors.primary500
                                  : AppColors.grey900,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
  }
}
