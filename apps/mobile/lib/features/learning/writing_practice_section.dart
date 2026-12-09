part of 'writing_practice_page.dart';

class WritingPracticeSection extends StatefulWidget {
  const WritingPracticeSection({
    super.key,
    required this.model,
    this.evaluationService,
    this.cachedItems,
    this.onItemsLoaded,
    this.asSliver = false,
    this.showInlineHistory = true,
    this.externalHistoryTrigger,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;
  final List<WritingPracticeItem>? cachedItems;
  final ValueChanged<List<WritingPracticeItem>>? onItemsLoaded;
  final bool asSliver;
  final bool showInlineHistory;
  final ValueNotifier<int>? externalHistoryTrigger;

  @override
  State<WritingPracticeSection> createState() => _WritingPracticeSectionState();
}

class _WritingPracticeSectionState extends State<WritingPracticeSection> {
  bool isLoading = true;
  String? selectedLevel;
  String selectedQuestionType = 'ALL';
  List<WritingPracticeItem> items = WritingPracticeItem.defaultItems;
  final List<WritingPracticeItem> _customItems = [];
  int _visibleCount = kPracticePageSize;
  int _lastTotalVisible = 0;
  bool _loadMoreScheduled = false;
  ScrollPosition? _attachedScrollPosition;
  late final WritingEvaluationService service =
      widget.evaluationService ?? WritingEvaluationService();

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onModelChanged);
    widget.externalHistoryTrigger?.addListener(_onExternalHistoryTrigger);
    final initialCached = widget.cachedItems;
    if (initialCached != null) {
      items = _mergeWithCuratedItems(initialCached);
      if (widget.model.isRestored) {
        isLoading = false;
      } else {
        _restoreFromCache(initialCached);
      }
    } else {
      _loadItems();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachScrollPosition();
  }

  @override
  void didUpdateWidget(covariant WritingPracticeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != widget.model) {
      oldWidget.model.removeListener(_onModelChanged);
      widget.model.addListener(_onModelChanged);
    }
    if (oldWidget.externalHistoryTrigger != widget.externalHistoryTrigger) {
      oldWidget.externalHistoryTrigger?.removeListener(
        _onExternalHistoryTrigger,
      );
      widget.externalHistoryTrigger?.addListener(_onExternalHistoryTrigger);
    }
  }

  @override
  void dispose() {
    widget.externalHistoryTrigger?.removeListener(_onExternalHistoryTrigger);
    widget.model.removeListener(_onModelChanged);
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = null;
    super.dispose();
  }

  void _onExternalHistoryTrigger() {
    if (!mounted) return;
    unawaited(_openHistory());
  }

  void _onModelChanged() {
    if (mounted) setState(() {});
  }

  void _attachScrollPosition() {
    final next = Scrollable.maybeOf(context)?.position;
    if (identical(_attachedScrollPosition, next)) return;
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = next;
    _attachedScrollPosition?.addListener(_onScrollChanged);
  }

