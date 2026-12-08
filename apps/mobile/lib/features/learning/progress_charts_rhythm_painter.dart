part of 'progress_charts_widgets.dart';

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

