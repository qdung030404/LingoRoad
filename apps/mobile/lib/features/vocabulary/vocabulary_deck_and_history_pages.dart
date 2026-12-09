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
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.surfaceLight,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  static final SystemUiOverlayStyle _darkOverlay = SystemUiOverlayStyle.dark
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.surfaceLight,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);
  final TextEditingController _searchController = TextEditingController();
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();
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
    _tts.dispose();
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
      CuratedPosFilterTab(
        key: 'ALL',
        label: AppLocalizations.current.tr('common.actions.all'),
        count: allCount,
      ),
      CuratedPosFilterTab(
        key: 'NEEDS_REVIEW',
        label: AppLocalizations.current.tr(
          'vocabulary.deckDetail.statusNeedsReview',
        ),
        count: needsReviewCount,
      ),
      CuratedPosFilterTab(
        key: 'REMEMBERED',
        label: AppLocalizations.current.tr(
          'vocabulary.deckDetail.statusRemembered',
        ),
        count: rememberedCount,
      ),
    ];
  }

  Future<void> _playAudio(VocabularyWord word) async {
    if (word.english.trim().isEmpty) return;
    setState(() => _playingWordId = word.id);
    final spoken = await _tts.speak(word.english);
    if (mounted && _playingWordId == word.id) {
      setState(() => _playingWordId = null);
      if (!spoken) {
        previewMessage(context, VocabularyTtsHelper.unavailableMessage);
      }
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
        context.tr('vocabulary.deckDetail.wordSaved'),
        icon: Icons.check_circle_outline_rounded,
        success: true,
      );
      await load();
    }
  }

  Future<void> removeWord(VocabularyWord word) async {
    if (!await vocabularyConfirm(
      context,
      context.tr(
        'vocabulary.deckDetail.deleteWordTitle',
        args: <String, Object?>{'word': word.english},
      ),
      context.tr('vocabulary.deckDetail.deleteWordMessage'),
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
          activeContext.tr('vocabulary.deckDetail.coverUpdated'),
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
          activeContext.tr('vocabulary.deckDetail.deleteDeckTitle'),
          activeContext.tr('vocabulary.deckDetail.deleteDeckMessage'),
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

    return AiTutorScreenPolicy(
      bottomClearance: 82,
      child: AnimatedBuilder(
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
                            AppSpacing.gapH14,
                            Padding(
                              padding: AppSpacing.symmetric(horizontal: hPad),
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
                                      hintText: context.tr(
                                        'vocabulary.deckDetail.searchHint',
                                      ),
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
                      padding: AppSpacing.fromLTRB(hPad, AppSpacing.s10, hPad, 0),
                      child: VocabularyPendingNotice(
                        controller: widget.controller,
                        onResolved: () => load(),
                      ),
                    ),
                  ),
                  if (error != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: AppSpacing.fromLTRB(
                          hPad,
                          AppSpacing.s12,
                          hPad,
                          0,
                        ),
                        child: LearningError(error!, retry: () => load()),
                      ),
                    ),
                  if (loading && words.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: AppSpacing.vertical48,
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
                        padding: AppSpacing.fromLTRB(
                          hPad,
                          AppSpacing.s12,
                          hPad,
                          AppSpacing.s10,
                        ),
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
                          padding: AppSpacing.fromLTRB(
                            hPad,
                            AppSpacing.xs,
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
                                  padding: AppSpacing.fromLTRB(
                                    hPad,
                                    0,
                                    hPad,
                                    cursor != null
                                        ? AppSpacing.sm
                                        : AppSpacing.md,
                                  ),
                                  sliver: SliverList.separated(
                                    itemCount: visibleWords.length,
                                    separatorBuilder: (_, _) =>
                                        AppSpacing.gapH12,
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
                                              color: AppColors.white96,
                                              borderRadius: AppRadius.smRadius,
                                              border: AppBorders.subtle,
                                              boxShadow: AppShadows.level1,
                                            ),
                                            child: PopupMenuButton<String>(
                                              key: ValueKey<String>(
                                                'vocabulary-word-menu-${word.id}',
                                              ),
                                              tooltip: context.tr(
                                                'vocabulary.deckDetail.manageWordTooltip',
                                              ),
                                              padding: AppSpacing.zero,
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
                                                    PopupMenuItem<String>(
                                                      value: 'edit',
                                                      child: Row(
                                                        children: <Widget>[
                                                          const Icon(
                                                            Icons
                                                                .edit_outlined,
                                                            size: 18,
                                                            color: AppColors
                                                                .grey800,
                                                          ),
                                                          AppSpacing.gapW8,
                                                          Text(
                                                            context.tr(
                                                              'vocabulary.deckDetail.edit',
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    PopupMenuItem<String>(
                                                      value: 'delete',
                                                      child: Row(
                                                        children: <Widget>[
                                                          const Icon(
                                                            Icons
                                                                .delete_outline,
                                                            size: 18,
                                                            color: AppColors
                                                                .error200,
                                                          ),
                                                          AppSpacing.gapW8,
                                                          Text(
                                                            context.tr(
                                                              'common.actions.delete',
                                                            ),
                                                            style: AppTextStyles
                                                                .custom(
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
                          padding: AppSpacing.fromLTRB(
                            hPad,
                            AppSpacing.xs,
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
                                side: AppBorders.outlineSide,
                                backgroundColor: AppColors.surfaceLight,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppRadius.cardSm,
                                ),
                                padding: AppSpacing.horizontal18.copyWith(
                                  top: AppSpacing.s11,
                                  bottom: AppSpacing.s11,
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
                              label: Text(
                                context.tr(
                                  'vocabulary.deckDetail.loadMoreWords',
                                ),
                              ),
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
      ),
    );
  }
}
