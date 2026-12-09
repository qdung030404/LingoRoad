part of 'progress_charts_widgets.dart';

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
        label: context.tr(
          'learning.progress.deltaPercentPoints',
          args: <String, Object?>{
            'sign': deltaPercent! >= 0 ? '+' : '',
            'delta': deltaPercent!,
          },
        ),
        tone: deltaPercent! >= 0
            ? ProgressPillTone.emerald
            : ProgressPillTone.warn,
      );
    } else if (last7Avg != null) {
      deltaPill = ProgressTonePill(
        label: last7Avg! >= 80
            ? context.tr('learning.progress.goalMet')
            : last7Avg! <= 50
            ? context.tr('learning.progress.needsImprovement')
            : context.tr('learning.progress.makingProgress'),
        tone: last7Avg! >= 80
            ? ProgressPillTone.emerald
            : last7Avg! <= 50
            ? ProgressPillTone.warn
            : ProgressPillTone.petrol,
      );
    } else if (showingCumulativeFallback) {
      deltaPill = ProgressTonePill(
        label: context.tr('learning.progress.noThisWeek'),
        tone: ProgressPillTone.neutral,
      );
    } else {
      deltaPill = ProgressTonePill(
        label: context.tr('learning.progress.noScoreYet'),
        tone: ProgressPillTone.neutral,
      );
    }

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final List<Widget> statTiles = <Widget>[];
    if (displayScore != null) {
      statTiles.add(
        _OverallScoreStatTile(
          label: context.tr('learning.progress.last7Days'),
          value: last7Avg != null ? '$last7Avg%' : '—',
          valueColor: last7Avg != null
              ? progressScoreAccentColor(last7Avg!)
              : ProgressPalette.inkTertiary,
          sublabel: last7Avg == null
              ? context.tr('learning.progress.noGradedItems')
              : (cumulativeAvg != null && cumulativeAvg == last7Avg
                    ? context.tr('learning.progress.equalsCumulativeAvg')
                    : context.tr('learning.progress.recentScore')),
          narrow: narrow,
        ),
      );
      if (prev7Avg != null) {
        statTiles.add(
          _OverallScoreStatTile(
            label: context.tr('learning.progress.prev7Days'),
            value: '$prev7Avg%',
            valueColor: progressScoreAccentColor(prev7Avg!),
            sublabel: context.tr('learning.progress.previousPeriod'),
            narrow: narrow,
          ),
        );
      }
      if (cumulativeAvg != null && cumulativeAvg != last7Avg) {
        statTiles.add(
          _OverallScoreStatTile(
            label: context.tr('learning.progress.allItems'),
            value: '$cumulativeAvg%',
            valueColor: progressScoreAccentColor(cumulativeAvg!),
            sublabel: context.tr('learning.progress.sinceBeginning'),
            narrow: narrow,
          ),
        );
      }
    }

    return ProgressSurfaceCard(
      key: const Key('progressOverallScoreCard'),
      padding: AppSpacing.symmetric(horizontal: narrow ? 14 : 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.overallScoreTitle'),
            icon: Icons.analytics_outlined,
            iconBackgroundColor: displayScore == null
                ? ProgressPalette.slate50
                : headerTheme.iconBg,
            iconColor: displayScore == null
                ? ProgressPalette.inkSecondary
                : headerTheme.accent,
            trailing: deltaPill,
          ),
          AppSpacing.gapH12,
          if (statTiles.isEmpty)
            Container(
              width: double.infinity,
              padding: AppSpacing.tileTallPadding,
              decoration: BoxDecoration(
                color: ProgressPalette.slate25,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.solid(ProgressPalette.slate100),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('learning.progress.noGradedLessons'),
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
                  AppSpacing.gapW8,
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
                    if (i > 0) AppSpacing.gapW(narrow ? 6 : 8),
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
      padding: AppSpacing.symmetric(horizontal: narrow ? 9 : 11, vertical: 10),
      decoration: BoxDecoration(
        color: ProgressPalette.slate25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(ProgressPalette.slate100),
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
          AppSpacing.gapH6,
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
          AppSpacing.gapH3,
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
      padding: AppSpacing.symmetric(horizontal: narrow ? 10 : 12, vertical: 10),
      decoration: BoxDecoration(
        color: ProgressPalette.white,
        borderRadius: AppRadius.cardCompactRadius,
        border: AppBorders.solid(borderColor, width: 1.2),
        boxShadow: [
          AppShadows.box(color: borderColor, offset: const Offset(0, 2.5)),
          AppShadows.box(
            color: AppColors.grey900Alpha05,
            offset: const Offset(0, 4),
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
          AppSpacing.gapH6,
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

