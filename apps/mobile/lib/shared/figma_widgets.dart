import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/theme/figma_assets.dart';
import '../core/theme/learning_assets.dart';
import '../core/theme/updated_figma_assets.dart';
import '../features/learning/reading_word_lookup_sheet.dart';
import 'app_button.dart';
import 'contextual_lookup_text.dart';
import 'learning_media_image.dart';

part 'figma_widgets_practice.dart';
part 'figma_widgets_passage_lookup.dart';
part 'figma_passage_card.dart';

TextStyle designText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.grey900,
  double height = 1.35,
}) => AppTextStyles.custom(
  size: size,
  weight: weight,
  color: color,
  height: height,
  letterSpacing: -size * .01,
);

TextStyle designHeading(
  double size, {
  Color color = AppColors.grey900,
  double height = 1.2,
}) => designText(
  size,
  weight: FontWeight.w600,
  color: color,
  height: height,
).copyWith(letterSpacing: -size * .02);

class FigmaAsset extends StatelessWidget {
  const FigmaAsset(
    this.asset, {
    super.key,
    this.size = 24,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.cacheWidth,
    this.colorFilter,
  });
  final String asset;
  final double size;
  final double? width, height;
  final BoxFit fit;
  final int? cacheWidth;
  final ColorFilter? colorFilter;

  int? _resolveCacheWidth(BuildContext context) {
    if (cacheWidth != null) return cacheWidth;
    final targetWidth = width ?? size;
    final dpr = (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0)
        .clamp(1.0, 3.0);
    if (targetWidth.isFinite && targetWidth > 0) {
      return (targetWidth * dpr).round();
    }
    final viewportWidth = MediaQuery.maybeSizeOf(context)?.width;
    if (viewportWidth != null && viewportWidth.isFinite && viewportWidth > 0) {
      return (viewportWidth * dpr).round();
    }
    return 800;
  }

  @override
  Widget build(BuildContext context) {
    final path =
        UpdatedFigmaAssets.files[asset] ??
        FigmaAssets.files[asset] ??
        LearningAssets.files[asset]!;
    if (path.endsWith('.svg')) {
      return ExcludeSemantics(
        child: SvgPicture.asset(
          path,
          width: width ?? size,
          height: height ?? size,
          fit: fit,
          colorFilter: colorFilter,
        ),
      );
    }
    Widget image = Image.asset(
      path,
      cacheWidth: _resolveCacheWidth(context),
      width: width ?? size,
      height: height ?? size,
      fit: fit,
    );
    if (colorFilter != null) {
      image = ColorFiltered(colorFilter: colorFilter!, child: image);
    }
    return ExcludeSemantics(child: image);
  }
}

/// Figma's 60px status area is adapted around the real Android system inset.
/// Native status and navigation controls remain owned by the platform.
class FigmaPage extends StatelessWidget {
  const FigmaPage({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.trailing,
    this.bottom,
    this.color = AppColors.grey25,
    this.headerHeight = 52,
    this.leadingWidth = 56,
    this.headerPadding = AppSpacing.zero,
    this.minimumTopInset = 60,
    this.titleStyle,
  });
  final Widget child;
  final String? title;
  final Widget? leading, trailing, bottom;
  final Color color;
  final double headerHeight;
  final double leadingWidth;
  final EdgeInsetsGeometry headerPadding;
  final double minimumTopInset;
  final TextStyle? titleStyle;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: AppColors.transparent,
      systemNavigationBarColor: color,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: color,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: math.max(
                0,
                minimumTopInset - MediaQuery.paddingOf(context).top,
              ),
            ),
            if (title != null)
              SizedBox(
                height: headerHeight,
                child: Padding(
                  padding: headerPadding,
                  child: Row(
                    children: [
                      SizedBox(
                        width: leadingWidth,
                        child:
                            leading ??
                            (Navigator.of(context).canPop()
                                ? IconButton(
                                    tooltip: context.tr(
                                      L10nKeys.commonActionsBack,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    icon: const FigmaAsset(
                                      'intro/imgVuesaxLinearArrowLeft',
                                    ),
                                  )
                                : null),
                      ),
                      Expanded(
                        child: Text(
                          title!,
                          textAlign: TextAlign.center,
                          style:
                              titleStyle ??
                              designText(
                                AppTextSizes.title,
                                weight: FontWeight.w600,
                              ),
                        ),
                      ),
                      SizedBox(width: 56, child: trailing),
                    ],
                  ),
                ),
              ),
            Expanded(child: child),
            if (bottom != null)
              Padding(
                padding: AppSpacing.fromLTRB(
                  AppSpacing.s12,
                  AppSpacing.md,
                  AppSpacing.s12,
                  math.max(
                    AppSpacing.xl,
                    MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                  ),
                ),
                child: bottom!,
              ),
            if (bottom == null)
              SizedBox(
                height: math.max(24, MediaQuery.paddingOf(context).bottom),
              ),
          ],
        ),
      ),
    ),
  );
}

