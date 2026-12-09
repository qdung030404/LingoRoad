import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_tts_helper.dart';
import 'dictionary_translate_pane.dart';
import 'dictionary_word_widgets.dart';
import 'offline_dictionary_controller.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';
part 'dictionary_search_sheet_views.dart';

enum _DictionarySheetMode { lookup, translate }

Future<DictionaryAiHandoff?> showOfflineDictionarySheet({
  required BuildContext context,
  required OfflineDictionaryController controller,
  VocabularyController? vocabulary,
  bool canAskAi = false,
}) async {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showModalBottomSheet<DictionaryAiHandoff>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: AppColors.transparent,
    barrierColor: AppColors.grey900.withValues(alpha: 0.36),
    useSafeArea: true,
    sheetAnimationStyle: reduceMotion
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 320),
            reverseDuration: Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
    builder: (_) => _OfflineDictionarySheet(
      controller: controller,
      vocabulary: vocabulary,
      canAskAi: canAskAi,
    ),
  );
}

class _OfflineDictionarySheet extends StatefulWidget {
  const _OfflineDictionarySheet({
    required this.controller,
    required this.vocabulary,
    required this.canAskAi,
  });

  final OfflineDictionaryController controller;
  final VocabularyController? vocabulary;
  final bool canAskAi;

  @override
  State<_OfflineDictionarySheet> createState() =>
      _OfflineDictionarySheetState();
}

class _OfflineDictionarySheetState extends State<_OfflineDictionarySheet> {
  void _setState(VoidCallback fn) => setState(fn);
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();

  _DictionarySheetMode _mode = _DictionarySheetMode.lookup;
  String _translateSeedText = '';

  DictionaryDirection _direction = DictionaryDirection.auto;
  List<DictionarySearchHit> _hits = const <DictionarySearchHit>[];
  SentenceTranslationResult? _inlineSentenceResult;
  bool _searching = false;
  Timer? _debounce;
  int _searchEpoch = 0;

  DictionaryWordDetail? _detail;
  bool _returnToTranslateOnBack = false;
  String? _selectedPos;
  bool _loadingDetail = false;
  String? _speakingWord;

