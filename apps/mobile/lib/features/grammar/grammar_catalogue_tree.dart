part of 'grammar_catalogue_view.dart';

@visibleForTesting
class GrammarGroupProgressRing extends StatelessWidget {
  const GrammarGroupProgressRing({
    super.key,
    required this.doneCount,
    this.inProgressCount = 0,
    required this.totalCount,
    this.size = 28,
  });

  final int doneCount;
  final int inProgressCount;
  final int totalCount;
  final double size;

  bool get isComplete => totalCount > 0 && doneCount >= totalCount;

  double get progress {
    if (totalCount <= 0) return 0.0;
    if (isComplete) return 1.0;
    if (doneCount <= 0 && inProgressCount <= 0) return 0.0;
    final double weighted = (doneCount + inProgressCount * 0.5) / totalCount;
    return weighted.clamp(0.08, 0.95);
  }

  @override
  Widget build(BuildContext context) {
    final String semanticsLabel = isComplete
        ? context.tr(
            'grammar.catalogue.progressCompleteSemantic',
            args: <String, Object?>{'done': doneCount, 'total': totalCount},
          )
        : (doneCount > 0 || inProgressCount > 0)
        ? context.tr(
            'grammar.catalogue.progressInProgressSemantic',
            args: <String, Object?>{'done': doneCount, 'total': totalCount},
          )
        : context.tr(
            'grammar.catalogue.progressEmptySemantic',
            args: <String, Object?>{'total': totalCount},
          );
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);

