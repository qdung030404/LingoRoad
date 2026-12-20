import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mobile/core/learning_sounds.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/soft_botanical_header.dart' show softBotanicalTopPadding;
import '../grammar/grammar_controller.dart';
import '../level_up/level_up_milestone_banner.dart';
import '../level_up/level_up_models.dart';
import '../speaking/speaking_controller.dart';
import '../vocabulary/vocabulary_controller.dart';
import 'cefr_milestone_detail_page.dart';
import 'daily_learning.dart';
import 'learning_controller.dart';
import 'learning_pages.dart' show LearningError;
import 'learning_repository.dart' show LearningLesson, learningItems;
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'progress_charts_widgets.dart';
import 'progress_roadmap_card.dart';
import 'writing_evaluation_service.dart';
import 'writing_practice_page.dart'
    show ReconciledWritingProgress, reconcileWritingProgress;

export '../grammar/grammar_topic_detail_page.dart' show GrammarTopicDetailPage;
export 'cefr_milestone_detail_page.dart'
    show CefrMilestoneDetailPage, showCefrMilestoneDetailSheet;
export 'progress_roadmap_card.dart'
    show CefrMilestoneEntry, ProgressRoadmapCard, ProgressSuggestedLesson;


part 'progress_dashboard_calendar_data.dart';
part 'progress_dashboard_skill_data.dart';
part 'progress_dashboard_trend_data.dart';
part 'progress_dashboard_actions.dart';
part 'progress_dashboard_views.dart';

/// Displays the learner's frosted-glass 3-tab analytics dashboard
/// (`Chuyên cần` | `Kỹ năng` | `Lộ trình`).
class ProgressDashboard extends StatefulWidget {
  const ProgressDashboard({
    super.key,
    required this.model,
    this.isPageActive = true,
    this.onLevelTap,
    this.onProfile,
    this.displayName = 'Anna',
    this.avatarUrl,
    this.level,
    this.targetCefr,
    this.learning,
    this.daily,
    this.vocabularyController,
    this.grammarController,
    this.speakingController,
    this.writingService,
    this.showPreviousLevels = false,
    this.onTogglePreviousLevels,
    this.onOpenDailyPlan,
    this.onOpenHistory,
    this.onOpenFullHistory,
    this.onOpenWeeklyPlan,
    this.onReviewVocabulary,
    this.onOpenVocabularyDeck,
    this.speakingPracticePageBuilder,
    this.onOpenSkillPractice,
    this.onOpenSkillPracticeWithLevel,
    this.onContinueToday,
    this.onContinueMilestone,
    this.onOpenLevelUp,
    this.levelUpOverview,
    this.onSwipeBeyondStart,
  });

  final PreviewModel model;
  final bool isPageActive;
  final VoidCallback? onLevelTap;
  final VoidCallback? onProfile;
  final String displayName;
  final String? avatarUrl;
  final String? level;
  final String? targetCefr;
  final LearningController? learning;
  final DailyLearningController? daily;
  final VocabularyController? vocabularyController;
  final GrammarController? grammarController;
  final SpeakingController? speakingController;
  final WritingEvaluationService? writingService;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final VoidCallback? onOpenDailyPlan;
  final VoidCallback? onOpenHistory;
  final void Function(List<ProgressActivityItem> activities)? onOpenFullHistory;
  final VoidCallback? onOpenWeeklyPlan;
  final VoidCallback? onReviewVocabulary;
  final ValueChanged<String>? onOpenVocabularyDeck;
  final Widget Function()? speakingPracticePageBuilder;
  final void Function(String skillKey)? onOpenSkillPractice;
  final void Function(String skillKey, String? cefrLevel)?
  onOpenSkillPracticeWithLevel;
  final VoidCallback? onContinueToday;
  final void Function(String cefrLevel, ProgressSuggestedLesson? suggested)?
  onContinueMilestone;
  final VoidCallback? onOpenLevelUp;
  final LevelUpOverview? levelUpOverview;
  final VoidCallback? onSwipeBeyondStart;

  @override
  State<ProgressDashboard> createState() => _ProgressDashboardState();
}

const List<String> _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
const List<String> _weekdayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

