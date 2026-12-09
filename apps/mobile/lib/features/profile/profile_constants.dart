import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/l10n_keys.dart';
import '../../core/theme/app_colors.dart';

/// Màu theo vai trò trong Hồ sơ, lấy từ bảng màu chung của LingoRoad.
class ProfilePalette {
  ProfilePalette._();

  static const Color background = AppColors.backgroundLight;
  static const Color paper = AppColors.surfaceLight;
  static const Color ink = AppColors.textPrimaryLight;
  static const Color muted = AppColors.textSecondaryLight;
  static const Color accent = AppColors.primaryDark;
  static const Color routeGreen = AppColors.primaryDark;
  static const Color line = AppColors.grey100;

  // Emerald Hero đồng bộ LearningGradientBackdrop (Home & Tiến độ)
  static const Color heroGradientStart = AppColors.heroGradientStart;
  static const Color heroGradientMid = AppColors.heroGradientMid;
  static const Color heroGradientEnd = AppColors.heroGradientEnd;
  static const Color heroGlow = AppColors.heroGlow47;
  static const Color heroTextPrimary = AppColors.grey0;
  static const Color heroTextMuted = AppColors.heroTextMuted;
  static const Color heroGlassBg = AppColors.heroGlassBg;
  static const Color heroGlassBorder = AppColors.heroGlassBorder;
  static const Color heroWarningDot = AppColors.warning50;

  static const Color heroBorder = AppColors.grey100;
  static final Color heroShadow = AppColors.grey900.withValues(alpha: 0.06);
  static final Color cardShadow = AppColors.grey900.withValues(alpha: 0.04);
  static const Color cefrChipBg = AppColors.grey50;
  static const Color cefrChipFg = AppColors.grey800;
  static const Color cefrGapBg = AppColors.primary25;
  static const Color cefrGapBorder = AppColors.primary100;

  static const Color goalsBorder = AppColors.grey200;
  static const Color bentoSurface = AppColors.grey25;
  static const Color tagSurface = AppColors.grey50;
  static const Color tagText = AppColors.grey800;

  static const Color providerText = AppColors.grey800;
  static const Color avatarBg = AppColors.primary50;
  static const Color hoverTint = AppColors.primary25;
  static const Color danger = AppColors.error200;
  static const Color dangerBg = AppColors.error0;
  static const Color dangerBorder = AppColors.error25;
  static const Color toggleOn = AppColors.primary;
  static const Color toggleOff = AppColors.grey300;

  // CEFR Road Chart 3 chặng
  static const Color cefrChartStart = AppColors.mint85;
  static const Color cefrChartMid = AppColors.mint20;
  static const Color cefrChartEnd = AppColors.grey5;
  static const Color cefrChartBorder = AppColors.primary50;
  static const Color routeGuide = AppColors.grey200;
  static const Color routeGuideActive = AppColors.primary200;
  static const Color routeUnderlay = AppColors.primary100;
  static const Color routeLine = AppColors.primary;
  static const Color routeJourneyStart = AppColors.primaryDark;
  static const Color routeJourneyEnd = AppColors.primary;
  static const Color routePassed = AppColors.primary200;
  static const Color routeFuture = AppColors.grey300;
  static const Color routeAreaTop = AppColors.primary500Alpha22;
  static const Color routeAreaBottom = AppColors.primary500Alpha01;
  static const Color dotStroke = AppColors.grey500;
  static const Color dotFill = AppColors.grey0;
  static const Color dotHalo = AppColors.white70Glass;
  static const Color inputDotFill = AppColors.primaryDark;
  static const Color inputDotBorder = AppColors.grey0;
  static const Color inputDotHalo = AppColors.heroHalo55;
  static const Color goalDotStroke = AppColors.primaryDark;
  static const Color goalDotCore = AppColors.primary;
  static const Color goalDotHalo = AppColors.primary50;
  static const Color activeCefrLabel = AppColors.primaryDark;
  static const Color inactiveCefrLabel = AppColors.grey700;
  static const Color roleText = AppColors.primaryDark;

