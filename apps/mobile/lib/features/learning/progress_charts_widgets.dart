import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/figma_widgets.dart';
import 'progress_roadmap_card.dart' show CefrMilestoneEntry;

part 'progress_charts_primitives.dart';
part 'progress_charts_rhythm.dart';
part 'progress_charts_rhythm_painter.dart';
part 'progress_charts_heatmap.dart';
part 'progress_charts_skills.dart';
part 'progress_charts_skills_detail.dart';
part 'progress_charts_radar.dart';
part 'progress_charts_overall_score.dart';
part 'progress_charts_score_trend.dart';
part 'progress_charts_vocab.dart';
part 'progress_charts_curriculum.dart';
part 'progress_charts_history.dart';

/// Editorial Amber + Forest Emerald + Deep Petrol design tokens for the Progress screen.
/// Note: [emerald500] (#59B070) is reserved strictly for strokes/fills and never
/// used as text color on white surfaces.
class ProgressPalette {
  ProgressPalette._();

  static const Color emerald700 = Color(0xFF1E713B);
  static const Color emerald650 = Color(0xFF2E7D4A);
  static const Color emerald600 = Color(0xFF418A54);
  static const Color emerald500 = Color(0xFF59B070);
  static const Color emerald200 = Color(0xFFBFE6CB);
  static const Color emerald100 = Color(0xFFD5F0DD);
  static const Color emerald50 = Color(0xFFE2F4E8);
  static const Color emerald25 = Color(0xFFEDF8F1);
  static const Color emeraldTint = Color(0xFFF4FBF6);

  // Editorial Amber / Warm Ochre accent tokens
  static const Color amberAccent = Color(0xFFC16A01);
  static const Color amberBright = Color(0xFFE28F01);
  static const Color amberInk = Color(0xFF9A5500);
  static const Color amberBg = Color(0xFFFFF7EA);
  static const Color amberBorder = Color(0xFFF5DEC0);
  static const Color amberSoft = Color(0xFFFFECC8);

  // Deep Petrol / Slate Blue accent tokens
  static const Color petrol = Color(0xFF2B5B84);
  static const Color petrolDark = Color(0xFF36506B);
  static const Color petrolInk = Color(0xFF234B6E);
  static const Color petrolDarkInk = Color(0xFF293F54);
  static const Color petrolBg = Color(0xFFF2F6FA);
  static const Color petrolIconBg = Color(0xFFE2ECF5);
  static const Color petrolBorder = Color(0xFFC3D6E8);
  static const Color petrolTrack = Color(0xFFDCE7F2);

  static const Color white = AppColors.grey0;
  static const Color slate5 = AppColors.grey5;
  static const Color slate25 = AppColors.grey25;
  static const Color slate50 = AppColors.grey50;
  static const Color slate100 = AppColors.grey100;
  static const Color slate200 = AppColors.grey200;
  static const Color slate300 = AppColors.grey300;
  static const Color slateDashed = Color(0xFFCBD5E1);
  static const Color ink = AppColors.grey900;
  static const Color inkSecondary = AppColors.grey800;
  static const Color inkTertiary = AppColors.grey700;

  static const Color warningBg = amberBg;
  static const Color warningBorder = amberBorder;
  static const Color warningRing = amberBright;
  static const Color warningInk = amberInk;

  static const Color errorBg = AppColors.error0;
  static const Color errorBorder = AppColors.error25;
  static const Color errorInk = AppColors.error200;
}

class ProgressSkillTheme {
  const ProgressSkillTheme({
    required this.key,
    required this.label,
    required this.fullName,
    required this.accent,
    required this.stripe,
    required this.iconBg,
    required this.badgeBg,
    required this.badgeBorder,
    required this.cardTint,
    required this.trackBg,
    required this.icon,
  });

  final String key;
  final String label;
  final String fullName;
  final Color accent;
  final Color stripe;
  final Color iconBg;
  final Color badgeBg;
  final Color badgeBorder;
  final Color cardTint;
  final Color trackBg;
  final IconData icon;
}

