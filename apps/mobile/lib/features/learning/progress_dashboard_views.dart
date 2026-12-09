part of 'progress_dashboard.dart';

extension _ProgressDashboardViews on _ProgressDashboardState {
  Widget _buildTopBar({
    required bool narrow,
    required VoidCallback onOpenHistory,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            context.tr('learning.progress.title'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designHeading(
              narrow ? 28 : 30,
              color: AppColors.white,
              height: 1.14,
            ).copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        AppSpacing.gapW8,
        Semantics(
          button: true,
          label: context.tr('learning.progress.openHistoryLabel'),
          child: Tooltip(
            message: context.tr('learning.progress.historyTitle'),
            child: ProgressPressScale(
              child: Material(
                color: AppColors.white.withValues(alpha: 0.18),
                shape: CircleBorder(
                  side: AppBorders.side(AppColors.white.withValues(alpha: 0.34)),
                ),
                child: InkWell(
                  key: const Key('progressHistoryBtn'),
                  customBorder: const CircleBorder(),
                  onTap: onOpenHistory,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.history_rounded,
                      size: 22,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AppSpacing.gapW8,
        Semantics(
          button: true,
          label: context.tr('learning.progress.accountLabel'),
          child: Tooltip(
            message: context.tr('learning.progress.myProfileTooltip'),
            child: ProgressPressScale(
              child: InkWell(
                key: const Key('progressAvatar'),
                customBorder: const CircleBorder(),
                onTap: widget.onProfile ?? widget.onLevelTap,
                child: _buildHeaderAvatar(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveTabBody({
    required bool narrow,
    required String startCefr,
    required int startRank,
    required String targetCefr,
    required CefrMilestoneEntry activeMilestone,
    required List<CefrMilestoneEntry> allMilestones,
    required bool roadmapLoading,
    required List<ProgressDayEntry> days7,
    required int trackedDays7,
    required int todayMinutes,
    required int todayGoalMinutes,
    required List<ProgressCycleEntry> weeks4,
    required int avgMinutesPerDay,
    required bool hasAnyStudyActivity,
    required int streakDays,
    required ({
      List<ProgressDayEntry> days28,
      int leadingSpacers,
      int trailingSpacers,
      int activeDays28,
      int trackedDays28,
      String? firstTrackedDateShort,
    })
    daysData,
    required List<ProgressSkillStat> skills,
    required String? recommendedReadingLabel,
    required Map<String, List<ProgressTrendPoint>> trendBySkill,
    required Map<String, int> ungradedCountsBySkill,
    required int? last7Avg,
    required int? prev7Avg,
    required int? cumulativeAvg,
    required int? deltaPercent,
    required ProgressVocabSrs vocab,
    required Map<String, CefrMilestoneSkillBreakdown> skillCountsByLevel,
    required Map<String, ProgressSuggestedLesson> suggestedByCefr,
    required int allCurriculumDone,
    required int allCurriculumTotal,
    required CefrSkillCount? totalGrammar,
    required CefrSkillCount? totalListening,
    required CefrSkillCount? totalReading,
    required List<ProgressActivityItem> recentActivities,
    required VoidCallback onOpenHistoryModal,
  }) {
    final double cardGap = narrow ? 14.0 : 18.0;
    if (_activeTab == 0) {
      return Column(
        children: [
          ProgressStaggerEntrance(
            index: 0,
            child: ProgressRhythmCard(
              days7: days7,
              weeks4: weeks4,
              avgMinutesPerDay: avgMinutesPerDay,
              hasAnyStudyActivity: hasAnyStudyActivity,
              streakDays: streakDays,
              trackedDays7: trackedDays7,
              trackedDays28: daysData.trackedDays28,
              todayMinutes: todayMinutes,
              todayGoalMinutes: todayGoalMinutes,
              defaultGoalMinutes:
                  ((widget.daily?.preferences ??
                              widget.learning?.daily?.preferences)?['dailyGoalMinutes']
                          as num?)
                      ?.toInt(),
            ),
          ),
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 1,
            child: ProgressHeatmapCard(
              cells: daysData.days28,
              leadingSpacers: daysData.leadingSpacers,
              trailingSpacers: daysData.trailingSpacers,
              activeDays28: daysData.activeDays28,
              trackedDays28: daysData.trackedDays28,
              firstTrackedDateShort: daysData.firstTrackedDateShort,
            ),
          ),
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 2,
            child: ProgressRecentActivitiesCard(
              activities: recentActivities,
              maxItems: 4,
              onOpenAll: onOpenHistoryModal,
            ),
          ),
        ],
      );
    }

    if (_activeTab == 1) {
      return Column(
        children: [
          ProgressStaggerEntrance(
            index: 0,
            child: ProgressSkillsCard(
              skills: skills,
              targetCefr: targetCefr,
              recommendedReadingLabel: recommendedReadingLabel,
              onPracticeSkill: (skillKey) {
                final matched = skills
                    .where((s) => s.skillKey == skillKey)
                    .firstOrNull;
                _handlePracticeSkill(
                  skillKey,
                  matched?.cefr,
                  activeMilestone.cefrLevel,
                  startCefr,
                );
              },
            ),
          ),
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 1,
            child: ProgressOverallScoreCard(
              last7Avg: last7Avg,
              prev7Avg: prev7Avg,
              cumulativeAvg: cumulativeAvg,
              deltaPercent: deltaPercent,
            ),
          ),
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 2,
            child: ProgressScoreTrendCard(
              trendBySkill: trendBySkill,
              ungradedCountsBySkill: ungradedCountsBySkill,
              skillScores: {
                for (final s in skills)
                  if (s.hasData) s.skillKey: s.score,
              },
            ),
          ),
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 3,
            child: ProgressVocabSrsCard(
              data: vocab,
              onReviewVocabulary:
                  widget.onReviewVocabulary ??
                  () => _openMilestoneDetail(
                    cefr: activeMilestone.cefrLevel,
                    startCefr: startCefr,
                    initialSkill: 'VOCABULARY',
                  ),
            ),
          ),
        ],
      );
    }

    final CefrMilestoneEntry levelUpMilestone = allMilestones
        .where((m) => m.cefrLevel == startCefr)
        .firstOrNull ??
        activeMilestone;
    final bool showLevelUpCard =
        !_isSample &&
        !roadmapLoading &&
        widget.onOpenLevelUp != null &&
        startCefr != 'C2';

    return Column(
      children: [
        ProgressStaggerEntrance(
          index: 0,
          child: ProgressRoadmapCard(
            cefrLabel: roadmapLoading ? startCefr : activeMilestone.cefrLevel,
            completedCount: activeMilestone.completedLessonCount,
            totalCount: activeMilestone.totalLessons,
            milestones: allMilestones,
            activeCefr: activeMilestone.cefrLevel,
            targetCefr: targetCefr,
            skillCountsByLevel: skillCountsByLevel,
            suggestedByCefr: suggestedByCefr,
            canTogglePreviousLevels:
                startRank > 0 && widget.onTogglePreviousLevels != null,
            showPreviousLevels: widget.showPreviousLevels,
            onTogglePreviousLevels: widget.onTogglePreviousLevels,
            onSelectMilestone: (m) {
              final bool locked = _isMilestoneLocked(
                m.cefrLevel,
                allMilestones,
                startRank,
              );
              _openMilestoneDetail(
                cefr: m.cefrLevel,
                startCefr: startCefr,
                isMilestoneLocked: locked,
                unlockRequirementCefr: locked
                    ? activeMilestone.cefrLevel
                    : null,
              );
            },
            onOpenMilestoneDetail: (m) {
              final bool locked = _isMilestoneLocked(
                m.cefrLevel,
                allMilestones,
                startRank,
              );
              _openMilestoneDetail(
                cefr: m.cefrLevel,
                startCefr: startCefr,
                isMilestoneLocked: locked,
                unlockRequirementCefr: locked
                    ? activeMilestone.cefrLevel
                    : null,
              );
            },
            onContinueMilestone: (m, suggested) {
              if (_isMilestoneLocked(m.cefrLevel, allMilestones, startRank)) {
                return;
              }
              if (widget.onContinueMilestone != null) {
                widget.onContinueMilestone!(m.cefrLevel, suggested);
              } else {
                _openMilestoneDetail(
                  cefr: m.cefrLevel,
                  startCefr: startCefr,
                  initialSkill: suggested?.skillKey,
                );
              }
            },
            loading: roadmapLoading,
          ),
        ),
        if (!roadmapLoading) ...[
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 1,
            child: ProgressCurriculumSummaryCard(
              totalDone: allCurriculumDone,
              totalLessons: allCurriculumTotal,
              grammarCount: totalGrammar,
              listeningCount: totalListening,
              readingCount: totalReading,
              milestones: allMilestones,
              activeCefr: activeMilestone.cefrLevel,
              targetCefr: targetCefr,
              onSelectMilestone: (m) {
                final bool locked = _isMilestoneLocked(
                  m.cefrLevel,
                  allMilestones,
                  startRank,
                );
                _openMilestoneDetail(
                  cefr: m.cefrLevel,
                  startCefr: startCefr,
                  isMilestoneLocked: locked,
                  unlockRequirementCefr: locked
                      ? activeMilestone.cefrLevel
                      : null,
                );
              },
            ),
          ),
        ],
        if (showLevelUpCard) ...[
          AppSpacing.gapH(cardGap),
          ProgressStaggerEntrance(
            index: 2,
            child: LevelUpMilestoneBanner(
              milestoneCefr: startCefr,
              completedCount: levelUpMilestone.completedLessonCount,
              totalCount: levelUpMilestone.totalLessons,
              overview: widget.levelUpOverview,
              onOpenHub: widget.onOpenLevelUp!,
            ),
          ),
        ],
      ],
    );
  }
}

class _ProgressTabBodySwitcher extends StatelessWidget {
  const _ProgressTabBodySwitcher({
    required this.activeTab,
    required this.direction,
    required this.reduceMotion,
    required this.child,
  });

  final int activeTab;
  final int direction;
  final bool reduceMotion;
  final Widget child;

  static const Cubic _springCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    final activeKey = ValueKey<int>(activeTab);
    return ClipRect(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 260),
        curve: _springCurve,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 270),
          reverseDuration: const Duration(milliseconds: 180),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topCenter,
            children: <Widget>[...previousChildren, ?currentChild],
          ),
          transitionBuilder: (tabChild, animation) {
            if (reduceMotion) return tabChild;
            final bool isIncoming = tabChild.key == activeKey;
            if (isIncoming) {
              final fade = CurvedAnimation(
                parent: animation,
                curve: const Interval(0.06, 1.0, curve: Curves.easeOutCubic),
              );
              final slide =
                  Tween<Offset>(
                    begin: Offset(0.04 * direction, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: _springCurve),
                  );
              final scale = Tween<double>(begin: 0.988, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: _springCurve),
              );
              return FadeTransition(
                opacity: fade,
                child: SlideTransition(
                  position: slide,
                  child: ScaleTransition(scale: scale, child: tabChild),
                ),
              );
            }
            final fadeOut = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            final slideOut =
                Tween<Offset>(
                  begin: Offset(-0.03 * direction, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                );
            return ExcludeSemantics(
              child: IgnorePointer(
                child: FadeTransition(
                  opacity: fadeOut,
                  child: SlideTransition(position: slideOut, child: tabChild),
                ),
              ),
            );
          },
          child: child,
        ),
      ),
    );
  }
}

class _ProgressThreeTabBar extends StatelessWidget {
  const _ProgressThreeTabBar({
    required this.activeTab,
    required this.reduceMotion,
    required this.onSelected,
  });

