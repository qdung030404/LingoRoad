import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/practice_level_filter.dart';
import '../grammar/grammar_controller.dart';
import 'learning_controller.dart';
import 'learning_pages.dart';
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'practice_item_card.dart';

String learningKindLabel(String kind) => switch (kind) {
  'GRAMMAR' => AppLocalizations.current.tr('learning.catalogue.kindGrammar'),
  'VOCABULARY' => AppLocalizations.current.tr(
    'learning.catalogue.kindVocabulary',
  ),
  'READING' => AppLocalizations.current.tr('learning.catalogue.kindReading'),
  'LISTENING' => AppLocalizations.current.tr('learning.catalogue.kindListening'),
  'SPEAKING' => AppLocalizations.current.tr('learning.catalogue.kindSpeaking'),
  'WRITING' => AppLocalizations.current.tr('learning.catalogue.kindWriting'),
  _ => kind,
};

class LearningCatalogue extends StatefulWidget {
  const LearningCatalogue({
    super.key,
    required this.controller,
    required this.kinds,
    this.onOpenHistory,
    this.placementCefr,
    this.showPreviousLevels = false,
    this.onTogglePreviousLevels,
    this.preferredLevel,
    this.preferredLevelEpoch = 0,
    this.asSliver = false,
  });
  final LearningController controller;
  final List<String> kinds;
  final VoidCallback? onOpenHistory;
  final String? placementCefr;
  final bool showPreviousLevels;
  final VoidCallback? onTogglePreviousLevels;
  final String? preferredLevel;
  final int preferredLevelEpoch;
  final bool asSliver;

  @override
  State<LearningCatalogue> createState() => _LearningCatalogueState();
}

class _LearningCatalogueState extends State<LearningCatalogue> {
  String? selectedLevel;
  int _appliedPreferredEpoch = 0;
  String? _pendingPreferredLevel;
  int _visibleCount = kPracticePageSize;
  int _lastTotalVisible = 0;
  bool _loadMoreScheduled = false;
  ScrollPosition? _attachedScrollPosition;
  ScrollController? _ownScrollController;

  @override
  void initState() {
    super.initState();
    _syncPreferredLevel();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachScrollPosition();
  }

