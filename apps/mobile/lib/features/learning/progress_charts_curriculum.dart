part of 'progress_charts_widgets.dart';

class ProgressCurriculumSummaryCard extends StatelessWidget {
  const ProgressCurriculumSummaryCard({
    super.key,
    required this.totalDone,
    required this.totalLessons,
    this.grammarCount,
    this.listeningCount,
    this.readingCount,
    this.milestones = const [],
    this.activeCefr,
    this.targetCefr,
    this.onSelectMilestone,
  });

  final int totalDone;
  final int totalLessons;
  final CefrSkillCount? grammarCount;
  final CefrSkillCount? listeningCount;
  final CefrSkillCount? readingCount;
  final List<CefrMilestoneEntry> milestones;
  final String? activeCefr;
  final String? targetCefr;
  final ValueChanged<CefrMilestoneEntry>? onSelectMilestone;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool hasBreakdown =
        grammarCount != null &&
        listeningCount != null &&
        readingCount != null &&
        (grammarCount!.total + listeningCount!.total + readingCount!.total) > 0;
    final bool canOpenSheet = milestones.isNotEmpty;
    void openSheet() => showCurriculumDistributionSheet(
      context: context,
      milestones: milestones,
      totalDone: totalDone,
      totalLessons: totalLessons,
      activeCefr: activeCefr,
      targetCefr: targetCefr,
      onSelectMilestone: onSelectMilestone,
    );

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProgressCardHeader(
          title: 'Giáo trình A1–C2',
          icon: Icons.menu_book_rounded,
          trailing: ProgressTonePill(label: '$totalDone/$totalLessons bài'),
        ),
        if (hasBreakdown) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _tile('GRAMMAR', 'Ngữ pháp', grammarCount!)),
              const SizedBox(width: 9),
              Expanded(child: _tile('LISTENING', 'Nghe hiểu', listeningCount!)),
              const SizedBox(width: 9),
              Expanded(child: _tile('READING', 'Đọc hiểu', readingCount!)),
            ],
          ),
        ],
        if (canOpenSheet) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ProgressActionPillButton(
              key: const Key('progressOpenCurriculumDistBtn'),
              label: 'Xem phân bố A1–C2 →',
              petrolSecondary: true,
              onPressed: openSheet,
            ),
          ),
        ],
      ],
    );

    if (!canOpenSheet) {
      return ProgressSurfaceCard(
        key: const Key('progressCurriculumSummaryCard'),
        child: body,
      );
    }

    return ProgressPressScale(
      pressedScale: 0.985,
      child: ProgressSurfaceCard(
        key: const Key('progressCurriculumSummaryCard'),
        padding: EdgeInsets.zero,
        child: Semantics(
          button: true,
          label: 'Giáo trình A1–C2, xem phân bố 6 bậc',
          child: Material(
            color: Colors.transparent,
            borderRadius: AppRadius.cardRadius,
            child: InkWell(
              borderRadius: AppRadius.cardRadius,
              onTap: openSheet,
              child: Padding(
                padding: EdgeInsets.all(narrow ? 14 : 18),
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(String key, String label, CefrSkillCount count) {
    final bool completedAll = count.total > 0 && count.done >= count.total;
    final pal = progressSkillThemeFor(key, metGoal: completedAll);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      decoration: BoxDecoration(
        color: completedAll ? pal.cardTint : ProgressPalette.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pal.badgeBorder.withValues(alpha: completedAll ? 1.0 : 0.85),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1A2029),
            offset: Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: buildProminentMetricValue(
              '${count.done}/${count.total}',
              color: pal.accent,
              numSize: 25,
              denomSize: 16,
              unitSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: ProgressPalette.inkSecondary,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showCurriculumDistributionSheet({
  required BuildContext context,
  required List<CefrMilestoneEntry> milestones,
  int? totalDone,
  int? totalLessons,
  String? activeCefr,
  String? targetCefr,
  ValueChanged<CefrMilestoneEntry>? onSelectMilestone,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _CurriculumDistributionSheet(
      milestones: milestones,
      totalDone: totalDone,
      totalLessons: totalLessons,
      activeCefr: activeCefr,
      targetCefr: targetCefr,
      onSelectMilestone: onSelectMilestone,
    ),
  );
}

class _CurriculumDistributionSheet extends StatelessWidget {
  const _CurriculumDistributionSheet({
    required this.milestones,
    this.totalDone,
    this.totalLessons,
    this.activeCefr,
    this.targetCefr,
    this.onSelectMilestone,
  });

  static const Map<String, String> _cefrNames = {
    'A1': 'Khởi đầu',
    'A2': 'Sơ cấp',
    'B1': 'Trung cấp',
    'B2': 'Trung cao',
    'C1': 'Cao cấp',
    'C2': 'Thành thạo',
  };

  final List<CefrMilestoneEntry> milestones;
  final int? totalDone;
  final int? totalLessons;
  final String? activeCefr;
  final String? targetCefr;
  final ValueChanged<CefrMilestoneEntry>? onSelectMilestone;

  @override
  Widget build(BuildContext context) {
    final int resolvedDone =
        totalDone ??
        milestones.fold<int>(0, (s, m) => s + m.completedLessonCount);
    final int resolvedTotal =
        totalLessons ?? milestones.fold<int>(0, (s, m) => s + m.totalLessons);
    final String normalizedActive = (activeCefr ?? '').trim().toUpperCase();
    final String normalizedTarget = (targetCefr ?? '').trim().toUpperCase();
    int activeIdx = -1;
    for (var i = 0; i < milestones.length; i++) {
      final m = milestones[i];
      final code = m.cefrLevel.trim().toUpperCase();
      if ((normalizedActive.isNotEmpty && code == normalizedActive) ||
          m.status == 'IN_PROGRESS') {
        activeIdx = i;
        break;
      }
    }
    final bool hasIncompleteActive =
        activeIdx >= 0 &&
        !(milestones[activeIdx].status == 'COMPLETED' ||
            (milestones[activeIdx].totalLessons > 0 &&
                milestones[activeIdx].completedLessonCount >=
                    milestones[activeIdx].totalLessons));
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Phân bố giáo trình A1–C2',
      child: ConstrainedBox(
        key: const Key('progressCurriculumDistributionSheet'),
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: ProgressPalette.slate25,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: ProgressPalette.white,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD6DF),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.stacked_bar_chart_rounded,
                            size: 22,
                            color: AppColors.primary700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phân bố giáo trình A1–C2',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: designHeading(
                                  17,
                                  color: ProgressPalette.ink,
                                  height: 1.2,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$resolvedDone/$resolvedTotal bài cốt lõi · ${milestones.length} bậc CEFR',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: designText(
                                  12,
                                  color: ProgressPalette.inkSecondary,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: 'Đóng bảng phân bố giáo trình',
                          child: Material(
                            color: ProgressPalette.slate50,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              key: const Key(
                                'progressCurriculumDistributionClose',
                              ),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => Navigator.of(context).pop(),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: ProgressPalette.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: ProgressPalette.slate100,
              ),
              Flexible(
                child: SafeArea(
                  top: false,
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                    itemCount: milestones.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 9),
                    itemBuilder: (itemCtx, index) {
                      final m = milestones[index];
                      final String code = m.cefrLevel.trim().toUpperCase();
                      final bool isLocked =
                          hasIncompleteActive && index > activeIdx;
                      final bool completed =
                          !isLocked &&
                          (m.status == 'COMPLETED' ||
                              (m.totalLessons > 0 &&
                                  m.completedLessonCount >= m.totalLessons));
                      final bool isActive =
                          !isLocked &&
                          ((normalizedActive.isNotEmpty &&
                                  code == normalizedActive) ||
                              m.status == 'IN_PROGRESS');
                      final bool isTarget =
                          normalizedTarget.isNotEmpty &&
                          code == normalizedTarget;
                      final int effectiveDone = isLocked
                          ? 0
                          : m.completedLessonCount;
                      final double ratio = (!isLocked && m.totalLessons > 0)
                          ? (effectiveDone / m.totalLessons).clamp(0.0, 1.0)
                          : 0.0;
                      final String levelName = _cefrNames[code] ?? 'CEFR';

                      final Color badgeBg = (completed || isActive)
                          ? ProgressPalette.emerald700
                          : isTarget
                          ? ProgressPalette.amberBg
                          : ProgressPalette.slate50;
                      final Color badgeFg = (completed || isActive)
                          ? ProgressPalette.white
                          : isTarget
                          ? ProgressPalette.amberInk
                          : ProgressPalette.inkSecondary;
                      final Color badgeBorder = (completed || isActive)
                          ? ProgressPalette.emerald700
                          : isTarget
                          ? ProgressPalette.amberBorder
                          : ProgressPalette.slate200;

                      return ProgressStaggerEntrance(
                        index: index,
                        duration: const Duration(milliseconds: 300),
                        slideDy: 0.05,
                        child: Material(
                          color: ProgressPalette.white,
                          borderRadius: AppRadius.cardSm,
                          child: InkWell(
                            key: ValueKey('curriculumDistRow_$code'),
                            borderRadius: AppRadius.cardSm,
                            onTap: () {
                              Navigator.of(context).pop();
                              onSelectMilestone?.call(m);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.cardSm,
                                border: Border.all(
                                  color: isActive
                                      ? ProgressPalette.emerald200
                                      : ProgressPalette.slate100,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: badgeBg,
                                          borderRadius: BorderRadius.circular(
                                            9,
                                          ),
                                          border: Border.all(
                                            color: badgeBorder,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          code,
                                          maxLines: 1,
                                          style:
                                              designHeading(
                                                13,
                                                color: badgeFg,
                                                height: 1.0,
                                              ).copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '$code · $levelName',
                                              maxLines: 1,
                                              softWrap: false,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  designHeading(
                                                    13.5,
                                                    color: ProgressPalette.ink,
                                                    height: 1.2,
                                                  ).copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            if (completed ||
                                                isActive ||
                                                isLocked ||
                                                isTarget) ...[
                                              const SizedBox(height: 4),
                                              Wrap(
                                                spacing: 5,
                                                runSpacing: 4,
                                                children: [
                                                  if (completed)
                                                    const ProgressTonePill(
                                                      label: 'Đã xong',
                                                      tone: ProgressPillTone
                                                          .emerald,
                                                    )
                                                  else if (isActive)
                                                    const ProgressTonePill(
                                                      label: 'Đang học',
                                                      tone: ProgressPillTone
                                                          .emerald,
                                                    )
                                                  else if (isLocked)
                                                    const ProgressTonePill(
                                                      label: 'Chưa mở khóa',
                                                      tone: ProgressPillTone
                                                          .neutral,
                                                    ),
                                                  if (isTarget && !completed)
                                                    const ProgressTonePill(
                                                      label: 'Mục tiêu',
                                                      tone:
                                                          ProgressPillTone.warn,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$effectiveDone/${m.totalLessons} bài',
                                        maxLines: 1,
                                        softWrap: false,
                                        style:
                                            designHeading(
                                              12.5,
                                              color: isLocked
                                                  ? ProgressPalette.inkTertiary
                                                  : (completed ||
                                                        isActive ||
                                                        effectiveDone > 0)
                                                  ? ProgressPalette.emerald700
                                                  : ProgressPalette
                                                        .inkSecondary,
                                              height: 1.2,
                                            ).copyWith(
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                      if (onSelectMilestone != null) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                          color: ProgressPalette.inkTertiary,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ProgressAnimatedBar(
                                    value: ratio,
                                    minHeight: 7,
                                    backgroundColor: ProgressPalette.slate100,
                                    color: (completed || isActive)
                                        ? ProgressPalette.emerald700
                                        : isTarget
                                        ? ProgressPalette.amberBright
                                        : ProgressPalette.petrol,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// RECENT ACTIVITIES CARD & MODAL HISTORY SHEET (TALKBACK READY)
// =============================================================================

