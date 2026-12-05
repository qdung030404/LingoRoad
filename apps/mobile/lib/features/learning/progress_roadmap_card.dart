import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/figma_widgets.dart';
import 'progress_charts_widgets.dart';

class CefrMilestoneEntry {
  const CefrMilestoneEntry({
    required this.cefrLevel,
    required this.totalLessons,
    required this.completedLessonCount,
    required this.status,
  });

  final String cefrLevel;
  final int totalLessons;
  final int completedLessonCount;
  final String status;
}

class ProgressSuggestedLesson {
  const ProgressSuggestedLesson({
    required this.title,
    required this.subtitle,
    required this.skillKey,
    required this.cefrLevel,
    this.lessonId,
    this.externalId,
    this.grammarTopicCode,
  });

  final String title;
  final String subtitle;
  final String skillKey;
  final String cefrLevel;
  final String? lessonId;
  final String? externalId;
  final String? grammarTopicCode;
}

class ProgressSectionCardHeader extends StatelessWidget {
  const ProgressSectionCardHeader({
    super.key,
    required this.title,
    this.icon = Icons.insights_rounded,
  });
  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AppColors.grey100)),
    ),
    child: Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.primary25,
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: AppColors.primary700),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(title, style: designHeading(20))),
      ],
    ),
  );
}

class ProgressRoadmapCard extends StatefulWidget {
  const ProgressRoadmapCard({
    super.key,
    required this.cefrLabel,
    required this.completedCount,
    required this.totalCount,
    required this.milestones,
    required this.activeCefr,
    required this.onSelectMilestone,
    this.targetCefr,
    this.skillCountsByLevel,
    this.onOpenMilestoneDetail,
    this.suggestedByCefr = const <String, ProgressSuggestedLesson>{},
    this.onContinueMilestone,
    this.canTogglePreviousLevels = false,
    this.showPreviousLevels = false,
    this.onTogglePreviousLevels,
    this.loading = false,
  });

  final String cefrLabel;
  final int completedCount;
  final int totalCount;
  final List<CefrMilestoneEntry> milestones;
  final String activeCefr;
  final ValueChanged<CefrMilestoneEntry> onSelectMilestone;
  final String? targetCefr;
  final Map<String, CefrMilestoneSkillBreakdown>? skillCountsByLevel;
  final ValueChanged<CefrMilestoneEntry>? onOpenMilestoneDetail;
  final Map<String, ProgressSuggestedLesson> suggestedByCefr;
  final void Function(
    CefrMilestoneEntry milestone,
    ProgressSuggestedLesson? suggested,
  )? onContinueMilestone;
  final bool canTogglePreviousLevels;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final bool loading;

  @override
  State<ProgressRoadmapCard> createState() => _ProgressRoadmapCardState();
}

