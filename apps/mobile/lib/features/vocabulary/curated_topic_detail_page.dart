import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_detail_header.dart';
import '../learning/learning_pages.dart' show LearningError;
import '../learning/learning_widgets.dart';
import 'curated_photo_credits.dart';
import 'curated_topic_detail_widgets.dart';
import 'curated_vocabulary_photos.dart';
import 'vocabulary_controller.dart';
import 'vocabulary_tts_helper.dart';
import 'vocabulary_word_card.dart';
part 'curated_topic_save_sheet.dart';

String _normalizePosGroup(String? raw) {
  final String clean = raw?.trim().toLowerCase() ?? '';
  if (clean.isEmpty) return '';
  if (clean == 'noun' || clean == 'n' || clean == 'danh từ') {
    return AppLocalizations.current.tr('vocabulary.pos.noun');
  }
  if (clean == 'verb' || clean == 'v' || clean == 'động từ') {
    return AppLocalizations.current.tr('vocabulary.pos.verb');
  }
  if (clean == 'adjective' || clean == 'adj' || clean == 'tính từ') {
    return AppLocalizations.current.tr('vocabulary.pos.adjective');
  }
  if (clean == 'adverb' || clean == 'adv' || clean == 'trạng từ') {
    return AppLocalizations.current.tr('vocabulary.pos.adverb');
  }
  if (clean == 'preposition' || clean == 'prep' || clean == 'giới từ') {
    return AppLocalizations.current.tr('vocabulary.pos.preposition');
  }
  return raw!.trim();
}

