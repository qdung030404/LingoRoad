part of 'progress_roadmap_card.dart';

extension _ProgressRoadmapViews on _ProgressRoadmapCardState {
  Widget _buildMilestoneNode({
    required CefrMilestoneEntry milestone,
    required bool isActive,
    required bool isLocked,
    required bool isTarget,
    required bool isSelected,
    required bool narrow,
    required double ringSize,
  }) {
    final bool effectiveCompleted = !isLocked && _isCompleted(milestone);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final double ratio = isLocked
        ? 0.0
        : effectiveCompleted
        ? 1.0
        : (milestone.totalLessons > 0
              ? (milestone.completedLessonCount / milestone.totalLessons)
                    .clamp(0.0, 1.0)
              : 0.0);
    final int pct = (ratio * 100).round();

    String? roleLabel;
    Color roleColor = ProgressPalette.petrolInk;
    if (isActive) {
      roleLabel = context.tr('learning.progress.statusInProgress');
      roleColor = ProgressPalette.emerald700;
    } else if (isTarget) {
      roleLabel = context.tr('learning.progress.statusTarget');
      roleColor = ProgressPalette.amberInk;
    } else if (isSelected) {
      roleLabel = context.tr('learning.progress.statusViewing');
      roleColor = ProgressPalette.petrolInk;
    }

    final Color fillColor = effectiveCompleted
        ? ProgressPalette.emerald25
        : isSelected
        ? (isActive
              ? ProgressPalette.emerald25
              : isTarget
              ? ProgressPalette.amberBg
              : ProgressPalette.petrolBg)
        : (isLocked && isTarget)
        ? ProgressPalette.amberBg
        : isLocked
        ? ProgressPalette.slate25
        : ProgressPalette.white;

    final Color strokeColor = (isActive || effectiveCompleted)
        ? ProgressPalette.emerald700
        : isTarget
        ? ProgressPalette.amberBright
        : ProgressPalette.petrol;
    final Color trackColor = effectiveCompleted
        ? ProgressPalette.emerald700
        : isActive
        ? ProgressPalette.emerald100
        : isTarget
        ? ProgressPalette.amberBorder
        : isSelected
        ? ProgressPalette.petrolBorder
        : ProgressPalette.slate200;

    final Color haloColor = (isActive || effectiveCompleted)
        ? ProgressPalette.emerald100
        : isTarget
        ? ProgressPalette.amberBorder.withValues(alpha: 0.55)
        : ProgressPalette.petrolBorder.withValues(alpha: 0.65);

    final Color cefrColor = (isActive || effectiveCompleted)
        ? ProgressPalette.emerald700
        : isTarget
        ? ProgressPalette.amberInk
        : isSelected
        ? ProgressPalette.petrolInk
        : isLocked
        ? ProgressPalette.inkTertiary
        : ProgressPalette.inkSecondary;

    final Color pctColor = (isActive || effectiveCompleted)
        ? ProgressPalette.emerald700
        : isTarget
        ? ProgressPalette.amberInk
        : pct > 0
        ? ProgressPalette.petrolInk
        : ProgressPalette.inkTertiary;

    final double ringStrokeWidth =
        (isSelected || isActive || effectiveCompleted) ? 5.4 : 4.5;
    final Duration nodeAnimDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      selected: isSelected,
      label: isLocked
          ? context.tr(
              'learning.progress.milestoneLockedSemantic',
              args: <String, Object?>{
                'level': milestone.cefrLevel,
                'role': roleLabel != null ? ', $roleLabel' : '',
              },
            )
          : context.tr(
              'learning.progress.milestoneOpenSemantic',
              args: <String, Object?>{
                'level': milestone.cefrLevel,
                'pct': pct,
                'done': milestone.completedLessonCount,
                'total': milestone.totalLessons,
                'role': roleLabel != null ? ', $roleLabel' : '',
              },
            ),
      child: GestureDetector(
        key: Key('progressMilestone_${milestone.cefrLevel}'),
        behavior: HitTestBehavior.opaque,
        // Consistent interaction: tapping ANY milestone ONLY changes selection.
        // Opening the 6-skill detail sheet uses the dedicated detail button below.
        onTap: () => _selectMilestoneCefr(milestone.cefrLevel),
        child: AnimatedContainer(
          key: ValueKey('progressSelectedCapsule_${milestone.cefrLevel}'),
          duration: nodeAnimDur,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 96),
          padding: AppSpacing.symmetric(horizontal: 2, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: nodeAnimDur,
                curve: Curves.easeOutCubic,
                width: ringSize,
                height: ringSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: isSelected
                      ? AppShadows.single(
                          color: haloColor,
                          spreadRadius: 5.0,
                        )
                      : null,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MilestoneProgressRingPainter(
                          ratio: ratio,
                          fillColor: fillColor,
                          trackColor: trackColor,
                          progressColor: strokeColor,
                          strokeWidth: ringStrokeWidth,
                          animation: _trackCtrl,
                          repaint: _trackCtrl,
                        ),
                      ),
                    ),
                    Text(
                      milestone.cefrLevel,
                      maxLines: 1,
                      softWrap: false,
                      style: designHeading(
                        narrow ? 15 : 16,
                        color: cefrColor,
                        height: 1.0,
                      ).copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (effectiveCompleted)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: ProgressPalette.emerald700,
                            shape: BoxShape.circle,
                            border: AppBorders.solid(ProgressPalette.white, width: 2.0),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.check_rounded,
                            size: 12,
                            color: ProgressPalette.white,
                          ),
                        ),
                      )
                    else if (isTarget)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          width: 21,
                          height: 21,
                          decoration: BoxDecoration(
                            color: ProgressPalette.amberAccent,
                            shape: BoxShape.circle,
                            border: AppBorders.solid(ProgressPalette.white, width: 2.0),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.flag_rounded,
                            size: 12,
                            color: ProgressPalette.white,
                          ),
                        ),
                      ),
                    if (isLocked)
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          width: 19,
                          height: 19,
                          decoration: BoxDecoration(
                            color: isTarget
                                ? ProgressPalette.amberBg
                                : ProgressPalette.slate100,
                            shape: BoxShape.circle,
                            border: AppBorders.solid(ProgressPalette.white, width: 2.0),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.lock_rounded,
                            key: ValueKey(
                              'progressMilestoneLock_${milestone.cefrLevel}',
                            ),
                            size: 11,
                            color: isTarget
                                ? ProgressPalette.amberInk
                                : ProgressPalette.inkTertiary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              AppSpacing.gapH8,
              if (!isLocked) ...[
                SizedBox(
                  height: 17,
                  child: Center(
                    child: effectiveCompleted
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.tr('learning.progress.statusDone'),
                              maxLines: 1,
                              softWrap: false,
                              style: designText(
                                12.5,
                                weight: FontWeight.w700,
                                color: ProgressPalette.emerald700,
                                height: 1.1,
                              ),
                            ),
                          )
                        : Text(
                            '$pct%',
                            maxLines: 1,
                            softWrap: false,
                            style: designText(
                              13,
                              weight: FontWeight.w700,
                              color: pctColor,
                              height: 1.1,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                ),
                if (roleLabel != null) ...[
                  AppSpacing.gapH2,
                  SizedBox(
                    height: 16,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          roleLabel,
                          maxLines: 1,
                          softWrap: false,
                          style: designText(
                            12,
                            weight: FontWeight.w600,
                            color: roleColor,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ] else if (roleLabel != null) ...[
                SizedBox(
                  height: 16,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        roleLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          12,
                          weight: FontWeight.w600,
                          color: roleColor,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedSummaryBox(
    CefrMilestoneEntry sel,
    CefrMilestoneEntry activeEntry,
    String target, {
    required bool isLocked,
    required bool narrow,
  }) {
    final String cefrTitle =
        '${sel.cefrLevel} · ${_cefrNames[sel.cefrLevel] ?? 'CEFR'}';
    final bool completed = !isLocked && _isCompleted(sel);
    final bool isActive =
        !isLocked &&
        (sel.cefrLevel == widget.activeCefr || sel.status == 'IN_PROGRESS');
    final bool isTarget = sel.cefrLevel == target;
    final int displayedDone = isLocked ? 0 : sel.completedLessonCount;
    final int remainActive = math.max(
      0,
      activeEntry.totalLessons - activeEntry.completedLessonCount,
    );

    final ProgressPillTone countPillTone = (isActive || completed)
        ? ProgressPillTone.emerald
        : isLocked
        ? ProgressPillTone.neutral
        : isTarget
        ? ProgressPillTone.warn
        : ProgressPillTone.neutral;

    final breakdown = widget.skillCountsByLevel?[sel.cefrLevel];
    final bool hasSkillBreakdown =
        breakdown != null && breakdown.totalLessons > 0;
    final double ratio = (!isLocked && sel.totalLessons > 0)
        ? (displayedDone / sel.totalLessons).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    cefrTitle,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: designHeading(
                      16,
                      color: ProgressPalette.ink,
                      height: 1.2,
                    ).copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (completed)
                    ProgressTonePill(
                      label: context.tr('learning.progress.statusDone'),
                      tone: ProgressPillTone.emerald,
                    )
                  else if (isLocked)
                    ProgressTonePill(
                      label: context.tr('learning.progress.statusLocked'),
                      tone: ProgressPillTone.neutral,
                    ),
                ],
              ),
            ),
            AppSpacing.gapW8,
            ProgressTonePill(
              label: context.tr(
                'learning.progress.lessonsFraction',
                args: <String, Object?>{
                  'done': displayedDone,
                  'total': sel.totalLessons,
                },
              ),
              tone: countPillTone,
            ),
          ],
        ),
        if (isLocked) ...[
          AppSpacing.gapH12,
          Container(
            key: const Key('progressLockedMilestoneNotice'),
            width: double.infinity,
            padding: AppSpacing.tilePadding,
            decoration: BoxDecoration(
              color: ProgressPalette.slate25,
              borderRadius: AppRadius.cardSm,
              border: AppBorders.solid(ProgressPalette.slate200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: AppSpacing.top1,
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: ProgressPalette.inkSecondary,
                  ),
                ),
                AppSpacing.gapW8,
                Expanded(
                  child: Text(
                    remainActive > 0
                        ? context.tr(
                            'learning.progress.unlockSequentialWithRemain',
                            args: <String, Object?>{
                              'level': widget.activeCefr,
                              'remain': remainActive,
                            },
                          )
                        : context.tr(
                            'learning.progress.unlockSequential',
                            args: <String, Object?>{'level': widget.activeCefr},
                          ),
                    style: designText(
                      12.5,
                      weight: FontWeight.w500,
                      color: ProgressPalette.inkSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        AppSpacing.gapH14,
        if (hasSkillBreakdown) ...[
          Row(
            children: [
              Expanded(
                child: _buildSkillMiniCard(
                  skillKey: 'GRAMMAR',
                  name: context.tr('learning.progress.skillFullGrammar'),
                  done: isLocked ? 0 : breakdown.grammar.done,
                  total: breakdown.grammar.total,
                  isLocked: isLocked,
                  narrow: narrow,
                ),
              ),
              AppSpacing.gapW(narrow ? 6 : 8),
              Expanded(
                child: _buildSkillMiniCard(
                  skillKey: 'LISTENING',
                  name: context.tr('learning.progress.skillFullListening'),
                  done: isLocked ? 0 : breakdown.listening.done,
                  total: breakdown.listening.total,
                  isLocked: isLocked,
                  narrow: narrow,
                ),
              ),
              AppSpacing.gapW(narrow ? 6 : 8),
              Expanded(
                child: _buildSkillMiniCard(
                  skillKey: 'READING',
                  name: context.tr('learning.progress.skillFullReading'),
                  done: isLocked ? 0 : breakdown.reading.done,
                  total: breakdown.reading.total,
                  isLocked: isLocked,
                  narrow: narrow,
                ),
              ),
            ],
          ),
        ] else ...[
          ProgressAnimatedBar(
            value: ratio,
            minHeight: 7,
            backgroundColor: (isActive || completed)
                ? ProgressPalette.emerald50
                : ProgressPalette.slate100,
            color: (isActive || completed)
                ? ProgressPalette.emerald700
                : ProgressPalette.petrol,
          ),
          AppSpacing.gapH9,
          Text(
            context.tr('learning.progress.coreCurriculumNote'),
            style: designText(
              12,
              weight: FontWeight.w500,
              color: ProgressPalette.inkTertiary,
              height: 1.35,
            ),
          ),
        ],
        AppSpacing.gapH16,
        SizedBox(
          width: double.infinity,
          child: ProgressActionPillButton(
            key: const Key('progressOpenMilestoneDetail'),
            label: context.tr(
              'learning.progress.viewMilestoneDetailCta',
              args: <String, Object?>{'level': sel.cefrLevel},
            ),
            petrolSecondary: true,
            onPressed: () =>
                (widget.onOpenMilestoneDetail ?? widget.onSelectMilestone)(sel),
          ),
        ),
      ],
    );
  }

  Widget _buildSkillMiniCard({
    required String skillKey,
    required String name,
    required int done,
    required int total,
    required bool isLocked,
    required bool narrow,
  }) {
    final bool completedSkill = !isLocked && total > 0 && done >= total;
    final pal = progressSkillThemeFor(skillKey, metGoal: completedSkill);
    final double ratio = (!isLocked && total > 0)
        ? (done / total).clamp(0.0, 1.0)
        : 0.0;
    return Container(
      padding: AppSpacing.symmetric(horizontal: narrow ? 9 : 12, vertical: 12),
      decoration: BoxDecoration(
        color: isLocked ? ProgressPalette.slate25 : ProgressPalette.white,
        borderRadius: AppRadius.cardCompactRadius,
        border: AppBorders.solid(isLocked ? ProgressPalette.slate100 : pal.badgeBorder),
        boxShadow: isLocked ? null : AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              name,
              maxLines: 1,
              softWrap: false,
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.2,
              ),
            ),
          ),
          AppSpacing.gapH6,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: buildProminentMetricValue(
              context.tr(
                'learning.progress.lessonsFraction',
                args: <String, Object?>{'done': done, 'total': total},
              ),
              color: isLocked ? ProgressPalette.inkTertiary : pal.accent,
              unitColor: ProgressPalette.inkSecondary,
              numSize: narrow ? 22 : 25,
              denomSize: narrow ? 14.5 : 16.5,
              unitSize: 12.5,
            ),
          ),
          AppSpacing.gapH9,
          ProgressAnimatedBar(
            value: ratio,
            minHeight: 6,
            backgroundColor: isLocked ? ProgressPalette.slate100 : pal.trackBg,
            color: isLocked ? ProgressPalette.slate200 : pal.stripe,
          ),
        ],
      ),
    );
  }
}

