import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/figma_widgets.dart';
import 'progress_roadmap_card.dart' show CefrMilestoneEntry;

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

const Cubic kProgressSpringCurve = Cubic(0.22, 1.0, 0.36, 1.0);

class ProgressPressScale extends StatefulWidget {
  const ProgressPressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.965,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<ProgressPressScale> createState() => _ProgressPressScaleState();
}

class _ProgressPressScaleState extends State<ProgressPressScale> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (!widget.enabled && next) return;
    if (_pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  void didUpdateWidget(covariant ProgressPressScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: (_pressed && widget.enabled) ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class ProgressStaggerEntrance extends StatefulWidget {
  const ProgressStaggerEntrance({
    super.key,
    required this.index,
    required this.child,
    this.duration = const Duration(milliseconds: 360),
    this.slideDy = 0.035,
  });

  final int index;
  final Widget child;
  final Duration duration;
  final double slideDy;

  @override
  State<ProgressStaggerEntrance> createState() =>
      _ProgressStaggerEntranceState();
}

class _ProgressStaggerEntranceState extends State<ProgressStaggerEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _ctrl.value = 1.0;
      } else {
        _ctrl.forward(from: 0.0);
      }
    } else if (reduceMotion && _ctrl.value < 1.0) {
      _ctrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final double start = (widget.index * 0.10).clamp(0.0, 0.45);
    final Animation<double> curved = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(start, 1.0, curve: kProgressSpringCurve),
    );
    final Animation<double> fade = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(
        start,
        math.min(1.0, start + 0.65),
        curve: Curves.easeOut,
      ),
    );
    final Animation<Offset> slide = Tween<Offset>(
      begin: Offset(0, widget.slideDy),
      end: Offset.zero,
    ).animate(curved);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(position: slide, child: widget.child),
    );
  }
}

class ProgressAnimatedBar extends StatelessWidget {
  const ProgressAnimatedBar({
    super.key,
    required this.value,
    required this.backgroundColor,
    required this.color,
    this.minHeight = 7,
    this.duration = const Duration(milliseconds: 420),
  });

  final double value;
  final Color backgroundColor;
  final Color color;
  final double minHeight;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final double clamped = value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? clamped : 0.0, end: clamped),
      duration: reduceMotion ? Duration.zero : duration,
      curve: kProgressSpringCurve,
      builder: (context, animatedValue, _) => ClipRRect(
        borderRadius: AppRadius.pill,
        child: LinearProgressIndicator(
          value: animatedValue,
          minHeight: minHeight,
          backgroundColor: backgroundColor,
          color: color,
        ),
      ),
    );
  }
}

class ProgressAnimatedSize extends StatelessWidget {
  const ProgressAnimatedSize({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: kProgressSpringCurve,
        alignment: alignment,
        child: child,
      ),
    );
  }
}

class ProgressTonePill extends StatelessWidget {
  const ProgressTonePill({
    super.key,
    required this.label,
    this.tone = ProgressPillTone.emerald,
    this.backgroundColor,
    this.borderColor,
    this.textColor,
  });

  final String label;
  final ProgressPillTone tone;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color fg) = switch (tone) {
      ProgressPillTone.emerald => (
        ProgressPalette.emerald25,
        ProgressPalette.emerald200,
        ProgressPalette.emerald700,
      ),
      ProgressPillTone.warn => (
        ProgressPalette.warningBg,
        ProgressPalette.warningBorder,
        ProgressPalette.warningInk,
      ),
      ProgressPillTone.petrol => (
        ProgressPalette.petrolBg,
        ProgressPalette.petrolBorder,
        ProgressPalette.petrolInk,
      ),
      ProgressPillTone.error => (
        ProgressPalette.errorBg,
        ProgressPalette.errorBorder,
        ProgressPalette.errorInk,
      ),
      ProgressPillTone.neutral => (
        ProgressPalette.slate50,
        ProgressPalette.slate200,
        ProgressPalette.inkSecondary,
      ),
    };
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return AnimatedContainer(
      duration: animDur,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: backgroundColor ?? bg,
        borderRadius: AppRadius.pill,
        border: Border.all(color: borderColor ?? border),
      ),
      child: AnimatedDefaultTextStyle(
        duration: animDur,
        curve: Curves.easeOutCubic,
        style: designText(
          12,
          weight: FontWeight.w700,
          color: textColor ?? fg,
          height: 1.2,
        ),
        child: Text(label, maxLines: 1, softWrap: false),
      ),
    );
  }
}

class ProgressActionPillButton extends StatelessWidget {
  const ProgressActionPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
    this.petrolSecondary = false,
    this.elevatedOutline = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool petrolSecondary;
  final bool elevatedOutline;

  @override
  Widget build(BuildContext context) {
    final Color bg = elevatedOutline
        ? ProgressPalette.white
        : petrolSecondary
        ? ProgressPalette.white
        : secondary
        ? ProgressPalette.emerald25
        : ProgressPalette.emerald700;
    final Color fg = elevatedOutline
        ? ProgressPalette.ink
        : petrolSecondary
        ? ProgressPalette.petrolInk
        : secondary
        ? ProgressPalette.emerald700
        : ProgressPalette.white;
    final BorderSide side = elevatedOutline
        ? BorderSide(
            color: onPressed == null
                ? ProgressPalette.slate200
                : ProgressPalette.slate300,
            width: 1.3,
          )
        : petrolSecondary
        ? const BorderSide(color: ProgressPalette.petrolBorder)
        : secondary
        ? const BorderSide(color: ProgressPalette.emerald200)
        : BorderSide.none;
    Widget button = Material(
      color: onPressed == null ? ProgressPalette.slate100 : bg,
      shape: StadiumBorder(side: side),
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Center(
              widthFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    14,
                    weight: FontWeight.w700,
                    color: onPressed == null ? ProgressPalette.inkTertiary : fg,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (elevatedOutline && onPressed != null) {
      button = DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.pill,
          boxShadow: [
            BoxShadow(color: Color(0xFFCBD5E1), offset: Offset(0, 2.5)),
            BoxShadow(
              color: Color(0x141A2029),
              offset: Offset(0, 4),
              blurRadius: 8,
            ),
          ],
        ),
        child: button,
      );
    }
    return ProgressPressScale(enabled: onPressed != null, child: button);
  }
}

final RegExp _kFractionMetricPattern = RegExp(
  r'^([0-9<>.,+-]+)(/[0-9.,]+)(\s*(?:phút|p|ngày|bài|%))?$',
);

final RegExp _kProminentMetricPattern = RegExp(
  r'^([0-9<>/.,+-]+)(\s*(?:phút|p|ngày|bài|%))$',
);

Widget buildProminentMetricValue(
  String raw, {
  required Color color,
  Color? unitColor,
  required double numSize,
  double? denomSize,
  required double unitSize,
}) {
  final String trimmed = raw.trim();
  final Match? fractionMatch = _kFractionMetricPattern.firstMatch(trimmed);
  if (fractionMatch != null) {
    final String numPart = fractionMatch.group(1)!;
    final String denomPart = fractionMatch.group(2)!;
    final String? unitPart = fractionMatch.group(3);
    final Color mutedTone = unitColor ?? color.withValues(alpha: 0.72);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: numPart,
            style: designHeading(numSize, color: color, height: 1.02).copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: denomPart,
            style: designHeading(
              denomSize ?? (numSize * 0.64),
              color: mutedTone,
              height: 1.08,
            ).copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (unitPart != null && unitPart.isNotEmpty)
            TextSpan(
              text: unitPart,
              style: designHeading(
                unitSize,
                color: mutedTone,
                height: 1.1,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
        ],
      ),
      maxLines: 1,
      softWrap: false,
    );
  }

  final Match? match = _kProminentMetricPattern.firstMatch(trimmed);
  if (match == null) {
    return Text(
      raw,
      maxLines: 1,
      softWrap: false,
      style: designHeading(numSize * 0.88, color: color, height: 1.08).copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
  final String numberPart = match.group(1)!;
  final String unitPart = match.group(2)!;
  return Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: numberPart,
          style: designHeading(numSize, color: color, height: 1.02).copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        TextSpan(
          text: unitPart,
          style: designHeading(
            unitSize,
            color: unitColor ?? color.withValues(alpha: 0.88),
            height: 1.1,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    ),
    maxLines: 1,
    softWrap: false,
  );
}

class ProgressReadoutStrip extends StatefulWidget {
  const ProgressReadoutStrip({
    super.key,
    required this.title,
    required this.subtitle,
    required this.metric,
    required this.metricColor,
    this.footer,
  });

  final String title;
  final String subtitle;
  final String metric;
  final Color metricColor;
  final Widget? footer;

  @override
  State<ProgressReadoutStrip> createState() => _ProgressReadoutStripState();
}

class _ProgressReadoutStripState extends State<ProgressReadoutStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swapCtrl;

  @override
  void initState() {
    super.initState();
    _swapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant ProgressReadoutStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool changed =
        oldWidget.title != widget.title ||
        oldWidget.subtitle != widget.subtitle ||
        oldWidget.metric != widget.metric;
    if (changed) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _swapCtrl.value = 1.0;
      } else {
        _swapCtrl.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _swapCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget headerRow = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: designText(
                  14,
                  weight: FontWeight.w700,
                  color: ProgressPalette.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: designText(
                  12,
                  weight: FontWeight.w500,
                  color: ProgressPalette.inkSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          flex: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 146),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: buildProminentMetricValue(
                widget.metric,
                color: widget.metricColor,
                numSize: narrow ? 23 : 26,
                unitSize: narrow ? 13 : 14,
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ProgressPalette.slate25,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: ProgressPalette.slate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (reduceMotion)
            headerRow
          else
            AnimatedBuilder(
              animation: _swapCtrl,
              builder: (context, child) {
                final double t = Curves.easeOutCubic.transform(_swapCtrl.value);
                return Opacity(
                  opacity: 0.35 + 0.65 * t,
                  child: Transform.translate(
                    offset: Offset(0, 4.0 * (1.0 - t)),
                    child: child,
                  ),
                );
              },
              child: headerRow,
            ),
          if (widget.footer != null) ...[
            const SizedBox(height: 10),
            const Divider(
              height: 1,
              thickness: 1,
              color: ProgressPalette.slate100,
            ),
            const SizedBox(height: 10),
            widget.footer!,
          ],
        ],
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    this.dashWidth = 4.0,
    this.dashGap = 3.0,
  });

  final Color color;
  final double radius;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 1.0;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}

void _drawDashedLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint, {
  double dash = 4,
  double gap = 4,
}) {
  final dx = end.dx - start.dx;
  final dy = end.dy - start.dy;
  final length = math.sqrt(dx * dx + dy * dy);
  if (length <= 0) return;
  final ux = dx / length;
  final uy = dy / length;
  double dist = 0;
  while (dist < length) {
    final next = math.min(dist + dash, length);
    canvas.drawLine(
      Offset(start.dx + ux * dist, start.dy + uy * dist),
      Offset(start.dx + ux * next, start.dy + uy * next),
      paint,
    );
    dist += dash + gap;
  }
}

// =============================================================================
// CHART 1: STUDY RHYTHM BAR CARD (7 DAYS / 28 DAYS)
// =============================================================================

class ProgressRhythmCard extends StatefulWidget {
  const ProgressRhythmCard({
    super.key,
    required this.days7,
    required this.weeks4,
    required this.avgMinutesPerDay,
    this.hasAnyStudyActivity = false,
    this.streakDays = 0,
    this.trackedDays7 = 7,
    this.trackedDays28 = 28,
    this.todayMinutes = 0,
    this.todayGoalMinutes = 15,
    this.defaultGoalMinutes,
    this.nextLessonTitle,
    this.onContinueToday,
  });

  final List<ProgressDayEntry> days7;
  final List<ProgressCycleEntry> weeks4;
  final int avgMinutesPerDay;
  final bool hasAnyStudyActivity;
  final int streakDays;
  final int trackedDays7;
  final int trackedDays28;
  final int todayMinutes;
  final int todayGoalMinutes;
  final int? defaultGoalMinutes;
  final String? nextLessonTitle;
  final VoidCallback? onContinueToday;

  @override
  State<ProgressRhythmCard> createState() => _ProgressRhythmCardState();
}

