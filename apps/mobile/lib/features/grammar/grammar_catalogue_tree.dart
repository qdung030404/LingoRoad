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
        ? 'Đã hoàn thành $doneCount trên $totalCount chủ điểm'
        : (doneCount > 0 || inProgressCount > 0)
        ? 'Đã xong $doneCount trên $totalCount chủ điểm'
        : 'Chưa học, 0 trên $totalCount chủ điểm';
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
        ? const BorderRadius.vertical(bottom: Radius.circular(18))
        : BorderRadius.zero;
    const BorderSide borderSide = BorderSide(color: _kExpandedCardBorder);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey5,
        borderRadius: bottomRadius,
        border: Border(
          left: borderSide,
          right: borderSide,
          bottom: isLast ? borderSide : BorderSide.none,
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
          padding: EdgeInsets.fromLTRB(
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
        const Color(0xFFFAFDFB),
        const Color(0xFFD7E7DD),
        AppColors.primary25,
        AppColors.primary700,
      ),
      'IN_PROGRESS' => (
        AppColors.warning0,
        AppColors.warning25,
        AppColors.warning25,
        const Color(0xFF8A520F),
      ),
      'LOCKED' => (
        AppColors.grey50,
        AppColors.grey300,
        AppColors.grey200,
        AppColors.grey800,
      ),
      _ => (
        const Color(0xFFEEF5FF),
        const Color(0xFFC8DBFA),
        const Color(0xFFDBE9FF),
        const Color(0xFF315A8A),
      ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: ValueKey<String>('grammar-topic-${topic.code}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(
            horizontal: metrics.leafPadX,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: <Widget>[
              if (showCefrBadge) ...<Widget>[
                Container(
                  constraints: BoxConstraints(
                    minWidth: metrics.leafLvlWidth,
                    minHeight: metrics.leafLvlHeight,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: lvlBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    topic.cefrLevel,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontFamilyFallback: AppTextStyles.fontFallback,
                      fontSize: metrics.leafLvlFontSize,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: lvlFg,
                    ),
                  ),
                ),
                SizedBox(width: metrics.leafGap),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      topic.titleVi,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontFamilyFallback: AppTextStyles.fontFallback,
                        fontSize: metrics.leafTitleSize,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: isLocked ? AppColors.grey800 : AppColors.grey900,
                      ),
                    ),
                    if (isInProgress) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        'Đang học',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontFamilyFallback: AppTextStyles.fontFallback,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          color: lvlFg,
                        ),
                      ),
                    ] else if (isLocked) ...<Widget>[
                      const SizedBox(height: 2),
                      const Text(
                        'Cần học trước',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontFamilyFallback: AppTextStyles.fontFallback,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                          color: AppColors.grey800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: metrics.leafGap),
              if (isDone)
                Semantics(
                  label: 'Đã xong',
                  child: Container(
                    width: metrics.leafIndSize,
                    height: metrics.leafIndSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary600,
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
                  label: 'Cần học trước',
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
  });

  final GrammarController grammarController;
  final LearningController? learningController;
  final String? placementCefr;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final bool asSliver;

  @override
  Widget build(BuildContext context) {
    return GrammarCatalogueView(
      controller: grammarController,
      learningController: learningController,
      placementCefr: placementCefr,
      showPreviousLevels: showPreviousLevels,
      onTogglePreviousLevels: onTogglePreviousLevels,
      asSliver: asSliver,
    );
  }
}
