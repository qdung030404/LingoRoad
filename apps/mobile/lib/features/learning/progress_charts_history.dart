part of 'progress_charts_widgets.dart';

class ProgressRecentActivitiesCard extends StatelessWidget {
  const ProgressRecentActivitiesCard({
    super.key,
    required this.activities,
    required this.maxItems,
    required this.onOpenAll,
  });

  final List<ProgressActivityItem> activities;
  final int maxItems;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    final visible = activities.take(maxItems).toList(growable: false);
    return ProgressSurfaceCard(
      key: const Key('progressRecentActivitiesCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.recentActivities'),
            icon: Icons.fact_check_outlined,
            iconBackgroundColor: ProgressPalette.petrolIconBg,
            iconColor: ProgressPalette.petrolInk,
            trailing: ProgressPressScale(
              child: GestureDetector(
                key: const Key('progressRecentOpenAll'),
                onTap: onOpenAll,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: AppSpacing.symmetric(horizontal: 4, vertical: 8),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        context.tr('learning.progress.allArrow'),
                        maxLines: 1,
                        style: designText(
                          13,
                          weight: FontWeight.w700,
                          color: ProgressPalette.emerald700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          AppSpacing.gapH14,
          if (visible.isEmpty)
            Container(
              width: double.infinity,
              padding: AppSpacing.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: ProgressPalette.slate25,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.solid(ProgressPalette.slate100),
              ),
              child: Text(
                context.tr('learning.progress.noRecentActivities'),
                textAlign: TextAlign.center,
                style: designText(
                  13,
                  color: ProgressPalette.inkSecondary,
                  height: 1.3,
                ),
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) AppSpacing.gapH10,
              ProgressStaggerEntrance(
                index: i,
                duration: const Duration(milliseconds: 280),
                slideDy: 0.05,
                child: ProgressActivityRow(item: visible[i]),
              ),
            ],
        ],
      ),
    );
  }
}

bool _activityScoreMetGoal(String scoreText) {
  final String trimmed = scoreText.trim();
  if (trimmed.isEmpty) return false;
  if (trimmed.toLowerCase() == 'hoàn thành' ||
      trimmed.toLowerCase() ==
          AppLocalizations.current
              .tr('learning.progress.completed')
              .toLowerCase()) {
    return true;
  }
  if (trimmed.endsWith('%')) {
    final double? pct = double.tryParse(
      trimmed.substring(0, trimmed.length - 1).replaceAll(',', '.').trim(),
    );
    return pct != null && pct >= 80;
  }
  if (trimmed.contains('/')) {
    final parts = trimmed.split('/');
    if (parts.length == 2) {
      final double? numVal = double.tryParse(
        parts[0].replaceAll(',', '.').trim(),
      );
      final double? denVal = double.tryParse(
        parts[1].replaceAll(',', '.').trim(),
      );
      if (numVal != null && denVal != null && denVal > 0) {
        return (numVal / denVal) >= 0.8;
      }
    }
    return false;
  }
  final double? val = double.tryParse(trimmed.replaceAll(',', '.'));
  if (val != null) {
    return val <= 10 ? val >= 8.0 : val >= 80;
  }
  return false;
}

class ProgressActivityRow extends StatelessWidget {
  const ProgressActivityRow({
    super.key,
    required this.item,
    this.backgroundColor = ProgressPalette.slate5,
  });

