part of 'progress_charts_widgets.dart';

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
      label: context.tr('learning.progress.vocabMastered'),
      count: widget.data.mastered,
      fillColor: ProgressPalette.emerald700,
      textColor: ProgressPalette.emerald700,
    ),
    _DonutSegment(
      key: 'learning',
      label: context.tr('learning.progress.vocabLearning'),
      count: widget.data.learning,
      fillColor: ProgressPalette.petrol,
      textColor: ProgressPalette.petrolInk,
    ),
    _DonutSegment(
      key: 'due',
      label: context.tr('learning.progress.vocabDue'),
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
    String centerLabel = context.tr('learning.progress.vocabTotalCenter');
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
        ? context.tr(
            'learning.progress.vocabLast7Days',
            args: <String, Object?>{'count': data.reviewedLast7},
          )
        : data.reviewedWords > 0
        ? context.tr(
            'learning.progress.vocabReviewedCount',
            args: <String, Object?>{'count': data.reviewedWords},
          )
        : context.tr(
            'learning.progress.vocabTotalCount',
            args: <String, Object?>{'count': total},
          );
    final String ctaText = data.due > 0
        ? context.tr(
            'learning.progress.vocabReviewDueCta',
            args: <String, Object?>{'count': data.due},
          )
        : context.tr('learning.progress.vocabReviewCta');

    return ProgressSurfaceCard(
      key: const Key('progressVocabSrsCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.vocabSrsTitle'),
            icon: Icons.style_outlined,
            trailing: ProgressTonePill(
              label: context.tr(
                'learning.progress.vocabMasteredShort',
                args: <String, Object?>{'percent': data.masteryPercent},
              ),
            ),
          ),
          AppSpacing.gapH16,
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
                    if (i > 0) AppSpacing.gapH9,
                    _buildLegendRow(segs[i], total),
                  ],
                ],
              );

              if (stackVertical) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [donut, AppSpacing.gapH14, legend],
                );
              }
              return Row(
                children: [
                  donut,
                  AppSpacing.gapW16,
                  Expanded(child: legend),
                ],
              );
            },
          ),
          AppSpacing.gapH16,
          const Divider(
            height: 1,
            thickness: 1,
            color: ProgressPalette.slate50,
          ),
          AppSpacing.gapH14,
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
              AppSpacing.gapW8,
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
        color: AppColors.transparent,
        borderRadius: AppRadius.pill,
        child: InkWell(
          key: ValueKey('vocabDonut_${seg.key}'),
          borderRadius: AppRadius.pill,
          onTap: () => _toggle(seg.key),
          child: AnimatedContainer(
            duration: animDur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 42),
            padding: AppSpacing.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: active ? ProgressPalette.slate25 : ProgressPalette.white,
              borderRadius: AppRadius.pill,
              border: AppBorders.solid(active ? seg.fillColor : ProgressPalette.slate100, width: active ? 1.3 : 1.0),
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
                AppSpacing.gapW7,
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
                AppSpacing.gapW6,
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

