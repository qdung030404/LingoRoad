import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_detail_header.dart';
import '../../shared/learning_media_image.dart';
import '../../shared/soft_botanical_header.dart';
import '../dictionary/dictionary_download_dialog.dart';
import '../dictionary/dictionary_floating_bubble.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../dictionary/offline_dictionary_models.dart';
import '../learning/learning_widgets.dart';
import '../learning/learning_pages.dart' show LearningError;
import '../learning/reading_word_lookup_sheet.dart';
import '../learning/vocabulary_summary.dart';
import 'curated_topic_detail_widgets.dart';
import 'curated_vocabulary_photos.dart';
import 'vocabulary_batch_add_page.dart';
import 'vocabulary_controller.dart';
import 'vocabulary_deck_detail_widgets.dart';
import 'vocabulary_image_helper.dart';
import 'vocabulary_models.dart';
import 'vocabulary_review_page.dart';
import 'vocabulary_tts_helper.dart';
import 'vocabulary_word_card.dart';
import 'vocabulary_word_edit_dialog.dart';
import 'word_collection_widgets.dart';

part 'vocabulary_deck_and_history_pages.dart';

sealed class _ReviewLaunchOutcome {
  const _ReviewLaunchOutcome();
}

class _ReviewLaunchEmpty extends _ReviewLaunchOutcome {
  const _ReviewLaunchEmpty();
}

class _ReviewLaunchFailed extends _ReviewLaunchOutcome {
  const _ReviewLaunchFailed(this.error);
  final Object error;
}

class _VocabularyReviewLauncherPage extends StatefulWidget {
  const _VocabularyReviewLauncherPage({
    required this.controller,
    required this.loader,
    this.onReturnToVocabulary,
  });

  final VocabularyController controller;
  final Future<VocabularyReviewAttempt?> Function() loader;
  final VoidCallback? onReturnToVocabulary;

  @override
  State<_VocabularyReviewLauncherPage> createState() =>
      _VocabularyReviewLauncherPageState();
}

