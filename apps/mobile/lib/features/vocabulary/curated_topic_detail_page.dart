import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_detail_header.dart';
import '../learning/learning_pages.dart' show LearningError;
import '../learning/learning_widgets.dart';
import 'curated_photo_credits.dart';
import 'curated_topic_detail_widgets.dart';
import 'curated_vocabulary_photos.dart';
import 'vocabulary_controller.dart';
import 'vocabulary_word_card.dart';

String _normalizePosGroup(String? raw) {
  final String clean = raw?.trim().toLowerCase() ?? '';
  if (clean.isEmpty) return '';
  if (clean == 'noun' || clean == 'n' || clean == 'danh từ') return 'Danh từ';
  if (clean == 'verb' || clean == 'v' || clean == 'động từ') return 'Động từ';
  if (clean == 'adjective' || clean == 'adj' || clean == 'tính từ') {
    return 'Tính từ';
  }
  if (clean == 'adverb' || clean == 'adv' || clean == 'trạng từ') {
    return 'Trạng từ';
  }
  if (clean == 'preposition' || clean == 'prep' || clean == 'giới từ') {
    return 'Giới từ';
  }
  return raw!.trim();
}

int _posSortRank(String label) {
  switch (label) {
    case 'Danh từ':
      return 0;
    case 'Động từ':
      return 1;
    case 'Tính từ':
      return 2;
    case 'Trạng từ':
      return 3;
    default:
      return 4;
  }
}

class CuratedTopicDetailPage extends StatefulWidget {
  const CuratedTopicDetailPage({
    super.key,
    required this.controller,
    required this.topic,
    this.onOpenDeck,
  });

  final VocabularyController controller;
  final Map<String, dynamic> topic;
  final ValueChanged<String>? onOpenDeck;

  @override
  State<CuratedTopicDetailPage> createState() => _CuratedTopicDetailPageState();
}

class _CuratedTopicDetailPageState extends State<CuratedTopicDetailPage> {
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
  AudioPlayer? _audioPlayer;
  StreamSubscription<void>? _audioCompleteSub;
  final WordPlaybackTracker _audioTracker = WordPlaybackTracker();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<Map<String, dynamic>> _words = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _filteredWords = <Map<String, dynamic>>[];
  List<CuratedPosFilterTab> _posTabs = const <CuratedPosFilterTab>[];

