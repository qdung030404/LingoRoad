part of 'vocabulary_pages.dart';

class VocabularyWordsTab extends StatefulWidget {
  const VocabularyWordsTab({
    super.key,
    required this.controller,
    this.offlineDictionary,
  });
  final VocabularyController controller;
  final OfflineDictionaryController? offlineDictionary;
  @override
  State<VocabularyWordsTab> createState() => _VocabularyWordsTabState();
}

class _VocabularyWordsTabState extends State<VocabularyWordsTab> {
  final TextEditingController _searchController = TextEditingController();
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();
  String search = '';
  String? error;
  bool loading = true;
  bool _speakingLookup = false;
  List<VocabularyDeck> _allDecks = const [];
  List<({VocabularyDeck deck, VocabularyWord word})> _matchedWords = const [];
  Json? _lookupResult;
  Timer? timer;
  int epoch = 0;
  late int _seenMutationVersion;
  @override
  void initState() {
    super.initState();
    _listenToController();
    load();
  }

  @override
  void didUpdateWidget(covariant VocabularyWordsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_reloadAfterMutation);
    _listenToController();
    load();
  }

  void _listenToController() {
    final controller = widget.controller;
    _seenMutationVersion = controller.mutationVersion;
    controller.addListener(_reloadAfterMutation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller == controller) {
        unawaited(controller.fetchCuratedTopics());
      }
    });
  }

  void _reloadAfterMutation() {
    final version = widget.controller.mutationVersion;
    if (version == _seenMutationVersion) return;
    _seenMutationVersion = version;
    load();
  }

  static bool _hasLookupMeanings(Json? raw) {
    if (raw == null) return false;
    final meanings = raw['meanings'];
    if (meanings is List) {
      return meanings.any(
        (m) => m is Map && (m['definition']?.toString().trim().isNotEmpty ?? false),
      );
    }
    return raw['meaning']?.toString().trim().isNotEmpty ?? false;
  }

  Future<List<({VocabularyDeck deck, VocabularyWord word})>> _searchSavedWords(
    String trimmed,
    List<VocabularyDeck> candidateDecks,
  ) async {
    if (candidateDecks.isEmpty) return const [];
    final lower = trimmed.toLowerCase();
    final hits = <({VocabularyDeck deck, VocabularyWord word})>[];
    final seen = <String>{};
    final responses = await Future.wait(
      candidateDecks.take(20).map((deck) async {
        try {
          final res = await widget.controller.words(deck.id, query: trimmed);
          final items = vocabularyItems(
            res['items'],
          ).map(VocabularyWord.new).toList();
          return (deck: deck, words: items);
        } catch (_) {
          return (deck: deck, words: const <VocabularyWord>[]);
        }
      }),
    );
    for (final entry in responses) {
      for (final word in entry.words) {
        if (!word.english.toLowerCase().contains(lower) &&
            !word.meaning.toLowerCase().contains(lower)) {
          continue;
        }
        final key = '${entry.deck.id}:${word.id}';
        if (seen.add(key)) {
          hits.add((deck: entry.deck, word: word));
          if (hits.length >= 12) return hits;
        }
      }
    }
    return hits;
  }

  Future<void> _speakLookupWord(String word) async {
    final clean = word.trim();
    if (clean.isEmpty || _speakingLookup) return;
    setState(() => _speakingLookup = true);
    try {
      final spoken = await _tts.speak(clean);
      if (!spoken && mounted) {
        previewMessage(context, VocabularyTtsHelper.unavailableMessage);
      }
    } finally {
      if (mounted) setState(() => _speakingLookup = false);
    }
  }

  Future<Json?> _lookupQuickDictionary(String trimmed) async {
    final offlineDict = widget.offlineDictionary;
    if (offlineDict != null && offlineDict.isInstalled) {
      final exact = await offlineDict.lookupWord(trimmed, recordHistory: false);
      if (exact != null && exact.senses.isNotEmpty) {
        return exact.toLookupJson();
      }
      final hits = await offlineDict.search(
        trimmed,
        direction: DictionaryDirection.auto,
        limit: 1,
      );
      if (hits.isNotEmpty) {
        final matched = await offlineDict.lookupWord(
          hits.first.word,
          recordHistory: false,
        );
        if (matched != null && matched.senses.isNotEmpty) {
          return matched.toLookupJson();
        }
      }
      return null;
    }
    return widget.controller.lookupWord(trimmed, noAi: true);
  }

  Future<void> load({bool more = false}) async {
    final request = ++epoch;
    final trimmed = search.trim();
    setState(() {
      loading = true;
      if (trimmed.isEmpty) {
        _matchedWords = const [];
        _lookupResult = null;
      }
    });
    try {
      if (trimmed.isEmpty) {
        await widget.controller.loadDecks(
          query: '',
          cursor: more ? widget.controller.nextCursor : null,
        );
        if (mounted && request == epoch) {
          setState(() {
            _allDecks = List<VocabularyDeck>.of(widget.controller.decks);
            _matchedWords = const [];
            _lookupResult = null;
            error = null;
          });
        }
        return;
      }

      if (more) {
        await widget.controller.loadDecks(
          query: trimmed,
          cursor: widget.controller.nextCursor,
        );
        if (mounted && request == epoch) setState(() => error = null);
        return;
      }

      final candidateDecks = _allDecks.isNotEmpty
          ? _allDecks
          : List<VocabularyDeck>.of(widget.controller.decks);
      final lookupFuture = trimmed.length >= 2 && trimmed.length <= 60
          ? _lookupQuickDictionary(trimmed)
          : Future<Json?>.value(null);
      final wordsFuture = _searchSavedWords(trimmed, candidateDecks);
      final decksFuture = widget.controller.loadDecks(query: trimmed);
      await decksFuture;
      final matchedWords = await wordsFuture;
      final lookup = await lookupFuture;
      if (mounted && request == epoch) {
        setState(() {
          _matchedWords = matchedWords;
          _lookupResult = _hasLookupMeanings(lookup) ? lookup : null;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && request == epoch) {
        setState(() => error = widget.controller.message(e));
      }
    } finally {
      if (mounted && request == epoch) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_reloadAfterMutation);
    timer?.cancel();
    _searchController.dispose();
    _tts.dispose();
    super.dispose();
  }

  Future<void> _openDeck(VocabularyDeck deck) async {
    final beforeMutation = widget.controller.mutationVersion;
    final beforeSummary = widget.controller.summaryRefreshVersion;
    final changed = await previewPush<bool>(
      context,
      VocabularyDeckPage(
        controller: widget.controller,
        deckId: deck.id,
      ),
    );
    if (mounted &&
        widget.controller.mutationVersion == beforeMutation &&
        (changed == true ||
            widget.controller.summaryRefreshVersion != beforeSummary)) {
      load();
    }
  }

  @override
  Widget build(BuildContext context) => FigmaPage(
    child: CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedBuilder(
                  animation: widget.controller,
                  builder: (context, _) => WordCollectionHeader(
                    addKey: const Key('vocabularyAddDeck'),
                    onAdd: widget.controller.busy
                        ? null
                        : () => showDialog<bool>(
                            context: context,
                            builder: (context) =>
                                _DeckForm(controller: widget.controller),
                          ),
                    onHistory: () => previewPush(
                      context,
                      VocabularyHistoryPage(controller: widget.controller),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                WordCollectionSearch(
                  fieldKey: const Key('vocabularySearch'),
                  controller: _searchController,
                  onChanged: (value) {
                    search = value;
                    timer?.cancel();
                    if (value.isEmpty) {
                      load();
                    } else {
                      timer = Timer(const Duration(milliseconds: 250), load);
                    }
                  },
                ),
                if (widget.offlineDictionary != null)
                  ListenableBuilder(
                    listenable: widget.offlineDictionary!,
                    builder: (context, _) {
                      final dict = widget.offlineDictionary!;
                      if (dict.isInstalled) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Material(
                          color: DictionaryFloatingBubble.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            key: const Key('vocabularyOfflineDictBanner'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => unawaited(
                              showDictionaryDownloadDialog(
                                context: context,
                                controller: dict,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: DictionaryFloatingBubble.accentBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
                                    color: DictionaryFloatingBubble.accentColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Tải gói từ điển Anh ↔ Việt để tra từ & dịch câu không cần mạng',
                                      style: designText(
                                        12.5,
                                        weight: FontWeight.w600,
                                        color: DictionaryFloatingBubble
                                            .accentInk,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.download_rounded,
                                    size: 18,
                                    color: DictionaryFloatingBubble.accentColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 16),
                VocabularyPendingNotice(
                  controller: widget.controller,
                  onResolved: () => load(),
                ),
                if (error != null) LearningError(error!, retry: () => load()),
                if (loading) const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final controller = widget.controller;
            final isSearching = search.trim().isNotEmpty;
            final deckById = <String, VocabularyDeck>{
              for (final d in controller.decks) d.id: d,
            };
            if (isSearching) {
              for (final hit in _matchedWords) {
                deckById.putIfAbsent(hit.deck.id, () => hit.deck);
              }
            }
            final decks = deckById.values.toList();
            final hasAnyResults =
                decks.isNotEmpty ||
                _matchedWords.isNotEmpty ||
                _lookupResult != null;
            final covers = <String, String>{};
            for (final topic in controller.curatedTopics) {
              final id = controller.getClonedDeckId(topic['id']?.toString() ?? '');
              if (id != null) covers[id] = curatedTopicImageUrl(topic);
            }
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              sliver: SliverMainAxisGroup(
                slivers: [
                  if (!loading && error == null && !hasAnyResults)
                    SliverToBoxAdapter(
                      child: WordCollectionEmpty(searching: isSearching),
                    ),
                  if (isSearching && _matchedWords.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Từ đã lưu (${_matchedWords.length})',
                              style: designText(
                                13,
                                weight: FontWeight.w700,
                                color: AppColors.grey700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final hit in _matchedWords)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Material(
                                  color: AppColors.surfaceLight,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _openDeck(hit.deck),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.grey200,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        hit.word.english,
                                                        style: designText(
                                                          15,
                                                          weight:
                                                              FontWeight.w700,
                                                          color:
                                                              AppColors.grey900,
                                                        ),
                                                      ),
                                                    ),
                                                    if (hit
                                                        .word
                                                        .phonetic
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                      const SizedBox(width: 6),
                                                      Flexible(
                                                        child: Text(
                                                          hit.word.phonetic
                                                              .trim(),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: designText(
                                                            12.5,
                                                            color: AppColors
                                                                .grey600,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  hit.word.meaning,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: designText(
                                                    13.5,
                                                    color: AppColors.grey800,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.primary25,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    hit.deck.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: designText(
                                                      11.5,
                                                      weight: FontWeight.w600,
                                                      color:
                                                          AppColors.primary700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppColors.grey500,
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
                  if (isSearching && _lookupResult != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _QuickDictionarySearchCard(
                          key: const Key('vocabularyQuickLookupCard'),
                          query: search.trim(),
                          entry: _lookupResult!,
                          speaking: _speakingLookup,
                          onSpeak: _speakLookupWord,
                          onOpenLookup: () async {
                            final targetWord =
                                _lookupResult!['word']?.toString().trim() ??
                                search.trim();
                            await showContextualWordLookup(
                              context: context,
                              word: targetWord,
                              sentence: '',
                              source: 'general',
                              vocabulary: widget.controller,
                              offlineDictionary: widget.offlineDictionary,
                            );
                          },
                        ),
                      ),
                    ),
                  if (isSearching &&
                      decks.isNotEmpty &&
                      (_matchedWords.isNotEmpty || _lookupResult != null))
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Bộ từ (${decks.length})',
                          style: designText(
                            13,
                            weight: FontWeight.w700,
                            color: AppColors.grey700,
                          ),
                        ),
                      ),
                    ),
                  if (decks.isNotEmpty)
                    SliverList.builder(
                      itemCount: decks.length,
                      itemBuilder: (context, index) {
                        final deck = decks[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: VocabularyDeckCard(
                            deck: deck,
                            cover: deck.coverImageUrl ?? covers[deck.id],
                            onTap: () => _openDeck(deck),
                          ),
                        );
                      },
                    ),
                  if (widget.controller.nextCursor != null)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: loading ? null : () => load(more: true),
                        child: const Text('Xem thêm bộ từ'),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );
}