class _VocabularyReviewLauncherPageState
    extends State<_VocabularyReviewLauncherPage> {
  VocabularyReviewAttempt? _attempt;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    try {
      final attempt = await widget.loader();
      if (!mounted) return;
      if (!widget.controller.active || attempt == null) {
        Navigator.of(context).pop(const _ReviewLaunchEmpty());
        return;
      }
      setState(() {
        _attempt = attempt;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(_ReviewLaunchFailed(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _attempt == null) {
      return const FigmaPage(
        title: 'Ôn từ vựng',
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return VocabularyReviewPage(
      controller: widget.controller,
      attemptId: _attempt!.id,
      initialAttempt: _attempt,
      onReturnToVocabulary: widget.onReturnToVocabulary,
    );
  }
}

Future<void> openVocabularyReview(
  BuildContext context,
  VocabularyController controller,
  String deckId, {
  String scope = 'NEEDS_REVIEW',
  VoidCallback? onReturnToVocabulary,
}) async {
  final beforeMutation = controller.mutationVersion;
  final beforeSummary = controller.summaryRefreshVersion;
  final outcome = await previewPush<_ReviewLaunchOutcome>(
    context,
    _VocabularyReviewLauncherPage(
      controller: controller,
      loader: () => controller.startReview(deckId, scope: scope),
      onReturnToVocabulary: onReturnToVocabulary,
    ),
  );
  if (!context.mounted || !controller.active) return;
  if (outcome is _ReviewLaunchFailed) {
    previewMessage(context, controller.message(outcome.error));
    return;
  }
  if (outcome is _ReviewLaunchEmpty) {
    if (scope == 'ALL') {
      previewMessage(context, 'Bộ từ chưa có từ để ôn.');
      if (controller.stale) await controller.refresh();
      return;
    }
    final all = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Không còn từ cần ôn'),
        content: const Text('Bạn có thể ôn lại tất cả từ trong bộ này.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Đóng'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ôn tất cả'),
          ),
        ],
      ),
    );
    if (all == true && context.mounted) {
      await openVocabularyReview(
        context,
        controller,
        deckId,
        scope: 'ALL',
        onReturnToVocabulary: onReturnToVocabulary,
      );
    }
    return;
  }
  if (controller.active &&
      (controller.mutationVersion != beforeMutation ||
          controller.summaryRefreshVersion != beforeSummary ||
          controller.stale)) {
    await controller.refresh();
  }
}

Future<void> openActiveVocabularyReview(
  BuildContext context,
  VocabularyController controller, {
  required VoidCallback onNoActiveReview,
  VoidCallback? onReturnToVocabulary,
}) async {
  final beforeMutation = controller.mutationVersion;
  final beforeSummary = controller.summaryRefreshVersion;
  final outcome = await previewPush<_ReviewLaunchOutcome>(
    context,
    _VocabularyReviewLauncherPage(
      controller: controller,
      loader: controller.findActiveReview,
      onReturnToVocabulary: onReturnToVocabulary,
    ),
  );
  if (!controller.active || !context.mounted) return;
  if (outcome is _ReviewLaunchFailed) {
    previewMessage(context, controller.message(outcome.error));
    return;
  }
  if (outcome is _ReviewLaunchEmpty) {
    onNoActiveReview();
    return;
  }
  if (controller.active &&
      (controller.mutationVersion != beforeMutation ||
          controller.summaryRefreshVersion != beforeSummary ||
          controller.stale)) {
    await controller.refresh();
  }
}

class VocabularyHomeSection extends StatelessWidget {
  const VocabularyHomeSection({
    super.key,
    required this.controller,
    required this.onWords,
    required this.onDeck,
    required this.onReview,
  });
  final VocabularyController controller;
  final VoidCallback onWords, onReview;
  final ValueChanged<String> onDeck;
  Future<void> review(BuildContext context) => openActiveVocabularyReview(
    context,
    controller,
    onNoActiveReview: onReview,
    onReturnToVocabulary: onWords,
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final data = controller.summary;
      if (data == null) {
        return LearningCard(
          children: [
            learningHeading('Từ của tôi', size: 24),
            if (controller.loading)
              const Center(child: CircularProgressIndicator()),
            if (controller.error != null)
              LearningError(controller.error!, retry: controller.refresh),
          ],
        );
      }
      final totals = vocabularyJson(data['totals']);
      return Column(
        children: [
          if (controller.stale)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Dữ liệu đã lưu · chưa đồng bộ'),
            ),
          if (controller.error != null)
            LearningError(controller.error!, retry: controller.refresh),
          VocabularySummary(
            totalWords: (totals['totalWords'] as num).toInt(),
            rememberedWords: (totals['rememberedWords'] as num).toInt(),
            realData: true,
            onWords: onWords,
            onReview: () => review(context),
            decks: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Bộ từ gần đây',
                          style: designHeading(18),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onWords,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                          child: Text(
                            'Xem tất cả →',
                            style: designText(
                              14.5,
                              weight: FontWeight.w700,
                              color: const Color(0xFF1E713B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (vocabularyItems(data['decks']).isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Chưa có bộ từ nào',
                            style: designText(
                              15,
                              weight: FontWeight.w700,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Bấm Xem tất cả để tạo bộ từ đầu tiên của bạn.',
                            textAlign: TextAlign.center,
                            style: designText(
                              13.5,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final (idx, row)
                      in vocabularyItems(data['decks']).take(3).indexed) ...[
                    if (idx > 0) const SizedBox(height: 10),
                    _CompactHomeVocabularyDeckRow(
                      deck: VocabularyDeck(row),
                      onTap: () => onDeck(row['id'] as String),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _CompactHomeVocabularyDeckRow extends StatelessWidget {
  const _CompactHomeVocabularyDeckRow({
    required this.deck,
    required this.onTap,
  });

  final VocabularyDeck deck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = deck.totalWords;
    final remembered = deck.rememberedWords.clamp(0, total);
    final due = deck.needsReviewWords;
    final ratio = total > 0 ? (remembered / total).clamp(0.0, 1.0) : 0.0;
    final isActive = deck.activeAttemptId != null;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE6ECF2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('home-vocabulary-deck-${deck.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              if (deck.coverImageUrl case final String cover)
                LearningMediaImage(
                  imageUrl: cover,
                  width: 44,
                  height: 44,
                  borderRadius: BorderRadius.circular(13),
                  fallbackIcon: Icons.style_rounded,
                  cacheWidth: 144,
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF8F2),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.style_rounded,
                    size: 22,
                    color: Color(0xFF1E713B),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            deck.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(16.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECF9F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Đang học',
                              style: designText(
                                12,
                                weight: FontWeight.w700,
                                color: const Color(0xFF1E713B),
                              ),
                            ),
                          )
                        else if (due > 0)
                          Text(
                            '$due cần ôn',
                            style: designText(
                              13,
                              weight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          )
                        else if (total > 0)
                          Text(
                            'Đã thuộc ✓',
                            style: designText(
                              13,
                              weight: FontWeight.w700,
                              color: const Color(0xFF1E713B),
                            ),
                          )
                        else
                          Text(
                            '0 từ',
                            style: designText(
                              13,
                              weight: FontWeight.w600,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6.5,
                              backgroundColor: const Color(0xFFEAEFF5),
                              color: const Color(0xFF48A860),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$remembered/$total từ',
                          style: designText(
                            13,
                            weight: FontWeight.w500,
                            color: const Color(0xFF657482),
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class VocabularyDeckCard extends StatelessWidget {
  const VocabularyDeckCard({
    super.key,
    required this.deck,
    required this.onTap,
    this.cover,
  });

  final VocabularyDeck deck;
  final VoidCallback onTap;
  final String? cover;

  @override
  Widget build(BuildContext context) => WordCollectionTile(
    key: ValueKey('vocabulary-deck-${deck.id}'),
    name: deck.name,
    total: deck.totalWords,
    remembered: deck.rememberedWords,
    due: deck.needsReviewWords,
    inProgress: deck.activeAttemptId != null,
    cover: cover,
    onTap: onTap,
  );
}

class VocabularyPendingNotice extends StatelessWidget {
  const VocabularyPendingNotice({
    super.key,
    required this.controller,
    this.onResolved,
  });
  final VocabularyController controller;
  final VoidCallback? onResolved;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(
      children: [
        if (controller.stale)
          const Text('Đang xem dữ liệu đã lưu · chưa đồng bộ'),
        if (controller.pending != null)
          LearningCard(
            children: [
              Text(controller.error ?? 'Có thao tác đang chờ xác nhận.'),
              TextButton(
                onPressed: controller.busy
                    ? null
                    : () async {
                        try {
                          final result = await controller.retryPending();
                          if (!context.mounted || !controller.active) return;
                          onResolved?.call();
                          if (result['attempt'] is Map) {
                            await previewPush(
                              context,
                              VocabularyReviewPage(
                                controller: controller,
                                attemptId:
                                    (result['attempt'] as Map)['id'] as String,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            previewMessage(context, controller.message(e));
                          }
                        }
                      },
                child: const Text('Thử lại thao tác đang chờ'),
              ),
              if (controller.conflict)
                TextButton(
                  onPressed: controller.busy
                      ? null
                      : () async {
                          await controller.resolveConflict();
                          onResolved?.call();
                        },
                  child: const Text('Bỏ thao tác cũ và tải dữ liệu mới'),
                ),
            ],
          ),
      ],
    ),
  );
}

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
  final ScrollController _scroll = ScrollController();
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
    _scroll.dispose();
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

  void _openAddDeckDialog() {
    if (widget.controller.busy) return;
    showDialog<bool>(
      context: context,
      builder: (context) => _DeckForm(controller: widget.controller),
    );
  }

  void _openHistory() {
    previewPush(context, VocabularyHistoryPage(controller: widget.controller));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.grey25,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.grey25,
      body: Stack(
        children: [
          SoftBotanicalBackdrop(
            scroll: _scroll,
            scrollKey: const Key('vocabBackgroundScroll'),
          ),
          CustomScrollView(
            controller: _scroll,
            primary: false,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  softBotanicalTopPadding(context),
                  16,
                  0,
                ),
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
                              : _openAddDeckDialog,
                          onHistory: _openHistory,
                        ),
                      ),
                      const SizedBox(height: 14),
                      WordCollectionSearch(
                        fieldKey: const Key('vocabularySearch'),
                        controller: _searchController,
                        onChanged: (value) {
                          search = value;
                          timer?.cancel();
                          if (value.isEmpty) {
                            load();
                          } else {
                            timer = Timer(
                              const Duration(milliseconds: 250),
                              load,
                            );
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
        ],
      ),
    ),
  );
}

class _QuickDictionarySearchCard extends StatelessWidget {
  const _QuickDictionarySearchCard({
    super.key,
    required this.query,
    required this.entry,
    required this.speaking,
    required this.onSpeak,
    required this.onOpenLookup,
  });

  final String query;
  final Json entry;
  final bool speaking;
  final ValueChanged<String> onSpeak;
  final VoidCallback onOpenLookup;

  @override
  Widget build(BuildContext context) {
    final word = (entry['word']?.toString().trim().isNotEmpty == true)
        ? entry['word'].toString().trim()
        : query;
    final phonetic = entry['phonetic']?.toString().trim() ?? '';
    final meanings = entry['meanings'] is List
        ? (entry['meanings'] as List).whereType<Map>().toList()
        : const <Map>[];
    final first = meanings.isNotEmpty ? meanings.first : null;
    final pos = first?['pos']?.toString().trim() ?? '';
    final definition =
        first?['definition']?.toString().trim() ??
        entry['meaning']?.toString().trim() ??
        '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tra nhanh từ điển',
          style: designText(
            13,
            weight: FontWeight.w700,
            color: AppColors.grey700,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onOpenLookup,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              word,
                              style: designText(
                                17,
                                weight: FontWeight.w700,
                                color: AppColors.grey900,
                              ),
                            ),
                            if (phonetic.isNotEmpty || pos.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (phonetic.isNotEmpty) phonetic,
                                  if (pos.isNotEmpty) pos,
                                ].join(' · '),
                                style: designText(
                                  12.5,
                                  color: AppColors.grey600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Nghe phát âm',
                        onPressed: speaking ? null : () => onSpeak(word),
                        icon: speaking
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.volume_up_rounded,
                                color: AppColors.primary700,
                              ),
                      ),
                    ],
                  ),
                  if (definition.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      definition,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        14,
                        color: AppColors.grey800,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.bookmark_add_outlined,
                        size: 16,
                        color: AppColors.primary700,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Xem chi tiết & Lưu vào bộ từ',
                        style: designText(
                          13,
                          weight: FontWeight.w600,
                          color: AppColors.primary700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeckCoverDialog extends StatefulWidget {
  const _DeckCoverDialog({required this.controller, required this.deck});

  final VocabularyController controller;
  final VocabularyDeck deck;

  @override
  State<_DeckCoverDialog> createState() => _DeckCoverDialogState();
}

class _DeckCoverDialogState extends State<_DeckCoverDialog> {
  late String? _imageUrl = widget.deck.coverImageUrl;
  bool _uploading = false;
  bool _saving = false;

  bool get _busy => _uploading || _saving;

  Future<void> _choose() async {
    if (_busy) return;
    setState(() => _uploading = true);
    final url = await VocabularyImageHelper.pickImageFromGallery(
      context: context,
      controller: widget.controller,
    );
    if (!mounted) return;
    setState(() {
      if (url != null) _imageUrl = url;
      _uploading = false;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _saving = true);
    try {
      await widget.controller.updateDeckCover(widget.deck, _imageUrl);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        showAppFeedback(
          context,
          widget.controller.message(error),
          icon: Icons.error_outline_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đổi ảnh bìa'),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: VocabularyImageField(
          imageUrl: _imageUrl,
          semanticLabel: 'Ảnh bìa bộ từ',
          isUploading: _uploading,
          onChoose: _busy ? null : _choose,
          onRemove: _busy ? null : () => setState(() => _imageUrl = null),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed:
              _busy || _imageUrl == widget.deck.coverImageUrl ? null : _save,
          child: Text(_saving ? 'Đang lưu…' : 'Lưu ảnh bìa'),
        ),
      ],
    );
  }
}

class _DeckForm extends StatefulWidget {
  const _DeckForm({required this.controller, this.deck});
  final VocabularyController controller;
  final VocabularyDeck? deck;
  @override
  State<_DeckForm> createState() => _DeckFormState();
}

class _DeckFormState extends State<_DeckForm> {
  late final name = TextEditingController(text: widget.deck?.name ?? '');
  String? error;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty) {
      setState(() => error = 'Nhập tên bộ từ.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.deck == null) {
        await widget.controller.createDeck(name.text.trim());
      } else {
        await widget.controller.updateDeck(widget.deck!, name.text.trim());
      }
      if (mounted && widget.controller.active) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = widget.controller.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(widget.deck == null ? 'Tạo bộ từ' : 'Đổi tên bộ từ'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('vocabularyDeckName'),
              controller: name,
              maxLength: 60,
              enabled: !busy,
              decoration: const InputDecoration(labelText: 'Tên bộ từ'),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
            if (widget.controller.conflict)
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        await widget.controller.resolveConflict();
                        if (context.mounted) Navigator.pop(context, true);
                      },
                child: const Text('Bỏ thao tác cũ và tải dữ liệu mới'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: const Text('Đóng'),
        ),
        TextButton(
          key: const Key('vocabularySaveDeck'),
          onPressed: busy ? null : save,
          child: Text(busy ? 'Đang lưu…' : 'Lưu'),
        ),
      ],
    ),
  );
}

