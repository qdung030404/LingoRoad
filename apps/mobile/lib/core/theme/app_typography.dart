import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextSizes {
  AppTextSizes._();

  static const double xxs = 10.0;
  static const double xsPlus = 10.5;
  static const double xs = 11.0;
  static const double xsLg = 11.5;
  static const double sm = 12.0;
  static const double smPlus = 12.5;
  static const double mdSm = 13.0;
  static const double md = 13.5;
  static const double base = 14.0;
  static const double lg = 15.0;
  static const double xl = 16.0;
  static const double title = 18.0;
  static const double headline = 20.0;
  static const double display = 24.0;
  static const double hero = 28.0;
}

class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'Be Vietnam Pro';
  static const String ipaFontFamily = 'Inter';
  static const List<String> fontFallback = ['Inter'];

  // Light Styles
  static const TextStyle heading1 = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimaryLight,
    height: 1.3,
  );

  static const TextStyle heading2 = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryLight,
    height: 1.35,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.xl,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryLight,
    height: 1.35,
  );

  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.mdSm,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryLight,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimaryLight,
    height: 1.5,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryLight,
    height: 1.5,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.lg,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimaryLight,
    height: 1.45,
  );

  static const TextStyle bodyMdStrong = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.lg,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryLight,
    height: 1.45,
  );

  static const TextStyle muted = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.base,
    fontWeight: FontWeight.w400,
    color: AppColors.grey500,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondaryLight,
    height: 1.4,
  );

  static const TextStyle captionStrong = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.sm,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondaryLight,
    height: 1.4,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.xs,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondaryLight,
    height: 1.2,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  // Dark Styles
  static const TextStyle heading1Dark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimaryDark,
    height: 1.3,
  );

  static const TextStyle heading2Dark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryDark,
    height: 1.35,
  );

  static const TextStyle subtitleDark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.xl,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryDark,
    height: 1.35,
  );

  static const TextStyle labelDark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.mdSm,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryDark,
    height: 1.3,
  );

  static const TextStyle bodyDark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimaryDark,
    height: 1.5,
  );

  static const TextStyle bodyStrongDark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimaryDark,
    height: 1.5,
  );

  static const TextStyle captionDark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondaryDark,
    height: 1.4,
  );

  static const TextStyle captionStrongDark = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: AppTextSizes.sm,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondaryDark,
    height: 1.4,
  );

  // Dynamic context-aware helpers
  static TextStyle heading1Of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? heading1Dark : heading1;

  static TextStyle heading2Of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? heading2Dark : heading2;

  static TextStyle subtitleOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? subtitleDark : subtitle;

  static TextStyle labelOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? labelDark : label;

  static TextStyle bodyOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? bodyDark : body;

  static TextStyle bodyStrongOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? bodyStrongDark
      : bodyStrong;

  static TextStyle captionOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? captionDark : caption;

  static TextStyle captionStrongOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? captionStrongDark
      : captionStrong;

  /// IPA phonetic transcription style using [ipaFontFamily].
  static TextStyle ipa({
    double fontSize = AppTextSizes.sm,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.grey600,
    double? height,
    List<String>? fallback = fontFallback,
  }) => TextStyle(
    fontFamily: ipaFontFamily,
    fontFamilyFallback: fallback,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
  );

  /// Parameterized helper to avoid raw [TextStyle] calls in widgets.
  static TextStyle custom({
    double? size,
    FontWeight? weight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    Color? decorationColor,
    double? decorationThickness,
    Color? backgroundColor,
    List<FontFeature>? fontFeatures,
    String? fontFamilyName = fontFamily,
    List<String>? fallback = fontFallback,
  }) => TextStyle(
    fontFamily: fontFamilyName,
    fontFamilyFallback: fallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: decorationColor,
    decorationThickness: decorationThickness,
    backgroundColor: backgroundColor,
    fontFeatures: fontFeatures,
  );

  /// Tabular-figures text style for scores, timers, and numeric counters.
  static TextStyle tabular({
    double size = AppTextSizes.sm,
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.grey600,
    double? height,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );
}