class _ProgressRhythmCardState extends State<ProgressRhythmCard>
    with TickerProviderStateMixin {
  bool _is7d = true;
  bool _showGoalInfo = false;
  late int _selectedIdx = math.max(0, widget.days7.length - 1);
  late int _prevSelectedIdx = _selectedIdx;
  bool _started = false;

  late final AnimationController _chartCtrl;
  late final AnimationController _selectCtrl;
  late final Listenable _painterRepaint;

  @override
  void initState() {
    super.initState();
    _chartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _selectCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _painterRepaint = Listenable.merge([_chartCtrl, _selectCtrl]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _chartCtrl.value = 1.0;
      } else {
        _chartCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _chartCtrl.value = 1.0;
      _selectCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressRhythmCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = _is7d ? widget.days7.length : widget.weeks4.length;
    if (count == 0) {
      _selectedIdx = 0;
      _prevSelectedIdx = 0;
    } else if (_selectedIdx >= count) {
      _selectedIdx = count - 1;
      _prevSelectedIdx = _selectedIdx;
    }
  }

  @override
  void dispose() {
    _chartCtrl.dispose();
    _selectCtrl.dispose();
    super.dispose();
  }

  void _switchMode(bool to7d) {
    if (_is7d == to7d) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _is7d = to7d;
      final count = to7d ? widget.days7.length : widget.weeks4.length;
      _selectedIdx = math.max(0, count - 1);
      _prevSelectedIdx = _selectedIdx;
    });
    if (reduceMotion) {
      _chartCtrl.value = 1.0;
      _selectCtrl.value = 1.0;
    } else {
      _selectCtrl.value = 1.0;
      _chartCtrl.forward(from: 0.0);
    }
  }

  void _selectBar(int nextIdx) {
    if (nextIdx == _selectedIdx) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _prevSelectedIdx = _selectedIdx;
      _selectedIdx = nextIdx;
    });
    if (reduceMotion) {
      _selectCtrl.value = 1.0;
    } else {
      _selectCtrl.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final int count = _is7d ? widget.days7.length : widget.weeks4.length;
    final int idx = count == 0 ? 0 : _selectedIdx.clamp(0, count - 1);

    final int goal = _is7d
        ? (count > 0 ? widget.days7[idx].goalMinutes : 15)
        : (count > 0 ? widget.weeks4[idx].goalMinutes : 105);
    final String goalLabel = 'Mục tiêu ${goal}p${_is7d ? '/ngày' : '/7 ngày'}';

    final List<_RhythmBarDatum> bars = _is7d
        ? [
            for (final d in widget.days7)
              _RhythmBarDatum(
                label: d.weekdayLabel,
                minutes: d.minutes,
                goalMinutes: d.goalMinutes,
                measured: d.measured,
                isToday: d.isToday,
                hasActivity: d.hasActivity || d.lessons > 0,
                lessons: d.lessons,
              ),
          ]
        : [
            for (var i = 0; i < widget.weeks4.length; i++)
              _RhythmBarDatum(
                label: widget.weeks4[i].label,
                minutes: widget.weeks4[i].minutes,
                goalMinutes: widget.weeks4[i].goalMinutes,
                measured: true,
                isToday: i == widget.weeks4.length - 1,
                hasActivity:
                    widget.weeks4[i].activeDays > 0 ||
                    widget.weeks4[i].lessons > 0,
                lessons: widget.weeks4[i].lessons,
              ),
          ];

    String detailTitle = 'Chưa có dữ liệu';
    String detailSub = '0 bài · Chưa có dữ liệu thời lượng';
    String metricStr = '—';
    Color metricColor = ProgressPalette.inkSecondary;

    if (count > 0) {
      if (_is7d) {
        final sel = widget.days7[idx];
        final bool hasAct = sel.lessons > 0 || sel.hasActivity;
        detailTitle =
            '${sel.weekdayLabel}, ${sel.dateShort}${sel.isToday ? ' · Hôm nay' : ''}';
        if (!sel.measured) {
          if (hasAct) {
            detailSub =
                '${math.max(1, sel.lessons)} hoạt động · Chưa có dữ liệu thời lượng';
            metricStr = 'Chưa đo phút';
            metricColor = ProgressPalette.emerald700;
          } else {
            detailSub = '0 bài · Chưa có dữ liệu thời lượng';
            metricStr = '—';
            metricColor = ProgressPalette.inkSecondary;
          }
        } else if (sel.goalMet || sel.minutes >= sel.goalMinutes) {
          detailSub = '${sel.lessons} bài · Đạt mục tiêu';
          metricStr = '${sel.minutes} phút';
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes == 0 && hasAct) {
          detailSub =
              '${math.max(1, sel.lessons)} hoạt động · Có học (chưa đo phút)';
          metricStr = '<1 phút';
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes > 0) {
          final missing = math.max(1, sel.goalMinutes - sel.minutes);
          final defaultGoal = widget.defaultGoalMinutes;
          final overrideSuffix =
              sel.isToday &&
                  defaultGoal != null &&
                  defaultGoal > 0 &&
                  defaultGoal != sel.goalMinutes
              ? ' · Mặc định ${defaultGoal}p'
              : '';
          detailSub = '${sel.lessons} bài · Thiếu $missing phút$overrideSuffix';
          metricStr = '${sel.minutes} phút';
          metricColor = ProgressPalette.warningInk;
        } else {
          detailSub = '${sel.lessons} bài · Không học';
          metricStr = '0 phút';
          metricColor = ProgressPalette.inkSecondary;
        }
      } else {
        final sel = widget.weeks4[idx];
        detailTitle = sel.label == '7 ngày qua'
            ? '7 ngày qua'
            : 'Chu kỳ ${sel.label}';
        detailSub = '${sel.activeDays}/7 ngày · ${sel.lessons} bài';
        metricStr = '${sel.minutes} phút';
        if (sel.minutes >= sel.goalMinutes) {
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes > 0) {
          metricColor = ProgressPalette.warningInk;
        } else {
          metricColor = ProgressPalette.inkSecondary;
        }
      }
    }

    final bool hasRecordedTime =
        widget.hasAnyStudyActivity ||
        widget.days7.any(
          (d) => d.minutes > 0 || d.hasActivity || d.lessons > 0,
        ) ||
        widget.weeks4.any((w) => w.minutes > 0 || w.activeDays > 0);
    final String avgHeaderLabel = widget.avgMinutesPerDay >= 1
        ? 'TB ${widget.avgMinutesPerDay} phút/ngày'
        : hasRecordedTime
        ? '<1 phút/ngày'
        : '0 phút/ngày';

    final bool has7dSeconds =
        _is7d && widget.days7.any((d) => d.activeSeconds != null);
    final int sumRounded7d = widget.days7.fold<int>(0, (s, d) => s + d.minutes);
    final int totalRangeMinutes = _is7d
        ? (has7dSeconds
              ? widget.days7.fold<int>(
                      0,
                      (s, d) => s + (d.activeSeconds ?? d.minutes * 60),
                    ) ~/
                    60
              : sumRounded7d)
        : widget.weeks4.fold<int>(0, (s, w) => s + w.minutes);
    final int totalRangeGoal = _is7d
        ? (widget.days7.length >= 7
              ? widget.days7.fold<int>(0, (s, d) => s + d.goalMinutes)
              : goal * 7)
        : (widget.weeks4.length >= 4
              ? widget.weeks4.fold<int>(0, (s, w) => s + w.goalMinutes)
              : goal * 4);
    final int activeDaysInRange = _is7d
        ? widget.days7
              .where((d) => d.minutes > 0 || d.hasActivity || d.lessons > 0)
              .length
        : widget.weeks4.fold<int>(0, (s, w) => s + w.activeDays);
    final int totalDaysInRange = _is7d ? math.max(7, widget.days7.length) : 28;
    final int trackedInRange = _is7d
        ? widget.trackedDays7
        : widget.trackedDays28;
    final int effectiveTrackedInRange = trackedInRange > 0
        ? math.max(trackedInRange, activeDaysInRange)
        : 0;
    final bool useTrackedDenominator =
        effectiveTrackedInRange > 0 &&
        effectiveTrackedInRange < totalDaysInRange;
    final String activeDaysValue = useTrackedDenominator
        ? '$activeDaysInRange ngày'
        : '$activeDaysInRange/$totalDaysInRange ngày';
    final String activeDaysSublabel = useTrackedDenominator
        ? 'có dữ liệu $effectiveTrackedInRange ngày'
        : 'có hoạt động';

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final int? profileDefaultGoal = widget.defaultGoalMinutes;
    final bool hasCustomGoalNote =
        _is7d &&
        profileDefaultGoal != null &&
        profileDefaultGoal > 0 &&
        profileDefaultGoal != goal;
    final String goalInfoText = _is7d
        ? 'Cách tính MT 7 ngày ($totalRangeGoal phút): Cộng dồn mục tiêu từng ngày đã lưu trong 7 ngày qua. Đường nét đứt thể hiện mục tiêu của ngày đang chọn ($goal phút/ngày).${hasCustomGoalNote ? ' Mục tiêu mặc định trong Hồ sơ hiện là $profileDefaultGoal phút/ngày.' : ''}${has7dSeconds && totalRangeMinutes != sumRounded7d ? ' Tổng 7 ngày tính từ tổng giây thực học để khớp Trang chủ; mỗi cột ngày làm tròn theo phút.' : ''}'
        : 'Cách tính MT 28 ngày ($totalRangeGoal phút): Cộng dồn mục tiêu của 4 chu kỳ 7 ngày gần nhất. Đường nét đứt thể hiện mục tiêu của chu kỳ đang chọn ($goal phút/7 ngày).';

    return ProgressSurfaceCard(
      key: const Key('progressRhythmCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Thời gian học',
            icon: Icons.schedule_rounded,
            trailing: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: narrow ? 136 : 190),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: ProgressTonePill(
                  label: avgHeaderLabel,
                  tone: (widget.avgMinutesPerDay >= 1 || hasRecordedTime)
                      ? ProgressPillTone.emerald
                      : ProgressPillTone.neutral,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _MiniSlidingTabs(
            leftKey: const Key('progressRhythm7d'),
            rightKey: const Key('progressRhythm4w'),
            leftLabel: '7 ngày qua',
            rightLabel: '28 ngày qua',
            selectedIndex: _is7d ? 0 : 1,
            reduceMotion: reduceMotion,
            onSelected: (i) => _switchMode(i == 0),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: _is7d ? 'Tổng 7 ngày' : 'Tổng 28 ngày',
                    value: '$totalRangeMinutes phút',
                    sublabel: 'MT $totalRangeGoal phút',
                    narrow: narrow,
                    numberAccentColor: totalRangeMinutes > 0
                        ? ProgressPalette.emerald700
                        : null,
                  ),
                ),
                SizedBox(width: narrow ? 8 : 10),
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: 'Ngày học',
                    value: activeDaysValue,
                    sublabel: activeDaysSublabel,
                    narrow: narrow,
                    numberAccentColor: activeDaysInRange > 0
                        ? ProgressPalette.petrolInk
                        : null,
                  ),
                ),
                SizedBox(width: narrow ? 8 : 10),
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: 'Chuỗi ngày',
                    value: '${widget.streakDays} ngày',
                    sublabel: 'liên tiếp có học',
                    narrow: narrow,
                    numberAccentColor: widget.streakDays > 0
                        ? ProgressPalette.amberAccent
                        : null,
                    showFlameIcon: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              final Widget goalBadge = Semantics(
                button: true,
                toggled: _showGoalInfo,
                label: '$goalLabel, xem cách tính mục tiêu',
                child: Material(
                  color: ProgressPalette.amberBg,
                  shape: const StadiumBorder(
                    side: BorderSide(color: ProgressPalette.amberBorder),
                  ),
                  child: InkWell(
                    key: const Key('progressGoalInfoBtn'),
                    customBorder: const StadiumBorder(),
                    onTap: () => setState(() => _showGoalInfo = !_showGoalInfo),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 28),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4.5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 11,
                              height: 2,
                              child: CustomPaint(
                                painter: _MiniDashLinePainter(
                                  color: ProgressPalette.amberAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              goalLabel,
                              maxLines: 1,
                              softWrap: false,
                              style: designText(
                                11.5,
                                weight: FontWeight.w700,
                                color: ProgressPalette.amberInk,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 13.5,
                              color: ProgressPalette.amberInk,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              const Widget legendRow = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendSwatch(
                    color: ProgressPalette.emerald700,
                    label: 'Đạt mục tiêu',
                  ),
                  SizedBox(width: 8),
                  _LegendSwatch(
                    color: ProgressPalette.emerald100,
                    borderColor: ProgressPalette.emerald200,
                    label: 'Có học',
                  ),
                ],
              );
              if (narrow) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [goalBadge, legendRow],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: goalBadge,
                    ),
                  ),
                  const SizedBox(width: 8),
                  legendRow,
                ],
              );
            },
          ),
          ProgressAnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _showGoalInfo
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      key: const Key('progressGoalInfoBox'),
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                      decoration: BoxDecoration(
                        color: ProgressPalette.petrolBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ProgressPalette.petrolBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              goalInfoText,
                              style: designText(
                                12.5,
                                weight: FontWeight.w500,
                                color: ProgressPalette.petrolInk,
                                height: 1.4,
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Đóng giải thích mục tiêu',
                            child: Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                key: const Key('progressGoalInfoClose'),
                                customBorder: const CircleBorder(),
                                onTap: () =>
                                    setState(() => _showGoalInfo = false),
                                child: const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: ProgressPalette.petrolInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 156,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _RhythmBarPainter(
                        bars: bars,
                        selectedIndex: idx,
                        prevSelectedIndex: _prevSelectedIdx,
                        goalMinutes: goal,
                        is7d: _is7d,
                        chartAnimation: _chartCtrl,
                        selectAnimation: _selectCtrl,
                        repaint: _painterRepaint,
                      ),
                    ),
                  ),
                ),
                if (bars.isNotEmpty)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 34, right: 6),
                      child: Row(
                        children: [
                          for (var i = 0; i < bars.length; i++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: i == idx,
                                label:
                                    '${bars[i].label}: ${!bars[i].measured && !bars[i].hasActivity ? 'Chưa có dữ liệu' : '${bars[i].minutes} phút'}',
                                child: GestureDetector(
                                  key: ValueKey('rhythmBar_$i'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _selectBar(i),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ProgressReadoutStrip(
            title: detailTitle,
            subtitle: detailSub,
            metric: metricStr,
            metricColor: metricColor,
          ),
        ],
      ),
    );
  }
}

class _RhythmCompactStatCell extends StatelessWidget {
  const _RhythmCompactStatCell({
    required this.label,
    required this.value,
    required this.narrow,
    this.sublabel,
    this.numberAccentColor,
    this.showFlameIcon = false,
  });

  final String label;
  final String value;
  final bool narrow;
  final String? sublabel;
  final Color? numberAccentColor;
  final bool showFlameIcon;

  @override
  Widget build(BuildContext context) {
    final Color valueColor = numberAccentColor ?? ProgressPalette.ink;

    return Container(
      decoration: BoxDecoration(
        color: ProgressPalette.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ProgressPalette.slate200, width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1A2029),
            offset: Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(horizontal: narrow ? 10 : 12, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    12.5,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.15,
                  ),
                ),
                if (showFlameIcon) ...[
                  const SizedBox(width: 3),
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 14,
                    color: numberAccentColor != null
                        ? ProgressPalette.amberBright
                        : ProgressPalette.inkTertiary,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: buildProminentMetricValue(
              value,
              color: valueColor,
              unitColor: ProgressPalette.inkSecondary,
              numSize: narrow ? 25 : 29,
              denomSize: narrow ? 15.5 : 17.5,
              unitSize: 13.5,
            ),
          ),
          if (sublabel != null && sublabel!.isNotEmpty) ...[
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                sublabel!,
                maxLines: 1,
                softWrap: false,
                style: designText(
                  12,
                  weight: FontWeight.w500,
                  color: ProgressPalette.inkTertiary,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniSlidingTabs extends StatelessWidget {
  const _MiniSlidingTabs({
    required this.leftKey,
    required this.rightKey,
    required this.leftLabel,
    required this.rightLabel,
    required this.selectedIndex,
    required this.reduceMotion,
    required this.onSelected,
  });

  final Key leftKey;
  final Key rightKey;
  final String leftLabel;
  final String rightLabel;
  final int selectedIndex;
  final bool reduceMotion;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ProgressPalette.slate50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double thumbWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                left: selectedIndex * thumbWidth,
                top: 0,
                bottom: 0,
                width: thumbWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: ProgressPalette.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x171A2029),
                        blurRadius: 5,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _miniTabButton(
                      key: leftKey,
                      label: leftLabel,
                      selected: selectedIndex == 0,
                      onTap: () => onSelected(0),
                    ),
                  ),
                  Expanded(
                    child: _miniTabButton(
                      key: rightKey,
                      label: rightLabel,
                      selected: selectedIndex == 1,
                      onTap: () => onSelected(1),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _miniTabButton({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            style: designText(
              12.5,
              weight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected
                  ? ProgressPalette.emerald700
                  : ProgressPalette.inkSecondary,
              height: 1.2,
            ),
            child: Text(label, maxLines: 1, softWrap: false),
          ),
        ),
      ),
    );
  }
}

class _MiniDashLinePainter extends CustomPainter {
  const _MiniDashLinePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    _drawDashedLine(
      canvas,
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
      dash: 4,
      gap: 3,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniDashLinePainter oldDelegate) =>
      color != oldDelegate.color;
}

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({
    required this.color,
    required this.label,
    this.borderColor,
  });

