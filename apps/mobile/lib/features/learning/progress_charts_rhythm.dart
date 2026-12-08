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
    final String goalLabel = 'Mục tiêu ${goal}p${_is7d ? '/ngày' : '/7 ngày'}';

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

    String detailTitle = 'Chưa có dữ liệu';
    String detailSub = '0 bài · Chưa có dữ liệu thời lượng';
    String metricStr = '—';
    Color metricColor = ProgressPalette.inkSecondary;

    if (count > 0) {
      if (_is7d) {
        final sel = widget.days7[idx];
        final bool hasAct = sel.lessons > 0 || sel.hasActivity;
        detailTitle =
            '${sel.weekdayLabel}, ${sel.dateShort}${sel.isToday ? ' · Hôm nay' : ''}';
        if (!sel.measured) {
          if (hasAct) {
            detailSub =
                '${math.max(1, sel.lessons)} hoạt động · Chưa có dữ liệu thời lượng';
            metricStr = 'Chưa đo phút';
            metricColor = ProgressPalette.emerald700;
          } else {
            detailSub = '0 bài · Chưa có dữ liệu thời lượng';
            metricStr = '—';
            metricColor = ProgressPalette.inkSecondary;
          }
        } else if (sel.goalMet || sel.minutes >= sel.goalMinutes) {
          detailSub = '${sel.lessons} bài · Đạt mục tiêu';
          metricStr = '${sel.minutes} phút';
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes == 0 && hasAct) {
          detailSub =
              '${math.max(1, sel.lessons)} hoạt động · Có học (chưa đo phút)';
          metricStr = '<1 phút';
          metricColor = ProgressPalette.emerald700;
        } else if (sel.minutes > 0) {
          final missing = math.max(1, sel.goalMinutes - sel.minutes);
          final defaultGoal = widget.defaultGoalMinutes;
          final overrideSuffix =
              sel.isToday &&
                  defaultGoal != null &&
                  defaultGoal > 0 &&
                  defaultGoal != sel.goalMinutes
              ? ' · Mặc định ${defaultGoal}p'
              : '';
          detailSub = '${sel.lessons} bài · Thiếu $missing phút$overrideSuffix';
          metricStr = '${sel.minutes} phút';
          metricColor = ProgressPalette.warningInk;
        } else {
          detailSub = '${sel.lessons} bài · Không học';
          metricStr = '0 phút';
          metricColor = ProgressPalette.inkSecondary;
        }
      } else {
        final sel = widget.weeks4[idx];
        detailTitle = sel.label == '7 ngày qua'
            ? '7 ngày qua'
            : 'Chu kỳ ${sel.label}';
        detailSub = '${sel.activeDays}/7 ngày · ${sel.lessons} bài';
        metricStr = '${sel.minutes} phút';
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
        ? 'TB ${widget.avgMinutesPerDay} phút/ngày'
        : hasRecordedTime
        ? '<1 phút/ngày'
        : '0 phút/ngày';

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
        ? '$activeDaysInRange ngày'
        : '$activeDaysInRange/$totalDaysInRange ngày';
    final String activeDaysSublabel = useTrackedDenominator
        ? 'có dữ liệu $effectiveTrackedInRange ngày'
        : 'có hoạt động';

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final int? profileDefaultGoal = widget.defaultGoalMinutes;
    final bool hasCustomGoalNote =
        _is7d &&
        profileDefaultGoal != null &&
        profileDefaultGoal > 0 &&
        profileDefaultGoal != goal;
    final String goalInfoText = _is7d
        ? 'Cách tính MT 7 ngày ($totalRangeGoal phút): Cộng dồn mục tiêu từng ngày đã lưu trong 7 ngày qua. Đường nét đứt thể hiện mục tiêu của ngày đang chọn ($goal phút/ngày).${hasCustomGoalNote ? ' Mục tiêu mặc định trong Hồ sơ hiện là $profileDefaultGoal phút/ngày.' : ''}${has7dSeconds && totalRangeMinutes != sumRounded7d ? ' Tổng 7 ngày tính từ tổng giây thực học để khớp Trang chủ; mỗi cột ngày làm tròn theo phút.' : ''}'
        : 'Cách tính MT 28 ngày ($totalRangeGoal phút): Cộng dồn mục tiêu của 4 chu kỳ 7 ngày gần nhất. Đường nét đứt thể hiện mục tiêu của chu kỳ đang chọn ($goal phút/7 ngày).';

    return ProgressSurfaceCard(
      key: const Key('progressRhythmCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Thời gian học',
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
          const SizedBox(height: 16),
          _MiniSlidingTabs(
            leftKey: const Key('progressRhythm7d'),
            rightKey: const Key('progressRhythm4w'),
            leftLabel: '7 ngày qua',
            rightLabel: '28 ngày qua',
            selectedIndex: _is7d ? 0 : 1,
            reduceMotion: reduceMotion,
            onSelected: (i) => _switchMode(i == 0),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: _is7d ? 'Tổng 7 ngày' : 'Tổng 28 ngày',
                    value: '$totalRangeMinutes phút',
                    sublabel: 'MT $totalRangeGoal phút',
                    narrow: narrow,
                    numberAccentColor: totalRangeMinutes > 0
                        ? ProgressPalette.emerald700
                        : null,
                  ),
                ),
                SizedBox(width: narrow ? 8 : 10),
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: 'Ngày học',
                    value: activeDaysValue,
                    sublabel: activeDaysSublabel,
                    narrow: narrow,
                    numberAccentColor: activeDaysInRange > 0
                        ? ProgressPalette.petrolInk
                        : null,
                  ),
                ),
                SizedBox(width: narrow ? 8 : 10),
                Expanded(
                  child: _RhythmCompactStatCell(
                    label: 'Chuỗi ngày',
                    value: '${widget.streakDays} ngày',
                    sublabel: 'liên tiếp có học',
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
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              final Widget goalBadge = Semantics(
                button: true,
                toggled: _showGoalInfo,
                label: '$goalLabel, xem cách tính mục tiêu',
                child: Material(
                  color: ProgressPalette.amberBg,
                  shape: const StadiumBorder(
                    side: BorderSide(color: ProgressPalette.amberBorder),
                  ),
                  child: InkWell(
                    key: const Key('progressGoalInfoBtn'),
                    customBorder: const StadiumBorder(),
                    onTap: () => setState(() => _showGoalInfo = !_showGoalInfo),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 28),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4.5,
                        ),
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
                            const SizedBox(width: 5),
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
                            const SizedBox(width: 4),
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
              const Widget legendRow = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendSwatch(
                    color: ProgressPalette.emerald700,
                    label: 'Đạt mục tiêu',
                  ),
                  SizedBox(width: 8),
                  _LegendSwatch(
                    color: ProgressPalette.emerald100,
                    borderColor: ProgressPalette.emerald200,
                    label: 'Có học',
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
                  const SizedBox(width: 8),
                  legendRow,
                ],
              );
            },
          ),
          ProgressAnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _showGoalInfo
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      key: const Key('progressGoalInfoBox'),
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                      decoration: BoxDecoration(
                        color: ProgressPalette.petrolBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ProgressPalette.petrolBorder),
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
                            label: 'Đóng giải thích mục tiêu',
                            child: Material(
                              color: Colors.transparent,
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
          const SizedBox(height: 14),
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
                      padding: const EdgeInsets.only(left: 34, right: 6),
                      child: Row(
                        children: [
                          for (var i = 0; i < bars.length; i++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: i == idx,
                                label:
                                    '${bars[i].label}: ${!bars[i].measured && !bars[i].hasActivity ? 'Chưa có dữ liệu' : '${bars[i].minutes} phút'}',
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
          const SizedBox(height: 14),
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

