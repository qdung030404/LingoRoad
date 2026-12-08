import 'package:flutter/material.dart';

class AppSpacing {
  AppSpacing._();

  // Base spacing scale (keep existing constants unchanged)
  static const double s1 = 1.0;
  static const double s1_5 = 1.5;
  static const double xxs = 2.0;
  static const double s3 = 3.0;
  static const double xs = 4.0;
  static const double s5 = 5.0;
  static const double s6 = 6.0;
  static const double s7 = 7.0;
  static const double sm = 8.0;
  static const double s9 = 9.0;
  static const double s10 = 10.0;
  static const double s11 = 11.0;
  static const double s12 = 12.0;
  static const double s13 = 13.0;
  static const double s14 = 14.0;
  static const double s15 = 15.0;
  static const double md = 16.0;
  static const double s18 = 18.0;
  static const double s20 = 20.0;
  static const double s22 = 22.0;
  static const double lg = 24.0;
  static const double s28 = 28.0;
  static const double xl = 32.0;
  static const double s44 = 44.0;
  static const double xxl = 48.0;
  static const double s52 = 52.0;

  // Semantic intermediate step aliases
  static const double micro = xxs;
  static const double xsSm = s6;
  static const double sm10 = s10;
  static const double compact = s12;
  static const double medium = s14;
  static const double relaxed = s20;