  // Skill cards & Theo kỹ năng (Figma 2581:6611)
  static const Color skillIconBg = AppColors.grey50;
  static const Color skillIconFg = AppColors.grey800;
  static const Color skillAdaptiveBg = AppColors.primary50;
  static const Color skillAdaptiveFg = AppColors.primaryDark;
  static const Color skillAdaptiveSurface = AppColors.mint50;
  static const Color skillAdaptiveCardBorder = AppColors.mint230;
  static const Color skillRowAdaptiveColor = AppColors.primary600;
  static const Color skillRowAdaptiveBg = AppColors.primary25;
  static const Color skillRowInactiveIconColor = AppColors.grey600;
  static const Color skillRowInactiveIconBg = AppColors.grey50;
  static const Color skillSegmentFuture = AppColors.slate160;
  static const Color retakeButtonBorder = AppColors.grey200;
  static const Color logoutBorder = AppColors.grey100;
  static const Color badgeBg = AppColors.grey5;
  static const Color badgeBorder = AppColors.grey200;
  static const Color badgeAdaptiveBg = AppColors.primary25;
  static const Color badgeAdaptiveBorder = AppColors.primary200;
  static const Color badgeAdaptiveFg = AppColors.primaryDark;

  // Warning / permission banner
  static const Color permissionBg = AppColors.warning0;
  static const Color permissionBorder = AppColors.warning25;
  static const Color permissionIconBg = AppColors.grey0;
  static const Color permissionIconBorder = AppColors.warning25;
  static const Color permissionIconFg = AppColors.warning300;

  static const Color unassessedCta = AppColors.grey900;
  static const Color inputBorder = AppColors.borderLight;
}

const List<String> allCefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

