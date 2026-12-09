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

    String selSubtitle = context.tr(
      'learning.progress.heatmapZeroLessonsNoStudy',
    );
    String selMetric = context.tr('learning.progress.minutesValue', args: <String, Object?>{'minutes': 0});
    Color metricColor = ProgressPalette.inkSecondary;
    if (sel != null) {
      final bool hasAct = sel.lessons > 0 || sel.hasActivity;
      if (!sel.measured) {
        if (hasAct) {
          selSubtitle = context.tr(
            'learning.progress.heatmapActivitiesNoDuration',
            args: <String, Object?>{'count': math.max(1, sel.lessons)},
          );
          selMetric = context.tr('learning.progress.unmeasuredMinutes');
          metricColor = ProgressPalette.emerald700;
        } else {
          selSubtitle = context.tr('learning.progress.heatmapZeroNoDuration');
          selMetric = '—';
          metricColor = ProgressPalette.inkSecondary;
        }
      } else if (sel.goalMet) {
        selSubtitle = context.tr(
          'learning.progress.heatmapLessonsGoalMet',
          args: <String, Object?>{'count': sel.lessons},
        );
        selMetric = context.tr(
          'learning.progress.minutesValue',
          args: <String, Object?>{'minutes': sel.minutes},
        );
        metricColor = ProgressPalette.emerald700;
      } else if (sel.minutes == 0 && hasAct) {
        selSubtitle = context.tr(
          'learning.progress.heatmapActivitiesUnderMin',
          args: <String, Object?>{'count': math.max(1, sel.lessons)},
        );
        selMetric = context.tr('learning.progress.lessThanOneMinute');
        metricColor = ProgressPalette.emerald700;
      } else if (sel.minutes > 0) {
        selSubtitle = context.tr(
          'learning.progress.heatmapLessonsStudied',
          args: <String, Object?>{'count': sel.lessons},
        );
        selMetric = context.tr(
          'learning.progress.minutesValue',
          args: <String, Object?>{'minutes': sel.minutes},
        );
        metricColor = ProgressPalette.warningInk;
      } else {
        selSubtitle = context.tr(
          'learning.progress.heatmapLessonsNoStudy',
          args: <String, Object?>{'count': sel.lessons},
        );
        selMetric = context.tr(
          'learning.progress.minutesValue',
          args: <String, Object?>{'minutes': 0},
        );
        metricColor = ProgressPalette.inkSecondary;
      }
    }

    final bool hasPartialTrackedWindow =
        widget.trackedDays28 > 0 && widget.trackedDays28 < 28;
    final bool hasFirstDate =
        widget.firstTrackedDateShort != null &&
        widget.firstTrackedDateShort!.isNotEmpty;
    final String headerPillLabel = widget.trackedDays28 == 0
        ? context.tr('learning.progress.noData')
        : hasPartialTrackedWindow
        ? (hasFirstDate
              ? context.tr(
                  'learning.progress.sinceDate',
                  args: <String, Object?>{'date': widget.firstTrackedDateShort},
                )
              : context.tr(
                  'learning.progress.studiedDays',
                  args: <String, Object?>{'days': widget.activeDays28},
                ))
        : context.tr(
            'learning.progress.studiedDaysOf28',
            args: <String, Object?>{'days': widget.activeDays28},
          );

    final List<String> weekdays = <String>[
      context.tr('learning.progress.weekdayMon'),
      context.tr('learning.progress.weekdayTue'),
      context.tr('learning.progress.weekdayWed'),
      context.tr('learning.progress.weekdayThu'),
      context.tr('learning.progress.weekdayFri'),
      context.tr('learning.progress.weekdaySat'),
      context.tr('learning.progress.weekdaySun'),
    ];

    return ProgressSurfaceCard(
      key: const Key('progressHeatmapCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.tabRhythm'),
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
            AppSpacing.gapH6,
            Text(
              context.tr(
                'learning.progress.heatmapTrackedSubtitle',
                args: <String, Object?>{
                  'active': widget.activeDays28,
                  'tracked': widget.trackedDays28,
                },
              ),
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.3,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
          AppSpacing.gapH14,
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) AppSpacing.gapW(gap),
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
          AppSpacing.gapH8,
          for (var r = 0; r < rowCount; r++) ...[
            if (r > 0) AppSpacing.gapH(gap),
            Row(
              children: [
                for (var c = 0; c < 7; c++) ...[
                  if (c > 0) AppSpacing.gapW(gap),
                  Expanded(child: _buildSlot(r * 7 + c, idx, narrow)),
                ],
              ],
            ),
          ],
          AppSpacing.gapH12,
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                key: const Key('progressHeatmapLegendRow'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeatmapLegendItem(
                    label: context.tr('learning.progress.noData'),
                    background: AppColors.slate20,
                    borderColor: ProgressPalette.slateDashed,
                    dashed: true,
                  ),
                  AppSpacing.gapW10,
                  _HeatmapLegendItem(
                    label: context.tr('learning.progress.noStudy'),
                    background: ProgressPalette.slate50,
                    borderColor: AppColors.slate145,
                  ),
                  AppSpacing.gapW10,
                  _HeatmapLegendItem(
                    label: context.tr('learning.progress.studied'),
                    background: ProgressPalette.emerald50,
                    borderColor: ProgressPalette.emerald200,
                  ),
                  AppSpacing.gapW10,
                  _HeatmapLegendItem(
                    label: context.tr('learning.progress.goalMet'),
                    background: ProgressPalette.emerald700,
                    borderColor: AppColors.emeraldLeaf,
                  ),
                ],
              ),
            ),
          ),
          if (sel != null) ...[
            AppSpacing.gapH14,
            ProgressReadoutStrip(
              title:
                  '${sel.weekdayLabel}, ${sel.dateShort}${sel.isToday ? ' · ${context.tr('learning.progress.today')}' : ''}',
              subtitle: selSubtitle,
              metric: selMetric,
              metricColor: metricColor,
              footer: Row(
                children: [
                  Expanded(
                    child: _HeatmapNavButton(
                      key: const Key('progressHeatmapPrev'),
                      label: context.tr('learning.progress.prevDay'),
                      enabled: idx > 0,
                      onPressed: () => _step(-1),
                    ),
                  ),
                  AppSpacing.gapW8,
                  Expanded(
                    child: _HeatmapNavButton(
                      key: const Key('progressHeatmapNext'),
                      label: context.tr('learning.progress.nextDay'),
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
        ? AppColors.slate20
        : ProgressPalette.slate50;
    final Color border = goalMet
        ? AppColors.emeraldLeaf
        : studied
        ? ProgressPalette.emerald200
        : untracked
        ? ProgressPalette.slateDashed
        : AppColors.slate145;
    final Color fg = goalMet
        ? ProgressPalette.white
        : studied
        ? ProgressPalette.emerald700
        : untracked
        ? AppColors.slate400
        : ProgressPalette.inkSecondary;

    final String stateLabel = goalMet
        ? context.tr('learning.progress.goalMet')
        : studied
        ? context.tr('learning.progress.studied')
        : untracked
        ? context.tr('learning.progress.noData')
        : context.tr('learning.progress.noStudy');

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
        borderRadius: AppRadius.all(innerRadius),
        border: untracked ? null : AppBorders.solid(border),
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
      child: Padding(padding: AppSpacing.all(cellInset), child: innerBox),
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
        label: !cell.measured
            ? '${cell.weekdayLabel} ${cell.dateShort}: $stateLabel'
            : context.tr(
                'learning.progress.heatmapCellMinutes',
                args: <String, Object?>{
                  'weekday': cell.weekdayLabel,
                  'date': cell.dateShort,
                  'state': stateLabel,
                  'minutes': cell.minutes,
                },
              ),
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
      AppRadius.point(math.max(4.0, innerRadius + offset)),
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
        borderRadius: AppRadius.tinyRadius,
        border: dashed ? null : AppBorders.solid(borderColor),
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
        AppSpacing.gapW4,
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
        borderRadius: AppRadius.smRadius,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: AppRadius.smRadius,
          child: AnimatedOpacity(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 160),
            opacity: enabled ? 1.0 : 0.45,
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: AppSpacing.chipCompactPadding,
              decoration: BoxDecoration(
                borderRadius: AppRadius.smRadius,
                border: AppBorders.solid(ProgressPalette.slate200),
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