  bool _loading = true;
  String? _error;
  String _search = '';
  String _selectedPos = 'ALL';
  bool _hideMeanings = false;
  bool _isCloning = false;
  final Set<String> _revealedWordIds = <String>{};
  final Set<String> _bookmarkedWordIds = <String>{};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _loadWords();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _scrolled.dispose();
    _searchDebounce?.cancel();
    _searchController.dispose();
    _audioCompleteSub?.cancel();
    _audioPlayer?.dispose();
    _audioTracker.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final bool next =
        _scrollController.hasClients && _scrollController.offset > 18;
    if (mounted && next != _scrolled.value) {
      _scrolled.value = next;
    }
  }

  void _recomputePosTabs() {
    final Map<String, int> counts = <String, int>{};
    for (final Map<String, dynamic> w in _words) {
      final String pos = _normalizePosGroup(w['partOfSpeech']?.toString());
      if (pos.isNotEmpty) {
        counts[pos] = (counts[pos] ?? 0) + 1;
      }
    }
    final List<String> orderedKeys = counts.keys.toList()
      ..sort((String a, String b) {
        final int rankDiff = _posSortRank(a).compareTo(_posSortRank(b));
        return rankDiff != 0 ? rankDiff : a.compareTo(b);
      });
    _posTabs = <CuratedPosFilterTab>[
      CuratedPosFilterTab(key: 'ALL', label: 'Tất cả', count: _words.length),
      for (final String pos in orderedKeys)
        CuratedPosFilterTab(key: pos, label: pos, count: counts[pos]!),
    ];
    if (_selectedPos != 'ALL' && !counts.containsKey(_selectedPos)) {
      _selectedPos = 'ALL';
    }
  }

  void _recomputeFilteredWords() {
    final String q = _search.trim().toLowerCase();
    _filteredWords = _words.where((Map<String, dynamic> w) {
      if (_selectedPos != 'ALL') {
        final String pos = _normalizePosGroup(w['partOfSpeech']?.toString());
        if (pos != _selectedPos) return false;
      }
      if (q.isEmpty) return true;
      final String word = (w['word']?.toString() ?? '').toLowerCase();
      final String meaning = (w['meaningVi']?.toString() ?? '').toLowerCase();
      return word.contains(q) || meaning.contains(q);
    }).toList();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted || _search == value) return;
      setState(() {
        _search = value;
        _recomputeFilteredWords();
      });
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _search = '';
      _recomputeFilteredWords();
    });
  }

  void _selectPos(String nextKey) {
    final String target = (_selectedPos == nextKey && nextKey != 'ALL')
        ? 'ALL'
        : nextKey;
    if (target == _selectedPos) return;
    setState(() {
      _selectedPos = target;
      _recomputeFilteredWords();
    });
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _search = '';
      _selectedPos = 'ALL';
      _recomputeFilteredWords();
    });
  }

  void _toggleHideMeanings() {
    setState(() {
      _hideMeanings = !_hideMeanings;
      _revealedWordIds.clear();
    });
  }

  AudioPlayer _ensureAudioPlayer() {
    final AudioPlayer? existing = _audioPlayer;
    if (existing != null) return existing;
    final AudioPlayer created = AudioPlayer();
    _audioPlayer = created;
    _audioCompleteSub = created.onPlayerComplete.listen((_) {
      if (mounted) {
        _audioTracker.setPlaying(null);
      }
    });
    return created;
  }

  Future<void> _loadWords() async {
    final String slug = widget.topic['slug']?.toString() ?? '';
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final Map<String, dynamic> res = await widget.controller
          .loadCuratedTopicWords(slug, limit: 100);
      if (!mounted) return;
      if (res['items'] is List) {
        setState(() {
          _words = (res['items'] as List)
              .whereType<Map>()
              .map((Map e) => Map<String, dynamic>.from(e))
              .toList();
          _recomputePosTabs();
          _recomputeFilteredWords();
          _loading = false;
        });
      } else {
        setState(() {
          _words = <Map<String, dynamic>>[];
          _posTabs = const <CuratedPosFilterTab>[];
          _filteredWords = <Map<String, dynamic>>[];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = widget.controller.message(e);
          _loading = false;
        });
      }
    }
  }

  Future<void> _playAudio(Map<String, dynamic> word) async {
    final String? url = word['audioUrl']?.toString();
    final String? wordId = word['id']?.toString();
    if (url == null || url.isEmpty || wordId == null) return;

    try {
      _audioTracker.setPlaying(wordId);
      final AudioPlayer player = _ensureAudioPlayer();
      await player.stop();
      await player.play(UrlSource(url));
    } catch (_) {
      if (mounted && _audioTracker.currentId == wordId) {
        _audioTracker.setPlaying(null);
      }
    }
  }

  Future<void> _bookmarkWord(Map<String, dynamic> word) async {
    final VocabularyController ctrl = widget.controller;
    if (!ctrl.active) {
      previewMessage(
        context,
        'Vui lòng đăng nhập để lưu từ vào bộ từ cá nhân.',
      );
      return;
    }
    final String wordId = word['id']?.toString() ?? '';
    final String eng = word['word']?.toString() ?? '';
    if (eng.isEmpty) return;

    if (ctrl.decks.isEmpty) {
      try {
        await ctrl.loadDecks();
      } catch (_) {}
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.bottomSheetRadius,
      ),
      builder: (_) => _SaveWordToDeckSheet(
        controller: ctrl,
        word: word,
        onSaved: (String deckId, String deckName) {
          setState(() => _bookmarkedWordIds.add(wordId));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã lưu "$eng" vào bộ từ "$deckName"!'),
              backgroundColor: AppColors.primary700,
              action: widget.onOpenDeck != null
                  ? SnackBarAction(
                      label: 'Mở bộ từ',
                      textColor: Colors.white,
                      onPressed: () => widget.onOpenDeck!(deckId),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }

  Future<void> _cloneTopic() async {
    final String slug = widget.topic['slug']?.toString() ?? '';
    if (slug.isEmpty || _isCloning) return;

    setState(() => _isCloning = true);
    try {
      final Map<String, dynamic> res = await widget.controller
          .cloneCuratedTopic(slug);
      if (!mounted) return;
      final String? deckId = res['deckId']?.toString();
      final Object? count =
          res['importedWordsCount'] ?? widget.topic['totalWords'];
      final Object? name = res['deckName'] ?? widget.topic['titleVi'];

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã thêm $count từ vào bộ từ "$name"!'),
          backgroundColor: AppColors.primary700,
          action: deckId != null && widget.onOpenDeck != null
              ? SnackBarAction(
                  label: 'Mở bộ từ',
                  textColor: Colors.white,
                  onPressed: () => widget.onOpenDeck!(deckId),
                )
              : null,
        ),
      );
    } catch (e) {
      if (mounted) {
        previewMessage(context, widget.controller.message(e));
      }
    } finally {
      if (mounted) setState(() => _isCloning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String titleVi = widget.topic['titleVi']?.toString() ?? '';
    final String titleEn = widget.topic['titleEn']?.toString() ?? '';
    final String description = widget.topic['description']?.toString() ?? '';
    final String slug = widget.topic['slug']?.toString() ?? '';
    final String heroImageUrl = curatedTopicImageUrl(widget.topic);
    final int reportedTotal =
        int.tryParse(widget.topic['totalWords']?.toString() ?? '') ??
        _words.length;
    final int displayTotal = _words.isNotEmpty ? _words.length : reportedTotal;
    final String countBadgeLabel = '$displayTotal từ';

    final bool canPop = Navigator.of(context).canPop();
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double hPad = isNarrow ? 12 : AppSpacing.md;
    final double topChromeHeight =
        MediaQuery.paddingOf(context).top +
        LearningDetailTopBar.toolbarHeightOf(context);

    final List<Map<String, dynamic>> filtered = _filteredWords;
    final bool hasFilter = _selectedPos != 'ALL' || _search.trim().isNotEmpty;
    final String filterKey = '$_selectedPos|${_search.trim()}';

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, _) {
        final bool isCloned = widget.controller.isTopicCloned(titleVi);
        final String? clonedDeckId = widget.controller.getClonedDeckId(titleVi);
        final int savedIndividualCount = _words
            .where(
              (Map<String, dynamic> w) =>
                  _bookmarkedWordIds.contains(w['id']?.toString() ?? ''),
            )
            .length;

        final Widget scrollBody = CustomScrollView(
          controller: _scrollController,
          primary: false,
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: ClipRect(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          bottom: -114,
                          child: CuratedTopicHeroBackdrop(
                            imageUrl: heroImageUrl,
                            slug: slug,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(height: topChromeHeight),
                            CuratedTopicHeroHeader(
                              slug: slug,
                              titleEn: titleEn,
                              titleVi: titleVi,
                              description: description,
                            ),
                            const SizedBox(height: 14),
                          ],
                        ),
                      ],
                    ),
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
                              tabs: _posTabs,
                              selectedPosKey: _selectedPos,
                              onSelectPos: _selectPos,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_loading)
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
            else if (_error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(hPad),
                  child: LearningError(_error!, retry: _loadWords),
                ),
              )
            else ...<Widget>[
              if (_words.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
                    child: CuratedTopicMetaBar(
                      totalLoadedCount: _words.length,
                      visibleCount: filtered.length,
                      hasActiveFilter: hasFilter,
                      isCloned: isCloned,
                      savedIndividualCount: savedIndividualCount,
                      hideMeanings: _hideMeanings,
                      onResetFilters: _resetFilters,
                      onToggleHideMeanings: _toggleHideMeanings,
                    ),
                  ),
                ),
              if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 4, hPad, AppSpacing.md),
                    child: _CuratedFilterRevealBox(
                      filterKey: filterKey,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.grey100),
                        ),
                        child: Column(
                          children: <Widget>[
                            Text(
                              hasFilter
                                  ? 'Không tìm thấy từ phù hợp'
                                  : 'Chưa có từ nào trong chủ đề này.',
                              style: designHeading(15),
                              textAlign: TextAlign.center,
                            ),
                            if (hasFilter) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                'Thử từ khóa khác hoặc chuyển về bộ lọc "Tất cả".',
                                style: designText(13, color: AppColors.grey600),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                _CuratedFilterRevealSliver(
                  filterKey: filterKey,
                  sliverBuilder:
                      (
                        BuildContext context,
                        Animation<double> reveal,
                      ) => SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          hPad,
                          0,
                          hPad,
                          AppSpacing.lg,
                        ),
                        sliver: SliverList.builder(
                          itemCount: filtered.length,
                          itemBuilder: (BuildContext context, int index) {
                            final Map<String, dynamic> word = filtered[index];
                            final String wordId =
                                word['id']?.toString() ?? 'idx-$index';
                            final bool hasAudio =
                                word['audioUrl'] != null &&
                                word['audioUrl'].toString().isNotEmpty;
                            final bool hiddenCardMeaning =
                                _hideMeanings &&
                                !_revealedWordIds.contains(wordId);

                            final Widget card = Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: ValueListenableBuilder<bool>(
                                valueListenable: _audioTracker.listen(wordId),
                                builder:
                                    (
                                      BuildContext context,
                                      bool isPlaying,
                                      _,
                                    ) => VocabularyWordCard(
                                      english: word['word']?.toString() ?? '',
                                      phonetic: word['phonetic']?.toString(),
                                      partOfSpeech: word['partOfSpeech']
                                          ?.toString(),
                                      meaning:
                                          word['meaningVi']?.toString() ?? '',
                                      example: word['exampleEn']?.toString(),
                                      translation: word['exampleVi']
                                          ?.toString(),
                                      imageUrl: curatedWordImageUrl(slug, word),
                                      isPlaying: isPlaying,
                                      onPlayAudio: hasAudio
                                          ? () => _playAudio(word)
                                          : null,
                                      isBookmarked:
                                          isCloned ||
                                          _bookmarkedWordIds.contains(wordId),
                                      onBookmark: () => _bookmarkWord(word),
                                      hideMeaning: hiddenCardMeaning,
                                      onRevealMeaning: () => setState(
                                        () => _revealedWordIds.add(wordId),
                                      ),
                                    ),
                              ),
                            );

                            return AnimatedBuilder(
                              animation: reveal,
                              builder: (BuildContext _, Widget? built) =>
                                  Transform.translate(
                                    offset: Offset(0, 10 * (1 - reveal.value)),
                                    child: built,
                                  ),
                              child: card,
                            );
                          },
                        ),
                      ),
                ),
            ],
            SliverToBoxAdapter(child: CuratedPhotoCreditsButton(slug: slug)),
          ],
        );

        return ValueListenableBuilder<bool>(
          valueListenable: _scrolled,
          child: scrollBody,
          builder: (BuildContext context, bool isScrolled, Widget? child) {
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: isScrolled ? _darkOverlay : _lightOverlay,
              child: Scaffold(
                backgroundColor: AppColors.grey25,
                body: Stack(
                  children: <Widget>[
                    child!,
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LearningDetailTopBar(
                        scrolled: isScrolled,
                        title: isScrolled && titleVi.isNotEmpty
                            ? titleVi
                            : 'Chi tiết từ vựng',
                        badgeLabel: countBadgeLabel,
                        onBack: canPop
                            ? () => Navigator.of(context).maybePop()
                            : null,
                      ),
                    ),
                  ],
                ),
                bottomNavigationBar: CuratedTopicBottomDock(
                  isCloned: isCloned,
                  isCloning: _isCloning,
                  totalWordsLabel: displayTotal > 0 ? '$displayTotal' : '',
                  horizontalPadding: hPad,
                  onClone: _cloneTopic,
                  onOpenClonedDeck:
                      clonedDeckId != null && widget.onOpenDeck != null
                      ? () => widget.onOpenDeck!(clonedDeckId)
                      : null,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _CuratedFilterRevealSliver extends StatefulWidget {
  const _CuratedFilterRevealSliver({
    required this.filterKey,
    required this.sliverBuilder,
  });

  final String filterKey;
  final Widget Function(BuildContext context, Animation<double> reveal)
  sliverBuilder;

  @override
  State<_CuratedFilterRevealSliver> createState() =>
      _CuratedFilterRevealSliverState();
}

class _CuratedFilterRevealSliverState extends State<_CuratedFilterRevealSliver>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.2,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant _CuratedFilterRevealSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(
      opacity: _opacity,
      sliver: widget.sliverBuilder(context, _curved),
    );
  }
}

class _CuratedFilterRevealBox extends StatefulWidget {
  const _CuratedFilterRevealBox({required this.filterKey, required this.child});

  final String filterKey;
  final Widget child;

  @override
  State<_CuratedFilterRevealBox> createState() =>
      _CuratedFilterRevealBoxState();
}

class _CuratedFilterRevealBoxState extends State<_CuratedFilterRevealBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(covariant _CuratedFilterRevealBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.2, end: 1).animate(_curved),
      child: widget.child,
    );
  }
}