  @override
  void didUpdateWidget(covariant LearningCatalogue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.kinds, widget.kinds) ||
        oldWidget.showPreviousLevels != widget.showPreviousLevels) {
      _visibleCount = kPracticePageSize;
    }
    if (oldWidget.preferredLevelEpoch != widget.preferredLevelEpoch ||
        (widget.preferredLevelEpoch > 0 &&
            oldWidget.preferredLevel != widget.preferredLevel)) {
      _syncPreferredLevel();
      _visibleCount = kPracticePageSize;
    }
  }

  @override
  void dispose() {
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = null;
    _ownScrollController?.removeListener(_onScrollChanged);
    _ownScrollController?.dispose();
    super.dispose();
  }

  void _attachScrollPosition() {
    final next = Scrollable.maybeOf(context)?.position;
    if (identical(_attachedScrollPosition, next)) return;
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = next;
    _attachedScrollPosition?.addListener(_onScrollChanged);
  }

  ScrollController _ensureOwnScrollController() =>
      _ownScrollController ??= ScrollController()..addListener(_onScrollChanged);

  void _onScrollChanged() {
    if (!mounted || _visibleCount >= _lastTotalVisible) return;
    final ScrollPosition? pos =
        _attachedScrollPosition ??
        (_ownScrollController != null && _ownScrollController!.hasClients
            ? _ownScrollController!.position
            : null);
    if (pos == null || !pos.hasPixels || !pos.hasContentDimensions) return;
    if (!pos.isScrollingNotifier.value || pos.pixels <= 0) return;
    if (pos.pixels < pos.maxScrollExtent - kPracticeLoadMoreScrollThreshold) {
      return;
    }
    _loadMore();
  }

  void _loadMore() {
    if (_loadMoreScheduled || _visibleCount >= _lastTotalVisible) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      _loadMoreScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadMoreScheduled = false;
        if (!mounted || _visibleCount >= _lastTotalVisible) return;
        setState(() {
          _visibleCount = math.min(
            _visibleCount + kPracticePageSize,
            _lastTotalVisible,
          );
        });
      });
      return;
    }
    setState(() {
      _visibleCount = math.min(
        _visibleCount + kPracticePageSize,
        _lastTotalVisible,
      );
    });
  }

  void _syncPreferredLevel() {
    if (widget.preferredLevelEpoch <= 0 ||
        widget.preferredLevelEpoch == _appliedPreferredEpoch) {
      return;
    }
    _appliedPreferredEpoch = widget.preferredLevelEpoch;
    final normalized = widget.preferredLevel?.trim().toUpperCase();
    _pendingPreferredLevel = (normalized != null && normalized.isNotEmpty)
        ? normalized
        : null;
    selectedLevel = _pendingPreferredLevel;
  }

  Widget _buildLessonItem(
    LearningLesson lesson, {
    required bool isListening,
    required bool isReading,
  }) {
    final controller = widget.controller;
    return Padding(
      padding: AppSpacing.bottom12,
      child: isListening || isReading
          ? _practiceLessonCard(lesson, isReading: isReading)
          : LearningCard(
              key: ValueKey('learning-lesson-${lesson.id}'),
              onTap: () {
                if (lesson.kind == 'GRAMMAR' &&
                    lesson.state != 'COMPLETED' &&
                    controller.grammar != null) {
                  openUncompletedGrammarCard(
                    context,
                    controller,
                    lessonId: lesson.id,
                    lessonCode: lesson.code,
                    grammarTopicCode: lesson.grammarTopicCode,
                    title: lesson.title,
                  );
                  return;
                }
                openLearningLesson(context, controller, lessonId: lesson.id);
              },
              children: [
                learningHeading(lesson.title),
                learningBody(lesson.description),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    LearningPill(learningKindLabel(lesson.kind), small: true),
                    LearningPill(
                      context.tr(
                        'learning.catalogue.minutes',
                        args: {'count': lesson.minutes},
                      ),
                      small: true,
                    ),
                    if (lesson.state == 'COMPLETED')
                      LearningPill(
                        context.tr('learning.catalogue.completed'),
                        small: true,
                        selected: true,
                      ),
                  ],
                ),
                if (lesson.json['latestResult'] case final Map result)
                  learningBody(
                    context.tr(
                      'learning.catalogue.latestResult',
                      args: {
                        'correct': result['correctCount'],
                        'total': result['totalQuestions'],
                      },
                    ),
                    size: 14,
                  ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final int placementRank = GrammarController.cefrRank(widget.placementCefr);
    final bool filterBelowPlacement =
        placementRank > 0 && !widget.showPreviousLevels;
    final List<LearningLesson> allKindLessons = controller.lessons
        .where((lesson) => widget.kinds.contains(lesson.kind))
        .toList();
    final bool hasPreviousLessons =
        placementRank > 0 &&
        allKindLessons.any((lesson) {
          final int r = GrammarController.cefrRank(lesson.cefrLevel);
          return r >= 0 && r < placementRank;
        });
    final List<LearningLesson> lessons = filterBelowPlacement
        ? allKindLessons.where((lesson) {
            final int r = GrammarController.cefrRank(lesson.cefrLevel);
            return r < 0 || r >= placementRank;
          }).toList()
        : allKindLessons;
    final isReading =
        widget.kinds.length == 1 && widget.kinds.single == 'READING';
    final isListening =
        widget.kinds.length == 1 && widget.kinds.single == 'LISTENING';
    final levels = isReading || isListening
        ? (lessons
              .map((lesson) => lesson.cefrLevel)
              .whereType<String>()
              .toSet()
              .toList()
            ..sort())
        : <String>[];
    if (_pendingPreferredLevel != null && levels.isNotEmpty) {
      selectedLevel = levels.contains(_pendingPreferredLevel)
          ? _pendingPreferredLevel
          : null;
      _pendingPreferredLevel = null;
    }
    final level = levels.contains(selectedLevel) ? selectedLevel : null;
    final List<LearningLesson> visible = level == null
        ? lessons
        : lessons.where((lesson) => lesson.cefrLevel == level).toList();
    final bool paginateByFive = isListening || isReading;
    _lastTotalVisible = paginateByFive ? visible.length : 0;
    final List<LearningLesson> displayed =
        paginateByFive && visible.length > _visibleCount
        ? visible.take(_visibleCount).toList()
        : visible;
    final bool hasMore = displayed.length < visible.length;
    final levelCounts = <String, int>{};
    if (levels.isNotEmpty) {
      for (final item in lessons) {
        final l = item.cefrLevel;
        if (l != null) {
          levelCounts[l] = (levelCounts[l] ?? 0) + 1;
        }
      }
    }

    final topChildren = <Widget>[
      if (controller.catalogueError != null)
        LearningError(
          controller.catalogueError!,
          retry: controller.loadCatalogue,
        )
      else if (controller.error != null)
        LearningError(controller.error!, retry: controller.refresh),
      if (levels.isNotEmpty || widget.onOpenHistory != null) ...[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            if (levels.isEmpty)
              const Spacer()
            else
              Flexible(
                child: PracticeLevelDropdown(
                  triggerKey: const ValueKey('practice-level-dropdown'),
                  levels: levels,
                  selected: level,
                  counts: levelCounts,
                  totalCount: lessons.length,
                  onSelected: (value) => setState(() {
                    _pendingPreferredLevel = null;
                    selectedLevel = value;
                    _visibleCount = kPracticePageSize;
                  }),
                ),
              ),
            if (widget.onOpenHistory case final openHistory?)
              PracticeFilterIconButton(
                key: const ValueKey('practice-history'),
                icon: Icons.history_rounded,
                tooltip: context.tr('learning.catalogue.historyTooltip'),
                onPressed: openHistory,
              ),
          ],
        ),
        AppSpacing.gapH12,
      ],
      if ((controller.catalogueLoading || controller.loading) &&
          controller.lessons.isEmpty &&
          controller.catalogueError == null &&
          controller.error == null)
        const Center(child: CircularProgressIndicator()),
    ];

    final bottomChildren = <Widget>[
      if (hasMore)
        Padding(
          padding: AppSpacing.bottom12,
          child: Center(
            child: TextButton(
              key: const ValueKey('practice-catalogue-load-more'),
              onPressed: _loadMore,
              child: Text(
                context.tr(
                  'learning.catalogue.loadMoreCount',
                  args: {'count': visible.length - displayed.length},
                ),
                style: designText(
                  14,
                  weight: FontWeight.w600,
                  color: AppColors.primary600,
                ),
              ),
            ),
          ),
        ),
      if (allKindLessons.isEmpty &&
          controller.catalogueLoaded &&
          !controller.catalogueLoading &&
          !controller.loading &&
          controller.catalogueError == null &&
          controller.error == null)
        learningBody(context.tr('learning.catalogue.noPublishedLessons')),
      if (allKindLessons.isNotEmpty &&
          lessons.isEmpty &&
          hasPreviousLessons) ...[
        learningBody(
          context.tr(
            'learning.catalogue.noLessonsAboveLevel',
            args: {'level': widget.placementCefr ?? ''},
          ),
        ),
        AppSpacing.gapSm,
      ],
      if ((isListening || isReading) && lessons.isNotEmpty && visible.isEmpty)
        learningBody(
          isReading
              ? context.tr('learning.catalogue.noReadingAtLevel')
              : context.tr('learning.catalogue.noListeningAtLevel'),
        ),
      if (hasPreviousLessons && widget.onTogglePreviousLevels != null)
        CustomAppButton(
          key: const Key('catalogueTogglePreviousLevels'),
          text: widget.showPreviousLevels
              ? context.tr('learning.catalogue.hidePreviousLevels')
              : context.tr('learning.catalogue.showPreviousLevels'),
          isSecondary: true,
          onPressed: widget.onTogglePreviousLevels,
        ),
    ];

    if (widget.asSliver) {
      return SliverMainAxisGroup(
        slivers: [
          if (topChildren.isNotEmpty)
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: topChildren,
              ),
            ),
          if (displayed.isNotEmpty)
            SliverList.builder(
              itemCount: displayed.length,
              itemBuilder: (context, index) => _buildLessonItem(
                displayed[index],
                isListening: isListening,
                isReading: isReading,
              ),
            ),
          if (bottomChildren.isNotEmpty)
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: bottomChildren,
              ),
            ),
        ],
      );
    }

    final hasAncestorScroll = Scrollable.maybeOf(context) != null;
    if (hasAncestorScroll) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...topChildren,
          if (displayed.isNotEmpty)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: AppSpacing.zero,
              itemCount: displayed.length,
              itemBuilder: (context, index) => _buildLessonItem(
                displayed[index],
                isListening: isListening,
                isReading: isReading,
              ),
            ),
          ...bottomChildren,
        ],
      );
    }

    return CustomScrollView(
      controller: _ensureOwnScrollController(),
      slivers: [
        if (topChildren.isNotEmpty)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: topChildren,
            ),
          ),
        if (displayed.isNotEmpty)
          SliverList.builder(
            itemCount: displayed.length,
            itemBuilder: (context, index) => _buildLessonItem(
              displayed[index],
              isListening: isListening,
              isReading: isReading,
            ),
          ),
        if (bottomChildren.isNotEmpty)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bottomChildren,
            ),
          ),
      ],
    );
  }

  Widget _practiceLessonCard(LearningLesson lesson, {required bool isReading}) {
    final complete = lesson.state == 'COMPLETED';
    final inProgress = lesson.state == 'IN_PROGRESS';
    final levelBadge =
        lesson.cefrLevel ??
        (isReading ? context.tr('learning.catalogue.kindReading') : null);
    return PracticeItemCard(
      inkKey: ValueKey('learning-lesson-${lesson.id}'),
      title: lesson.title,
      description: lesson.description.isEmpty ? null : lesson.description,
      imageUrl: lesson.coverImageUrl,
      fallbackIcon: isReading
          ? Icons.menu_book_rounded
          : Icons.headphones_rounded,
      status: complete
          ? PracticeItemStatus.complete
          : inProgress
          ? PracticeItemStatus.inProgress
          : PracticeItemStatus.notStarted,
      onTap: () =>
          openLearningLesson(context, widget.controller, lessonId: lesson.id),
      pills: [
        if (inProgress)
          LearningPill(
            context.tr('learning.catalogue.inProgress'),
            small: true,
            fill: AppColors.warning0,
            color: AppColors.amber550,
          ),
        LearningPill(
          context.tr(
            'learning.catalogue.minutes',
            args: {'count': lesson.minutes},
          ),
          small: true,
          icon: const FigmaAsset('practice/imgVuesaxLinearTimer', size: 18),
        ),
        if (levelBadge case final String level)
          LearningPill(
            level,
            small: true,
            fill: AppColors.primary25,
            color: AppColors.primary700,
          ),
        if (lesson.json['latestResult'] case final Map result)
          LearningPill(
            context.tr(
              'learning.catalogue.correctCount',
              args: {
                'correct': result['correctCount'],
                'total': result['totalQuestions'],
              },
            ),
            small: true,
            color: AppColors.grey800,
          ),
      ],
    );
  }
}

class LearningError extends StatelessWidget {
  const LearningError(this.message, {super.key, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: designText(14, color: AppColors.grey800)),
        TextButton(
          onPressed: retry,
          child: Text(context.tr('learning.catalogue.retry')),
        ),
      ],
    ),
  );
}
