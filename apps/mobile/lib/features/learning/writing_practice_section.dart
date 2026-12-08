part of 'writing_practice_page.dart';

class WritingPracticeSection extends StatefulWidget {
  const WritingPracticeSection({
    super.key,
    required this.model,
    this.evaluationService,
    this.cachedItems,
    this.onItemsLoaded,
    this.asSliver = false,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;
  final List<WritingPracticeItem>? cachedItems;
  final ValueChanged<List<WritingPracticeItem>>? onItemsLoaded;
  final bool asSliver;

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
  }

  @override
  void dispose() {
    widget.model.removeListener(_onModelChanged);
    _attachedScrollPosition?.removeListener(_onScrollChanged);
    _attachedScrollPosition = null;
    super.dispose();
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
            _buildFilterChip(option.$1, option.$2),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String id, String label) {
    final selected = selectedQuestionType == id;
    return ChoiceChip(
      key: ValueKey('writing-filter-$id'),
      label: Text(label),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: const StadiumBorder(),
      showCheckmark: false,
      backgroundColor: AppColors.grey0,
      selectedColor: AppColors.primary25,
      side: BorderSide(
        color: selected ? AppColors.primary500 : AppColors.grey200,
      ),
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
      padding: const EdgeInsets.only(bottom: 12),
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
            '${item.minWords}–${item.maxWords} từ',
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
              '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm',
              small: true,
              color: AppColors.grey800,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String? effectiveLevel) {
    final heading = effectiveLevel != null
        ? 'Chưa có đề viết phù hợp ở cấp độ $effectiveLevel'
        : 'Chưa có đề viết phù hợp với bộ lọc';
    const detail =
        'Thử đặt lại bộ lọc để xem toàn bộ ngân hàng đề hoặc tự tạo đề viết riêng bên dưới.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FigmaCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            learningHeading(heading, size: 16),
            const SizedBox(height: 6),
            learningBody(detail, size: 14),
            const SizedBox(height: 16),
            CustomAppButton(
              key: const ValueKey('writing-reset-filters'),
              text: 'Đặt lại bộ lọc',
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
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 8,
        children: [
          Flexible(
            child: PracticeLevelDropdown(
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
          ),
          PracticeFilterIconButton(
            key: const ValueKey('writing-history'),
            icon: Icons.history_rounded,
            tooltip: 'Lịch sử làm bài',
            onPressed: _openHistory,
          ),
        ],
      ),
      const SizedBox(height: 12),
      _buildFilterChips(),
      const SizedBox(height: 12),
      if (isLoading)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: CircularProgressIndicator(color: AppColors.primary500),
          ),
        )
      else if (visibleItems.isEmpty)
        _buildEmptyState(effectiveLevel),
    ];

    final bottomChildren = <Widget>[
      if (hasMore)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Center(
            child: TextButton(
              key: const ValueKey('writing-practice-load-more'),
              onPressed: _loadMore,
              child: Text(
                'Xem thêm (${visibleItems.length - displayedItems.length} đề)',
                style: designText(
                  14,
                  weight: FontWeight.w600,
                  color: AppColors.primary600,
                ),
              ),
            ),
          ),
        ),
      const SizedBox(height: 10),
      learningHeading('Luyện thêm', size: 18),
      const SizedBox(height: 8),
      _WritingExtraRow(
        key: const ValueKey('writing-custom-prompt'),
        title: 'Tự tạo đề viết riêng',
        detail: 'Nhập chủ đề bất kỳ và nhận chấm điểm AI',
        icon: Icons.edit_note_rounded,
        onTap: () => _openCustomPromptSheet(effectiveLevel),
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
            padding: EdgeInsets.zero,
            itemCount: displayedItems.length,
            itemBuilder: (context, index) =>
                _buildTaskCard(displayedItems[index]),
          ),
        ...bottomChildren,
      ],
    );
  }
}

class _WritingExtraRow extends StatelessWidget {
  const _WritingExtraRow({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FigmaCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.cardRadius,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary25,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 22, color: AppColors.primary700),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: designHeading(16)),
                        const SizedBox(height: 4),
                        Text(
                          detail,
                          style: designText(
                            13,
                            color: AppColors.grey800,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.grey800,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

