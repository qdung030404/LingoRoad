import 'dart:math' as math;
import 'dart:ui' as ui;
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
  int _prevSelectedIdx = 0;
  int _cefrDir = 1;
  bool _started = false;

  late final AnimationController _trackCtrl;
  late final AnimationController _summaryCtrl;
  late final Listenable _chartRepaint;

  int _indexOfCefr(List<CefrMilestoneEntry> list, String cefr) {
    final idx = list.indexWhere((m) => m.cefrLevel == cefr);
    if (idx >= 0) return idx;
    final activeIdx = list.indexWhere(
      (m) => m.cefrLevel == widget.activeCefr || m.status == 'IN_PROGRESS',
    );
    return activeIdx >= 0 ? activeIdx : 0;
  }

  @override
  void initState() {
    super.initState();
    _prevSelectedIdx = _indexOfCefr(widget.milestones, _selectedCefr);
    _trackCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _summaryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _chartRepaint = Listenable.merge([_trackCtrl, _summaryCtrl]);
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
      _prevSelectedIdx = _indexOfCefr(widget.milestones, _selectedCefr);
    } else if (widget.milestones.isNotEmpty &&
        !widget.milestones.any((m) => m.cefrLevel == _selectedCefr)) {
      _selectedCefr = widget.activeCefr;
      _prevSelectedIdx = _indexOfCefr(widget.milestones, _selectedCefr);
    }
    if (oldWidget.loading && !widget.loading) {
      _prevSelectedIdx = _indexOfCefr(widget.milestones, _selectedCefr);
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
    final int prevIdx = _indexOfCefr(widget.milestones, _selectedCefr);
    final int prevRank = _cefrOrder.indexOf(_selectedCefr.toUpperCase());
    final int nextRank = _cefrOrder.indexOf(nextCefr.toUpperCase());
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _prevSelectedIdx = prevIdx;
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

  static const double _capsuleBorderWidth = 1.4;
  static const double _capsuleVerticalPadding = 4.0;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final double chartPlotHeight = narrow ? 116.0 : 128.0;
    final String target = _resolvedTargetCefr();
    final List<CefrMilestoneEntry> list = widget.milestones;

    CefrMilestoneEntry? selected;
    int currentIdx = 0;
    int targetIdx = 0;
    int selectedIdx = 0;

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
        selectedIdx = i;
      }
    }
    if (selected == null && list.isNotEmpty) {
      selected = list[currentIdx];
      selectedIdx = currentIdx;
    }

    return ProgressSurfaceCard(
      key: const Key('progressRoadmapCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Lộ trình CEFR',
            icon: Icons.route_rounded,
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
            const SizedBox(height: 14),
            Container(
              padding: EdgeInsets.fromLTRB(
                narrow ? 4 : 8,
                8,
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
                    Color(0xFFF8FCFA),
                    Color(0xFFFFFFFF),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ProgressPalette.emerald100),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: chartPlotHeight,
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          key: const Key('progressRoadmapChartCanvas'),
                          painter: _CefrRoadmapChartPainter(
                            milestones: list,
                            currentIdx: currentIdx,
                            targetIdx: math.max(currentIdx, targetIdx),
                            selectedIdx: selectedIdx,
                            prevSelectedIdx: _prevSelectedIdx,
                            narrow: narrow,
                            trackAnimation: _trackCtrl,
                            selectionAnimation: _summaryCtrl,
                            repaint: _chartRepaint,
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
                          child: _buildMilestoneColumn(
                            milestone: list[i],
                            isActive: list[i].cefrLevel == widget.activeCefr ||
                                list[i].status == 'IN_PROGRESS',
                            isTarget: list[i].cefrLevel == target,
                            isSelected: list[i].cefrLevel == selected.cefrLevel,
                            narrow: narrow,
                            chartPlotHeight: chartPlotHeight,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(
              height: 28,
              thickness: 1,
              color: ProgressPalette.slate100,
            ),
            ProgressAnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: MediaQuery.disableAnimationsOf(context)
                  ? _buildSelectedSummaryBox(selected, target)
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
                      child: _buildSelectedSummaryBox(selected, target),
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

  Widget _buildMilestoneColumn({
    required CefrMilestoneEntry milestone,
    required bool isActive,
    required bool isTarget,
    required bool isSelected,
    required bool narrow,
    required double chartPlotHeight,
  }) {
    final bool completed = _isCompleted(milestone);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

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
            _selectMilestoneCefr(milestone.cefrLevel);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: chartPlotHeight),
            AnimatedContainer(
              key: ValueKey('progressSelectedCapsule_${milestone.cefrLevel}'),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: double.infinity,
              margin: EdgeInsets.symmetric(
                horizontal: narrow ? 1 : 2,
              ),
              padding: const EdgeInsets.symmetric(
                vertical: _capsuleVerticalPadding,
                horizontal: 2,
              ),
              decoration: BoxDecoration(
                color: isSelected ? ProgressPalette.white : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? (isActive || isTarget || completed
                            ? ProgressPalette.emerald700
                            : ProgressPalette.ink)
                      : Colors.transparent,
                  width: _capsuleBorderWidth,
                ),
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
                children: [
                  AnimatedDefaultTextStyle(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    style: designHeading(
                      narrow ? 12 : 13,
                      color: levelColor,
                      height: 1.15,
                    ).copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    child: Text(
                      milestone.cefrLevel,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  if (roleLabel == null)
                    const SizedBox(height: 13)
                  else
                    SizedBox(
                      height: 13,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            roleLabel,
                            maxLines: 1,
                            softWrap: false,
                            style: designText(
                              9.5,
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
          ],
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
        const SizedBox(height: 13),
        if (hasSkillBreakdown) ...[
          _buildSkillBarRow(
            skillKey: 'GRAMMAR',
            name: 'Ngữ pháp',
            done: breakdown.grammar.done,
            total: breakdown.grammar.total,
          ),
          const SizedBox(height: 10),
          _buildSkillBarRow(
            skillKey: 'LISTENING',
            name: 'Nghe hiểu',
            done: breakdown.listening.done,
            total: breakdown.listening.total,
          ),
          const SizedBox(height: 10),
          _buildSkillBarRow(
            skillKey: 'READING',
            name: 'Đọc hiểu',
            done: breakdown.reading.done,
            total: breakdown.reading.total,
          ),
        ] else ...[
          ProgressAnimatedBar(
            value: ratio,
            minHeight: 8,
            backgroundColor: isHighlight
                ? ProgressPalette.emerald50
                : ProgressPalette.slate100,
            color: isHighlight
                ? ProgressPalette.emerald700
                : ProgressPalette.slate300,
          ),
          const SizedBox(height: 9),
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
          const SizedBox(height: 14),
          _buildSuggestedStrip(sel, suggested),
        ],
        const SizedBox(height: 14),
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
                13.5,
                color: pal.accent,
                height: 1.15,
              ).copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ProgressAnimatedBar(
          value: ratio,
          minHeight: 6,
          backgroundColor: pal.trackBg,
          color: pal.stripe,
        ),
      ],
    );
  }
}

class _CefrRoadmapChartPainter extends CustomPainter {
  const _CefrRoadmapChartPainter({
    required this.milestones,
    required this.currentIdx,
    required this.targetIdx,
    required this.selectedIdx,
    required this.prevSelectedIdx,
    required this.narrow,
    required this.trackAnimation,
    required this.selectionAnimation,
    super.repaint,
  });

  final List<CefrMilestoneEntry> milestones;
  final int currentIdx;
  final int targetIdx;
  final int selectedIdx;
  final int prevSelectedIdx;
  final bool narrow;
  final Animation<double> trackAnimation;
  final Animation<double> selectionAnimation;

  static const List<double> _sixStepFactors = [
    0.30,
    0.42,
    0.55,
    0.70,
    0.85,
    1.00,
  ];

  bool _isCompleted(CefrMilestoneEntry m) =>
      m.status == 'COMPLETED' ||
      (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);

  double _stepFactor(int index, int count) {
    if (count == _sixStepFactors.length) return _sixStepFactors[index];
    if (count <= 1) return 0.7;
    return 0.30 + 0.70 * (index / (count - 1));
  }

  Path _segmentPath(Offset a, Offset b, double slotW) {
    final double handle = 0.38 * slotW;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx + handle, a.dy, b.dx - handle, b.dy, b.dx, b.dy);
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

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

  void _drawPercentPill({
    required Canvas canvas,
    required Size size,
    required Offset anchor,
    required double nodeRadius,
    required String label,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: designHeading(
          narrow ? 9.0 : 9.5,
          color: textColor,
          height: 1.0,
        ).copyWith(
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final double pillW = tp.width + (narrow ? 7.0 : 9.0);
    final double pillH = tp.height + 5.0;
    final double cx = anchor.dx.clamp(pillW / 2 + 2.0, size.width - pillW / 2 - 2.0);
    final double top = math.max(2.0, anchor.dy - nodeRadius - pillH - 4.0);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - pillW / 2, top, pillW, pillH),
      const Radius.circular(999),
    );

    canvas.drawRRect(rect, Paint()..color = bgColor);
    if (borderColor.a > 0) {
      canvas.drawRRect(
        rect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
    tp.paint(
      canvas,
      Offset(cx - tp.width / 2, top + (pillH - tp.height) / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final int count = milestones.length;
    if (count == 0 || size.width <= 0 || size.height <= 0) return;

    final double t = kProgressSpringCurve.transform(
      trackAnimation.value.clamp(0.0, 1.0),
    );
    final double selT = kProgressSpringCurve.transform(
      selectionAnimation.value.clamp(0.0, 1.0),
    );

    final int safeCur = currentIdx.clamp(0, count - 1);
    final int safeTgt = math.max(safeCur, targetIdx.clamp(0, count - 1));
    final int safeSel = selectedIdx.clamp(0, count - 1);
    final int safePrevSel = prevSelectedIdx.clamp(0, count - 1);

    const double topHeadroom = 28.0;
    const double bottomPad = 6.0;
    final double baseY = size.height - bottomPad;
    final double maxPillarH = math.max(24.0, baseY - topHeadroom);
    final double slotW = size.width / count;
    final double barW = (slotW * 0.48).clamp(18.0, 28.0);

    final List<double> pillarHeights = List<double>.generate(
      count,
      (i) => maxPillarH * _stepFactor(i, count),
    );
    final List<Offset> points = List<Offset>.generate(
      count,
      (i) => Offset((i + 0.5) * slotW, baseY - pillarHeights[i]),
    );

    // 1. Subtle horizontal reference gridlines + baseline
    final gridPaint = Paint()
      ..color = ProgressPalette.emerald100.withValues(alpha: 0.78)
      ..strokeWidth = 1.0;
    for (final frac in const [0.33, 0.66, 1.0]) {
      final double y = baseY - maxPillarH * frac;
      _drawDashedHorizontal(
        canvas,
        4.0,
        size.width - 4.0,
        y,
        gridPaint,
        dash: 3.0,
        gap: 4.5,
      );
    }
    canvas.drawLine(
      Offset(4.0, baseY),
      Offset(size.width - 4.0, baseY),
      Paint()
        ..color = ProgressPalette.emerald100
        ..strokeWidth = 1.1,
    );

    // 2. Smoothly gliding vertical spotlight band behind the inspected column
    final double interpSelIdx = safePrevSel + (safeSel - safePrevSel) * selT;
    final double spotW = (slotW - (narrow ? 2.0 : 4.0)).clamp(24.0, slotW);
    final double spotLeft = (interpSelIdx + 0.5) * slotW - spotW / 2;
    final spotRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(spotLeft, 2.0, spotW, size.height - 3.0),
      topLeft: const Radius.circular(11),
      topRight: const Radius.circular(11),
      bottomLeft: const Radius.circular(6),
      bottomRight: const Radius.circular(6),
    );
    canvas.drawRRect(
      spotRRect,
      Paint()..color = Colors.white.withValues(alpha: 0.78),
    );
    canvas.drawRRect(
      spotRRect,
      Paint()
        ..color = ProgressPalette.emerald200.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 3. Soft journey area wash beneath the planned climb (current -> target)
    if (count >= 2 && safeTgt > safeCur && t > 0.01) {
      final areaPath = Path()..moveTo(points[safeCur].dx, points[safeCur].dy);
      for (var i = safeCur; i < safeTgt; i++) {
        final curr = points[i];
        final next = points[i + 1];
        final double handle = 0.38 * slotW;
        areaPath.cubicTo(
          curr.dx + handle,
          curr.dy,
          next.dx - handle,
          next.dy,
          next.dx,
          next.dy,
        );
      }
      areaPath
        ..lineTo(points[safeTgt].dx, baseY)
        ..lineTo(points[safeCur].dx, baseY)
        ..close();
      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, points[safeTgt].dy),
            Offset(0, baseY),
            [
              ProgressPalette.emerald500.withValues(alpha: 0.11 * t),
              ProgressPalette.emerald500.withValues(alpha: 0.0),
            ],
          ),
      );
    }

    // 4. Ascending CEFR step pillars with honest bottom-up lesson completion fill
    for (var i = 0; i < count; i++) {
      final m = milestones[i];
      final bool completed = _isCompleted(m);
      final bool isActive = i == safeCur;
      final bool isTarget = i == safeTgt;
      final bool isSelected = i == safeSel;
      final bool inMission = i <= safeTgt;
      final double ratio = m.totalLessons > 0
          ? (m.completedLessonCount / m.totalLessons).clamp(0.0, 1.0)
          : 0.0;

      final double h = pillarHeights[i];
      final rect = Rect.fromLTWH(points[i].dx - barW / 2, baseY - h, barW, h);
      final rrect = RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
        bottomLeft: const Radius.circular(5),
        bottomRight: const Radius.circular(5),
      );

      // Pillar track background
      final Color trackColor = inMission
          ? (isSelected ? const Color(0xFFDDF1E4) : const Color(0xFFE4F4EA))
          : (isSelected ? const Color(0xFFE8EEF4) : ProgressPalette.slate100);
      canvas.drawRRect(rrect, Paint()..color = trackColor);

      // Honest lesson completion fill (animated bottom-up strictly by actual ratio)
      if ((completed || ratio > 0) && t > 0.02) {
        final double effectiveRatio = completed ? 1.0 : ratio;
        final double rawFillH = h * effectiveRatio * t;
        final double fillH = (m.completedLessonCount > 0 || completed)
            ? math.max(rawFillH, math.min(h, 7.0 * t))
            : rawFillH;

        canvas.save();
        canvas.clipRRect(rrect);
        final fillRect = Rect.fromLTWH(rect.left, baseY - fillH, barW, fillH);
        canvas.drawRect(
          fillRect,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(rect.left, fillRect.top),
              Offset(rect.left, baseY),
              const [
                ProgressPalette.emerald500,
                ProgressPalette.emerald700,
              ],
            ),
        );
        if (!completed && fillH > 2.5) {
          canvas.drawLine(
            Offset(rect.left + 2, fillRect.top + 0.8),
            Offset(rect.right - 2, fillRect.top + 0.8),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.45)
              ..strokeWidth = 1.4,
          );
        }
        canvas.restore();
      }

      // Pillar outline (dashed accent for uncompleted target summit)
      if (isTarget && !completed && !isActive) {
        final borderPath = Path()..addRRect(rrect);
        _drawDashedPath(
          canvas,
          borderPath,
          Paint()
            ..color = ProgressPalette.emerald600
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
          dash: 3.6,
          gap: 2.6,
        );
      } else {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = isSelected
                ? (inMission
                      ? ProgressPalette.emerald600
                      : ProgressPalette.slate300)
                : (inMission
                      ? ProgressPalette.emerald200
                      : ProgressPalette.slate200)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 1.25 : 1.0,
        );
      }
    }

    // 5. Smooth ascending S-curve connecting pillar tops
    if (count >= 2) {
      // Beyond target (fine dotted slate)
      for (var i = safeTgt; i < count - 1; i++) {
        _drawDashedPath(
          canvas,
          _segmentPath(points[i], points[i + 1], slotW),
          Paint()
            ..color = ProgressPalette.slate300
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
          dash: 2.6,
          gap: 4.6,
        );
      }

      // Planned journey ahead (current -> target: dashed emerald guide, never solid!)
      for (var i = safeCur; i < safeTgt; i++) {
        _drawDashedPath(
          canvas,
          _segmentPath(points[i], points[i + 1], slotW),
          Paint()
            ..color = ProgressPalette.emerald500.withValues(alpha: 0.78)
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
          dash: 5.0,
          gap: 4.0,
        );
      }

      // Completed trajectory up to current active level (animated solid emerald)
      if (safeCur > 0 && t > 0.01) {
        final completedPath = Path()..moveTo(points[0].dx, points[0].dy);
        for (var i = 0; i < safeCur; i++) {
          final curr = points[i];
          final next = points[i + 1];
          final double handle = 0.38 * slotW;
          completedPath.cubicTo(
            curr.dx + handle,
            curr.dy,
            next.dx - handle,
            next.dy,
            next.dx,
            next.dy,
          );
        }
        final strokePaint = Paint()
          ..shader = ui.Gradient.linear(
            points[0],
            points[safeCur],
            const [ProgressPalette.emerald700, ProgressPalette.emerald500],
          )
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;
        for (final metric in completedPath.computeMetrics()) {
          canvas.drawPath(
            metric.extractPath(0.0, metric.length * t),
            strokePaint,
          );
        }
      }
    }

    // 6. Summit nodes & compact floating percentage pills
    for (var i = 0; i < count; i++) {
      final m = milestones[i];
      final Offset center = points[i];
      final bool completed = _isCompleted(m);
      final bool isActive = i == safeCur;
      final bool isTarget = i == safeTgt;
      final bool isSelected = i == safeSel;
      final double ratio = m.totalLessons > 0
          ? (m.completedLessonCount / m.totalLessons).clamp(0.0, 1.0)
          : 0.0;

      double nodeRadius = 4.2;

      if (completed) {
        nodeRadius = 9.0;
        canvas.drawCircle(
          center,
          9.6,
          Paint()..color = ProgressPalette.white,
        );
        canvas.drawCircle(
          center,
          8.2,
          Paint()..color = ProgressPalette.emerald700,
        );
        final checkPath = Path()
          ..moveTo(center.dx - 3.3, center.dy + 0.1)
          ..lineTo(center.dx - 0.8, center.dy + 2.7)
          ..lineTo(center.dx + 3.6, center.dy - 2.5);
        canvas.drawPath(
          checkPath,
          Paint()
            ..color = ProgressPalette.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      } else if (isActive) {
        nodeRadius = 9.5;
        canvas.drawCircle(
          center,
          12.5,
          Paint()..color = ProgressPalette.emerald500.withValues(alpha: 0.24),
        );
        canvas.drawCircle(
          center,
          9.6,
          Paint()..color = ProgressPalette.white,
        );
        canvas.drawCircle(
          center,
          8.2,
          Paint()..color = ProgressPalette.emerald700,
        );
        canvas.drawCircle(
          center,
          3.1,
          Paint()..color = ProgressPalette.white,
        );
      } else if (isTarget) {
        nodeRadius = 10.0;
        if (isSelected) {
          canvas.drawCircle(
            center,
            12.4,
            Paint()..color = ProgressPalette.emerald500.withValues(alpha: 0.16),
          );
        }
        canvas.drawCircle(
          center,
          9.4,
          Paint()..color = ProgressPalette.white,
        );
        canvas.drawCircle(
          center,
          9.4,
          Paint()
            ..color = ProgressPalette.emerald700
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        // Crisp vector flag marker
        final polePaint = Paint()
          ..color = ProgressPalette.emerald700
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(center.dx - 2.6, center.dy - 4.0),
          Offset(center.dx - 2.6, center.dy + 4.3),
          polePaint,
        );
        final flagPath = Path()
          ..moveTo(center.dx - 2.2, center.dy - 3.9)
          ..lineTo(center.dx + 4.0, center.dy - 1.6)
          ..lineTo(center.dx - 2.2, center.dy + 0.8)
          ..close();
        canvas.drawPath(flagPath, Paint()..color = ProgressPalette.emerald700);
      } else {
        nodeRadius = isSelected ? 5.6 : 4.2;
        canvas.drawCircle(
          center,
          nodeRadius,
          Paint()..color = ProgressPalette.white,
        );
        canvas.drawCircle(
          center,
          nodeRadius,
          Paint()
            ..color = isSelected
                ? ProgressPalette.emerald700
                : (i < safeTgt
                      ? ProgressPalette.emerald500
                      : ProgressPalette.slate300)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      final bool showPercentPill =
          isActive || isSelected || completed || m.completedLessonCount > 0;
      if (showPercentPill) {
        final String pctLabel = '${(ratio * 100).round()}%';
        final bool strong = isActive || completed;
        _drawPercentPill(
          canvas: canvas,
          size: size,
          anchor: center,
          nodeRadius: nodeRadius,
          label: pctLabel,
          bgColor: strong
              ? ProgressPalette.emerald700
              : (isSelected
                    ? ProgressPalette.white
                    : ProgressPalette.emerald25),
          borderColor: strong
              ? Colors.transparent
              : (i <= safeTgt
                    ? ProgressPalette.emerald200
                    : ProgressPalette.slate200),
          textColor: strong
              ? ProgressPalette.white
              : (isTarget
                    ? ProgressPalette.emerald700
                    : ProgressPalette.inkSecondary),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CefrRoadmapChartPainter oldDelegate) =>
      milestones != oldDelegate.milestones ||
      currentIdx != oldDelegate.currentIdx ||
      targetIdx != oldDelegate.targetIdx ||
      selectedIdx != oldDelegate.selectedIdx ||
      prevSelectedIdx != oldDelegate.prevSelectedIdx ||
      narrow != oldDelegate.narrow ||
      trackAnimation != oldDelegate.trackAnimation ||
      selectionAnimation != oldDelegate.selectionAnimation;
}
