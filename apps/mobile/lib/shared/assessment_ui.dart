import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_shadows.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../features/profile/profile_constants.dart';
import 'figma_widgets.dart' show designHeading, designText;

/// Semantic 3-tier progress color aligned with ProgressPalette:
/// `< 50%` editorial amber, `50–79%` deep petrol, `>= 80%` forest emerald.
Color assessmentTierColor(double ratio) {
  if (ratio < 0.5) return AppColors.warning300;
  if (ratio < 0.8) return AppColors.petrol;
  return AppColors.primary700;
}

/// Visual tone presets matching LingoRoad's Progress screen (`ProgressPalette`).
enum AssessmentSkillTone { emerald, petrol, amber, error, neutral }

({Color iconBg, Color accent, Color badgeBg, Color badgeBorder})
assessmentToneColors(AssessmentSkillTone tone) => switch (tone) {
  AssessmentSkillTone.emerald => (
    iconBg: AppColors.mint95,
    accent: AppColors.primary700,
    badgeBg: AppColors.mint95,
    badgeBorder: AppColors.mint220,
  ),
  AssessmentSkillTone.petrol => (
    iconBg: AppColors.petrolIconBg,
    accent: AppColors.petrolInk,
    badgeBg: AppColors.petrolBg,
    badgeBorder: AppColors.petrolBorder,
  ),
  AssessmentSkillTone.amber => (
    iconBg: AppColors.amber80,
    accent: AppColors.amber850,
    badgeBg: AppColors.warning0,
    badgeBorder: AppColors.amber120,
  ),
  AssessmentSkillTone.error => (
    iconBg: AppColors.error0,
    accent: AppColors.error200,
    badgeBg: AppColors.error0,
    badgeBorder: AppColors.error25,
  ),
  AssessmentSkillTone.neutral => (
    iconBg: AppColors.grey50,
    accent: AppColors.grey600,
    badgeBg: AppColors.grey50,
    badgeBorder: AppColors.grey200,
  ),
};

/// Emerald botanical scroll-linked backdrop shared by Level-Up and Placement
/// overview / hub / result screens so they match Home and Profile seamlessly.
class AssessmentHeroBackdrop extends StatelessWidget {
  const AssessmentHeroBackdrop({
    super.key,
    required this.scroll,
    this.height = 460,
    this.tone = AssessmentHeroTone.emerald,
  });

  final ScrollController scroll;
  final double height;
  final AssessmentHeroTone tone;

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors = switch (tone) {
      AssessmentHeroTone.emerald => const <Color>[
        AppColors.emeraldDeep700,
        AppColors.emeraldDeep500,
        AppColors.emeraldDeep300,
        AppColors.emeraldSoft520,
        AppColors.emeraldMint340,
        AppColors.mint195,
        AppColors.mint100,
        AppColors.grey25,
      ],
      AssessmentHeroTone.warmSlate => const <Color>[
        Color(0xFF4A2525),
        Color(0xFF6B3230),
        Color(0xFF8C4540),
        Color(0xFFB3655A),
        Color(0xFFD99A8E),
        Color(0xFFEDD0CA),
        Color(0xFFF5E6E4),
        AppColors.grey25,
      ],
    };

