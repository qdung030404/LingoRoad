import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppBorders {
  AppBorders._();

  // Const Border presets
  static const Border subtle = Border.fromBorderSide(
    BorderSide(color: AppColors.grey100),
  );
  static const Border outline = Border.fromBorderSide(
    BorderSide(color: AppColors.grey200),
  );
  static const Border primarySoft = Border.fromBorderSide(
    BorderSide(color: AppColors.primary100),
  );
  static const Border primaryLight = Border.fromBorderSide(
    BorderSide(color: AppColors.primary200),
  );
  static const Border warningSoft = Border.fromBorderSide(
    BorderSide(color: AppColors.warning25),
  );
  static const Border errorSoft = Border.fromBorderSide(
    BorderSide(color: AppColors.error25),
  );

  // Const BorderSide presets
  static const BorderSide none = BorderSide.none;
  static const BorderSide subtleSide = BorderSide(color: AppColors.grey100);
  static const BorderSide outlineSide = BorderSide(color: AppColors.grey200);
  static const BorderSide primarySide = BorderSide(color: AppColors.primary500);
  static const BorderSide primaryLightSide = BorderSide(
    color: AppColors.primary200,
  );
  static const BorderSide errorSide = BorderSide(color: AppColors.error200);

  static Border hairline([bool isDark = false]) {
    return Border.all(
      color: isDark ? AppColors.borderDark : AppColors.borderLight,
      width: 1.0,
    );
  }

  static BorderSide hairlineSide([bool isDark = false]) {
    return BorderSide(
      color: isDark ? AppColors.borderDark : AppColors.borderLight,
      width: 1.0,
    );
  }

  static Border solid(Color color, {double width = 1.0}) {
    return Border.all(color: color, width: width);
  }

  static BorderSide side(Color color, {double width = 1.0}) {
    return BorderSide(color: color, width: width);
  }
}
