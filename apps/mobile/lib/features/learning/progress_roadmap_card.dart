import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'progress_charts_widgets.dart';

part 'progress_roadmap_views.dart';

Map<String, String> get _cefrNames => {
    'A1': AppLocalizations.current.tr('learning.progress.cefrShortA1'),
    'A2': AppLocalizations.current.tr('learning.progress.cefrShortA2'),
    'B1': AppLocalizations.current.tr('learning.progress.cefrShortB1'),
    'B2': AppLocalizations.current.tr('learning.progress.cefrShortB2'),
    'C1': AppLocalizations.current.tr('learning.progress.cefrShortC1'),
    'C2': AppLocalizations.current.tr('learning.progress.cefrShortC2'),
  };
const List<String> _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];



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
    padding: AppSpacing.fromLTRB(16, 20, 16, 12),
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(bottom: AppBorders.subtleSide),
    ),
    child: Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.primary25,
              borderRadius: AppRadius.smRadius,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: AppColors.primary700),
          ),
          AppSpacing.gapW10,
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

  late String _selectedCefr = widget.activeCefr;
  int _cefrDir = 1;
  bool _started = false;
  final Map<String, GlobalKey> _milestoneNodeKeys = {
    for (final lvl in _cefrOrder) lvl: GlobalKey(),
  };

  late final AnimationController _trackCtrl;
  late final AnimationController _summaryCtrl;

  GlobalKey _nodeKeyFor(String cefrLevel) =>
      _milestoneNodeKeys.putIfAbsent(cefrLevel.toUpperCase(), GlobalKey.new);

  void _ensureMilestoneVisible(String cefrLevel, {bool animate = true}) {
    final ctx = _milestoneNodeKeys[cefrLevel.toUpperCase()]?.currentContext;
    if (ctx == null) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: (!animate || reduceMotion)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _cefrOrder.indexOf(_selectedCefr.toUpperCase()) >= 3) {
          _ensureMilestoneVisible(_selectedCefr, animate: false);
        }
      });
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _cefrOrder.indexOf(_selectedCefr.toUpperCase()) >= 3) {
          _ensureMilestoneVisible(_selectedCefr, animate: false);
        }
      });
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureMilestoneVisible(nextCefr);
    });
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
    final double ringSize = narrow ? 56.0 : 60.0;
    final double ringCenterY = 6.0 + ringSize / 2;
    final double minSlotWidth = narrow ? 76.0 : 82.0;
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
      padding: AppSpacing.all(narrow ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.cefrRoadmapTitle'),
            icon: Icons.route_rounded,
            trailing: Container(
              padding: AppSpacing.badgePadding,
              decoration: BoxDecoration(
                color: ProgressPalette.amberBg,
                borderRadius: AppRadius.pill,
                border: AppBorders.solid(ProgressPalette.amberBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.flag_rounded,
                    size: 13,
                    color: ProgressPalette.amberAccent,
                  ),
                  AppSpacing.gapW4,
                  Text(
                    context.tr(
                      'learning.progress.targetCefrPill',
                      args: <String, Object?>{'target': target},
                    ),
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
            Padding(
              padding: AppSpacing.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary500),
              ),
            )
          else if (selected != null) ...[
            AppSpacing.gapH16,
            LayoutBuilder(
              builder: (context, constraints) {
                const double edgePad = 6.0;
                final double innerAvailable = math.max(
                  0.0,
                  constraints.maxWidth - edgePad * 2,
                );
                final double minTotalWidth = list.length * minSlotWidth;
                final double trackWidth = math.max(
                  innerAvailable,
                  minTotalWidth,
                );
                final double slotWidth = list.isEmpty
                    ? minSlotWidth
                    : trackWidth / list.length;

                return SingleChildScrollView(
                  key: const Key('progressRoadmapTrackScroll'),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: AppSpacing.symmetric(horizontal: edgePad, vertical: 6),
                  child: SizedBox(
                    width: trackWidth,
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
                              SizedBox(
                                key: _nodeKeyFor(list[i].cefrLevel),
                                width: slotWidth,
                                child: _buildMilestoneNode(
                                  milestone: list[i],
                                  isActive:
                                      list[i].cefrLevel == widget.activeCefr ||
                                      list[i].status == 'IN_PROGRESS',
                                  isLocked:
                                      hasIncompleteActive && i > currentIdx,
                                  isTarget: list[i].cefrLevel == target,
                                  isSelected:
                                      list[i].cefrLevel == selected!.cefrLevel,
                                  narrow: narrow,
                                  ringSize: ringSize,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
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
              AppSpacing.gapH10,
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
                      padding: AppSpacing.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.pill,
                        border: AppBorders.solid(ProgressPalette.slate200),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.showPreviousLevels
                            ? context.tr('learning.progress.hidePreviousLevels')
                            : context.tr('learning.progress.showPreviousLevels'),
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

}
