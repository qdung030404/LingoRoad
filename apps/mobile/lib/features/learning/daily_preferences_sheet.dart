part of 'daily_pages.dart';

Future<void> showDailyPreferencesSheet(
  BuildContext context,
  LearningController learning,
) {
  LearningCue.navigate.play();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.transparent,
    builder: (_) => DailyPreferencesSheet(learning: learning),
  );
}

class DailyPreferencesSheet extends StatefulWidget {
  const DailyPreferencesSheet({super.key, required this.learning});
  final LearningController learning;

  @override
  State<DailyPreferencesSheet> createState() => _DailyPreferencesSheetState();
}

class _DailyPreferencesSheetState extends State<DailyPreferencesSheet> {
  static const _skillOrder = [
    'GRAMMAR',
    'VOCABULARY',
    'READING',
    'LISTENING',
    'SPEAKING',
    'WRITING',
  ];

  static List<String> _dedupeKinds(Iterable<String> raw) {
    final seen = <String>{};
    return [
      for (final k in raw)
        if (seen.add(k)) k,
    ];
  }

  DailyLearningController get daily => widget.learning.daily!;
  late List<String> kinds;
  late int defaultMinutes;
  late int savedMinutes;
  late int minutes;
  late int preferencesVersion;
  String? date;
  int? planVersion;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  void _loadDraft() {
    final preferences = daily.preferences!;
    final today = daily.today;
    final plan = daily.plan;
    date = (today['date'] ?? plan?['date']) as String?;
    final currentPlan = plan?['date'] == date ? plan : null;
    planVersion = (currentPlan?['version'] as num?)?.toInt();
    preferencesVersion = (preferences['version'] as num).toInt();
    kinds = _dedupeKinds(
      (preferences['preferredKinds'] as List).cast<String>(),
    );
    defaultMinutes = (preferences['dailyGoalMinutes'] as num).toInt();
    savedMinutes =
        (currentPlan?['dailyGoalMinutes'] as num?)?.toInt() ??
        (today['dailyGoalMinutes'] as num?)?.toInt() ??
        defaultMinutes;
    minutes = savedMinutes;
  }

  IconData _kindIcon(String kind) => switch (kind) {
    'GRAMMAR' => Icons.spellcheck_rounded,
    'VOCABULARY' => Icons.style_outlined,
    'READING' => Icons.menu_book_rounded,
    'LISTENING' => Icons.headphones_rounded,
    'SPEAKING' => Icons.mic_rounded,
    'WRITING' => Icons.edit_note_rounded,
    _ => Icons.school_outlined,
  };

