part of 'progress_charts_widgets.dart';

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