    final Color glowColor = switch (tone) {
      AssessmentHeroTone.emerald => AppColors.heroGlowMint21,
      AssessmentHeroTone.warmSlate => const Color(0x33FFD1C4),
    };

    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: height,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: scroll,
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: gradientColors,
                        stops: const <double>[
                          0.0,
                          0.26,
                          0.50,
                          0.66,
                          0.78,
                          0.88,
                          0.95,
                          1.0,
                        ],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.76, -0.78),
                        radius: 0.78,
                        colors: <Color>[glowColor, AppColors.transparent],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            builder: (BuildContext context, Widget? child) {
              final double offset = scroll.hasClients
                  ? math.max(0.0, scroll.offset)
                  : 0.0;
              return Transform.translate(
                offset: Offset(0, -offset),
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
}

enum AssessmentHeroTone { emerald, warmSlate }

/// Translucent frosted circular icon button used on Emerald/Hero headers.
class AssessmentGlassIconButton extends StatelessWidget {
  const AssessmentGlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 40,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.white18,
        shape: CircleBorder(
          side: AppBorders.side(AppColors.white28),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: AppColors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Top navigation bar used over an [AssessmentHeroBackdrop] that gently turns
/// into a crisp solid white header when the user scrolls down.
class AssessmentHeroTopBar extends StatelessWidget {
  const AssessmentHeroTopBar({
    super.key,
    required this.title,
    this.scrolled = false,
    this.onBack,
    this.trailing,
  });

  final String title;
  final bool scrolled;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: scrolled ? 1.0 : 0.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double t, _) {
        final Color fg = Color.lerp(AppColors.white, AppColors.grey900, t)!;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight.withValues(alpha: t),
            border: Border(
              bottom: AppBorders.side(AppColors.grey100.withValues(alpha: t)),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 56,
              child: Padding(
                padding: AppSpacing.horizontal12,
                child: NavigationToolbar(
                  centerMiddle: true,
                  middleSpacing: 8,
                  leading: onBack == null
                      ? null
                      : Tooltip(
                          message: context.tr(L10nKeys.commonActionsBack),
                          child: Material(
                            color: Color.lerp(
                              AppColors.white18,
                              AppColors.grey50,
                              t,
                            ),
                            shape: CircleBorder(
                              side: AppBorders.side(
                                Color.lerp(
                                  AppColors.white30,
                                  AppColors.grey100,
                                  t,
                                )!,
                              ),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onBack,
                              child: SizedBox(
                                width: 38,
                                height: 38,
                                child: Icon(
                                  Icons.chevron_left_rounded,
                                  color: fg,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                  middle: Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designHeading(
                        18,
                        color: fg,
                        height: 1.2,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  trailing: trailing,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Focused, distraction-free top bar for active exam, speaking, writing,
/// placement question, and review screens.
class AssessmentExamTopBar extends StatelessWidget {
  const AssessmentExamTopBar({
    super.key,
    required this.title,
    this.skill,
    this.onBack,
    this.backTooltip,
    this.trailing,
  });

  final String title;
  final String? skill;
  final VoidCallback? onBack;
  final String? backTooltip;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final bool hasSkill = skill != null;
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.grey0,
        border: Border(bottom: AppBorders.subtleSide),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 58,
          child: Padding(
            padding: AppSpacing.horizontal12,
            child: NavigationToolbar(
              centerMiddle: true,
              middleSpacing: 8,
              leading: onBack == null
                  ? null
                  : Tooltip(
                      message:
                          backTooltip ?? context.tr(L10nKeys.commonActionsBack),
                      child: Material(
                        color: AppColors.grey25,
                        shape: const CircleBorder(
                          side: AppBorders.subtleSide,
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onBack,
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.grey900,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
              middle: Semantics(
                header: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (hasSkill) ...<Widget>[
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.iconBg,
                          borderRadius: AppRadius.tagRadius,
                        ),
                        child: Icon(
                          learningKindIcon(skill!),
                          size: 15,
                          color: palette.accent,
                        ),
                      ),
                      AppSpacing.gapW8,
                    ],
                    Flexible(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designHeading(
                          17.5,
                          color: AppColors.grey900,
                          height: 1.2,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              trailing: trailing,
            ),
          ),
        ),
      ),
    );
  }
}

/// Standard crisp elevated surface card matching LingoRoad's Home & Progress UI.
class AssessmentSurfaceCard extends StatelessWidget {
  const AssessmentSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor = AppColors.grey0,
    this.borderColor = AppColors.grey100,
    this.borderWidth = 1.0,
    this.borderRadius = AppRadius.cardRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Container(
      width: double.infinity,
      padding: padding ?? AppSpacing.all(narrow ? 14 : 16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius,
        border: AppBorders.solid(borderColor, width: borderWidth),
        boxShadow: AppShadows.single(
          color: AppColors.emeraldShadow05,
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ),
      child: child,
    );
  }
}

/// 40x40 (or custom) skill icon container aligned with ProgressPalette
/// (Forest Emerald by default, or semantic Petrol/Amber/Error/Neutral tone).
class AssessmentSkillIconBadge extends StatelessWidget {
  const AssessmentSkillIconBadge({
    super.key,
    required this.skill,
    this.size = 40,
    this.iconSize = 20,
    this.muted = false,
    this.tone = AssessmentSkillTone.emerald,
  });

  final String skill;
  final double size;
  final double iconSize;
  final bool muted;
  final AssessmentSkillTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = assessmentToneColors(
      muted ? AssessmentSkillTone.neutral : tone,
    );
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.iconBg,
        borderRadius: AppRadius.cardSm,
      ),
      child: Icon(
        learningKindIcon(skill),
        size: iconSize,
        color: colors.accent,
      ),
    );
  }
}

/// Clean stadium pill badge with optional leading icon.
class AssessmentPillBadge extends StatelessWidget {
  const AssessmentPillBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
    this.icon,
    this.fontSize = 12,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pill,
        border: borderColor == null ? null : AppBorders.solid(borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: fontSize + 2, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: designText(
                fontSize,
                weight: FontWeight.w700,
                color: foreground,
                height: 1.15,
              ).copyWith(
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Frosted glass badge displayed over emerald/warm hero backgrounds.
class AssessmentHeroGlassChip extends StatelessWidget {
  const AssessmentHeroGlassChip({
    super.key,
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white18,
        borderRadius: AppRadius.pill,
        border: AppBorders.solid(AppColors.white28),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: AppColors.white),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: designText(
                12.5,
                weight: FontWeight.w700,
                color: AppColors.white,
                height: 1.15,
              ).copyWith(
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single-shot animated circular score/progress ring (safe with pumpAndSettle).
class AssessmentScoreRing extends StatelessWidget {
  const AssessmentScoreRing({
    super.key,
    required this.progress,
    required this.centerPrimary,
    this.centerSecondary,
    this.size = 104,
    this.strokeWidth = 10,
    required this.progressColor,
    this.trackColor = AppColors.grey100,
    this.primaryColor = AppColors.grey900,
    this.secondaryColor = AppColors.grey600,
  });

  final double progress;
  final String centerPrimary;
  final String? centerSecondary;
  final double size;
  final double strokeWidth;
  final Color progressColor;
  final Color trackColor;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  Widget build(BuildContext context) {
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final double clamped = progress.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduce ? clamped : 0.0, end: clamped),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _ScoreRingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              progressColor: progressColor,
              trackColor: trackColor,
            ),
            child: child,
          ),
        );
      },
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(strokeWidth + 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  centerPrimary,
                  maxLines: 1,
                  style: designHeading(
                    size >= 100 ? 26 : 22,
                    color: primaryColor,
                    height: 1.05,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                if (centerSecondary != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    centerSecondary!,
                    maxLines: 1,
                    style: designText(
                      11.5,
                      weight: FontWeight.w600,
                      color: secondaryColor,
                      height: 1.1,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.progressColor,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color progressColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final Paint trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final Paint arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = progressColor;

    final double sweep = math.max(0.03, progress.clamp(0.0, 1.0)) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.trackColor != trackColor;
}

/// Modern A/B/C/D answer option tile matching LingoRoad's practice screens.
class AssessmentOptionCard extends StatelessWidget {
  const AssessmentOptionCard({
    super.key,
    required this.index,
    required this.label,
    required this.selected,
    this.onTap,
    this.accentColor = AppColors.primary700,
  });

  final int index;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final String letter = String.fromCharCode(65 + (index % 26));
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: context.tr(
        L10nKeys.commonSharedAnswerSemantic,
        args: <String, Object?>{'letter': letter, 'text': label},
      ),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary25 : AppColors.grey0,
          borderRadius: AppRadius.cardRadius,
          border: AppBorders.solid(
            selected ? AppColors.primary600 : AppColors.grey100,
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: selected
              ? AppShadows.single(
                  color: AppColors.primary700.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                )
              : AppShadows.single(
                  color: AppColors.emeraldShadow05,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.cardRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.cardRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Padding(
                padding: AppSpacing.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: <Widget>[
                    AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? accentColor : AppColors.grey25,
                        border: AppBorders.solid(
                          selected ? accentColor : AppColors.grey200,
                        ),
                      ),
                      child: Text(
                        letter,
                        style: designText(
                          14,
                          weight: FontWeight.w700,
                          color: selected ? AppColors.white : AppColors.grey800,
                          height: 1.0,
                        ),
                      ),
                    ),
                    AppSpacing.gapW12,
                    Expanded(
                      child: Text(
                        label,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 15.5,
                          height: 1.4,
                          color: selected
                              ? AppColors.primary900
                              : AppColors.grey900,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (selected) ...<Widget>[
                      AppSpacing.gapW8,
                      Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: accentColor,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean section heading row matching Home ("Từ của tôi", "Lộ trình hôm nay").
class AssessmentSectionHeader extends StatelessWidget {
  const AssessmentSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.iconBg = AppColors.mint95,
    this.iconFg = AppColors.primary700,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;
  final Color iconBg;
  final Color iconFg;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Row(
      children: <Widget>[
        Container(
          width: narrow ? 34 : 38,
          height: narrow ? 34 : 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: AppRadius.cardSm,
          ),
          child: Icon(icon, size: narrow ? 18 : 20, color: iconFg),
        ),
        AppSpacing.gapW10,
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designHeading(
              narrow ? 16 : 17.5,
              color: AppColors.grey900,
              height: 1.25,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (trailing != null) ...<Widget>[
          AppSpacing.gapW8,
          trailing!,
        ],
      ],
    );
  }
}

/// Sleek horizontal progress bar with optional threshold marker (e.g., 0.8 or 0.7).
class AssessmentThresholdBar extends StatelessWidget {
  const AssessmentThresholdBar({
    super.key,
    required this.value,
    required this.fillColor,
    this.trackColor = AppColors.grey100,
    this.height = 7,
    this.thresholdMarker,
    this.markerColor,
  });

  final double value;
  final Color fillColor;
  final Color trackColor;
  final double height;
  final double? thresholdMarker;
  final Color? markerColor;

  @override
  Widget build(BuildContext context) {
    final double clamped = value.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxW = constraints.maxWidth;
        final double? markerLeft = thresholdMarker == null
            ? null
            : (maxW * thresholdMarker!.clamp(0.0, 1.0)).clamp(
                0.0,
                math.max(0.0, maxW - 2),
              );
        return SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: AppRadius.pill,
                  child: LinearProgressIndicator(
                    value: clamped,
                    minHeight: height,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(fillColor),
                  ),
                ),
              ),
              if (markerLeft != null)
                Positioned(
                  left: markerLeft,
                  top: -1.5,
                  bottom: -1.5,
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      color: markerColor ??
                          AppColors.primary700.withValues(alpha: 0.5),
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
