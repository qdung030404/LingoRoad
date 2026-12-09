part of 'progress_charts_widgets.dart';

class ProgressRhythmCard extends StatefulWidget {
  const ProgressRhythmCard({
    super.key,
    required this.days7,
    required this.weeks4,
    required this.avgMinutesPerDay,
    this.hasAnyStudyActivity = false,
    this.streakDays = 0,
    this.trackedDays7 = 7,
    this.trackedDays28 = 28,
    this.todayMinutes = 0,
    this.todayGoalMinutes = 15,
    this.defaultGoalMinutes,
    this.nextLessonTitle,
    this.onContinueToday,
  });

  final List<ProgressDayEntry> days7;
  final List<ProgressCycleEntry> weeks4;
  final int avgMinutesPerDay;
  final bool hasAnyStudyActivity;
  final int streakDays;
  final int trackedDays7;
  final int trackedDays28;
  final int todayMinutes;
  final int todayGoalMinutes;
  final int? defaultGoalMinutes;
  final String? nextLessonTitle;
  final VoidCallback? onContinueToday;

  @override
  State<ProgressRhythmCard> createState() => _ProgressRhythmCardState();
}

class _ProgressRhythmCardState extends State<ProgressRhythmCard>
    with TickerProviderStateMixin {
  bool _is7d = true;
  bool _showGoalInfo = false;
  late int _selectedIdx = math.max(0, widget.days7.length - 1);
  late int _prevSelectedIdx = _selectedIdx;
  bool _started = false;

  late final AnimationController _chartCtrl;
  late final AnimationController _selectCtrl;
  late final Listenable _painterRepaint;

  @override
  void initState() {
    super.initState();
    _chartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _selectCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _painterRepaint = Listenable.merge([_chartCtrl, _selectCtrl]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _chartCtrl.value = 1.0;
      } else {
        _chartCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _chartCtrl.value = 1.0;
      _selectCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressRhythmCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = _is7d ? widget.days7.length : widget.weeks4.length;
    if (count == 0) {
      _selectedIdx = 0;
      _prevSelectedIdx = 0;
    } else if (_selectedIdx >= count) {
      _selectedIdx = count - 1;
      _prevSelectedIdx = _selectedIdx;
    }
  }

  @override
  void dispose() {
    _chartCtrl.dispose();
    _selectCtrl.dispose();
    super.dispose();
  }

  void _switchMode(bool to7d) {
    if (_is7d == to7d) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _is7d = to7d;
      final count = to7d ? widget.days7.length : widget.weeks4.length;
      _selectedIdx = math.max(0, count - 1);
      _prevSelectedIdx = _selectedIdx;
    });
    if (reduceMotion) {
      _chartCtrl.value = 1.0;
      _selectCtrl.value = 1.0;
    } else {
      _selectCtrl.value = 1.0;
      _chartCtrl.forward(from: 0.0);
    }
  }

  void _selectBar(int nextIdx) {
    if (nextIdx == _selectedIdx) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _prevSelectedIdx = _selectedIdx;
      _selectedIdx = nextIdx;
    });
    if (reduceMotion) {
      _selectCtrl.value = 1.0;
    } else {
      _selectCtrl.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final int count = _is7d ? widget.days7.length : widget.weeks4.length;
    final int idx = count == 0 ? 0 : _selectedIdx.clamp(0, count - 1);

    final int goal = _is7d
        ? (count > 0 ? widget.days7[idx].goalMinutes : 15)
        : (count > 0 ? widget.weeks4[idx].goalMinutes : 105);
    final String goalLabel = _is7d
        ? context.tr(
            'learning.progress.rhythmGoalPerDay',
            args: <String, Object?>{'goal': goal},
          )
        : context.tr(
            'learning.progress.rhythmGoalPer7Days',
            args: <String, Object?>{'goal': goal},
          );

    final List<_RhythmBarDatum> bars = _is7d
        ? [
            for (final d in widget.days7)
              _RhythmBarDatum(
                label: d.weekdayLabel,
                minutes: d.minutes,
                goalMinutes: d.goalMinutes,
                measured: d.measured,
                isToday: d.isToday,
                hasActivity: d.hasActivity || d.lessons > 0,
                lessons: d.lessons,
              ),
          ]
        : [
            for (var i = 0; i < widget.weeks4.length; i++)
              _RhythmBarDatum(
                label: widget.weeks4[i].label,
                minutes: widget.weeks4[i].minutes,
                goalMinutes: widget.weeks4[i].goalMinutes,
                measured: true,
                isToday: i == widget.weeks4.length - 1,
                hasActivity:
                    widget.weeks4[i].activeDays > 0 ||
                    widget.weeks4[i].lessons > 0,
                lessons: widget.weeks4[i].lessons,
              ),
          ];

    String detailTitle = context.tr('learning.progress.noData');
    String detailSub = context.tr('learning.progress.heatmapZeroNoDuration');
    String metricStr = '—';
    Color metricColor = ProgressPalette.inkSecondary;

    if (count > 0) {
      if (_is7d) {
        final sel = widget.days7[idx];
        final bool hasAct = sel.lessons > 0 || sel.hasActivity;
        detailTitle =
            '${sel.weekdayLabel}, ${sel.dateShort}${sel.isToday ? ' · ${context.tr('learning.progress.today')}' : ''}';
        if (!sel.measured) {
          if (hasAct) {
            detailSub = context.tr(
              'learning.progress.heatmapActivitiesNoDuration',
              args: <String, Object?>{'count': math.max(1, sel.lessons)},
            );
            metricStr = context.tr('learning.progress.unmeasuredMinutes');
            metricColor = ProgressPalette.emerald700;
          } else {
            detailSub = context.tr('learning.progress.heatmapZeroNoDuration');
            metricStr = '—';
            metricColor = ProgressPalette.inkSecondary;
          }
        } else if (sel.goalMet || sel.minutes >= sel.goalMinutes) {
          detailSub = context.tr(
            'learning.progress.heatmapLessonsGoalMet',
            args: <String, Object?>{'count': sel.lessons},
          );
          metricStr = context.tr(
            'learning.progress.minutesValue',
            args: <String, Object?>{'minutes': sel.minutes},
          );
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes == 0 && hasAct) {
          detailSub = context.tr(
            'learning.progress.heatmapActivitiesUnderMin',
            args: <String, Object?>{'count': math.max(1, sel.lessons)},
          );
          metricStr = context.tr('learning.progress.lessThanOneMinute');
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes > 0) {
          final missing = math.max(1, sel.goalMinutes - sel.minutes);
          final defaultGoal = widget.defaultGoalMinutes;
          final overrideSuffix =
              sel.isToday &&
                  defaultGoal != null &&
                  defaultGoal > 0 &&
                  defaultGoal != sel.goalMinutes
              ? ' · ${context.tr('learning.progress.rhythmDefaultGoal', args: <String, Object?>{'goal': defaultGoal})}'
              : '';
          detailSub =
              '${context.tr('learning.progress.rhythmMissingMinutes', args: <String, Object?>{'lessons': sel.lessons, 'missing': missing})}$overrideSuffix';
          metricStr = context.tr(
            'learning.progress.minutesValue',
            args: <String, Object?>{'minutes': sel.minutes},
          );
          metricColor = ProgressPalette.warningInk;
        } else {
          detailSub = context.tr(
            'learning.progress.heatmapLessonsNoStudy',
            args: <String, Object?>{'count': sel.lessons},
          );
          metricStr = context.tr(
            'learning.progress.minutesValue',
            args: <String, Object?>{'minutes': 0},
          );
          metricColor = ProgressPalette.inkSecondary;
        }
      } else {
        final sel = widget.weeks4[idx];
        detailTitle = sel.label == context.tr('learning.progress.last7Days') ||
                sel.label == '7 ngày qua'
            ? context.tr('learning.progress.last7Days')
            : context.tr(
                'learning.progress.rhythmCycleLabel',
                args: <String, Object?>{'label': sel.label},
              );
        detailSub = context.tr(
          'learning.progress.rhythmCycleSub',
          args: <String, Object?>{
            'days': sel.activeDays,
            'lessons': sel.lessons,
          },
        );
        metricStr = context.tr(
          'learning.progress.minutesValue',
          args: <String, Object?>{'minutes': sel.minutes},
        );
        if (sel.minutes >= sel.goalMinutes) {
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes > 0) {
          metricColor = ProgressPalette.warningInk;
        } else {
          metricColor = ProgressPalette.inkSecondary;
        }
      }
    }

    final bool hasRecordedTime =
        widget.hasAnyStudyActivity ||
        widget.days7.any(
          (d) => d.minutes > 0 || d.hasActivity || d.lessons > 0,
        ) ||
        widget.weeks4.any((w) => w.minutes > 0 || w.activeDays > 0);
    final String avgHeaderLabel = widget.avgMinutesPerDay >= 1
        ? context.tr(
            'learning.progress.rhythmAvgPerDay',
            args: <String, Object?>{'minutes': widget.avgMinutesPerDay},
          )
        : hasRecordedTime
        ? context.tr('learning.progress.rhythmAvgUnderOne')
        : context.tr('learning.progress.rhythmAvgZero');

    final bool has7dSeconds =
        _is7d && widget.days7.any((d) => d.activeSeconds != null);
    final int sumRounded7d = widget.days7.fold<int>(0, (s, d) => s + d.minutes);
    final int totalRangeMinutes = _is7d
        ? (has7dSeconds
              ? widget.days7.fold<int>(
                      0,
                      (s, d) => s + (d.activeSeconds ?? d.minutes * 60),
                    ) ~/
                    60
              : sumRounded7d)
        : widget.weeks4.fold<int>(0, (s, w) => s + w.minutes);
    final int totalRangeGoal = _is7d
        ? (widget.days7.length >= 7
              ? widget.days7.fold<int>(0, (s, d) => s + d.goalMinutes)
              : goal * 7)
        : (widget.weeks4.length >= 4
              ? widget.weeks4.fold<int>(0, (s, w) => s + w.goalMinutes)
              : goal * 4);
    final int activeDaysInRange = _is7d
        ? widget.days7
              .where((d) => d.minutes > 0 || d.hasActivity || d.lessons > 0)
              .length
        : widget.weeks4.fold<int>(0, (s, w) => s + w.activeDays);
    final int totalDaysInRange = _is7d ? math.max(7, widget.days7.length) : 28;
    final int trackedInRange = _is7d
        ? widget.trackedDays7
        : widget.trackedDays28;
    final int effectiveTrackedInRange = trackedInRange > 0
        ? math.max(trackedInRange, activeDaysInRange)
        : 0;
    final bool useTrackedDenominator =
        effectiveTrackedInRange > 0 &&
        effectiveTrackedInRange < totalDaysInRange;
    final String activeDaysValue = useTrackedDenominator
        ? context.tr(
            'learning.progress.daysValue',
            args: <String, Object?>{'days': activeDaysInRange},
          )
        : context.tr(
            'learning.progress.daysFraction',
            args: <String, Object?>{
              'active': activeDaysInRange,
              'total': totalDaysInRange,
            },
          );
    final String activeDaysSublabel = useTrackedDenominator
        ? context.tr(
            'learning.progress.rhythmTrackedDaysSub',
            args: <String, Object?>{'days': effectiveTrackedInRange},
          )
        : context.tr('learning.progress.rhythmHasActivitySub');

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final int? profileDefaultGoal = widget.defaultGoalMinutes;
    final bool hasCustomGoalNote =
        _is7d &&
        profileDefaultGoal != null &&
        profileDefaultGoal > 0 &&
        profileDefaultGoal != goal;
    final String goalInfoText = _is7d
        ? '${context.tr('learning.progress.rhythmGoalInfo7d', args: <String, Object?>{'totalGoal': totalRangeGoal, 'goal': goal})}${hasCustomGoalNote ? ' ${context.tr('learning.progress.rhythmGoalInfoCustom', args: <String, Object?>{'defaultGoal': profileDefaultGoal})}' : ''}${has7dSeconds && totalRangeMinutes != sumRounded7d ? ' ${context.tr('learning.progress.rhythmGoalInfoSecondsNote')}' : ''}'
        : context.tr(
            'learning.progress.rhythmGoalInfo28d',
            args: <String, Object?>{
              'totalGoal': totalRangeGoal,
              'goal': goal,
            },
          );

    return ProgressSurfaceCard(
      key: const Key('progressRhythmCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.rhythmTitle'),
            icon: Icons.schedule_rounded,
            trailing: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: narrow ? 136 : 190),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: ProgressTonePill(
                  label: avgHeaderLabel,
                  tone: (widget.avgMinutesPerDay >= 1 || hasRecordedTime)
                      ? ProgressPillTone.emerald
                      : ProgressPillTone.neutral,
                ),
              ),
            ),
          ),
          AppSpacing.gapH16,
          _MiniSlidingTabs(
            leftKey: const Key('progressRhythm7d'),
            rightKey: const Key('progressRhythm4w'),
            leftLabel: context.tr('learning.progress.last7Days'),
            rightLabel: context.tr('learning.progress.last28Days'),
            selectedIndex: _is7d ? 0 : 1,
            reduceMotion: reduceMotion,
            onSelected: (i) => _switchMode(i == 0),
          ),
          AppSpacing.gapH16,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: _is7d
                        ? context.tr('learning.progress.rhythmTotal7d')
                        : context.tr('learning.progress.rhythmTotal28d'),
                    value: context.tr(
                      'learning.progress.minutesValue',
                      args: <String, Object?>{'minutes': totalRangeMinutes},
                    ),
                    sublabel: context.tr(
                      'learning.progress.rhythmGoalSub',
                      args: <String, Object?>{'minutes': totalRangeGoal},
                    ),
                    narrow: narrow,
                    numberAccentColor: totalRangeMinutes > 0
                        ? ProgressPalette.emerald700
                        : null,
                  ),
                ),
                AppSpacing.gapW(narrow ? 8 : 10),
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: context.tr('learning.progress.rhythmStudyDays'),
                    value: activeDaysValue,
                    sublabel: activeDaysSublabel,
                    narrow: narrow,
                    numberAccentColor: activeDaysInRange > 0
                        ? ProgressPalette.petrolInk
                        : null,
                  ),
                ),
                AppSpacing.gapW(narrow ? 8 : 10),
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: context.tr('learning.progress.rhythmStreak'),
                    value: context.tr(
                      'learning.progress.daysValue',
                      args: <String, Object?>{'days': widget.streakDays},
                    ),
                    sublabel: context.tr('learning.progress.rhythmConsecutive'),
                    narrow: narrow,
                    numberAccentColor: widget.streakDays > 0
                        ? ProgressPalette.amberAccent
                        : null,
                    showFlameIcon: true,
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.gapH16,
          Builder(
            builder: (context) {
              final Widget goalBadge = Semantics(
                button: true,
                toggled: _showGoalInfo,
                label: context.tr(
                  'learning.progress.rhythmGoalInfoSemantic',
                  args: <String, Object?>{'goalLabel': goalLabel},
                ),
                child: Material(
                  color: ProgressPalette.amberBg,
                  shape: StadiumBorder(
                    side: AppBorders.side(ProgressPalette.amberBorder),
                  ),
                  child: InkWell(
                    key: const Key('progressGoalInfoBtn'),
                    customBorder: const StadiumBorder(),
                    onTap: () => setState(() => _showGoalInfo = !_showGoalInfo),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 28),
                      child: Padding(
                        padding: AppSpacing.symmetric(horizontal: 9, vertical: 4.5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 11,
                              height: 2,
                              child: CustomPaint(
                                painter: _MiniDashLinePainter(
                                  color: ProgressPalette.amberAccent,
                                ),
                              ),
                            ),
                            AppSpacing.gapW5,
                            Text(
                              goalLabel,
                              maxLines: 1,
                              softWrap: false,
                              style: designText(
                                11.5,
                                weight: FontWeight.w700,
                                color: ProgressPalette.amberInk,
                                height: 1.15,
                              ),
                            ),
                            AppSpacing.gapW4,
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 13.5,
                              color: ProgressPalette.amberInk,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              final Widget legendRow = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendSwatch(
                    color: ProgressPalette.emerald700,
                    label: context.tr('learning.progress.goalMet'),
                  ),
                  AppSpacing.gapW8,
                  _LegendSwatch(
                    color: ProgressPalette.emerald100,
                    borderColor: ProgressPalette.emerald200,
                    label: context.tr('learning.progress.studied'),
                  ),
                ],
              );
              if (narrow) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [goalBadge, legendRow],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: goalBadge,
                    ),
                  ),
                  AppSpacing.gapW8,
                  legendRow,
                ],
              );
            },
          ),
          ProgressAnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _showGoalInfo
                ? Padding(
                    padding: AppSpacing.top10,
                    child: Container(
                      key: const Key('progressGoalInfoBox'),
                      width: double.infinity,
                      padding: AppSpacing.fromLTRB(12, 10, 6, 10),
                      decoration: BoxDecoration(
                        color: ProgressPalette.petrolBg,
                        borderRadius: AppRadius.cardSm,
                        border: AppBorders.solid(ProgressPalette.petrolBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              goalInfoText,
                              style: designText(
                                12.5,
                                weight: FontWeight.w500,
                                color: ProgressPalette.petrolInk,
                                height: 1.4,
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: context.tr('learning.progress.rhythmCloseGoalInfo'),
                            child: Material(
                              color: AppColors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                key: const Key('progressGoalInfoClose'),
                                customBorder: const CircleBorder(),
                                onTap: () =>
                                    setState(() => _showGoalInfo = false),
                                child: const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: ProgressPalette.petrolInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          AppSpacing.gapH14,
          SizedBox(
            height: 156,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _RhythmBarPainter(
                        bars: bars,
                        selectedIndex: idx,
                        prevSelectedIndex: _prevSelectedIdx,
                        goalMinutes: goal,
                        is7d: _is7d,
                        chartAnimation: _chartCtrl,
                        selectAnimation: _selectCtrl,
                        repaint: _painterRepaint,
                      ),
                    ),
                  ),
                ),
                if (bars.isNotEmpty)
                  Positioned.fill(
                    child: Padding(
                      padding: AppSpacing.only(left: 34, right: 6),
                      child: Row(
                        children: [
                          for (var i = 0; i < bars.length; i++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: i == idx,
                                label:
                                    '${bars[i].label}: ${!bars[i].measured && !bars[i].hasActivity ? context.tr('learning.progress.noData') : context.tr('learning.progress.minutesValue', args: <String, Object?>{'minutes': bars[i].minutes})}',
                                child: GestureDetector(
                                  key: ValueKey('rhythmBar_$i'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _selectBar(i),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          AppSpacing.gapH14,
          ProgressReadoutStrip(
            title: detailTitle,
            subtitle: detailSub,
            metric: metricStr,
            metricColor: metricColor,
          ),
        ],
      ),
    );
  }
}

