import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppShadows {
  AppShadows._();

  /// Level 1: Card thường
  static List<BoxShadow> get level1 => [
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.04),
      offset: const Offset(0, 2),
      blurRadius: 8,
    ),
  ];

  /// Level 2: Nút trôi (Floating bar) / Bottom sheet
  static List<BoxShadow> get level2 => [
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.08),
      offset: const Offset(0, 6),
      blurRadius: 16,
    ),
  ];

  /// Level 3: Hộp thoại (Dialog) / Popover
  static List<BoxShadow> get level3 => [
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.14),
      offset: const Offset(0, 10),
      blurRadius: 24,
    ),
  ];

  /// Vòng sáng nút ghi âm đang hoạt động (Speaking Recorder)
  static List<BoxShadow> get recordingRing => const [
    BoxShadow(color: AppColors.primary100, spreadRadius: 8),
  ];

  // Semantic elevation & card presets matching existing Figma pixels
  static List<BoxShadow> get cardSoft => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.04),
      offset: const Offset(0, 2),
      blurRadius: 10,
    ),
  ];

  static List<BoxShadow> get cardMedium => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.05),
      offset: const Offset(0, 4),
      blurRadius: 14,
    ),
  ];

  static List<BoxShadow> get cardElevated => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.06),
      offset: const Offset(0, 6),
      blurRadius: 18,
    ),
  ];

  static List<BoxShadow> get heroCard => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.06),
      offset: const Offset(0, 4),
      blurRadius: 16,
    ),
  ];

  static List<BoxShadow> get heroPill => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.06),
      offset: const Offset(0, 3),
      blurRadius: 12,
    ),
  ];

  static List<BoxShadow> get floatingBubble => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.16),
      offset: const Offset(0, 8),
      blurRadius: 18,
    ),
  ];

  static List<BoxShadow> get bottomBar => <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900.withValues(alpha: 0.06),
      offset: const Offset(0, -4),
      blurRadius: 18,
    ),
  ];

  static List<BoxShadow> get emeraldSoft => <BoxShadow>[
    BoxShadow(
      color: AppColors.primary900.withValues(alpha: 0.06),
      offset: const Offset(0, 4),
      blurRadius: 16,
    ),
  ];

  static List<BoxShadow> get emeraldFeatured => <BoxShadow>[
    BoxShadow(
      color: AppColors.primary900.withValues(alpha: 0.14),
      offset: const Offset(0, 6),
      blurRadius: 16,
    ),
  ];

  static const List<BoxShadow> chartCard = <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900Alpha04,
      offset: Offset(0, 3),
      blurRadius: 8,
    ),
  ];

  static const List<BoxShadow> chipActive = <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900Alpha09,
      offset: Offset(0, 1),
      blurRadius: 5,
    ),
  ];

  static const List<BoxShadow> filterBar = <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900Alpha06,
      offset: Offset(0, 3),
      blurRadius: 12,
    ),
  ];

  static const List<BoxShadow> stickyFooter = <BoxShadow>[
    BoxShadow(
      color: AppColors.grey900Alpha06,
      offset: Offset(0, -4),
      blurRadius: 20,
    ),
  ];

  static const List<BoxShadow> modalSoft = <BoxShadow>[
    BoxShadow(
      color: AppColors.blackAlpha15,
      offset: Offset(0, 4),
      blurRadius: 10,
    ),
  ];

  static BoxShadow box({
    required Color color,
    Offset offset = Offset.zero,
    double blurRadius = 0.0,
    double spreadRadius = 0.0,
  }) => BoxShadow(
    color: color,
    offset: offset,
    blurRadius: blurRadius,
    spreadRadius: spreadRadius,
  );

  static List<BoxShadow> single({
    required Color color,
    Offset offset = Offset.zero,
    double blurRadius = 0.0,
    double spreadRadius = 0.0,
  }) => <BoxShadow>[
    BoxShadow(
      color: color,
      offset: offset,
      blurRadius: blurRadius,
      spreadRadius: spreadRadius,
    ),
  ];
}