  // Adaptive Spacing conforming to AGENTS.md
  static double horizontal(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width < 360) return sm;
    if (width > 600) return lg;
    return md;
  }

  static double item(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    return width < 360 ? sm : md;
  }

  static double section(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    return width < 360 ? md : lg;
  }

  // Predefined Bidirectional Gaps (keep existing unchanged)
  static const SizedBox gapXxs = SizedBox(width: xxs, height: xxs);
  static const SizedBox gapXs = SizedBox(width: xs, height: xs);
  static const SizedBox gapSmXs = SizedBox(width: s6, height: s6);
  static const SizedBox gapSm = SizedBox(width: sm, height: sm);
  static const SizedBox gapSmMd = SizedBox(width: s10, height: s10);
  static const SizedBox gapCompact = SizedBox(width: s12, height: s12);
  static const SizedBox gapMdSm = SizedBox(width: s14, height: s14);
  static const SizedBox gapMd = SizedBox(width: md, height: md);
  static const SizedBox gapLgSm = SizedBox(width: s20, height: s20);
  static const SizedBox gapLg = SizedBox(width: lg, height: lg);
  static const SizedBox gapXl = SizedBox(width: xl, height: xl);
  static const SizedBox gapXxl = SizedBox(width: xxl, height: xxl);

  // Vertical Gaps (height-only SizedBox presets)
  static const SizedBox gapH1 = SizedBox(height: s1);
  static const SizedBox gapH1_5 = SizedBox(height: s1_5);
  static const SizedBox gapH2 = SizedBox(height: xxs);
  static const SizedBox gapH3 = SizedBox(height: s3);
  static const SizedBox gapH4 = SizedBox(height: xs);
  static const SizedBox gapH5 = SizedBox(height: s5);
  static const SizedBox gapH6 = SizedBox(height: s6);
  static const SizedBox gapH7 = SizedBox(height: s7);
  static const SizedBox gapH8 = SizedBox(height: sm);
  static const SizedBox gapH9 = SizedBox(height: s9);
  static const SizedBox gapH10 = SizedBox(height: s10);
  static const SizedBox gapH11 = SizedBox(height: s11);
  static const SizedBox gapH12 = SizedBox(height: s12);
  static const SizedBox gapH14 = SizedBox(height: s14);
  static const SizedBox gapH16 = SizedBox(height: md);
  static const SizedBox gapH18 = SizedBox(height: s18);
  static const SizedBox gapH20 = SizedBox(height: s20);
  static const SizedBox gapH22 = SizedBox(height: s22);
  static const SizedBox gapH24 = SizedBox(height: lg);
  static const SizedBox gapH28 = SizedBox(height: s28);
  static const SizedBox gapH32 = SizedBox(height: xl);
  static const SizedBox gapH48 = SizedBox(height: xxl);
  static const SizedBox gapH52 = SizedBox(height: s52);

  // Horizontal Gaps (width-only SizedBox presets)
  static const SizedBox gapW2 = SizedBox(width: xxs);
  static const SizedBox gapW3 = SizedBox(width: s3);
  static const SizedBox gapW4 = SizedBox(width: xs);
  static const SizedBox gapW5 = SizedBox(width: s5);
  static const SizedBox gapW6 = SizedBox(width: s6);
  static const SizedBox gapW7 = SizedBox(width: s7);
  static const SizedBox gapW8 = SizedBox(width: sm);
  static const SizedBox gapW9 = SizedBox(width: s9);
  static const SizedBox gapW10 = SizedBox(width: s10);
  static const SizedBox gapW11 = SizedBox(width: s11);
  static const SizedBox gapW12 = SizedBox(width: s12);
  static const SizedBox gapW13 = SizedBox(width: s13);
  static const SizedBox gapW14 = SizedBox(width: s14);
  static const SizedBox gapW16 = SizedBox(width: md);
  static const SizedBox gapW20 = SizedBox(width: s20);
  static const SizedBox gapW24 = SizedBox(width: lg);
  static const SizedBox gapW44 = SizedBox(width: s44);

  // Predefined EdgeInsets (all-side presets)
  static const EdgeInsets zero = EdgeInsets.zero;
  static const EdgeInsets all2 = EdgeInsets.all(xxs);
  static const EdgeInsets all2_5 = EdgeInsets.all(2.5);
  static const EdgeInsets all3 = EdgeInsets.all(s3);
  static const EdgeInsets allXs = EdgeInsets.all(xs);
  static const EdgeInsets all6 = EdgeInsets.all(s6);
  static const EdgeInsets allSm = EdgeInsets.all(sm);
  static const EdgeInsets all10 = EdgeInsets.all(s10);
  static const EdgeInsets all11 = EdgeInsets.all(s11);
  static const EdgeInsets all12 = EdgeInsets.all(s12);
  static const EdgeInsets all13 = EdgeInsets.all(s13);
  static const EdgeInsets all14 = EdgeInsets.all(s14);
  static const EdgeInsets all15 = EdgeInsets.all(s15);
  static const EdgeInsets allMd = EdgeInsets.all(md);
  static const EdgeInsets all20 = EdgeInsets.all(s20);
  static const EdgeInsets allLg = EdgeInsets.all(lg);

  // Semantic EdgeInsets presets
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
  static const EdgeInsets cardCompactPadding = EdgeInsets.all(s12);
  static const EdgeInsets dialogPadding = EdgeInsets.all(lg);
  static const EdgeInsets pillXsPadding = EdgeInsets.symmetric(
    horizontal: s7,
    vertical: xxs,
  );
  static const EdgeInsets pillSmPadding = EdgeInsets.symmetric(
    horizontal: sm,
    vertical: s3,
  );
  static const EdgeInsets chipSmPadding = EdgeInsets.symmetric(
    horizontal: sm,
    vertical: xs,
  );
  static const EdgeInsets chipMdPadding = EdgeInsets.symmetric(
    horizontal: s9,
    vertical: xs,
  );
  static const EdgeInsets badgePadding = EdgeInsets.symmetric(
    horizontal: s10,
    vertical: xs,
  );
  static const EdgeInsets pillPadding = EdgeInsets.symmetric(
    horizontal: s10,
    vertical: s6,
  );
  static const EdgeInsets pillMdPadding = EdgeInsets.symmetric(
    horizontal: s11,
    vertical: s5,
  );
  static const EdgeInsets pillLgPadding = EdgeInsets.symmetric(
    horizontal: s11,
    vertical: s6,
  );
  static const EdgeInsets chipCompactPadding = EdgeInsets.symmetric(
    horizontal: s10,
    vertical: sm,
  );
  static const EdgeInsets tileSmPadding = EdgeInsets.symmetric(
    horizontal: s12,
    vertical: sm,
  );
  static const EdgeInsets tilePadding = EdgeInsets.symmetric(
    horizontal: s12,
    vertical: s10,
  );
  static const EdgeInsets tileTallPadding = EdgeInsets.symmetric(
    horizontal: s12,
    vertical: s11,
  );
  static const EdgeInsets tileMdPadding = EdgeInsets.symmetric(
    horizontal: s13,
    vertical: s12,
  );
  static const EdgeInsets tileCompactPadding = EdgeInsets.symmetric(
    horizontal: s14,
    vertical: s10,
  );
  static const EdgeInsets cardCompactSymPadding = EdgeInsets.symmetric(
    horizontal: s14,
    vertical: s12,
  );
  static const EdgeInsets listTileSmPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: s10,
  );
  static const EdgeInsets inputPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: s14,
  );
  static const EdgeInsets sheetPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: lg,
  );
  static const EdgeInsets horizontalSm = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets horizontal10 = EdgeInsets.symmetric(horizontal: s10);
  static const EdgeInsets horizontal12 = EdgeInsets.symmetric(horizontal: s12);
  static const EdgeInsets horizontal14 = EdgeInsets.symmetric(horizontal: s14);
  static const EdgeInsets horizontal18 = EdgeInsets.symmetric(horizontal: s18);
  static const EdgeInsets horizontal20 = EdgeInsets.symmetric(horizontal: s20);
  static const EdgeInsets vertical12 = EdgeInsets.symmetric(vertical: s12);
  static const EdgeInsets vertical16 = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets vertical48 = EdgeInsets.symmetric(vertical: xxl);
  static const EdgeInsets bottom4 = EdgeInsets.only(bottom: xs);
  static const EdgeInsets bottom6 = EdgeInsets.only(bottom: s6);
  static const EdgeInsets bottom8 = EdgeInsets.only(bottom: sm);
  static const EdgeInsets bottom10 = EdgeInsets.only(bottom: s10);
  static const EdgeInsets bottom12 = EdgeInsets.only(bottom: s12);
  static const EdgeInsets bottom16 = EdgeInsets.only(bottom: md);
  static const EdgeInsets top1 = EdgeInsets.only(top: s1);
  static const EdgeInsets top2 = EdgeInsets.only(top: xxs);
  static const EdgeInsets top4 = EdgeInsets.only(top: xs);
  static const EdgeInsets top6 = EdgeInsets.only(top: s6);
  static const EdgeInsets top8 = EdgeInsets.only(top: sm);
  static const EdgeInsets top10 = EdgeInsets.only(top: s10);
  static const EdgeInsets top12 = EdgeInsets.only(top: s12);
  static const EdgeInsets top16 = EdgeInsets.only(top: md);
  static const EdgeInsets left8 = EdgeInsets.only(left: sm);

  // Dynamic helpers for responsive/computed spacing & padding
  static SizedBox gapH(double height) => SizedBox(height: height);

  static SizedBox gapW(double width) => SizedBox(width: width);

  static SizedBox gap({double? width, double? height}) =>
      SizedBox(width: width, height: height);

  static EdgeInsets screenHorizontal(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: horizontal(context));

  static EdgeInsets all(double value) => EdgeInsets.all(value);

  static EdgeInsets symmetric({
    double horizontal = 0.0,
    double vertical = 0.0,
  }) => EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);

  static EdgeInsets only({
    double left = 0.0,
    double top = 0.0,
    double right = 0.0,
    double bottom = 0.0,
  }) => EdgeInsets.only(left: left, top: top, right: right, bottom: bottom);

  static EdgeInsets fromLTRB(
    double left,
    double top,
    double right,
    double bottom,
  ) => EdgeInsets.fromLTRB(left, top, right, bottom);
}
