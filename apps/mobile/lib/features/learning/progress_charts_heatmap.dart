part of 'progress_charts_widgets.dart';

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