int _posSortRank(String label) {
  if (label == AppLocalizations.current.tr('vocabulary.pos.noun')) return 0;
  if (label == AppLocalizations.current.tr('vocabulary.pos.verb')) return 1;
  if (label == AppLocalizations.current.tr('vocabulary.pos.adjective')) return 2;
  if (label == AppLocalizations.current.tr('vocabulary.pos.adverb')) return 3;
  return 4;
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
  final WordPlaybackTracker _audioTracker = WordPlaybackTracker();
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();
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
    _tts.dispose();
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
      CuratedPosFilterTab(
        key: 'ALL',
        label: AppLocalizations.current.tr('common.actions.all'),
        count: _words.length,
      ),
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
    final String? wordId = word['id']?.toString();
    final String wordText = word['word']?.toString().trim() ?? '';
    if (wordId == null || wordText.isEmpty) {
      return;
    }

    _audioTracker.setPlaying(wordId);
    final spoken = await _tts.speak(wordText);
    if (mounted && _audioTracker.currentId == wordId) {
      _audioTracker.setPlaying(null);
      if (!spoken) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(VocabularyTtsHelper.unavailableMessage),
            ),
          );
      }
    }
  }

  Future<void> _bookmarkWord(Map<String, dynamic> word) async {
    final VocabularyController ctrl = widget.controller;
    if (!ctrl.active) {
      previewMessage(
        context,
        context.tr('vocabulary.curated.loginToBookmark'),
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
      useRootNavigator: false,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.bottomSheetRadius,
      ),
      builder: (_) => LookupScope.disabled(
        child: _SaveWordToDeckSheet(
        controller: ctrl,
        word: word,
        onSaved: (String deckId, String deckName) {
          setState(() => _bookmarkedWordIds.add(wordId));
          showAppFeedback(
            context,
            context.tr(
              'vocabulary.curated.savedSingleWord',
              args: <String, Object?>{'word': eng},
            ),
            icon: Icons.check_circle_outline_rounded,
            success: true,
            actionLabel: context.tr('vocabulary.curated.openDeck'),
            onAction: widget.onOpenDeck != null
                ? () => widget.onOpenDeck!(deckId)
                : null,
          );
        },
      ),
      ),
    );
  }

  Future<void> _cloneTopic() async {
    final String slug = widget.topic['slug']?.toString() ?? '';
    if (slug.isEmpty || _isCloning) return;

    setState(() => _isCloning = true);
    try {
      final Map<String, dynamic> res = await widget.controller
          .cloneCuratedTopic(
            slug,
            topicId: widget.topic['id']?.toString() ?? '',
          );
      if (!mounted) return;
      final String? deckId = res['deckId']?.toString();
      final Object? count =
          res['importedWordsCount'] ?? widget.topic['totalWords'];
      showAppFeedback(
        context,
        res['alreadySaved'] == true
            ? context.tr('vocabulary.curated.alreadySaved')
            : context.tr(
                'vocabulary.curated.savedWordsCount',
                args: <String, Object?>{'count': count},
              ),
        icon: Icons.check_circle_outline_rounded,
        success: true,
        actionLabel: context.tr('vocabulary.curated.openDeck'),
        onAction: deckId != null && widget.onOpenDeck != null
            ? () => widget.onOpenDeck!(deckId)
            : null,
      );
    } catch (e) {
      if (mounted) {
        showAppFeedback(context, widget.controller.message(e));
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
    final String countBadgeLabel = context.tr(
      'common.shared.wordCount',
      args: <String, Object?>{'count': displayTotal},
    );

    final bool canPop = Navigator.of(context).canPop();
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double hPad = isNarrow ? 12 : AppSpacing.md;
    final double topChromeHeight =
        MediaQuery.paddingOf(context).top +
        LearningDetailTopBar.toolbarHeightOf(context);

    final List<Map<String, dynamic>> filtered = _filteredWords;
    final bool hasFilter = _selectedPos != 'ALL' || _search.trim().isNotEmpty;
    final String filterKey = '$_selectedPos|${_search.trim()}';

    return AiTutorScreenPolicy(
      bottomClearance: 82,
      child: LookupScope(
        enabled: true,
        defaultSource: 'general',
        vocabulary: widget.controller,
        child: AnimatedBuilder(
        animation: widget.controller,
      builder: (BuildContext context, _) {
        final String? clonedDeckId = widget.controller.getClonedDeckId(
          widget.topic['id']?.toString() ?? '',
        );
        final bool isCloned = clonedDeckId != null;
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
                            AppSpacing.gapH14,
                          ],
                        ),
                      ],
                    ),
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
                  padding: AppSpacing.vertical48,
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
                  padding: AppSpacing.all(hPad),
                  child: LearningError(_error!, retry: _loadWords),
                ),
              )
            else ...<Widget>[
              if (_words.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: AppSpacing.fromLTRB(
                      hPad,
                      AppSpacing.s12,
                      hPad,
                      AppSpacing.sm,
                    ),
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
                    padding: AppSpacing.fromLTRB(
                      hPad,
                      AppSpacing.xs,
                      hPad,
                      AppSpacing.md,
                    ),
                    child: FilterRevealBox(
                      filterKey: filterKey,
                      child: Container(
                        padding: AppSpacing.symmetric(
                          horizontal: AppSpacing.s18,
                          vertical: AppSpacing.s28,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: AppRadius.cardLgRadius,
                          border: AppBorders.subtle,
                        ),
                        child: Column(
                          children: <Widget>[
                            Text(
                              hasFilter
                                  ? context.tr(
                                      'vocabulary.curated.noMatchingWords',
                                    )
                                  : context.tr(
                                      'vocabulary.curated.noWordsInTopic',
                                    ),
                              style: designHeading(AppTextSizes.lg),
                              textAlign: TextAlign.center,
                            ),
                            if (hasFilter) ...<Widget>[
                              AppSpacing.gapH6,
                              Text(
                                context.tr(
                                  'vocabulary.curated.tryAnotherKeyword',
                                ),
                                style: designText(
                                  AppTextSizes.mdSm,
                                  color: AppColors.grey600,
                                ),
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
                FilterRevealSliver(
                  filterKey: filterKey,
                  sliverBuilder:
                      (
                        BuildContext context,
                        Animation<double> reveal,
                      ) => SliverPadding(
                        padding: AppSpacing.fromLTRB(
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
                            final String wordText =
                                word['word']?.toString().trim() ?? '';
                            final bool hasAudio = wordText.isNotEmpty;
                            final bool hiddenCardMeaning =
                                _hideMeanings &&
                                !_revealedWordIds.contains(wordId);

                            final Widget card = Padding(
                              padding: AppSpacing.bottom12,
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
                            : context.tr('vocabulary.curated.detailTitle'),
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
      ),
      ),
    );
  }
}