Map<String, String> localizedLearningPurposes([AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  return <String, String>{
    'EXAM': resolved.tr(L10nKeys.enumsLearningPurposeExam),
    'WORK': resolved.tr(L10nKeys.enumsLearningPurposeWork),
    'DAILY_COMMUNICATION': resolved.tr(
      L10nKeys.enumsLearningPurposeDailyCommunication,
    ),
    'STUDY': resolved.tr(L10nKeys.enumsLearningPurposeStudy),
  };
}

Map<String, String> get learningPurposes => localizedLearningPurposes();

Map<String, String> localizedCefrLevelNames([AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  return <String, String>{
    'A1': resolved.tr(L10nKeys.enumsCefrA1),
    'A2': resolved.tr(L10nKeys.enumsCefrA2),
    'B1': resolved.tr(L10nKeys.enumsCefrB1),
    'B2': resolved.tr(L10nKeys.enumsCefrB2),
    'C1': resolved.tr(L10nKeys.enumsCefrC1),
    'C2': resolved.tr(L10nKeys.enumsCefrC2),
  };
}

Map<String, String> get cefrLevelNames => localizedCefrLevelNames();

const List<String> selectableTargetCefrLevels = [
  'A1',
  'A2',
  'B1',
  'B2',
  'C1',
  'C2',
];

class SkillPillarPalette {
  const SkillPillarPalette({
    required this.accent,
    required this.stripe,
    required this.iconBg,
    required this.badgeBg,
    required this.badgeBorder,
    required this.cardTint,
  });

  final Color accent;
  final Color stripe;
  final Color iconBg;
  final Color badgeBg;
  final Color badgeBorder;
  final Color cardTint;
}

SkillPillarPalette skillPillarPalette(String kind) => switch (kind) {
  // Đọc hiểu — Emerald / Forest
  'READING' => const SkillPillarPalette(
    accent: AppColors.emeraldRich,
    stripe: AppColors.emeraldFern,
    iconBg: AppColors.mint110,
    badgeBg: AppColors.mint70,
    badgeBorder: AppColors.mint225,
    cardTint: AppColors.mint30,
  ),
  // Nghe hiểu — Ocean Blue
  'LISTENING' => const SkillPillarPalette(
    accent: AppColors.blue600,
    stripe: AppColors.blue500,
    iconBg: AppColors.blue100,
    badgeBg: AppColors.blue50,
    badgeBorder: AppColors.blue300,
    cardTint: AppColors.blue25,
  ),
  // Ngữ pháp — Royal Violet / Indigo
  'GRAMMAR' => const SkillPillarPalette(
    accent: AppColors.violet600,
    stripe: AppColors.violet400,
    iconBg: AppColors.violet125,
    badgeBg: AppColors.violet75,
    badgeBorder: AppColors.violet250,
    cardTint: AppColors.violet25,
  ),
  // Từ vựng — Warm Amber
  'VOCABULARY' => const SkillPillarPalette(
    accent: AppColors.amber750,
    stripe: AppColors.amber500,
    iconBg: AppColors.amber60,
    badgeBg: AppColors.amber30,
    badgeBorder: AppColors.amber110,
    cardTint: AppColors.amber10,
  ),
  // Luyện nói — Deep Teal
  'SPEAKING' => const SkillPillarPalette(
    accent: AppColors.teal700,
    stripe: AppColors.teal500,
    iconBg: AppColors.teal100,
    badgeBg: AppColors.teal50,
    badgeBorder: AppColors.teal200,
    cardTint: AppColors.teal25,
  ),
  // Luyện viết — Berry Rose
  'WRITING' => const SkillPillarPalette(
    accent: AppColors.rose700,
    stripe: AppColors.rose500,
    iconBg: AppColors.rose100,
    badgeBg: AppColors.rose50,
    badgeBorder: AppColors.rose200,
    cardTint: AppColors.rose25,
  ),
  _ => const SkillPillarPalette(
    accent: AppColors.primaryDark,
    stripe: AppColors.primary,
    iconBg: AppColors.primary50,
    badgeBg: AppColors.primary25,
    badgeBorder: AppColors.primary100,
    cardTint: AppColors.mint30,
  ),
};

const List<String> allPreferredLearningKinds = [
  'GRAMMAR',
  'VOCABULARY',
  'READING',
  'LISTENING',
  'SPEAKING',
  'WRITING',
];

String learningKindLabelVi(String kind, [AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  return switch (kind) {
    'GRAMMAR' => resolved.tr(L10nKeys.enumsLearningKindGrammar),
    'VOCABULARY' => resolved.tr(L10nKeys.enumsLearningKindVocabulary),
    'READING' => resolved.tr(L10nKeys.enumsLearningKindReading),
    'LISTENING' => resolved.tr(L10nKeys.enumsLearningKindListening),
    'SPEAKING' => resolved.tr(L10nKeys.enumsLearningKindSpeaking),
    'WRITING' => resolved.tr(L10nKeys.enumsLearningKindWriting),
    _ => kind,
  };
}

IconData learningKindIcon(String kind) => switch (kind) {
  'READING' => Icons.menu_book_rounded,
  'LISTENING' => Icons.headphones_rounded,
  'GRAMMAR' => Icons.description_outlined,
  'VOCABULARY' => Icons.bookmark_border_rounded,
  'SPEAKING' => Icons.mic_rounded,
  'WRITING' => Icons.edit_note_rounded,
  _ => Icons.school_outlined,
};

String learningPurposeLabelVi(String? purpose, [AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  if (purpose == null) return resolved.tr(L10nKeys.commonStatusUnselected);
  return localizedLearningPurposes(resolved)[purpose] ?? purpose;
}

String cefrLabelWithDescriptor(String cefr, [AppLocalizations? l10n]) =>
    localizedCefrLevelNames(l10n)[cefr] ?? cefr;

String formatKindsSummary(Iterable<String> kinds, [AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  final list = kinds.toList();
  if (list.isEmpty) return resolved.tr(L10nKeys.commonStatusUnselected);
  return [
    for (var i = 0; i < list.length; i++)
      '${i + 1}. ${learningKindLabelVi(list[i], resolved)}',
  ].join(' → ');
}
