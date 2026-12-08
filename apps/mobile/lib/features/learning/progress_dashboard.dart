import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/soft_botanical_header.dart' show softBotanicalTopPadding;
import '../grammar/grammar_controller.dart';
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

class _ProgressDashboardState extends State<ProgressDashboard> {
  static const List<String> _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  static const List<String> _weekdayLabels = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];
  static final SystemUiOverlayStyle _lightStatusOverlay = SystemUiOverlayStyle
      .light
      .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );
  static final SystemUiOverlayStyle _darkStatusOverlay = SystemUiOverlayStyle
      .dark
      .copyWith(
        statusBarColor: Colors.transparent,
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

  String _pad2(int n) => n < 10 ? '0$n' : '$n';

  String _isoDate(DateTime dt) =>
      '${dt.year}-${_pad2(dt.month)}-${_pad2(dt.day)}';

  String _shortDate(DateTime dt) => '${_pad2(dt.day)}/${_pad2(dt.month)}';

  String _weekdayOf(DateTime dt) =>
      _weekdayLabels[(dt.weekday - 1).clamp(0, 6)];

  String _resolveTargetCefr(String activeCefr, Json? progress) {
    final explicit = widget.targetCefr?.trim().toUpperCase();
    if (explicit != null && _cefrOrder.contains(explicit)) return explicit;
    final fromProgress = (progress?['targetCefr'] as String?)
        ?.trim()
        .toUpperCase();
    if (fromProgress != null && _cefrOrder.contains(fromProgress)) {
      return fromProgress;
    }
    final idx = _cefrOrder.indexOf(activeCefr.toUpperCase());
    if (idx >= 0 && idx + 1 < _cefrOrder.length) return _cefrOrder[idx + 1];
    return activeCefr;
  }

  int _targetScoreFor(String targetCefr) => switch (targetCefr.toUpperCase()) {
    'A1' || 'A2' => 75,
    'B1' || 'B2' => 80,
    _ => 90,
  };

  Widget _initialAvatarCircle(String initial) => Container(
    width: 48,
    height: 48,
    decoration: const BoxDecoration(
      color: ProgressPalette.emerald50,
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: Text(
      initial,
      style: designHeading(
        19,
        color: ProgressPalette.emerald700,
      ).copyWith(fontWeight: FontWeight.w700),
    ),
  );

  Widget _buildHeaderAvatar() {
    final trimmed = widget.avatarUrl?.trim() ?? '';
    final name = widget.displayName.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'L';
    final avatarCacheWidth =
        (48 *
                (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0).clamp(
                  1.0,
                  3.0,
                ))
            .round();
    return Container(
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E0D2616),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: trimmed.isNotEmpty
            ? Image.network(
                trimmed,
                width: 48,
                height: 48,
                cacheWidth: avatarCacheWidth,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initialAvatarCircle(initial),
              )
            : _initialAvatarCircle(initial),
      ),
    );
  }

  List<CefrMilestoneEntry> _withComputedStatuses(
    List<(String level, int completed, int total)> buckets,
    int startRank,
  ) {
    final bool hasLessonsAtOrAboveStart = [
      for (int i = startRank; i < buckets.length; i++) i,
    ].any((i) => buckets[i].$3 > 0);
    bool chainUnlocked = true;
    final out = <CefrMilestoneEntry>[];

    for (int i = 0; i < buckets.length; i++) {
      final (level, rawCompleted, total) = buckets[i];
      if (i < startRank) {
        final String status = total > 0 && rawCompleted >= total
            ? 'COMPLETED'
            : 'UPCOMING';
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: rawCompleted,
            totalLessons: total,
            status: status,
          ),
        );
        continue;
      }

      if (!chainUnlocked) {
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: 0,
            totalLessons: total,
            status: 'UPCOMING',
          ),
        );
        continue;
      }

      if (total > 0) {
        if (rawCompleted >= total) {
          out.add(
            CefrMilestoneEntry(
              cefrLevel: level,
              completedLessonCount: rawCompleted,
              totalLessons: total,
              status: 'COMPLETED',
            ),
          );
        } else {
          chainUnlocked = false;
          out.add(
            CefrMilestoneEntry(
              cefrLevel: level,
              completedLessonCount: rawCompleted,
              totalLessons: total,
              status: 'IN_PROGRESS',
            ),
          );
        }
      } else if (!hasLessonsAtOrAboveStart && i == startRank) {
        chainUnlocked = false;
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: 0,
            totalLessons: 0,
            status: 'IN_PROGRESS',
          ),
        );
      } else {
        out.add(
          CefrMilestoneEntry(
            cefrLevel: level,
            completedLessonCount: 0,
            totalLessons: 0,
            status: 'UPCOMING',
          ),
        );
      }
    }
    return out;
  }

  List<CefrMilestoneEntry> _resolveMilestones(Json? progress, int startRank) {
    if (_isSample) {
      return _withComputedStatuses(const [
        ('A1', 3, 12),
        ('A2', 0, 14),
        ('B1', 0, 18),
        ('B2', 0, 13),
        ('C1', 0, 7),
        ('C2', 0, 4),
      ], startRank);
    }
    final List<Json> rawMilestones = learningItems(progress?['milestones']);
    if (rawMilestones.isNotEmpty) {
      final Map<String, Json> byLevel = {
        for (final m in rawMilestones)
          if (m['cefrLevel'] is String) m['cefrLevel'] as String: m,
      };
      return _withComputedStatuses([
        for (final level in _cefrOrder)
          (
            level,
            (byLevel[level]?['completedLessonCount'] as num?)?.toInt() ?? 0,
            (byLevel[level]?['totalLessons'] as num?)?.toInt() ?? 0,
          ),
      ], startRank);
    }
    final List<Json> units = learningItems(progress?['units']);
    final Map<String, int> totals = {for (final l in _cefrOrder) l: 0};
    final Map<String, int> completed = {for (final l in _cefrOrder) l: 0};
    final String fallbackLevel = _cefrOrder[startRank.clamp(0, 5)];
    for (final unit in units) {
      final String? rawLevel = unit['cefrLevel'] as String?;
      final String level = _cefrOrder.contains(rawLevel)
          ? rawLevel!
          : fallbackLevel;
      totals[level] =
          totals[level]! + ((unit['totalLessons'] as num?)?.toInt() ?? 0);
      completed[level] =
          completed[level]! +
          ((unit['completedLessonCount'] as num?)?.toInt() ?? 0);
    }
    return _withComputedStatuses([
      for (final level in _cefrOrder)
        (level, completed[level]!, totals[level]!),
    ], startRank);
  }

  int? _firstIncompleteMilestoneRank(
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    for (final m in milestones) {
      final int rank = GrammarController.cefrRank(m.cefrLevel);
      if (rank < startRank) continue;
      final bool completed =
          m.status == 'COMPLETED' ||
          (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);
      if (m.status == 'IN_PROGRESS' || (m.totalLessons > 0 && !completed)) {
        return rank;
      }
    }
    return null;
  }

  bool _isMilestoneLocked(
    String cefr,
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    final int? firstIncomplete = _firstIncompleteMilestoneRank(
      milestones,
      startRank,
    );
    if (firstIncomplete == null) return false;
    final int rank = GrammarController.cefrRank(cefr);
    return rank > firstIncomplete;
  }

  CefrMilestoneEntry _resolveActiveMilestone(
    List<CefrMilestoneEntry> all,
    int startRank,
  ) {
    final List<CefrMilestoneEntry> fromStart = all
        .where((m) => GrammarController.cefrRank(m.cefrLevel) >= startRank)
        .toList();
    for (final m in fromStart) {
      if (m.totalLessons > 0 && m.completedLessonCount < m.totalLessons) {
        return m;
      }
    }
    final List<CefrMilestoneEntry> populatedFromStart = fromStart
        .where((m) => m.totalLessons > 0)
        .toList();
    if (populatedFromStart.isNotEmpty) {
      return populatedFromStart.last;
    }
    return fromStart.isNotEmpty ? fromStart.first : all.first;
  }

  int _defaultGoalMinutes(Json? progress) {
    final today = progress?['today'] as Map?;
    final prefs = widget.daily?.preferences;
    return ((today?['dailyGoalMinutes'] ??
                    today?['goalMinutes'] ??
                    prefs?['dailyGoalMinutes'] ??
                    prefs?['dailyTargetMinutes'])
                as num?)
            ?.toInt() ??
        15;
  }

  Map<String, int> _resolveKnownActivitiesByDate(
    Json? ext,
    List<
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
    >
    learningEntries,
    List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    ReconciledWritingProgress reconciledWriting,
  ) {
    if (_isSample) return const <String, int>{};

    final counts = <String, int>{};
    final seenIds = <String>{};
    final seenSignatures = <String>{};

    void record(String id, String skillKey, String title, DateTime? dt) {
      if (dt == null) return;
      final dateKey = _isoDate(dt);
      final dateShort = _shortDate(dt);
      final idKey = id.trim();
      final sigKey =
          '${skillKey.toUpperCase()}|${title.trim().toLowerCase()}|$dateShort';
      if (idKey.isNotEmpty && seenIds.contains(idKey)) return;
      if (seenSignatures.contains(sigKey)) return;
      if (idKey.isNotEmpty) seenIds.add(idKey);
      seenSignatures.add(sigKey);
      counts[dateKey] = (counts[dateKey] ?? 0) + 1;
    }

    for (final row in learningItems(ext?['recentActivities'])) {
      final rawDate = row['date'] as String? ?? '';
      final rawSubmitted = row['submittedAt'] as String?;
      final dt =
          _parseVietnamDateTime(rawSubmitted ?? rawDate) ??
          DateTime.tryParse(rawDate);
      final key = (row['skillKey'] as String? ?? 'READING').toUpperCase();
      final title = (row['title'] as String?)?.trim().isNotEmpty == true
          ? (row['title'] as String).trim()
          : progressSkillThemeFor(key).fullName;
      record(row['id']?.toString() ?? '', key, title, dt);
    }

    for (final e in learningEntries) {
      record(e.id, e.kind, e.title, e.submittedAt);
    }

    for (final s in speakingEntries) {
      record(s.id, 'SPEAKING', s.title, s.submittedAt);
    }

    for (final a in reconciledWriting.attempts) {
      final hasRealDate = a.submittedAt.millisecondsSinceEpoch > 0;
      final dt = hasRealDate ? _toVietnamTime(a.submittedAt) : null;
      record('writing:${a.id}', 'WRITING', a.title, dt);
    }

    return counts;
  }

  ({
    List<ProgressDayEntry> days28,
    int leadingSpacers,
    int trailingSpacers,
    int activeDays28,
    int trackedDays28,
    String? firstTrackedDateShort,
  })
  _resolveDays28(
    Json? progress,
    Json? ext,
    Map<String, int> knownActivitiesByDate,
  ) {
    final int fallbackGoal = _defaultGoalMinutes(progress);

    ({
      List<ProgressDayEntry> days28,
      int leadingSpacers,
      int trailingSpacers,
      int activeDays28,
      int trackedDays28,
      String? firstTrackedDateShort,
    })
    summarize(List<ProgressDayEntry> cells, DateTime firstDate) {
      final lead = firstDate.weekday - 1;
      final rem = (lead + cells.length) % 7;
      final trail = rem == 0 ? 0 : 7 - rem;
      final activeCount = cells
          .where((c) => c.hasActivity || c.minutes > 0)
          .length;
      final trackedCount = cells
          .where((c) => c.measured || c.hasActivity || c.minutes > 0)
          .length;
      String? firstTrackedDateShort;
      for (final c in cells) {
        if (c.measured || c.hasActivity || c.minutes > 0) {
          firstTrackedDateShort = c.dateShort;
          break;
        }
      }
      return (
        days28: cells,
        leadingSpacers: lead,
        trailingSpacers: trail,
        activeDays28: activeCount,
        trackedDays28: trackedCount,
        firstTrackedDateShort: firstTrackedDateShort,
      );
    }

    if (_isSample) {
      final today = vietnamNow();
      final DateTime anchor = DateTime(today.year, today.month, today.day);
      const sampleMins = [
        18,
        0,
        22,
        0,
        12,
        20,
        0,
        15,
        20,
        0,
        18,
        25,
        16,
        0,
        16,
        0,
        18,
        20,
        24,
        22,
        18,
        18,
        22,
        12,
        25,
        11,
        32,
        18,
      ];
      const sampleLessons = [
        2,
        0,
        2,
        0,
        1,
        1,
        0,
        1,
        2,
        0,
        2,
        2,
        2,
        0,
        1,
        0,
        2,
        2,
        2,
        2,
        2,
        2,
        2,
        1,
        3,
        1,
        3,
        2,
      ];
      final cells = <ProgressDayEntry>[];
      for (var i = 0; i < 28; i++) {
        final dt = anchor.subtract(Duration(days: 27 - i));
        final mins = sampleMins[i];
        cells.add(
          ProgressDayEntry(
            date: _isoDate(dt),
            weekdayLabel: _weekdayOf(dt),
            dateShort: _shortDate(dt),
            dayNum: dt.day,
            minutes: mins,
            goalMinutes: 15,
            goalMet: mins >= 15,
            lessons: sampleLessons[i],
            measured: true,
            hasActivity: mins > 0,
            isToday: i == 27,
          ),
        );
      }
      final firstDate = anchor.subtract(const Duration(days: 27));
      return summarize(cells, firstDate);
    }

    final rawExtDays = learningItems(ext?['days28']);
    if (rawExtDays.isNotEmpty) {
      final cells = <ProgressDayEntry>[];
      DateTime? firstDate;
      for (var i = 0; i < rawExtDays.length; i++) {
        final d = rawExtDays[i];
        final rawDate = d['date'] as String? ?? '';
        final dt =
            DateTime.tryParse(rawDate) ??
            vietnamNow().subtract(Duration(days: rawExtDays.length - 1 - i));
        firstDate ??= dt;
        final key = _isoDate(dt);
        final secs = (d['activeSeconds'] as num?)?.toInt() ?? 0;
        final mins = secs > 0 ? math.max(1, (secs / 60).round()) : 0;
        final goal = (d['dailyGoalMinutes'] as num?)?.toInt() ?? fallbackGoal;
        final lessons = (d['completedLessonCount'] as num?)?.toInt() ?? 0;
        final int extraCount = knownActivitiesByDate[key] ?? 0;
        final int effectiveLessons = math.max(lessons, extraCount);
        final measured = d['timeMeasured'] != false;
        final goalMet =
            d['goalMet'] == true || (measured && mins >= goal && mins > 0);
        final hasActivity =
            d['hasActivity'] == true ||
            mins > 0 ||
            secs > 0 ||
            effectiveLessons > 0 ||
            goalMet;
        cells.add(
          ProgressDayEntry(
            date: rawDate.isNotEmpty ? rawDate : key,
            weekdayLabel: _weekdayOf(dt),
            dateShort: _shortDate(dt),
            dayNum: dt.day,
            minutes: mins,
            goalMinutes: goal,
            goalMet: goalMet,
            lessons: effectiveLessons,
            measured: measured,
            hasActivity: hasActivity,
            isToday: i == rawExtDays.length - 1,
            activeSeconds: secs,
          ),
        );
      }
      return summarize(cells, firstDate ?? vietnamNow());
    }

    // Fallback: build 28 days anchored at progress['today']['date'] or vietnamNow()
    final rawTodayDate = (progress?['today'] as Map?)?['date'] as String?;
    final parsedAnchor = rawTodayDate != null
        ? DateTime.tryParse(rawTodayDate)
        : null;
    final vn = vietnamNow();
    final anchor = parsedAnchor ?? DateTime(vn.year, vn.month, vn.day);
    final rawLegacyDays = learningItems(progress?['days']);
    final Map<String, Json> byDate = {
      for (final d in rawLegacyDays)
        if (d['date'] is String) d['date'] as String: d,
    };
    String? earliestMeasured;
    for (final d in rawLegacyDays) {
      final date = d['date'] as String?;
      if (date == null) continue;
      if (d['timeMeasured'] == true) {
        if (earliestMeasured == null || date.compareTo(earliestMeasured) < 0) {
          earliestMeasured = date;
        }
      }
    }

    final cells = <ProgressDayEntry>[];
    for (var i = 0; i < 28; i++) {
      final dt = anchor.subtract(Duration(days: 27 - i));
      final key = _isoDate(dt);
      final row = byDate[key];
      final secs = (row?['activeSeconds'] as num?)?.toInt() ?? 0;
      final explicitMins = (row?['activeMinutes'] as num?)?.toInt();
      final mins = explicitMins != null && explicitMins > 0
          ? explicitMins
          : (secs > 0 ? math.max(1, (secs / 60).round()) : (explicitMins ?? 0));
      final goal =
          (row?['dailyGoalMinutes'] as num? ?? row?['goalMinutes'] as num?)
              ?.toInt() ??
          fallbackGoal;
      final lessons = (row?['completedLessonCount'] as num?)?.toInt() ?? 0;
      final int extraCount = knownActivitiesByDate[key] ?? 0;
      final int effectiveLessons = math.max(lessons, extraCount);
      final bool measured = row != null
          ? row['timeMeasured'] != false
          : (earliestMeasured != null && key.compareTo(earliestMeasured) >= 0);
      final bool goalMet =
          row?['goalMet'] == true ||
          row?['metGoal'] == true ||
          (measured && mins >= goal && mins > 0);
      final bool hasActivity =
          mins > 0 || secs > 0 || effectiveLessons > 0 || goalMet;
      cells.add(
        ProgressDayEntry(
          date: key,
          weekdayLabel: _weekdayOf(dt),
          dateShort: _shortDate(dt),
          dayNum: dt.day,
          minutes: mins,
          goalMinutes: goal,
          goalMet: goalMet,
          lessons: effectiveLessons,
          measured: measured,
          hasActivity: hasActivity,
          isToday: i == 27,
          activeSeconds: secs,
        ),
      );
    }
    final firstDate = anchor.subtract(const Duration(days: 27));
    return summarize(cells, firstDate);
  }

  String _formatCycleLabel(String startIso, String endIso, bool isLast) {
    if (isLast) return '7 ngày qua';
    final s = DateTime.tryParse(startIso);
    final e = DateTime.tryParse(endIso);
    if (s == null || e == null) return endIso;
    if (s.month == e.month) {
      return '${_pad2(s.day)}–${_pad2(e.day)}/${_pad2(e.month)}';
    }
    return '${_pad2(s.day)}/${_pad2(s.month)}–${_pad2(e.day)}/${_pad2(e.month)}';
  }

  List<ProgressCycleEntry> _resolveWeeks4(
    List<ProgressDayEntry> days28,
    Json? ext,
  ) {
    final rawWeeks = learningItems(ext?['weeks4']);
    if (!_isSample && rawWeeks.isNotEmpty) {
      return [
        for (var i = 0; i < rawWeeks.length; i++)
          () {
            final w = rawWeeks[i];
            final startDate = w['startDate'] as String? ?? '';
            final endDate = w['endDate'] as String? ?? '';
            final secs = (w['activeSeconds'] as num?)?.toInt() ?? 0;
            final mins = secs > 0 ? math.max(1, (secs / 60).round()) : 0;
            final isLast = i == rawWeeks.length - 1;
            return ProgressCycleEntry(
              key: w['key'] as String? ?? 'W${i + 1}',
              label: _formatCycleLabel(startDate, endDate, isLast),
              rangeLabel: '$startDate–$endDate',
              minutes: mins,
              goalMinutes: (w['goalMinutes'] as num?)?.toInt() ?? 105,
              activeDays: (w['activeDays'] as num?)?.toInt() ?? 0,
              lessons: (w['completedLessonCount'] as num?)?.toInt() ?? 0,
              avgPerDay:
                  (w['avgMinutesPerDay'] as num?)?.toInt() ?? (mins ~/ 7),
            );
          }(),
      ];
    }

    // Group 28 days into 4 consecutive 7-day cycles
    final out = <ProgressCycleEntry>[];
    for (var w = 0; w < 4; w++) {
      final start = w * 7;
      if (start >= days28.length) break;
      final slice = days28.sublist(start, math.min(start + 7, days28.length));
      final mins = slice.fold<int>(0, (s, d) => s + d.minutes);
      final lessons = slice.fold<int>(0, (s, d) => s + d.lessons);
      final activeDays = slice
          .where((d) => d.hasActivity || d.minutes > 0)
          .length;
      final goalPerDay = slice.isNotEmpty ? slice.last.goalMinutes : 15;
      final isLast = w == 3;
      out.add(
        ProgressCycleEntry(
          key: 'W${w + 1}',
          label: _formatCycleLabel(slice.first.date, slice.last.date, isLast),
          rangeLabel: '${slice.first.dateShort}–${slice.last.dateShort}',
          minutes: mins,
          goalMinutes: goalPerDay * 7,
          activeDays: activeDays,
          lessons: lessons,
          avgPerDay: (mins / 7).round(),
        ),
      );
    }
    return out;
  }

  int _resolveAvgMinutes(
    Json? progress,
    List<ProgressDayEntry> days7,
    List<ProgressCycleEntry> weeks4,
  ) {
    if (_isSample) return 20;
    final totals = progress?['totals'] as Map?;
    if (totals?['averageStudyMinutes'] case final num m) return m.toInt();
    if (weeks4.isNotEmpty && weeks4.last.avgPerDay > 0) {
      return weeks4.last.avgPerDay;
    }
    final measured = days7.where((d) => d.measured).toList();
    if (measured.isEmpty) return 0;
    final sum = measured.fold<int>(0, (s, d) => s + d.minutes);
    return (sum / measured.length).round();
  }

  String? _recommendedReadingLabel(Json? reading) {
    if (reading == null) return null;
    final cefr = (reading['cefrLevel'] as String?)?.trim();
    if (cefr == null || cefr.isEmpty) return null;
    String arrow = '';
    if (reading['source'] == 'ADAPTIVE') {
      final previous = reading['previousCefr'] as String?;
      final rawAt = reading['changedAt'] as String?;
      if (previous != null && rawAt != null) {
        final changedAt = DateTime.tryParse(rawAt);
        if (changedAt != null &&
            DateTime.now().difference(changedAt).inDays.abs() <= 7) {
          final cIdx = _cefrOrder.indexOf(cefr);
          final pIdx = _cefrOrder.indexOf(previous);
          if (cIdx >= 0 && pIdx >= 0 && cIdx != pIdx) {
            arrow = cIdx > pIdx ? ' ↑' : ' ↓';
          }
        }
      }
    }
    return '$cefr$arrow';
  }

  ProgressVocabSrs _resolveVocabSrs() {
    if (_isSample) {
      return const ProgressVocabSrs(
        totalWords: 142,
        mastered: 86,
        learning: 38,
        due: 18,
        reviewedWords: 124,
        reviewedLast7: 54,
      );
    }
    final totals = widget.vocabularyController?.summary?['totals'] as Map?;
    final int rawTotal = (totals?['totalWords'] as num?)?.toInt() ?? 0;
    final int rawRemembered =
        (totals?['rememberedWords'] as num?)?.toInt() ?? 0;
    final int total = math.max(rawTotal, rawRemembered);
    final int mastered = rawRemembered.clamp(0, total);
    final int reviewed = (totals?['reviewedWords'] as num?)?.toInt() ?? 0;
    final int rawLearning =
        (totals?['learningWords'] as num?)?.toInt() ??
        math.max(0, reviewed - mastered);
    final int learning = rawLearning.clamp(0, math.max(0, total - mastered));
    final int due =
        ((totals?['dueWords'] as num?)?.toInt() ??
                (total - mastered - learning))
            .clamp(0, math.max(0, total - mastered - learning));
    return ProgressVocabSrs(
      totalWords: total,
      mastered: mastered,
      learning: learning,
      due: due,
      reviewedWords: reviewed,
    );
  }

  DateTime _toVietnamTime(DateTime dt) =>
      dt.toUtc().add(const Duration(hours: 7));

  DateTime? _parseVietnamDateTime(dynamic raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    // Date-only ISO strings (YYYY-MM-DD) already represent Vietnam learning dates.
    if (trimmed.length <= 10 && !trimmed.contains('T')) {
      return DateTime(parsed.year, parsed.month, parsed.day, 12);
    }
    return _toVietnamTime(parsed);
  }

  int? _parseScore100(dynamic raw) {
    if (raw is! num || !raw.isFinite) return null;
    final double value = raw.toDouble();
    if (value < 0) return null;
    if (value > 0 && value < 1.0) {
      return (value * 100).round().clamp(0, 100);
    }
    return value.round().clamp(0, 100);
  }

  int? _nestedOverallScore100(dynamic raw) {
    if (raw is Map) {
      return _parseScore100(raw['overall'] ?? raw['score']);
    }
    return _parseScore100(raw);
  }

  int? _extractSpeakingSubmissionScore(Map? result) {
    if (result == null) return null;
    return _parseScore100(result['overall']) ??
        _nestedOverallScore100(result['pronunciation']) ??
        _nestedOverallScore100(result['content']) ??
        _parseScore100(result['accuracy']) ??
        _parseScore100(result['overallScore']) ??
        _parseScore100(result['pronunciationScore']) ??
        _parseScore100(result['accuracyScore']);
  }

  int? _extractVoiceConversationScore(Map? assessment) {
    if (assessment == null) return null;
    final direct = _parseScore100(assessment['overall']);
    if (direct != null) return direct;
    final pron = _nestedOverallScore100(assessment['pronunciation']);
    final content = _nestedOverallScore100(assessment['content']);
    if (pron != null && content != null) {
      return ((pron + content) / 2).round().clamp(0, 100);
    }
    if (pron != null) return pron;
    if (content != null) return content;
    return _parseScore100(assessment['overallScore']) ??
        _parseScore100(assessment['pronunciationScore']) ??
        _parseScore100(assessment['contentScore']);
  }

  List<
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
  >
  _extractLearningHistoryEntries() {
    final entries =
        <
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
        >[];
    for (final row in _clientLearningHistory) {
      final status = (row['status'] as String?)?.toUpperCase();
      if (status != null && status.isNotEmpty && status != 'COMPLETED') {
        continue;
      }
      final lesson = row['lesson'] as Map?;
      final kind = (lesson?['kind'] as String? ?? '').trim().toUpperCase();
      if (kind.isEmpty) continue;
      final title = (lesson?['title'] as String?)?.trim() ?? '';
      final cefr = (lesson?['cefrLevel'] as String?)?.trim().toUpperCase();
      final result = row['result'] as Map?;
      final correct = (result?['correctCount'] as num?)?.toInt();
      final total =
          (result?['totalQuestions'] as num?)?.toInt() ??
          (lesson?['questionCount'] as num?)?.toInt();
      int? score100;
      if (correct != null && total != null && total > 0) {
        score100 = ((correct * 100) / total).round().clamp(0, 100);
      } else if (result?['scorePercent'] is num) {
        score100 = (result!['scorePercent'] as num).round().clamp(0, 100);
      } else if (result?['scoreRatio'] is num) {
        score100 = ((result!['scoreRatio'] as num) * 100).round().clamp(0, 100);
      }
      entries.add((
        id: row['id']?.toString() ?? '',
        kind: kind,
        title: title.isNotEmpty ? title : progressSkillThemeFor(kind).fullName,
        cefrLevel: cefr != null && cefr.isNotEmpty ? cefr : null,
        correctCount: correct,
        totalQuestions: total,
        score100: score100,
        submittedAt: _parseVietnamDateTime(
          row['submittedAt'] ?? row['updatedAt'],
        ),
      ));
    }
    return entries;
  }

  List<
    ({
      String id,
      String title,
      String? cefrLevel,
      int? score100,
      DateTime? submittedAt,
    })
  >
  _extractSpeakingEntries() {
    final entries =
        <
          ({
            String id,
            String title,
            String? cefrLevel,
            int? score100,
            DateTime? submittedAt,
          })
        >[];
    for (final row in _clientSpeakingHistory) {
      final status = (row['status'] as String?)?.toUpperCase();
      if (status != null && status.isNotEmpty && status != 'SUCCEEDED') {
        continue;
      }
      final snapshot = row['promptSnapshot'] as Map?;
      final rawTitle =
          (snapshot?['title'] as String?)?.trim() ??
          (snapshot?['text'] as String?)?.trim() ??
          (row['text'] as String?)?.trim() ??
          '';
      final cefr = (snapshot?['cefrLevel'] as String?)?.trim().toUpperCase();
      final result = row['result'] as Map?;
      final score = _extractSpeakingSubmissionScore(result);
      entries.add((
        id: 'speaking:${row['id'] ?? ''}',
        title: rawTitle.isNotEmpty ? rawTitle : 'Luyện nói AI',
        cefrLevel: cefr != null && cefr.isNotEmpty ? cefr : null,
        score100: score,
        submittedAt: _parseVietnamDateTime(
          row['completedAt'] ?? row['updatedAt'] ?? row['createdAt'],
        ),
      ));
    }
    for (final row in _clientSpeakingConversations) {
      final status = (row['status'] as String?)?.toUpperCase();
      if (status != null &&
          status.isNotEmpty &&
          status != 'ENDED' &&
          status != 'INTERRUPTED') {
        continue;
      }
      final topic = row['topicSnapshot'] as Map?;
      final rawTitle =
          (topic?['titleVi'] as String?)?.trim() ??
          (topic?['title'] as String?)?.trim() ??
          '';
      final cefr = (topic?['cefrLevel'] as String?)?.trim().toUpperCase();
      final assessment = row['assessment'] as Map?;
      final score = _extractVoiceConversationScore(assessment);
      entries.add((
        id: 'speaking-conv:${row['id'] ?? ''}',
        title: rawTitle.isNotEmpty ? rawTitle : 'Hội thoại AI',
        cefrLevel: cefr != null && cefr.isNotEmpty ? cefr : null,
        score100: score,
        submittedAt: _parseVietnamDateTime(
          row['endedAt'] ?? row['updatedAt'] ?? row['createdAt'],
        ),
      ));
    }
    entries.sort((a, b) {
      final at = a.submittedAt?.millisecondsSinceEpoch ?? 0;
      final bt = b.submittedAt?.millisecondsSinceEpoch ?? 0;
      return bt.compareTo(at);
    });
    return entries;
  }

  ({int? last7Avg, int? prev7Avg, int? cumulativeAvg, int? deltaPercent})
  _resolveScoreSummary(
    Json? progress,
    List<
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
    >
    learningEntries,
  ) {
    if (_isSample) {
      return (last7Avg: 85, prev7Avg: 79, cumulativeAvg: 82, deltaPercent: 6);
    }

    final scoreStats = progress?['scoreStats'] as Map?;
    final int? cumulativeAvg = (scoreStats?['averageScore'] as num?)?.round();
    final int? rawDelta = (scoreStats?['deltaPercent'] as num?)?.round();
    final bool hasServerWeeklyKey =
        scoreStats != null &&
        (scoreStats.containsKey('currentWeekAverage') ||
            scoreStats.containsKey('last7AverageScore') ||
            scoreStats.containsKey('recentAverageScore'));

    int? last7 =
        (scoreStats?['currentWeekAverage'] as num? ??
                scoreStats?['last7AverageScore'] as num? ??
                scoreStats?['recentAverageScore'] as num?)
            ?.round();
    int? prev7 =
        (scoreStats?['previousWeekAverage'] as num? ??
                scoreStats?['prev7AverageScore'] as num?)
            ?.round();

    if (!hasServerWeeklyKey) {
      final rawTodayDate = (progress?['today'] as Map?)?['date'] as String?;
      final parsedAnchor = rawTodayDate != null
          ? DateTime.tryParse(rawTodayDate)
          : null;
      final vn = vietnamNow();
      final anchor = parsedAnchor ?? DateTime(vn.year, vn.month, vn.day);
      final currentStart = anchor.subtract(const Duration(days: 6));
      final prevStart = anchor.subtract(const Duration(days: 13));

      final currentScores = <int>[];
      final prevScores = <int>[];
      for (final item in learningEntries) {
        if (item.score100 == null || item.submittedAt == null) continue;
        final d = DateTime(
          item.submittedAt!.year,
          item.submittedAt!.month,
          item.submittedAt!.day,
        );
        if (!d.isBefore(currentStart) && !d.isAfter(anchor)) {
          currentScores.add(item.score100!);
        } else if (!d.isBefore(prevStart) && d.isBefore(currentStart)) {
          prevScores.add(item.score100!);
        }
      }
      if (currentScores.isNotEmpty) {
        last7 =
            (currentScores.fold<int>(0, (s, v) => s + v) / currentScores.length)
                .round()
                .clamp(0, 100);
      }
      if (prevScores.isNotEmpty) {
        prev7 = (prevScores.fold<int>(0, (s, v) => s + v) / prevScores.length)
            .round()
            .clamp(0, 100);
      }

      // Backward compatibility for minimal unit-test stubs that only pass
      // `{averageScore, deltaPercent}` without weekly keys.
      if (last7 == null &&
          prev7 == null &&
          cumulativeAvg != null &&
          rawDelta != null) {
        final impliedPrev = cumulativeAvg - rawDelta;
        if (impliedPrev >= 0 && impliedPrev <= 100) {
          last7 = cumulativeAvg;
          prev7 = impliedPrev;
        }
      }
    }

    final int? effectiveDelta = (last7 != null && prev7 != null)
        ? (last7 - prev7)
        : null;
    return (
      last7Avg: last7,
      prev7Avg: prev7,
      cumulativeAvg: cumulativeAvg,
      deltaPercent: effectiveDelta,
    );
  }

  List<ProgressSkillStat> _resolveSkills({
    required Json? progress,
    required Json? ext,
    required String activeCefr,
    required String targetCefr,
    required String? recommendedReadingCefr,
    required String? readingAdaptiveLabel,
    required ProgressVocabSrs vocab,
    required List<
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
    >
    learningEntries,
    required List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    required ReconciledWritingProgress reconciledWriting,
  }) {
    final int targetScore = _targetScoreFor(targetCefr);
    if (_isSample) {
      return [
        ProgressSkillStat(
          skillKey: 'READING',
          score: 88,
          targetScore: targetScore,
          cefr: 'B2',
          attemptsCount: 9,
          adaptiveLabel: 'B2 ↑',
          ctaLabel: 'Luyện Đọc B2',
        ),
        ProgressSkillStat(
          skillKey: 'LISTENING',
          score: 66,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 4,
          ctaLabel: 'Luyện Nghe $activeCefr',
        ),
        ProgressSkillStat(
          skillKey: 'GRAMMAR',
          score: 79,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 7,
          ctaLabel: 'Ôn Ngữ pháp',
        ),
        ProgressSkillStat(
          skillKey: 'VOCABULARY',
          score: vocab.masteryPercent,
          targetScore: targetScore,
          cefr: null,
          attemptsCount: vocab.totalWords,
          countLabel: '${vocab.mastered}/${vocab.totalWords} từ',
          ctaLabel: 'Ôn 18 từ',
        ),
        ProgressSkillStat(
          skillKey: 'WRITING',
          score: 76,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 4,
          ctaLabel: 'Luyện Viết AI',
        ),
        ProgressSkillStat(
          skillKey: 'SPEAKING',
          score: 72,
          targetScore: targetScore,
          cefr: activeCefr,
          attemptsCount: 5,
          ctaLabel: 'Luyện Nói AI',
        ),
      ];
    }

    final rawStats = ext?['skillStats'] as Map?;
    final latestByKind = <String, Json>{
      for (final row in learningItems(progress?['latestResults']))
        if (row['kind'] is String)
          (row['kind'] as String).trim().toUpperCase(): row,
    };
    const order = [
      'READING',
      'LISTENING',
      'GRAMMAR',
      'VOCABULARY',
      'WRITING',
      'SPEAKING',
    ];

    String ctaFor(
      String key,
      bool hasData,
      bool practicedNoScore,
      String? cefr,
    ) {
      final String lvl = cefr ?? activeCefr;
      return switch (key) {
        'READING' => 'Luyện Đọc $lvl',
        'LISTENING' => 'Luyện Nghe $lvl',
        'GRAMMAR' =>
          (hasData || practicedNoScore) ? 'Ôn Ngữ pháp' : 'Học Ngữ pháp',
        'VOCABULARY' => vocab.due > 0 ? 'Ôn ${vocab.due} từ' : 'Ôn từ vựng',
        'WRITING' => hasData ? 'Luyện Viết AI' : 'Thử Viết AI',
        'SPEAKING' =>
          (hasData || practicedNoScore) ? 'Luyện Nói AI' : 'Thử Nói AI',
        _ => 'Luyện tập',
      };
    }

    return [
      for (final key in order)
        () {
          final entry = rawStats?[key] as Map?;
          int attempts = (entry?['attemptsCount'] as num?)?.toInt() ?? 0;
          int? score = (entry?['averageScore'] as num?)?.round();
          String? countLabel;

          if ((key == 'READING' ||
                  key == 'LISTENING' ||
                  key == 'GRAMMAR' ||
                  key == 'VOCABULARY') &&
              (attempts == 0 || score == null)) {
            final matching = learningEntries
                .where((e) => e.kind == key)
                .toList(growable: false);
            if (matching.isNotEmpty) {
              attempts = math.max(attempts, matching.length);
              final scored = matching
                  .where((e) => e.score100 != null)
                  .toList(growable: false);
              if (scored.isNotEmpty && score == null) {
                score =
                    (scored.fold<int>(0, (s, e) => s + e.score100!) /
                            scored.length)
                        .round()
                        .clamp(0, 100);
              }
            }

            if (attempts == 0 || score == null) {
              final latest = latestByKind[key];
              if (latest != null) {
                final ratio = (latest['scoreRatio'] as num?)?.toDouble();
                final correct = (latest['correctCount'] as num?)?.toInt();
                final total = (latest['totalQuestions'] as num?)?.toInt();
                int? latestScore;
                if (ratio != null && ratio.isFinite) {
                  latestScore = (ratio * 100).round().clamp(0, 100);
                } else if (correct != null && total != null && total > 0) {
                  latestScore = ((correct * 100) / total).round().clamp(0, 100);
                }
                if (latestScore != null) {
                  attempts = math.max(attempts, 1);
                  score ??= latestScore;
                }
              }
            }
          }

          if (key == 'GRAMMAR' && widget.grammarController != null) {
            final completedGrammar = widget.grammarController!.levels.fold<int>(
              0,
              (sum, lvl) => sum + (lvl.completedCount ?? 0),
            );
            if (completedGrammar > attempts && score != null) {
              attempts = completedGrammar;
            }
          }

          if (key == 'VOCABULARY' &&
              vocab.totalWords > 0 &&
              (vocab.mastered > 0 || vocab.reviewedWords > 0)) {
            attempts = math.max(1, vocab.totalWords);
            score = vocab.masteryPercent;
            countLabel = '${vocab.mastered}/${vocab.totalWords} từ';
          }

          if (key == 'SPEAKING' && (attempts == 0 || score == null)) {
            if (speakingEntries.isNotEmpty) {
              attempts = math.max(attempts, speakingEntries.length);
              final scored = speakingEntries
                  .where((e) => e.score100 != null)
                  .toList(growable: false);
              if (scored.isNotEmpty && score == null) {
                score =
                    (scored.fold<int>(0, (s, e) => s + e.score100!) /
                            scored.length)
                        .round()
                        .clamp(0, 100);
              }
            }
          }

          if (key == 'WRITING' &&
              reconciledWriting.completedTopics.isNotEmpty) {
            // Reconcile 1-to-1 with WritingHistoryPage: count distinct completed
            // topics and compute average using each topic's latest `overallScore`.
            final completedTopics = reconciledWriting.completedTopics;
            attempts = completedTopics.length;
            score ??=
                (completedTopics.fold<int>(0, (s, t) => s + t.score100) /
                        completedTopics.length)
                    .round()
                    .clamp(0, 100);
          }

          if (attempts <= 0) {
            score = null;
          } else if (score != null) {
            score = score.clamp(0, 100);
          }

          if (key == 'SPEAKING' && attempts > 0 && score == null) {
            countLabel = '$attempts phiên';
          }

          final String? effectiveCefr = switch (key) {
            'READING' => recommendedReadingCefr ?? activeCefr,
            'LISTENING' || 'GRAMMAR' || 'WRITING' || 'SPEAKING' => activeCefr,
            'VOCABULARY' => null,
            _ => activeCefr,
          };

          final bool hasData = attempts > 0 && score != null;
          final bool practicedNoScore = attempts > 0 && score == null;
          return ProgressSkillStat(
            skillKey: key,
            score: score,
            targetScore: targetScore,
            cefr: effectiveCefr,
            attemptsCount: attempts,
            countLabel: countLabel,
            adaptiveLabel: key == 'READING' ? readingAdaptiveLabel : null,
            ctaLabel: ctaFor(key, hasData, practicedNoScore, effectiveCefr),
          );
        }(),
    ];
  }

  Map<String, List<ProgressTrendPoint>> _resolveTrendBySkill(
    Json? ext,
    List<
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
    >
    learningEntries,
    List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    ReconciledWritingProgress reconciledWriting,
  ) {
    if (_isSample) {
      return const {
        'READING': [
          ProgressTrendPoint(
            id: 's-r1',
            title: 'Văn phòng xanh',
            score: 76,
            rawDisplay: '15/20 câu',
            dateShort: '14/11',
            weekdayLabel: 'T7',
          ),
          ProgressTrendPoint(
            id: 's-r2',
            title: 'Xe đạp đô thị',
            score: 80,
            rawDisplay: '16/20 câu',
            dateShort: '20/11',
            weekdayLabel: 'T6',
          ),
          ProgressTrendPoint(
            id: 's-r3',
            title: 'Cai nghiện số',
            score: 82,
            rawDisplay: '16/20 câu',
            dateShort: '26/11',
            weekdayLabel: 'T5',
          ),
          ProgressTrendPoint(
            id: 's-r4',
            title: 'Du lịch bền vững',
            score: 85,
            rawDisplay: '17/20 câu',
            dateShort: '01/12',
            weekdayLabel: 'T3',
          ),
          ProgressTrendPoint(
            id: 's-r5',
            title: 'Làm việc từ xa',
            score: 88,
            rawDisplay: '9/10 câu',
            dateShort: '03/12',
            weekdayLabel: 'T5',
          ),
        ],
        'GRAMMAR': [
          ProgressTrendPoint(
            id: 's-g1',
            title: 'Mệnh đề quan hệ',
            score: 72,
            rawDisplay: '7/10 câu',
            dateShort: '16/11',
            weekdayLabel: 'T2',
          ),
          ProgressTrendPoint(
            id: 's-g2',
            title: 'Câu bị động cơ bản',
            score: 76,
            rawDisplay: '8/10 câu',
            dateShort: '22/11',
            weekdayLabel: 'CN',
          ),
          ProgressTrendPoint(
            id: 's-g3',
            title: 'Điều kiện loại 2',
            score: 78,
            rawDisplay: '8/10 câu',
            dateShort: '28/11',
            weekdayLabel: 'T7',
          ),
          ProgressTrendPoint(
            id: 's-g4',
            title: 'Thì HT hoàn thành',
            score: 84,
            rawDisplay: '10/12 câu',
            dateShort: '02/12',
            weekdayLabel: 'T4',
          ),
        ],
        'LISTENING': [
          ProgressTrendPoint(
            id: 's-l1',
            title: 'Thông báo sân bay',
            score: 62,
            rawDisplay: '6/10 câu',
            dateShort: '15/11',
            weekdayLabel: 'CN',
          ),
          ProgressTrendPoint(
            id: 's-l2',
            title: 'Đặt lịch bác sĩ',
            score: 65,
            rawDisplay: '13/20 câu',
            dateShort: '21/11',
            weekdayLabel: 'T7',
          ),
          ProgressTrendPoint(
            id: 's-l3',
            title: 'Giao thông đô thị',
            score: 74,
            rawDisplay: '7/10 câu',
            dateShort: '27/11',
            weekdayLabel: 'T6',
          ),
        ],
        'VOCABULARY': [
          ProgressTrendPoint(
            id: 's-v1',
            title: 'Từ vựng Giao tiếp',
            score: 60,
            rawDisplay: '6/10 từ',
            dateShort: '18/11',
            weekdayLabel: 'T4',
          ),
          ProgressTrendPoint(
            id: 's-v2',
            title: 'Từ vựng Công sở',
            score: 75,
            rawDisplay: '9/12 từ',
            dateShort: '25/11',
            weekdayLabel: 'T4',
          ),
          ProgressTrendPoint(
            id: 's-v3',
            title: 'Từ vựng Du lịch',
            score: 85,
            rawDisplay: '17/20 từ',
            dateShort: '02/12',
            weekdayLabel: 'T4',
          ),
        ],
        'WRITING': [
          ProgressTrendPoint(
            id: 's-w1',
            title: 'Kỳ nghỉ cuối tuần',
            score: 70,
            rawDisplay: '7.0/10 AI',
            dateShort: '13/11',
            weekdayLabel: 'T6',
          ),
          ProgressTrendPoint(
            id: 's-w2',
            title: 'Review quán ăn',
            score: 74,
            rawDisplay: '7.4/10 AI',
            dateShort: '19/11',
            weekdayLabel: 'T5',
          ),
          ProgressTrendPoint(
            id: 's-w3',
            title: 'Email nghỉ phép',
            score: 82,
            rawDisplay: '8.2/10 AI',
            dateShort: '30/11',
            weekdayLabel: 'T2',
          ),
        ],
        'SPEAKING': [
          ProgressTrendPoint(
            id: 's-s1',
            title: 'Đặt phòng nghỉ',
            score: 68,
            rawDisplay: '6.8/10 AI',
            dateShort: '12/11',
            weekdayLabel: 'T5',
          ),
          ProgressTrendPoint(
            id: 's-s2',
            title: 'Giới thiệu dự án',
            score: 73,
            rawDisplay: '7.3/10 AI',
            dateShort: '24/11',
            weekdayLabel: 'T3',
          ),
          ProgressTrendPoint(
            id: 's-s3',
            title: 'Hội thoại cà phê',
            score: 76,
            rawDisplay: '7.6/10 AI',
            dateShort: '29/11',
            weekdayLabel: 'CN',
          ),
        ],
      };
    }

    final rawMap = ext?['trendBySkill'] as Map?;
    final result = <String, List<ProgressTrendPoint>>{};
    if (rawMap != null) {
      for (final key in const [
        'READING',
        'GRAMMAR',
        'LISTENING',
        'VOCABULARY',
        'WRITING',
        'SPEAKING',
      ]) {
        final rows = learningItems(rawMap[key]);
        result[key] = [
          for (final row in rows)
            () {
              final rawDate = row['date'] as String? ?? '';
              final dt = DateTime.tryParse(rawDate);
              return ProgressTrendPoint(
                id: row['id']?.toString() ?? '',
                title: (row['title'] as String?)?.trim().isNotEmpty == true
                    ? (row['title'] as String).trim()
                    : progressSkillThemeFor(key).fullName,
                score: ((row['score'] as num?)?.round() ?? 0).clamp(0, 100),
                rawDisplay: (row['rawDisplay'] as String?)?.trim() ?? '',
                dateShort: dt != null ? _shortDate(dt) : rawDate,
                weekdayLabel: dt != null ? _weekdayOf(dt) : '',
                cefrLevel: row['cefrLevel'] as String?,
              );
            }(),
        ];
      }
    }

    // Fallback trends for Reading / Grammar / Listening / Vocabulary from /learning/history
    for (final kind in const [
      'READING',
      'GRAMMAR',
      'LISTENING',
      'VOCABULARY',
    ]) {
      if ((result[kind] ?? const []).isNotEmpty) continue;
      final matched = learningEntries
          .where((e) => e.kind == kind && e.score100 != null)
          .take(6)
          .toList()
          .reversed
          .toList();
      if (matched.isNotEmpty) {
        result[kind] = [
          for (final m in matched)
            ProgressTrendPoint(
              id: m.id,
              title: m.title,
              score: m.score100!,
              rawDisplay: (m.correctCount != null && m.totalQuestions != null)
                  ? '${m.correctCount}/${m.totalQuestions} câu'
                  : '',
              dateShort: m.submittedAt != null
                  ? _shortDate(m.submittedAt!)
                  : '',
              weekdayLabel: m.submittedAt != null
                  ? _weekdayOf(m.submittedAt!)
                  : '',
              cefrLevel: m.cefrLevel,
            ),
        ];
      }
    }

    // Fallback trend for Vocabulary from recentActivities if trendBySkill lacked VOCABULARY
    if ((result['VOCABULARY'] ?? const []).isEmpty) {
      final vocabRows = learningItems(ext?['recentActivities'])
          .where(
            (r) =>
                (r['skillKey'] as String? ?? '').trim().toUpperCase() ==
                'VOCABULARY',
          )
          .toList(growable: false);
      final parsedVocab = <ProgressTrendPoint>[];
      for (final row in vocabRows) {
        final scoreText = (row['scoreText'] as String? ?? '').trim();
        int? score100;
        String rawDisplay = '';
        final frac = RegExp(r'^(\d+)\s*/\s*(\d+)$').firstMatch(scoreText);
        final pct = RegExp(r'^(\d+)%$').firstMatch(scoreText);
        if (frac != null) {
          final done = int.tryParse(frac.group(1)!) ?? 0;
          final total = int.tryParse(frac.group(2)!) ?? 0;
          if (total > 0) {
            score100 = ((done * 100) / total).round().clamp(0, 100);
            rawDisplay = '$done/$total từ';
          }
        } else if (pct != null) {
          score100 = (int.tryParse(pct.group(1)!) ?? 0).clamp(0, 100);
          rawDisplay = '$score100%';
        }
        if (score100 == null) continue;
        final rawDate = row['date'] as String? ?? '';
        final dt =
            _parseVietnamDateTime(row['submittedAt'] ?? rawDate) ??
            DateTime.tryParse(rawDate);
        parsedVocab.add(
          ProgressTrendPoint(
            id: row['id']?.toString() ?? '',
            title: (row['title'] as String?)?.trim().isNotEmpty == true
                ? (row['title'] as String).trim()
                : 'Ôn tập từ vựng',
            score: score100,
            rawDisplay: rawDisplay,
            dateShort: dt != null ? _shortDate(dt) : rawDate,
            weekdayLabel: dt != null ? _weekdayOf(dt) : '',
            cefrLevel: row['cefrLevel'] as String?,
          ),
        );
        if (parsedVocab.length >= 6) break;
      }
      if (parsedVocab.isNotEmpty) {
        result['VOCABULARY'] = parsedVocab.reversed.toList(growable: false);
      }
    }

    // Fallback trend for Speaking
    if ((result['SPEAKING'] ?? const []).isEmpty) {
      final matched = speakingEntries
          .where((e) => e.score100 != null)
          .take(6)
          .toList()
          .reversed
          .toList();
      if (matched.isNotEmpty) {
        result['SPEAKING'] = [
          for (final s in matched)
            ProgressTrendPoint(
              id: s.id,
              title: s.title,
              score: s.score100!,
              rawDisplay: '${s.score100}% AI',
              dateShort: s.submittedAt != null
                  ? _shortDate(s.submittedAt!)
                  : '',
              weekdayLabel: s.submittedAt != null
                  ? _weekdayOf(s.submittedAt!)
                  : '',
              cefrLevel: s.cefrLevel,
            ),
        ];
      }
    }

    // Reconciled local Writing trend using `overallScore` & real topic titles
    if ((result['WRITING'] ?? const []).isEmpty &&
        reconciledWriting.attempts.isNotEmpty) {
      final chronological = reconciledWriting.attempts
          .take(6)
          .toList()
          .reversed;
      result['WRITING'] = [
        for (final a in chronological)
          () {
            final hasRealDate = a.submittedAt.millisecondsSinceEpoch > 0;
            final dt = hasRealDate ? _toVietnamTime(a.submittedAt) : null;
            return ProgressTrendPoint(
              id: a.id,
              title: a.title,
              score: a.score100,
              rawDisplay: '${a.score10.toStringAsFixed(1)}/10 AI',
              dateShort: dt != null ? _shortDate(dt) : 'Gần đây',
              weekdayLabel: dt != null ? _weekdayOf(dt) : '',
              cefrLevel: a.cefrLevel,
            );
          }(),
      ];
    }

    return result;
  }

  Map<String, CefrMilestoneSkillBreakdown> _resolveMilestoneSkillCounts(
    Json? ext,
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    if (_isSample) {
      return const {
        'A1': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 1, total: 5),
          listening: CefrSkillCount(done: 1, total: 3),
          reading: CefrSkillCount(done: 1, total: 4),
        ),
        'A2': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 6),
          listening: CefrSkillCount(done: 0, total: 4),
          reading: CefrSkillCount(done: 0, total: 4),
        ),
        'B1': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 7),
          listening: CefrSkillCount(done: 0, total: 5),
          reading: CefrSkillCount(done: 0, total: 6),
        ),
        'B2': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 5),
          listening: CefrSkillCount(done: 0, total: 4),
          reading: CefrSkillCount(done: 0, total: 4),
        ),
        'C1': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 3),
          listening: CefrSkillCount(done: 0, total: 2),
          reading: CefrSkillCount(done: 0, total: 2),
        ),
        'C2': CefrMilestoneSkillBreakdown(
          grammar: CefrSkillCount(done: 0, total: 2),
          listening: CefrSkillCount(done: 0, total: 1),
          reading: CefrSkillCount(done: 0, total: 1),
        ),
      };
    }

    final raw = ext?['milestoneSkillCounts'] as Map?;
    if (raw == null || raw.isEmpty) return const {};
    final out = <String, CefrMilestoneSkillBreakdown>{};
    for (final level in _cefrOrder) {
      final bucket = raw[level] as Map?;
      if (bucket == null) continue;
      final bool locked = _isMilestoneLocked(level, milestones, startRank);
      CefrSkillCount readSkill(String k) {
        final m = bucket[k] as Map?;
        return CefrSkillCount(
          done: locked ? 0 : ((m?['done'] as num?)?.toInt() ?? 0),
          total: (m?['total'] as num?)?.toInt() ?? 0,
        );
      }

      out[level] = CefrMilestoneSkillBreakdown(
        grammar: readSkill('GRAMMAR'),
        listening: readSkill('LISTENING'),
        reading: readSkill('READING'),
      );
    }
    return out;
  }

  List<ProgressActivityItem> _resolveRecentActivities(
    Json? progress,
    Json? ext,
    List<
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
    >
    learningEntries,
    List<
      ({
        String id,
        String title,
        String? cefrLevel,
        int? score100,
        DateTime? submittedAt,
      })
    >
    speakingEntries,
    ReconciledWritingProgress reconciledWriting,
  ) {
    if (_isSample) {
      return const [
        ProgressActivityItem(
          id: 'sample-1',
          skillKey: 'READING',
          title: 'Hội thoại chào hỏi',
          dateShort: '03/12',
          scoreText: '88%',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-2',
          skillKey: 'VOCABULARY',
          title: 'Bộ từ Công việc',
          dateShort: '03/12',
          scoreText: '14/15',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-3',
          skillKey: 'GRAMMAR',
          title: 'Đại từ & To Be',
          dateShort: '02/12',
          scoreText: '84%',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-4',
          skillKey: 'WRITING',
          title: 'Email nghỉ phép',
          dateShort: '30/11',
          scoreText: '8.2',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-5',
          skillKey: 'SPEAKING',
          title: 'Hội thoại cà phê',
          dateShort: '29/11',
          scoreText: '76%',
          cefrLevel: 'A1',
        ),
        ProgressActivityItem(
          id: 'sample-6',
          skillKey: 'LISTENING',
          title: 'Chào hỏi cơ bản',
          dateShort: '27/11',
          scoreText: '74%',
          cefrLevel: 'A1',
        ),
      ];
    }

    final merged = <({int sortMs, int order, ProgressActivityItem item})>[];
    final seenIds = <String>{};
    final seenSignatures = <String>{};
    var orderCounter = 0;

    void addCandidate(ProgressActivityItem item, DateTime? sortDt) {
      final idKey = item.id.trim();
      final sigKey =
          '${item.skillKey.toUpperCase()}|${item.title.trim().toLowerCase()}|${item.dateShort.trim()}';
      if (idKey.isNotEmpty && seenIds.contains(idKey)) return;
      if (seenSignatures.contains(sigKey)) return;
      if (idKey.isNotEmpty) seenIds.add(idKey);
      seenSignatures.add(sigKey);
      merged.add((
        sortMs: sortDt?.millisecondsSinceEpoch ?? 0,
        order: orderCounter++,
        item: item,
      ));
    }

    final extRows = learningItems(ext?['recentActivities']);
    for (final row in extRows) {
      final rawDate = row['date'] as String? ?? '';
      final rawSubmitted = row['submittedAt'] as String?;
      final dt = _parseVietnamDateTime(rawSubmitted ?? rawDate);
      final dateOnly = DateTime.tryParse(rawDate);
      final key = (row['skillKey'] as String? ?? 'READING').toUpperCase();
      addCandidate(
        ProgressActivityItem(
          id: row['id']?.toString() ?? '',
          skillKey: key,
          title: (row['title'] as String?)?.trim().isNotEmpty == true
              ? (row['title'] as String).trim()
              : progressSkillThemeFor(key).fullName,
          dateShort: dateOnly != null
              ? _shortDate(dateOnly)
              : (dt != null ? _shortDate(dt) : rawDate),
          scoreText: (row['scoreText'] as String?)?.trim() ?? '',
          cefrLevel: (row['cefrLevel'] as String?)?.trim(),
          timestamp: dt,
        ),
        dt,
      );
    }

    // Client fallback: /learning/history completed lessons (Reading/Listening/Grammar/Vocab)
    for (final e in learningEntries) {
      final scoreText =
          (e.correctCount != null &&
              e.totalQuestions != null &&
              e.totalQuestions! > 0)
          ? '${e.correctCount}/${e.totalQuestions}'
          : (e.score100 != null ? '${e.score100}%' : 'Hoàn thành');
      addCandidate(
        ProgressActivityItem(
          id: e.id,
          skillKey: e.kind,
          title: e.title,
          dateShort: e.submittedAt != null ? _shortDate(e.submittedAt!) : '',
          scoreText: scoreText,
          cefrLevel: e.cefrLevel,
          timestamp: e.submittedAt,
        ),
        e.submittedAt,
      );
    }

    // Immediate fallback from GET /learning/progress['latestResults'] before /learning/history arrives
    for (final row in learningItems(progress?['latestResults'])) {
      final kind = (row['kind'] as String? ?? '').trim().toUpperCase();
      if (kind.isEmpty) continue;
      final dt = _parseVietnamDateTime(row['submittedAt']);
      final correct = (row['correctCount'] as num?)?.toInt();
      final total = (row['totalQuestions'] as num?)?.toInt();
      final ratio = (row['scoreRatio'] as num?)?.toDouble();
      final scoreText = (correct != null && total != null && total > 0)
          ? '$correct/$total'
          : (ratio != null ? '${(ratio * 100).round().clamp(0, 100)}%' : '');
      final rawTitle = (row['lessonTitle'] as String?)?.trim() ?? '';
      addCandidate(
        ProgressActivityItem(
          id: 'latest-$kind',
          skillKey: kind,
          title: rawTitle.isNotEmpty
              ? rawTitle
              : progressSkillThemeFor(kind).fullName,
          dateShort: dt != null ? _shortDate(dt) : '',
          scoreText: scoreText,
          timestamp: dt,
        ),
        dt,
      );
    }

    // Client fallback: Speaking history & conversations
    for (final s in speakingEntries) {
      addCandidate(
        ProgressActivityItem(
          id: s.id,
          skillKey: 'SPEAKING',
          title: s.title,
          dateShort: s.submittedAt != null ? _shortDate(s.submittedAt!) : '',
          scoreText: s.score100 != null ? '${s.score100}%' : 'Hoàn thành',
          cefrLevel: s.cefrLevel,
          timestamp: s.submittedAt,
        ),
        s.submittedAt,
      );
    }

    // Local reconciled Writing submissions (with real overallScore & Vietnamese titles)
    for (final a in reconciledWriting.attempts) {
      final hasRealDate = a.submittedAt.millisecondsSinceEpoch > 0;
      final dt = hasRealDate ? _toVietnamTime(a.submittedAt) : null;
      addCandidate(
        ProgressActivityItem(
          id: 'writing:${a.id}',
          skillKey: 'WRITING',
          title: a.title,
          dateShort: dt != null ? _shortDate(dt) : 'Gần đây',
          scoreText: '${a.score10.toStringAsFixed(1)}/10',
          cefrLevel: a.cefrLevel,
          timestamp: dt,
        ),
        dt,
      );
    }

    if (extRows.isEmpty || merged.length > extRows.length) {
      merged.sort((a, b) {
        final cmp = b.sortMs.compareTo(a.sortMs);
        return cmp != 0 ? cmp : a.order.compareTo(b.order);
      });
    }
    return [for (final entry in merged) entry.item];
  }

  void _openMilestoneDetail({
    required String cefr,
    required String startCefr,
    String? initialSkill,
    bool isMilestoneLocked = false,
    String? unlockRequirementCefr,
  }) {
    showCefrMilestoneDetailSheet(
      context: context,
      milestoneCefr: cefr,
      placementCefr: startCefr,
      learningController: widget.learning,
      grammarController: widget.grammarController,
      dailyController: widget.daily,
      vocabularyController: widget.vocabularyController,
      speakingController: widget.speakingController,
      writingService: widget.writingService,
      model: widget.model,
      onOpenVocabularyDeck: widget.onOpenVocabularyDeck,
      speakingPracticePageBuilder: widget.speakingPracticePageBuilder,
      initialSkill: initialSkill,
      isMilestoneLocked: isMilestoneLocked,
      unlockRequirementCefr: unlockRequirementCefr,
      onOpenLevelUp: cefr == startCefr ? widget.onOpenLevelUp : null,
      levelUpOverview: cefr == startCefr ? widget.levelUpOverview : null,
    );
  }

  void _handlePracticeSkill(
    String skillKey,
    String? skillCefr,
    String activeCefr,
    String startCefr,
  ) {
    if (widget.onOpenSkillPracticeWithLevel != null) {
      widget.onOpenSkillPracticeWithLevel!(skillKey, skillCefr);
      return;
    }
    if (widget.onOpenSkillPractice != null) {
      widget.onOpenSkillPractice!(skillKey);
      return;
    }
    if (skillKey == 'VOCABULARY' && widget.onReviewVocabulary != null) {
      widget.onReviewVocabulary!();
      return;
    }
    _openMilestoneDetail(
      cefr: skillCefr ?? activeCefr,
      startCefr: startCefr,
      initialSkill: skillKey,
    );
  }

  bool _isPlanItemCompleted(Json item) {
    if (item['completed'] == true) return true;
    final status = (item['status'] as String?)?.trim().toUpperCase();
    if (status == 'COMPLETED_TODAY' || status == 'COMPLETED') return true;
    final state = (item['state'] as String?)?.trim().toUpperCase();
    if (state == 'COMPLETED_TODAY' || state == 'COMPLETED') return true;
    return false;
  }

  String _suggestedSubtitle(String skillKey, {int? minutes, String? fallback}) {
    final skillName = progressSkillThemeFor(skillKey).fullName;
    if (minutes != null && minutes > 0) {
      return '$skillName · $minutes phút';
    }
    if (fallback != null && fallback.trim().isNotEmpty) {
      return '$skillName · ${fallback.trim()}';
    }
    return skillName;
  }

  WritingPracticeItem? _resolveWritingItemForPlan({
    String? lessonId,
    String? externalId,
    String? rawTitle,
    String? hintCefr,
  }) {
    return WritingPracticeItem.resolveMatchingItem(
      itemId: lessonId,
      externalId: externalId,
      rawTitleOrPrompt: rawTitle,
      cefrLevel: hintCefr,
      candidates: _fetchedWritingItems,
    );
  }

  String? _resolvePlanItemCefr(Json item) {
    final explicit = (item['cefrLevel'] as String?)?.trim().toUpperCase();
    if (explicit != null && _cefrOrder.contains(explicit)) return explicit;
    final kind = (item['kind'] as String? ?? '').trim().toUpperCase();
    final rawLessonId =
        (item['lessonId'] as String?)?.trim() ??
        (item['id'] as String?)?.trim();
    final rawTitle = (item['title'] as String?)?.trim() ?? '';
    if (kind == 'WRITING') {
      final matched = _resolveWritingItemForPlan(
        lessonId: rawLessonId,
        externalId: (item['externalId'] as String?)?.trim(),
        rawTitle: rawTitle,
      );
      final matchedCefr = matched?.cefrLevel.trim().toUpperCase();
      if (matchedCefr != null && _cefrOrder.contains(matchedCefr)) {
        return matchedCefr;
      }
    }
    if (rawLessonId != null && rawLessonId.isNotEmpty) {
      final lessons = widget.learning?.lessons ?? const <LearningLesson>[];
      final matchedLesson = lessons
          .where((l) => l.id.trim() == rawLessonId)
          .firstOrNull;
      final matchedCefr = matchedLesson?.cefrLevel?.trim().toUpperCase();
      if (matchedCefr != null && _cefrOrder.contains(matchedCefr)) {
        return matchedCefr;
      }
    }
    return null;
  }

  ProgressSuggestedLesson _suggestedFromPlanItem(Json item, String level) {
    final kind = (item['kind'] as String? ?? 'READING').trim().toUpperCase();
    final skillKey = kind.isNotEmpty ? kind : 'READING';
    String title = (item['title'] as String?)?.trim() ?? '';
    final mins = (item['estimatedMinutes'] as num?)?.toInt();
    String? rawLessonId =
        (item['lessonId'] as String?)?.trim() ??
        (item['id'] as String?)?.trim();
    String? rawExternalId = (item['externalId'] as String?)?.trim();
    String? rawGrammarCode = (item['grammarTopicCode'] as String?)?.trim();

    if (skillKey == 'WRITING') {
      final matched = _resolveWritingItemForPlan(
        lessonId: rawLessonId,
        externalId: rawExternalId,
        rawTitle: title,
        hintCefr: level,
      );
      if (matched != null) {
        title = matched.displayTitle;
        if (rawLessonId == null || rawLessonId.isEmpty) {
          rawLessonId = matched.id;
        }
        final ext = matched.externalId?.trim();
        rawExternalId = (ext != null && ext.isNotEmpty) ? ext : matched.id;
      }
    } else if (rawLessonId != null && rawLessonId.isNotEmpty) {
      final lessons = widget.learning?.lessons ?? const <LearningLesson>[];
      final matchedLesson = lessons
          .where((l) => l.id.trim() == rawLessonId)
          .firstOrNull;
      if (matchedLesson != null) {
        if (matchedLesson.title.trim().isNotEmpty) {
          title = matchedLesson.title.trim();
        }
        final gc = matchedLesson.grammarTopicCode?.trim();
        if ((rawGrammarCode == null || rawGrammarCode.isEmpty) &&
            gc != null &&
            gc.isNotEmpty) {
          rawGrammarCode = gc;
        }
      }
    }

    return ProgressSuggestedLesson(
      title: title,
      subtitle: _suggestedSubtitle(skillKey, minutes: mins),
      skillKey: skillKey,
      cefrLevel: level,
      lessonId: rawLessonId != null && rawLessonId.isNotEmpty
          ? rawLessonId
          : null,
      externalId: rawExternalId != null && rawExternalId.isNotEmpty
          ? rawExternalId
          : null,
      grammarTopicCode: rawGrammarCode != null && rawGrammarCode.isNotEmpty
          ? rawGrammarCode
          : null,
    );
  }

  ProgressSuggestedLesson _suggestedFromLesson(
    LearningLesson lesson,
    String level,
  ) {
    final String kind = lesson.kind.trim().toUpperCase();
    final String skillKey = kind.isNotEmpty ? kind : 'READING';
    final int mins = lesson.minutes;
    final String id = lesson.id.trim();
    final String? grammarCode = lesson.grammarTopicCode?.trim();
    return ProgressSuggestedLesson(
      title: lesson.title.trim(),
      subtitle: _suggestedSubtitle(skillKey, minutes: mins > 0 ? mins : null),
      skillKey: skillKey,
      cefrLevel: level,
      lessonId: id.isNotEmpty ? id : null,
      grammarTopicCode: grammarCode != null && grammarCode.isNotEmpty
          ? grammarCode
          : null,
    );
  }

  Map<String, ProgressSuggestedLesson> _resolveSuggestedByCefr(
    String activeCefr,
    List<CefrMilestoneEntry> milestones,
    int startRank,
  ) {
    if (_isSample) {
      const sampleDefaults = <String, ProgressSuggestedLesson>{
        'A1': ProgressSuggestedLesson(
          title: 'Danh từ Số ít & Số nhiều',
          subtitle: 'Ngữ pháp · 8 phút',
          skillKey: 'GRAMMAR',
          cefrLevel: 'A1',
        ),
        'A2': ProgressSuggestedLesson(
          title: 'Quá khứ đơn cơ bản',
          subtitle: 'Ngữ pháp · 10 phút',
          skillKey: 'GRAMMAR',
          cefrLevel: 'A2',
        ),
        'B1': ProgressSuggestedLesson(
          title: 'Họp nhóm sáng',
          subtitle: 'Nghe hiểu · 8 phút',
          skillKey: 'LISTENING',
          cefrLevel: 'B1',
        ),
        'B2': ProgressSuggestedLesson(
          title: 'Email phản hồi khách hàng',
          subtitle: 'Viết AI · 12 phút',
          skillKey: 'WRITING',
          cefrLevel: 'B2',
        ),
        'C1': ProgressSuggestedLesson(
          title: 'Thảo luận môi trường',
          subtitle: 'Đọc hiểu · 12 phút',
          skillKey: 'READING',
          cefrLevel: 'C1',
        ),
        'C2': ProgressSuggestedLesson(
          title: 'Phân tích bài luận học thuật',
          subtitle: 'Đọc hiểu · 15 phút',
          skillKey: 'READING',
          cefrLevel: 'C2',
        ),
      };
      final out = <String, ProgressSuggestedLesson>{};
      for (final m in milestones) {
        final bool completed =
            m.status == 'COMPLETED' ||
            (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);
        if (completed ||
            _isMilestoneLocked(m.cefrLevel, milestones, startRank)) {
          continue;
        }
        final level = m.cefrLevel.trim().toUpperCase();
        final entry = sampleDefaults[level];
        if (entry != null) {
          out[level] = entry;
        }
      }
      return out;
    }

    final normalizedActive = activeCefr.trim().toUpperCase();
    final planItems = learningItems(widget.daily?.plan?['items'])
        .where(
          (item) =>
              !_isPlanItemCompleted(item) &&
              ((item['title'] as String?)?.trim().isNotEmpty ?? false),
        )
        .toList(growable: false);
    final continueLesson = widget.learning?.continueLesson;
    final bool hasContinueLesson =
        continueLesson != null &&
        continueLesson.state != 'COMPLETED' &&
        continueLesson.title.trim().isNotEmpty;
    final lessons = widget.learning?.lessons ?? const [];

    final out = <String, ProgressSuggestedLesson>{};
    for (final m in milestones) {
      final bool completed =
          m.status == 'COMPLETED' ||
          (m.totalLessons > 0 && m.completedLessonCount >= m.totalLessons);
      if (completed || _isMilestoneLocked(m.cefrLevel, milestones, startRank)) {
        continue;
      }
      final level = m.cefrLevel.trim().toUpperCase();
      final bool isActive = level == normalizedActive;
      ProgressSuggestedLesson? picked;

      // 1) Daily plan items (uncompleted, matching resolved cefrLevel or fallback for activeCefr)
      for (final item in planItems) {
        final itemCefr = _resolvePlanItemCefr(item);
        if (itemCefr == level) {
          picked = _suggestedFromPlanItem(item, level);
          break;
        }
      }
      if (picked == null && isActive && planItems.isNotEmpty) {
        final unlevelled = planItems.where((item) {
          final itemCefr = _resolvePlanItemCefr(item);
          return itemCefr == null || itemCefr.isEmpty;
        }).firstOrNull;
        picked = _suggestedFromPlanItem(unlevelled ?? planItems.first, level);
      }

      // 2) Continue lesson matching level (or unlevelled for activeCefr)
      if (picked == null && hasContinueLesson) {
        final clCefr = continueLesson.cefrLevel?.trim().toUpperCase();
        if (clCefr == level ||
            (isActive && (clCefr == null || clCefr.isEmpty))) {
          picked = _suggestedFromLesson(continueLesson, level);
        }
      }

      // 3) Grammar topics for level (prefer IN_PROGRESS, then AVAILABLE)
      if (picked == null && widget.grammarController != null) {
        final topics = widget.grammarController!.topicsForLevel(level);
        final inProgress = topics
            .where((t) => t.learnerStatus == 'IN_PROGRESS')
            .firstOrNull;
        final available = topics
            .where((t) => t.learnerStatus == 'AVAILABLE')
            .firstOrNull;
        final topic = inProgress ?? available;
        if (topic != null) {
          final title = topic.titleVi.trim().isNotEmpty
              ? topic.titleVi.trim()
              : topic.titleEn.trim();
          if (title.isNotEmpty) {
            final sub = topic.lessonCount > 0
                ? 'Ngữ pháp · ${topic.lessonCount} bài'
                : 'Ngữ pháp · $level';
            picked = ProgressSuggestedLesson(
              title: title,
              subtitle: sub,
              skillKey: 'GRAMMAR',
              cefrLevel: level,
              grammarTopicCode: topic.code.trim().isNotEmpty
                  ? topic.code.trim()
                  : null,
            );
          }
        }
      }

      // 4) Learning catalogue lessons for level (prefer IN_PROGRESS, else != COMPLETED)
      if (picked == null && lessons.isNotEmpty) {
        final matching = lessons.where((l) {
          final lCefr = l.cefrLevel?.trim().toUpperCase();
          return lCefr == level &&
              l.state != 'COMPLETED' &&
              l.title.trim().isNotEmpty;
        });
        final preferred =
            matching.where((l) => l.state == 'IN_PROGRESS').firstOrNull ??
            matching.firstOrNull;
        if (preferred != null) {
          picked = _suggestedFromLesson(preferred, level);
        }
      }

      // 5) Final fallback for activeCefr: continueLesson if still unset
      if (picked == null && isActive && hasContinueLesson) {
        picked = _suggestedFromLesson(continueLesson, level);
      }

      if (picked != null) {
        out[level] = picked;
      }
    }
    return out;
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
            padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, 120),
            children: [
              _buildTopBar(narrow: narrow, onOpenHistory: openHistoryModal),
              const SizedBox(height: 10),
              _ProgressThreeTabBar(
                activeTab: _activeTab,
                reduceMotion: reduceMotion,
                onSelected: _selectTab,
              ),
              const SizedBox(height: 16),
              if (widget.learning?.error != null) ...[
                LearningError(
                  widget.learning!.error!,
                  retry: widget.daily?.loadDetails ?? widget.learning!.refresh,
                ),
                const SizedBox(height: 14),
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
                      Color(0x00F4F7FB),
                      Color(0xCCF4F7FB),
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

  Widget _buildTopBar({
    required bool narrow,
    required VoidCallback onOpenHistory,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Tiến độ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designHeading(
              narrow ? 28 : 30,
              color: Colors.white,
              height: 1.14,
            ).copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Mở lịch sử học tập',
          child: Tooltip(
            message: 'Lịch sử học tập',
            child: ProgressPressScale(
              child: Material(
                color: Colors.white.withValues(alpha: 0.18),
                shape: CircleBorder(
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.34)),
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
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Tài khoản',
          child: Tooltip(
            message: 'Hồ sơ của tôi',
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
          SizedBox(height: cardGap),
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
          SizedBox(height: cardGap),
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
          SizedBox(height: cardGap),
          ProgressStaggerEntrance(
            index: 1,
            child: ProgressOverallScoreCard(
              last7Avg: last7Avg,
              prev7Avg: prev7Avg,
              cumulativeAvg: cumulativeAvg,
              deltaPercent: deltaPercent,
            ),
          ),
          SizedBox(height: cardGap),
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
          SizedBox(height: cardGap),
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
          SizedBox(height: cardGap),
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
    const tabs = [
      (Key('progressTabRhythm'), 'Chuyên cần'),
      (Key('progressTabSkills'), 'Kỹ năng'),
      (Key('progressTabCefr'), 'Lộ trình'),
    ];
    final Duration thumbDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 250);
    final Duration textDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 210);

    return DecoratedBox(
      key: const Key('progressThreeTabBar'),
      decoration: const BoxDecoration(
        borderRadius: AppRadius.pill,
        boxShadow: [
          BoxShadow(
            color: Color(0x260D2A18),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.pill,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pill,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.24),
                  Colors.white.withValues(alpha: 0.13),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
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
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: AppRadius.pill,
                          border: Border.all(color: Colors.white),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x260D2B19),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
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
                                padding: EdgeInsets.symmetric(
                                  horizontal: narrow ? 4 : 6,
                                ),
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
                                              : Colors.white.withValues(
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
                                                    color: Color(0x38082012),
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