Color progressScoreInkColor(int score) {
  if (score >= 80) return ProgressPalette.emerald700;
  if (score <= 50) return ProgressPalette.amberInk;
  return ProgressPalette.petrolInk;
}

Color progressScoreAccentColor(int score) {
  if (score >= 80) return ProgressPalette.emerald700;
  if (score <= 50) return ProgressPalette.amberAccent;
  return ProgressPalette.petrol;
}

ProgressSkillTheme progressSkillThemeFor(
  String rawKey, {
  bool metGoal = false,
  int? score,
}) {
  final (String key, String label, String fullName, IconData icon)
  meta = switch (rawKey.trim().toUpperCase()) {
    'LISTENING' => ('LISTENING', 'Nghe', 'Nghe hiểu', Icons.headphones_rounded),
    'GRAMMAR' => ('GRAMMAR', 'Ngữ pháp', 'Ngữ pháp', Icons.edit_note_rounded),
    'VOCABULARY' => ('VOCABULARY', 'Từ vựng', 'Từ vựng', Icons.style_rounded),
    'SPEAKING' => ('SPEAKING', 'Nói AI', 'Nói AI', Icons.mic_none_rounded),
    'WRITING' => ('WRITING', 'Viết AI', 'Viết AI', Icons.description_outlined),
    'READING' || _ => ('READING', 'Đọc', 'Đọc hiểu', Icons.menu_book_rounded),
  };

  final bool isEmerald = score != null ? score >= 80 : metGoal;
  final bool isAmber = score != null && score <= 50;

  if (isEmerald) {
    return ProgressSkillTheme(
      key: meta.$1,
      label: meta.$2,
      fullName: meta.$3,
      accent: ProgressPalette.emerald700,
      stripe: ProgressPalette.emerald700,
      iconBg: const Color(0xFFE7F6ED),
      badgeBg: ProgressPalette.emerald25,
      badgeBorder: ProgressPalette.emerald200,
      cardTint: ProgressPalette.emeraldTint,
      trackBg: const Color(0xFFDCF1E0),
      icon: meta.$4,
    );
  }

  if (isAmber) {
    return ProgressSkillTheme(
      key: meta.$1,
      label: meta.$2,
      fullName: meta.$3,
      accent: ProgressPalette.amberInk,
      stripe: ProgressPalette.amberAccent,
      iconBg: ProgressPalette.amberSoft,
      badgeBg: ProgressPalette.amberBg,
      badgeBorder: ProgressPalette.amberBorder,
      cardTint: ProgressPalette.amberBg,
      trackBg: ProgressPalette.amberSoft,
      icon: meta.$4,
    );
  }

  return ProgressSkillTheme(
    key: meta.$1,
    label: meta.$2,
    fullName: meta.$3,
    accent: ProgressPalette.petrolInk,
    stripe: ProgressPalette.petrol,
    iconBg: ProgressPalette.petrolIconBg,
    badgeBg: ProgressPalette.petrolBg,
    badgeBorder: ProgressPalette.petrolBorder,
    cardTint: ProgressPalette.petrolBg,
    trackBg: ProgressPalette.petrolTrack,
    icon: meta.$4,
  );
}

class ProgressDayEntry {
  const ProgressDayEntry({
    required this.date,
    required this.weekdayLabel,
    required this.dateShort,
    required this.dayNum,
    required this.minutes,
    required this.goalMinutes,
    required this.goalMet,
    required this.lessons,
    required this.measured,
    this.hasActivity = false,
    this.isToday = false,
    this.activeSeconds,
  });

  final String date;
  final String weekdayLabel;
  final String dateShort;
  final int dayNum;
  final int minutes;
  final int goalMinutes;
  final bool goalMet;
  final int lessons;
  final bool measured;
  final bool hasActivity;
  final bool isToday;
  final int? activeSeconds;
}

class ProgressCycleEntry {
  const ProgressCycleEntry({
    required this.key,
    required this.label,
    required this.rangeLabel,
    required this.minutes,
    required this.goalMinutes,
    required this.activeDays,
    required this.lessons,
    required this.avgPerDay,
  });

