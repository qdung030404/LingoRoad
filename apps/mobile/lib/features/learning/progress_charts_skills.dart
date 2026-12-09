part of 'progress_charts_widgets.dart';

class ProgressSkillsCard extends StatefulWidget {
  const ProgressSkillsCard({
    super.key,
    required this.skills,
    required this.targetCefr,
    this.recommendedReadingLabel,
    this.onPracticeSkill,
  });

  final List<ProgressSkillStat> skills;
  final String targetCefr;
  final String? recommendedReadingLabel;
  final ValueChanged<String>? onPracticeSkill;

  @override
  State<ProgressSkillsCard> createState() => _ProgressSkillsCardState();
}

class _ProgressSkillsCardState extends State<ProgressSkillsCard>
    with SingleTickerProviderStateMixin {
  int _selectedIdx = 0;
  bool _vocabSelected = false;
  bool _showRadarInfo = false;

  late final AnimationController _detailCtrl;

  @override
  void initState() {
    super.initState();
    _detailCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      value: 1.0,
    );
  }

  void _selectSkillIndex(int index) {
    final bool changed = _selectedIdx != index || _vocabSelected;
    if (!changed) return;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _selectedIdx = index;
      _vocabSelected = false;
    });
    if (reduceMotion) {
      _detailCtrl.value = 1.0;
    } else {
      _detailCtrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _detailCtrl.dispose();
    super.dispose();
  }

  (List<ProgressSkillStat> scored, ProgressSkillStat? vocab) _partitionSkills(
    List<ProgressSkillStat> skills,
  ) {
    final scored = <ProgressSkillStat>[];
    ProgressSkillStat? vocab;
    for (final s in skills) {
      if (s.isVocabularySrs) {
        vocab ??= s;
      } else {
        scored.add(s);
      }
    }
    return (scored, vocab);
  }

  @override
  void didUpdateWidget(covariant ProgressSkillsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final (scored, vocab) = _partitionSkills(widget.skills);
    if (scored.isEmpty) {
      _selectedIdx = 0;
    } else if (_selectedIdx >= scored.length) {
      _selectedIdx = 0;
    }
    if (vocab == null) {
      _vocabSelected = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (scoredSkills, vocabSkill) = _partitionSkills(widget.skills);
    final int practicedScoredCount = scoredSkills
        .where((s) => s.hasData)
        .length;
    final bool allFiveReady =
        scoredSkills.length == 5 && practicedScoredCount == 5;
    final int selIdx = scoredSkills.isEmpty
        ? 0
        : _selectedIdx.clamp(0, scoredSkills.length - 1);
    final ProgressSkillStat? sel = scoredSkills.isEmpty
        ? null
        : scoredSkills[selIdx];

    final Widget headerTrailing = (allFiveReady && sel != null)
        ? Semantics(
            button: true,
            toggled: _showRadarInfo,
            label: context.tr('learning.progress.radarExplainSemantic'),
            child: Material(
              color: _showRadarInfo
                  ? ProgressPalette.petrol
                  : ProgressPalette.petrolBg,
              shape: StadiumBorder(
                side: AppBorders.side(ProgressPalette.petrolBorder),
              ),
              child: InkWell(
                key: const Key('progressRadarInfoBtn'),
                customBorder: const StadiumBorder(),
                onTap: () => setState(() => _showRadarInfo = !_showRadarInfo),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: AppSpacing.tileSmPadding,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: _showRadarInfo
                              ? ProgressPalette.white
                              : ProgressPalette.petrolInk,
                        ),
                        AppSpacing.gapW5,
                        Text(
                          context.tr('learning.progress.explain'),
                          maxLines: 1,
                          softWrap: false,
                          style: designText(
                            12,
                            weight: FontWeight.w700,
                            color: _showRadarInfo
                                ? ProgressPalette.white
                                : ProgressPalette.petrolInk,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        : ProgressTonePill(
            label: context.tr(
              'learning.progress.skillsCountPill',
              args: <String, Object?>{
                'practiced': practicedScoredCount,
                'total': scoredSkills.length,
              },
            ),
            tone: ProgressPillTone.neutral,
          );

    return ProgressSurfaceCard(
      key: const Key('progressSkillsCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressCardHeader(
            title: context.tr('learning.progress.tabSkills'),
            icon: Icons.radar_rounded,
            trailing: headerTrailing,
          ),
          if (allFiveReady && sel != null) ...[
            AppSpacing.gapH10,
            Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 4,
                      decoration: BoxDecoration(
                        color: ProgressPalette.emerald700,
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                    AppSpacing.gapW6,
                    Text(
                      context.tr('learning.progress.current'),
                      style: designText(
                        12.5,
                        weight: FontWeight.w600,
                        color: ProgressPalette.inkSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 2,
                      child: CustomPaint(
                        painter: _MiniDashLinePainter(
                          color: ProgressPalette.amberAccent,
                        ),
                      ),
                    ),
                    AppSpacing.gapW6,
                    Text(
                      context.tr(
                        'learning.progress.targetScoreLabel',
                        args: <String, Object?>{
                          'score': scoredSkills.first.targetScore,
                        },
                      ),
                      style: designText(
                        12.5,
                        weight: FontWeight.w600,
                        color: ProgressPalette.inkSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            ProgressAnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _showRadarInfo
                  ? Padding(
                      padding: AppSpacing.top10,
                      child: Container(
                        key: const Key('progressRadarInfoBox'),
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
                                context.tr(
                                  'learning.progress.radarExplainBody',
                                  args: <String, Object?>{
                                    'score': scoredSkills.first.targetScore,
                                    'cefr': widget.targetCefr,
                                  },
                                ),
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
                              label: context.tr('learning.progress.radarExplainClose'),
                              child: Material(
                                color: AppColors.transparent,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  key: const Key('progressRadarInfoClose'),
                                  customBorder: const CircleBorder(),
                                  onTap: () =>
                                      setState(() => _showRadarInfo = false),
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
            AppSpacing.gapH10,
            _SkillsRadarInteractiveChart(
              skills: scoredSkills,
              selectedIndex: selIdx,
              onSelect: _selectSkillIndex,
            ),
            AppSpacing.gapH12,
            _buildCompactRadarDetailCard(sel),
          ] else if (sel != null) ...[
            AppSpacing.gapH14,
            Container(
              width: double.infinity,
              padding: AppSpacing.tilePadding,
              decoration: BoxDecoration(
                color: ProgressPalette.slate25,
                borderRadius: AppRadius.smRadius,
                border: AppBorders.solid(ProgressPalette.slate100),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  context.tr('learning.progress.radarUnlockHint'),
                  maxLines: 1,
                  softWrap: false,
                  style: designText(
                    12,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            AppSpacing.gapH12,
            for (var i = 0; i < scoredSkills.length; i++) ...[
              if (i > 0) AppSpacing.gapH9,
              _buildHonestSkillRow(
                scoredSkills[i],
                i,
                !_vocabSelected && i == selIdx,
              ),
            ],
            AppSpacing.gapH14,
            _buildCompactActionStrip(sel),
          ],
          if (vocabSkill != null) ...[
            AppSpacing.gapH16,
            _buildVocabSeparatedSection(vocabSkill),
          ],
        ],
      ),
    );
  }

  void _setState(VoidCallback fn) => setState(fn);
}
