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
  const ProgressSectionCardHeader({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AppColors.grey100)),
    ),
    child: Text(title, style: designHeading(20)),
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

class _ProgressRoadmapCardState extends State<ProgressRoadmapCard> {
  static const Map<String, String> _cefrNames = {
    'A1': 'Khởi đầu',
    'A2': 'Sơ cấp',
    'B1': 'Trung cấp',
    'B2': 'Trung cao',
    'C1': 'Cao cấp',
    'C2': 'Thành thạo',
  };

  late String _selectedCefr = widget.activeCefr;

  @override
  void didUpdateWidget(covariant ProgressRoadmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeCefr != widget.activeCefr) {
      _selectedCefr = widget.activeCefr;
    } else if (widget.milestones.isNotEmpty &&
        !widget.milestones.any((m) => m.cefrLevel == _selectedCefr)) {
      _selectedCefr = widget.activeCefr;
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

  static const double _capsuleBorderWidth = 1.5;
  static const double _capsuleVerticalPadding = 4.0;
  static const double _capsuleTopInset =
      _capsuleBorderWidth + _capsuleVerticalPadding;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double circleSize = narrow ? 26.0 : 30.0;
    final String target = _resolvedTargetCefr();
    final List<CefrMilestoneEntry> list = widget.milestones;

    CefrMilestoneEntry? selected;
    int currentIdx = 0;
    int targetIdx = 0;

    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      if (m.cefrLevel == widget.activeCefr || m.status == 'IN_PROGRESS') {
        currentIdx = i;
      }
      if (m.cefrLevel == target) {
        targetIdx = i;
      }
      if (m.cefrLevel == _selectedCefr) {
        selected = m;
      }
    }
    selected ??= list.isNotEmpty ? list[currentIdx] : null;