  final String key;
  final String label;
  final String rangeLabel;
  final int minutes;
  final int goalMinutes;
  final int activeDays;
  final int lessons;
  final int avgPerDay;
}

class ProgressSkillStat {
  const ProgressSkillStat({
    required this.skillKey,
    required this.score,
    required this.targetScore,
    required this.cefr,
    required this.attemptsCount,
    required this.ctaLabel,
    this.adaptiveLabel,
    this.countLabel,
  });

  final String skillKey;
  final int? score;
  final int targetScore;
  final String? cefr;
  final int attemptsCount;
  final String ctaLabel;
  final String? adaptiveLabel;
  final String? countLabel;

  bool get hasData => attemptsCount > 0 && score != null;
  bool get metTarget => hasData && (score ?? 0) >= targetScore;
  bool get isPracticedWithoutScore => attemptsCount > 0 && score == null;
  bool get isVocabularySrs => skillKey.toUpperCase() == 'VOCABULARY';
  bool get isLowSample => !isVocabularySrs && hasData && attemptsCount < 3;

  String get formattedScore {
    final int safeScore = (score ?? 0).clamp(0, 100);
    return isVocabularySrs ? '$safeScore% đã thuộc' : '$safeScore/100';
  }
}

class ProgressTrendPoint {
  const ProgressTrendPoint({
    required this.id,
    required this.title,
    required this.score,
    required this.rawDisplay,
    required this.dateShort,
    required this.weekdayLabel,
    this.cefrLevel,
  });

  final String id;
  final String title;
  final int score;
  final String rawDisplay;
  final String dateShort;
  final String weekdayLabel;
  final String? cefrLevel;
}

class ProgressVocabSrs {
  const ProgressVocabSrs({
    required this.totalWords,
    required this.mastered,
    required this.learning,
    required this.due,
    this.reviewedWords = 0,
    this.reviewedLast7 = 0,
  });

  final int totalWords;
  final int mastered;
  final int learning;
  final int due;
  final int reviewedWords;
  final int reviewedLast7;

  int get masteryPercent => totalWords > 0
      ? ((mastered * 100) / totalWords).round().clamp(0, 100)
      : 0;
}

class ProgressActivityItem {
  const ProgressActivityItem({
    required this.id,
    required this.skillKey,
    required this.title,
    required this.dateShort,
    required this.scoreText,
    this.cefrLevel,
    this.timestamp,
  });

  final String id;
  final String skillKey;
  final String title;
  final String dateShort;
  final String scoreText;
  final String? cefrLevel;
  final DateTime? timestamp;
}

class CefrSkillCount {
  const CefrSkillCount({required this.done, required this.total});
  final int done;
  final int total;
}

class CefrMilestoneSkillBreakdown {
  const CefrMilestoneSkillBreakdown({
    required this.grammar,
    required this.listening,
    required this.reading,
  });

  final CefrSkillCount grammar;
  final CefrSkillCount listening;
  final CefrSkillCount reading;

  int get totalLessons => grammar.total + listening.total + reading.total;
  int get doneLessons => grammar.done + listening.done + reading.done;
}

enum ProgressPillTone { emerald, warn, petrol, neutral, error }

class ProgressSurfaceCard extends StatelessWidget {
  const ProgressSurfaceCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(narrow ? 12 : 15),
      decoration: BoxDecoration(
        color: ProgressPalette.white,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: ProgressPalette.slate100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D132C1C),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class ProgressCardHeader extends StatelessWidget {
  const ProgressCardHeader({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
    this.iconBackgroundColor,
    this.iconColor,
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final Color? iconBackgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double badgeSize = narrow ? 36 : 40;
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: iconBackgroundColor ?? ProgressPalette.emerald25,
              borderRadius: const BorderRadius.all(Radius.circular(12)),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: narrow ? 21 : 23,
              color: iconColor ?? ProgressPalette.emerald700,
            ),
          ),
          SizedBox(width: narrow ? 9 : 11),
        ],
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                softWrap: false,
                style: designHeading(
                  narrow ? 15.5 : 17.5,
                  color: ProgressPalette.ink,
                  height: 1.25,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

