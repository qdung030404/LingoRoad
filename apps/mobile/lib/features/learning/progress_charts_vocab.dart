part of 'progress_charts_widgets.dart';

// =============================================================================
// CHART 5A: VOCAB SRS 3-SEGMENT DONUT
// =============================================================================

class ProgressVocabSrsCard extends StatefulWidget {
  const ProgressVocabSrsCard({
    super.key,
    required this.data,
    this.onReviewVocabulary,
    this.cardKey = const Key('progressVocabSrsCard'),
    this.title = 'Từ vựng SRS',
    this.onHeaderTap,
    this.legendKeyPrefix = 'vocabDonut_',
    this.totalCountKey,
    this.masteredCountKey,
    this.dueCountKey,
    this.actionButtonKey = const Key('progressVocabReviewBtn'),
    this.zeroDueActionLabel,
    this.emptyActionLabel,
    this.disableActionWhenEmpty = false,
    this.actionInHeader = false,
    this.bottomSection,
  });

  final ProgressVocabSrs data;
  final VoidCallback? onReviewVocabulary;
  final Key cardKey;
  final String title;
  final VoidCallback? onHeaderTap;
  final String legendKeyPrefix;
  final Key? totalCountKey;
  final Key? masteredCountKey;
  final Key? dueCountKey;
  final Key actionButtonKey;
  final String? zeroDueActionLabel;
  final String? emptyActionLabel;
  final bool disableActionWhenEmpty;
  final bool actionInHeader;
  final Widget? bottomSection;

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
      countKey: widget.masteredCountKey,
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
      countKey: widget.dueCountKey,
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
    final double scale = size / 180.0;
    final double rMid = 65.0 * scale;
    final double baseStrokeW = 20.0 * scale;
    final double capRad = math.asin((baseStrokeW / (2.0 * rMid)).clamp(0.0, 0.95));
    final arcs = _computeDonutArcs(segs, total, capRad: capRad);
    for (final arc in arcs) {
      if (angle >= arc.slotStart && angle <= arc.slotStart + arc.slotSpan) {
        _toggle(arc.segment.key);
        return;
      }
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
    final bool actionDisabled = widget.disableActionWhenEmpty && total == 0;
    final String ctaText = actionDisabled
        ? (widget.emptyActionLabel ?? context.tr('learning.vocab.reviewAction'))
        : data.due > 0
        ? context.tr(
            'learning.progress.vocabReviewDueCta',
            args: <String, Object?>{'count': data.due},
          )
        : (widget.zeroDueActionLabel ??
            context.tr('learning.progress.vocabReviewCta'));
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double cardPad = narrow ? 12 : 15;

    final Widget headerActionButton = Material(
      color: actionDisabled
          ? ProgressPalette.slate100
          : ProgressPalette.emerald700,
      shape: const StadiumBorder(),
      child: InkWell(
        key: widget.actionButtonKey,
        onTap: actionDisabled ? null : widget.onReviewVocabulary,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34, maxWidth: 148),
          child: Padding(
            padding: AppSpacing.symmetric(horizontal: 12, vertical: 6),
            child: Center(
              widthFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ctaText,
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    13,
                    weight: FontWeight.w700,
                    color: actionDisabled
                        ? ProgressPalette.inkTertiary
                        : ProgressPalette.white,
                    height: 1.15,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final Widget header = ProgressCardHeader(
      title: widget.title,
      icon: Icons.style_outlined,
      trailing: widget.actionInHeader
          ? headerActionButton
          : ProgressTonePill(
              label: context.tr(
                'learning.progress.vocabMasteredShort',
                args: <String, Object?>{'percent': data.masteryPercent},
              ),
            ),
    );

    final bool renderCenterAsWidget =
        widget.actionInHeader && widget.totalCountKey != null;

    final Widget footNoteWidget = Text(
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
    );

    return ProgressSurfaceCard(
      key: widget.cardKey,
      padding: widget.bottomSection != null ? EdgeInsets.zero : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: widget.bottomSection != null
                ? AppSpacing.fromLTRB(cardPad, cardPad, cardPad, 14)
                : EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onHeaderTap != null)
                  InkWell(
                    borderRadius: AppRadius.cardSm,
                    onTap: widget.onHeaderTap,
                    child: header,
                  )
                else
                  header,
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
                          onTapUp: (details) => _handleDonutTap(
                            details.localPosition,
                            donutSize,
                            segs,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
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
                                      paintCenterText: !renderCenterAsWidget,
                                      sweepAnimation: _sweepCtrl,
                                      focusAnimation: _focusCtrl,
                                      repaint: _painterRepaint,
                                    ),
                                  ),
                                ),
                              ),
                              if (renderCenterAsWidget)
                                IgnorePointer(
                                  child: Padding(
                                    padding: AppSpacing.all(donutSize * 0.19),
                                    child: AnimatedBuilder(
                                      animation: _painterRepaint,
                                      builder: (context, _) {
                                        final double sweepT = Curves
                                            .easeOutCubic
                                            .transform(
                                              _sweepCtrl.value.clamp(0.0, 1.0),
                                            );
                                        final double arcT = Curves.easeOutCubic
                                            .transform(
                                              _focusCtrl.value.clamp(0.0, 1.0),
                                            );
                                        final double activeProgress =
                                            _selectedKey != null
                                            ? arcT
                                            : sweepT;
                                        final int displayedNum =
                                            activeProgress >= 0.999
                                            ? centerNum
                                            : (centerNum * activeProgress)
                                                  .round();
                                        final double centerAlpha =
                                            ((activeProgress - 0.1) / 0.9)
                                                .clamp(0.0, 1.0);
                                        final double scale = donutSize / 180.0;
                                        return FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '$displayedNum',
                                                key: _selectedKey == null
                                                    ? widget.totalCountKey
                                                    : null,
                                                maxLines: 1,
                                                softWrap: false,
                                                style:
                                                    designHeading(
                                                      30 * scale,
                                                      color: centerColor
                                                          .withValues(
                                                            alpha: centerAlpha,
                                                          ),
                                                      height: 1.05,
                                                    ).copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                              ),
                                              AppSpacing.gapH2,
                                              Text(
                                                centerLabel,
                                                maxLines: 1,
                                                softWrap: false,
                                                style: designText(
                                                  11.5,
                                                  weight: FontWeight.w600,
                                                  color: ProgressPalette
                                                      .inkSecondary
                                                      .withValues(
                                                        alpha: centerAlpha,
                                                      ),
                                                  height: 1.15,
                                                ),
                                              ),
                                            ],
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

                    final Widget legend = Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < segs.length; i++) ...[
                          if (i > 0) AppSpacing.gapH9,
                          _buildLegendRow(segs[i], total),
                        ],
                      ],
                    );

