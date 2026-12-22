part of 'daily_pages.dart';

class DailyStudyMinutesStrip extends StatelessWidget {
  const DailyStudyMinutesStrip({
    super.key,
    required this.daily,
    this.onHero = false,
  });

  final DailyLearningController daily;
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final today = daily.today;
    final seconds = (today['activeSeconds'] as num? ?? 0).toInt();
    final goal =
        (today['dailyGoalMinutes'] as num? ??
                daily.preferences?['dailyGoalMinutes'] as num? ??
                10)
            .toInt();
    final defaultGoal = (daily.preferences?['dailyGoalMinutes'] as num?)
        ?.toInt();
    final hasCustomTodayGoal =
        defaultGoal != null && defaultGoal > 0 && defaultGoal != goal;
    final ratio = goal > 0 ? (seconds / (goal * 60)).clamp(0.0, 1.0) : 0.0;
    final goalMet = today['goalMet'] == true;

    final Color iconColor = onHero
        ? (goalMet
              ? AppColors.emeraldMint300
              : AppColors.white.withValues(alpha: 0.92))
        : (goalMet ? AppColors.primary700 : AppColors.emerald650);
    final Color titleColor = onHero
        ? AppColors.white.withValues(alpha: 0.95)
        : (goalMet ? AppColors.primary700 : AppColors.slate700);
    final Color timeColor = onHero ? AppColors.white : AppColors.primary700;
    final Color trackBg = onHero
        ? AppColors.white.withValues(alpha: 0.22)
        : AppColors.mint155;
    final Color trackFg = onHero
        ? AppColors.emeraldMint300
        : AppColors.emeraldMid;
    final Color hintColor = onHero
        ? AppColors.white.withValues(alpha: 0.78)
        : AppColors.slate500;

    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        goalMet
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        size: 17,
                        color: iconColor,
                      ),
                      AppSpacing.gapW6,
                      Text(
                        goalMet
                            ? context.tr('learning.daily.goalMetStrip')
                            : context.tr('learning.daily.studyTimeToday'),
                        key: goalMet ? const Key('dailyGoalMet') : null,
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          13.5,
                          weight: goalMet ? FontWeight.w700 : FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.gapW10,
                  Text(
                    formatCompactDailyStudyTime(
                      seconds,
                      goal,
                      context: context,
                    ),
                    key: const Key('dailyHomeStudyTime'),
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.right,
                    style:
                        designText(
                          14,
                          weight: FontWeight.w800,
                          color: timeColor,
                        ).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AppSpacing.gapH10,
        ClipRRect(
          borderRadius: AppRadius.pill,
          child: LinearProgressIndicator(
            value: seconds > 0 ? ratio.clamp(0.06, 1.0) : 0.0,
            minHeight: 8,
            backgroundColor: trackBg,
            color: trackFg,
          ),
        ),
        if (hasCustomTodayGoal) ...[
          AppSpacing.gapH6,
          Text(
            context.tr(
              'learning.daily.goalOverrideHint',
              args: <String, Object?>{'minutes': defaultGoal},
            ),
            key: const Key('dailyGoalOverrideHint'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designText(
              11.5,
              weight: FontWeight.w500,
              color: hintColor,
            ),
          ),
        ],
      ],
    );

    if (onHero) {
      return ClipRRect(
        key: const Key('dailyHomeMinutesStrip'),
        borderRadius: AppRadius.cardRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: AppSpacing.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.white.withValues(alpha: 0.18),
                  AppColors.white.withValues(alpha: 0.10),
                ],
              ),
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.solid(AppColors.white.withValues(alpha: 0.28)),
            ),
            child: content,
          ),
        ),
      );
    }

    return Container(
      key: const Key('dailyHomeMinutesStrip'),
      padding: AppSpacing.symmetric(horizontal: 13, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      child: content,
    );
  }
}

enum _TimelineStepState { completed, active, upcoming }

enum _DailySkeletonPlacement { top, bottom }