  final Color color;
  final Color? borderColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: borderColor == null
                ? null
                : Border.all(color: borderColor!),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: designText(
            12,
            color: ProgressPalette.inkSecondary,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

class _RhythmBarDatum {
  const _RhythmBarDatum({
    required this.label,
    required this.minutes,
    required this.goalMinutes,
    required this.measured,
    required this.isToday,
    this.hasActivity = false,
    this.lessons = 0,
  });

  final String label;
  final int minutes;
  final int goalMinutes;
  final bool measured;
  final bool isToday;
  final bool hasActivity;
  final int lessons;
}

class _RhythmBarPainter extends CustomPainter {
  const _RhythmBarPainter({
    required this.bars,
    required this.selectedIndex,
    required this.prevSelectedIndex,
    required this.goalMinutes,
    required this.is7d,
    required this.chartAnimation,
    required this.selectAnimation,
    super.repaint,
  });

  final List<_RhythmBarDatum> bars;
  final int selectedIndex;
  final int prevSelectedIndex;
  final int goalMinutes;
  final bool is7d;
  final Animation<double> chartAnimation;
  final Animation<double> selectAnimation;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    const double padLeft = 34;
    const double padRight = 6;
    const double yBase = 116;
    const double plotH = 86;
    const double yTop = yBase - plotH;
    final double innerW = math.max(1, size.width - padLeft - padRight);
    final double slotW = innerW / bars.length;
    final double barW = is7d
        ? math.min(26, slotW * 0.56)
        : math.min(44, slotW * 0.54);

    int maxData = 0;
    final Set<int> distinctGoals = <int>{};
    for (final b in bars) {
      if (b.minutes > maxData) maxData = b.minutes;
      if (is7d && b.goalMinutes > 0) {
        distinctGoals.add(b.goalMinutes);
      }
    }
    final bool hasMixedGoals = is7d && distinctGoals.length > 1;
    final double rawMax = math.max(
      goalMinutes.toDouble(),
      math.max(maxData * 1.15, is7d ? 10.0 : 30.0),
    );
    final double maxVal = (rawMax / 5).ceil() * 5.0;
    final double yGoal = (yBase - (goalMinutes / maxVal) * plotH).clamp(
      yTop,
      yBase - 8.0,
    );

    final int maxRound = maxVal.round();
    final bool useGoalAsMid =
        goalMinutes > 0 &&
        goalMinutes != maxRound &&
        (yGoal - yTop).abs() >= 13.0 &&
        (yBase - yGoal).abs() >= 13.0;
    final int midVal = useGoalAsMid ? goalMinutes : (maxVal / 2).round();
    final double yMid = useGoalAsMid ? yGoal : yBase - plotH / 2;

    final guidePaint = Paint()
      ..color = ProgressPalette.slate100
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(padLeft, yTop),
      Offset(size.width - padRight, yTop),
      guidePaint,
    );
    if (!useGoalAsMid) {
      canvas.drawLine(
        Offset(padLeft, yMid),
        Offset(size.width - padRight, yMid),
        guidePaint,
      );
    }
    canvas.drawLine(
      Offset(padLeft, yBase),
      Offset(size.width - padRight, yBase),
      guidePaint,
    );

    for (final (String tickLabel, double tickY, bool isGoalTick) in [
      ('${maxRound}p', yTop, goalMinutes == maxRound),
      ('${midVal}p', yMid, useGoalAsMid),
      ('0p', yBase, false),
    ]) {
      final tickTp = TextPainter(
        text: TextSpan(
          text: tickLabel,
          style: designText(
            12,
            weight: isGoalTick ? FontWeight.w700 : FontWeight.w500,
            color: isGoalTick
                ? ProgressPalette.amberInk
                : ProgressPalette.inkTertiary,
            height: 1.0,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: padLeft - 4);
      tickTp.paint(
        canvas,
        Offset(padLeft - tickTp.width - 4, tickY - tickTp.height / 2),
      );
    }

    final goalPaint = Paint()
      ..color = ProgressPalette.amberAccent
      ..strokeWidth = 1.6;
    _drawDashedLine(
      canvas,
      Offset(padLeft, yGoal),
      Offset(size.width - padRight, yGoal),
      goalPaint,
      dash: 4,
      gap: 4,
    );

    final double rawT = chartAnimation.value.clamp(0.0, 1.0);
    final double selT = Curves.easeOutCubic.transform(
      selectAnimation.value.clamp(0.0, 1.0),
    );

    for (var i = 0; i < bars.length; i++) {
      final b = bars[i];
      final bool isSel = i == selectedIndex;
      final bool wasSel =
          i == prevSelectedIndex && prevSelectedIndex != selectedIndex;
      final double selWeight = isSel
          ? selT
          : wasSel
          ? (1.0 - selT)
          : 0.0;
      final bool hasAct = b.hasActivity || b.lessons > 0;
      final double cx = padLeft + slotW * (i + 0.5);
      final double x = cx - barW / 2;
      final double targetH = b.minutes > 0
          ? math.min(plotH, math.max(14.0, (b.minutes / maxVal) * plotH))
          : hasAct
          ? 12.0
          : 4.0;
      final double staggerStart = (i * 0.055).clamp(0.0, 0.35);
      final double localT = rawT >= 1.0
          ? 1.0
          : kProgressSpringCurve.transform(
              ((rawT - staggerStart) / math.max(0.01, 1.0 - staggerStart))
                  .clamp(0.0, 1.0),
            );
      final double h = math.max(2.0, targetH * localT);
      final double y = yBase - h;
      final double radius = b.minutes > 0
          ? 6.0
          : hasAct
          ? 5.0
          : 2.0;
      final double opacity = 0.78 + 0.22 * selWeight;

      if (b.isToday && b.minutes > 0) {
        final halo = RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 3, y - 3, barW + 6, h + 3),
          const Radius.circular(8),
        );
        canvas.drawRRect(
          halo,
          Paint()
            ..color = ProgressPalette.emerald25.withValues(
              alpha: (0.6 + 0.35 * selWeight) * localT,
            ),
        );
      }

      final barRRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, y, barW, h),
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius),
      );

      final Paint fillPaint = Paint();
      if (b.minutes <= 0 && hasAct) {
        fillPaint.color = ProgressPalette.emerald50.withValues(alpha: opacity);
      } else if (b.minutes <= 0) {
        fillPaint.color = ProgressPalette.slate100.withValues(alpha: opacity);
      } else if (b.minutes >= b.goalMinutes) {
        fillPaint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ProgressPalette.emerald700.withValues(alpha: opacity),
            ProgressPalette.emerald500.withValues(alpha: opacity),
          ],
        ).createShader(Rect.fromLTWH(x, y, barW, h));
      } else {
        fillPaint.color = ProgressPalette.emerald100.withValues(alpha: opacity);
      }
      canvas.drawRRect(barRRect, fillPaint);

      if (b.isToday && b.minutes > 0) {
        canvas.drawRRect(
          barRRect,
          Paint()
            ..color = ProgressPalette.emerald700.withValues(alpha: opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6 + 0.6 * selWeight,
        );
      } else if (selWeight > 0.01 && b.minutes > 0) {
        canvas.drawRRect(
          barRRect,
          Paint()
            ..color = ProgressPalette.emerald700.withValues(
              alpha: 0.75 * selWeight,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      } else if ((b.minutes > 0 && b.minutes < b.goalMinutes) ||
          (b.minutes <= 0 && hasAct)) {
        canvas.drawRRect(
          barRRect,
          Paint()
            ..color = ProgressPalette.emerald200.withValues(alpha: opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      if (hasMixedGoals &&
          b.goalMinutes > 0 &&
          b.goalMinutes != goalMinutes &&
          b.goalMinutes <= maxVal &&
          (b.minutes > 0 || hasAct)) {
        final double yBarGoal = (yBase - (b.goalMinutes / maxVal) * plotH)
            .clamp(yTop, yBase - 4.0);
        canvas.drawLine(
          Offset(x - 3, yBarGoal),
          Offset(x + barW + 3, yBarGoal),
          Paint()
            ..color = ProgressPalette.amberAccent
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
      }

      String? valLabel;
      Color valColor = ProgressPalette.ink;
      if (b.minutes > 0) {
        valLabel = '${b.minutes}p';
        final Color baseValColor = b.minutes >= b.goalMinutes
            ? ProgressPalette.emerald700
            : ProgressPalette.inkSecondary;
        valColor =
            Color.lerp(baseValColor, ProgressPalette.ink, selWeight) ??
            ProgressPalette.ink;
      } else if (hasAct && b.measured) {
        valLabel = '<1p';
        valColor = isSel ? ProgressPalette.emerald700 : const Color(0xFF52735D);
      } else if (isSel) {
        if (hasAct) {
          valLabel = '•';
          valColor = ProgressPalette.emerald700;
        } else if (b.measured) {
          valLabel = '0p';
          valColor = ProgressPalette.inkSecondary;
        } else {
          valLabel = '—';
          valColor = ProgressPalette.inkTertiary;
        }
      }

      final double labelAlpha = ((localT - 0.55) / 0.45).clamp(0.0, 1.0);
      if (valLabel != null && labelAlpha > 0.01) {
        final valTp = TextPainter(
          text: TextSpan(
            text: valLabel,
            style:
                designHeading(
                  12.0 + 1.5 * selWeight,
                  color: valColor.withValues(alpha: labelAlpha),
                  height: 1.05,
                ).copyWith(
                  fontWeight: selWeight > 0.4
                      ? FontWeight.w800
                      : FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();
        final double valY = math.max(2.0, y - valTp.height - 4);
        final double valX = (cx - valTp.width / 2).clamp(
          padLeft,
          math.max(padLeft, size.width - valTp.width),
        );
        valTp.paint(canvas, Offset(valX, valY));
      }

      final Color lblColor = b.isToday
          ? ProgressPalette.emerald700
          : (Color.lerp(
                  ProgressPalette.inkTertiary,
                  ProgressPalette.emerald700,
                  selWeight,
                ) ??
                ProgressPalette.inkTertiary);
      final lblTp = TextPainter(
        text: TextSpan(
          text: b.label,
          style: designText(
            12,
            weight: (selWeight > 0.4 || b.isToday)
                ? FontWeight.w700
                : FontWeight.w500,
            color: lblColor,
            height: 1.1,
          ),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: slotW + 6);
      lblTp.paint(canvas, Offset(cx - lblTp.width / 2, yBase + 7));

      if (b.isToday) {
        canvas.drawCircle(
          Offset(cx, size.height - 6),
          2.6,
          Paint()..color = ProgressPalette.emerald700,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RhythmBarPainter oldDelegate) =>
      bars != oldDelegate.bars ||
      selectedIndex != oldDelegate.selectedIndex ||
      prevSelectedIndex != oldDelegate.prevSelectedIndex ||
      goalMinutes != oldDelegate.goalMinutes ||
      is7d != oldDelegate.is7d ||
      chartAnimation != oldDelegate.chartAnimation ||
      selectAnimation != oldDelegate.selectAnimation;
}

// =============================================================================
// CHART 2: 28-DAY CONSISTENCY HEATMAP
// =============================================================================

class ProgressHeatmapCard extends StatefulWidget {
  const ProgressHeatmapCard({
    super.key,
    required this.cells,
    required this.leadingSpacers,
    required this.trailingSpacers,
    required this.activeDays28,
    this.trackedDays28 = 28,
    this.firstTrackedDateShort,
  });

  final List<ProgressDayEntry> cells;
  final int leadingSpacers;
  final int trailingSpacers;
  final int activeDays28;
  final int trackedDays28;
  final String? firstTrackedDateShort;

  @override
  State<ProgressHeatmapCard> createState() => _ProgressHeatmapCardState();
}

class _ProgressHeatmapCardState extends State<ProgressHeatmapCard>
    with SingleTickerProviderStateMixin {
  late int _selectedIdx = math.max(0, widget.cells.length - 1);
  bool _started = false;
  late final AnimationController _entranceCtrl;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _entranceCtrl.value = 1.0;
      } else {
        _entranceCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion && _entranceCtrl.value < 1.0) {
      _entranceCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressHeatmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cells.isEmpty) {
      _selectedIdx = 0;
    } else if (_selectedIdx >= widget.cells.length) {
      _selectedIdx = widget.cells.length - 1;
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  void _step(int delta) {
    if (widget.cells.isEmpty) return;
    final next = (_selectedIdx + delta).clamp(0, widget.cells.length - 1);
    if (next != _selectedIdx) {
      setState(() => _selectedIdx = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double gap = narrow ? 2.4 : 3.0;
    final int totalSlots =
        widget.leadingSpacers + widget.cells.length + widget.trailingSpacers;
    final int rowCount = (totalSlots / 7).ceil();
    final int idx = widget.cells.isEmpty
        ? 0
        : _selectedIdx.clamp(0, widget.cells.length - 1);
    final ProgressDayEntry? sel = widget.cells.isEmpty
        ? null
        : widget.cells[idx];

    String selSubtitle = '0 bài · Không học';
    String selMetric = '0 phút';
    Color metricColor = ProgressPalette.inkSecondary;
    if (sel != null) {
      final bool hasAct = sel.lessons > 0 || sel.hasActivity;
      if (!sel.measured) {
        if (hasAct) {
          selSubtitle =
              '${math.max(1, sel.lessons)} hoạt động · Chưa có dữ liệu thời lượng';
          selMetric = 'Chưa đo phút';
          metricColor = ProgressPalette.emerald700;
        } else {
          selSubtitle = '0 bài · Chưa có dữ liệu thời lượng';
          selMetric = '—';
          metricColor = ProgressPalette.inkSecondary;
        }
      } else if (sel.goalMet) {
        selSubtitle = '${sel.lessons} bài · Đạt mục tiêu';
        selMetric = '${sel.minutes} phút';
        metricColor = ProgressPalette.emerald700;
      } else if (sel.minutes == 0 && hasAct) {
        selSubtitle =
            '${math.max(1, sel.lessons)} hoạt động · Có học (chưa đo phút)';
        selMetric = '<1 phút';
        metricColor = ProgressPalette.emerald700;
      } else if (sel.minutes > 0) {
        selSubtitle = '${sel.lessons} bài · Có học';
        selMetric = '${sel.minutes} phút';
        metricColor = ProgressPalette.warningInk;
      } else {
        selSubtitle = '${sel.lessons} bài · Không học';
        selMetric = '0 phút';
        metricColor = ProgressPalette.inkSecondary;
      }
    }

    final bool hasPartialTrackedWindow =
        widget.trackedDays28 > 0 && widget.trackedDays28 < 28;
    final bool hasFirstDate =
        widget.firstTrackedDateShort != null &&
        widget.firstTrackedDateShort!.isNotEmpty;
    final String headerPillLabel = widget.trackedDays28 == 0
        ? 'Chưa có dữ liệu'
        : hasPartialTrackedWindow
        ? (hasFirstDate
              ? 'Từ ${widget.firstTrackedDateShort}'
              : 'Đã học ${widget.activeDays28} ngày')
        : 'Đã học ${widget.activeDays28}/28 ngày';

    const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return ProgressSurfaceCard(
      key: const Key('progressHeatmapCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Chuyên cần',
            icon: Icons.calendar_month_rounded,
            trailing: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: narrow ? 136 : 190),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: ProgressTonePill(
                  label: headerPillLabel,
                  tone: widget.trackedDays28 == 0
                      ? ProgressPillTone.neutral
                      : ProgressPillTone.emerald,
                ),
              ),
            ),
          ),
          if (hasPartialTrackedWindow) ...[
            const SizedBox(height: 6),
            Text(
              'Đã học ${widget.activeDays28} ngày · Có dữ liệu ${widget.trackedDays28} ngày',
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.3,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
          const SizedBox(height: 14),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: Text(
                      weekdays[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: designText(
                        12,
                        weight: FontWeight.w600,
                        color: ProgressPalette.inkSecondary,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (var r = 0; r < rowCount; r++) ...[
            if (r > 0) SizedBox(height: gap),
            Row(
              children: [
                for (var c = 0; c < 7; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(child: _buildSlot(r * 7 + c, idx, narrow)),
                ],
              ],
            ),
          ],
          const SizedBox(height: 12),
          const SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                key: Key('progressHeatmapLegendRow'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeatmapLegendItem(
                    label: 'Chưa có dữ liệu',
                    background: Color(0xFFF8FAFC),
                    borderColor: ProgressPalette.slateDashed,
                    dashed: true,
                  ),
                  SizedBox(width: 10),
                  _HeatmapLegendItem(
                    label: 'Không học',
                    background: ProgressPalette.slate50,
                    borderColor: Color(0xFFDCE3EC),
                  ),
                  SizedBox(width: 10),
                  _HeatmapLegendItem(
                    label: 'Có học',
                    background: ProgressPalette.emerald50,
                    borderColor: ProgressPalette.emerald200,
                  ),
                  SizedBox(width: 10),
                  _HeatmapLegendItem(
                    label: 'Đạt mục tiêu',
                    background: ProgressPalette.emerald700,
                    borderColor: Color(0xFF175B2E),
                  ),
                ],
              ),
            ),
          ),
          if (sel != null) ...[
            const SizedBox(height: 14),
            ProgressReadoutStrip(
              title:
                  '${sel.weekdayLabel}, ${sel.dateShort}${sel.isToday ? ' · Hôm nay' : ''}',
              subtitle: selSubtitle,
              metric: selMetric,
              metricColor: metricColor,
              footer: Row(
                children: [
                  Expanded(
                    child: _HeatmapNavButton(
                      key: const Key('progressHeatmapPrev'),
                      label: '‹ Ngày trước',
                      enabled: idx > 0,
                      onPressed: () => _step(-1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _HeatmapNavButton(
                      key: const Key('progressHeatmapNext'),
                      label: 'Ngày sau ›',
                      enabled: idx < widget.cells.length - 1,
                      onPressed: () => _step(1),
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

  Widget _buildSlot(int slot, int selectedIdx, bool narrow) {
    final int cellIndex = slot - widget.leadingSpacers;
    if (cellIndex < 0 || cellIndex >= widget.cells.length) {
      return const ExcludeSemantics(
        child: AspectRatio(aspectRatio: 1, child: SizedBox.shrink()),
      );
    }
    final cell = widget.cells[cellIndex];
    final bool isSelected = cellIndex == selectedIdx;
    final bool goalMet = cell.goalMet;
    final bool studied =
        !goalMet && (cell.minutes > 0 || cell.hasActivity || cell.lessons > 0);
    final bool untracked = !cell.measured && !studied && !goalMet;

    final Color bg = goalMet
        ? ProgressPalette.emerald700
        : studied
        ? ProgressPalette.emerald50
        : untracked
        ? const Color(0xFFF8FAFC)
        : ProgressPalette.slate50;
    final Color border = goalMet
        ? const Color(0xFF175B2E)
        : studied
        ? ProgressPalette.emerald200
        : untracked
        ? ProgressPalette.slateDashed
        : const Color(0xFFDCE3EC);
    final Color fg = goalMet
        ? ProgressPalette.white
        : studied
        ? ProgressPalette.emerald700
        : untracked
        ? const Color(0xFF94A3B8)
        : ProgressPalette.inkSecondary;

    final String stateLabel = goalMet
        ? 'Đạt mục tiêu'
        : studied
        ? 'Có học'
        : untracked
        ? 'Chưa có dữ liệu'
        : 'Không học';

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration cellAnimDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final double cellInset = 1.6;
    final double innerRadius = narrow ? 9.5 : 11.5;
    const double ringGap = -1.0;
    final double selectedStroke = narrow ? 3.8 : 4.5;
    final double todayStroke = narrow ? 2.8 : 3.3;

    Widget innerBox = AnimatedContainer(
      duration: cellAnimDur,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(innerRadius),
        border: untracked ? null : Border.all(color: border),
      ),
      child: Center(
        child: Transform.translate(
          offset: const Offset(0, -0.75),
          child: AnimatedDefaultTextStyle(
            duration: cellAnimDur,
            curve: Curves.easeOutCubic,
            style: designText(
              narrow ? 14.5 : 16.5,
              weight: FontWeight.w700,
              color: fg,
              height: 1.0,
            ),
            child: Text(
              '${cell.dayNum}',
              maxLines: 1,
              textAlign: TextAlign.center,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
                leadingDistribution: TextLeadingDistribution.even,
              ),
            ),
          ),
        ),
      ),
    );

    if (untracked) {
      innerBox = CustomPaint(
        foregroundPainter: _DashedRRectPainter(
          color: ProgressPalette.slateDashed,
          radius: innerRadius,
          dashWidth: 3.5,
          dashGap: 2.5,
        ),
        child: innerBox,
      );
    }

    final Color baseRing = cell.isToday
        ? ProgressPalette.amberAccent
        : ProgressPalette.ink.withValues(alpha: 0);
    Widget box = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isSelected ? 1.0 : 0.0),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: Padding(padding: EdgeInsets.all(cellInset), child: innerBox),
      builder: (context, t, child) {
        final Color ring = Color.lerp(baseRing, ProgressPalette.ink, t)!;
        final double stroke = cell.isToday
            ? lerpDouble(todayStroke, selectedStroke, t)!
            : selectedStroke;
        final double gapNow = cell.isToday ? ringGap : ringGap * t;
        final double pop = isSelected ? 1 + 0.06 * math.sin(math.pi * t) : 1.0;
        return CustomPaint(
          foregroundPainter: ring.a > 0.01
              ? _HeatmapRingPainter(
                  color: ring,
                  inset: cellInset,
                  innerRadius: innerRadius,
                  ringGap: gapNow,
                  strokeWidth: stroke,
                )
              : null,
          child: Transform.scale(scale: pop, child: child),
        );
      },
    );

    if (!reduceMotion) {
      final int row = slot ~/ 7;
      final int col = slot % 7;
      final double start = (row * 0.08 + col * 0.02).clamp(0.0, 0.52);
      final Animation<double> wave = CurvedAnimation(
        parent: _entranceCtrl,
        curve: Interval(start, 1.0, curve: kProgressSpringCurve),
      );
      box = FadeTransition(
        opacity: wave,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(wave),
          child: box,
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 1,
      child: Semantics(
        button: true,
        selected: isSelected,
        label:
            '${cell.weekdayLabel} ${cell.dateShort}: $stateLabel${!cell.measured ? '' : ', ${cell.minutes} phút'}',
        child: GestureDetector(
          key: ValueKey('heatmapCell_$cellIndex'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selectedIdx = cellIndex),
          child: box,
        ),
      ),
    );
  }
}

class _HeatmapRingPainter extends CustomPainter {
  const _HeatmapRingPainter({
    required this.color,
    required this.inset,
    required this.innerRadius,
    required this.ringGap,
    required this.strokeWidth,
  });

  final Color color;
  final double inset;
  final double innerRadius;
  final double ringGap;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a <= 0) return;
    final Rect innerRect = (Offset.zero & size).deflate(inset);
    final double offset = ringGap + strokeWidth / 2;
    final RRect ringRRect = RRect.fromRectAndRadius(
      innerRect.inflate(offset),
      Radius.circular(math.max(4.0, innerRadius + offset)),
    );
    canvas.drawRRect(
      ringRRect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _HeatmapRingPainter oldDelegate) =>
      color != oldDelegate.color ||
      inset != oldDelegate.inset ||
      innerRadius != oldDelegate.innerRadius ||
      ringGap != oldDelegate.ringGap ||
      strokeWidth != oldDelegate.strokeWidth;
}

class _HeatmapLegendItem extends StatelessWidget {
  const _HeatmapLegendItem({
    required this.label,
    required this.background,
    required this.borderColor,
    this.dashed = false,
  });

  final String label;
  final Color background;
  final Color borderColor;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    Widget swatch = Container(
      width: 12,
      height: 12,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(3.5),
        border: dashed ? null : Border.all(color: borderColor),
      ),
    );
    if (dashed) {
      swatch = CustomPaint(
        foregroundPainter: _DashedRRectPainter(
          color: borderColor,
          radius: 3.5,
          dashWidth: 2.5,
          dashGap: 2,
        ),
        child: swatch,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 4),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: designText(
            11.5,
            weight: FontWeight.w500,
            color: ProgressPalette.inkSecondary,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _HeatmapNavButton extends StatelessWidget {
  const _HeatmapNavButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ProgressPressScale(
      enabled: enabled,
      child: Material(
        color: ProgressPalette.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedOpacity(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 160),
            opacity: enabled ? 1.0 : 0.45,
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ProgressPalette.slate200),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: designText(
                  13,
                  weight: FontWeight.w700,
                  color: ProgressPalette.ink,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// CHART 3: 5-SKILL PENTAGON RADAR (SCORED SKILLS) + SEPARATED VOCAB SRS BLOCK
// =============================================================================

class ProgressSkillsCard extends StatefulWidget {
  const ProgressSkillsCard({
    super.key,
    required this.skills,
    required this.targetCefr,
    this.recommendedReadingLabel,
    this.onPracticeSkill,
  });

  final List<ProgressSkillStat> skills;
  final String targetCefr;
  final String? recommendedReadingLabel;
  final ValueChanged<String>? onPracticeSkill;

  @override
  State<ProgressSkillsCard> createState() => _ProgressSkillsCardState();
}

class _ProgressSkillsCardState extends State<ProgressSkillsCard>
    with SingleTickerProviderStateMixin {
  int _selectedIdx = 0;
  bool _vocabSelected = false;
  bool _showRadarInfo = false;

  late final AnimationController _detailCtrl;

  @override
  void initState() {
    super.initState();
    _detailCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      value: 1.0,
    );
  }

  void _selectSkillIndex(int index) {
    final bool changed = _selectedIdx != index || _vocabSelected;
    if (!changed) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _selectedIdx = index;
      _vocabSelected = false;
    });
    if (reduceMotion) {
      _detailCtrl.value = 1.0;
    } else {
      _detailCtrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _detailCtrl.dispose();
    super.dispose();
  }

  (List<ProgressSkillStat> scored, ProgressSkillStat? vocab) _partitionSkills(
    List<ProgressSkillStat> skills,
  ) {
    final scored = <ProgressSkillStat>[];
    ProgressSkillStat? vocab;
    for (final s in skills) {
      if (s.isVocabularySrs) {
        vocab ??= s;
      } else {
        scored.add(s);
      }
    }
    return (scored, vocab);
  }

  @override
  void didUpdateWidget(covariant ProgressSkillsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final (scored, vocab) = _partitionSkills(widget.skills);
    if (scored.isEmpty) {
      _selectedIdx = 0;
    } else if (_selectedIdx >= scored.length) {
      _selectedIdx = 0;
    }
    if (vocab == null) {
      _vocabSelected = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (scoredSkills, vocabSkill) = _partitionSkills(widget.skills);
    final int practicedScoredCount = scoredSkills
        .where((s) => s.hasData)
        .length;
    final bool allFiveReady =
        scoredSkills.length == 5 && practicedScoredCount == 5;
    final int selIdx = scoredSkills.isEmpty
        ? 0
        : _selectedIdx.clamp(0, scoredSkills.length - 1);
    final ProgressSkillStat? sel = scoredSkills.isEmpty
        ? null
        : scoredSkills[selIdx];

    final Widget headerTrailing = (allFiveReady && sel != null)
        ? Semantics(
            button: true,
            toggled: _showRadarInfo,
            label: 'Giải thích cách đọc biểu đồ Radar',
            child: Material(
              color: _showRadarInfo
                  ? ProgressPalette.petrol
                  : ProgressPalette.petrolBg,
              shape: const StadiumBorder(
                side: BorderSide(color: ProgressPalette.petrolBorder),
              ),
              child: InkWell(
                key: const Key('progressRadarInfoBtn'),
                customBorder: const StadiumBorder(),
                onTap: () => setState(() => _showRadarInfo = !_showRadarInfo),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: _showRadarInfo
                              ? ProgressPalette.white
                              : ProgressPalette.petrolInk,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Giải thích',
                          maxLines: 1,
                          softWrap: false,
                          style: designText(
                            12,
                            weight: FontWeight.w700,
                            color: _showRadarInfo
                                ? ProgressPalette.white
                                : ProgressPalette.petrolInk,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        : ProgressTonePill(
            label: '$practicedScoredCount/${scoredSkills.length} kỹ năng',
            tone: ProgressPillTone.neutral,
          );

    return ProgressSurfaceCard(
      key: const Key('progressSkillsCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Kỹ năng',
            icon: Icons.radar_rounded,
            trailing: headerTrailing,
          ),
          if (allFiveReady && sel != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 4,
                      decoration: BoxDecoration(
                        color: ProgressPalette.emerald700,
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Hiện tại',
                      style: designText(
                        12.5,
                        weight: FontWeight.w600,
                        color: ProgressPalette.inkSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 2,
                      child: CustomPaint(
                        painter: _MiniDashLinePainter(
                          color: ProgressPalette.amberAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mục tiêu ${scoredSkills.first.targetScore}%',
                      style: designText(
                        12.5,
                        weight: FontWeight.w600,
                        color: ProgressPalette.inkSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            ProgressAnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _showRadarInfo
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        key: const Key('progressRadarInfoBox'),
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                        decoration: BoxDecoration(
                          color: ProgressPalette.petrolBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ProgressPalette.petrolBorder,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'Cách đọc biểu đồ: Điểm mỗi trục là trung bình các bài đã làm trong ứng dụng. Mốc ${scoredSkills.first.targetScore}% là mục tiêu luyện tập nội bộ · không đồng nghĩa đạt chuẩn ${widget.targetCefr}.',
                                style: designText(
                                  12.5,
                                  weight: FontWeight.w500,
                                  color: ProgressPalette.petrolInk,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Đóng giải thích biểu đồ',
                              child: Material(
                                color: Colors.transparent,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  key: const Key('progressRadarInfoClose'),
                                  customBorder: const CircleBorder(),
                                  onTap: () =>
                                      setState(() => _showRadarInfo = false),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                      color: ProgressPalette.petrolInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            _SkillsRadarInteractiveChart(
              skills: scoredSkills,
              selectedIndex: selIdx,
              onSelect: _selectSkillIndex,
            ),
            const SizedBox(height: 12),
            _buildCompactRadarDetailCard(sel),
          ] else if (sel != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: ProgressPalette.slate25,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ProgressPalette.slate100),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mở biểu đồ Radar khi đủ 5 kỹ năng có điểm',
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    12,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < scoredSkills.length; i++) ...[
              if (i > 0) const SizedBox(height: 9),
              _buildHonestSkillRow(
                scoredSkills[i],
                i,
                !_vocabSelected && i == selIdx,
              ),
            ],
            const SizedBox(height: 14),
            _buildCompactActionStrip(sel),
          ],
          if (vocabSkill != null) ...[
            const SizedBox(height: 16),
            _buildVocabSeparatedSection(vocabSkill),
          ],
        ],
      ),
    );
  }

  Widget _buildVocabSeparatedSection(ProgressSkillStat vocab) {
    final pal = progressSkillThemeFor(vocab.skillKey, metGoal: vocab.metTarget);
    final bool hasData = vocab.hasData;
    final bool practicedNoScore = vocab.isPracticedWithoutScore;
    final bool activeVisual = hasData || practicedNoScore;
    final int score = (vocab.score ?? 0).clamp(0, 100);
    final String countMeta = vocab.countLabel ?? '${vocab.attemptsCount} từ';

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Column(
      key: const Key('progressVocabSeparatedSection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, thickness: 1, color: ProgressPalette.slate100),
        const SizedBox(height: 14),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const ValueKey('progressSkillRow_VOCABULARY'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _vocabSelected = !_vocabSelected),
            child: AnimatedContainer(
              duration: animDur,
              curve: Curves.easeOutCubic,
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _vocabSelected ? pal.cardTint : ProgressPalette.slate25,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _vocabSelected
                      ? pal.stripe
                      : activeVisual
                      ? pal.badgeBorder
                      : ProgressPalette.slate200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: activeVisual
                              ? pal.iconBg
                              : ProgressPalette.slate50,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          pal.icon,
                          size: 21,
                          color: activeVisual
                              ? pal.accent
                              : ProgressPalette.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ghi nhớ từ vựng',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designHeading(
                                14.5,
                                color: ProgressPalette.ink,
                                height: 1.2,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              activeVisual
                                  ? 'Tiến độ SRS · $countMeta'
                                  : 'Ôn tập theo hệ thống SRS',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                12,
                                weight: FontWeight.w500,
                                color: ProgressPalette.inkSecondary,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (hasData)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: ProgressTonePill(
                              label: vocab.formattedScore,
                              backgroundColor: ProgressPalette.white,
                              borderColor: pal.badgeBorder,
                              textColor: pal.accent,
                            ),
                          ),
                        )
                      else if (practicedNoScore)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 168),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: ProgressTonePill(
                              label: 'Đã luyện · Chưa có điểm',
                              tone: ProgressPillTone.emerald,
                            ),
                          ),
                        )
                      else
                        const ProgressTonePill(
                          label: 'Chưa luyện',
                          tone: ProgressPillTone.neutral,
                        ),
                    ],
                  ),
                  if (hasData) ...[
                    const SizedBox(height: 11),
                    ProgressAnimatedBar(
                      value: score / 100.0,
                      minHeight: 7,
                      backgroundColor: pal.trackBg,
                      color: pal.stripe,
                    ),
                  ],
                  ProgressAnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    child: AnimatedSwitcher(
                      duration: animDur,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _vocabSelected
                          ? Padding(
                              key: const ValueKey('vocabExpandedStrip'),
                              padding: const EdgeInsets.only(top: 11),
                              child: Column(
                                children: [
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: pal.badgeBorder.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          hasData
                                              ? 'Từ vựng · $score% đã thuộc'
                                              : 'Từ vựng · Chưa ôn tập',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: designText(
                                            12.5,
                                            weight: FontWeight.w600,
                                            color: ProgressPalette.inkSecondary,
                                            height: 1.25,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ProgressActionPillButton(
                                        label: '${vocab.ctaLabel} →',
                                        elevatedOutline: true,
                                        onPressed:
                                            widget.onPracticeSkill == null
                                            ? null
                                            : () => widget.onPracticeSkill!(
                                                'VOCABULARY',
                                              ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(
                              key: ValueKey('vocabCollapsedStrip'),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactRadarDetailCard(ProgressSkillStat sel) {
    final pal = progressSkillThemeFor(
      sel.skillKey,
      metGoal: sel.metTarget,
      score: sel.hasData ? sel.score : null,
    );
    final int score = (sel.score ?? 0).clamp(0, 100);
    final String pillText = sel.isVocabularySrs
        ? 'SRS · Đã thuộc $score%'
        : (sel.skillKey == 'WRITING' || sel.skillKey == 'SPEAKING')
        ? 'Đã chấm ${sel.attemptsCount} bài'
        : 'Gợi ý luyện ${sel.adaptiveLabel ?? (sel.cefr ?? widget.targetCefr)}';
    final String countText =
        sel.countLabel ??
        (sel.isVocabularySrs
            ? '${sel.attemptsCount} từ đã ôn'
            : '${sel.attemptsCount} bài đã làm');
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget headerContent = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AnimatedContainer(
          key: const Key('progressSkillDetailIcon'),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: pal.iconBg,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(pal.icon, size: 24, color: pal.accent),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pal.fullName,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: designHeading(
                  15,
                  color: ProgressPalette.ink,
                  height: 1.2,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ProgressTonePill(
                      key: sel.skillKey == 'READING'
                          ? const Key('progressRecommendedLevel')
                          : null,
                      label: pillText,
                      backgroundColor: ProgressPalette.white,
                      borderColor: pal.badgeBorder,
                      textColor: pal.accent,
                    ),
                  ),
                  if (sel.isLowSample)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ProgressTonePill(
                        label: 'Ít dữ liệu · ${sel.attemptsCount}/3 bài',
                        tone: ProgressPillTone.warn,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              sel.formattedScore,
              maxLines: 1,
              softWrap: false,
              style:
                  designHeading(
                    sel.isVocabularySrs ? 16 : 22,
                    color: pal.accent,
                    height: 1.05,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ),
      ],
    );

    return AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: pal.cardTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.badgeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reduceMotion)
            headerContent
          else
            AnimatedBuilder(
              animation: _detailCtrl,
              builder: (context, child) {
                final double t = Curves.easeOutCubic.transform(
                  _detailCtrl.value,
                );
                return Opacity(
                  opacity: 0.35 + 0.65 * t,
                  child: Transform.translate(
                    offset: Offset(0, 4.0 * (1.0 - t)),
                    child: child,
                  ),
                );
              },
              child: headerContent,
            ),
          const SizedBox(height: 11),
          LayoutBuilder(
            builder: (context, constraints) {
              final double w = constraints.maxWidth;
              final double midX = (w * 0.50 - 2.0).clamp(
                0.0,
                math.max(0.0, w - 4.0),
              );
              final double targetX =
                  (w * (sel.targetScore.clamp(0, 100) / 100.0) - 2.0).clamp(
                    0.0,
                    math.max(0.0, w - 4.0),
                  );
              Widget buildTick(Key tickKey, double left) => Positioned(
                key: tickKey,
                left: left,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 4,
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: ProgressPalette.white.withValues(alpha: 0.92),
                    borderRadius: AppRadius.pill,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ProgressPalette.inkSecondary.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 14,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      clipBehavior: Clip.none,
                      children: [
                        ProgressAnimatedBar(
                          value: score / 100.0,
                          minHeight: 8,
                          backgroundColor: pal.trackBg,
                          color: pal.stripe,
                        ),
                        if (!sel.isVocabularySrs)
                          buildTick(const Key('progressSkillTick50'), midX),
                        buildTick(const Key('progressSkillTick80'), targetX),
                      ],
                    ),
                  ),
                  if (!sel.isVocabularySrs) ...[
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 13,
                      width: w,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: (w * 0.50 - 10).clamp(
                              0.0,
                              math.max(0.0, w - 20),
                            ),
                            child: Text(
                              '50',
                              style:
                                  designText(
                                    10.5,
                                    weight: FontWeight.w700,
                                    color: ProgressPalette.inkTertiary,
                                    height: 1.1,
                                  ).copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          Positioned(
                            left:
                                (w * (sel.targetScore.clamp(0, 100) / 100.0) -
                                        10)
                                    .clamp(0.0, math.max(0.0, w - 20)),
                            child: Text(
                              '${sel.targetScore}',
                              style:
                                  designText(
                                    10.5,
                                    weight: FontWeight.w700,
                                    color: ProgressPalette.inkSecondary,
                                    height: 1.1,
                                  ).copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  countText,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12.5,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ProgressActionPillButton(
                key: const Key('progressSkillPracticeBtn'),
                label: '${sel.ctaLabel} →',
                elevatedOutline: true,
                onPressed: widget.onPracticeSkill == null
                    ? null
                    : () => widget.onPracticeSkill!(sel.skillKey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHonestSkillRow(
    ProgressSkillStat item,
    int index,
    bool selected,
  ) {
    final pal = progressSkillThemeFor(
      item.skillKey,
      metGoal: item.metTarget,
      score: item.hasData ? item.score : null,
    );
    final bool hasData = item.hasData;
    final bool practicedNoScore = item.isPracticedWithoutScore;
    final bool activeVisual = hasData || practicedNoScore;
    final int score = (item.score ?? 0).clamp(0, 100);
    final String countMeta = item.countLabel ?? '${item.attemptsCount} bài';
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        key: ValueKey('progressSkillRow_${item.skillKey}'),
        borderRadius: AppRadius.cardSm,
        onTap: () => _selectSkillIndex(index),
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? pal.cardTint : ProgressPalette.white,
            borderRadius: AppRadius.cardSm,
            border: Border.all(
              color: selected ? pal.stripe : ProgressPalette.slate100,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: activeVisual
                          ? pal.iconBg
                          : ProgressPalette.slate50,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      pal.icon,
                      size: 14,
                      color: activeVisual
                          ? pal.accent
                          : ProgressPalette.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            pal.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              14,
                              color: ProgressPalette.ink,
                              height: 1.2,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (activeVisual) ...[
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '· $countMeta',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                12,
                                color: ProgressPalette.inkTertiary,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasData)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          item.formattedScore,
                          maxLines: 1,
                          softWrap: false,
                          style:
                              designHeading(
                                item.isVocabularySrs ? 13.5 : 16,
                                color: pal.accent,
                                height: 1.15,
                              ).copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    )
                  else if (practicedNoScore)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 168),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: ProgressTonePill(
                          label: 'Đã luyện · Chưa có điểm',
                          tone: ProgressPillTone.emerald,
                        ),
                      ),
                    )
                  else
                    const ProgressTonePill(
                      label: 'Chưa luyện',
                      tone: ProgressPillTone.neutral,
                    ),
                ],
              ),
              if (hasData) ...[
                const SizedBox(height: 6),
                ProgressAnimatedBar(
                  value: score / 100.0,
                  minHeight: 7,
                  backgroundColor: pal.trackBg,
                  color: pal.stripe,
                ),
                if (item.isLowSample) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ProgressTonePill(
                        label: 'Ít dữ liệu · ${item.attemptsCount} bài',
                        tone: ProgressPillTone.warn,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactActionStrip(ProgressSkillStat sel) {
    final pal = progressSkillThemeFor(sel.skillKey);
    final String leftText;
    if (sel.isVocabularySrs) {
      leftText = sel.hasData
          ? 'Từ vựng · ${(sel.score ?? 0).clamp(0, 100)}% đã thuộc'
          : 'Từ vựng · Chưa ôn tập';
    } else if (sel.isPracticedWithoutScore) {
      leftText = '${pal.label} · Đã luyện · Chưa có điểm';
    } else if (!sel.hasData) {
      leftText = '${pal.label} · Chưa luyện';
    } else if (sel.skillKey == 'WRITING' || sel.skillKey == 'SPEAKING') {
      leftText = sel.isLowSample
          ? '${pal.label} · Ít dữ liệu (${sel.attemptsCount}/3 bài)'
          : '${pal.label} · Đã chấm ${sel.attemptsCount} bài';
    } else {
      final String levelLabel =
          sel.adaptiveLabel ?? (sel.cefr ?? widget.targetCefr);
      leftText = sel.isLowSample
          ? '${pal.label} · Gợi ý luyện $levelLabel · Ít dữ liệu'
          : '${pal.label} · Gợi ý luyện $levelLabel';
    }
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget stripRow = Row(
      children: [
        Expanded(
          child: Text(
            leftText,
            key: sel.skillKey == 'READING'
                ? const Key('progressRecommendedLevel')
                : null,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: designHeading(
              13.5,
              color: ProgressPalette.ink,
              height: 1.25,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        ProgressActionPillButton(
          label: '${sel.ctaLabel} →',
          elevatedOutline: true,
          onPressed: widget.onPracticeSkill == null
              ? null
              : () => widget.onPracticeSkill!(sel.skillKey),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: ProgressPalette.slate25,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: ProgressPalette.slate100),
      ),
      child: reduceMotion
          ? stripRow
          : AnimatedBuilder(
              animation: _detailCtrl,
              builder: (context, child) {
                final double t = Curves.easeOutCubic.transform(
                  _detailCtrl.value,
                );
                return Opacity(
                  opacity: 0.4 + 0.6 * t,
                  child: Transform.translate(
                    offset: Offset(0, 3.0 * (1.0 - t)),
                    child: child,
                  ),
                );
              },
              child: stripRow,
            ),
    );
  }
}

class _SkillsRadarInteractiveChart extends StatefulWidget {
  const _SkillsRadarInteractiveChart({
    required this.skills,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<ProgressSkillStat> skills;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  State<_SkillsRadarInteractiveChart> createState() =>
      _SkillsRadarInteractiveChartState();
}

class _SkillsRadarInteractiveChartState
    extends State<_SkillsRadarInteractiveChart>
    with TickerProviderStateMixin {
  static const List<double> _anglesDeg = [-90, -18, 54, 126, -162];

  bool _started = false;
  late int _prevSelectedIndex = widget.selectedIndex;
  late List<double> _prevRatios = _extractRatios(widget.skills);
  late List<double> _targetRatios = _extractRatios(widget.skills);

  late final AnimationController _revealCtrl;
  late final AnimationController _selectCtrl;
  late final AnimationController _morphCtrl;
  late final Listenable _painterRepaint;

  @override
  void initState() {
    super.initState();
    _revealCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _selectCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _morphCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      value: 1.0,
    );
    _painterRepaint = Listenable.merge([_revealCtrl, _selectCtrl, _morphCtrl]);
  }

  static List<double> _extractRatios(List<ProgressSkillStat> list) => [
    for (var i = 0; i < list.length && i < 5; i++)
      ((list[i].score ?? 0) / 100.0).clamp(0.0, 1.0),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _revealCtrl.value = 1.0;
      } else {
        _revealCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _revealCtrl.value = 1.0;
      _selectCtrl.value = 1.0;
      _morphCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant _SkillsRadarInteractiveChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _prevSelectedIndex = oldWidget.selectedIndex;
      if (reduceMotion) {
        _selectCtrl.value = 1.0;
      } else {
        _selectCtrl.forward(from: 0.0);
      }
    }
    final nextRatios = _extractRatios(widget.skills);
    bool ratiosChanged = nextRatios.length != _targetRatios.length;
    if (!ratiosChanged) {
      for (var i = 0; i < nextRatios.length; i++) {
        if ((nextRatios[i] - _targetRatios[i]).abs() > 0.001) {
          ratiosChanged = true;
          break;
        }
      }
    }
    if (ratiosChanged) {
      final double curT = kProgressSpringCurve.transform(_morphCtrl.value);
      _prevRatios = [
        for (var i = 0; i < nextRatios.length; i++)
          i < _prevRatios.length && i < _targetRatios.length
              ? _prevRatios[i] + (_targetRatios[i] - _prevRatios[i]) * curT
              : nextRatios[i],
      ];
      _targetRatios = nextRatios;
      if (reduceMotion) {
        _morphCtrl.value = 1.0;
      } else {
        _morphCtrl.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _revealCtrl.dispose();
    _selectCtrl.dispose();
    _morphCtrl.dispose();
    super.dispose();
  }

  void _handleRadarTap(Offset localPos, Offset center, double radius) {
    final double dx = localPos.dx - center.dx;
    final double dy = localPos.dy - center.dy;
    final double dist = math.sqrt(dx * dx + dy * dy);
    if (dist > radius + 28) return;

    int? nearestVertexIdx;
    double nearestVertexDist = 26.0;
    for (var i = 0; i < widget.skills.length && i < _anglesDeg.length; i++) {
      final double ratio = ((widget.skills[i].score ?? 0) / 100.0).clamp(
        0.0,
        1.0,
      );
      final double rad = _anglesDeg[i] * math.pi / 180;
      final Offset vx = Offset(
        center.dx + radius * ratio * math.cos(rad),
        center.dy + radius * ratio * math.sin(rad),
      );
      final double d = (localPos - vx).distance;
      if (d < nearestVertexDist) {
        nearestVertexDist = d;
        nearestVertexIdx = i;
      }
    }
    if (nearestVertexIdx != null) {
      widget.onSelect(nearestVertexIdx);
      return;
    }

    if (dist < 1) {
      widget.onSelect(0);
      return;
    }
    final double tapDeg = math.atan2(dy, dx) * 180 / math.pi;
    int bestIdx = 0;
    double bestDiff = 360.0;
    for (var i = 0; i < widget.skills.length && i < _anglesDeg.length; i++) {
      double diff = (tapDeg - _anglesDeg[i]).abs() % 360.0;
      if (diff > 180.0) diff = 360.0 - diff;
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    widget.onSelect(bestIdx);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration chipAnimDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final skills = widget.skills;
    final selectedIndex = widget.selectedIndex;
    const double height = 278;
    const double chipH = 44;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;
          final double chipW = math.min(98.0, math.max(74.0, width * 0.285));
          final double maxRByWidth =
              (width - chipW * 2 - 14.0) / (2 * 0.9510565);
          final double radius = math.min(76.0, math.max(46.0, maxRByWidth));
          final double totalVisualH =
              chipH + 12.0 + radius * 1.809017 + 12.0 + chipH;
          final double topY = math.max(2.0, (height - totalVisualH) / 2);
          final Offset center = Offset(width / 2, topY + chipH + 12.0 + radius);

          Offset vertexAt(int idx, double ratio) {
            final rad = _anglesDeg[idx] * math.pi / 180;
            return Offset(
              center.dx + radius * ratio * math.cos(rad),
              center.dy + radius * ratio * math.sin(rad),
            );
          }

          ({double left, double top}) chipOriginFor(int idx) {
            final Offset outer = vertexAt(idx, 1.0);
            final double maxLeft = math.max(0.0, width - chipW);
            final double maxTop = math.max(0.0, height - chipH);
            switch (idx) {
              case 0:
                return (
                  left: (center.dx - chipW / 2).clamp(0.0, maxLeft),
                  top: (outer.dy - 12.0 - chipH).clamp(0.0, maxTop),
                );
              case 1:
                return (
                  left: (outer.dx + 7.0).clamp(0.0, maxLeft),
                  top: (outer.dy - chipH / 2).clamp(0.0, maxTop),
                );
              case 2:
                final double minRightLeft = math.min(maxLeft, center.dx + 6.0);
                return (
                  left: (outer.dx - chipW / 2).clamp(minRightLeft, maxLeft),
                  top: (outer.dy + 12.0).clamp(0.0, maxTop),
                );
              case 3:
                final double maxLeftCol = math.max(
                  0.0,
                  center.dx - 6.0 - chipW,
                );
                return (
                  left: (outer.dx - chipW / 2).clamp(0.0, maxLeftCol),
                  top: (outer.dy + 12.0).clamp(0.0, maxTop),
                );
              case 4:
              default:
                return (
                  left: (outer.dx - 7.0 - chipW).clamp(0.0, maxLeft),
                  top: (outer.dy - chipH / 2).clamp(0.0, maxTop),
                );
            }
          }

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: (details) =>
                      _handleRadarTap(details.localPosition, center, radius),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _SkillsRadarPainter(
                        skills: skills,
                        selectedIndex: selectedIndex,
                        prevSelectedIndex: _prevSelectedIndex,
                        prevRatios: _prevRatios,
                        targetRatios: _targetRatios,
                        center: center,
                        radius: radius,
                        revealAnimation: _revealCtrl,
                        selectAnimation: _selectCtrl,
                        morphAnimation: _morphCtrl,
                        repaint: _painterRepaint,
                      ),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < skills.length && i < _anglesDeg.length; i++)
                () {
                  final double sRatio = ((skills[i].score ?? 0) / 100.0).clamp(
                    0.0,
                    1.0,
                  );
                  final Offset pt = vertexAt(i, sRatio);
                  final pal = progressSkillThemeFor(
                    skills[i].skillKey,
                    metGoal: skills[i].metTarget,
                    score: skills[i].hasData ? skills[i].score : null,
                  );
                  return Positioned(
                    left: (pt.dx - 24).clamp(0.0, math.max(0.0, width - 48)),
                    top: (pt.dy - 24).clamp(0.0, height - 48),
                    width: 48,
                    height: 48,
                    child: Semantics(
                      button: true,
                      selected: i == selectedIndex,
                      label: '${pal.label}: ${skills[i].score ?? 0}%',
                      child: GestureDetector(
                        key: ValueKey('radarVertex_${skills[i].skillKey}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => widget.onSelect(i),
                      ),
                    ),
                  );
                }(),
              for (var i = 0; i < skills.length && i < _anglesDeg.length; i++)
                () {
                  final skill = skills[i];
                  final pal = progressSkillThemeFor(
                    skill.skillKey,
                    metGoal: skill.metTarget,
                    score: skill.hasData ? skill.score : null,
                  );
                  final bool isSel = i == selectedIndex;
                  final int score = (skill.score ?? 0).clamp(0, 100);
                  final pos = chipOriginFor(i);
                  return Positioned(
                    left: pos.left,
                    top: pos.top,
                    width: chipW,
                    height: chipH,
                    child: Semantics(
                      button: true,
                      selected: isSel,
                      label:
                          '${pal.label}: $score%${skill.isLowSample ? ', ít dữ liệu' : ''}',
                      child: AnimatedScale(
                        scale: isSel ? 1.04 : 1.0,
                        duration: chipAnimDur,
                        curve: kProgressSpringCurve,
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            key: ValueKey('radarLabel_${skill.skillKey}'),
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => widget.onSelect(i),
                            child: AnimatedContainer(
                              duration: chipAnimDur,
                              curve: Curves.easeOutCubic,
                              constraints: const BoxConstraints(minHeight: 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isSel
                                    ? pal.cardTint
                                    : ProgressPalette.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSel
                                      ? pal.stripe
                                      : ProgressPalette.slate200,
                                  width: isSel ? 1.4 : 1.0,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: AnimatedDefaultTextStyle(
                                      duration: chipAnimDur,
                                      curve: Curves.easeOutCubic,
                                      style: designText(
                                        12.5,
                                        weight: FontWeight.w700,
                                        color: isSel
                                            ? pal.accent
                                            : ProgressPalette.ink,
                                        height: 1.15,
                                      ),
                                      child: Text(
                                        pal.label,
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 1.5),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: pal.stripe,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '$score%',
                                          maxLines: 1,
                                          softWrap: false,
                                          style:
                                              designText(
                                                12,
                                                weight: FontWeight.w700,
                                                color: pal.accent,
                                                height: 1.15,
                                              ).copyWith(
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          );
        },
      ),
    );
  }
}

class _SkillsRadarPainter extends CustomPainter {
  const _SkillsRadarPainter({
    required this.skills,
    required this.selectedIndex,
    required this.prevSelectedIndex,
    required this.prevRatios,
    required this.targetRatios,
    required this.center,
    required this.radius,
    required this.revealAnimation,
    required this.selectAnimation,
    required this.morphAnimation,
    super.repaint,
  });

  final List<ProgressSkillStat> skills;
  final int selectedIndex;
  final int prevSelectedIndex;
  final List<double> prevRatios;
  final List<double> targetRatios;
  final Offset center;
  final double radius;
  final Animation<double> revealAnimation;
  final Animation<double> selectAnimation;
  final Animation<double> morphAnimation;

  static const List<double> _anglesDeg = [-90, -18, 54, 126, -162];

  Offset _pt(int idx, double r) {
    final rad = _anglesDeg[idx] * math.pi / 180;
    return Offset(center.dx + r * math.cos(rad), center.dy + r * math.sin(rad));
  }

  Path _pentagonPath(double ratio) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final p = _pt(i, radius * ratio);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (skills.length != 5) return;

    final double revealT = kProgressSpringCurve.transform(
      revealAnimation.value.clamp(0.0, 1.0),
    );
    final double selT = Curves.easeOutCubic.transform(
      selectAnimation.value.clamp(0.0, 1.0),
    );
    final double morphT = kProgressSpringCurve.transform(
      morphAnimation.value.clamp(0.0, 1.0),
    );

    // 4 Concentric Pentagon Rings (100%, 75%, 50%, 25%) for true 0–100% reading
    const rings = [
      (1.0, ProgressPalette.slate25, ProgressPalette.slate200, 1.2),
      (0.75, ProgressPalette.white, ProgressPalette.slate200, 1.0),
      (0.50, Color(0xFFFAFCFE), ProgressPalette.slate100, 1.0),
      (0.25, ProgressPalette.white, ProgressPalette.slate100, 1.0),
    ];
    for (final (ratio, fill, stroke, sw) in rings) {
      final path = _pentagonPath(ratio);
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw,
      );
    }

    // 5 Spokes (with smooth semantic highlight on the selected axis)
    for (var i = 0; i < 5; i++) {
      final bool isSel = i == selectedIndex;
      final bool wasSel =
          i == prevSelectedIndex && prevSelectedIndex != selectedIndex;
      final double axisW = isSel
          ? selT
          : wasSel
          ? (1.0 - selT)
          : 0.0;
      final Color activeAxisColor = progressSkillThemeFor(
        skills[i].skillKey,
        metGoal: skills[i].metTarget,
        score: skills[i].hasData ? skills[i].score : null,
      ).stripe;
      final Color spokeColor =
          Color.lerp(
            ProgressPalette.slate100,
            activeAxisColor.withValues(alpha: 0.72),
            axisW,
          ) ??
          ProgressPalette.slate100;
      canvas.drawLine(
        center,
        _pt(i, radius),
        Paint()
          ..color = spokeColor
          ..strokeWidth = 1.0 + 0.8 * axisW,
      );
    }

    // Target dashed polygon (Editorial Amber 80% target line)
    final double targetScale = 0.25 + 0.75 * revealT;
    final targetPts = <Offset>[
      for (var i = 0; i < 5; i++)
        _pt(
          i,
          radius *
              (skills[i].targetScore / 100.0).clamp(0.0, 1.0) *
              targetScale,
        ),
    ];
    final targetPaint = Paint()
      ..color = ProgressPalette.amberAccent.withValues(alpha: 0.9 * revealT)
      ..strokeWidth = 1.6;
    for (var i = 0; i < 5; i++) {
      _drawDashedLine(
        canvas,
        targetPts[i],
        targetPts[(i + 1) % 5],
        targetPaint,
        dash: 4,
        gap: 3,
      );
    }

    // Score filled polygon (true 0–100% scale, NO artificial 15% floor)
    final scorePts = <Offset>[
      for (var i = 0; i < 5; i++)
        () {
          final double baseR = i < prevRatios.length && i < targetRatios.length
              ? prevRatios[i] + (targetRatios[i] - prevRatios[i]) * morphT
              : ((skills[i].score ?? 0) / 100.0).clamp(0.0, 1.0);
          return _pt(i, radius * baseR * revealT);
        }(),
    ];
    final scorePath = Path();
    for (var i = 0; i < 5; i++) {
      if (i == 0) {
        scorePath.moveTo(scorePts[i].dx, scorePts[i].dy);
      } else {
        scorePath.lineTo(scorePts[i].dx, scorePts[i].dy);
      }
    }
    scorePath.close();

    canvas.drawPath(
      scorePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0x4D59B070).withValues(alpha: 0.30 * revealT),
            const Color(0x241E713B).withValues(alpha: 0.14 * revealT),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawPath(
      scorePath,
      Paint()
        ..color = ProgressPalette.emerald700.withValues(alpha: revealT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );

    // 5 Vertex Dots (semantic skill colors; low-sample keeps warningRing stroke)
    final double dotScale = ((revealT - 0.15) / 0.85).clamp(0.0, 1.0);
    for (var i = 0; i < 5; i++) {
      final bool isSel = i == selectedIndex;
      final bool wasSel =
          i == prevSelectedIndex && prevSelectedIndex != selectedIndex;
      final double selWeight = isSel
          ? selT
          : wasSel
          ? (1.0 - selT)
          : 0.0;
      final Color skillColor = progressSkillThemeFor(
        skills[i].skillKey,
        metGoal: skills[i].metTarget,
        score: skills[i].hasData ? skills[i].score : null,
      ).stripe;
      final Offset sp = scorePts[i];
      if (selWeight > 0.01 && dotScale > 0.01) {
        canvas.drawCircle(
          sp,
          (6.5 + 6.0 * selWeight) * dotScale,
          Paint()
            ..color = skillColor.withValues(alpha: 0.24 * selWeight * dotScale),
        );
      }
      final double dotR = (5.0 + 1.5 * selWeight) * dotScale;
      if (dotR <= 0.2) continue;
      final Color fillC =
          Color.lerp(ProgressPalette.white, skillColor, selWeight) ??
          ProgressPalette.white;
      final Color strokeC =
          Color.lerp(skillColor, ProgressPalette.white, selWeight) ??
          skillColor;
      canvas.drawCircle(sp, dotR, Paint()..color = fillC);
      canvas.drawCircle(
        sp,
        dotR,
        Paint()
          ..color = strokeC
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SkillsRadarPainter oldDelegate) =>
      skills != oldDelegate.skills ||
      selectedIndex != oldDelegate.selectedIndex ||
      prevSelectedIndex != oldDelegate.prevSelectedIndex ||
      prevRatios != oldDelegate.prevRatios ||
      targetRatios != oldDelegate.targetRatios ||
      center != oldDelegate.center ||
      radius != oldDelegate.radius ||
      revealAnimation != oldDelegate.revealAnimation ||
      selectAnimation != oldDelegate.selectAnimation ||
      morphAnimation != oldDelegate.morphAnimation;
}

// =============================================================================
// OVERALL 7-DAY SCORE SUMMARY CARD (SEPARATE FROM PER-SKILL TREND)
// =============================================================================

class ProgressOverallScoreCard extends StatelessWidget {
  const ProgressOverallScoreCard({
    super.key,
    this.last7Avg,
    this.prev7Avg,
    this.cumulativeAvg,
    this.deltaPercent,
  });

  final int? last7Avg;
  final int? prev7Avg;
  final int? cumulativeAvg;
  final int? deltaPercent;

  @override
  Widget build(BuildContext context) {
    final bool showingCumulativeFallback =
        last7Avg == null && cumulativeAvg != null;
    final bool canShowDelta =
        deltaPercent != null &&
        last7Avg != null &&
        prev7Avg != null &&
        (last7Avg! - prev7Avg!) == deltaPercent!;

    final int? displayScore = last7Avg ?? cumulativeAvg;
    final ProgressSkillTheme headerTheme = progressSkillThemeFor(
      'READING',
      score: displayScore,
    );
    final Widget deltaPill;
    if (canShowDelta) {
      deltaPill = ProgressTonePill(
        label: '${deltaPercent! >= 0 ? '+' : ''}$deltaPercent điểm %',
        tone: deltaPercent! >= 0
            ? ProgressPillTone.emerald
            : ProgressPillTone.warn,
      );
    } else if (last7Avg != null) {
      deltaPill = ProgressTonePill(
        label: last7Avg! >= 80
            ? 'Đạt mục tiêu'
            : last7Avg! <= 50
            ? 'Cần cải thiện'
            : 'Đang tiến bộ',
        tone: last7Avg! >= 80
            ? ProgressPillTone.emerald
            : last7Avg! <= 50
            ? ProgressPillTone.warn
            : ProgressPillTone.petrol,
      );
    } else if (showingCumulativeFallback) {
      deltaPill = const ProgressTonePill(
        label: 'Chưa có tuần này',
        tone: ProgressPillTone.neutral,
      );
    } else {
      deltaPill = const ProgressTonePill(
        label: 'Chưa có điểm',
        tone: ProgressPillTone.neutral,
      );
    }

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final List<Widget> statTiles = <Widget>[];
    if (displayScore != null) {
      statTiles.add(
        _OverallScoreStatTile(
          label: '7 ngày qua',
          value: last7Avg != null ? '$last7Avg%' : '—',
          valueColor: last7Avg != null
              ? progressScoreAccentColor(last7Avg!)
              : ProgressPalette.inkTertiary,
          sublabel: last7Avg == null
              ? 'Chưa có bài chấm'
              : (cumulativeAvg != null && cumulativeAvg == last7Avg
                    ? 'Bằng TB từ đầu'
                    : 'Điểm gần đây'),
          narrow: narrow,
        ),
      );
      if (prev7Avg != null) {
        statTiles.add(
          _OverallScoreStatTile(
            label: '7 ngày trước',
            value: '$prev7Avg%',
            valueColor: progressScoreAccentColor(prev7Avg!),
            sublabel: 'Kỳ liền trước',
            narrow: narrow,
          ),
        );
      }
      if (cumulativeAvg != null && cumulativeAvg != last7Avg) {
        statTiles.add(
          _OverallScoreStatTile(
            label: 'Tất cả bài',
            value: '$cumulativeAvg%',
            valueColor: progressScoreAccentColor(cumulativeAvg!),
            sublabel: 'Tính từ đầu',
            narrow: narrow,
          ),
        );
      }
    }

    return ProgressSurfaceCard(
      key: const Key('progressOverallScoreCard'),
      padding: EdgeInsets.symmetric(horizontal: narrow ? 14 : 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Điểm TB chung',
            icon: Icons.analytics_outlined,
            iconBackgroundColor: displayScore == null
                ? ProgressPalette.slate50
                : headerTheme.iconBg,
            iconColor: displayScore == null
                ? ProgressPalette.inkSecondary
                : headerTheme.accent,
            trailing: deltaPill,
          ),
          const SizedBox(height: 12),
          if (statTiles.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: ProgressPalette.slate25,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ProgressPalette.slate100),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Chưa có bài chấm điểm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        13,
                        weight: FontWeight.w600,
                        color: ProgressPalette.inkSecondary,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '—',
                    maxLines: 1,
                    style: designHeading(
                      20,
                      color: ProgressPalette.inkTertiary,
                      height: 1.05,
                    ).copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < statTiles.length; i++) ...[
                    if (i > 0) SizedBox(width: narrow ? 6 : 8),
                    Expanded(child: statTiles[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _OverallScoreStatTile extends StatelessWidget {
  const _OverallScoreStatTile({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.sublabel,
    required this.narrow,
  });

  final String label;
  final String value;
  final Color valueColor;
  final String sublabel;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: narrow ? 9 : 11, vertical: 10),
      decoration: BoxDecoration(
        color: ProgressPalette.slate25,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ProgressPalette.slate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: designText(
                12,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style:
                  designHeading(
                    narrow ? 23 : 26,
                    color: valueColor,
                    height: 1.02,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              sublabel,
              maxLines: 1,
              softWrap: false,
              style: designText(
                11.5,
                weight: FontWeight.w500,
                color: ProgressPalette.inkTertiary,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendStatBlock extends StatelessWidget {
  const _TrendStatBlock({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.borderColor,
    required this.narrow,
  });

  final String label;
  final String value;
  final Color valueColor;
  final Color borderColor;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: narrow ? 10 : 12, vertical: 10),
      decoration: BoxDecoration(
        color: ProgressPalette.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(color: borderColor, offset: const Offset(0, 2.5)),
          const BoxShadow(
            color: Color(0x0D1A2029),
            offset: Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: designText(
                12,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style:
                  designHeading(
                    narrow ? 24 : 27,
                    color: valueColor,
                    height: 1.02,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// CHART 4: PER-SKILL SCORE TREND (>= 3 BEZIER CURVE, < 3 HONEST LOCKED BOX)
// =============================================================================

class ProgressScoreTrendCard extends StatefulWidget {
  const ProgressScoreTrendCard({
    super.key,
    required this.trendBySkill,
    this.ungradedCountsBySkill = const {},
    this.skillScores = const {},
  });

  final Map<String, List<ProgressTrendPoint>> trendBySkill;
  final Map<String, int> ungradedCountsBySkill;
  final Map<String, int?> skillScores;

  @override
  State<ProgressScoreTrendCard> createState() => _ProgressScoreTrendCardState();
}

class _ProgressScoreTrendCardState extends State<ProgressScoreTrendCard>
    with TickerProviderStateMixin {
  static const List<(String key, String label)> _skills = [
    ('READING', 'Đọc'),
    ('GRAMMAR', 'Ngữ pháp'),
    ('LISTENING', 'Nghe'),
    ('VOCABULARY', 'Từ vựng'),
    ('WRITING', 'Viết AI'),
    ('SPEAKING', 'Nói AI'),
  ];

  final Map<String, GlobalKey> _chipKeys = {
    for (final s in _skills) s.$1: GlobalKey(),
  };
  String _selectedSkill = 'READING';
  int _selectedPointIdx = 0;
  int _prevPointIdx = 0;
  bool _started = false;

  late final AnimationController _curveCtrl;
  late final AnimationController _pointCtrl;
  late final Listenable _painterRepaint;

  @override
  void initState() {
    super.initState();
    _curveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _pointCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _painterRepaint = Listenable.merge([_curveCtrl, _pointCtrl]);
    _syncDefaultPoint();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _curveCtrl.value = 1.0;
      } else {
        _curveCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _curveCtrl.value = 1.0;
      _pointCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressScoreTrendCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pts = widget.trendBySkill[_selectedSkill] ?? const [];
    if (pts.isEmpty) {
      _selectedPointIdx = 0;
      _prevPointIdx = 0;
    } else if (_selectedPointIdx >= pts.length) {
      _selectedPointIdx = pts.length - 1;
      _prevPointIdx = _selectedPointIdx;
    }
  }

  @override
  void dispose() {
    _curveCtrl.dispose();
    _pointCtrl.dispose();
    super.dispose();
  }

  void _syncDefaultPoint() {
    final pts = widget.trendBySkill[_selectedSkill] ?? const [];
    _selectedPointIdx = math.max(0, pts.length - 1);
    _prevPointIdx = _selectedPointIdx;
  }

  void _selectSkill(String key) {
    if (_selectedSkill == key) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _selectedSkill = key;
      _syncDefaultPoint();
    });
    if (reduceMotion) {
      _curveCtrl.value = 1.0;
      _pointCtrl.value = 1.0;
    } else {
      _pointCtrl.value = 1.0;
      _curveCtrl.forward(from: 0.0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _chipKeys[key]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _selectPoint(int nextIdx) {
    if (nextIdx == _selectedPointIdx) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _prevPointIdx = _selectedPointIdx;
      _selectedPointIdx = nextIdx;
    });
    if (reduceMotion) {
      _pointCtrl.value = 1.0;
    } else {
      _pointCtrl.forward(from: 0.0);
    }
  }

  int? _representativeScoreFor(String skillKey) {
    final pts = widget.trendBySkill[skillKey] ?? const [];
    if (pts.length >= 3) {
      return pts.last.score;
    }
    return widget.skillScores[skillKey] ??
        (pts.isNotEmpty ? pts.last.score : null);
  }

  @override
  Widget build(BuildContext context) {
    final pal = progressSkillThemeFor(
      _selectedSkill,
      score: _representativeScoreFor(_selectedSkill),
    );
    final List<ProgressTrendPoint> pts =
        widget.trendBySkill[_selectedSkill] ?? const [];
    final int ungradedCount = widget.ungradedCountsBySkill[_selectedSkill] ?? 0;

    final Widget headerTrailing;
    if (pts.length >= 3) {
      final int skillDelta = pts.last.score - pts[pts.length - 2].score;
      headerTrailing = ProgressTonePill(
        label: '${skillDelta >= 0 ? '+' : ''}$skillDelta điểm %',
        tone: skillDelta >= 0
            ? ProgressPillTone.emerald
            : ProgressPillTone.warn,
      );
    } else {
      headerTrailing = ProgressTonePill(
        label: '${pts.length}/3 bài ${pal.label}',
        tone: ProgressPillTone.neutral,
      );
    }

    return ProgressSurfaceCard(
      key: const Key('progressScoreTrendCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Xu hướng',
            icon: Icons.trending_up_rounded,
            iconBackgroundColor: pal.iconBg,
            iconColor: pal.accent,
            trailing: headerTrailing,
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < _skills.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  KeyedSubtree(
                    key: _chipKeys[_skills[i].$1],
                    child: _buildSkillChip(_skills[i].$1, _skills[i].$2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          ProgressAnimatedSize(
            duration: const Duration(milliseconds: 240),
            child: pts.length >= 3
                ? _buildSparklineBody(pts, pal)
                : _buildLockedBody(pts, pal, ungradedCount),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillChip(String skillKey, String label) {
    final bool selected = _selectedSkill == skillKey;
    final pal = progressSkillThemeFor(
      skillKey,
      score: _representativeScoreFor(skillKey),
    );
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration chipDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          key: ValueKey('progressTrendSkill_$skillKey'),
          customBorder: const StadiumBorder(),
          onTap: () => _selectSkill(skillKey),
          child: AnimatedContainer(
            duration: chipDur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: ShapeDecoration(
              color: selected ? pal.stripe : ProgressPalette.white,
              shape: StadiumBorder(
                side: BorderSide(
                  color: selected ? pal.stripe : ProgressPalette.slate200,
                ),
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: AnimatedDefaultTextStyle(
                duration: chipDur,
                curve: Curves.easeOutCubic,
                style: designText(
                  12,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? ProgressPalette.white
                      : ProgressPalette.inkSecondary,
                  height: 1.2,
                ),
                child: Text(label, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSparklineBody(
    List<ProgressTrendPoint> pts,
    ProgressSkillTheme pal,
  ) {
    final int selIdx = _selectedPointIdx.clamp(0, pts.length - 1);
    final sel = pts[selIdx];
    final int skillAvg = (pts.fold<int>(0, (s, p) => s + p.score) / pts.length)
        .round();
    const double padLeft = 36;
    const double padRight = 18;

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _TrendStatBlock(
                  label: 'Điểm bài mới nhất',
                  value: '${pts.last.score}%',
                  valueColor: pal.accent,
                  borderColor: pal.badgeBorder,
                  narrow: narrow,
                ),
              ),
              SizedBox(width: narrow ? 8 : 10),
              Expanded(
                child: _TrendStatBlock(
                  label: 'TB ${pts.length} bài ${pal.label}',
                  value: '$skillAvg%',
                  valueColor: progressScoreInkColor(skillAvg),
                  borderColor: ProgressPalette.slate200,
                  narrow: narrow,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 164,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double plotW = math.max(
                1,
                constraints.maxWidth - padLeft - padRight,
              );
              final double stepX = pts.length > 1
                  ? plotW / (pts.length - 1)
                  : 0;
              return Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _ScoreTrendPainter(
                          points: pts,
                          selectedIndex: selIdx,
                          prevSelectedIndex: _prevPointIdx,
                          accentColor: pal.stripe,
                          inkColor: pal.accent,
                          curveAnimation: _curveCtrl,
                          pointAnimation: _pointCtrl,
                          repaint: _painterRepaint,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < pts.length; i++)
                    Positioned(
                      left: (padLeft + i * stepX - 24).clamp(
                        0.0,
                        math.max(0.0, constraints.maxWidth - 48),
                      ),
                      top: 0,
                      width: 48,
                      height: 164,
                      child: Semantics(
                        button: true,
                        selected: i == selIdx,
                        label: '${pts[i].title}: ${pts[i].score}%',
                        child: GestureDetector(
                          key: ValueKey('trendPoint_$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _selectPoint(i),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        ProgressReadoutStrip(
          title: sel.title,
          subtitle:
              '${pal.label} · ${sel.weekdayLabel} ${sel.dateShort}${sel.rawDisplay.isNotEmpty ? ' · ${sel.rawDisplay}' : ''}',
          metric: '${sel.score}%',
          metricColor: progressScoreInkColor(sel.score),
        ),
      ],
    );
  }

  Widget _buildLockedBody(
    List<ProgressTrendPoint> pts,
    ProgressSkillTheme pal,
    int ungradedCount,
  ) {
    final String statusText = pts.isEmpty
        ? (ungradedCount > 0
              ? 'Đã luyện $ungradedCount phiên chưa có điểm'
              : 'Chưa có bài chấm điểm')
        : 'Đã có ${pts.length} bài chấm điểm';
    return CustomPaint(
      foregroundPainter: const _DashedRRectPainter(
        color: ProgressPalette.slateDashed,
        radius: 12,
        dashWidth: 4,
        dashGap: 3,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: ProgressPalette.slate25,
          borderRadius: AppRadius.cardSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusText,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      12,
                      weight: FontWeight.w600,
                      color: ProgressPalette.ink,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Cần đủ 3 bài',
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    12,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                for (var s = 0; s < 3; s++) ...[
                  if (s > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      height: 6,
                      decoration: BoxDecoration(
                        color: s < pts.length
                            ? pal.stripe
                            : const Color(0xFFDCE3EC),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            for (final ep in pts) ...[
              const SizedBox(height: 9),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: ProgressPalette.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ProgressPalette.slate100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ep.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              13,
                              weight: FontWeight.w700,
                              color: ProgressPalette.ink,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pal.label} · ${ep.weekdayLabel} ${ep.dateShort}${ep.rawDisplay.isNotEmpty ? ' · ${ep.rawDisplay}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              12,
                              color: ProgressPalette.inkSecondary,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${ep.score}%',
                      maxLines: 1,
                      style:
                          designHeading(
                            18,
                            color: progressScoreInkColor(ep.score),
                            height: 1.1,
                          ).copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScoreTrendPainter extends CustomPainter {
  const _ScoreTrendPainter({
    required this.points,
    required this.selectedIndex,
    required this.prevSelectedIndex,
    required this.accentColor,
    required this.inkColor,
    required this.curveAnimation,
    required this.pointAnimation,
    super.repaint,
  });

  final List<ProgressTrendPoint> points;
  final int selectedIndex;
  final int prevSelectedIndex;
  final Color accentColor;
  final Color inkColor;
  final Animation<double> curveAnimation;
  final Animation<double> pointAnimation;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 3) return;
    const double padTop = 20;
    const double padRight = 18;
    const double padBottom = 30;
    const double padLeft = 36;
    final double plotW = math.max(1, size.width - padLeft - padRight);
    final double plotH = math.max(1, size.height - padTop - padBottom);
    final double yBase = padTop + plotH;
    final double y80 = padTop + plotH * 0.2;

    final double curveT = Curves.easeOutCubic.transform(
      curveAnimation.value.clamp(0.0, 1.0),
    );
    final double ptT = kProgressSpringCurve.transform(
      pointAnimation.value.clamp(0.0, 1.0),
    );

    final gridPaint = Paint()
      ..color = ProgressPalette.slate100
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(padLeft, padTop),
      Offset(size.width - padRight, padTop),
      gridPaint,
    );
    _drawDashedLine(
      canvas,
      Offset(padLeft, y80),
      Offset(size.width - padRight, y80),
      Paint()
        ..color = ProgressPalette.slate300
        ..strokeWidth = 1.2,
      dash: 3.5,
      gap: 3,
    );
    canvas.drawLine(
      Offset(padLeft, yBase),
      Offset(size.width - padRight, yBase),
      gridPaint,
    );

    for (final (label, y, isTarget) in [
      ('100', padTop, false),
      ('80', y80, true),
      ('0', yBase, false),
    ]) {
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: designText(
            12,
            weight: isTarget ? FontWeight.w700 : FontWeight.w500,
            color: isTarget
                ? ProgressPalette.inkSecondary
                : ProgressPalette.inkTertiary,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padLeft - tp.width - 6, y - tp.height / 2));
    }

    final double stepX = plotW / (points.length - 1);
    final coords = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(
          padLeft + i * stepX,
          padTop + ((100 - points[i].score.clamp(0, 100)) / 100.0) * plotH,
        ),
    ];

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final handle = 0.4 * (p1.dx - p0.dx);
      linePath.cubicTo(
        p0.dx + handle,
        p0.dy,
        p1.dx - handle,
        p1.dy,
        p1.dx,
        p1.dy,
      );
    }

    final areaPath = Path.from(linePath)
      ..lineTo(coords.last.dx, yBase)
      ..lineTo(coords.first.dx, yBase)
      ..close();

    final double areaAlpha = Curves.easeIn.transform(curveT);
    if (areaAlpha > 0.01) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(padLeft, padTop - 8, plotW * curveT + 2, plotH + 10),
      );
      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.72, 1.0],
            colors: [
              accentColor.withValues(alpha: 0.20 * areaAlpha),
              accentColor.withValues(alpha: 0.05 * areaAlpha),
              accentColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(padLeft, padTop, plotW, plotH)),
      );
      canvas.restore();
    }

    final Path drawLinePath;
    if (curveT >= 0.999) {
      drawLinePath = linePath;
    } else {
      drawLinePath = Path();
      for (final metric in linePath.computeMetrics()) {
        final double targetLen = metric.length * curveT;
        if (targetLen > 0) {
          drawLinePath.addPath(metric.extractPath(0, targetLen), Offset.zero);
        }
      }
    }

    canvas.drawPath(
      drawLinePath,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < coords.length; i++) {
      final c = coords[i];
      final double normPos = coords.length > 1 ? i / (coords.length - 1) : 0.0;
      final double reveal = curveT >= 0.999
          ? 1.0
          : ((curveT - normPos * 0.78) / 0.22).clamp(0.0, 1.0);
      final bool isSel = i == selectedIndex;
      final bool wasSel =
          i == prevSelectedIndex && prevSelectedIndex != selectedIndex;
      final double selWeight = isSel
          ? ptT
          : wasSel
          ? (1.0 - ptT)
          : 0.0;

      final Color ptColor = accentColor;
      final Color ptInkColor = inkColor;

      if (selWeight > 0.01 && reveal > 0.01) {
        _drawDashedLine(
          canvas,
          Offset(c.dx, padTop),
          Offset(c.dx, yBase),
          Paint()
            ..color = ptColor.withValues(alpha: 0.42 * selWeight * reveal)
            ..strokeWidth = 1.3,
          dash: 3,
          gap: 3,
        );
        canvas.drawCircle(
          c,
          (6.0 + 4.5 * selWeight) * reveal,
          Paint()..color = ptColor.withValues(alpha: 0.22 * selWeight * reveal),
        );
      }

      if (reveal > 0.01) {
        final double dotR = (4.5 + 1.0 * selWeight) * reveal;
        final Color fillC =
            Color.lerp(ProgressPalette.white, ptColor, selWeight) ??
            ProgressPalette.white;
        final Color strokeC =
            Color.lerp(ptColor, ProgressPalette.white, selWeight) ?? ptColor;
        canvas.drawCircle(c, dotR, Paint()..color = fillC);
        canvas.drawCircle(
          c,
          dotR,
          Paint()
            ..color = strokeC
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }

      final Color dateColor =
          Color.lerp(ProgressPalette.inkTertiary, ptInkColor, selWeight) ??
          ProgressPalette.inkTertiary;
      final dateTp = TextPainter(
        text: TextSpan(
          text: points[i].dateShort,
          style: designText(
            12,
            weight: selWeight > 0.4 ? FontWeight.w700 : FontWeight.w500,
            color: dateColor,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      dateTp.paint(
        canvas,
        Offset(
          (c.dx - dateTp.width / 2).clamp(0.0, size.width - dateTp.width),
          yBase + 10,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreTrendPainter oldDelegate) =>
      points != oldDelegate.points ||
      selectedIndex != oldDelegate.selectedIndex ||
      prevSelectedIndex != oldDelegate.prevSelectedIndex ||
      accentColor != oldDelegate.accentColor ||
      inkColor != oldDelegate.inkColor ||
      curveAnimation != oldDelegate.curveAnimation ||
      pointAnimation != oldDelegate.pointAnimation;
}

// =============================================================================
// CHART 5A: VOCAB SRS 3-SEGMENT DONUT
// =============================================================================

class ProgressVocabSrsCard extends StatefulWidget {
  const ProgressVocabSrsCard({
    super.key,
    required this.data,
    this.onReviewVocabulary,
  });

  final ProgressVocabSrs data;
  final VoidCallback? onReviewVocabulary;

  @override
  State<ProgressVocabSrsCard> createState() => _ProgressVocabSrsCardState();
}

class _ProgressVocabSrsCardState extends State<ProgressVocabSrsCard>
    with TickerProviderStateMixin {
  String? _selectedKey;
  String? _prevSelectedKey;
  bool _started = false;

  late final AnimationController _sweepCtrl;
  late final AnimationController _focusCtrl;
  late final Listenable _painterRepaint;

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _focusCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: 1.0,
    );
    _painterRepaint = Listenable.merge([_sweepCtrl, _focusCtrl]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _sweepCtrl.value = 1.0;
      } else {
        _sweepCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _sweepCtrl.value = 1.0;
      _focusCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _sweepCtrl.dispose();
    _focusCtrl.dispose();
    super.dispose();
  }

  void _setSelected(String? nextKey) {
    if (_selectedKey == nextKey) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _prevSelectedKey = _selectedKey;
      _selectedKey = nextKey;
    });
    if (reduceMotion) {
      _sweepCtrl.value = 1.0;
      _focusCtrl.value = 1.0;
    } else if (nextKey == null) {
      _focusCtrl.value = 1.0;
      _sweepCtrl.forward(from: 0.0);
    } else {
      _sweepCtrl.value = 1.0;
      _focusCtrl.forward(from: 0.0);
    }
  }

  void _toggle(String key) => _setSelected(_selectedKey == key ? null : key);

  List<_DonutSegment> _segments() => [
    _DonutSegment(
      key: 'mastered',
      label: 'Đã thuộc',
      count: widget.data.mastered,
      fillColor: ProgressPalette.emerald700,
      textColor: ProgressPalette.emerald700,
    ),
    _DonutSegment(
      key: 'learning',
      label: 'Đang ôn',
      count: widget.data.learning,
      fillColor: ProgressPalette.petrol,
      textColor: ProgressPalette.petrolInk,
    ),
    _DonutSegment(
      key: 'due',
      label: 'Cần ôn',
      count: widget.data.due,
      fillColor: ProgressPalette.amberBright,
      textColor: ProgressPalette.amberInk,
    ),
  ];

  void _handleDonutTap(Offset localPos, double size, List<_DonutSegment> segs) {
    final total = widget.data.totalWords;
    if (total <= 0) return;
    final center = Offset(size / 2, size / 2);
    final delta = localPos - center;
    final dist = delta.distance;
    if (dist < size * 0.25) {
      _setSelected(null);
      return;
    }
    if (dist > size * 0.48) return;
    double angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    final double ratio = angle / (math.pi * 2);
    double cursor = 0;
    for (final s in segs) {
      if (s.count <= 0) continue;
      final span = s.count / total;
      if (ratio >= cursor && ratio <= cursor + span) {
        _toggle(s.key);
        return;
      }
      cursor += span;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final segs = _segments();
    final int total = math.max(0, data.totalWords);

    int centerNum = total;
    String centerLabel = 'Tổng số từ';
    Color centerColor = ProgressPalette.ink;
    if (_selectedKey != null) {
      for (final s in segs) {
        if (s.key == _selectedKey) {
          final pct = total > 0 ? ((s.count * 100) / total).round() : 0;
          centerNum = s.count;
          centerLabel = '${s.label} · $pct%';
          centerColor = s.textColor;
          break;
        }
      }
    }

    final String footNote = data.reviewedLast7 > 0
        ? '7 ngày qua: ${data.reviewedLast7} từ'
        : data.reviewedWords > 0
        ? 'Đã ôn ${data.reviewedWords} từ'
        : 'Tổng $total từ';
    final String ctaText = data.due > 0
        ? 'Ôn ${data.due} từ →'
        : 'Ôn từ vựng →';

    return ProgressSurfaceCard(
      key: const Key('progressVocabSrsCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Từ vựng SRS',
            icon: Icons.style_outlined,
            trailing: ProgressTonePill(label: '${data.masteryPercent}% thuộc'),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final bool stackVertical =
                  MediaQuery.sizeOf(context).width < 350 ||
                  constraints.maxWidth < 300;
              final double donutSize = stackVertical ? 140 : 148;
              final Widget donut = Center(
                child: SizedBox(
                  width: donutSize,
                  height: donutSize,
                  child: GestureDetector(
                    onTapUp: (details) =>
                        _handleDonutTap(details.localPosition, donutSize, segs),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _VocabDonutPainter(
                          segments: segs,
                          total: total,
                          selectedKey: _selectedKey,
                          prevSelectedKey: _prevSelectedKey,
                          centerNum: centerNum,
                          centerLabel: centerLabel,
                          centerColor: centerColor,
                          sweepAnimation: _sweepCtrl,
                          focusAnimation: _focusCtrl,
                          repaint: _painterRepaint,
                        ),
                      ),
                    ),
                  ),
                ),
              );

              final Widget legend = Column(
                children: [
                  for (var i = 0; i < segs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 9),
                    _buildLegendRow(segs[i], total),
                  ],
                ],
              );

              if (stackVertical) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [donut, const SizedBox(height: 14), legend],
                );
              }
              return Row(
                children: [
                  donut,
                  const SizedBox(width: 16),
                  Expanded(child: legend),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const Divider(
            height: 1,
            thickness: 1,
            color: ProgressPalette.slate50,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  footNote,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12.5,
                    weight: FontWeight.w500,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ProgressActionPillButton(
                key: const Key('progressVocabReviewBtn'),
                label: ctaText,
                onPressed: widget.onReviewVocabulary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow(_DonutSegment seg, int total) {
    final bool active = _selectedKey == seg.key;
    final int pct = total > 0 ? ((seg.count * 100) / total).round() : 0;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return AnimatedScale(
      scale: active ? 1.015 : 1.0,
      duration: animDur,
      curve: kProgressSpringCurve,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.pill,
        child: InkWell(
          key: ValueKey('vocabDonut_${seg.key}'),
          borderRadius: AppRadius.pill,
          onTap: () => _toggle(seg.key),
          child: AnimatedContainer(
            duration: animDur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: active ? ProgressPalette.slate25 : ProgressPalette.white,
              borderRadius: AppRadius.pill,
              border: Border.all(
                color: active ? seg.fillColor : ProgressPalette.slate100,
                width: active ? 1.3 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: seg.fillColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    seg.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      13,
                      weight: FontWeight.w600,
                      color: ProgressPalette.ink,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${seg.count} ',
                        style:
                            designHeading(
                              18.5,
                              color: seg.textColor,
                              height: 1.1,
                            ).copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      TextSpan(
                        text: '($pct%)',
                        style: designText(
                          12,
                          weight: FontWeight.w500,
                          color: ProgressPalette.inkTertiary,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  softWrap: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutSegment {
  const _DonutSegment({
    required this.key,
    required this.label,
    required this.count,
    required this.fillColor,
    required this.textColor,
  });

  final String key;
  final String label;
  final int count;
  final Color fillColor;
  final Color textColor;
}

class _VocabDonutPainter extends CustomPainter {
  const _VocabDonutPainter({
    required this.segments,
    required this.total,
    required this.selectedKey,
    required this.prevSelectedKey,
    required this.centerNum,
    required this.centerLabel,
    required this.centerColor,
    required this.sweepAnimation,
    required this.focusAnimation,
    super.repaint,
  });

  final List<_DonutSegment> segments;
  final int total;
  final String? selectedKey;
  final String? prevSelectedKey;
  final int centerNum;
  final String centerLabel;
  final Color centerColor;
  final Animation<double> sweepAnimation;
  final Animation<double> focusAnimation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final double scale = size.width / 180.0;
    final double rIn = 55.0 * scale;
    final double rBaseOut = 75.0 * scale;
    final double rMid = (rIn + rBaseOut) / 2;
    final double baseStrokeW = rBaseOut - rIn;
    final Rect arcRect = Rect.fromCircle(center: center, radius: rMid);

    double capAngle(double strokeW) =>
        math.asin((strokeW / (2.0 * rMid)).clamp(0.0, 0.95));
    const double gapRad = 0.07;

    final double sweepT = Curves.easeOutCubic.transform(
      sweepAnimation.value.clamp(0.0, 1.0),
    );
    final double arcT = Curves.easeOutCubic.transform(
      focusAnimation.value.clamp(0.0, 1.0),
    );

    canvas.drawCircle(
      center,
      rMid,
      Paint()
        ..color = ProgressPalette.slate50
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseStrokeW,
    );

    if (total > 0 && sweepT > 0.005) {
      double startRad = -math.pi / 2;
      final nonEmptyCount = segments.where((s) => s.count > 0).length;
      if (selectedKey == null) {
        if (nonEmptyCount == 1) {
          final seg = segments.firstWhere((s) => s.count > 0);
          if (sweepT >= 0.999) {
            canvas.drawCircle(
              center,
              rMid,
              Paint()
                ..color = seg.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW,
            );
          } else {
            final double cap = capAngle(baseStrokeW);
            canvas.drawArc(
              arcRect,
              -math.pi / 2 + cap,
              math.max(0.005, (math.pi * 2 - cap * 2) * sweepT),
              false,
              Paint()
                ..color = seg.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
        } else {
          double drawnRad = 0;
          for (final seg in segments) {
            if (seg.count <= 0) continue;
            final double rawSweep = (seg.count / total) * math.pi * 2;
            final double localT = ((sweepT * math.pi * 2 - drawnRad) / rawSweep)
                .clamp(0.0, 1.0);
            if (localT <= 0.005) break;

            final double avail = math.max(0.03, rawSweep - gapRad);
            final double effCap = math.min(capAngle(baseStrokeW), avail * 0.46);
            final double segStart = startRad + gapRad / 2 + effCap;
            final double fullSweep = math.max(0.004, avail - effCap * 2);

            canvas.drawArc(
              arcRect,
              segStart,
              math.max(0.004, fullSweep * localT),
              false,
              Paint()
                ..color = seg.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW
                ..strokeCap = StrokeCap.round,
            );
            startRad += rawSweep;
            drawnRad += rawSweep;
          }
        }
      } else {
        // Draw muted pill-rounded base ring for all segments first, then sweep
        // the selected segment smoothly clockwise with rounded caps.
        double? activeStartRad;
        double? activeRawSweep;
        _DonutSegment? activeSeg;
        for (final seg in segments) {
          if (seg.count <= 0) continue;
          final double rawSweep = (seg.count / total) * math.pi * 2;
          if (nonEmptyCount == 1) {
            canvas.drawCircle(
              center,
              rMid,
              Paint()
                ..color = seg.fillColor.withValues(alpha: 0.18)
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW,
            );
          } else {
            final double avail = math.max(0.03, rawSweep - gapRad);
            final double effCap = math.min(capAngle(baseStrokeW), avail * 0.46);
            final double segStart = startRad + gapRad / 2 + effCap;
            final double fullSweep = math.max(0.004, avail - effCap * 2);
            canvas.drawArc(
              arcRect,
              segStart,
              fullSweep,
              false,
              Paint()
                ..color = seg.fillColor.withValues(alpha: 0.18)
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
          if (seg.key == selectedKey) {
            activeStartRad = startRad;
            activeRawSweep = rawSweep;
            activeSeg = seg;
          }
          startRad += rawSweep;
        }

        if (activeSeg != null &&
            activeStartRad != null &&
            activeRawSweep != null &&
            arcT > 0.005) {
          final double activeStrokeW = (20.0 + 3.6 * arcT) * scale;
          if (nonEmptyCount == 1) {
            if (arcT >= 0.999) {
              canvas.drawCircle(
                center,
                rMid,
                Paint()
                  ..color = activeSeg.fillColor
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = activeStrokeW,
              );
            } else {
              final double cap = capAngle(activeStrokeW);
              canvas.drawArc(
                arcRect,
                -math.pi / 2 + cap,
                math.max(0.005, (math.pi * 2 - cap * 2) * arcT),
                false,
                Paint()
                  ..color = activeSeg.fillColor
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = activeStrokeW
                  ..strokeCap = StrokeCap.round,
              );
            }
          } else {
            final double avail = math.max(0.03, activeRawSweep - gapRad);
            final double effCap = math.min(
              capAngle(activeStrokeW),
              avail * 0.46,
            );
            final double arcStart = activeStartRad + gapRad / 2 + effCap;
            final double fullSweep = math.max(0.004, avail - effCap * 2);
            final double curSweep = math.max(0.004, fullSweep * arcT);

            canvas.drawArc(
              arcRect,
              arcStart,
              curSweep,
              false,
              Paint()
                ..color = ProgressPalette.white
                ..style = PaintingStyle.stroke
                ..strokeWidth = activeStrokeW + 3.5 * scale
                ..strokeCap = StrokeCap.round,
            );
            canvas.drawArc(
              arcRect,
              arcStart,
              curSweep,
              false,
              Paint()
                ..color = activeSeg.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = activeStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
        }
      }
    }

    final double activeProgress = selectedKey != null ? arcT : sweepT;
    final int displayedNum = activeProgress >= 0.999
        ? centerNum
        : (centerNum * activeProgress).round();
    final double centerAlpha = ((activeProgress - 0.1) / 0.9).clamp(0.0, 1.0);
    final numTp = TextPainter(
      text: TextSpan(
        text: '$displayedNum',
        style:
            designHeading(
              30 * scale,
              color: centerColor.withValues(alpha: centerAlpha),
              height: 1.05,
            ).copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final lblTp = TextPainter(
      text: TextSpan(
        text: centerLabel,
        style: designText(
          12,
          weight: FontWeight.w600,
          color: ProgressPalette.inkSecondary.withValues(alpha: centerAlpha),
          height: 1.15,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: rIn * 1.9);

    final double totalH = numTp.height + lblTp.height + 2;
    numTp.paint(
      canvas,
      Offset(center.dx - numTp.width / 2, center.dy - totalH / 2),
    );
    lblTp.paint(
      canvas,
      Offset(
        center.dx - lblTp.width / 2,
        center.dy - totalH / 2 + numTp.height + 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _VocabDonutPainter oldDelegate) =>
      segments != oldDelegate.segments ||
      total != oldDelegate.total ||
      selectedKey != oldDelegate.selectedKey ||
      prevSelectedKey != oldDelegate.prevSelectedKey ||
      centerNum != oldDelegate.centerNum ||
      centerLabel != oldDelegate.centerLabel ||
      sweepAnimation != oldDelegate.sweepAnimation ||
      focusAnimation != oldDelegate.focusAnimation;
}

// =============================================================================
// CURRICULUM SUMMARY CARD (TAB 2: GIÁO TRÌNH A1-C2) & DISTRIBUTION SHEET
// =============================================================================

class ProgressCurriculumSummaryCard extends StatelessWidget {
  const ProgressCurriculumSummaryCard({
    super.key,
    required this.totalDone,
    required this.totalLessons,
    this.grammarCount,
    this.listeningCount,
    this.readingCount,
    this.milestones = const [],
    this.activeCefr,
    this.targetCefr,
    this.onSelectMilestone,
  });

  final int totalDone;
  final int totalLessons;
  final CefrSkillCount? grammarCount;
  final CefrSkillCount? listeningCount;
  final CefrSkillCount? readingCount;
  final List<CefrMilestoneEntry> milestones;
  final String? activeCefr;
  final String? targetCefr;
  final ValueChanged<CefrMilestoneEntry>? onSelectMilestone;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool hasBreakdown =
        grammarCount != null &&
        listeningCount != null &&
        readingCount != null &&
        (grammarCount!.total + listeningCount!.total + readingCount!.total) > 0;
    final bool canOpenSheet = milestones.isNotEmpty;
    void openSheet() => showCurriculumDistributionSheet(
      context: context,
      milestones: milestones,
      totalDone: totalDone,
      totalLessons: totalLessons,
      activeCefr: activeCefr,
      targetCefr: targetCefr,
      onSelectMilestone: onSelectMilestone,
    );

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProgressCardHeader(
          title: 'Giáo trình A1–C2',
          icon: Icons.menu_book_rounded,
          trailing: ProgressTonePill(label: '$totalDone/$totalLessons bài'),
        ),
        if (hasBreakdown) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _tile('GRAMMAR', 'Ngữ pháp', grammarCount!)),
              const SizedBox(width: 9),
              Expanded(child: _tile('LISTENING', 'Nghe hiểu', listeningCount!)),
              const SizedBox(width: 9),
              Expanded(child: _tile('READING', 'Đọc hiểu', readingCount!)),
            ],
          ),
        ],
        if (canOpenSheet) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ProgressActionPillButton(
              key: const Key('progressOpenCurriculumDistBtn'),
              label: 'Xem phân bố A1–C2 →',
              petrolSecondary: true,
              onPressed: openSheet,
            ),
          ),
        ],
      ],
    );

    if (!canOpenSheet) {
      return ProgressSurfaceCard(
        key: const Key('progressCurriculumSummaryCard'),
        child: body,
      );
    }

    return ProgressPressScale(
      pressedScale: 0.985,
      child: ProgressSurfaceCard(
        key: const Key('progressCurriculumSummaryCard'),
        padding: EdgeInsets.zero,
        child: Semantics(
          button: true,
          label: 'Giáo trình A1–C2, xem phân bố 6 bậc',
          child: Material(
            color: Colors.transparent,
            borderRadius: AppRadius.cardRadius,
            child: InkWell(
              borderRadius: AppRadius.cardRadius,
              onTap: openSheet,
              child: Padding(
                padding: EdgeInsets.all(narrow ? 14 : 18),
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(String key, String label, CefrSkillCount count) {
    final bool completedAll = count.total > 0 && count.done >= count.total;
    final pal = progressSkillThemeFor(key, metGoal: completedAll);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      decoration: BoxDecoration(
        color: completedAll ? pal.cardTint : ProgressPalette.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pal.badgeBorder.withValues(alpha: completedAll ? 1.0 : 0.85),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1A2029),
            offset: Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: buildProminentMetricValue(
              '${count.done}/${count.total}',
              color: pal.accent,
              numSize: 25,
              denomSize: 16,
              unitSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showCurriculumDistributionSheet({
  required BuildContext context,
  required List<CefrMilestoneEntry> milestones,
  int? totalDone,
  int? totalLessons,
  String? activeCefr,
  String? targetCefr,
  ValueChanged<CefrMilestoneEntry>? onSelectMilestone,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _CurriculumDistributionSheet(
      milestones: milestones,
      totalDone: totalDone,
      totalLessons: totalLessons,
      activeCefr: activeCefr,
      targetCefr: targetCefr,
      onSelectMilestone: onSelectMilestone,
    ),
  );
}

class _CurriculumDistributionSheet extends StatelessWidget {
  const _CurriculumDistributionSheet({
    required this.milestones,
    this.totalDone,
    this.totalLessons,
    this.activeCefr,
    this.targetCefr,
    this.onSelectMilestone,
  });

  static const Map<String, String> _cefrNames = {
    'A1': 'Khởi đầu',
    'A2': 'Sơ cấp',
    'B1': 'Trung cấp',
    'B2': 'Trung cao',
    'C1': 'Cao cấp',
    'C2': 'Thành thạo',
  };

  final List<CefrMilestoneEntry> milestones;
  final int? totalDone;
  final int? totalLessons;
  final String? activeCefr;
  final String? targetCefr;
  final ValueChanged<CefrMilestoneEntry>? onSelectMilestone;

  @override
  Widget build(BuildContext context) {
    final int resolvedDone =
        totalDone ??
        milestones.fold<int>(0, (s, m) => s + m.completedLessonCount);
    final int resolvedTotal =
        totalLessons ?? milestones.fold<int>(0, (s, m) => s + m.totalLessons);
    final String normalizedActive = (activeCefr ?? '').trim().toUpperCase();
    final String normalizedTarget = (targetCefr ?? '').trim().toUpperCase();
    int activeIdx = -1;
    for (var i = 0; i < milestones.length; i++) {
      final m = milestones[i];
      final code = m.cefrLevel.trim().toUpperCase();
      if ((normalizedActive.isNotEmpty && code == normalizedActive) ||
          m.status == 'IN_PROGRESS') {
        activeIdx = i;
        break;
      }
    }
    final bool hasIncompleteActive =
        activeIdx >= 0 &&
        !(milestones[activeIdx].status == 'COMPLETED' ||
            (milestones[activeIdx].totalLessons > 0 &&
                milestones[activeIdx].completedLessonCount >=
                    milestones[activeIdx].totalLessons));
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Phân bố giáo trình A1–C2',
      child: ConstrainedBox(
        key: const Key('progressCurriculumDistributionSheet'),
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: ProgressPalette.slate25,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: ProgressPalette.white,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD6DF),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.stacked_bar_chart_rounded,
                            size: 22,
                            color: AppColors.primary700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phân bố giáo trình A1–C2',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: designHeading(
                                  17,
                                  color: ProgressPalette.ink,
                                  height: 1.2,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$resolvedDone/$resolvedTotal bài cốt lõi · ${milestones.length} bậc CEFR',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: designText(
                                  12,
                                  color: ProgressPalette.inkSecondary,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: 'Đóng bảng phân bố giáo trình',
                          child: Material(
                            color: ProgressPalette.slate50,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              key: const Key(
                                'progressCurriculumDistributionClose',
                              ),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => Navigator.of(context).pop(),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: ProgressPalette.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: ProgressPalette.slate100,
              ),
              Flexible(
                child: SafeArea(
                  top: false,
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                    itemCount: milestones.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 9),
                    itemBuilder: (itemCtx, index) {
                      final m = milestones[index];
                      final String code = m.cefrLevel.trim().toUpperCase();
                      final bool isLocked =
                          hasIncompleteActive && index > activeIdx;
                      final bool completed =
                          !isLocked &&
                          (m.status == 'COMPLETED' ||
                              (m.totalLessons > 0 &&
                                  m.completedLessonCount >= m.totalLessons));
                      final bool isActive =
                          !isLocked &&
                          ((normalizedActive.isNotEmpty &&
                                  code == normalizedActive) ||
                              m.status == 'IN_PROGRESS');
                      final bool isTarget =
                          normalizedTarget.isNotEmpty &&
                          code == normalizedTarget;
                      final int effectiveDone = isLocked
                          ? 0
                          : m.completedLessonCount;
                      final double ratio = (!isLocked && m.totalLessons > 0)
                          ? (effectiveDone / m.totalLessons).clamp(0.0, 1.0)
                          : 0.0;
                      final String levelName = _cefrNames[code] ?? 'CEFR';

                      final Color badgeBg = (completed || isActive)
                          ? ProgressPalette.emerald700
                          : isTarget
                          ? ProgressPalette.amberBg
                          : ProgressPalette.slate50;
                      final Color badgeFg = (completed || isActive)
                          ? ProgressPalette.white
                          : isTarget
                          ? ProgressPalette.amberInk
                          : ProgressPalette.inkSecondary;
                      final Color badgeBorder = (completed || isActive)
                          ? ProgressPalette.emerald700
                          : isTarget
                          ? ProgressPalette.amberBorder
                          : ProgressPalette.slate200;

                      return ProgressStaggerEntrance(
                        index: index,
                        duration: const Duration(milliseconds: 300),
                        slideDy: 0.05,
                        child: Material(
                          color: ProgressPalette.white,
                          borderRadius: AppRadius.cardSm,
                          child: InkWell(
                            key: ValueKey('curriculumDistRow_$code'),
                            borderRadius: AppRadius.cardSm,
                            onTap: () {
                              Navigator.of(context).pop();
                              onSelectMilestone?.call(m);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.cardSm,
                                border: Border.all(
                                  color: isActive
                                      ? ProgressPalette.emerald200
                                      : ProgressPalette.slate100,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: badgeBg,
                                          borderRadius: BorderRadius.circular(
                                            9,
                                          ),
                                          border: Border.all(
                                            color: badgeBorder,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          code,
                                          maxLines: 1,
                                          style:
                                              designHeading(
                                                13,
                                                color: badgeFg,
                                                height: 1.0,
                                              ).copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '$code · $levelName',
                                              maxLines: 1,
                                              softWrap: false,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  designHeading(
                                                    13.5,
                                                    color: ProgressPalette.ink,
                                                    height: 1.2,
                                                  ).copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            if (completed ||
                                                isActive ||
                                                isLocked ||
                                                isTarget) ...[
                                              const SizedBox(height: 4),
                                              Wrap(
                                                spacing: 5,
                                                runSpacing: 4,
                                                children: [
                                                  if (completed)
                                                    const ProgressTonePill(
                                                      label: 'Đã xong',
                                                      tone: ProgressPillTone
                                                          .emerald,
                                                    )
                                                  else if (isActive)
                                                    const ProgressTonePill(
                                                      label: 'Đang học',
                                                      tone: ProgressPillTone
                                                          .emerald,
                                                    )
                                                  else if (isLocked)
                                                    const ProgressTonePill(
                                                      label: 'Chưa mở khóa',
                                                      tone: ProgressPillTone
                                                          .neutral,
                                                    ),
                                                  if (isTarget && !completed)
                                                    const ProgressTonePill(
                                                      label: 'Mục tiêu',
                                                      tone:
                                                          ProgressPillTone.warn,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$effectiveDone/${m.totalLessons} bài',
                                        maxLines: 1,
                                        softWrap: false,
                                        style:
                                            designHeading(
                                              12.5,
                                              color: isLocked
                                                  ? ProgressPalette.inkTertiary
                                                  : (completed ||
                                                        isActive ||
                                                        effectiveDone > 0)
                                                  ? ProgressPalette.emerald700
                                                  : ProgressPalette
                                                        .inkSecondary,
                                              height: 1.2,
                                            ).copyWith(
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      if (onSelectMilestone != null) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                          color: ProgressPalette.inkTertiary,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ProgressAnimatedBar(
                                    value: ratio,
                                    minHeight: 7,
                                    backgroundColor: ProgressPalette.slate100,
                                    color: (completed || isActive)
                                        ? ProgressPalette.emerald700
                                        : isTarget
                                        ? ProgressPalette.amberBright
                                        : ProgressPalette.petrol,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// RECENT ACTIVITIES CARD & MODAL HISTORY SHEET (TALKBACK READY)
// =============================================================================

class ProgressRecentActivitiesCard extends StatelessWidget {
  const ProgressRecentActivitiesCard({
    super.key,
    required this.activities,
    required this.maxItems,
    required this.onOpenAll,
  });

  final List<ProgressActivityItem> activities;
  final int maxItems;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    final visible = activities.take(maxItems).toList(growable: false);
    return ProgressSurfaceCard(
      key: const Key('progressRecentActivitiesCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Hoạt động gần đây',
            icon: Icons.fact_check_outlined,
            iconBackgroundColor: ProgressPalette.petrolIconBg,
            iconColor: ProgressPalette.petrolInk,
            trailing: ProgressPressScale(
              child: GestureDetector(
                key: const Key('progressRecentOpenAll'),
                onTap: onOpenAll,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Tất cả →',
                        maxLines: 1,
                        style: designText(
                          13,
                          weight: FontWeight.w700,
                          color: ProgressPalette.emerald700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: ProgressPalette.slate25,
                borderRadius: AppRadius.cardSm,
                border: Border.all(color: ProgressPalette.slate100),
              ),
              child: Text(
                'Chưa có hoạt động học tập gần đây',
                textAlign: TextAlign.center,
                style: designText(
                  13,
                  color: ProgressPalette.inkSecondary,
                  height: 1.3,
                ),
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              ProgressStaggerEntrance(
                index: i,
                duration: const Duration(milliseconds: 280),
                slideDy: 0.05,
                child: ProgressActivityRow(item: visible[i]),
              ),
            ],
        ],
      ),
    );
  }
}

bool _activityScoreMetGoal(String scoreText) {
  final String trimmed = scoreText.trim();
  if (trimmed.isEmpty) return false;
  if (trimmed.toLowerCase() == 'hoàn thành') return true;
  if (trimmed.endsWith('%')) {
    final double? pct = double.tryParse(
      trimmed.substring(0, trimmed.length - 1).replaceAll(',', '.').trim(),
    );
    return pct != null && pct >= 80;
  }
  if (trimmed.contains('/')) {
    final parts = trimmed.split('/');
    if (parts.length == 2) {
      final double? numVal = double.tryParse(
        parts[0].replaceAll(',', '.').trim(),
      );
      final double? denVal = double.tryParse(
        parts[1].replaceAll(',', '.').trim(),
      );
      if (numVal != null && denVal != null && denVal > 0) {
        return (numVal / denVal) >= 0.8;
      }
    }
    return false;
  }
  final double? val = double.tryParse(trimmed.replaceAll(',', '.'));
  if (val != null) {
    return val <= 10 ? val >= 8.0 : val >= 80;
  }
  return false;
}

class ProgressActivityRow extends StatelessWidget {
  const ProgressActivityRow({
    super.key,
    required this.item,
    this.backgroundColor = ProgressPalette.slate5,
  });

  final ProgressActivityItem item;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final pal = progressSkillThemeFor(
      item.skillKey,
      metGoal: _activityScoreMetGoal(item.scoreText),
    );
    final String meta = item.cefrLevel != null && item.cefrLevel!.isNotEmpty
        ? '${pal.label} · ${item.cefrLevel} · ${item.dateShort}'
        : '${pal.label} · ${item.dateShort}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: ProgressPalette.slate100),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: pal.iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(pal.icon, size: 17, color: pal.accent),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    14,
                    weight: FontWeight.w700,
                    color: ProgressPalette.ink,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12,
                    color: ProgressPalette.inkSecondary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          if (item.scoreText.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: pal.badgeBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: pal.badgeBorder),
              ),
              child: Text(
                item.scoreText,
                maxLines: 1,
                softWrap: false,
                style: designHeading(13.5, color: pal.accent, height: 1.15)
                    .copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showProgressHistorySheet({
  required BuildContext context,
  required List<ProgressActivityItem> activities,
  VoidCallback? onOpenHistory,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _ProgressHistorySheet(
      activities: activities,
      onOpenHistory: onOpenHistory,
    ),
  );
}

class _ProgressHistorySheet extends StatefulWidget {
  const _ProgressHistorySheet({required this.activities, this.onOpenHistory});

  final List<ProgressActivityItem> activities;
  final VoidCallback? onOpenHistory;

  @override
  State<_ProgressHistorySheet> createState() => _ProgressHistorySheetState();
}

class _ProgressHistorySheetState extends State<_ProgressHistorySheet> {
  static const List<(String key, String label)> _filters = [
    ('ALL', 'Tất cả'),
    ('READING', 'Đọc'),
    ('LISTENING', 'Nghe'),
    ('GRAMMAR', 'Ngữ pháp'),
    ('VOCABULARY', 'Từ vựng'),
    ('SPEAKING', 'Nói AI'),
    ('WRITING', 'Viết AI'),
  ];

  String _selectedFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final List<ProgressActivityItem> filtered = _selectedFilter == 'ALL'
        ? widget.activities
        : widget.activities
              .where((a) => a.skillKey.toUpperCase() == _selectedFilter)
              .toList(growable: false);
    final String activeFilterLabel = _filters
        .firstWhere(
          (f) => f.$1 == _selectedFilter,
          orElse: () => ('ALL', 'Tất cả'),
        )
        .$2;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Lịch sử học tập',
      child: FractionallySizedBox(
        heightFactor: 0.84,
        child: Container(
          decoration: const BoxDecoration(
            color: ProgressPalette.slate25,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                color: ProgressPalette.white,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD6DF),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.history_rounded,
                            size: 22,
                            color: AppColors.primary700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lịch sử học tập',
                                maxLines: 1,
                                style: designHeading(
                                  17,
                                  color: ProgressPalette.ink,
                                  height: 1.2,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.activities.length} hoạt động gần đây',
                                maxLines: 1,
                                style: designText(
                                  12,
                                  color: ProgressPalette.inkSecondary,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: 'Đóng bảng lịch sử',
                          child: Material(
                            color: ProgressPalette.slate50,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              key: const Key('progressHistorySheetClose'),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => Navigator.of(context).pop(),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: ProgressPalette.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < _filters.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            _buildFilterChip(_filters[i].$1, _filters[i].$2),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: ProgressPalette.slate100,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: filtered.isEmpty
                      ? Center(
                          key: ValueKey('historyEmpty_$_selectedFilter'),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: ProgressSurfaceCard(
                              child: Text(
                                'Chưa có bài $activeFilterLabel',
                                textAlign: TextAlign.center,
                                style: designText(
                                  13,
                                  color: ProgressPalette.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          key: ValueKey('historyList_$_selectedFilter'),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 9),
                          itemBuilder: (_, index) => ProgressActivityRow(
                            item: filtered[index],
                            backgroundColor: ProgressPalette.white,
                          ),
                        ),
                ),
              ),
              if (widget.onOpenHistory != null)
                SafeArea(
                  top: false,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    decoration: const BoxDecoration(
                      color: ProgressPalette.white,
                      border: Border(
                        top: BorderSide(color: ProgressPalette.slate100),
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: ProgressActionPillButton(
                        key: const Key('learningHistory'),
                        label: 'Xem toàn bộ lịch sử →',
                        secondary: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenHistory!();
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final bool selected = _selectedFilter == key;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration chipDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          key: ValueKey('historyFilter_$key'),
          customBorder: const StadiumBorder(),
          onTap: () => setState(() => _selectedFilter = key),
          child: AnimatedContainer(
            duration: chipDur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: ShapeDecoration(
              color: selected
                  ? ProgressPalette.emerald700
                  : ProgressPalette.white,
              shape: StadiumBorder(
                side: BorderSide(
                  color: selected
                      ? ProgressPalette.emerald700
                      : ProgressPalette.slate200,
                ),
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: AnimatedDefaultTextStyle(
                duration: chipDur,
                curve: Curves.easeOutCubic,
                style: designText(
                  12,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? ProgressPalette.white
                      : ProgressPalette.inkSecondary,
                  height: 1.2,
                ),
                child: Text(label, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