class _ProgressDashboardState extends State<ProgressDashboard> {
  static final SystemUiOverlayStyle _lightStatusOverlay = SystemUiOverlayStyle
      .light
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );
  static final SystemUiOverlayStyle _darkStatusOverlay = SystemUiOverlayStyle
      .dark
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  final ScrollController scroll = ScrollController();
  final ValueNotifier<bool> _darkStatusBar = ValueNotifier<bool>(false);
  int _activeTab = 0;
  int _tabDirection = 1;
  double? _bodyDragStartX;
  double _bodyDragDx = 0;

  List<Json> _clientLearningHistory = const [];
  List<Json> _clientSpeakingHistory = const [];
  List<Json> _clientSpeakingConversations = const [];
  List<WritingPracticeItem> _fetchedWritingItems = const [];
  bool _hydratingFallback = false;
  bool _writingItemsFetched = false;
  int _hydrationEpoch = 0;
  int _entranceEpoch = 0;
  String? _hydratedSignature;

  @override
  void initState() {
    super.initState();
    scroll.addListener(_onScroll);
    _attachControllers(widget);
    if (!_isSample && widget.isPageActive) {
      unawaited(_hydrateClientFallbackData());
    }
  }

  @override
  void didUpdateWidget(covariant ProgressDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isPageActive && widget.isPageActive) {
      _entranceEpoch++;
      if (!_isSample && widget.daily?.loading != true) {
        unawaited(_hydrateClientFallbackData());
      }
    }
    if (oldWidget.model != widget.model ||
        oldWidget.daily != widget.daily ||
        oldWidget.learning != widget.learning ||
        oldWidget.vocabularyController != widget.vocabularyController ||
        oldWidget.grammarController != widget.grammarController ||
        oldWidget.speakingController != widget.speakingController) {
      _detachControllers(oldWidget);
      _attachControllers(widget);
      if (oldWidget.learning?.accountId != widget.learning?.accountId) {
        _hydratedSignature = null;
        _writingItemsFetched = false;
        _clientLearningHistory = const [];
        _clientSpeakingHistory = const [];
        _clientSpeakingConversations = const [];
        _fetchedWritingItems = const [];
      }
      if (!_isSample) {
        unawaited(_hydrateClientFallbackData());
      }
    }
  }

  void _attachControllers(ProgressDashboard target) {
    target.model.addListener(_onExternalChanged);
    target.daily?.addListener(_onExternalChanged);
    target.learning?.addListener(_onExternalChanged);
    target.vocabularyController?.addListener(_onExternalChanged);
    target.grammarController?.addListener(_onExternalChanged);
    target.speakingController?.addListener(_onExternalChanged);
  }

  void _detachControllers(ProgressDashboard target) {
    target.model.removeListener(_onExternalChanged);
    target.daily?.removeListener(_onExternalChanged);
    target.learning?.removeListener(_onExternalChanged);
    target.vocabularyController?.removeListener(_onExternalChanged);
    target.grammarController?.removeListener(_onExternalChanged);
    target.speakingController?.removeListener(_onExternalChanged);
  }

  void _onExternalChanged() {
    if (!mounted || !widget.isPageActive) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.isPageActive) setState(() {});
      });
    } else {
      setState(() {});
    }
    if (!_isSample && widget.daily?.loading != true) {
      unawaited(_hydrateClientFallbackData());
    }
  }

  String _currentHydrationSignature() {
    final totals = widget.daily?.progress?['totals'] as Map?;
    return '${widget.learning?.accountId ?? ''}|'
        '${totals?['completedAttemptCount'] ?? ''}|'
        '${totals?['completedLessonCount'] ?? ''}|'
        '${widget.speakingController != null ? 's1' : 's0'}';
  }

  bool _needsWritingCatalogueFetch() {
    if (_writingItemsFetched || widget.writingService == null) return false;
    final knownIds = <String>{
      for (final item in WritingPracticeItem.defaultItems) ...[
        item.id.trim().toLowerCase(),
        if (item.externalId != null && item.externalId!.trim().isNotEmpty)
          item.externalId!.trim().toLowerCase(),
      ],
    };
    final storedKeys = <String>{
      ...widget.model.itemSubmissions.keys,
      ...widget.model.itemEvaluations.keys,
      ...widget.model.itemScores.keys,
    };
    for (final raw in storedKeys) {
      final key = raw.trim();
      if (key.isEmpty || key.startsWith('custom-')) continue;
      if (!knownIds.contains(key.toLowerCase())) return true;
    }
    return false;
  }

  Future<void> _hydrateClientFallbackData({bool force = false}) async {
    if (_isSample) return;
    final signature = _currentHydrationSignature();
    if (!force && (_hydratingFallback || _hydratedSignature == signature)) {
      return;
    }
    _hydratingFallback = true;
    _hydratedSignature = signature;
    final epoch = ++_hydrationEpoch;
    try {
      await widget.model.ensureRestored().catchError((Object _) {});
      if (!mounted || epoch != _hydrationEpoch) return;

      final List<WritingPracticeItem> writingItemsFutureResult;
      if (_needsWritingCatalogueFetch()) {
        _writingItemsFetched = true;
        writingItemsFutureResult = await widget.writingService!
            .fetchWritingItems()
            .catchError((Object _) => const <WritingPracticeItem>[]);
      } else {
        writingItemsFutureResult = _fetchedWritingItems;
      }

      final learningFuture = _fetchLearningHistoryPages();
      final speakingHistoryFuture = widget.speakingController != null
          ? widget.speakingController!.repository
                .history()
                .then((res) => learningItems(res['items']))
                .catchError((Object _) => const <Json>[])
          : Future<List<Json>>.value(const <Json>[]);
      final speakingConversationsFuture = widget.speakingController != null
          ? widget.speakingController!.repository
                .conversations()
                .then((res) => learningItems(res['items']))
                .catchError((Object _) => const <Json>[])
          : Future<List<Json>>.value(const <Json>[]);

      final results = await Future.wait<List<Json>>([
        learningFuture,
        speakingHistoryFuture,
        speakingConversationsFuture,
      ]);
      if (!mounted || epoch != _hydrationEpoch) return;
      setState(() {
        _clientLearningHistory = results[0];
        _clientSpeakingHistory = results[1];
        _clientSpeakingConversations = results[2];
        _fetchedWritingItems = writingItemsFutureResult;
      });
    } finally {
      if (epoch == _hydrationEpoch) {
        _hydratingFallback = false;
      }
    }
  }

  Future<List<Json>> _fetchLearningHistoryPages() async {
    final learning = widget.learning;
    if (learning == null) return const [];
    final collected = <Json>[];
    final seenIds = <String>{};
    String? cursor;
    for (var page = 0; page < 2; page++) {
      try {
        final res = await learning.repository.history(cursor: cursor);
        final rows = learningItems(res['items']);
        for (final row in rows) {
          final id = row['id']?.toString() ?? '';
          if (id.isNotEmpty && !seenIds.add(id)) continue;
          collected.add(row);
        }
        final next = (res['nextCursor'] as String?)?.trim();
        if (next == null || next.isEmpty || rows.isEmpty) break;
        cursor = next;
      } catch (_) {
        break;
      }
    }
    return collected;
  }

  void _onScroll() {
    final bool next = scroll.hasClients && scroll.offset > 118;
    if (mounted && next != _darkStatusBar.value) {
      _darkStatusBar.value = next;
    }
  }

  @override
  void dispose() {
    _hydrationEpoch++;
    _detachControllers(widget);
    scroll.removeListener(_onScroll);
    _darkStatusBar.dispose();
    scroll.dispose();
    super.dispose();
  }

  bool get _isSample => widget.learning == null;

  void _selectTab(int nextTab) {
    if (nextTab == _activeTab) return;
    LearningCue.select.play();
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!reduceMotion) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _tabDirection = nextTab > _activeTab ? 1 : -1;
      _activeTab = nextTab;
    });
    if (nextTab == 1 &&
        !_isSample &&
        widget.vocabularyController != null &&
        widget.vocabularyController!.summary == null &&
        !widget.vocabularyController!.loading) {
      unawaited(
        widget.vocabularyController!.refresh().catchError((Object _) {}),
      );
    }
    if (nextTab == 2 && !_isSample) {
      if (widget.grammarController != null &&
          !widget.grammarController!.loaded &&
          !widget.grammarController!.loading) {
        unawaited(widget.grammarController!.load().catchError((Object _) {}));
      }
      if (widget.learning != null &&
          !widget.learning!.catalogueLoaded &&
          !widget.learning!.catalogueLoading) {
        unawaited(widget.learning!.loadCatalogue().catchError((Object _) {}));
      }
      if (!_writingItemsFetched && widget.writingService != null) {
        _writingItemsFetched = true;
        final epoch = _hydrationEpoch;
        unawaited(
          widget.writingService!
              .fetchWritingItems()
              .then((items) {
                if (!mounted || epoch != _hydrationEpoch || items.isEmpty) {
                  return;
                }
                setState(() => _fetchedWritingItems = items);
              })
              .catchError((Object _) {}),
        );
      }
    }
    if (scroll.hasClients && scroll.offset > 160) {
      if (reduceMotion) {
        scroll.jumpTo(0);
      } else {
        unawaited(
          scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Json? progress = widget.daily?.progress;
    final Json? ext = widget.daily?.progressExtended;

    final String startCefr =
        widget.level ??
        (progress?['currentCefr'] as String?) ??
        (progress?['placementCefr'] as String?) ??
        'A1';
    final int startRank = math.max(0, GrammarController.cefrRank(startCefr));
    final List<Json> rawMilestones = learningItems(progress?['milestones']);
    final List<Json> rawUnits = learningItems(progress?['units']);
    final bool roadmapLoading =
        !_isSample &&
        rawMilestones.isEmpty &&
        (progress == null || rawUnits.isEmpty) &&
        widget.daily?.loading == true;

    final List<CefrMilestoneEntry> allMilestones = _resolveMilestones(
      progress,
      startRank,
    );
    final CefrMilestoneEntry activeMilestone = _resolveActiveMilestone(
      allMilestones,
      startRank,
    );
    final String targetCefr = _resolveTargetCefr(
      activeMilestone.cefrLevel,
      progress,
    );

    final learningEntries = _isSample
        ? const <
            ({
              String id,
              String kind,
              String title,
              String? cefrLevel,
              int? correctCount,
              int? totalQuestions,
              int? score100,
              DateTime? submittedAt,
            })
          >[]
        : _extractLearningHistoryEntries();
    final speakingEntries = _isSample
        ? const <
            ({
              String id,
              String title,
              String? cefrLevel,
              int? score100,
              DateTime? submittedAt,
            })
          >[]
        : _extractSpeakingEntries();
    final reconciledWriting = _isSample
        ? const ReconciledWritingProgress(
            topics: [],
            completedTopics: [],
            attempts: [],
          )
        : reconcileWritingProgress(
            model: widget.model,
            knownItems: _fetchedWritingItems,
          );

    final Map<String, int> knownActivitiesByDate =
        _resolveKnownActivitiesByDate(
          ext,
          learningEntries,
          speakingEntries,
          reconciledWriting,
        );

    final daysData = _resolveDays28(progress, ext, knownActivitiesByDate);
    final List<ProgressDayEntry> days7 = daysData.days28.length >= 7
        ? daysData.days28.sublist(daysData.days28.length - 7)
        : daysData.days28;
    final int trackedDays7 = days7
        .where((c) => c.measured || c.hasActivity || c.minutes > 0)
        .length;
    final int todayMinutes = days7.isNotEmpty ? days7.last.minutes : 0;
    final int todayGoalMinutes = days7.isNotEmpty
        ? days7.last.goalMinutes
        : _defaultGoalMinutes(progress);
    final List<ProgressCycleEntry> weeks4 = _resolveWeeks4(
      daysData.days28,
      ext,
    );
    final int avgMinutesPerDay = _resolveAvgMinutes(progress, days7, weeks4);

    final Map<String, ProgressSuggestedLesson> suggestedByCefr =
        _resolveSuggestedByCefr(
          activeMilestone.cefrLevel,
          allMilestones,
          startRank,
        );

    final scoreSummary = _resolveScoreSummary(progress, learningEntries);

    final recommendedReading = !_isSample
        ? (progress?['recommendedLevels']?['reading'] as Map?)
              ?.cast<String, dynamic>()
        : null;
    final String? rawRecommendedReadingCefr =
        (recommendedReading?['cefrLevel'] as String?)?.trim().toUpperCase();
    final String? recommendedReadingCefr =
        rawRecommendedReadingCefr != null &&
            _cefrOrder.contains(rawRecommendedReadingCefr)
        ? rawRecommendedReadingCefr
        : null;
    final String? recommendedReadingLabel = _recommendedReadingLabel(
      recommendedReading,
    );
    final int streakDays = _isSample
        ? 12
        : ((ext?['streak'] as Map?)?['currentDays'] as num? ??
                  (progress?['streak'] as Map?)?['currentDays'] as num? ??
                  (progress?['totals'] as Map?)?['streakDays'] as num? ??
                  0)
              .toInt();
    final bool hasAnyStudyActivity =
        _isSample ||
        daysData.days28.any((d) => d.minutes > 0 || d.hasActivity) ||
        (((progress?['totals'] as Map?)?['activeSeconds'] as num?) ?? 0) > 0 ||
        (((progress?['today'] as Map?)?['activeSeconds'] as num?) ?? 0) > 0;
    final Map<String, int> ungradedCountsBySkill = _isSample
        ? const {}
        : {'SPEAKING': speakingEntries.where((e) => e.score100 == null).length};

    final vocab = _resolveVocabSrs();
    final skills = _resolveSkills(
      progress: progress,
      ext: ext,
      activeCefr: activeMilestone.cefrLevel,
      targetCefr: targetCefr,
      recommendedReadingCefr: recommendedReadingCefr,
      readingAdaptiveLabel: recommendedReadingLabel,
      vocab: vocab,
      learningEntries: learningEntries,
      speakingEntries: speakingEntries,
      reconciledWriting: reconciledWriting,
    );
    final trendBySkill = _resolveTrendBySkill(
      ext,
      learningEntries,
      speakingEntries,
      reconciledWriting,
    );
    final skillCountsByLevel = _resolveMilestoneSkillCounts(
      ext,
      allMilestones,
      startRank,
    );
    final recentActivities = _resolveRecentActivities(
      progress,
      ext,
      learningEntries,
      speakingEntries,
      reconciledWriting,
    );

    final int allCurriculumDone = allMilestones.fold<int>(
      0,
      (s, m) => s + m.completedLessonCount,
    );
    final int allCurriculumTotal = allMilestones.fold<int>(
      0,
      (s, m) => s + m.totalLessons,
    );
    CefrSkillCount? totalGrammar;
    CefrSkillCount? totalListening;
    CefrSkillCount? totalReading;
    if (skillCountsByLevel.isNotEmpty) {
      int gd = 0, gt = 0, ld = 0, lt = 0, rd = 0, rt = 0;
      for (final b in skillCountsByLevel.values) {
        gd += b.grammar.done;
        gt += b.grammar.total;
        ld += b.listening.done;
        lt += b.listening.total;
        rd += b.reading.done;
        rt += b.reading.total;
      }
      totalGrammar = CefrSkillCount(done: gd, total: gt);
      totalListening = CefrSkillCount(done: ld, total: lt);
      totalReading = CefrSkillCount(done: rd, total: rt);
    }

    void openHistoryModal() {
      showProgressHistorySheet(
        context: context,
        activities: recentActivities.take(25).toList(growable: false),
        onOpenHistory: widget.onOpenFullHistory != null
            ? () => widget.onOpenFullHistory!(recentActivities)
            : widget.onOpenHistory,
      );
    }

    final double hPad = narrow ? 12 : 16;
    // _buildTopBar is 52px tall (52x52 avatar vs 44px action buttons on other tabs),
    // so -4px centers the 30px title & 44x44 history button and lands the 48px pill
    // bar (y=114..162) + body (y=178) on the exact same rails as Học/Từ của tôi/Luyện tập.
    final double topPad = math.max(
      softBotanicalTopPadding(context) - 4.0,
      MediaQuery.paddingOf(context).top + 10.0,
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _darkStatusBar,
      builder: (context, dark, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? _darkStatusOverlay : _lightStatusOverlay,
        child: child!,
      ),
      child: Stack(
        children: [
          LearningGradientBackdrop(
            scroll: scroll,
            scrollKey: const Key('progressBackgroundScroll'),
          ),
          ListView(
            key: const PageStorageKey('preview-content-3'),
            controller: scroll,
            primary: false,
            padding: AppSpacing.fromLTRB(hPad, topPad, hPad, 120),
            children: [
              _buildTopBar(narrow: narrow, onOpenHistory: openHistoryModal),
              AppSpacing.gapH10,
              _ProgressThreeTabBar(
                activeTab: _activeTab,
                reduceMotion: reduceMotion,
                onSelected: _selectTab,
              ),
              AppSpacing.gapH16,
              if (widget.learning?.error != null) ...[
                LearningError(
                  widget.learning!.error!,
                  retry: widget.daily?.loadDetails ?? widget.learning!.refresh,
                ),
                AppSpacing.gapH14,
              ],
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (d) {
                  _bodyDragStartX = d.globalPosition.dx;
                  _bodyDragDx = 0;
                },
                onHorizontalDragUpdate: (d) {
                  if (_bodyDragStartX != null) {
                    _bodyDragDx = d.globalPosition.dx - _bodyDragStartX!;
                  }
                },
                onHorizontalDragEnd: (details) {
                  final double velocity = details.primaryVelocity ?? 0;
                  final double width = MediaQuery.sizeOf(context).width;
                  final bool toNext =
                      velocity < -380 ||
                      (velocity.abs() < 380 && _bodyDragDx < -width * 0.22);
                  final bool toPrev =
                      velocity > 380 ||
                      (velocity.abs() < 380 && _bodyDragDx > width * 0.22);
                  _bodyDragStartX = null;
                  _bodyDragDx = 0;
                  if (toNext && _activeTab < 2) {
                    _selectTab(_activeTab + 1);
                  } else if (toPrev) {
                    if (_activeTab > 0) {
                      _selectTab(_activeTab - 1);
                    } else {
                      widget.onSwipeBeyondStart?.call();
                    }
                  }
                },
                child: _ProgressTabBodySwitcher(
                  activeTab: _activeTab,
                  direction: _tabDirection,
                  reduceMotion: reduceMotion,
                  child: KeyedSubtree(
                    key: ValueKey<int>(_activeTab),
                    child: KeyedSubtree(
                      key: ValueKey<int>(_entranceEpoch),
                      child: _buildActiveTabBody(
                        narrow: narrow,
                        startCefr: startCefr,
                        startRank: startRank,
                        targetCefr: targetCefr,
                        activeMilestone: activeMilestone,
                        allMilestones: allMilestones,
                        roadmapLoading: roadmapLoading,
                        days7: days7,
                        trackedDays7: trackedDays7,
                        todayMinutes: todayMinutes,
                        todayGoalMinutes: todayGoalMinutes,
                        weeks4: weeks4,
                        avgMinutesPerDay: avgMinutesPerDay,
                        hasAnyStudyActivity: hasAnyStudyActivity,
                        streakDays: streakDays,
                        daysData: daysData,
                        skills: skills,
                        recommendedReadingLabel: recommendedReadingLabel,
                        trendBySkill: trendBySkill,
                        ungradedCountsBySkill: ungradedCountsBySkill,
                        last7Avg: scoreSummary.last7Avg,
                        prev7Avg: scoreSummary.prev7Avg,
                        cumulativeAvg: scoreSummary.cumulativeAvg,
                        deltaPercent: scoreSummary.deltaPercent,
                        vocab: vocab,
                        skillCountsByLevel: skillCountsByLevel,
                        suggestedByCefr: suggestedByCefr,
                        allCurriculumDone: allCurriculumDone,
                        allCurriculumTotal: allCurriculumTotal,
                        totalGrammar: totalGrammar,
                        totalListening: totalListening,
                        totalReading: totalReading,
                        recentActivities: recentActivities,
                        onOpenHistoryModal: openHistoryModal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 88,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.grey25Alpha00,
                      AppColors.grey25Alpha80,
                      AppColors.grey25,
                    ],
                    stops: [0.0, 0.48, 0.85],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}