  final ProgressActivityItem item;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final pal = progressSkillThemeFor(
      item.skillKey,
      metGoal: _activityScoreMetGoal(item.scoreText),
    );
    final String meta = item.cefrLevel != null && item.cefrLevel!.isNotEmpty
        ? '${pal.label} · ${item.cefrLevel} · ${item.dateShort}'
        : '${pal.label} · ${item.dateShort}';
    return Container(
      width: double.infinity,
      padding: AppSpacing.all12,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(ProgressPalette.slate100),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: pal.iconBg,
              borderRadius: AppRadius.controlSmRadius,
            ),
            alignment: Alignment.center,
            child: Icon(pal.icon, size: 17, color: pal.accent),
          ),
          AppSpacing.gapW9,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    14,
                    weight: FontWeight.w700,
                    color: ProgressPalette.ink,
                    height: 1.3,
                  ),
                ),
                AppSpacing.gapH2,
                Text(
                  meta,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12,
                    color: ProgressPalette.inkSecondary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          if (item.scoreText.isNotEmpty) ...[
            AppSpacing.gapW8,
            Container(
              padding: AppSpacing.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: pal.badgeBg,
                borderRadius: AppRadius.tagRadius,
                border: AppBorders.solid(pal.badgeBorder),
              ),
              child: Text(
                item.scoreText,
                maxLines: 1,
                softWrap: false,
                style: designHeading(13.5, color: pal.accent, height: 1.15)
                    .copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showProgressHistorySheet({
  required BuildContext context,
  required List<ProgressActivityItem> activities,
  VoidCallback? onOpenHistory,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.transparent,
    builder: (sheetCtx) => _ProgressHistorySheet(
      activities: activities,
      onOpenHistory: onOpenHistory,
    ),
  );
}

class _ProgressHistorySheet extends StatefulWidget {
  const _ProgressHistorySheet({required this.activities, this.onOpenHistory});

  final List<ProgressActivityItem> activities;
  final VoidCallback? onOpenHistory;

  @override
  State<_ProgressHistorySheet> createState() => _ProgressHistorySheetState();
}

class _ProgressHistorySheetState extends State<_ProgressHistorySheet> {
  static List<(String key, String label)> _buildFilters(BuildContext context) =>
      <(String key, String label)>[
        ('ALL', context.tr('learning.progress.filterAll')),
        ('READING', context.tr('learning.progress.skillShortReading')),
        ('LISTENING', context.tr('learning.progress.skillShortListening')),
        ('GRAMMAR', context.tr('learning.progress.skillShortGrammar')),
        ('VOCABULARY', context.tr('learning.progress.skillShortVocabulary')),
        ('SPEAKING', context.tr('learning.progress.skillShortSpeaking')),
        ('WRITING', context.tr('learning.progress.skillShortWriting')),
      ];

  String _selectedFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final List<(String key, String label)> filters = _buildFilters(context);
    final List<ProgressActivityItem> filtered = _selectedFilter == 'ALL'
        ? widget.activities
        : widget.activities
              .where((a) => a.skillKey.toUpperCase() == _selectedFilter)
              .toList(growable: false);
    final String activeFilterLabel = filters
        .firstWhere(
          (f) => f.$1 == _selectedFilter,
          orElse: () => ('ALL', context.tr('learning.progress.filterAll')),
        )
        .$2;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.tr('learning.progress.historyTitle'),
      child: FractionallySizedBox(
        heightFactor: 0.84,
        child: Container(
          decoration: const BoxDecoration(
            color: ProgressPalette.slate25,
            borderRadius: AppRadius.topXl,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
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
                            Icons.history_rounded,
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
                                context.tr('learning.progress.historyTitle'),
                                maxLines: 1,
                                style: designHeading(
                                  17,
                                  color: ProgressPalette.ink,
                                  height: 1.2,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              AppSpacing.gapH2,
                              Text(
                                context.tr(
                                  'learning.progress.recentActivitiesCount',
                                  args: <String, Object?>{
                                    'count': widget.activities.length,
                                  },
                                ),
                                maxLines: 1,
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
                          label: context.tr('learning.progress.closeHistory'),
                          child: Material(
                            color: ProgressPalette.slate50,
                            borderRadius: AppRadius.cardSm,
                            child: InkWell(
                              key: const Key('progressHistorySheetClose'),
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
                    AppSpacing.gapH10,
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < filters.length; i++) ...[
                            if (i > 0) AppSpacing.gapW6,
                            _buildFilterChip(filters[i].$1, filters[i].$2),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: ProgressPalette.slate100,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: filtered.isEmpty
                      ? Center(
                          key: ValueKey('historyEmpty_$_selectedFilter'),
                          child: Padding(
                            padding: AppSpacing.all20,
                            child: ProgressSurfaceCard(
                              child: Text(
                                context.tr(
                                  'learning.progress.emptyFilteredHistory',
                                  args: <String, Object?>{
                                    'skill': activeFilterLabel,
                                  },
                                ),
                                textAlign: TextAlign.center,
                                style: designText(
                                  13,
                                  color: ProgressPalette.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          key: ValueKey('historyList_$_selectedFilter'),
                          padding: AppSpacing.fromLTRB(14, 12, 14, 20),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => AppSpacing.gapH9,
                          itemBuilder: (_, index) => ProgressActivityRow(
                            item: filtered[index],
                            backgroundColor: ProgressPalette.white,
                          ),
                        ),
                ),
              ),
              if (widget.onOpenHistory != null)
                SafeArea(
                  top: false,
                  child: Container(
                    width: double.infinity,
                    padding: AppSpacing.fromLTRB(14, 10, 14, 12),
                    decoration: BoxDecoration(
                      color: ProgressPalette.white,
                      border: Border(
                        top: AppBorders.side(ProgressPalette.slate100),
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: ProgressActionPillButton(
                        key: const Key('learningHistory'),
                        label: context.tr('learning.progress.viewFullHistory'),
                        secondary: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenHistory!();
                        },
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

  Widget _buildFilterChip(String key, String label) {
    final bool selected = _selectedFilter == key;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration chipDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: AppColors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          key: ValueKey('historyFilter_$key'),
          customBorder: const StadiumBorder(),
          onTap: () => setState(() => _selectedFilter = key),
          child: AnimatedContainer(
            duration: chipDur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 36),
            padding: AppSpacing.symmetric(horizontal: 12, vertical: 6),
            decoration: ShapeDecoration(
              color: selected
                  ? ProgressPalette.emerald700
                  : ProgressPalette.white,
              shape: StadiumBorder(
                side: AppBorders.side(selected
                      ? ProgressPalette.emerald700
                      : ProgressPalette.slate200),
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: AnimatedDefaultTextStyle(
                duration: chipDur,
                curve: Curves.easeOutCubic,
                style: designText(
                  12,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? ProgressPalette.white
                      : ProgressPalette.inkSecondary,
                  height: 1.2,
                ),
                child: Text(label, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