  final Map<String, String> _savedDeckByKey = <String, String>{};
  bool _saving = false;
  String? _saveFeedback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _mode == _DictionarySheetMode.lookup) {
        _searchFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _tts.dispose();
    super.dispose();
  }

  void _switchMode(_DictionarySheetMode next, {String? seedText}) {
    if (_mode == next && seedText == null) return;
    setState(() {
      _mode = next;
      _detail = null;
      _returnToTranslateOnBack = false;
      _saveFeedback = null;
      if (seedText != null) {
        _translateSeedText = seedText;
      } else if (next == _DictionarySheetMode.translate &&
          _searchController.text.trim().isNotEmpty) {
        _translateSeedText = _searchController.text.trim();
      }
    });
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    if (_detail != null) {
      setState(() {
        _detail = null;
        _returnToTranslateOnBack = false;
        _selectedPos = null;
        _saveFeedback = null;
      });
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _hits = const [];
        _inlineSentenceResult = null;
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 80), () {
      unawaited(_runSearch(trimmed));
    });
  }

  Future<void> _runSearch(String query) async {
    final epoch = ++_searchEpoch;
    final hits = await widget.controller.search(
      query,
      direction: _direction,
      limit: 25,
    );
    SentenceTranslationResult? inlineTranslation;
    if (looksLikeSentenceQuery(query) && widget.controller.sentenceModelReady) {
      try {
        inlineTranslation = await widget.controller.translateSentence(
          query,
          direction: _direction,
        );
      } catch (_) {}
    }
    if (!mounted || epoch != _searchEpoch) return;
    setState(() {
      _hits = hits;
      _inlineSentenceResult = inlineTranslation;
      _searching = false;
    });
  }

  void _changeDirection(DictionaryDirection next) {
    if (_direction == next) return;
    setState(() {
      _direction = next;
      _detail = null;
      _saveFeedback = null;
    });
    final q = _searchController.text.trim();
    if (q.isNotEmpty) {
      unawaited(_runSearch(q));
    }
  }

  Future<void> _openWordDetail(
    String word, {
    bool fromTranslate = false,
  }) async {
    _searchFocus.unfocus();
    setState(() {
      _loadingDetail = true;
      _returnToTranslateOnBack = fromTranslate;
      _saveFeedback = null;
    });
    final detail = await widget.controller.lookupWord(word);
    if (!mounted) return;
    setState(() {
      _loadingDetail = false;
      _detail = detail;
      _selectedPos = detail != null && detail.availablePos.isNotEmpty
          ? detail.availablePos.first
          : null;
    });
  }

  Future<void> _speak(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || _speakingWord != null) return;
    setState(() => _speakingWord = clean);
    try {
      final ok = await _tts.speak(clean);
      if (!ok && mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(VocabularyTtsHelper.unavailableMessage)),
          );
      }
    } finally {
      if (mounted) setState(() => _speakingWord = null);
    }
  }

  Future<void> _saveCurrentWord(DictionaryWordDetail detail) async {
    final vocab = widget.vocabulary;
    if (vocab == null || !vocab.active || _saving) return;

    final senses = detail.sensesForPos(_selectedPos);
    if (senses.isEmpty) return;
    final first = senses.first;
    final saveKey = '${detail.word.toLowerCase()}::${first.pos.toLowerCase()}';

    if (vocab.decks.isEmpty) {
      try {
        await vocab.loadDecks();
      } catch (_) {}
    }
    if (!mounted) return;

    final personalDecks = vocab.decks.where((d) => !d.isSystem).toList();
    final chosen = await showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.grey0,
        surfaceTintColor: AppColors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: Text(
          dialogCtx.tr(
            'dictionary.saveDialog.title',
            args: {'word': detail.word},
          ),
          style: designHeading(17, color: AppColors.grey900),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: AppSpacing.zero,
                  leading: const Icon(
                    Icons.bookmark_added_outlined,
                    color: AppColors.petrolInk,
                  ),
                  title: Text(
                    dialogCtx.tr('dictionary.saveDialog.defaultDeckTitle'),
                  ),
                  subtitle: Text(
                    dialogCtx.tr('dictionary.saveDialog.defaultDeckSubtitle'),
                  ),
                  onTap: () => Navigator.of(dialogCtx).pop('__default__'),
                ),
                for (final deck in personalDecks)
                  ListTile(
                    contentPadding: AppSpacing.zero,
                    leading: const Icon(
                      Icons.folder_outlined,
                      color: AppColors.grey700,
                    ),
                    title: Text(deck.name),
                    subtitle: Text(
                      dialogCtx.tr(
                        'dictionary.saveDialog.deckWordCount',
                        args: {'count': deck.totalWords},
                      ),
                    ),
                    onTap: () => Navigator.of(dialogCtx).pop(deck.id),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(dialogCtx.tr('dictionary.saveDialog.close')),
          ),
        ],
      ),
    );
    if (!mounted || chosen == null) return;

    setState(() {
      _saving = true;
      _saveFeedback = null;
    });
    final payload = <String, dynamic>{
      'english': detail.word,
      'meaning': first.definition,
      if (detail.phonetic.isNotEmpty) 'phonetic': detail.phonetic,
      if (first.pos.isNotEmpty) 'partOfSpeech': first.pos,
      if (first.exampleEn.isNotEmpty) 'example': first.exampleEn,
      if (first.exampleVi.isNotEmpty) 'translation': first.exampleVi,
    };

    try {
      final Json result = chosen == '__default__'
          ? await vocab.saveReadingWord(payload, source: 'general')
          : await vocab.saveLookupWordToDeck(chosen, payload);
      if (!mounted) return;
      final deckName = (result['deck'] as Map?)?['name']?.toString().trim();
      final resolved = (deckName != null && deckName.isNotEmpty)
          ? deckName
          : (chosen == '__default__'
                ? context.tr('dictionary.saveDialog.defaultDeckTitle')
                : personalDecks
                          .where((d) => d.id == chosen)
                          .firstOrNull
                          ?.name ??
                      context.tr('dictionary.saveDialog.fallbackDeckName'));
      setState(() {
        _savedDeckByKey[saveKey] = resolved;
        _saveFeedback = context.tr(
          'dictionary.saveDialog.savedFeedback',
          args: {'deck': resolved},
        );
      });
    } catch (e) {
      if (mounted) {
        setState(() => _saveFeedback = vocab.message(e));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final switchDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return LookupScope.disabled(
      child: Padding(
        padding: AppSpacing.only(bottom: bottomInset),
        child: Container(
          height: maxHeight,
          decoration: const BoxDecoration(
            color: AppColors.grey25,
            borderRadius: AppRadius.bottomSheetRadius,
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header trắng sạch đồng bộ với AI Tutor sheet
                Container(
                  color: AppColors.grey0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppSpacing.gapH10,
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: AppColors.grey300,
                            borderRadius: AppRadius.pill,
                          ),
                        ),
                      ),
                      Padding(
                        padding: AppSpacing.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.sm,
                          AppSpacing.s10,
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    color: AppColors.petrolIconBg,
                                    borderRadius: AppRadius.cardSm,
                                  ),
                                  child: const Icon(
                                    Icons.menu_book_rounded,
                                    size: 21,
                                    color: AppColors.petrolInk,
                                  ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: AppColors.petrol,
                                      shape: BoxShape.circle,
                                      border: AppBorders.solid(
                                        AppColors.grey0,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            AppSpacing.gapW11,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr('dictionary.sheet.title'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: designHeading(
                                      17,
                                      color: AppColors.grey900,
                                    ),
                                  ),
                                  AppSpacing.gapH1,
                                  Text(
                                    context.tr('dictionary.sheet.subtitle'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: designText(
                                      AppTextSizes.sm,
                                      color: AppColors.grey600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: context.tr(
                                'dictionary.sheet.closeTooltip',
                              ),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 21,
                                color: AppColors.grey700,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Thanh chuyển chế độ Tra từ / Dịch câu với thanh trượt mượt
                      Padding(
                        padding: AppSpacing.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.s12,
                        ),
                        child: DictionarySlidingModeSwitcher(
                          isTranslate: _mode == _DictionarySheetMode.translate,
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 260),
                          onSelectLookup: () =>
                              _switchMode(_DictionarySheetMode.lookup),
                          onSelectTranslate: () =>
                              _switchMode(_DictionarySheetMode.translate),
                        ),
                      ),

                      // Ô tìm kiếm & chiều dịch thu mở mượt mà khi chuyển tab
                      AnimatedSize(
                        duration: switchDuration,
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: AnimatedOpacity(
                          duration: switchDuration,
                          opacity: _mode == _DictionarySheetMode.lookup
                              ? 1.0
                              : 0.0,
                          child: _mode == _DictionarySheetMode.lookup
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: AppSpacing.screenPadding,
                                      child: TextField(
                                        key: const Key(
                                          'offlineDictionarySearchField',
                                        ),
                                        controller: _searchController,
                                        focusNode: _searchFocus,
                                        cursorColor: AppColors.petrol,
                                        textInputAction: TextInputAction.search,
                                        onChanged: _onQueryChanged,
                                        onSubmitted: (val) {
                                          final clean = val.trim();
                                          if (clean.isEmpty) return;
                                          if (looksLikeSentenceQuery(clean) &&
                                              _hits.isEmpty) {
                                            _switchMode(
                                              _DictionarySheetMode.translate,
                                              seedText: clean,
                                            );
                                            return;
                                          }
                                          if (_hits.isNotEmpty) {
                                            unawaited(
                                              _openWordDetail(_hits.first.word),
                                            );
                                          } else {
                                            unawaited(_openWordDetail(clean));
                                          }
                                        },
                                        style: designText(
                                          14.5,
                                          color: AppColors.grey900,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: context.tr(
                                            'dictionary.sheet.searchHint',
                                          ),
                                          hintStyle: designText(
                                            AppTextSizes.base,
                                            color: AppColors.grey500,
                                          ),
                                          prefixIcon: const Icon(
                                            Icons.search_rounded,
                                            size: 20,
                                            color: AppColors.petrolInk,
                                          ),
                                          suffixIcon:
                                              ValueListenableBuilder<
                                                TextEditingValue
                                              >(
                                                valueListenable:
                                                    _searchController,
                                                builder: (context, val, _) =>
                                                    val.text.isEmpty
                                                    ? const SizedBox.shrink()
                                                    : IconButton(
                                                        tooltip: context.tr(
                                                          'dictionary.sheet.clearSearchTooltip',
                                                        ),
                                                        icon: const Icon(
                                                          Icons.close_rounded,
                                                          size: 18,
                                                          color:
                                                              AppColors.grey600,
                                                        ),
                                                        onPressed: () {
                                                          _searchController
                                                              .clear();
                                                          _onQueryChanged('');
                                                          _searchFocus
                                                              .requestFocus();
                                                        },
                                                      ),
                                              ),
                                          filled: true,
                                          fillColor: AppColors.grey25,
                                          isDense: true,
                                          contentPadding:
                                              AppSpacing.symmetric(
                                                horizontal: AppSpacing.md,
                                                vertical: AppSpacing.s12,
                                              ),
                                          border: const OutlineInputBorder(
                                            borderRadius: AppRadius.xlRadius,
                                            borderSide: AppBorders.outlineSide,
                                          ),
                                          enabledBorder: const OutlineInputBorder(
                                            borderRadius: AppRadius.xlRadius,
                                            borderSide: AppBorders.outlineSide,
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: AppRadius.xlRadius,
                                            borderSide: AppBorders.side(
                                              AppColors.petrol,
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    AppSpacing.gapH10,
                                    Padding(
                                      padding: AppSpacing.fromLTRB(
                                        AppSpacing.md,
                                        0,
                                        AppSpacing.md,
                                        AppSpacing.s10,
                                      ),
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: [
                                            _dirPill(
                                              context.tr(
                                                'dictionary.direction.auto',
                                              ),
                                              DictionaryDirection.auto,
                                              const Key('dictDirAuto'),
                                              switchDuration,
                                            ),
                                            AppSpacing.gapW6,
                                            _dirPill(
                                              context.tr(
                                                'dictionary.direction.enToVi',
                                              ),
                                              DictionaryDirection.enToVi,
                                              const Key('dictDirEnVi'),
                                              switchDuration,
                                            ),
                                            AppSpacing.gapW6,
                                            _dirPill(
                                              context.tr(
                                                'dictionary.direction.viToEn',
                                              ),
                                              DictionaryDirection.viToEn,
                                              const Key('dictDirViEn'),
                                              switchDuration,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.grey100),
                    ],
                  ),
                ),

                // Phần nội dung chính: chuyển trượt mượt giữa Tra từ / Dịch câu / Chi tiết từ mà vẫn giữ nguyên trạng thái tab Dịch câu
                Expanded(
                  child: DictionaryAnimatedKeepAliveDeck(
                    activeIndex: _loadingDetail || _detail != null
                        ? 2
                        : (_mode == _DictionarySheetMode.translate ? 1 : 0),
                    duration: switchDuration,
                    children: [
                      AnimatedSwitcher(
                        duration: switchDuration,
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _buildSearchBody(),
                      ),
                      DictionaryTranslatePane(
                        key: const ValueKey('dictTranslatePane'),
                        controller: widget.controller,
                        initialText: _translateSeedText,
                        initialDirection: _direction,
                        speakingText: _speakingWord,
                        onSpeak: _speak,
                        onOpenWordDetail: (word) => unawaited(
                          _openWordDetail(word, fromTranslate: true),
                        ),
                        onAskAiUpgrade: !widget.canAskAi
                            ? null
                            : (result) {
                                Navigator.of(context).pop(
                                  DictionaryAiHandoff.upgradeTranslation(
                                    sourceText: result.sourceText,
                                    translatedText: result.translatedText,
                                    direction: result.resolvedDirection,
                                  ),
                                );
                              },
                      ),
                      _loadingDetail
                          ? const Center(
                              key: ValueKey('dictLoadingDetail'),
                              child: CircularProgressIndicator(
                                color: AppColors.petrol,
                              ),
                            )
                          : (_detail != null
                                ? _buildDetailView(_detail!)
                                : const SizedBox.shrink()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
