import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../dictionary/dictionary_theme.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../dictionary/offline_dictionary_models.dart';
import '../dictionary/offline_sentence_translator.dart';
import '../learning/reading_word_lookup_sheet.dart';

/// Thanh trợ thủ ngoại tuyến ngay trên ô nhập chat AI Tutor:
/// 1) Autocomplete tiền tố FTS5 (<50ms) khi đang chờ nhập từ cần giải thích.
/// 2) Gợi ý "Dịch nháp Việt → Anh (0 lượt AI)" khi người dùng gõ tiếng Việt
///    trong lượt trả lời tiếng Anh của chế độ Roleplay.
class AiTutorInputOfflineAssistBar extends StatefulWidget {
  const AiTutorInputOfflineAssistBar({
    super.key,
    required this.inputController,
    required this.pendingVocabExplain,
    required this.isRoleplayTurn,
    required this.isSending,
    required this.onPickVocabWord,
  });

  final TextEditingController inputController;
  final bool pendingVocabExplain;
  final bool isRoleplayTurn;
  final bool isSending;
  final ValueChanged<String> onPickVocabWord;

  @override
  State<AiTutorInputOfflineAssistBar> createState() =>
      _AiTutorInputOfflineAssistBarState();
}

class _AiTutorInputOfflineAssistBarState
    extends State<AiTutorInputOfflineAssistBar> {
  Timer? _debounce;
  List<DictionarySearchHit> _hits = const <DictionarySearchHit>[];
  int _searchEpoch = 0;
  bool _translatingDraft = false;
  String? _draftError;

  @override
  void initState() {
    super.initState();
    widget.inputController.addListener(_onInputChanged);
  }

  @override
  void didUpdateWidget(covariant AiTutorInputOfflineAssistBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inputController != widget.inputController) {
      oldWidget.inputController.removeListener(_onInputChanged);
      widget.inputController.addListener(_onInputChanged);
    }
    if (oldWidget.pendingVocabExplain != widget.pendingVocabExplain &&
        !widget.pendingVocabExplain &&
        _hits.isNotEmpty) {
      _hits = const <DictionarySearchHit>[];
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.inputController.removeListener(_onInputChanged);
    super.dispose();
  }

  void _onInputChanged() {
    if (!mounted) return;
    if (_draftError != null) {
      _draftError = null;
    }
    final text = widget.inputController.text.trim();
    if (!widget.pendingVocabExplain) {
      if (_hits.isNotEmpty) {
        setState(() => _hits = const <DictionarySearchHit>[]);
      } else if (widget.isRoleplayTurn) {
        setState(() {});
      }
      return;
    }

    _debounce?.cancel();
    if (text.length < 2 || looksLikeSentenceQuery(text)) {
      if (_hits.isNotEmpty) {
        setState(() => _hits = const <DictionarySearchHit>[]);
      }
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 80), () {
      unawaited(_runVocabAutocomplete(text));
    });
  }

  Future<void> _runVocabAutocomplete(String query) async {
    final dict = LookupScope.maybeUnlistenedOf(context)?.offlineDictionary;
    if (dict == null || !dict.isInstalled) return;
    final epoch = ++_searchEpoch;
    final results = await dict.search(
      query,
      direction: DictionaryDirection.enToVi,
      limit: 5,
    );
    if (!mounted || epoch != _searchEpoch || !widget.pendingVocabExplain) {
      return;
    }
    setState(() => _hits = results);
  }

  Future<void> _translateRoleplayDraft() async {
    final dict = LookupScope.maybeUnlistenedOf(context)?.offlineDictionary;
    final raw = widget.inputController.text.trim();
    if (dict == null || raw.isEmpty || _translatingDraft) return;

    setState(() {
      _translatingDraft = true;
      _draftError = null;
    });
    try {
      final res = await dict.translateSentence(
        raw,
        direction: DictionaryDirection.viToEn,
      );
      if (!mounted) return;
      final out = res.translatedText.trim();
      if (out.isNotEmpty) {
        widget.inputController.text = out;
        widget.inputController.selection = TextSelection.collapsed(
          offset: out.length,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _draftError =
              'Chưa tải được gói dịch nháp ngoại tuyến. Thử lại sau nhé.',
        );
      }
    } finally {
      if (mounted) setState(() => _translatingDraft = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dict = LookupScope.maybeOf(context)?.offlineDictionary;
    if (dict == null || widget.isSending) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: dict,
      builder: (context, _) => _buildAssistBar(dict),
    );
  }

  Widget _buildAssistBar(OfflineDictionaryController dict) {

    if (widget.pendingVocabExplain && dict.isInstalled && _hits.isNotEmpty) {
      return Container(
        key: const Key('aiTutorVocabAutocompleteStrip'),
        width: double.infinity,
        color: AppColors.grey0,
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 4),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Icon(
                Icons.auto_stories_rounded,
                size: 14,
                color: DictionaryPalette.petrolInk,
              ),
              const SizedBox(width: 6),
              for (var i = 0; i < _hits.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Material(
                  color: DictionaryPalette.petrolBg,
                  shape: const StadiumBorder(
                    side: BorderSide(color: DictionaryPalette.petrolBorder),
                  ),
                  child: InkWell(
                    key: ValueKey('aiTutorAutocompleteHit_${_hits[i].word}'),
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      final picked = _hits[i].word;
                      setState(() => _hits = const <DictionarySearchHit>[]);
                      widget.onPickVocabWord(picked);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _hits[i].word,
                            style: designText(
                              12.5,
                              weight: FontWeight.w700,
                              color: DictionaryPalette.petrolDarkInk,
                            ),
                          ),
                          if (_hits[i].shortMeaning.isNotEmpty) ...[
                            const SizedBox(width: 5),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 110),
                              child: Text(
                                _hits[i].shortMeaning,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: designText(
                                  11.5,
                                  color: AppColors.grey700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final text = widget.inputController.text.trim();
    final showRoleplayDraftHelper =
        widget.isRoleplayTurn &&
        text.length >= 4 &&
        looksLikeSentenceQuery(text) &&
        detectSentenceDirection(text) == DictionaryDirection.viToEn;

    if (!showRoleplayDraftHelper) {
      return const SizedBox.shrink();
    }

    return Container(
      key: const Key('aiTutorRoleplayDraftHelper'),
      width: double.infinity,
      color: DictionaryPalette.petrolBg,
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 7, AppSpacing.md, 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.translate_rounded,
                size: 15,
                color: DictionaryPalette.petrolInk,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Đang gõ tiếng Việt trong lượt Roleplay',
                  style: designText(
                    12,
                    weight: FontWeight.w600,
                    color: DictionaryPalette.petrolDarkInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: DictionaryPalette.petrol,
                shape: const StadiumBorder(),
                child: InkWell(
                  key: const Key('aiTutorRoleplayDraftTranslateButton'),
                  customBorder: const StadiumBorder(),
                  onTap: _translatingDraft
                      ? null
                      : () => unawaited(_translateRoleplayDraft()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    child: Text(
                      _translatingDraft
                          ? 'Đang dịch…'
                          : (dict.sentenceModelReady
                                ? 'Dịch nháp sang Anh (0 lượt)'
                                : 'Tải & dịch nháp (~30 MB)'),
                      style: designText(
                        11.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_draftError != null) ...[
            const SizedBox(height: 4),
            Text(
              _draftError!,
              style: designText(11.5, color: AppColors.error200),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dải chip từ khóa tiếng Anh bấm tra nhanh ngoại tuyến ngay dưới câu mẫu trên thẻ AI.
class AiTutorOfflineKeywordStrip extends StatefulWidget {
  const AiTutorOfflineKeywordStrip({
    super.key,
    required this.englishText,
    this.maxCount = 5,
  });

  final String englishText;
  final int maxCount;

  @override
  State<AiTutorOfflineKeywordStrip> createState() =>
      _AiTutorOfflineKeywordStripState();
}

class _AiTutorOfflineKeywordStripState
    extends State<AiTutorOfflineKeywordStrip> {
  List<String> _verifiedWords = const <String>[];
  String _loadedForText = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoadKeywords();
  }

  @override
  void didUpdateWidget(covariant AiTutorOfflineKeywordStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.englishText != widget.englishText) {
      _maybeLoadKeywords();
    }
  }

  void _maybeLoadKeywords() {
    final text = widget.englishText.trim();
    if (text.isEmpty || text == _loadedForText) return;
    final dict = LookupScope.maybeOf(context)?.offlineDictionary;
    if (dict == null || !dict.isInstalled) return;
    _loadedForText = text;
    unawaited(_resolveVerifiedKeywords(dict, text));
  }

  Future<void> _resolveVerifiedKeywords(
    OfflineDictionaryController dict,
    String text,
  ) async {
    final candidates = extractEnglishKeywordsFromSentence(
      text,
      maxCount: widget.maxCount + 2,
    );
    final verified = <String>[];
    for (final word in candidates) {
      final detail = await dict.lookupWord(word, recordHistory: false);
      if (!mounted || _loadedForText != text) return;
      if (detail != null) {
        verified.add(detail.word);
        if (verified.length >= widget.maxCount) break;
      }
    }
    if (!mounted || _loadedForText != text) return;
    setState(() => _verifiedWords = verified);
  }

  @override
  Widget build(BuildContext context) {
    if (_verifiedWords.isEmpty) return const SizedBox.shrink();
    final scope = LookupScope.maybeOf(context);
    final dict = scope?.offlineDictionary;
    if (dict == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chạm từ để tra nhanh ngoại tuyến:',
            style: designText(
              11.5,
              weight: FontWeight.w600,
              color: DictionaryPalette.petrolInk,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final word in _verifiedWords)
                Material(
                  color: DictionaryPalette.petrolBg,
                  shape: const StadiumBorder(
                    side: BorderSide(color: DictionaryPalette.petrolBorder),
                  ),
                  child: InkWell(
                    key: ValueKey('aiTutorKeywordChip_$word'),
                    customBorder: const StadiumBorder(),
                    onTap: () => unawaited(
                      showContextualWordLookup(
                        context: context,
                        word: word,
                        sentence: widget.englishText,
                        source: 'ai_tutor',
                        cefr: scope?.cefr,
                        vocabulary: scope?.vocabulary,
                        tutor: scope?.tutor,
                        offlineDictionary: dict,
                        isInsideAiTutorSheet: true,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            word,
                            style: designText(
                              12,
                              weight: FontWeight.w600,
                              color: DictionaryPalette.petrolDarkInk,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.arrow_outward_rounded,
                            size: 11,
                            color: DictionaryPalette.petrol,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Nút dịch nhanh ngoại tuyến trên thẻ AI khi LLM để trống bản dịch tiếng Việt.
class AiTutorInlineOfflineTranslateToggle extends StatefulWidget {
  const AiTutorInlineOfflineTranslateToggle({
    super.key,
    required this.englishText,
  });

  final String englishText;

  @override
  State<AiTutorInlineOfflineTranslateToggle> createState() =>
      _AiTutorInlineOfflineTranslateToggleState();
}

class _AiTutorInlineOfflineTranslateToggleState
    extends State<AiTutorInlineOfflineTranslateToggle> {
  String? _translated;
  bool _loading = false;
  bool _visible = false;

  Future<void> _toggle() async {
    if (_translated != null) {
      setState(() => _visible = !_visible);
      return;
    }
    final dict = LookupScope.maybeUnlistenedOf(context)?.offlineDictionary;
    if (dict == null || !dict.sentenceModelReady || _loading) return;
    setState(() => _loading = true);
    try {
      final res = await dict.translateSentence(
        widget.englishText,
        direction: DictionaryDirection.enToVi,
      );
      if (!mounted) return;
      if (res.translatedText.trim().isNotEmpty) {
        setState(() {
          _translated = res.translatedText.trim();
          _visible = true;
        });
      }
    } catch (_) {
      // Bỏ qua lặng lẽ nếu máy không hỗ trợ ML Kit
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dict = LookupScope.maybeOf(context)?.offlineDictionary;
    if (dict == null || widget.englishText.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: dict,
      builder: (context, _) {
        if (!dict.sentenceModelReady) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            InkWell(
              key: const Key('aiTutorInlineOfflineTranslateBtn'),
              borderRadius: AppRadius.pill,
              onTap: _loading ? null : () => unawaited(_toggle()),
              child: Text(
                _loading
                    ? 'Đang dịch ngoại tuyến…'
                    : (_visible
                          ? 'Ẩn bản dịch ngoại tuyến'
                          : 'Dịch nhanh ngoại tuyến'),
                style: designText(
                  12,
                  weight: FontWeight.w600,
                  color: DictionaryPalette.petrolInk,
                ),
              ),
            ),
            if (_visible && _translated != null) ...[
              const SizedBox(height: 4),
              Text(
                _translated!,
                style: designText(13, color: AppColors.grey700, height: 1.4),
              ),
            ],
          ],
        );
      },
    );
  }
}