    return ProgressSurfaceCard(
      key: const Key('progressRoadmapCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Lộ trình CEFR',
            trailing: ProgressTonePill(label: 'Mục tiêu $target'),
          ),
          if (widget.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary500),
              ),
            )
          else if (selected != null) ...[
            const SizedBox(height: 11),
            Container(
              padding: EdgeInsets.fromLTRB(
                narrow ? 4 : 8,
                10,
                narrow ? 4 : 8,
                8,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.0, 0.55, 1.0],
                  colors: [
                    Color(0xFFECF8F0),
                    Color(0xFFF7FCF9),
                    Color(0xFFFBFCFE),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ProgressPalette.emerald50),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _capsuleTopInset,
                    height: circleSize,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _CefrTrackLinePainter(
                          count: list.length,
                          currentIdx: currentIdx,
                          targetIdx: math.max(currentIdx, targetIdx),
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
                            isTarget: list[i].cefrLevel == target,
                            isSelected: list[i].cefrLevel == selected.cefrLevel,
                            narrow: narrow,
                            circleSize: circleSize,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(
              height: 20,
              thickness: 1,
              color: ProgressPalette.slate100,
            ),
            _buildSelectedSummaryBox(selected, target),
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
                      constraints: const BoxConstraints(minHeight: 38),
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
                          12.5,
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
    required bool isTarget,
    required bool isSelected,
    required bool narrow,
    required double circleSize,
  }) {
    final bool completed = _isCompleted(milestone);
    final double ratio = milestone.totalLessons > 0
        ? (milestone.completedLessonCount / milestone.totalLessons)
            .clamp(0.0, 1.0)
        : 0.0;

    Widget inner = const SizedBox.shrink();
    Color fill = ProgressPalette.white;
    Color border = ProgressPalette.slate300;
    double borderWidth = 2.0;

    if (completed) {
      fill = ProgressPalette.emerald700;
      border = ProgressPalette.emerald700;
      inner = const Icon(
        Icons.check_rounded,
        size: 15,
        color: ProgressPalette.white,
      );
    } else if (isActive) {
      fill = ProgressPalette.emerald700;
      border = ProgressPalette.emerald100;
      borderWidth = 2.5;
      inner = Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ActiveNodeRingPainter(progress: ratio),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: ProgressPalette.white,
              shape: BoxShape.circle,
            ),
          ),
        ],
      );
    } else if (isTarget) {
      fill = ProgressPalette.white;
      border = ProgressPalette.emerald700;
      borderWidth = 2.2;
      inner = const Icon(
        Icons.flag_rounded,
        size: 14,
        color: ProgressPalette.emerald700,
      );
    }

    String? roleLabel;
    Color roleColor = ProgressPalette.inkSecondary;
    if (isActive) {
      roleLabel = 'Đang học';
      roleColor = ProgressPalette.emerald700;
    } else if (isTarget) {
      roleLabel = 'Mục tiêu';
      roleColor = ProgressPalette.emerald650;
    } else if (completed) {
      roleLabel = 'Đã xong';
      roleColor = ProgressPalette.emerald700;
    } else if (isSelected) {
      roleLabel = 'Đang xem';
      roleColor = ProgressPalette.inkSecondary;
    }

    final Color levelColor = (isActive || completed)
        ? ProgressPalette.emerald700
        : isTarget
        ? ProgressPalette.emerald650
        : isSelected
        ? ProgressPalette.ink
        : ProgressPalette.inkSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          'Mốc ${milestone.cefrLevel}, ${milestone.completedLessonCount}/${milestone.totalLessons} bài${roleLabel != null ? ', $roleLabel' : ''}',
      child: GestureDetector(
        key: Key('progressMilestone_${milestone.cefrLevel}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_selectedCefr == milestone.cefrLevel) {
            (widget.onOpenMilestoneDetail ?? widget.onSelectMilestone)(
              milestone,
            );
          } else {
            setState(() => _selectedCefr = milestone.cefrLevel);
          }
        },
        child: Container(
          key: ValueKey('progressSelectedCapsule_${milestone.cefrLevel}'),
          margin: isSelected
              ? EdgeInsets.zero
              : const EdgeInsets.all(_capsuleBorderWidth),
          padding: const EdgeInsets.symmetric(
            vertical: _capsuleVerticalPadding,
            horizontal: 2,
          ),
          decoration: BoxDecoration(
            color: isSelected ? ProgressPalette.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            border: isSelected
                ? Border.all(
                    color: isActive
                        ? ProgressPalette.emerald700
                        : ProgressPalette.ink,
                    width: _capsuleBorderWidth,
                  )
                : null,
            boxShadow: isSelected
                ? const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.04 : 1.0,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                child: Container(
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: Border.all(color: border, width: borderWidth),
                    boxShadow: isActive
                        ? const [
                            BoxShadow(
                              color: Color(0x3D59B070),
                              spreadRadius: 2.5,
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: inner,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                milestone.cefrLevel,
                maxLines: 1,
                style: designHeading(
                  narrow ? 12 : 13,
                  color: levelColor,
                  height: 1.15,
                ).copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              if (roleLabel == null)
                const SizedBox(height: 14)
              else
                SizedBox(
                  height: 14,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        roleLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          10,
                          weight: FontWeight.w700,
                          color: roleColor,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedSummaryBox(CefrMilestoneEntry sel, String target) {
    final String cefrTitle =
        '${sel.cefrLevel} · ${_cefrNames[sel.cefrLevel] ?? 'CEFR'}';
    final bool completed = _isCompleted(sel);
    final bool isActive =
        sel.cefrLevel == widget.activeCefr || sel.status == 'IN_PROGRESS';
    final bool isTarget = sel.cefrLevel == target;
    final bool isHighlight = completed || isActive || isTarget;

    final String? statusBadgeLabel = isActive
        ? 'Đang học'
        : completed
        ? 'Đã xong'
        : isTarget
        ? 'Mục tiêu'
        : null;

    final breakdown = widget.skillCountsByLevel?[sel.cefrLevel];
    final bool hasSkillBreakdown =
        breakdown != null && breakdown.totalLessons > 0;
    final double ratio = sel.totalLessons > 0
        ? (sel.completedLessonCount / sel.totalLessons).clamp(0.0, 1.0)
        : 0.0;
    final ProgressSuggestedLesson? suggested =
        widget.suggestedByCefr[sel.cefrLevel] ??
        widget.suggestedByCefr[sel.cefrLevel.toUpperCase()];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      cefrTitle,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: designHeading(
                        14.5,
                        color: ProgressPalette.ink,
                        height: 1.2,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (statusBadgeLabel != null) ...[
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 74),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ProgressPalette.emerald25,
                          borderRadius: AppRadius.pill,
                          border: Border.all(
                            color: ProgressPalette.emerald200,
                          ),
                        ),
                        child: Text(
                          statusBadgeLabel,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            10.5,
                            weight: FontWeight.w700,
                            color: ProgressPalette.emerald700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            ProgressTonePill(
              label: '${sel.completedLessonCount}/${sel.totalLessons} bài',
              tone: isHighlight
                  ? ProgressPillTone.emerald
                  : ProgressPillTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (hasSkillBreakdown) ...[
          _buildSkillBarRow(
            skillKey: 'GRAMMAR',
            name: 'Ngữ pháp',
            done: breakdown.grammar.done,
            total: breakdown.grammar.total,
          ),
          const SizedBox(height: 8),
          _buildSkillBarRow(
            skillKey: 'LISTENING',
            name: 'Nghe hiểu',
            done: breakdown.listening.done,
            total: breakdown.listening.total,
          ),
          const SizedBox(height: 8),
          _buildSkillBarRow(
            skillKey: 'READING',
            name: 'Đọc hiểu',
            done: breakdown.reading.done,
            total: breakdown.reading.total,
          ),
        ] else ...[
          ClipRRect(
            borderRadius: AppRadius.pill,
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: isHighlight
                  ? ProgressPalette.emerald50
                  : ProgressPalette.slate100,
              color: isHighlight
                  ? ProgressPalette.emerald700
                  : ProgressPalette.slate300,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Giáo trình cốt lõi (Ngữ pháp · Nghe · Đọc) · Chi tiết mốc gồm đủ 6 kỹ năng',
            style: designText(
              11.5,
              weight: FontWeight.w500,
              color: ProgressPalette.inkTertiary,
              height: 1.35,
            ),
          ),
        ],
        if (suggested != null) ...[
          const SizedBox(height: 10),
          _buildSuggestedStrip(sel, suggested),
        ],
        const SizedBox(height: 11),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ProgressActionPillButton(
                key: const Key('progressOpenMilestoneDetail'),
                label: 'Xem chi tiết mốc ${sel.cefrLevel} →',
                secondary: true,
                onPressed: () =>
                    (widget.onOpenMilestoneDetail ?? widget.onSelectMilestone)(
                      sel,
                    ),
              ),
              if (widget.onContinueMilestone != null && !completed)
                ProgressActionPillButton(
                  key: const Key('progressContinueMilestone'),
                  label: 'Tiếp tục ${sel.cefrLevel} →',
                  onPressed: () => widget.onContinueMilestone!(sel, suggested),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestedStrip(
    CefrMilestoneEntry sel,
    ProgressSuggestedLesson suggested,
  ) {
    final pal = progressSkillThemeFor(suggested.skillKey);
    final Widget strip = Container(
      key: const Key('progressRoadmapSuggestion'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: ProgressPalette.emeraldTint,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: ProgressPalette.emerald200),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: pal.iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(pal.icon, size: 15, color: pal.accent),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tiếp theo: ${suggested.title}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    13,
                    weight: FontWeight.w700,
                    color: ProgressPalette.emerald700,
                    height: 1.3,
                  ),
                ),
                if (suggested.subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    suggested.subtitle,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      11.5,
                      weight: FontWeight.w500,
                      color: ProgressPalette.inkSecondary,
                      height: 1.25,
                    ),
                  ),
                ],
              ],
            ),
          ),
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

  Widget _buildSkillBarRow({
    required String skillKey,
    required String name,
    required int done,
    required int total,
  }) {
    final pal = progressSkillThemeFor(skillKey);
    final double ratio = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(pal.icon, size: 15, color: pal.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: designText(
                  12.5,
                  weight: FontWeight.w600,
                  color: ProgressPalette.inkSecondary,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$done/$total bài',
              maxLines: 1,
              softWrap: false,
              style: designHeading(
                12,
                color: pal.accent,
                height: 1.2,
              ).copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: AppRadius.pill,
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: pal.trackBg,
            color: pal.stripe,
          ),
        ),
      ],
    );
  }
}

class _CefrTrackLinePainter extends CustomPainter {
  const _CefrTrackLinePainter({
    required this.count,
    required this.currentIdx,
    required this.targetIdx,
  });

  final int count;
  final int currentIdx;
  final int targetIdx;

  void _drawDashedSegment(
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
    if (count < 2) return;
    final double slotW = size.width / count;
    double xOf(int idx) => slotW * (idx + 0.5);
    final double y = size.height / 2;
    final double xStart = xOf(0);
    final double xEnd = xOf(count - 1);
    final double xCur = xOf(currentIdx.clamp(0, count - 1));
    final double xTgt = math.max(xCur, xOf(targetIdx.clamp(0, count - 1)));

    // Segment 3: fine dashed line beyond target (xTgt -> xEnd)
    if (xTgt < xEnd) {
      _drawDashedSegment(
        canvas,
        xTgt,
        xEnd,
        y,
        Paint()
          ..color = ProgressPalette.slate200
          ..strokeWidth = 2,
        dash: 3,
        gap: 5,
      );
    }

    // Segment 2: neutral dashed line from current to target (xCur -> xTgt)
    if (xCur < xTgt) {
      _drawDashedSegment(
        canvas,
        xCur,
        xTgt,
        y,
        Paint()
          ..color = ProgressPalette.slate300
          ..strokeWidth = 2.5,
        dash: 5,
        gap: 4,
      );
    }

    // Segment 1: solid emerald progress line actually completed (xStart -> xCur)
    if (xCur > xStart) {
      canvas.drawLine(
        Offset(xStart, y),
        Offset(xCur, y),
        Paint()
          ..shader = const LinearGradient(
            colors: [ProgressPalette.emerald700, ProgressPalette.emerald500],
          ).createShader(Rect.fromLTWH(xStart, y - 2, xCur - xStart, 4))
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CefrTrackLinePainter oldDelegate) =>
      count != oldDelegate.count ||
      currentIdx != oldDelegate.currentIdx ||
      targetIdx != oldDelegate.targetIdx;
}

class _ActiveNodeRingPainter extends CustomPainter {
  const _ActiveNodeRingPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = ProgressPalette.emerald100.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = ProgressPalette.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ActiveNodeRingPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
