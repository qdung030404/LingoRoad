part of 'vocabulary_pages.dart';

class VocabularyDeckPage extends StatefulWidget {
  const VocabularyDeckPage({
    super.key,
    required this.controller,
    required this.deckId,
  });
  final VocabularyController controller;
  final String deckId;
  @override
  State<VocabularyDeckPage> createState() => _VocabularyDeckPageState();
}

class _VocabularyDeckPageState extends State<VocabularyDeckPage> {
  static final SystemUiOverlayStyle _lightOverlay = SystemUiOverlayStyle.light
      .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surfaceLight,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  static final SystemUiOverlayStyle _darkOverlay = SystemUiOverlayStyle.dark
      .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surfaceLight,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);
  final TextEditingController _searchController = TextEditingController();
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingWordId;
  VocabularyDeck? deck;
  List<VocabularyWord> words = [];
  String? cursor, error;
  bool loading = true;
  String search = '';
  String _statusFilter = 'ALL';
  bool _hideMeanings = false;
  final Set<String> _revealedWordIds = <String>{};
  Timer? timer;
  int epoch = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    load();
    if (widget.controller.curatedTopics.isEmpty) {
      widget.controller.fetchCuratedTopics().catchError(
        (_) => const <Map<String, dynamic>>[],
      );
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _scrolled.dispose();
    _searchController.dispose();
    _audioPlayer.dispose();
    timer?.cancel();
    super.dispose();
  }

  void _handleScroll() {
    final bool next =
        _scrollController.hasClients && _scrollController.offset > 18;
    if (mounted && next != _scrolled.value) {
      _scrolled.value = next;
    }
  }

  void _onSearchChanged(String value) {
    search = value;
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 280), () {
      if (mounted) load();
    });
  }

  void _clearSearch() {
    timer?.cancel();
    _searchController.clear();
    search = '';
    load();
  }

  void _selectStatusFilter(String key) {
    final String next = (_statusFilter == key && key != 'ALL') ? 'ALL' : key;
    if (next == _statusFilter) return;
    setState(() => _statusFilter = next);
  }

  void _resetFilters() {
    final bool hadSearch = search.trim().isNotEmpty;
    timer?.cancel();
    _searchController.clear();
    search = '';
    setState(() => _statusFilter = 'ALL');
    if (hadSearch) load();
  }

  void _toggleHideMeanings() {
    setState(() {
      _hideMeanings = !_hideMeanings;
      _revealedWordIds.clear();
    });
  }

  List<VocabularyWord> get _filteredWords {
    if (_statusFilter == 'ALL') return words;
    return words
        .where((VocabularyWord word) => word.learningState == _statusFilter)
        .toList();
  }

  List<CuratedPosFilterTab> _statusTabs() {
    final bool useLoadedCounts = search.trim().isNotEmpty && cursor == null;
    final int allCount = useLoadedCounts
        ? words.length
        : (deck?.totalWords ?? words.length);
    final int rememberedCount = useLoadedCounts
        ? words.where((w) => w.learningState == 'REMEMBERED').length
        : (deck?.rememberedWords ??
            words.where((w) => w.learningState == 'REMEMBERED').length);
    final int needsReviewCount = useLoadedCounts
        ? (allCount - rememberedCount).clamp(0, allCount)
        : (deck?.needsReviewWords ??
            (allCount - rememberedCount).clamp(0, allCount));

    return <CuratedPosFilterTab>[
      CuratedPosFilterTab(key: 'ALL', label: 'Tất cả', count: allCount),
      CuratedPosFilterTab(
        key: 'NEEDS_REVIEW',
        label: 'Cần ôn',
        count: needsReviewCount,
      ),
      CuratedPosFilterTab(
        key: 'REMEMBERED',
        label: 'Đã nhớ',
        count: rememberedCount,
      ),
    ];
  }

  Future<void> _playAudio(VocabularyWord word) async {
    final url = word.field('audioUrl');
    if (url.isNotEmpty) {
      try {
        setState(() => _playingWordId = word.id);
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(url));
        _audioPlayer.onPlayerComplete.first.then((_) {
          if (mounted && _playingWordId == word.id) {
            setState(() => _playingWordId = null);
          }
        });
        return;
      } catch (_) {
        if (mounted) setState(() => _playingWordId = null);
      }
    }
    try {
      final lookup = await widget.controller.lookupWord(word.english);
      final remoteAudio = lookup?['audioUrl']?.toString() ?? '';
      if (remoteAudio.isNotEmpty) {
        setState(() => _playingWordId = word.id);
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(remoteAudio));
        _audioPlayer.onPlayerComplete.first.then((_) {
          if (mounted && _playingWordId == word.id) {
            setState(() => _playingWordId = null);
          }
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      previewMessage(context, 'Chưa có âm thanh phát âm cho từ này.');
    }
  }

  Future<void> load({bool more = false}) async {
    final request = ++epoch;
    setState(() => loading = true);
    try {
      final values = await Future.wait([
        widget.controller.deck(widget.deckId),
        widget.controller.words(
          widget.deckId,
          query: search,
          cursor: more ? cursor : null,
        ),
      ]);
      if (!mounted || !widget.controller.active || request != epoch) return;
      final data = values[1] as Json;
      final loadedDeck = values[0] as VocabularyDeck;
      setState(() {
        deck = loadedDeck;
        if (loadedDeck.totalWords == 0) _statusFilter = 'ALL';
        final next = vocabularyItems(
          data['items'],
        ).map(VocabularyWord.new).toList();
        words = more ? [...words, ...next] : next;
        cursor = data['nextCursor'] as String?;
        error = null;
      });
    } catch (e) {
      if (mounted && request == epoch) {
        setState(() => error = widget.controller.message(e));
      }
    } finally {
      if (mounted && request == epoch) setState(() => loading = false);
    }
  }

  Future<void> editWord([VocabularyWord? word]) async {
    if (word == null) {
      final result = await previewPush<bool>(
        context,
        VocabularyBatchAddPage(
          controller: widget.controller,
          deckId: widget.deckId,
        ),
      );
      if (result == true && mounted) load();
      return;
    }
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => VocabularyWordEditDialog(
        controller: widget.controller,
        deckId: widget.deckId,
        word: word,
      ),
    );
    if (result == true && mounted) {
      showAppFeedback(
        context,
        'Đã lưu thay đổi của từ.',
        icon: Icons.check_circle_outline_rounded,
        success: true,
      );
      await load();
    }
  }

  Future<void> removeWord(VocabularyWord word) async {
    if (!await vocabularyConfirm(
      context,
      'Xóa từ “${word.english}”?',
      'Lịch sử ôn vẫn được giữ.',
    )) {
      return;
    }
    try {
      await widget.controller.deleteWord(word);
      if (mounted) load();
    } catch (e) {
      if (mounted) setState(() => error = widget.controller.message(e));
    }
  }

  Future<void> manage(String action, {BuildContext? callerContext}) async {
    final activeContext = callerContext ?? context;
    if (action == 'cover') {
      final current = deck;
      if (current == null || !current.canEditCover) return;
      final changed = await showDialog<bool>(
        context: activeContext,
        builder: (_) => _DeckCoverDialog(
          controller: widget.controller,
          deck: current,
        ),
      );
      if (changed == true && mounted && activeContext.mounted) {
        showAppFeedback(
          activeContext,
          'Đã cập nhật ảnh bìa.',
          icon: Icons.check_circle_outline_rounded,
          success: true,
        );
        await load();
      }
      return;
    }
    if (action == 'history') {
      await previewPush(
        activeContext,
        VocabularyHistoryPage(
          controller: widget.controller,
          deckId: widget.deckId,
        ),
      );
      return;
    }
    if (action == 'rename') {
      await showDialog<bool>(
        context: activeContext,
        builder: (context) =>
            _DeckForm(controller: widget.controller, deck: deck),
      );
      if (mounted) load();
      return;
    }
    if (action == 'delete' &&
        await vocabularyConfirm(
          activeContext,
          'Xóa bộ từ này?',
          'Các từ sẽ được ẩn khỏi thư viện. Lịch sử ôn vẫn được giữ.',
        )) {
      try {
        await widget.controller.deleteDeck(deck!);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) setState(() => error = widget.controller.message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canPop = Navigator.of(context).canPop();
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double hPad = isNarrow ? 12 : AppSpacing.md;
    final double topChromeHeight =
        MediaQuery.paddingOf(context).top +
        LearningDetailTopBar.toolbarHeightOf(context);

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, _) {
        final String deckName = deck?.name ?? '';
        final CuratedDeckMatch? matchedTopic = resolveCuratedDeckMatch(
          deckName,
          widget.controller.curatedTopics,
        );
        final List<VocabularyWord> visibleWords = _filteredWords;
        final String filterKey = '$_statusFilter|${search.trim()}';
        final int totalWords = deck?.totalWords ?? words.length;
        final bool hasActiveFilter = totalWords > 0 &&
            (_statusFilter != 'ALL' || search.trim().isNotEmpty);
        final int rememberedWords = deck?.rememberedWords ??
            words.where((w) => w.learningState == 'REMEMBERED').length;

        return LookupScope(
          enabled: true,
          defaultSource: switch (deck?.systemKey) {
            'READING_WORDS' => 'reading',
            'LISTENING_WORDS' => 'listening',
            'SPEAKING_WORDS' => 'speaking',
            'GRAMMAR_WORDS' => 'grammar',
            'WRITING_WORDS' => 'writing',
            'AI_TUTOR_WORDS' => 'ai_tutor',
            _ => 'general',
          },
          vocabulary: widget.controller,
          child: Builder(
            builder: (BuildContext context) {
              final Widget scaffold = Scaffold(
          backgroundColor: AppColors.grey25,
          bottomNavigationBar: VocabularyDeckBottomDock(
            hasActiveAttempt: deck?.activeAttemptId != null,
            horizontalPadding: hPad,
            onStartReview:
                deck == null || deck!.totalWords == 0 || widget.controller.busy
                ? null
                : () async {
                    await openVocabularyReview(
                      context,
                      widget.controller,
                      widget.deckId,
                    );
                    if (mounted) load();
                  },
          ),
          body: Stack(
            children: <Widget>[
              CustomScrollView(
                controller: _scrollController,
                primary: false,
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: CuratedTopicHeroBackdrop(
                            imageUrl:
                                deck?.coverImageUrl ?? matchedTopic?.imageUrl,
                            slug: matchedTopic?.slug ?? '',
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(height: topChromeHeight),
                            VocabularyDeckHeroHeader(
                              deckName: deckName,
                              matchedTopic: matchedTopic,
                              totalWords: totalWords,
                              rememberedWords: rememberedWords,
                            ),
                            const SizedBox(height: 14),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: hPad),
                              child: ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _searchController,
                                builder:
                                    (
                                      BuildContext context,
                                      TextEditingValue searchVal,
                                      _,
                                    ) => CuratedTopicControlCard(
                                      searchController: _searchController,
                                      hasSearchText: searchVal.text.isNotEmpty,
                                      onSearchChanged: _onSearchChanged,
                                      onClearSearch: _clearSearch,
                                      tabs: _statusTabs(),
                                      selectedPosKey:
                                          totalWords == 0 ? 'ALL' : _statusFilter,
                                      onSelectPos: totalWords == 0
                                          ? null
                                          : _selectStatusFilter,
                                      searchFieldKey: const ValueKey<String>(
                                        'vocabulary-deck-search',
                                      ),
                                      clearSearchKey: const ValueKey<String>(
                                        'vocabulary-deck-search-clear',
                                      ),
                                      tabKeyPrefix: 'deck-status-',
                                      hintText: 'Tìm từ hoặc nghĩa trong bộ...',
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
                      child: VocabularyPendingNotice(
                        controller: widget.controller,
                        onResolved: () => load(),
                      ),
                    ),
                  ),
                  if (error != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
                        child: LearningError(error!, retry: () => load()),
                      ),
                    ),
                  if (loading && words.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary500,
                          ),
                        ),
                      ),
                    )
                  else ...<Widget>[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 10),
                        child: VocabularyDeckMetaBar(
                          totalWords: totalWords,
                          rememberedWords: rememberedWords,
                          visibleCount: visibleWords.length,
                          totalLoadedCount: words.length,
                          hasActiveFilter: hasActiveFilter,
                          hideMeanings: _hideMeanings,
                          onResetFilters: _resetFilters,
                          onToggleHideMeanings: _toggleHideMeanings,
                          onAddWord: widget.controller.busy
                              ? null
                              : () => editWord(),
                        ),
                      ),
                    ),
                    if (visibleWords.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            hPad,
                            4,
                            hPad,
                            AppSpacing.md,
                          ),
                          child: FilterRevealBox(
                            filterKey: filterKey,
                            child: VocabularyDeckEmptyCard(
                              hasFilter: hasActiveFilter,
                              onResetFilters: _resetFilters,
                              onAddWord: widget.controller.busy
                                  ? null
                                  : () => editWord(),
                            ),
                          ),
                        ),
                      )
                    else
                      FilterRevealSliver(
                        filterKey: filterKey,
                        sliverBuilder:
                            (BuildContext context, Animation<double> reveal) =>
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    hPad,
                                    0,
                                    hPad,
                                    cursor != null ? 8 : AppSpacing.md,
                                  ),
                                  sliver: SliverList.separated(
                                    itemCount: visibleWords.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (
                                      BuildContext context,
                                      int index,
                                    ) {
                                      final VocabularyWord word =
                                          visibleWords[index];
                                      return FadeTransition(
                                        opacity: reveal,
                                        child: VocabularyWordCard(
                                          key: ValueKey<String>(
                                            'deck-word-${word.id}',
                                          ),
                                          english: word.english,
                                          phonetic: word.field('phonetic'),
                                          partOfSpeech: word.field(
                                            'partOfSpeech',
                                          ),
                                          meaning: word.meaning,
                                          example: word.field('example'),
                                          translation: word.field(
                                            'translation',
                                          ),
                                          imageUrl: resolveDeckWordImageUrl(
                                            word,
                                            matchedTopic,
                                          ),
                                          learningState: word.learningState,
                                          isPlaying:
                                              _playingWordId == word.id,
                                          onPlayAudio: () => _playAudio(word),
                                          hideMeaning:
                                              _hideMeanings &&
                                              !_revealedWordIds.contains(
                                                word.id,
                                              ),
                                          onRevealMeaning: _hideMeanings
                                              ? () => setState(
                                                    () => _revealedWordIds.add(
                                                      word.id,
                                                    ),
                                                  )
                                              : null,
                                          topAction: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: const Color(0xF5FFFFFF),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFFE4E9F0),
                                              ),
                                              boxShadow: AppShadows.level1,
                                            ),
                                            child: PopupMenuButton<String>(
                                              key: ValueKey<String>(
                                                'vocabulary-word-menu-${word.id}',
                                              ),
                                              tooltip: 'Quản lý từ',
                                              padding: EdgeInsets.zero,
                                              icon: const FigmaAsset(
                                                'word-list/imgVuesaxOutlineMore',
                                                size: 18,
                                              ),
                                              onSelected: (String action) =>
                                                  action == 'edit'
                                                  ? editWord(word)
                                                  : removeWord(word),
                                              itemBuilder: (_) =>
                                                  <PopupMenuEntry<String>>[
                                                    const PopupMenuItem<String>(
                                                      value: 'edit',
                                                      child: Row(
                                                        children: <Widget>[
                                                          Icon(
                                                            Icons
                                                                .edit_outlined,
                                                            size: 18,
                                                            color: AppColors
                                                                .grey800,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text('Chỉnh sửa'),
                                                        ],
                                                      ),
                                                    ),
                                                    const PopupMenuItem<String>(
                                                      value: 'delete',
                                                      child: Row(
                                                        children: <Widget>[
                                                          Icon(
                                                            Icons
                                                                .delete_outline,
                                                            size: 18,
                                                            color: AppColors
                                                                .error200,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text(
                                                            'Xóa',
                                                            style: TextStyle(
                                                              color: AppColors
                                                                  .error200,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                      ),
                    if (cursor != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            hPad,
                            4,
                            hPad,
                            AppSpacing.md,
                          ),
                          child: Center(
                            child: OutlinedButton.icon(
                              onPressed: loading
                                  ? null
                                  : () => load(more: true),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary700,
                                side: const BorderSide(
                                  color: AppColors.grey200,
                                ),
                                backgroundColor: AppColors.surfaceLight,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 11,
                                ),
                              ),
                              icon: loading
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary600,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.expand_more_rounded,
                                      size: 18,
                                    ),
                              label: const Text('Xem thêm từ'),
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: VocabularyDeckTopBar(
                  scrolled: _scrolled,
                  deckName: deckName,
                  canPop: canPop,
                  showMenu: deck != null,
                  canEditCover: deck?.canEditCover ?? false,
                  onBack: () => Navigator.of(context).maybePop(),
                  onMenuSelected: (action) =>
                      manage(action, callerContext: context),
                ),
              ),
            ],
          ),
        );

              return ValueListenableBuilder<bool>(
                valueListenable: _scrolled,
                builder: (BuildContext context, bool isScrolled, Widget? child) =>
                    AnnotatedRegion<SystemUiOverlayStyle>(
                      value: isScrolled ? _darkOverlay : _lightOverlay,
                      child: child!,
                    ),
                child: scaffold,
              );
            },
          ),
        );
      },
    );
  }
}