  final int activeTab;
  final bool reduceMotion;
  final ValueChanged<int> onSelected;

  static const Cubic _springCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final tabs = [
      (Key('progressTabRhythm'), context.tr('learning.progress.tabRhythm')),
      (Key('progressTabSkills'), context.tr('learning.progress.tabSkills')),
      (Key('progressTabCefr'), context.tr('learning.progress.tabRoadmap')),
    ];
    final Duration thumbDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 250);
    final Duration textDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 210);

    return DecoratedBox(
      key: const Key('progressThreeTabBar'),
      decoration: BoxDecoration(
        borderRadius: AppRadius.pill,
        boxShadow: AppShadows.single(
          color: AppColors.emeraldMist15,
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ),
      child: ClipRRect(
        borderRadius: AppRadius.pill,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            height: 48,
            padding: AppSpacing.allXs,
            decoration: BoxDecoration(
              borderRadius: AppRadius.pill,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.white.withValues(alpha: 0.24),
                  AppColors.white.withValues(alpha: 0.13),
                ],
              ),
              border: AppBorders.solid(AppColors.white.withValues(alpha: 0.38)),
            ),
            child: Stack(
              children: [
                AnimatedAlign(
                  duration: thumbDuration,
                  curve: _springCurve,
                  alignment: Alignment(-1.0 + activeTab * 1.0, 0.0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / 3,
                    heightFactor: 1.0,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.96),
                          borderRadius: AppRadius.pill,
                          border: AppBorders.solid(AppColors.white),
                          boxShadow: AppShadows.single(
                            color: AppColors.emeraldMist15Alt,
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == activeTab,
                          child: GestureDetector(
                            key: tabs[i].$1,
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelected(i),
                            child: Center(
                              child: Padding(
                                padding: AppSpacing.symmetric(horizontal: narrow ? 4 : 6),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: AnimatedDefaultTextStyle(
                                    duration: textDuration,
                                    curve: Curves.easeOutCubic,
                                    style:
                                        designHeading(
                                          narrow ? 13 : 14,
                                          color: i == activeTab
                                              ? ProgressPalette.emerald700
                                              : AppColors.white.withValues(
                                                  alpha: 0.95,
                                                ),
                                          height: 1.2,
                                        ).copyWith(
                                          fontWeight: i == activeTab
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          shadows: i == activeTab
                                              ? const []
                                              : const [
                                                  Shadow(
                                                    color: AppColors.emeraldMist22,
                                                    blurRadius: 4,
                                                    offset: Offset(0, 1),
                                                  ),
                                                ],
                                        ),
                                    child: Text(
                                      tabs[i].$2,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                ),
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
        ),
      ),
    );
  }
}