                    if (stackVertical) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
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
                if (!widget.actionInHeader) ...[
                  AppSpacing.gapH16,
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: ProgressPalette.slate50,
                  ),
                  AppSpacing.gapH14,
                  Row(
                    children: [
                      Expanded(child: footNoteWidget),
                      AppSpacing.gapW8,
                      ProgressActionPillButton(
                        key: widget.actionButtonKey,
                        label: ctaText,
                        onPressed: actionDisabled
                            ? null
                            : widget.onReviewVocabulary,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (widget.bottomSection != null) ...[
            const Divider(
              height: 1,
              thickness: 1,
              color: ProgressPalette.slate50,
            ),
            widget.bottomSection!,
          ],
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
          key: ValueKey('${widget.legendKeyPrefix}${seg.key}'),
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
                if (seg.countKey != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${seg.count}',
                        key: seg.countKey,
                        maxLines: 1,
                        softWrap: false,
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
                      Text(
                        ' ($pct%)',
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          12,
                          weight: FontWeight.w500,
                          color: ProgressPalette.inkTertiary,
                          height: 1.2,
                        ),
                      ),
                    ],
                  )
                else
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
    this.countKey,
  });

  final String key;
  final String label;
  final int count;
  final Color fillColor;
  final Color textColor;
  final Key? countKey;
}

class _ComputedDonutArc {
  const _ComputedDonutArc({
    required this.segment,
    required this.slotStart,
    required this.slotSpan,
    required this.drawStart,
    required this.drawSweep,
  });

  final _DonutSegment segment;
  final double slotStart;
  final double slotSpan;
  final double drawStart;
  final double drawSweep;
}

