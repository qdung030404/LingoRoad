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
          title: context.tr('learning.progress.curriculumTitle'),
          icon: Icons.menu_book_rounded,
          trailing: ProgressTonePill(
            label: context.tr(
              'learning.progress.lessonsFraction',
              args: <String, Object?>{
                'done': totalDone,
                'total': totalLessons,
              },
            ),
          ),
        ),
        if (hasBreakdown) ...[
          AppSpacing.gapH14,
          Row(
            children: [
              Expanded(
                child: _tile(
                  'GRAMMAR',
                  context.tr('learning.progress.skillFullGrammar'),
                  grammarCount!,
                ),
              ),
              AppSpacing.gapW9,
              Expanded(
                child: _tile(
                  'LISTENING',
                  context.tr('learning.progress.skillFullListening'),
                  listeningCount!,
                ),
              ),
              AppSpacing.gapW9,
              Expanded(
                child: _tile(
                  'READING',
                  context.tr('learning.progress.skillFullReading'),
                  readingCount!,
                ),
              ),
            ],
          ),
        ],
        if (canOpenSheet) ...[
          AppSpacing.gapH14,
          SizedBox(
            width: double.infinity,
            child: ProgressActionPillButton(
              key: const Key('progressOpenCurriculumDistBtn'),
              label: context.tr('learning.progress.viewCurriculumDist'),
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
        padding: AppSpacing.zero,
        child: Semantics(
          button: true,
          label: context.tr('learning.progress.curriculumSemantic'),
          child: Material(
            color: AppColors.transparent,
            borderRadius: AppRadius.cardRadius,
            child: InkWell(
              borderRadius: AppRadius.cardRadius,
              onTap: openSheet,
              child: Padding(
                padding: AppSpacing.all(narrow ? 14 : 18),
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
      padding: AppSpacing.symmetric(horizontal: 11, vertical: 12),
      decoration: BoxDecoration(
        color: completedAll ? pal.cardTint : ProgressPalette.white,
        borderRadius: AppRadius.mdRadius,
        border: AppBorders.solid(pal.badgeBorder.withValues(alpha: completedAll ? 1.0 : 0.85), width: 1.2),
        boxShadow: AppShadows.chartCard,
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
          AppSpacing.gapH5,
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
    backgroundColor: AppColors.transparent,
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

  static Map<String, String> get _cefrNames => {
    'A1': AppLocalizations.current.tr('learning.progress.cefrShortA1'),
    'A2': AppLocalizations.current.tr('learning.progress.cefrShortA2'),
    'B1': AppLocalizations.current.tr('learning.progress.cefrShortB1'),
    'B2': AppLocalizations.current.tr('learning.progress.cefrShortB2'),
    'C1': AppLocalizations.current.tr('learning.progress.cefrShortC1'),
    'C2': AppLocalizations.current.tr('learning.progress.cefrShortC2'),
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
      label: context.tr('learning.progress.curriculumDistTitle'),
      child: ConstrainedBox(
        key: const Key('progressCurriculumDistributionSheet'),
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: ProgressPalette.slate25,
            borderRadius: AppRadius.topXl,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: ProgressPalette.white,
                padding: AppSpacing.fromLTRB(14, 10, 14, 12),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.slate170,
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                    AppSpacing.gapH10,
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: AppRadius.cardSm,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.stacked_bar_chart_rounded,
                            size: 22,
                            color: AppColors.primary700,
                          ),
                        ),
                        AppSpacing.gapW10,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('learning.progress.curriculumDistTitle'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: designHeading(
                                  17,
                                  color: ProgressPalette.ink,
                                  height: 1.2,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              AppSpacing.gapH2,
                              Text(
                                context.tr(
                                  'learning.progress.curriculumDistSubtitle',
                                  args: <String, Object?>{
                                    'done': resolvedDone,
                                    'total': resolvedTotal,
                                    'count': milestones.length,
                                  },
                                ),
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
                        AppSpacing.gapW10,
                        Semantics(
                          button: true,
                          label: context.tr('learning.progress.closeCurriculumDist'),
                          child: Material(
                            color: ProgressPalette.slate50,
                            borderRadius: AppRadius.cardSm,
                            child: InkWell(
                              key: const Key(
                                'progressCurriculumDistributionClose',
                              ),
                              borderRadius: AppRadius.cardSm,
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
                    padding: AppSpacing.fromLTRB(14, 12, 14, 20),
                    itemCount: milestones.length,
                    separatorBuilder: (_, _) => AppSpacing.gapH9,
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
                              padding: AppSpacing.tileTallPadding,
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.cardSm,
                                border: AppBorders.solid(isActive
                                      ? ProgressPalette.emerald200
                                      : ProgressPalette.slate100),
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
                                          borderRadius: AppRadius.controlSmRadius,
                                          border: AppBorders.solid(badgeBorder),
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
                                      AppSpacing.gapW10,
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
                                              AppSpacing.gapH4,
                                              Wrap(
                                                spacing: 5,
                                                runSpacing: 4,
                                                children: [
                                                  if (completed)
                                                    ProgressTonePill(
                                                      label: context.tr('learning.progress.statusDone'),
                                                      tone: ProgressPillTone
                                                          .emerald,
                                                    )
                                                  else if (isActive)
                                                    ProgressTonePill(
                                                      label: context.tr('learning.progress.statusInProgress'),
                                                      tone: ProgressPillTone
                                                          .emerald,
                                                    )
                                                  else if (isLocked)
                                                    ProgressTonePill(
                                                      label: context.tr('learning.progress.statusLocked'),
                                                      tone: ProgressPillTone
                                                          .neutral,
                                                    ),
                                                  if (isTarget && !completed)
                                                    ProgressTonePill(
                                                      label: context.tr('learning.progress.statusTarget'),
                                                      tone:
                                                          ProgressPillTone.warn,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      AppSpacing.gapW8,
                                      Text(
                                        context.tr(
                                          'learning.progress.lessonsFraction',
                                          args: <String, Object?>{
                                            'done': effectiveDone,
                                            'total': m.totalLessons,
                                          },
                                        ),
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
                                        AppSpacing.gapW4,
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                          color: ProgressPalette.inkTertiary,
                                        ),
                                      ],
                                    ],
                                  ),
                                  AppSpacing.gapH8,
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

