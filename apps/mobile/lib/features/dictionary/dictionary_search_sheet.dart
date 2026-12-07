import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_tts_helper.dart';
import 'dictionary_floating_bubble.dart';
import 'offline_dictionary_controller.dart';
import 'offline_dictionary_models.dart';

Future<void> showOfflineDictionarySheet({
  required BuildContext context,
  required OfflineDictionaryController controller,
  VocabularyController? vocabulary,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) => _OfflineDictionarySheet(
      controller: controller,
      vocabulary: vocabulary,
    ),
  );
}

class _OfflineDictionarySheet extends StatefulWidget {
  const _OfflineDictionarySheet({
    required this.controller,
    required this.vocabulary,
  });

  final OfflineDictionaryController controller;
  final VocabularyController? vocabulary;

  @override
  State<_OfflineDictionarySheet> createState() =>
      _OfflineDictionarySheetState();
}

class _OfflineDictionarySheetState extends State<_OfflineDictionarySheet> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();

  DictionaryDirection _direction = DictionaryDirection.auto;
  List<DictionarySearchHit> _hits = const <DictionarySearchHit>[];
  bool _searching = false;
  Timer? _debounce;
  int _searchEpoch = 0;

  DictionaryWordDetail? _detail;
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
      if (mounted) _searchFocus.requestFocus();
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

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    if (_detail != null) {
      setState(() {
        _detail = null;
        _selectedPos = null;
        _saveFeedback = null;
      });
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _hits = const [];
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 80), () {
      unawaited(_runSearch(trimmed));
    });
  }

  Future<void> _runSearch(String query) async {
    final req = ++_searchEpoch;
    setState(() => _searching = true);
    try {
      final results = await widget.controller.search(
        query,
        direction: _direction,
        limit: 24,
      );
      if (!mounted || req != _searchEpoch) return;
      setState(() {
        _hits = results;
        _searching = false;
      });
    } catch (_) {
      if (mounted && req == _searchEpoch) {
        setState(() {
          _hits = const [];
          _searching = false;
        });
      }
    }
  }

  void _changeDirection(DictionaryDirection next) {
    if (_direction == next) return;
    setState(() => _direction = next);
    final q = _searchController.text.trim();
    if (q.isNotEmpty) {
      unawaited(_runSearch(q));
    }
  }

  Future<void> _openWordDetail(String word) async {
    final clean = word.trim();
    if (clean.isEmpty) return;
    _searchFocus.unfocus();
    setState(() {
      _loadingDetail = true;
      _saveFeedback = null;
    });
    final detail = await widget.controller.lookupWord(clean);
    if (!mounted) return;
    setState(() {
      _detail = detail;
      _selectedPos = detail != null && detail.availablePos.isNotEmpty
          ? detail.availablePos.first
          : null;
      _loadingDetail = false;
    });
  }

  Future<void> _speak(String word) async {
    final clean = word.trim();
    if (clean.isEmpty || _speakingWord != null) return;
    setState(() => _speakingWord = clean);
    try {
      final ok = await _tts.speak(clean);
      if (!ok && mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(VocabularyTtsHelper.unavailableMessage),
            ),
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
      if (!mounted) return;
    }

    final personalDecks = vocab.decks.where((d) => !d.isSystem).toList();
    final chosen = await showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.grey0,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: Text(
          'Lưu “${detail.word}” vào bộ từ',
          style: designHeading(17, color: AppColors.grey900),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.bookmark_added_outlined,
                    color: AppColors.primary700,
                  ),
                  title: const Text('Từ đã lưu'),
                  subtitle: const Text('Bộ từ mặc định'),
                  onTap: () => Navigator.of(dialogCtx).pop('__default__'),
                ),
                for (final deck in personalDecks)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.folder_outlined,
                      color: AppColors.grey700,
                    ),
                    title: Text(deck.name),
                    subtitle: Text('${deck.totalWords} từ'),
                    onTap: () => Navigator.of(dialogCtx).pop(deck.id),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Đóng'),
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
                ? 'Từ đã lưu'
                : personalDecks
                          .where((d) => d.id == chosen)
                          .firstOrNull
                          ?.name ??
                      'Bộ từ');
      setState(() {
        _savedDeckByKey[saveKey] = resolved;
        _saveFeedback = 'Đã lưu vào “$resolved”';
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
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return LookupScope.disabled(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          height: maxHeight,
          decoration: const BoxDecoration(
            color: AppColors.grey0,
            borderRadius: AppRadius.bottomSheetRadius,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.grey300,
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        size: 20,
                        color: DictionaryFloatingBubble.accentColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Từ điển ngoại tuyến',
                        style: designHeading(18, color: AppColors.grey900),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: DictionaryFloatingBubble.accentSoft,
                          borderRadius: AppRadius.pill,
                        ),
                        child: Text(
                          'Anh ↔ Việt',
                          style: designText(
                            11.5,
                            weight: FontWeight.w700,
                            color: DictionaryFloatingBubble.accentColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Đóng từ điển',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    key: const Key('offlineDictionarySearchField'),
                    controller: _searchController,
                    focusNode: _searchFocus,
                    textInputAction: TextInputAction.search,
                    onChanged: _onQueryChanged,
                    onSubmitted: (val) {
                      if (_hits.isNotEmpty) {
                        unawaited(_openWordDetail(_hits.first.word));
                      } else if (val.trim().isNotEmpty) {
                        unawaited(_openWordDetail(val.trim()));
                      }
                    },
                    style: designText(15, color: AppColors.grey900),
                    decoration: InputDecoration(
                      hintText: 'Nhập từ tiếng Anh hoặc tiếng Việt…',
                      hintStyle: designText(14, color: AppColors.grey500),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.grey600,
                      ),
                      suffixIcon: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _searchController,
                        builder: (context, val, _) => val.text.isEmpty
                            ? const SizedBox.shrink()
                            : IconButton(
                                tooltip: 'Xóa từ khóa',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _onQueryChanged('');
                                  _searchFocus.requestFocus();
                                },
                              ),
                      ),
                      filled: true,
                      fillColor: AppColors.grey25,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.grey200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.grey200),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: DictionaryFloatingBubble.accentColor,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      _dirChip('Tự động', DictionaryDirection.auto, const Key('dictDirAuto')),
                      _dirChip('Anh → Việt', DictionaryDirection.enToVi, const Key('dictDirEnVi')),
                      _dirChip('Việt → Anh', DictionaryDirection.viToEn, const Key('dictDirViEn')),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.grey100),
                Expanded(
                  child: _loadingDetail
                      ? const Center(child: CircularProgressIndicator())
                      : (_detail != null
                            ? _buildDetailView(_detail!)
                            : _buildSearchBody()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dirChip(String label, DictionaryDirection dir, Key key) {
    final selected = _direction == dir;
    return ChoiceChip(
      key: key,
      label: Text(
        label,
        style: designText(
          12.5,
          weight: FontWeight.w600,
          color: selected
              ? DictionaryFloatingBubble.accentColor
              : AppColors.grey700,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      backgroundColor: AppColors.grey25,
      selectedColor: DictionaryFloatingBubble.accentSoft,
      side: BorderSide(
        color: selected
            ? DictionaryFloatingBubble.accentColor
            : AppColors.grey200,
      ),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.pill),
      onSelected: (_) => _changeDirection(dir),
    );
  }

  Widget _buildSearchBody() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      return ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final history = widget.controller.recentWords;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (history.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tra gần đây',
                      style: designText(
                        13,
                        weight: FontWeight.w700,
                        color: AppColors.grey700,
                      ),
                    ),
                    TextButton(
                      onPressed: widget.controller.clearHistory,
                      child: const Text('Xóa tất cả'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final word in history)
                      InputChip(
                        label: Text(word),
                        onPressed: () {
                          _searchController.text = word;
                          unawaited(_openWordDetail(word));
                        },
                        onDeleted: () =>
                            unawaited(widget.controller.removeHistoryItem(word)),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.cardSm,
                  border: Border.all(color: AppColors.grey100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mẹo tra nhanh không cần AI',
                      style: designText(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '• Anh → Việt: gõ từ gốc hoặc từ chia thì (vd: passport, went, studies).\n'
                      '• Việt → Anh: gõ có dấu hoặc không dấu (vd: hộ chiếu, ho chieu).',
                      style: designText(13, color: AppColors.grey700, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }

    if (_searching && _hits.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_hits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Không tìm thấy “$query” trong gói từ điển ngoại tuyến.',
            textAlign: TextAlign.center,
            style: designText(14, color: AppColors.grey600),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: _hits.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final hit = _hits[index];
        final isViHit = hit.matchDirection == DictionaryDirection.viToEn;
        return Material(
          color: AppColors.grey0,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => unawaited(_openWordDetail(hit.word)),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.grey200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              hit.word,
                              style: designText(
                                15.5,
                                weight: FontWeight.w700,
                                color: AppColors.grey900,
                              ),
                            ),
                            if (hit.phonetic.isNotEmpty)
                              Text(
                                hit.phonetic,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12.5,
                                  color: AppColors.grey600,
                                ),
                              ),
                            if (hit.partOfSpeech.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.grey50,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  hit.partOfSpeech,
                                  style: designText(
                                    11,
                                    weight: FontWeight.w600,
                                    color: AppColors.grey700,
                                  ),
                                ),
                              ),
                            if (isViHit)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: DictionaryFloatingBubble.accentSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Việt → Anh',
                                  style: designText(
                                    10.5,
                                    weight: FontWeight.w700,
                                    color: DictionaryFloatingBubble.accentColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (hit.lemma != null && hit.lemma!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Từ gốc: ${hit.lemma}',
                            style: designText(
                              12,
                              weight: FontWeight.w500,
                              color: AppColors.primary700,
                            ),
                          ),
                        ],
                        if (hit.shortMeaning.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            hit.shortMeaning,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              13.5,
                              color: AppColors.grey800,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Nghe phát âm',
                    onPressed: _speakingWord != null
                        ? null
                        : () => unawaited(_speak(hit.word)),
                    icon: Icon(
                      _speakingWord == hit.word
                          ? Icons.volume_up_rounded
                          : Icons.volume_up_outlined,
                      size: 20,
                      color: DictionaryFloatingBubble.accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailView(DictionaryWordDetail detail) {
    final senses = detail.sensesForPos(_selectedPos);
    final canSave = widget.vocabulary != null && widget.vocabulary!.active;
    final firstPos = senses.isNotEmpty ? senses.first.pos : detail.partOfSpeech;
    final saveKey = '${detail.word.toLowerCase()}::${firstPos.toLowerCase()}';
    final savedDeckName = _savedDeckByKey[saveKey];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _detail = null;
              _saveFeedback = null;
            }),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Quay lại danh sách'),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                detail.word,
                style: designHeading(24, color: AppColors.grey900),
              ),
            ),
            IconButton(
              tooltip: 'Nghe phát âm',
              onPressed: _speakingWord != null
                  ? null
                  : () => unawaited(_speak(detail.word)),
              icon: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: DictionaryFloatingBubble.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _speakingWord == detail.word
                      ? Icons.volume_up_rounded
                      : Icons.volume_up_outlined,
                  color: DictionaryFloatingBubble.accentColor,
                ),
              ),
            ),
          ],
        ),
        if (detail.phonetic.isNotEmpty ||
            (detail.lemma != null && detail.lemma!.isNotEmpty))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (detail.phonetic.isNotEmpty)
                  Text(
                    detail.phonetic,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      color: AppColors.grey600,
                    ),
                  ),
                if (detail.lemma != null && detail.lemma!.isNotEmpty)
                  Text(
                    'Từ gốc: ${detail.lemma}',
                    style: designText(
                      13.5,
                      weight: FontWeight.w600,
                      color: AppColors.primary700,
                    ),
                  ),
              ],
            ),
          ),
        if (detail.availablePos.length >= 2) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final pos in detail.availablePos)
                ChoiceChip(
                  label: Text(pos),
                  selected: pos == _selectedPos,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _selectedPos = pos),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        for (final sense in senses)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: Border.all(color: AppColors.grey100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sense.pos,
                  style: designText(
                    11.5,
                    weight: FontWeight.w700,
                    color: DictionaryFloatingBubble.accentColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sense.definition,
                  style: designText(
                    15,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.4,
                  ),
                ),
                if (sense.exampleEn.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    sense.exampleEn,
                    style: designText(
                      13.5,
                      color: AppColors.grey800,
                      height: 1.35,
                    ),
                  ),
                ],
                if (sense.exampleVi.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    sense.exampleVi,
                    style: designText(
                      13,
                      color: AppColors.grey600,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (detail.isWiktionaryAttribution)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(
              'Nguồn: Wiktionary · CC BY-SA 4.0',
              style: designText(11.5, color: AppColors.grey600),
            ),
          ),
        if (_saveFeedback != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _saveFeedback!,
              style: designText(
                13,
                weight: FontWeight.w600,
                color: AppColors.primary700,
              ),
            ),
          ),
        if (canSave)
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              key: const Key('offlineDictionarySaveWordButton'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.grey900,
                foregroundColor: AppColors.grey0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.buttonRadius,
                ),
              ),
              onPressed: _saving ? null : () => unawaited(_saveCurrentWord(detail)),
              icon: Icon(
                savedDeckName != null
                    ? Icons.check_rounded
                    : Icons.bookmark_add_outlined,
                size: 18,
              ),
              label: Text(
                _saving
                    ? 'Đang lưu…'
                    : (savedDeckName != null
                          ? 'Đã lưu ($savedDeckName)'
                          : 'Lưu vào bộ từ'),
              ),
            ),
          ),
      ],
    );
  }
}