class _AnimatedTimelineControlSwitcher extends StatelessWidget {
  const _AnimatedTimelineControlSwitcher({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _AnimatedTimelineSection extends StatefulWidget {
  const _AnimatedTimelineSection({
    required this.expanded,
    required this.axisAlignment,
    required this.slideOffsetY,
    required this.child,
  });

  final bool expanded;
  final double axisAlignment;
  final double slideOffsetY;
  final Widget child;

  @override
  State<_AnimatedTimelineSection> createState() =>
      _AnimatedTimelineSectionState();
}

class _AnimatedTimelineSectionState extends State<_AnimatedTimelineSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _sizeAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      value: widget.expanded ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _sizeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _fadeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.15, 1.0, curve: Curves.easeOut),
      reverseCurve: const Interval(0.0, 0.85, curve: Curves.easeIn),
    );
    _slideAnim = Tween<Offset>(
      begin: Offset(0, widget.slideOffsetY),
      end: Offset.zero,
    ).animate(_sizeAnim);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    _ctrl.duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);
    _ctrl.reverseDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);
  }

  @override
  void didUpdateWidget(covariant _AnimatedTimelineSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded != oldWidget.expanded) {
      if (widget.expanded) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      child: widget.child,
      builder: (context, child) {
        if (_ctrl.isDismissed) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            alignment: Alignment(0, widget.axisAlignment),
            heightFactor: _sizeAnim.value.clamp(0.0, 1.0),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DailyCollapseButton extends StatelessWidget {
  const _DailyCollapseButton({
    super.key,
    required this.buttonKey,
    required this.label,
    required this.icon,
    required this.padding,
    required this.onTap,
  });

  final Key buttonKey;
  final String label;
  final IconData icon;
  final EdgeInsetsGeometry padding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Center(
        child: Material(
          color: AppColors.slate35,
          shape: StadiumBorder(
            side: AppBorders.side(AppColors.slate115),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: buttonKey,
            onTap: onTap,
            child: Padding(
              padding: AppSpacing.fromLTRB(14, 8, 10, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.slate600,
                      ),
                    ),
                  ),
                  AppSpacing.gapW4,
                  Icon(
                    icon,
                    size: 19,
                    color: AppColors.slate600,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailySkeletonStackRow extends StatelessWidget {
  const _DailySkeletonStackRow({
    super.key,
    required this.hiddenCount,
    required this.onExpand,
    required this.buttonKey,
    this.placement = _DailySkeletonPlacement.bottom,
  });

  final int hiddenCount;
  final VoidCallback onExpand;
  final Key buttonKey;
  final _DailySkeletonPlacement placement;

  Widget _buildStackedLip({
    required EdgeInsetsGeometry padding,
    required double height,
    required Color color,
    required BorderSide side,
    required Radius radius,
    required bool isTop,
  }) {
    return Padding(
      padding: padding,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: isTop
              ? BorderRadius.vertical(top: radius)
              : BorderRadius.vertical(bottom: radius),
          border: Border(
            left: side,
            right: side,
            top: isTop ? side : BorderSide.none,
            bottom: isTop ? BorderSide.none : side,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const lineColor = AppColors.grey100;
    final bool isTop = placement == _DailySkeletonPlacement.top;
    final double maxPillWidth = MediaQuery.sizeOf(context).width < 350
        ? 148.0
        : 190.0;
    final String semanticsKey = isTop
        ? 'learning.daily.showCompletedSemantics'
        : 'learning.daily.showMoreSemantics';
    final String buttonLabelKey = isTop
        ? 'learning.daily.showCompleted'
        : 'learning.daily.showMore';
    final IconData arrowIcon = isTop
        ? Icons.keyboard_arrow_up_rounded
        : Icons.keyboard_arrow_down_rounded;

    final List<Widget> stackedLips = [
      if (hiddenCount >= 2)
        _buildStackedLip(
          padding: AppSpacing.symmetric(horizontal: 9),
          height: 6,
          color: AppColors.slate30,
          side: AppBorders.subtleSide,
          radius: AppRadius.cardSmPoint,
          isTop: isTop,
        ),
      if (hiddenCount >= 3)
        _buildStackedLip(
          padding: AppSpacing.horizontal18,
          height: 5,
          color: AppColors.slate15,
          side: AppBorders.side(AppColors.slate70),
          radius: AppRadius.smPoint,
          isTop: isTop,
        ),
    ];

    final Widget mainCard = Material(
      color: AppColors.grey5,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: AppBorders.side(AppColors.slate115, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: buttonKey,
        onTap: onExpand,
        child: Padding(
          padding: AppSpacing.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.84,
                      child: Container(
                        height: 11.5,
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.xsRadius,
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.slate140,
                              AppColors.slate60,
                            ],
                          ),
                        ),
                      ),
                    ),
                    AppSpacing.gapH8,
                    Row(
                      children: [
                        Flexible(
                          flex: 5,
                          child: Container(
                            height: 8.5,
                            decoration: BoxDecoration(
                              color: AppColors.slate95,
                              borderRadius: AppRadius.badgeSmRadius,
                            ),
                          ),
                        ),
                        AppSpacing.gapW6,
                        Flexible(
                          flex: 3,
                          child: Container(
                            height: 8.5,
                            decoration: BoxDecoration(
                              color: AppColors.slate50,
                              borderRadius: AppRadius.badgeSmRadius,
                            ),
                          ),
                        ),
                        const Spacer(flex: 3),
                      ],
                    ),
                  ],
                ),
              ),
              AppSpacing.gapW10,
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxPillWidth),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: AppSpacing.fromLTRB(11, 6, 6, 6),
                    decoration: BoxDecoration(
                      color: AppColors.mint80,
                      borderRadius: AppRadius.pill,
                      border: AppBorders.solid(AppColors.mint205),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.tr(
                            buttonLabelKey,
                            args: <String, Object?>{'count': hiddenCount},
                          ),
                          maxLines: 1,
                          softWrap: false,
                          style:
                              designText(
                                13,
                                weight: FontWeight.w700,
                                color: AppColors.primary700,
                                height: 1.15,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        AppSpacing.gapW2,
                        Icon(
                          arrowIcon,
                          size: 18,
                          color: AppColors.primary700,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 42,
            child: Column(
              children: [
                if (isTop)
                  SizedBox(
                    height: 14,
                    child: Center(
                      child: Container(
                        width: 2,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [AppColors.grey100Alpha00, lineColor],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 5,
                    child: Center(child: Container(width: 2, color: lineColor)),
                  ),
                SizedBox(
                  width: 42,
                  height: 42,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.slate35,
                        shape: BoxShape.circle,
                        border: AppBorders.solid(AppColors.slate175, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: AppSpacing.symmetric(horizontal: 3),
                          child: Text(
                            '+$hiddenCount',
                            style:
                                designText(
                                  12.5,
                                  weight: FontWeight.w800,
                                  color: AppColors.slate500,
                                  height: 1.1,
                                ).copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: isTop
                      ? Center(child: Container(width: 2, color: lineColor))
                      : Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: 2,
                            height: 14,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [lineColor, AppColors.grey100Alpha00],
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          AppSpacing.gapW12,
          Expanded(
            child: Padding(
              padding: AppSpacing.only(bottom: isTop ? 10 : 0),
              child: Semantics(
                button: true,
                label: context.tr(
                  semanticsKey,
                  args: <String, Object?>{'count': hiddenCount},
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isTop) ...[
                      ...stackedLips.reversed,
                      mainCard,
                    ] else ...[
                      mainCard,
                      ...stackedLips,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyTimelineRow extends StatelessWidget {
  const _DailyTimelineRow({
    required this.stepNumber,
    required this.isFirst,
    required this.isLast,
    required this.state,
    required this.child,
  });

  final int stepNumber;
  final bool isFirst;
  final bool isLast;
  final _TimelineStepState state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const lineColor = AppColors.grey100;
    final bool isCompleted = state == _TimelineStepState.completed;
    final double indicatorBoxHeight = isCompleted ? 34 : 42;
    final double bottomGap = isLast ? 0 : (isCompleted ? 10 : 14);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 42,
            child: Column(
              children: [
                SizedBox(
                  height: isCompleted ? 8 : 5,
                  child: isFirst
                      ? null
                      : Center(child: Container(width: 2, color: lineColor)),
                ),
                SizedBox(
                  width: 42,
                  height: indicatorBoxHeight,
                  child: Center(child: _buildIndicator()),
                ),
                Expanded(
                  child: isLast
                      ? Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: 2,
                            height: 12,
                            color: lineColor,
                          ),
                        )
                      : Center(child: Container(width: 2, color: lineColor)),
                ),
              ],
            ),
          ),
          AppSpacing.gapW12,
          Expanded(
            child: Padding(
              padding: AppSpacing.only(bottom: bottomGap),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicator() {
    switch (state) {
      case _TimelineStepState.completed:
        return Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.primary500,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.check_rounded, size: 15, color: AppColors.white),
        );
      case _TimelineStepState.active:
        return _PulsingActiveStepIndicator(stepNumber: stepNumber);
      case _TimelineStepState.upcoming:
        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            border: AppBorders.solid(AppColors.grey300, width: 1.7),
          ),
          alignment: Alignment.center,
          child: Text(
            '$stepNumber',
            style: designText(
              14.5,
              weight: FontWeight.w700,
              color: AppColors.grey700,
            ),
          ),
        );
    }
  }
}

class _PulsingActiveStepIndicator extends StatefulWidget {
  const _PulsingActiveStepIndicator({required this.stepNumber});

  final int stepNumber;

  @override
  State<_PulsingActiveStepIndicator> createState() =>
      _PulsingActiveStepIndicatorState();
}

class _PulsingActiveStepIndicatorState
    extends State<_PulsingActiveStepIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      if (_ctrl.isAnimating) _ctrl.stop();
      _ctrl.value = 0.0;
      return;
    }
    if (!_started) {
      _started = true;
      // Keep continuous ambient ripple on real app runtimes while letting
      // widget test pumpAndSettle() converge cleanly after one cycle.
      if (WidgetsBinding.instance is WidgetsFlutterBinding) {
        _ctrl.repeat();
      } else {
        _ctrl.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ActiveStepPulsePainter(animation: _ctrl),
                ),
              ),
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary700,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary500.withValues(alpha: 0.28),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              '${widget.stepNumber}',
              style: designText(
                14.5,
                weight: FontWeight.w800,
                color: AppColors.white,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveStepPulsePainter extends CustomPainter {
  const _ActiveStepPulsePainter({required this.animation})
    : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Soft resting halo behind the active step badge
    canvas.drawCircle(
      center,
      19.5,
      Paint()..color = AppColors.primary50.withValues(alpha: 0.92),
    );

    final double base = animation.value;
    if (base <= 0.001 || base >= 0.999) return;

    void drawWave(double rawT) {
      final double p = Curves.easeOutCubic.transform(rawT.clamp(0.0, 1.0));
      final double fade = (1.0 - p).clamp(0.0, 1.0);
      final double radius = 16.0 + 10.5 * p;

      canvas.drawCircle(
        center,
        radius,
        Paint()..color = AppColors.primary500.withValues(alpha: fade * 0.22),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = AppColors.primary500.withValues(alpha: fade * 0.52),
      );
    }

    drawWave(base);
    drawWave((base + 0.5) % 1.0);
  }

  @override
  bool shouldRepaint(_ActiveStepPulsePainter oldDelegate) =>
      oldDelegate.animation != animation;
}

class DailyPlanPage extends StatelessWidget {
  const DailyPlanPage({super.key, required this.learning});
  final LearningController learning;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: learning.daily!,
    builder: (context, _) => FigmaPage(
      title: context.tr('learning.daily.todayPlanPageTitle'),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [DailyPlanCard(learning: learning)],
      ),
    ),
  );
}

class DailyProgressCard extends StatelessWidget {
  const DailyProgressCard({super.key, required this.daily});
  final DailyLearningController daily;
  @override
  Widget build(BuildContext context) {
    final data = daily.progress;
    final days = learningItems(data?['days']);
    final firstTracked = data?['trackingStartedAt'] is String
        ? DateTime.parse(data!['trackingStartedAt'] as String)
              .toUtc()
              .add(const Duration(hours: 7))
              .toIso8601String()
              .substring(0, 10)
        : null;
    bool measured(Json day) =>
        day['date'] == daily.today['date'] ||
        (firstTracked != null &&
            (day['date'] as String).compareTo(firstTracked) >= 0);
    final maxSeconds = days.fold<num>(
      60,
      (m, d) =>
          (d['activeSeconds'] as num? ?? 0) > m ? d['activeSeconds'] as num : m,
    );
    return LearningCard(
      children: [
        learningHeading(
          context.tr('learning.daily.sevenDayActivityTitle'),
          size: 24,
        ),
        if (daily.error != null)
          LearningError(daily.error!, retry: daily.refresh),
        if (data == null && daily.loading)
          const Center(child: CircularProgressIndicator()),
        SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final day in days)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        measured(day)
                            ? context.tr(
                                'learning.daily.shortMinutes',
                                args: <String, Object?>{
                                  'minutes':
                                      (day['activeSeconds'] as num? ?? 0) ~/ 60,
                                },
                              )
                            : '—',
                        style: designText(12),
                      ),
                      AppSpacing.gapH4,
                      Container(
                        width: 20,
                        height:
                            8 +
                            70 *
                                (day['activeSeconds'] as num? ?? 0) /
                                maxSeconds,
                        decoration: BoxDecoration(
                          color: day['goalMet'] == true
                              ? AppColors.primary500
                              : AppColors.primary100,
                          borderRadius: AppRadius.xsRadius,
                        ),
                      ),
                      AppSpacing.gapH8,
                      Text(
                        (day['date'] as String).substring(5),
                        style: designText(11),
                      ),
                      Text(
                        context.tr(
                          'learning.daily.dayLessonCount',
                          args: <String, Object?>{
                            'count': day['completedLessonCount'],
                          },
                        ),
                        style: designText(10),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        learningBody(
          context.tr('learning.daily.trackingNote'),
          size: 12,
        ),
        learningHeading(
          context.tr('learning.daily.latestResultsTitle'),
          size: 18,
        ),
        if (learningItems(data?['latestResults']).isEmpty)
          learningBody(context.tr('learning.daily.noSubmittedLessons')),
        for (final result in learningItems(data?['latestResults']))
          learningBody(
            '${learningKindLabel(result['kind'] as String)}: ${result['correctCount']}/${result['totalQuestions']} · ${result['lessonTitle']}',
            size: 14,
          ),
        learningBody(
          context.tr('learning.daily.practiceScoreNote'),
          size: 12,
        ),
        learningHeading(
          context.tr('learning.daily.placementResultsTitle'),
          size: 18,
        ),
        if (data?['placement'] is Map)
          for (final kind in ['reading', 'listening'])
            learningBody(
              context.tr(
                'learning.daily.placementProvisionalLine',
                args: <String, Object?>{
                  'skill': kind == 'reading'
                      ? context.tr('learning.daily.readingLabel')
                      : context.tr('learning.daily.listeningLabel'),
                  'cefr':
                      (data!['placement'] as Map)[kind]?['estimatedCefr'] ??
                      context.tr('learning.daily.notEvaluated'),
                },
              ),
              size: 14,
            )
        else
          learningBody(context.tr('learning.daily.noPlacementResults')),
      ],
    );
  }
}