  Future<void> save() async {
    if (busy || kinds.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final planDate = date;
      await daily.save(
        defaultMinutes,
        List<String>.from(kinds),
        expectedVersion: preferencesVersion,
        todayDuration: planDate != null && minutes != savedMinutes
            ? (
                date: planDate,
                expectedPlanVersion: planVersion,
                minutes: minutes,
              )
            : null,
      );
      if (!daily.active) return;
      await widget.learning.refresh();
      if (mounted && daily.error == null) {
        LearningCue.save.play();
        Navigator.pop(context);
      } else if (mounted) {
        setState(() => error = daily.error);
      }
    } catch (e) {
      if (e is ApiFailure && e.status == 409) {
        await daily.refresh();
        if (mounted && daily.preferences != null) {
          _loadDraft();
        }
      }
      if (mounted) {
        setState(
          () => error = e is ApiFailure && e.status == 409
              ? context.tr('learning.daily.planChangedConflict')
              : e is ApiFailure
              ? e.message
              : context.tr('learning.daily.savePlanFailed'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _toggleKind(String kind) {
    if (busy) return;
    LearningCue.select.play();
    setState(() {
      error = null;
      if (kinds.contains(kind)) {
        kinds.remove(kind);
      } else {
        kinds.add(kind);
      }
    });
  }

  void _resetKinds() {
    if (busy) return;
    setState(() {
      error = null;
      kinds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: AppSpacing.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: DecoratedBox(
          key: const Key('dailyPreferencesSheet'),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadius.topSheetLg,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSpacing.gapH12,
                Center(
                  child: Container(
                    width: 42,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: AppColors.slate150,
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
                Padding(
                  padding: AppSpacing.fromLTRB(20, 16, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('learning.daily.sheetTitle'),
                              style: designHeading(22),
                            ),
                            AppSpacing.gapH4,
                            Text(
                              context.tr('learning.daily.sheetSubtitle'),
                              style: designText(
                                14,
                                color: AppColors.slate500,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapW10,
                      Material(
                        color: AppColors.slate40,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: busy ? null : () => Navigator.pop(context),
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: AppColors.slate600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.slate55),
                Flexible(
                  child: SingleChildScrollView(
                    padding: AppSpacing.fromLTRB(20, 18, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (date != null) ...[
                          _buildDurationSelector(),
                          AppSpacing.gapH20,
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                context.tr('learning.daily.prioritySkillsTitle'),
                                style: designHeading(17),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  context.tr(
                                    'learning.daily.selectedSkillsCount',
                                    args: <String, Object?>{
                                      'selected': kinds.length,
                                      'total': _skillOrder.length,
                                    },
                                  ),
                                  style:
                                      designText(
                                        14,
                                        weight: FontWeight.w600,
                                        color: AppColors.slate500,
                                      ).copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                if (kinds.isNotEmpty) ...[
                                  AppSpacing.gapW10,
                                  InkWell(
                                    key: const Key('dailyResetKindOrder'),
                                    onTap: busy ? null : _resetKinds,
                                    borderRadius: AppRadius.tagRadius,
                                    child: Padding(
                                      padding: AppSpacing.symmetric(horizontal: 6, vertical: 2),
                                      child: Text(
                                        context.tr('learning.daily.reset'),
                                        style: designText(
                                          14,
                                          weight: FontWeight.w700,
                                          color: AppColors.primary700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        AppSpacing.gapH12,
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 250) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final (i, kind)
                                      in _skillOrder.indexed) ...[
                                    if (i > 0) AppSpacing.gapH10,
                                    _buildKindTile(kind),
                                  ],
                                ],
                              );
                            }
                            final rows = <Widget>[];
                            for (var i = 0; i < _skillOrder.length; i += 2) {
                              final left = _skillOrder[i];
                              final right = i + 1 < _skillOrder.length
                                  ? _skillOrder[i + 1]
                                  : null;
                              if (rows.isNotEmpty) {
                                rows.add(AppSpacing.gapH10);
                              }
                              rows.add(
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: _buildKindTile(left)),
                                      AppSpacing.gapW10,
                                      Expanded(
                                        child: right != null
                                            ? _buildKindTile(right)
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                            return Column(children: rows);
                          },
                        ),
                        if (error != null) ...[
                          AppSpacing.gapH14,
                          LearningError(error!, retry: save),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: AppSpacing.fromLTRB(20, 4, 20, 18),
                  child: CustomAppButton(
                    key: const Key('dailySavePreferences'),
                    text: kinds.isEmpty
                        ? context.tr('learning.daily.selectAtLeastOneSkill')
                        : context.tr('learning.daily.savePath'),
                    isLoading: busy,
                    onPressed: busy || kinds.isEmpty ? null : save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDurationSelector() {
    final stops = {
      ...dailyGoalMinuteOptions,
      defaultMinutes,
      savedMinutes,
    }.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('learning.daily.todayDurationTitle'),
                style: designHeading(17),
              ),
            ),
            AppSpacing.gapW8,
            PracticeCountBadge(
              formatDailyDurationLabel(minutes),
              key: const Key('dailyDurationValue'),
            ),
          ],
        ),
        AppSpacing.gapH4,
        Text(
          context.tr('learning.daily.todayOnlyHint'),
          style: designText(13, color: AppColors.grey700),
        ),
        AppSpacing.gapH10,
        NotchedStepSlider<int>(
          sliderKey: const Key('todayDurationSlider'),
          stops: stops,
          value: minutes,
          enabled: !busy,
          itemKeyBuilder: (value) => ValueKey('today-duration-$value'),
          labelBuilder: shortDurationStopLabel,
          semanticLabelBuilder: formatDailyDurationLabel,
          onChanged: (value) => setState(() {
            minutes = value;
            error = null;
          }),
        ),
      ],
    );
  }

  Widget _buildKindTile(String kind) {
    final rankIndex = kinds.indexOf(kind);
    final selected = rankIndex >= 0;
    final isPrimary = rankIndex == 0;
    return Material(
      key: ValueKey('daily-kind-$kind'),
      color: isPrimary
          ? AppColors.mint55
          : selected
          ? AppColors.mint15
          : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdRadius,
        side: AppBorders.side(isPrimary
              ? AppColors.emeraldActive
              : selected
              ? AppColors.emeraldMint400
              : AppColors.slate115, width: isPrimary ? 1.6 : (selected ? 1.3 : 1.0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : () => _toggleKind(kind),
        child: Padding(
          padding: AppSpacing.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(
                _kindIcon(kind),
                size: 21,
                color: selected
                    ? AppColors.primary700
                    : AppColors.slate500,
              ),
              AppSpacing.gapW10,
              Expanded(
                child: Text(
                  learningKindLabel(kind),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    15.5,
                    weight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? AppColors.primary700
                        : AppColors.grey900,
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isPrimary
                      ? AppColors.emeraldActive
                      : selected
                      ? AppColors.mint125
                      : AppColors.white,
                  shape: BoxShape.circle,
                  border: isPrimary
                      ? null
                      : AppBorders.solid(selected
                              ? AppColors.emeraldActive
                              : AppColors.slate175, width: 1.5),
                ),
                alignment: Alignment.center,
                child: selected
                    ? Text(
                        '${rankIndex + 1}',
                        style:
                            designText(
                              13.5,
                              weight: FontWeight.w800,
                              color: isPrimary
                                  ? AppColors.white
                                  : AppColors.primary700,
                              height: 1.1,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