List<_ComputedDonutArc> _computeDonutArcs(
  List<_DonutSegment> segments,
  int total, {
  required double capRad,
  double gapRad = 0.095,
}) {
  final nonEmpty = [
    for (final s in segments)
      if (s.count > 0) s,
  ];
  if (total <= 0 || nonEmpty.isEmpty) return const [];
  if (nonEmpty.length == 1) {
    return [
      _ComputedDonutArc(
        segment: nonEmpty.first,
        slotStart: 0.0,
        slotSpan: math.pi * 2,
        drawStart: -math.pi / 2 + capRad,
        drawSweep: math.max(0.005, math.pi * 2 - capRad * 2),
      ),
    ];
  }

  final int k = nonEmpty.length;
  final double reservedPerSeg = capRad * 2 + gapRad;
  final double distributable = math.max(
    0.0,
    math.pi * 2 - reservedPerSeg * k,
  );
  final int sumCount = nonEmpty.fold<int>(0, (acc, s) => acc + s.count);

  double cursor = 0.0;
  final List<_ComputedDonutArc> result = [];
  for (final seg in nonEmpty) {
    final double weight = sumCount > 0 ? seg.count / sumCount : 1.0 / k;
    final double coreSweep = weight * distributable;
    final double slotSpan = reservedPerSeg + coreSweep;
    final double drawStart = -math.pi / 2 + cursor + gapRad / 2 + capRad;
    final double drawSweep = math.max(0.002, coreSweep);
    result.add(
      _ComputedDonutArc(
        segment: seg,
        slotStart: cursor,
        slotSpan: slotSpan,
        drawStart: drawStart,
        drawSweep: drawSweep,
      ),
    );
    cursor += slotSpan;
  }
  return result;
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
    this.paintCenterText = true,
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
  final bool paintCenterText;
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
    final double baseCap = capAngle(baseStrokeW);

    final double sweepT = Curves.easeOutCubic.transform(
      sweepAnimation.value.clamp(0.0, 1.0),
    );
    final double arcT = Curves.easeOutCubic.transform(
      focusAnimation.value.clamp(0.0, 1.0),
    );

    final arcs = _computeDonutArcs(segments, total, capRad: baseCap);

    // Draw background ring only when empty (or faintly while sweeping in)
    // so separated segments have crisp white gaps with zero visual bridging.
    if (arcs.isEmpty) {
      canvas.drawCircle(
        center,
        rMid,
        Paint()
          ..color = ProgressPalette.slate50
          ..style = PaintingStyle.stroke
          ..strokeWidth = baseStrokeW,
      );
    } else if (selectedKey == null && sweepT < 0.98) {
      canvas.drawCircle(
        center,
        rMid,
        Paint()
          ..color = ProgressPalette.slate50.withValues(
            alpha: (1.0 - sweepT).clamp(0.0, 1.0) * 0.7,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = baseStrokeW,
      );
    }

    if (arcs.isNotEmpty && sweepT > 0.005) {
      final int nonEmptyCount = arcs.length;
      if (selectedKey == null) {
        if (nonEmptyCount == 1) {
          final seg = arcs.first.segment;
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
            canvas.drawArc(
              arcRect,
              -math.pi / 2 + baseCap,
              math.max(0.005, (math.pi * 2 - baseCap * 2) * sweepT),
              false,
              Paint()
                ..color = seg.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
        } else {
          final double sweepCursor = sweepT * math.pi * 2;
          for (final arc in arcs) {
            final double localT = ((sweepCursor - arc.slotStart) / arc.slotSpan)
                .clamp(0.0, 1.0);
            if (localT <= 0.005) break;

            canvas.drawArc(
              arcRect,
              arc.drawStart,
              math.max(0.002, arc.drawSweep * localT),
              false,
              Paint()
                ..color = arc.segment.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
        }
      } else {
        // Draw muted separated base arcs first, then highlight the selected arc.
        _ComputedDonutArc? activeArc;
        for (final arc in arcs) {
          if (nonEmptyCount == 1) {
            canvas.drawCircle(
              center,
              rMid,
              Paint()
                ..color = arc.segment.fillColor.withValues(alpha: 0.18)
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW,
            );
          } else {
            canvas.drawArc(
              arcRect,
              arc.drawStart,
              arc.drawSweep,
              false,
              Paint()
                ..color = arc.segment.fillColor.withValues(alpha: 0.18)
                ..style = PaintingStyle.stroke
                ..strokeWidth = baseStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
          if (arc.segment.key == selectedKey) {
            activeArc = arc;
          }
        }

        if (activeArc != null && arcT > 0.005) {
          final double activeStrokeW = (20.0 + 3.0 * arcT) * scale;
          if (nonEmptyCount == 1) {
            if (arcT >= 0.999) {
              canvas.drawCircle(
                center,
                rMid,
                Paint()
                  ..color = activeArc.segment.fillColor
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
                  ..color = activeArc.segment.fillColor
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = activeStrokeW
                  ..strokeCap = StrokeCap.round,
              );
            }
          } else {
            final double capDelta = math.max(
              0.0,
              capAngle(activeStrokeW) - baseCap,
            );
            final double inset = math.min(capDelta, activeArc.drawSweep * 0.45);
            final double arcStart = activeArc.drawStart + inset;
            final double fullSweep = math.max(
              0.002,
              activeArc.drawSweep - inset * 2,
            );
            final double curSweep = math.max(0.002, fullSweep * arcT);

            canvas.drawArc(
              arcRect,
              arcStart,
              curSweep,
              false,
              Paint()
                ..color = activeArc.segment.fillColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = activeStrokeW
                ..strokeCap = StrokeCap.round,
            );
          }
        }
      }
    }

    if (!paintCenterText) return;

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
      paintCenterText != oldDelegate.paintCenterText ||
      sweepAnimation != oldDelegate.sweepAnimation ||
      focusAnimation != oldDelegate.focusAnimation;
}

// =============================================================================
// CURRICULUM SUMMARY CARD (TAB 2: GIÁO TRÌNH A1-C2) & DISTRIBUTION SHEET
// =============================================================================