class _SaveWordToDeckSheet extends StatefulWidget {
  const _SaveWordToDeckSheet({
    required this.controller,
    required this.word,
    required this.onSaved,
  });

  final VocabularyController controller;
  final Map<String, dynamic> word;
  final void Function(String deckId, String deckName) onSaved;

  @override
  State<_SaveWordToDeckSheet> createState() => _SaveWordToDeckSheetState();
}

class _SaveWordToDeckSheetState extends State<_SaveWordToDeckSheet> {
  String? _savingDeckId;
  String? _error;

  Future<void> _saveToDeck(String deckId, String deckName) async {
    if (_savingDeckId != null) return;
    setState(() {
      _savingDeckId = deckId;
      _error = null;
    });

    final Map<String, dynamic> w = widget.word;
    final String eng = w['word']?.toString() ?? '';
    final String meaning = w['meaningVi']?.toString() ?? '';
    final String? phonetic = w['phonetic']?.toString();
    final String? pos = w['partOfSpeech']?.toString();
    final String? example = w['exampleEn']?.toString();
    final String? translation = w['exampleVi']?.toString();
    final String? imageUrl = w['imageUrl']?.toString();

    try {
      await widget.controller.createWord(deckId, <String, dynamic>{
        'english': eng,
        'meaning': meaning,
        if (phonetic != null && phonetic.isNotEmpty) 'phonetic': phonetic,
        if (pos != null && pos.isNotEmpty) 'partOfSpeech': pos,
        if (example != null && example.isNotEmpty) 'example': example,
        if (translation != null && translation.isNotEmpty)
          'translation': translation,
        if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        'acceptedAnswers': <String>[eng.toLowerCase()],
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved(deckId, deckName);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = widget.controller.message(e);
          _savingDeckId = null;
        });
      }
    }
  }

  Future<void> _createNewDeck() async {
    final TextEditingController nameCtrl = TextEditingController();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Tạo bộ từ mới'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Nhập tên bộ từ (ví dụ: Từ cần nhớ)',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Tạo và lưu'),
          ),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty && mounted) {
      final String name = nameCtrl.text.trim();
      try {
        final Map<String, dynamic> res = await widget.controller.createDeck(
          name,
        );
        final String? deckId =
            res['deck']?['id']?.toString() ??
            res['receipt']?['commandId']?.toString();
        await widget.controller.loadDecks();
        final found = widget.controller.decks
            .where((d) => d.name == name)
            .firstOrNull;
        final String? targetId = found?.id ?? deckId;
        if (targetId != null) {
          await _saveToDeck(targetId, name);
        }
      } catch (e) {
        if (mounted) setState(() => _error = widget.controller.message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String eng = widget.word['word']?.toString() ?? '';
    final decks = widget.controller.decks;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.grey200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Lưu từ vào bộ từ', style: designHeading(18)),
                      const SizedBox(height: 2),
                      Text(
                        'Lưu "$eng" vào kho từ vựng cá nhân của bạn',
                        style: designText(13, color: AppColors.grey600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: designText(13, color: AppColors.error100),
                ),
              ),
            if (decks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    children: <Widget>[
                      Text(
                        'Bạn chưa có bộ từ nào.',
                        style: designText(14, color: AppColors.grey600),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Tạo bộ từ đầu tiên'),
                        onPressed: _createNewDeck,
                      ),
                    ],
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: decks.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.grey100),
                  itemBuilder: (BuildContext context, int i) {
                    final d = decks[i];
                    final bool isSavingThis = _savingDeckId == d.id;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.folder_outlined,
                          color: AppColors.primary700,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        d.name,
                        style: designText(15, weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${d.totalWords} từ',
                        style: designText(13, color: AppColors.grey600),
                      ),
                      trailing: isSavingThis
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary600,
                              ),
                            )
                          : const Icon(
                              Icons.bookmark_add_outlined,
                              color: AppColors.primary600,
                            ),
                      onTap: _savingDeckId != null
                          ? null
                          : () => _saveToDeck(d.id, d.name),
                    );
                  },
                ),
              ),
            const SizedBox(height: 12),
            if (decks.isNotEmpty)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Tạo bộ từ mới'),
                onPressed: _savingDeckId != null ? null : _createNewDeck,
              ),
          ],
        ),
      ),
    );
  }
}
