import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import 'figma_widgets.dart' show designText;

TextStyle learningDetailTitleStyle(BuildContext context) =>
    designText(
      MediaQuery.sizeOf(context).width < 360 ? 24 : 26,
      color: Colors.white,
      weight: FontWeight.w800,
      height: 1.2,
    ).copyWith(
      shadows: const <Shadow>[
        Shadow(color: Color(0x470A1C10), blurRadius: 8, offset: Offset(0, 1)),
      ],
    );

/// Navigation shared by the grammar and vocabulary detail screens.
class LearningDetailTopBar extends StatelessWidget {
  const LearningDetailTopBar({
    super.key,
    required this.scrolled,
    required this.title,
    required this.badgeLabel,
    this.badgeColors = (AppColors.primary50, AppColors.primary800),
    this.onBack,
  });

  final bool scrolled;
  final String title;
  final String badgeLabel;
  final (Color, Color) badgeColors;
  final VoidCallback? onBack;

  static const double _titleLineHeight = 1.12;
  static const int _titleLines = 2;

  static TextStyle titleStyleOf(BuildContext context, Color color) =>
      designText(
        MediaQuery.sizeOf(context).width < 360 ? 20 : 22,
        color: color,
        weight: FontWeight.w700,
        height: _titleLineHeight,
      );

  static double toolbarHeightOf(BuildContext context) {
    final double titleSize = titleStyleOf(context, Colors.white).fontSize!;
    final double scaledSize = MediaQuery.textScalerOf(context).scale(titleSize);
    return math.max(56, scaledSize * _titleLineHeight * _titleLines + 8);
  }

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 140);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: scrolled ? 1 : 0),
      duration: duration,
      curve: Curves.easeOut,
      builder: (BuildContext context, double t, Widget? child) {
        final Color foreground = Color.lerp(
          Colors.white,
          AppColors.grey900,
          t,
        )!;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight.withValues(alpha: t),
            border: Border(
              bottom: BorderSide(color: AppColors.grey100.withValues(alpha: t)),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: toolbarHeightOf(context),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isNarrow ? 10 : 12),
                child: NavigationToolbar(
                  middleSpacing: 6,
                  leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: onBack == null
                        ? null
                        : IconButton(
                            tooltip: 'Quay lại',
                            padding: EdgeInsets.zero,
                            onPressed: onBack,
                            icon: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Color.lerp(
                                  const Color(0x29FFFFFF),
                                  AppColors.grey50,
                                  t,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Color.lerp(
                                    const Color(0x4DFFFFFF),
                                    AppColors.grey100,
                                    t,
                                  )!,
                                ),
                              ),
                              child: Icon(
                                Icons.chevron_left_rounded,
                                color: foreground,
                                size: 24,
                              ),
                            ),
                          ),
                  ),
                  middle: Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: _titleLines,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyleOf(context, foreground),
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Color.lerp(
                        const Color(0x38FFFFFF),
                        badgeColors.$1,
                        t,
                      ),
                      borderRadius: AppRadius.tagRadius,
                      border: Border.all(
                        color: Color.lerp(
                          const Color(0x57FFFFFF),
                          badgeColors.$2.withValues(alpha: 0.25),
                          t,
                        )!,
                      ),
                    ),
                    child: Text(
                      badgeLabel,
                      style: designText(
                        13,
                        weight: FontWeight.w700,
                        color: Color.lerp(Colors.white, badgeColors.$2, t)!,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