    return Semantics(
      label: semanticsLabel,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress),
        duration: animDuration,
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double animatedProgress, _) {
          return SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _GrammarGroupProgressPainter(
                progress: animatedProgress,
                isComplete: isComplete && animatedProgress >= 0.999,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GrammarGroupProgressPainter extends CustomPainter {
  const _GrammarGroupProgressPainter({
    required this.progress,
    required this.isComplete,
  });

  final double progress;
  final bool isComplete;

  @override
  void paint(Canvas canvas, Size size) {
    final double strokeWidth = size.width <= 24 ? 2.2 : 2.4;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    if (isComplete) {
      final Paint ringPaint = Paint()
        ..color = AppColors.primary600
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawCircle(center, radius, ringPaint);

      final Paint checkPaint = Paint()
        ..color = AppColors.primary600
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width <= 24 ? 2.2 : 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final Path checkPath = Path()
        ..moveTo(size.width * 0.28, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.67)
        ..lineTo(size.width * 0.72, size.height * 0.35);
      canvas.drawPath(checkPath, checkPaint);
      return;
    }

    final Paint trackPaint = Paint()
      ..color = AppColors.grey400
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final Paint arcPaint = Paint()
        ..color = AppColors.primary600
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrammarGroupProgressPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isComplete != isComplete;
}

class _GrammarGroupTopicBox extends StatelessWidget {
  const _GrammarGroupTopicBox({
    required this.metrics,
    required this.topic,
    required this.showCefrBadge,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final _GrammarTreeMetrics metrics;
  final GrammarTreeNode topic;
  final bool showCefrBadge;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double topPad = isFirst ? 5.0 : 3.5;
    final double bottomPad = isLast ? 13.0 : 3.5;
    final BorderRadius bottomRadius = isLast
        ? AppRadius.bottom(AppRadius.r18)
        : BorderRadius.zero;
    final BorderSide borderSide = AppBorders.side(_kExpandedCardBorder);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey5,
        borderRadius: bottomRadius,
        border: Border(
          left: borderSide,
          right: borderSide,
          bottom: isLast ? borderSide : AppBorders.none,
        ),
      ),
      child: CustomPaint(
        painter: _TreeBranchPainter(
          spineX: metrics.spineX,
          indentX: metrics.treeIndent,
          topPad: topPad,
          bottomPad: bottomPad,
          isLast: isLast,
        ),
        child: Padding(
          padding: AppSpacing.fromLTRB(
            metrics.treeIndent,
            topPad,
            metrics.treeRight,
            bottomPad,
          ),
          child: _GrammarLeafTile(
            metrics: metrics,
            topic: topic,
            showCefrBadge: showCefrBadge,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _GrammarLeafTile extends StatelessWidget {
  const _GrammarLeafTile({
    required this.metrics,
    required this.topic,
    required this.showCefrBadge,
    required this.onTap,
  });

  final _GrammarTreeMetrics metrics;
  final GrammarTreeNode topic;
  final bool showCefrBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? status = topic.learnerStatus;
    final bool isDone = status == 'COMPLETED';
    final bool isInProgress = status == 'IN_PROGRESS';
    final bool isLocked = status == 'LOCKED';

    final (
      Color bgColor,
      Color borderColor,
      Color lvlBg,
      Color lvlFg,
    ) = switch (status) {
      'COMPLETED' => (
        AppColors.mint10,
        AppColors.mint170,
        AppColors.primary25,
        AppColors.primary700,
      ),
      'IN_PROGRESS' => (
        AppColors.warning0,
        AppColors.warning25,
        AppColors.warning25,
        AppColors.amber900,
      ),
      'LOCKED' => (
        AppColors.grey50,
        AppColors.grey300,
        AppColors.grey200,
        AppColors.grey800,
      ),
      _ => (
        AppColors.blue75,
        AppColors.blue250,
        AppColors.blue150,
        AppColors.petrolSlate,
      ),
    };

    return Material(
      color: bgColor,
      borderRadius: AppRadius.smRadius,
      child: InkWell(
        key: ValueKey<String>('grammar-topic-${topic.code}'),
        borderRadius: AppRadius.smRadius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: AppSpacing.symmetric(
            horizontal: metrics.leafPadX,
            vertical: AppSpacing.s6,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.smRadius,
            border: AppBorders.solid(borderColor),
          ),
          child: Row(
            children: <Widget>[
              if (showCefrBadge) ...<Widget>[
                Container(
                  constraints: BoxConstraints(
                    minWidth: metrics.leafLvlWidth,
                    minHeight: metrics.leafLvlHeight,
                  ),
                  padding: AppSpacing.symmetric(horizontal: AppSpacing.xs),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: lvlBg,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  child: Text(
                    topic.cefrLevel,
                    style: AppTextStyles.custom(
                      size: metrics.leafLvlFontSize,
                      weight: FontWeight.w700,
                      height: 1.0,
                      color: lvlFg,
                    ),
                  ),
                ),
                AppSpacing.gapW(metrics.leafGap),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      topic.titleVi,
                      style: AppTextStyles.custom(
                        size: metrics.leafTitleSize,
                        weight: FontWeight.w600,
                        height: 1.3,
                        color: isLocked ? AppColors.grey800 : AppColors.grey900,
                      ),
                    ),
                    if (isInProgress) ...<Widget>[
                      AppSpacing.gapH2,
                      Text(
                        context.tr('grammar.catalogue.statusInProgress'),
                        style: AppTextStyles.custom(
                          size: AppTextSizes.xs,
                          weight: FontWeight.w600,
                          height: 1.2,
                          color: lvlFg,
                        ),
                      ),
                    ] else if (isLocked) ...<Widget>[
                      AppSpacing.gapH2,
                      Text(
                        context.tr('grammar.catalogue.statusLocked'),
                        style: AppTextStyles.custom(
                          size: AppTextSizes.xs,
                          weight: FontWeight.w500,
                          height: 1.2,
                          color: AppColors.grey800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AppSpacing.gapW(metrics.leafGap),
              if (isDone)
                Semantics(
                  label: context.tr('grammar.catalogue.statusDoneSemantic'),
                  child: Container(
                    width: metrics.leafIndSize,
                    height: metrics.leafIndSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: AppBorders.solid(
                        AppColors.primary600,
                        width: 1.8,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: metrics.compact ? 11 : 13,
                      color: AppColors.primary600,
                    ),
                  ),
                )
              else if (isLocked)
                Semantics(
                  label: context.tr('grammar.catalogue.statusLocked'),
                  child: SizedBox(
                    width: metrics.leafIndSize,
                    height: metrics.leafIndSize,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: metrics.compact ? 13 : 15,
                      color: AppColors.grey700,
                    ),
                  ),
                )
              else
                SizedBox(
                  width: metrics.leafIndSize,
                  height: metrics.leafIndSize,
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: metrics.compact ? 16 : 18,
                    color: lvlFg,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TreeStemPainter extends CustomPainter {
  const _TreeStemPainter({required this.spineX, required this.startY});

  final double spineX;
  final double startY;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= startY) return;
    final Paint paint = Paint()
      ..color = _kTreeLineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(Offset(spineX, startY), Offset(spineX, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _TreeStemPainter oldDelegate) =>
      oldDelegate.spineX != spineX || oldDelegate.startY != startY;
}

class _TreeBranchPainter extends CustomPainter {
  const _TreeBranchPainter({
    required this.spineX,
    required this.indentX,
    required this.topPad,
    required this.bottomPad,
    required this.isLast,
  });

  final double spineX;
  final double indentX;
  final double topPad;
  final double bottomPad;
  final bool isLast;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = _kTreeLineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    final double centerY = topPad + (size.height - topPad - bottomPad) / 2;
    const double radius = 7.0;

    final Path branch = Path()
      ..moveTo(spineX, 0)
      ..lineTo(spineX, centerY - radius)
      ..quadraticBezierTo(spineX, centerY, spineX + radius, centerY)
      ..lineTo(indentX, centerY);
    canvas.drawPath(branch, paint);

    if (!isLast) {
      canvas.drawLine(Offset(spineX, 0), Offset(spineX, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) =>
      oldDelegate.spineX != spineX ||
      oldDelegate.indentX != indentX ||
      oldDelegate.topPad != topPad ||
      oldDelegate.bottomPad != bottomPad ||
      oldDelegate.isLast != isLast;
}

class GrammarRoadSection extends StatelessWidget {
  const GrammarRoadSection({
    super.key,
    required this.grammarController,
    this.learningController,
    this.placementCefr,
    this.showPreviousLevels = false,
    this.onTogglePreviousLevels,
    this.asSliver = false,
    this.externalSearchOpen,
  });

  final GrammarController grammarController;
  final LearningController? learningController;
  final String? placementCefr;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final bool asSliver;
  final ValueNotifier<bool>? externalSearchOpen;

  @override
  Widget build(BuildContext context) {
    return GrammarCatalogueView(
      controller: grammarController,
      learningController: learningController,
      placementCefr: placementCefr,
      showPreviousLevels: showPreviousLevels,
      onTogglePreviousLevels: onTogglePreviousLevels,
      asSliver: asSliver,
      externalSearchOpen: externalSearchOpen,
    );
  }
}