class FigmaCard extends StatelessWidget {
  const FigmaCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.dialogPadding,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: const BoxDecoration(
      color: AppColors.grey5,
      border: AppBorders.subtle,
      borderRadius: AppRadius.cardRadius,
    ),
    child: child,
  );
}

/// Normalizes `(word, meaning)` to match backend deduplication for saved reading words.
class PracticeSectionHeader extends StatelessWidget {
  const PracticeSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });

  final String icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          shape: BoxShape.circle,
        ),
        child: FigmaAsset(icon, size: 20),
      ),
      AppSpacing.gapW12,
      Expanded(
        child: Text(title, style: designHeading(AppTextSizes.title, height: 1.2)),
      ),
      if (trailing != null) ...[AppSpacing.gapW8, trailing!],
    ],
  );
}

/// Compact pill badge displaying an item or word count inside practice cards.
class PracticeCountBadge extends StatelessWidget {
  const PracticeCountBadge(this.label, {super.key, this.accent = true});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.badgePadding,
    decoration: BoxDecoration(
      color: accent ? AppColors.primary25 : AppColors.grey25,
      borderRadius: AppRadius.pill,
      border: accent ? null : AppBorders.subtle,
    ),
    child: Text(
      label,
      style: designText(
        AppTextSizes.sm,
        weight: FontWeight.w600,
        color: accent ? AppColors.primary700 : AppColors.grey700,
      ),
    ),
  );
}

/// Reusable vocabulary card displaying an English word/phrase, optional IPA
/// phonetic pill, Vietnamese meaning, accented example quote, and optional action.
class PracticeVocabularyCard extends StatelessWidget {
  const PracticeVocabularyCard({
    super.key,
    required this.word,
    required this.meaning,
    this.phonetic = '',
    this.example = '',
    this.imageUrl,
    this.compact = false,
    this.highlighted = false,
    this.trailing,
  });

  final String word;
  final String meaning;
  final String phonetic;
  final String example;
  final String? imageUrl;
  final bool compact;
  final bool highlighted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trimmedWord = word.trim();
    final trimmedPhonetic = phonetic.trim();
    final trimmedMeaning = meaning.trim();
    final trimmedExample = example.trim();
    final trimmedImage = imageUrl?.trim() ?? '';
    return Container(
      padding: compact ? AppSpacing.tilePadding : AppSpacing.all12,
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: highlighted ? AppBorders.primaryLight : AppBorders.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (trimmedImage.isNotEmpty) ...[
                LearningMediaImage(
                  imageUrl: trimmedImage,
                  width: 48,
                  height: 48,
                  borderRadius: AppRadius.smRadius,
                  semanticLabel: trimmedWord,
                ),
                AppSpacing.gapW12,
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          trimmedWord,
                          style: designText(
                            compact ? AppTextSizes.lg : AppTextSizes.xl,
                            weight: FontWeight.w700,
                            color: AppColors.grey900,
                            height: 1.25,
                          ),
                        ),
                        if (trimmedPhonetic.isNotEmpty)
                          Container(
                            padding: AppSpacing.pillXsPadding,
                            decoration: const BoxDecoration(
                              color: AppColors.grey0,
                              borderRadius: AppRadius.pill,
                              border: AppBorders.subtle,
                            ),
                            child: Text(
                              trimmedPhonetic,
                              style: designText(
                                AppTextSizes.sm,
                                color: AppColors.grey700,
                                height: 1.2,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (trimmedMeaning.isNotEmpty) ...[
                      AppSpacing.gapH3,
                      Text(
                        trimmedMeaning,
                        style: designText(
                          AppTextSizes.base,
                          weight: FontWeight.w500,
                          color: AppColors.grey800,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[AppSpacing.gapW10, trailing!],
            ],
          ),
          if (trimmedExample.isNotEmpty) ...[
            AppSpacing.gapH8,
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 2.5,
                    decoration: const BoxDecoration(
                      color: AppColors.primary300,
                      borderRadius: AppRadius.microRadius,
                    ),
                  ),
                  AppSpacing.gapW8,
                  Expanded(
                    child: Text(
                      trimmedExample,
                      style: designText(
                        AppTextSizes.mdSm,
                        color: AppColors.grey700,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
