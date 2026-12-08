part of 'progress_charts_widgets.dart';

// =============================================================================
// CHART 4: PER-SKILL SCORE TREND (>= 3 BEZIER CURVE, < 3 HONEST LOCKED BOX)
// =============================================================================

class ProgressScoreTrendCard extends StatefulWidget {
  const ProgressScoreTrendCard({
    super.key,
    required this.trendBySkill,
    this.ungradedCountsBySkill = const {},
    this.skillScores = const {},
  });

  final Map<String, List<ProgressTrendPoint>> trendBySkill;
  final Map<String, int> ungradedCountsBySkill;
  final Map<String, int?> skillScores;

  @override
  State<ProgressScoreTrendCard> createState() => _ProgressScoreTrendCardState();
}

class _ProgressScoreTrendCardState extends State<ProgressScoreTrendCard>
    with TickerProviderStateMixin {
  static const List<(String key, String label)> _skills = [
    ('READING', 'Đọc'),
    ('GRAMMAR', 'Ngữ pháp'),
    ('LISTENING', 'Nghe'),
    ('VOCABULARY', 'Từ vựng'),
    ('WRITING', 'Viết AI'),
    ('SPEAKING', 'Nói AI'),
  ];

  final Map<String, GlobalKey> _chipKeys = {
    for (final s in _skills) s.$1: GlobalKey(),
  };
  String _selectedSkill = 'READING';
  int _selectedPointIdx = 0;
  int _prevPointIdx = 0;
  bool _started = false;

  late final AnimationController _curveCtrl;
  late final AnimationController _pointCtrl;
  late final Listenable _painterRepaint;

  @override
  void initState() {
    super.initState();
    _curveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _pointCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _painterRepaint = Listenable.merge([_curveCtrl, _pointCtrl]);
    _syncDefaultPoint();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduceMotion) {
        _curveCtrl.value = 1.0;
      } else {
        _curveCtrl.forward(from: 0.0);
      }
    } else if (reduceMotion) {
      _curveCtrl.value = 1.0;
      _pointCtrl.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressScoreTrendCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pts = widget.trendBySkill[_selectedSkill] ?? const [];
    if (pts.isEmpty) {
      _selectedPointIdx = 0;
      _prevPointIdx = 0;
    } else if (_selectedPointIdx >= pts.length) {
      _selectedPointIdx = pts.length - 1;
      _prevPointIdx = _selectedPointIdx;
    }
  }

  @override
  void dispose() {
    _curveCtrl.dispose();
    _pointCtrl.dispose();
    super.dispose();
  }

  void _syncDefaultPoint() {
    final pts = widget.trendBySkill[_selectedSkill] ?? const [];
    _selectedPointIdx = math.max(0, pts.length - 1);
    _prevPointIdx = _selectedPointIdx;
  }

  void _selectSkill(String key) {
    if (_selectedSkill == key) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _selectedSkill = key;
      _syncDefaultPoint();
    });
    if (reduceMotion) {
      _curveCtrl.value = 1.0;
      _pointCtrl.value = 1.0;
    } else {
      _pointCtrl.value = 1.0;
      _curveCtrl.forward(from: 0.0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _chipKeys[key]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _selectPoint(int nextIdx) {
    if (nextIdx == _selectedPointIdx) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _prevPointIdx = _selectedPointIdx;
      _selectedPointIdx = nextIdx;
    });
    if (reduceMotion) {
      _pointCtrl.value = 1.0;
    } else {
      _pointCtrl.forward(from: 0.0);
    }
  }

  int? _representativeScoreFor(String skillKey) {
    final pts = widget.trendBySkill[skillKey] ?? const [];
    if (pts.length >= 3) {
      return pts.last.score;
    }
    return widget.skillScores[skillKey] ??
        (pts.isNotEmpty ? pts.last.score : null);
  }

  @override
  Widget build(BuildContext context) {
    final pal = progressSkillThemeFor(
      _selectedSkill,
      score: _representativeScoreFor(_selectedSkill),
    );
    final List<ProgressTrendPoint> pts =
        widget.trendBySkill[_selectedSkill] ?? const [];
    final int ungradedCount = widget.ungradedCountsBySkill[_selectedSkill] ?? 0;

    final Widget headerTrailing;
    if (pts.length >= 3) {
      final int skillDelta = pts.last.score - pts[pts.length - 2].score;
      headerTrailing = ProgressTonePill(
        label: '${skillDelta >= 0 ? '+' : ''}$skillDelta điểm %',
        tone: skillDelta >= 0
            ? ProgressPillTone.emerald
            : ProgressPillTone.warn,
      );
    } else {
      headerTrailing = ProgressTonePill(
        label: '${pts.length}/3 bài ${pal.label}',
        tone: ProgressPillTone.neutral,
      );
    }

    return ProgressSurfaceCard(
      key: const Key('progressScoreTrendCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: 'Xu hướng',
            icon: Icons.trending_up_rounded,
            iconBackgroundColor: pal.iconBg,
            iconColor: pal.accent,
            trailing: headerTrailing,
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < _skills.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  KeyedSubtree(
                    key: _chipKeys[_skills[i].$1],
                    child: _buildSkillChip(_skills[i].$1, _skills[i].$2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          ProgressAnimatedSize(
            duration: const Duration(milliseconds: 240),
            child: pts.length >= 3
                ? _buildSparklineBody(pts, pal)
                : _buildLockedBody(pts, pal, ungradedCount),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillChip(String skillKey, String label) {
    final bool selected = _selectedSkill == skillKey;
    final pal = progressSkillThemeFor(
      skillKey,
      score: _representativeScoreFor(skillKey),
    );
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration chipDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          key: ValueKey('progressTrendSkill_$skillKey'),
          customBorder: const StadiumBorder(),
          onTap: () => _selectSkill(skillKey),
          child: AnimatedContainer(
            duration: chipDur,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: ShapeDecoration(
              color: selected ? pal.stripe : ProgressPalette.white,
              shape: StadiumBorder(
                side: BorderSide(
                  color: selected ? pal.stripe : ProgressPalette.slate200,
                ),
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

  Widget _buildSparklineBody(
    List<ProgressTrendPoint> pts,
    ProgressSkillTheme pal,
  ) {
    final int selIdx = _selectedPointIdx.clamp(0, pts.length - 1);
    final sel = pts[selIdx];
    final int skillAvg = (pts.fold<int>(0, (s, p) => s + p.score) / pts.length)
        .round();
    const double padLeft = 36;
    const double padRight = 18;

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _TrendStatBlock(
                  label: 'Điểm bài mới nhất',
                  value: '${pts.last.score}%',
                  valueColor: pal.accent,
                  borderColor: pal.badgeBorder,
                  narrow: narrow,
                ),
              ),
              SizedBox(width: narrow ? 8 : 10),
              Expanded(
                child: _TrendStatBlock(
                  label: 'TB ${pts.length} bài ${pal.label}',
                  value: '$skillAvg%',
                  valueColor: progressScoreInkColor(skillAvg),
                  borderColor: ProgressPalette.slate200,
                  narrow: narrow,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 164,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double plotW = math.max(
                1,
                constraints.maxWidth - padLeft - padRight,
              );
              final double stepX = pts.length > 1
                  ? plotW / (pts.length - 1)
                  : 0;
              return Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _ScoreTrendPainter(
                          points: pts,
                          selectedIndex: selIdx,
                          prevSelectedIndex: _prevPointIdx,
                          accentColor: pal.stripe,
                          inkColor: pal.accent,
                          curveAnimation: _curveCtrl,
                          pointAnimation: _pointCtrl,
                          repaint: _painterRepaint,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < pts.length; i++)
                    Positioned(
                      left: (padLeft + i * stepX - 24).clamp(
                        0.0,
                        math.max(0.0, constraints.maxWidth - 48),
                      ),
                      top: 0,
                      width: 48,
                      height: 164,
                      child: Semantics(
                        button: true,
                        selected: i == selIdx,
                        label: '${pts[i].title}: ${pts[i].score}%',
                        child: GestureDetector(
                          key: ValueKey('trendPoint_$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _selectPoint(i),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        ProgressReadoutStrip(
          title: sel.title,
          subtitle:
              '${pal.label} · ${sel.weekdayLabel} ${sel.dateShort}${sel.rawDisplay.isNotEmpty ? ' · ${sel.rawDisplay}' : ''}',
          metric: '${sel.score}%',
          metricColor: progressScoreInkColor(sel.score),
        ),
      ],
    );
  }

  Widget _buildLockedBody(
    List<ProgressTrendPoint> pts,
    ProgressSkillTheme pal,
    int ungradedCount,
  ) {
    final String statusText = pts.isEmpty
        ? (ungradedCount > 0
              ? 'Đã luyện $ungradedCount phiên chưa có điểm'
              : 'Chưa có bài chấm điểm')
        : 'Đã có ${pts.length} bài chấm điểm';
    return CustomPaint(
      foregroundPainter: const _DashedRRectPainter(
        color: ProgressPalette.slateDashed,
        radius: 12,
        dashWidth: 4,
        dashGap: 3,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: ProgressPalette.slate25,
          borderRadius: AppRadius.cardSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusText,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      12,
                      weight: FontWeight.w600,
                      color: ProgressPalette.ink,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Cần đủ 3 bài',
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    12,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                for (var s = 0; s < 3; s++) ...[
                  if (s > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      height: 6,
                      decoration: BoxDecoration(
                        color: s < pts.length
                            ? pal.stripe
                            : const Color(0xFFDCE3EC),
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            for (final ep in pts) ...[
              const SizedBox(height: 9),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: ProgressPalette.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ProgressPalette.slate100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ep.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              13,
                              weight: FontWeight.w700,
                              color: ProgressPalette.ink,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pal.label} · ${ep.weekdayLabel} ${ep.dateShort}${ep.rawDisplay.isNotEmpty ? ' · ${ep.rawDisplay}' : ''}',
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
                    const SizedBox(width: 8),
                    Text(
                      '${ep.score}%',
                      maxLines: 1,
                      style:
                          designHeading(
                            18,
                            color: progressScoreInkColor(ep.score),
                            height: 1.1,
                          ).copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