class _ProgressRoadmapCardState extends State<ProgressRoadmapCard>
    with TickerProviderStateMixin {
  static const Map<String, String> _cefrNames = {
    'A1': 'Khởi đầu',
    'A2': 'Sơ cấp',
    'B1': 'Trung cấp',
    'B2': 'Trung cao',
    'C1': 'Cao cấp',
    'C2': 'Thành thạo',
  };
  static const List<String> _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  late String _selectedCefr = widget.activeCefr;
  int _cefrDir = 1;
  bool _started = false;

  late final AnimationController _trackCtrl;
  late final AnimationController _summaryCtrl;

  @override
  void initState() {
    super.initState();
    _trackCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _summaryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _trackCtrl.value = 1.0;
      } else {
        _trackCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _trackCtrl.value = 1.0;
      _summaryCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressRoadmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeCefr != widget.activeCefr) {
      _selectedCefr = widget.activeCefr;
    } else if (widget.milestones.isNotEmpty &&
        !widget.milestones.any((m) => m.cefrLevel == _selectedCefr)) {
      _selectedCefr = widget.activeCefr;
    }
    if (oldWidget.loading && !widget.loading) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _trackCtrl.value = 1.0;
      } else {
        _trackCtrl.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _trackCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  void _selectMilestoneCefr(String nextCefr) {
    if (_selectedCefr == nextCefr) return;
    final int prevRank = _cefrOrder.indexOf(_selectedCefr.toUpperCase());
    final int nextRank = _cefrOrder.indexOf(nextCefr.toUpperCase());
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _cefrDir = (prevRank >= 0 && nextRank >= 0 && nextRank < prevRank)
          ? -1
          : 1;
      _selectedCefr = nextCefr;
    });
    if (reduceMotion) {
      _summaryCtrl.value = 1.0;
    } else {
      _summaryCtrl.forward(from: 0.0);
    }
  }

  String _resolvedTargetCefr() {
    final explicit = widget.targetCefr?.trim().toUpperCase();
    if (explicit != null && _cefrNames.containsKey(explicit)) {
      return explicit;
    }
    const order = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
    final idx = order.indexOf(widget.activeCefr.toUpperCase());
    if (idx >= 0 && idx + 1 < order.length) return order[idx + 1];
    return widget.activeCefr.isEmpty ? 'B1' : widget.activeCefr;
  }

  bool _isCompleted(CefrMilestoneEntry m) =>
      m.status == 'COMPLETED' ||
      (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double ringSize = narrow ? 38.0 : 42.0;
    final double ringCenterY = 6.0 + ringSize / 2;
    final String target = _resolvedTargetCefr();
    final List<CefrMilestoneEntry> list = widget.milestones;

    CefrMilestoneEntry? selected;
    int currentIdx = 0;

    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      if (m.cefrLevel == widget.activeCefr || m.status == 'IN_PROGRESS') {
        currentIdx = i;
      }
      if (m.cefrLevel == _selectedCefr) {
        selected = m;
      }
    }
    if (selected == null && list.isNotEmpty) {
      selected = list[currentIdx];
    }
    final bool hasIncompleteActive =
        list.isNotEmpty && !_isCompleted(list[currentIdx]);
    final int selectedIdx = selected == null
        ? currentIdx
        : math.max(0, list.indexOf(selected));
    final bool selectedLocked = hasIncompleteActive && selectedIdx > currentIdx;
    final CefrMilestoneEntry? activeEntry =
        list.isNotEmpty ? list[currentIdx] : null;

    return ProgressSurfaceCard(
      key: const Key('progressRoadmapCard'),
      padding: EdgeInsets.all(narrow ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Lộ trình CEFR',
            icon: Icons.route_rounded,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ProgressPalette.amberBg,
                borderRadius: AppRadius.pill,
                border: Border.all(color: ProgressPalette.amberBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.flag_rounded,
                    size: 13,
                    color: ProgressPalette.amberAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Mục tiêu $target',
                    maxLines: 1,
                    softWrap: false,
                    style: designText(
                      12,
                      weight: FontWeight.w700,
                      color: ProgressPalette.amberInk,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary500),
              ),
            )
          else if (selected != null) ...[
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          key: const Key('progressRoadmapChartCanvas'),
                          painter: _CefrHorizontalTrackPainter(
                            count: list.length,
                            currentIdx: currentIdx,
                            ringCenterY: ringCenterY,
                            trackAnimation: _trackCtrl,
                            repaint: _trackCtrl,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < list.length; i++)
                        Expanded(
                          child: _buildMilestoneNode(
                            milestone: list[i],
                            isActive: list[i].cefrLevel == widget.activeCefr ||
                                list[i].status == 'IN_PROGRESS',
                            isLocked: hasIncompleteActive && i > currentIdx,
                            isTarget: list[i].cefrLevel == target,
                            isSelected: list[i].cefrLevel == selected.cefrLevel,
                            narrow: narrow,
                            ringSize: ringSize,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(
              height: 30,
              thickness: 1,
              color: ProgressPalette.slate100,
            ),
            ProgressAnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: MediaQuery.disableAnimationsOf(context)
                  ? _buildSelectedSummaryBox(
                      selected,
                      activeEntry!,
                      target,
                      isLocked: selectedLocked,
                      narrow: narrow,
                    )
                  : AnimatedBuilder(
                      animation: _summaryCtrl,
                      builder: (context, child) {
                        final double t = kProgressSpringCurve.transform(
                          _summaryCtrl.value,
                        );
                        return Opacity(
                          opacity: 0.35 + 0.65 * t,
                          child: Transform.translate(
                            offset: Offset(10.0 * _cefrDir * (1.0 - t), 0),
                            child: child,
                          ),
                        );
                      },
                      child: _buildSelectedSummaryBox(
                        selected,
                        activeEntry!,
                        target,
                        isLocked: selectedLocked,
                        narrow: narrow,
                      ),
                    ),
            ),
            if (widget.canTogglePreviousLevels &&
                widget.onTogglePreviousLevels != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: ProgressPalette.slate25,
                  borderRadius: AppRadius.pill,
                  child: InkWell(
                    key: const Key('progressTogglePreviousLevels'),
                    borderRadius: AppRadius.pill,
                    onTap: widget.onTogglePreviousLevels,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.pill,
                        border: Border.all(color: ProgressPalette.slate200),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.showPreviousLevels
                            ? 'Ẩn các bậc trước đó'
                            : 'Xem các bậc trước đó',
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          13,
                          weight: FontWeight.w600,
                          color: ProgressPalette.inkSecondary,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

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
      roleLabel = 'Đang học';
      roleColor = ProgressPalette.emerald700;
    } else if (isTarget) {
      roleLabel = 'Mục tiêu';
      roleColor = ProgressPalette.amberInk;
    } else if (isSelected) {
      roleLabel = 'Đang xem';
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
        (isSelected || isActive || effectiveCompleted) ? 3.2 : 2.4;
    final Duration nodeAnimDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      selected: isSelected,
      label: isLocked
          ? 'Mốc ${milestone.cefrLevel}, chưa mở khóa${roleLabel != null ? ', $roleLabel' : ''}'
          : 'Mốc ${milestone.cefrLevel}, $pct%, ${milestone.completedLessonCount}/${milestone.totalLessons} bài${roleLabel != null ? ', $roleLabel' : ''}',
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
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 1),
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
                      ? [
                          BoxShadow(
                            color: haloColor,
                            spreadRadius: 4.0,
                          ),
                        ]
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
                        narrow ? 12 : 13,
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
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: ProgressPalette.emerald700,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ProgressPalette.white,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.check_rounded,
                            size: 10,
                            color: ProgressPalette.white,
                          ),
                        ),
                      )
                    else if (isTarget)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            color: ProgressPalette.amberAccent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ProgressPalette.white,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.flag_rounded,
                            size: 10,
                            color: ProgressPalette.white,
                          ),
                        ),
                      ),
                    if (isLocked)
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          width: 15,
                          height: 15,
                          decoration: BoxDecoration(
                            color: isTarget
                                ? ProgressPalette.amberBg
                                : ProgressPalette.slate100,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ProgressPalette.white,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.lock_rounded,
                            key: ValueKey(
                              'progressMilestoneLock_${milestone.cefrLevel}',
                            ),
                            size: 9,
                            color: isTarget
                                ? ProgressPalette.amberInk
                                : ProgressPalette.inkTertiary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              if (!isLocked) ...[
                SizedBox(
                  height: 15,
                  child: Center(
                    child: effectiveCompleted
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Đã xong',
                              maxLines: 1,
                              softWrap: false,
                              style: designText(
                                12,
                                weight: FontWeight.w600,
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
                              12,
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
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 15,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          roleLabel,
                          maxLines: 1,
                          softWrap: false,
                          style: designText(
                            11.5,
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
                  height: 15,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        roleLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          11.5,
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
    final ProgressSuggestedLesson? suggested = isLocked
        ? null
        : (widget.suggestedByCefr[sel.cefrLevel] ??
              widget.suggestedByCefr[sel.cefrLevel.toUpperCase()]);
    final bool canContinue =
        widget.onContinueMilestone != null && !completed && !isLocked;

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
                    const ProgressTonePill(
                      label: 'Đã xong',
                      tone: ProgressPillTone.emerald,
                    )
                  else if (isLocked)
                    const ProgressTonePill(
                      label: 'Chưa mở khóa',
                      tone: ProgressPillTone.neutral,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ProgressTonePill(
              label: '$displayedDone/${sel.totalLessons} bài',
              tone: countPillTone,
            ),
          ],
        ),
        if (isLocked) ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('progressLockedMilestoneNotice'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: ProgressPalette.slate25,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ProgressPalette.slate200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: ProgressPalette.inkSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hoàn thành mốc ${widget.activeCefr}${remainActive > 0 ? ' (còn $remainActive bài)' : ''} để mở khóa tuần tự các mốc tiếp theo.',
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
        const SizedBox(height: 14),
        if (hasSkillBreakdown) ...[
          Row(
            children: [
              Expanded(
                child: _buildSkillMiniCard(
                  skillKey: 'GRAMMAR',
                  name: 'Ngữ pháp',
                  done: isLocked ? 0 : breakdown.grammar.done,
                  total: breakdown.grammar.total,
                  isLocked: isLocked,
                  narrow: narrow,
                ),
              ),
              SizedBox(width: narrow ? 6 : 8),
              Expanded(
                child: _buildSkillMiniCard(
                  skillKey: 'LISTENING',
                  name: 'Nghe hiểu',
                  done: isLocked ? 0 : breakdown.listening.done,
                  total: breakdown.listening.total,
                  isLocked: isLocked,
                  narrow: narrow,
                ),
              ),
              SizedBox(width: narrow ? 6 : 8),
              Expanded(
                child: _buildSkillMiniCard(
                  skillKey: 'READING',
                  name: 'Đọc hiểu',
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
          const SizedBox(height: 9),
          Text(
            'Giáo trình cốt lõi (Ngữ pháp · Nghe · Đọc) · Chi tiết mốc gồm đủ 6 kỹ năng',
            style: designText(
              12,
              weight: FontWeight.w500,
              color: ProgressPalette.inkTertiary,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (canContinue) ...[
          if (suggested != null)
            _buildUnifiedNextStepCard(sel, suggested)
          else
            SizedBox(
              width: double.infinity,
              child: ProgressActionPillButton(
                key: const Key('progressContinueMilestone'),
                label: 'Tiếp tục ${sel.cefrLevel} →',
                onPressed: () => widget.onContinueMilestone!(sel, null),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ProgressActionPillButton(
              key: const Key('progressOpenMilestoneDetail'),
              label: 'Xem chi tiết mốc ${sel.cefrLevel} →',
              petrolSecondary: true,
              onPressed: () =>
                  (widget.onOpenMilestoneDetail ?? widget.onSelectMilestone)(
                    sel,
                  ),
            ),
          ),
        ] else ...[
          if (suggested != null) ...[
            _buildSuggestedStrip(sel, suggested),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: ProgressActionPillButton(
              key: const Key('progressOpenMilestoneDetail'),
              label: 'Xem chi tiết mốc ${sel.cefrLevel} →',
              petrolSecondary: true,
              onPressed: () =>
                  (widget.onOpenMilestoneDetail ?? widget.onSelectMilestone)(
                    sel,
                  ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildUnifiedNextStepCard(
    CefrMilestoneEntry sel,
    ProgressSuggestedLesson suggested,
  ) {
    return Container(
      key: const Key('progressRoadmapSuggestion'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4FAF6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ProgressPalette.emerald100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onContinueMilestone!(sel, suggested),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tiếp theo: ${suggested.title}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    14,
                    weight: FontWeight.w700,
                    color: ProgressPalette.ink,
                    height: 1.35,
                  ),
                ),
                if (suggested.subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    suggested.subtitle,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      12.5,
                      weight: FontWeight.w500,
                      color: ProgressPalette.inkSecondary,
                      height: 1.25,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ProgressActionPillButton(
              key: const Key('progressContinueMilestone'),
              label: 'Tiếp tục ${sel.cefrLevel} →',
              onPressed: () => widget.onContinueMilestone!(sel, suggested),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestedStrip(
    CefrMilestoneEntry sel,
    ProgressSuggestedLesson suggested,
  ) {
    final Widget strip = Container(
      key: const Key('progressRoadmapSuggestion'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4FAF6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ProgressPalette.emerald100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tiếp theo: ${suggested.title}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: designText(
              14,
              weight: FontWeight.w700,
              color: ProgressPalette.ink,
              height: 1.35,
            ),
          ),
          if (suggested.subtitle.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              suggested.subtitle,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: designText(
                12.5,
                weight: FontWeight.w500,
                color: ProgressPalette.inkSecondary,
                height: 1.25,
              ),
            ),
          ],
        ],
      ),
    );
    if (widget.onContinueMilestone == null) return strip;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onContinueMilestone!(sel, suggested),
      child: strip,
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
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? 8 : 11,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: ProgressPalette.slate25,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ProgressPalette.slate100),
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
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$done/$total bài',
              maxLines: 1,
              softWrap: false,
              style: designHeading(
                14,
                color: isLocked ? ProgressPalette.inkTertiary : pal.accent,
                height: 1.15,
              ).copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ProgressAnimatedBar(
            value: ratio,
            minHeight: 5,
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
          ..color = const Color(0xFFCBD5E1)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
        dash: 3.5,
        gap: 3.5,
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
          ..strokeWidth = 2.4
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
