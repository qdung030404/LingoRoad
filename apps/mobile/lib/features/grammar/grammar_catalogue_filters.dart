part of 'grammar_catalogue_view.dart';

class _FilterRevealBox extends StatefulWidget {
  const _FilterRevealBox({required this.filterKey, required this.child});

  final String filterKey;
  final Widget child;

  @override
  State<_FilterRevealBox> createState() => _FilterRevealBoxState();
}

class _FilterRevealBoxState extends State<_FilterRevealBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.15,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _FilterRevealBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: AnimatedBuilder(
        animation: _curved,
        builder: (BuildContext context, Widget? child) => Transform.translate(
          offset: Offset(0, 12 * (1 - _curved.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

class _SliverFilterReveal extends StatefulWidget {
  const _SliverFilterReveal({
    required this.filterKey,
    required this.sliverBuilder,
  });

  final String filterKey;
  final Widget Function(BuildContext context, Animation<double> reveal)
  sliverBuilder;

  @override
  State<_SliverFilterReveal> createState() => _SliverFilterRevealState();
}

class _SliverFilterRevealState extends State<_SliverFilterReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.15,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _SliverFilterReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(
      opacity: _opacity,
      sliver: widget.sliverBuilder(context, _curved),
    );
  }
}

class _FilterFadeGlideText extends StatefulWidget {
  const _FilterFadeGlideText({
    required this.text,
    required this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  final String text;
  final TextStyle style;
  final int maxLines;
  final TextOverflow overflow;

  @override
  State<_FilterFadeGlideText> createState() => _FilterFadeGlideTextState();
}

class _FilterFadeGlideTextState extends State<_FilterFadeGlideText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.2,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _FilterFadeGlideText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: AnimatedBuilder(
        animation: _curved,
        builder: (BuildContext context, Widget? child) => Transform.translate(
          offset: Offset(0, 4 * (1 - _curved.value)),
          child: child,
        ),
        child: Text(
          widget.text,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
          style: widget.style,
        ),
      ),
    );
  }
}

class _DropdownOptionRow extends StatelessWidget {
  const _DropdownOptionRow({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.transparent,
      borderRadius: AppRadius.controlSmRadius,
      child: InkWell(
        borderRadius: AppRadius.controlSmRadius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: AppSpacing.chipCompactPadding,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.custom(
                    size: AppTextSizes.md,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary700 : AppColors.grey900,
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Text(
                '$count',
                style: AppTextStyles.tabular(
                  size: AppTextSizes.sm,
                  weight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GrammarGroupHeaderBox extends StatelessWidget {
  const _GrammarGroupHeaderBox({
    required this.metrics,
    required this.filteredGroup,
    required this.totalInGroup,
    required this.expanded,
    required this.branchesVisible,
    required this.description,
    required this.cefrSpan,
    required this.doneCount,
    required this.inProgressCount,
    required this.onToggle,
  });

  final _GrammarTreeMetrics metrics;
  final GrammarFilteredGroup filteredGroup;
  final int totalInGroup;
  final bool expanded;
  final bool branchesVisible;
  final String description;
  final String cefrSpan;
  final int doneCount;
  final int inProgressCount;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final GrammarTreeNode group = filteredGroup.group;
    final List<GrammarTreeNode> topics = filteredGroup.topics;
    final BorderRadius cardRadius = branchesVisible
        ? AppRadius.topCardLg
        : AppRadius.cardRadius;
    final BorderSide borderSide = AppBorders.side(
      branchesVisible ? _kExpandedCardBorder : AppColors.grey100,
    );
    final String countLabel = topics.length < totalInGroup
        ? context.tr(
            'grammar.catalogue.topicCountFraction',
            args: <String, Object?>{
              'visible': topics.length,
              'total': totalInGroup,
            },
          )
        : context.tr(
            'grammar.catalogue.topicCount',
            args: <String, Object?>{'count': topics.length},
          );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey5,
        borderRadius: cardRadius,
        border: Border(
          top: borderSide,
          left: borderSide,
          right: borderSide,
          bottom: branchesVisible ? AppBorders.none : borderSide,
        ),
        boxShadow: branchesVisible ? AppShadows.filterBar : null,
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: cardRadius,
        child: InkWell(
          key: ValueKey<String>('grammar-group-${group.code}'),
          borderRadius: cardRadius,
          onTap: onToggle,
          child: CustomPaint(
            painter: branchesVisible
                ? _TreeStemPainter(
                    spineX: metrics.spineX,
                    startY: metrics.iconBottomY,
                  )
                : null,
            child: Padding(
              padding: AppSpacing.fromLTRB(
                metrics.cardPadX,
                metrics.cardPadY,
                metrics.cardPadX,
                branchesVisible ? AppSpacing.s9 : metrics.cardPadY,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: metrics.iconSize,
                    height: metrics.iconSize,
                    margin: AppSpacing.top1,
                    decoration: BoxDecoration(
                      color: AppColors.primary25,
                      borderRadius: AppRadius.all(metrics.iconRadius),
                      border: AppBorders.solid(
                        AppColors.primary100.withValues(alpha: 0.75),
                      ),
                    ),
                    child: Icon(
                      _groupIcon(group.code),
                      color: AppColors.primary700,
                      size: metrics.iconSvgSize,
                    ),
                  ),
                  AppSpacing.gapW(metrics.iconGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    group.titleVi,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: designHeading(
                                      metrics.compact ? 17 : AppTextSizes.headline,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (description.isNotEmpty) ...<Widget>[
                                    AppSpacing.gapH(
                                      metrics.compact
                                          ? AppSpacing.s6
                                          : AppSpacing.sm,
                                    ),
                                    Text(
                                      description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: designText(
                                        metrics.compact
                                            ? AppTextSizes.md
                                            : AppTextSizes.lg,
                                        color: AppColors.grey800,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            AppSpacing.gapW8,
                            Container(
                              width: metrics.chevronBoxSize,
                              height: metrics.chevronBoxSize,
                              margin: AppSpacing.only(top: AppSpacing.s3),
                              decoration: BoxDecoration(
                                color: expanded
                                    ? AppColors.grey50
                                    : AppColors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: AnimatedRotation(
                                turns: expanded ? 0.5 : 0,
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : _kGroupTransitionDuration,
                                curve: _kGroupTransitionCurve,
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  size: 20,
                                  color: expanded
                                      ? AppColors.grey900
                                      : AppColors.grey700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        AppSpacing.gapH(
                          metrics.compact ? AppSpacing.s12 : AppSpacing.md,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: <Widget>[
                                  LearningPill(
                                    countLabel,
                                    small: true,
                                    icon: const FigmaAsset(
                                      'practice/imgVuesaxOutlineNoteText',
                                      size: 18,
                                    ),
                                  ),
                                  if (cefrSpan.isNotEmpty)
                                    LearningPill(
                                      cefrSpan,
                                      small: true,
                                      fill: AppColors.primary25,
                                      color: AppColors.primary700,
                                    ),
                                ],
                              ),
                            ),
                            AppSpacing.gapW8,
                            SizedBox(
                              width: metrics.chevronBoxSize,
                              child: Center(
                                child: GrammarGroupProgressRing(
                                  key: ValueKey<String>(
                                    'grammar-group-progress-${group.code}',
                                  ),
                                  doneCount: doneCount,
                                  inProgressCount: inProgressCount,
                                  totalCount: topics.length,
                                  size: metrics.compact ? 24 : 28,
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}

