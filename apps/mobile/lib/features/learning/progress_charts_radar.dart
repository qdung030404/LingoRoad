part of 'progress_charts_widgets.dart';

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
                      label: skill.isLowSample
                          ? context.tr(
                              'learning.progress.radarSkillLowSample',
                              args: <String, Object?>{
                                'skill': pal.label,
                                'score': score,
                              },
                            )
                          : '${pal.label}: $score%',
                      child: AnimatedScale(
                        scale: isSel ? 1.04 : 1.0,
                        duration: chipAnimDur,
                        curve: kProgressSpringCurve,
                        child: Material(
                          color: AppColors.transparent,
                          borderRadius: AppRadius.smRadius,
                          child: InkWell(
                            key: ValueKey('radarLabel_${skill.skillKey}'),
                            borderRadius: AppRadius.smRadius,
                            onTap: () => widget.onSelect(i),
                            child: AnimatedContainer(
                              duration: chipAnimDur,
                              curve: Curves.easeOutCubic,
                              constraints: const BoxConstraints(minHeight: 38),
                              padding: AppSpacing.symmetric(horizontal: 6, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSel
                                    ? pal.cardTint
                                    : ProgressPalette.white,
                                borderRadius: AppRadius.smRadius,
                                border: AppBorders.solid(isSel
                                      ? pal.stripe
                                      : ProgressPalette.slate200, width: isSel ? 1.4 : 1.0),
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
                                  AppSpacing.gapH1_5,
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
                                        AppSpacing.gapW4,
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
      (0.50, AppColors.slate10, ProgressPalette.slate100, 1.0),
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
            AppColors.primary500Alpha30.withValues(alpha: 0.30 * revealT),
            AppColors.primary700Alpha14.withValues(alpha: 0.14 * revealT),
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