Future<bool> vocabularyConfirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đồng ý'),
          ),
        ],
      ),
    ) ??
    false;



class VocabularyHistoryPage extends StatefulWidget {
  const VocabularyHistoryPage({
    super.key,
    required this.controller,
    this.deckId,
  });
  final VocabularyController controller;
  final String? deckId;
  @override
  State<VocabularyHistoryPage> createState() => _VocabularyHistoryPageState();
}

class _VocabularyHistoryPageState extends State<VocabularyHistoryPage> {
  List<Json> items = [];
  String? cursor, error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool more = false}) async {
    setState(() => loading = true);
    try {
      final result = await widget.controller.history(
        deckId: widget.deckId,
        cursor: more ? cursor : null,
      );
      if (!mounted || !widget.controller.active) return;
      setState(() {
        final next = vocabularyItems(result['items']);
        items = more ? [...items, ...next] : next;
        cursor = result['nextCursor'] as String?;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = widget.controller.message(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => FigmaPage(
    title: 'Lịch sử ôn từ',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.controller.stale)
          const Text('Dữ liệu đã lưu · chưa đồng bộ'),
        if (error != null) LearningError(error!, retry: () => load()),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (!loading && items.isEmpty) const Text('Chưa có lượt ôn từ.'),
        for (final row in items) ...[
          LearningCard(
            children: [
              learningHeading(
                (row['deckSnapshot'] as Map?)?['name'] as String? ?? 'Bộ từ',
                size: 22,
              ),
              Text(
                row['status'] == 'IN_PROGRESS'
                    ? 'Đang ôn'
                    : row['status'] == 'ABANDONED'
                    ? 'Đã dừng sớm'
                    : 'Đã kết thúc lượt',
              ),
              Text(
                '${(row['counts'] as Map?)?['reviewedCount'] ?? 0} từ đã ôn · ${(row['counts'] as Map?)?['skippedCount'] ?? 0} bỏ qua',
              ),
              CustomAppButton(
                key: ValueKey('vocabulary-history-${row['id']}'),
                text: row['status'] == 'IN_PROGRESS'
                    ? 'Tiếp tục'
                    : 'Xem kết quả',
                onPressed: () async {
                  await previewPush(
                    context,
                    VocabularyReviewPage(
                      controller: widget.controller,
                      attemptId: row['id'] as String,
                    ),
                  );
                  if (mounted) load();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (cursor != null)
          TextButton(
            onPressed: loading ? null : () => load(more: true),
            child: const Text('Xem thêm lịch sử'),
          ),
      ],
    ),
  );
}