class _CefrHorizontalTrackPainter extends CustomPainter {
  const _CefrHorizontalTrackPainter({
    required this.count,
    required this.currentIdx,
    required this.ringCenterY,
    required this.trackAnimation,
    super.repaint,
  });

  final int count;
  final int currentIdx;
  final double ringCenterY;
  final Animation<double> trackAnimation;

  void _drawDashedHorizontal(
    Canvas canvas,
    double startX,
    double endX,
    double y,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    double x = startX;
    while (x < endX) {
      final double next = math.min(x + dash, endX);
      canvas.drawLine(Offset(x, y), Offset(next, y), paint);
      x += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (count < 2 || size.width <= 0) return;
    final double slotW = size.width / count;
    final double y = ringCenterY;
    final int safeCur = currentIdx.clamp(0, count - 1);
    final double t = kProgressSpringCurve.transform(
      trackAnimation.value.clamp(0.0, 1.0),
    );

    final double startX = slotW * 0.5;
    final double curX = (safeCur + 0.5) * slotW;
    final double endX = (count - 0.5) * slotW;

    // Active -> End (locked upcoming milestones): clean dashed neutral line
    if (curX < endX) {
      _drawDashedHorizontal(
        canvas,
        curX,
        endX,
        y,
        Paint()
          ..color = AppColors.slate175
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
        dash: 5.0,
        gap: 4.5,
      );
    }

    // Start -> Active: solid Forest Emerald progress connector
    if (safeCur > 0 && t > 0.01) {
      final double animatedEnd = startX + (curX - startX) * t;
      canvas.drawLine(
        Offset(startX, y),
        Offset(animatedEnd, y),
        Paint()
          ..color = ProgressPalette.emerald700
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CefrHorizontalTrackPainter oldDelegate) =>
      count != oldDelegate.count ||
      currentIdx != oldDelegate.currentIdx ||
      ringCenterY != oldDelegate.ringCenterY ||
      trackAnimation != oldDelegate.trackAnimation;
}

class _MilestoneProgressRingPainter extends CustomPainter {
  const _MilestoneProgressRingPainter({
    required this.ratio,
    required this.trackColor,
    required this.progressColor,
    required this.animation,
    this.fillColor = ProgressPalette.white,
    this.strokeWidth = 3.2,
    super.repaint,
  });

  final double ratio;
  final Color fillColor;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double strokeW = strokeWidth;
    final double radius = math.max(1.0, math.min(size.width, size.height) / 2 - strokeW / 2);
    final double t = kProgressSpringCurve.transform(
      animation.value.clamp(0.0, 1.0),
    );

    // Solid backing hides the horizontal track cleanly behind each ring
    canvas.drawCircle(center, radius, Paint()..color = fillColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    final double clampedRatio = ratio.clamp(0.0, 1.0);
    if (clampedRatio > 0 && t > 0.01) {
      final double sweep = math.pi * 2 * clampedRatio * t;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MilestoneProgressRingPainter oldDelegate) =>
      ratio != oldDelegate.ratio ||
      fillColor != oldDelegate.fillColor ||
      trackColor != oldDelegate.trackColor ||
      progressColor != oldDelegate.progressColor ||
      strokeWidth != oldDelegate.strokeWidth ||
      animation != oldDelegate.animation;
}