  void _onScrollChanged() {
    if (!mounted || _visibleCount >= _lastTotalVisible) return;
    final pos = _attachedScrollPosition;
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

  List<WritingPracticeItem> _mergeWithCuratedItems(
    List<WritingPracticeItem> fetched,
  ) => mergeWithCuratedWritingItems(fetched);

  Future<void> _restoreFromCache(List<WritingPracticeItem> cached) async {
    await widget.model.ensureRestored().catchError((Object _) {});
    if (mounted) {
      setState(() {
        items = _mergeWithCuratedItems(cached);
        isLoading = false;
      });
    }
  }

  Future<void> _loadItems() async {
    try {
      final results = await Future.wait<Object?>([
        widget.model.ensureRestored(),
        service.fetchWritingItems(),
      ]);
      final fetched = results[1] as List<WritingPracticeItem>;
      widget.onItemsLoaded?.call(fetched);
      if (mounted) {
        setState(() {
          items = _mergeWithCuratedItems(fetched);
          isLoading = false;
        });
      }
    } catch (_) {
      await widget.model.ensureRestored().catchError((Object _) {});
      if (mounted) {
        setState(() {
          items = _mergeWithCuratedItems(const []);
          isLoading = false;
        });
      }
    }
  }

  List<String> get _availableLevels {
    final levels = items
        .map((item) => item.cefrLevel.trim().toUpperCase())
        .where((level) => level.isNotEmpty)
        .toSet()
        .toList();
    levels.sort(_compareCefr);
    return levels;
  }

  int _realIndexOf(WritingPracticeItem item) {
    if (item.isCustomPrompt) {
      final customIdx = _customItems.indexOf(item);
      return math.max(2, items.length + (customIdx >= 0 ? customIdx : 0));
    }
    final idx = items.indexOf(item);
    return idx >= 0 ? idx : 0;
  }

  List<WritingPracticeItem> _filteredItems(String? effectiveLevel) {
    return items.where((item) {
      if (effectiveLevel != null &&
          item.cefrLevel.trim().toUpperCase() != effectiveLevel) {
        return false;
      }
      if (selectedQuestionType != 'ALL' &&
          item.resolvedCategory != selectedQuestionType) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openTask(WritingPracticeItem item, int realIndex) async {
    await widget.model.ensureRestored();
    if (!mounted) return;
    final levels = _availableLevels;
    final effectiveLevel = levels.contains(selectedLevel)
        ? selectedLevel
        : null;
    final filtered = _filteredItems(effectiveLevel);
    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: widget.model,
        item: item,
        itemIndex: realIndex,
        evaluationService: service,
        candidateItems: filtered.isNotEmpty ? filtered : items,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openHistory() async {
    await widget.model.ensureRestored();
    if (!mounted) return;
    await previewPush<void>(
      context,
      WritingHistoryPage(
        model: widget.model,
        items: [...items, ..._customItems],
        evaluationService: service,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openCustomPromptSheet(String? effectiveLevel) async {
    final initialLevel =
        effectiveLevel != null && _cefrOrder.contains(effectiveLevel)
        ? effectiveLevel
        : 'A1';
    final initialCategory =
        WritingPracticeItem.validCategories.contains(selectedQuestionType)
        ? selectedQuestionType
        : WritingPracticeItem.categoryLetterEmail;
    final created = await showModalBottomSheet<WritingPracticeItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.grey0,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.topXl,
      ),
      builder: (sheetContext) => _CustomWritingPromptSheet(
        initialCefr: initialLevel,
        initialCategory: initialCategory,
      ),
    );
    if (created == null || !mounted) return;
    setState(() => _customItems.add(created));
    final realIndex = _realIndexOf(created);
    await _openTask(created, realIndex);
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final option in _writingFilterOptions)
            _buildFilterChip(option.$1, context.tr(option.$2)),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String id, String label) {
    final selected = selectedQuestionType == id;
    return ChoiceChip(
      key: ValueKey('writing-filter-$id'),
      label: Text(label),
      padding: AppSpacing.tileSmPadding,
      shape: const StadiumBorder(),
      showCheckmark: false,
      backgroundColor: AppColors.grey0,
      selectedColor: AppColors.primary25,
      side: AppBorders.side(selected ? AppColors.primary500 : AppColors.grey200),
      labelStyle: designText(
        13,
        weight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? AppColors.primary700 : AppColors.grey800,
      ),
      selected: selected,
      onSelected: (isSelected) {
        if (isSelected) {
          setState(() {
            selectedQuestionType = id;
            _visibleCount = kPracticePageSize;
          });
        }
      },
    );
  }

  Widget _buildTaskCard(WritingPracticeItem item) {
    final realIndex = _realIndexOf(item);
    final progress = _writingItemProgress(widget.model, item, realIndex);
    final complete = progress.complete;
    final inProgress = progress.inProgress;

    return Padding(
      padding: AppSpacing.bottom12,
      child: PracticeItemCard(
        inkKey: ValueKey('writing-item-${item.id}'),
        title: item.displayTitle,
        description: item.prompt,
        imageUrl: item.coverImageAsset,
        fallbackIcon: Icons.edit_note_rounded,
        status: complete
            ? PracticeItemStatus.complete
            : inProgress
            ? PracticeItemStatus.inProgress
            : PracticeItemStatus.notStarted,
        onTap: () => _openTask(item, realIndex),
        pills: [
          LearningPill(
            context.tr(
              'learning.writing.practice.word_range_pill',
              args: {'min': item.minWords, 'max': item.maxWords},
            ),
            small: true,
            icon: const FigmaAsset(
              'practice/imgVuesaxOutlineNoteText',
              size: 18,
            ),
          ),
          LearningPill(
            item.cefrLevel,
            small: true,
            fill: AppColors.primary25,
            color: AppColors.primary700,
          ),
          if (complete)
            LearningPill(
              context.tr(
                'learning.writing.practice.score_pill',
                args: {'score': progress.effectiveScore.toStringAsFixed(1)},
              ),
              small: true,
              color: AppColors.grey800,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String? effectiveLevel) {
    final heading = effectiveLevel != null
        ? context.tr(
            'learning.writing.practice.empty_level_heading',
            args: {'level': effectiveLevel},
          )
        : context.tr('learning.writing.practice.empty_filter_heading');
    final detail = context.tr('learning.writing.practice.empty_detail');

    return Padding(
      padding: AppSpacing.bottom12,
      child: FigmaCard(
        padding: AppSpacing.all20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            learningHeading(heading, size: 16),
            AppSpacing.gapH6,
            learningBody(detail, size: 14),
            AppSpacing.gapH16,
            CustomAppButton(
              key: const ValueKey('writing-reset-filters'),
              text: context.tr('learning.writing.practice.reset_filters'),
              isSecondary: true,
              fontSize: 14,
              onPressed: () => setState(() {
                selectedLevel = null;
                selectedQuestionType = 'ALL';
                _visibleCount = kPracticePageSize;
              }),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final levels = _availableLevels;
    final effectiveLevel = levels.contains(selectedLevel)
        ? selectedLevel
        : null;
    final categoryMatchedItems = selectedQuestionType == 'ALL'
        ? items
        : items
              .where((item) => item.resolvedCategory == selectedQuestionType)
              .toList();
    final levelCounts = <String, int>{};
    for (final item in categoryMatchedItems) {
      final lvl = item.cefrLevel.trim().toUpperCase();
      if (lvl.isNotEmpty) {
        levelCounts[lvl] = (levelCounts[lvl] ?? 0) + 1;
      }
    }
    final visibleItems = _filteredItems(effectiveLevel);
    _lastTotalVisible = isLoading ? 0 : visibleItems.length;
    final displayedItems = !isLoading && visibleItems.length > _visibleCount
        ? visibleItems.take(_visibleCount).toList()
        : visibleItems;
    final hasMore = !isLoading && displayedItems.length < visibleItems.length;

    final topChildren = <Widget>[
      _WritingCustomPromptBanner(
        key: const ValueKey('writing-custom-prompt'),
        title: context.tr('learning.writing.practice.custom_banner_title'),
        detail: context.tr('learning.writing.practice.custom_banner_detail'),
        onTap: () => _openCustomPromptSheet(effectiveLevel),
      ),
      AppSpacing.gapH14,
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          PracticeLevelDropdown(
            triggerKey: const ValueKey('writing-level-dropdown'),
            levels: levels,
            selected: effectiveLevel,
            counts: levelCounts,
            totalCount: categoryMatchedItems.length,
            onSelected: (value) => setState(() {
              selectedLevel = value;
              _visibleCount = kPracticePageSize;
            }),
          ),
          AppSpacing.gapW8,
          Container(width: 1, height: 22, color: AppColors.grey200),
          AppSpacing.gapW8,
          Expanded(child: _buildFilterChips()),
          if (widget.showInlineHistory) ...[
            AppSpacing.gapW8,
            PracticeFilterIconButton(
              key: const ValueKey('writing-history'),
              icon: Icons.history_rounded,
              tooltip: context.tr('learning.writing.practice.history_tooltip'),
              onPressed: _openHistory,
            ),
          ],
        ],
      ),
      AppSpacing.gapH12,
      if (isLoading)
        Center(
          child: Padding(
            padding: AppSpacing.all(AppSpacing.xl),
            child: CircularProgressIndicator(color: AppColors.primary500),
          ),
        )
      else if (visibleItems.isEmpty)
        _buildEmptyState(effectiveLevel),
    ];

    final bottomChildren = <Widget>[
      if (hasMore)
        Padding(
          padding: AppSpacing.bottom8,
          child: Center(
            child: TextButton(
              key: const ValueKey('writing-practice-load-more'),
              onPressed: _loadMore,
              child: Text(
                context.tr(
                  'learning.writing.practice.load_more',
                  args: {'count': visibleItems.length - displayedItems.length},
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
    ];

    if (widget.asSliver) {
      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: topChildren,
            ),
          ),
          if (!isLoading && displayedItems.isNotEmpty)
            SliverList.builder(
              itemCount: displayedItems.length,
              itemBuilder: (context, index) =>
                  _buildTaskCard(displayedItems[index]),
            ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bottomChildren,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...topChildren,
        if (!isLoading && displayedItems.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: AppSpacing.zero,
            itemCount: displayedItems.length,
            itemBuilder: (context, index) =>
                _buildTaskCard(displayedItems[index]),
          ),
        ...bottomChildren,
      ],
    );
  }
}

class _WritingCustomPromptBanner extends StatelessWidget {
  const _WritingCustomPromptBanner({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 360;

    return BotanicalPressScale(
      pressedScale: 0.975,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppRadius.cardRadius,
          gradient: const LinearGradient(
            begin: Alignment(-1.0, -0.5),
            end: Alignment(1.0, 0.8),
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF3FAF5),
              Color(0xFFE3F4EA),
            ],
            stops: [0.0, 0.56, 1.0],
          ),
          border: Border.all(color: const Color(0xFFB5DFC4)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F183A23),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: AppRadius.cardRadius,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.95, -0.80),
                        radius: 0.95,
                        colors: [Color(0x409DE8B8), Color(0x00EFF9F3)],
                      ),
                    ),
                  ),
                ),
              ),
              Material(
                color: AppColors.transparent,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onTap,
                    splashColor: AppColors.primary100.withValues(alpha: 0.35),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 14 : 18,
                        vertical: compact ? 13 : 15,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: designHeading(
                                    compact ? 16 : 17.5,
                                    color: AppColors.primary900,
                                    height: 1.22,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                                AppSpacing.gapH4,
                                Text(
                                  detail,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: designText(
                                    compact ? 12 : 12.5,
                                    color: const Color(0xFF4E6757),
                                    height: 1.32,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: compact ? 10 : 12),
                          if (compact)
                            Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: AppColors.primary600,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: AppColors.white,
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: const BoxDecoration(
                                color: AppColors.primary600,
                                borderRadius: AppRadius.pill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    context.tr(
                                      'learning.writing.practice.create_button',
                                    ),
                                    style: designText(
                                      12.5,
                                      weight: FontWeight.w700,
                                      color: AppColors.white,
                                      height: 1.1,
                                    ),
                                  ),
                                  AppSpacing.gapW4,
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: AppColors.white,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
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
}

