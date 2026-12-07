import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_controller.dart';
import '../ai_tutor/ai_tutor_models.dart';
import '../ai_tutor/ai_tutor_sheet.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_models.dart';
import '../vocabulary/vocabulary_tts_helper.dart';

Future<void> showReadingWordLookup({
  required BuildContext context,
  required String passage,
  required TextRange wordRange,
  required List<Json> lessonWords,
  required String? cefr,
  required VocabularyController? vocabulary,
  required AiTutorController? tutor,
  required VoidCallback onInteraction,
  required ValueChanged<bool> onTutorChanged,
}) {
  final word = passage.substring(wordRange.start, wordRange.end);
  final sentence = extractSentenceAround(passage, wordRange);
  return showContextualWordLookup(
    context: context,
    word: word,
    sentence: sentence,
    source: 'reading',
    cefr: cefr,
    lessonWords: lessonWords,
    vocabulary: vocabulary,
    tutor: tutor,
    onInteraction: onInteraction,
    onTutorChanged: onTutorChanged,
  );
}

Future<void> showContextualWordLookup({
  required BuildContext context,
  required String word,
  required String sentence,
  String source = 'general',
  String? cefr,
  List<Json> lessonWords = const <Json>[],
  VocabularyController? vocabulary,
  AiTutorController? tutor,
  ApiClient? apiClient,
  OfflineDictionaryController? offlineDictionary,
  VoidCallback? onInteraction,
  ValueChanged<bool>? onLookupOpenChanged,
  ValueChanged<bool>? onTutorChanged,
  bool isInsideAiTutorSheet = false,
  bool openAiImmediately = false,
}) async {
  onLookupOpenChanged?.call(true);
  try {
    _LookupOpenAiRequest? openAiRequest;
    if (openAiImmediately && tutor != null && tutor.active) {
      openAiRequest = _LookupOpenAiRequest(
        selectedDeckId: null,
        selectedDeckLabel: VocabularyController.deckNameForSource(source),
        phoneticFallback: '',
        savedDeckByScopeAndKey: <String, String>{},
      );
    } else {
      openAiRequest = await showModalBottomSheet<_LookupOpenAiRequest>(
        context: context,
        useRootNavigator: false,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (sheetContext) => _ReadingWordLookupSheet(
          word: word,
          sentence: sentence,
          source: source,
          lessonWords: lessonWords,
          cefr: cefr,
          vocabulary: vocabulary,
          tutor: tutor,
          apiClient: apiClient,
          offlineDictionary: offlineDictionary,
          onInteraction: onInteraction,
          isInsideAiTutorSheet: isInsideAiTutorSheet,
        ),
      );
    }

    if (openAiRequest == null || tutor == null || !tutor.active) return;

    final trimmedWord = word.trim();
    final trimmedSentence = sentence.trim();
    final prompt = trimmedSentence.isNotEmpty
        ? 'Giải thích ngắn gọn, dễ hiểu nghĩa của "$trimmedWord" sát ngữ cảnh câu này, cho ví dụ Anh–Việt tự nhiên và tạo thẻ từ vựng chuẩn.'
        : 'Giải thích ngắn gọn, dễ hiểu nghĩa và cách dùng của "$trimmedWord", cho ví dụ Anh–Việt tự nhiên và tạo thẻ từ vựng chuẩn.';
    final display = trimmedSentence.isNotEmpty
        ? 'Giải thích “$trimmedWord” trong câu này.'
        : 'Giải thích “$trimmedWord”.';

    if (isInsideAiTutorSheet) {
      unawaited(
        tutor.sendMessage(
          prompt,
          quickAction: 'VOCAB_EXPLAIN',
          displayOverride: display,
        ),
      );
      return;
    }

    if (!context.mounted) return;
    final chat = tutor.focusOnWord(
      word: trimmedWord,
      sentence: trimmedSentence,
      cefr: cefr,
      surfaceKind: source,
    );
    final req = openAiRequest;
    final scopeKey = req.selectedDeckId ?? 'source:$source';

    _ReadingWordEntry entryForCard(TutorVocabCard card) {
      final rawWord = card.word.trim();
      final english = _clipText(
        rawWord.isNotEmpty ? rawWord : trimmedWord,
        100,
      );
      final meaning = _clipText(card.meaningVi, 500);
      final phonetic = card.phonetic.trim().isNotEmpty
          ? _clipText(card.phonetic, 100)
          : _clipText(req.phoneticFallback, 100);
      return _ReadingWordEntry(
        english: english,
        meaning: meaning,
        phonetic: phonetic,
        partOfSpeech: _clipText(card.partOfSpeech, 50),
        example: _clipText(card.exampleEn, 1000),
        translation: _clipText(card.exampleVi, 1000),
        sourceLabel: 'Nghĩa theo AI',
      );
    }

    onTutorChanged?.call(true);
    try {
      unawaited(
        chat.sendMessage(
          prompt,
          quickAction: 'VOCAB_EXPLAIN',
          displayOverride: display,
        ),
      );
      await showAiTutorSheet(
        context: context,
        controller: chat,
        vocabularyController: vocabulary,
        wordSaveActions: vocabulary == null
            ? null
            : (
                canSave: (card) =>
                    vocabulary.active &&
                    card.word.trim().isNotEmpty &&
                    card.meaningVi.trim().isNotEmpty,
                savedDeck: (card) {
                  final entry = entryForCard(card);
                  return req.savedDeckByScopeAndKey['$scopeKey::${entry.key}'];
                },
                save: (card) async {
                  if (!vocabulary.active) {
                    throw const ApiFailure('Phiên đăng nhập đã thay đổi.');
                  }
                  final entry = entryForCard(card);
                  final compositeKey = '$scopeKey::${entry.key}';
                  if (req.savedDeckByScopeAndKey[compositeKey]
                      case final String existingName) {
                    return existingName;
                  }
                  final result = req.selectedDeckId != null
                      ? await vocabulary.saveLookupWordToDeck(
                          req.selectedDeckId!,
                          entry.toJson(),
                        )
                      : await vocabulary.saveReadingWord(
                          entry.toJson(),
                          source: source,
                        );
                  if (!vocabulary.active) {
                    throw const ApiFailure('Phiên đăng nhập đã thay đổi.');
                  }
                  final deckName = _text((result['deck'] as Map?)?['name']);
                  final resolvedName = deckName.isNotEmpty
                      ? deckName
                      : req.selectedDeckLabel;
                  req.savedDeckByScopeAndKey[compositeKey] = resolvedName;
                  return resolvedName;
                },
              ),
      );
    } finally {
      chat.dispose();
      onTutorChanged?.call(false);
    }
  } finally {
    onLookupOpenChanged?.call(false);
  }
}

class _LookupOpenAiRequest {
  const _LookupOpenAiRequest({
    required this.selectedDeckId,
    required this.selectedDeckLabel,
    required this.phoneticFallback,
    required this.savedDeckByScopeAndKey,
  });

  final String? selectedDeckId;
  final String selectedDeckLabel;
  final String phoneticFallback;
  final Map<String, String> savedDeckByScopeAndKey;
}

String _lookupWordKey(String word) =>
    word.trim().toLowerCase().replaceAll(RegExp(r'[‘’ʼʻ]'), "'");

String _text(Object? value) => value is String ? value.trim() : '';

String _clipText(String value, int maxLength) {
  final trimmed = value.trim();
  if (trimmed.length <= maxLength) return trimmed;
  var end = maxLength;
  if (end > 0) {
    final last = trimmed.codeUnitAt(end - 1);
    if (last >= 0xD800 && last <= 0xDBFF) {
      end -= 1;
    }
  }
  return trimmed.substring(0, end).trimRight();
}

class _ReadingWordLookupSheet extends StatefulWidget {
  const _ReadingWordLookupSheet({
    required this.word,
    required this.sentence,
    required this.source,
    required this.lessonWords,
    required this.cefr,
    required this.vocabulary,
    required this.tutor,
    required this.apiClient,
    required this.offlineDictionary,
    required this.onInteraction,
    required this.isInsideAiTutorSheet,
  });

  final String word;
  final String sentence;
  final String source;
  final String? cefr;
  final List<Json> lessonWords;
  final VocabularyController? vocabulary;
  final AiTutorController? tutor;
  final ApiClient? apiClient;
  final OfflineDictionaryController? offlineDictionary;
  final VoidCallback? onInteraction;
  final bool isInsideAiTutorSheet;

  @override
  State<_ReadingWordLookupSheet> createState() =>
      _ReadingWordLookupSheetState();
}

class _ReadingWordLookupSheetState extends State<_ReadingWordLookupSheet> {
  static const _defaultDeckChoice = '__default__';
  final Map<String, String> _savedDeckByScopeAndKey = {};

  List<_ReadingWordEntry> _entries = const <_ReadingWordEntry>[];
  List<String> _availablePos = const <String>[];
  String? _selectedPos;
  int _selectedMeaningIndex = 0;
  bool _meaningsExpanded = false;

  String? _lemma;
  String _phonetic = '';
  bool _isWiktionary = false;

  String? _selectedDeckId;
  String? _selectedDeckCustomName;
  bool _loadingDecks = false;

  bool _lookingUp = false;
  bool _saving = false;
  String? _saveError;
  bool _isSpeakingAudio = false;
  final VocabularyTtsHelper _tts = VocabularyTtsHelper();

  String get _defaultDeckName =>
      VocabularyController.deckNameForSource(widget.source);

  String get _targetScopeKey => _selectedDeckId ?? 'source:${widget.source}';

  String get _selectedDeckLabel => _selectedDeckCustomName ?? _defaultDeckName;

  List<_ReadingWordEntry> get _filteredEntries {
    final pos = _selectedPos;
    if (pos == null || pos.isEmpty) return _entries;
    final filtered = _entries
        .where((e) => (e.partOfSpeech.isEmpty ? 'Từ vựng' : e.partOfSpeech) == pos)
        .toList();
    return filtered.isNotEmpty ? filtered : _entries;
  }

  _ReadingWordEntry? get _activeEntry {
    final list = _filteredEntries;
    if (list.isEmpty) return null;
    final idx = _selectedMeaningIndex.clamp(0, list.length - 1);
    return list[idx];
  }

  @override
  void initState() {
    super.initState();
    _initFromLessonWords();
    final vocabulary = widget.vocabulary;
    if (vocabulary != null && vocabulary.active) {
      unawaited(_loadSaved(vocabulary));
      if (vocabulary.decks.isEmpty) {
        unawaited(_preloadDecks(vocabulary));
      }
      if (_entries.isEmpty) {
        unawaited(_lookup());
      }
    } else if (_entries.isEmpty &&
        (widget.apiClient != null ||
            widget.offlineDictionary?.isInstalled == true)) {
      unawaited(_lookup());
    }
  }

  void _initFromLessonWords() {
    final targetKey = _lookupWordKey(widget.word);
    for (final item in widget.lessonWords) {
      if (item['word'] case final String word
          when _lookupWordKey(word) == targetKey) {
        final meaning = _text(item['meaning']);
        if (meaning.isEmpty) continue;
        final pos = _text(item['partOfSpeech']);
        final phonetic = _text(item['phonetic']);
        final entry = _ReadingWordEntry(
          english: word,
          meaning: meaning,
          phonetic: phonetic,
          partOfSpeech: pos,
          example: _text(item['example']),
          translation: _text(item['translation']),
          sourceLabel: 'Nghĩa trong bài',
        );
        _entries = [entry];
        _availablePos = pos.isNotEmpty ? [pos] : const <String>[];
        _selectedPos = pos.isNotEmpty ? pos : null;
        _phonetic = phonetic;
        return;
      }
    }
  }

  Future<void> _preloadDecks(VocabularyController vocabulary) async {
    if (_loadingDecks) return;
    _loadingDecks = true;
    try {
      await vocabulary.loadDecks();
      if (mounted) setState(() {});
    } catch (_) {
      // Deck switching gracefully remains on default skill deck if deck list fails.
    } finally {
      _loadingDecks = false;
    }
  }

  Future<void> _loadSaved(VocabularyController vocabulary) async {
    try {
      final result = await vocabulary.readingWords(source: widget.source);
      if (!mounted || !vocabulary.active) return;
      final deckName = _text((result['deck'] as Map?)?['name']);
      final resolvedName = deckName.isEmpty ? _defaultDeckName : deckName;
      final scopeKey = 'source:${widget.source}';
      setState(() {
        for (final item in (result['items'] as List? ?? []).whereType<Map>()) {
          final key = readingWordSaveKey(
            _text(item['english']),
            _text(item['meaning']),
          );
          _savedDeckByScopeAndKey.putIfAbsent(
            '$scopeKey::$key',
            () => resolvedName,
          );
        }
      });
    } catch (_) {
      // A failed status refresh still leaves server-side save available.
    }
  }

  Future<void> _lookup() async {
    if (_lookingUp) return;
    final offlineDict = widget.offlineDictionary;
    final vocabulary = widget.vocabulary;
    final apiClient = widget.apiClient;
    final canUseOffline = offlineDict != null && offlineDict.isInstalled;
    final canUseVocab = vocabulary != null && vocabulary.active;
    if (!canUseOffline && !canUseVocab && apiClient == null) return;

    setState(() => _lookingUp = true);
    Json? lookup;
    if (canUseOffline) {
      final detail = await offlineDict.lookupWord(
        widget.word,
        recordHistory: false,
      );
      if (detail != null && detail.senses.isNotEmpty) {
        lookup = detail.toLookupJson();
      }
    }
    if (lookup == null) {
      if (canUseVocab) {
        lookup = await vocabulary.lookupWord(
          widget.word,
          sentence: widget.sentence,
        );
      } else if (apiClient != null) {
        lookup = await VocabularyController.lookupWordPublic(
          apiClient,
          widget.word,
          sentence: widget.sentence,
        );
      }
    }
    if (!mounted) return;

    final parsedEntries = <_ReadingWordEntry>[];
    final posList = <String>[];
    String lemma = '';
    String phonetic = '';
    var isWiktionary = false;

    if (lookup != null) {
      final rawWord = _text(lookup['word']);
      final englishWord = rawWord.isEmpty ? widget.word : rawWord;
      lemma = _text(lookup['lemma']);
      if (lemma.isNotEmpty &&
          _lookupWordKey(lemma) == _lookupWordKey(widget.word)) {
        lemma = '';
      }
      phonetic = _text(lookup['phonetic']);
      final rawSource = _text(lookup['source']);
      isWiktionary = rawSource == 'wiktionary' || rawSource == 'offline';
      final srcLabel = switch (rawSource) {
        'curated' => 'Kho từ LingoRoad',
        'wiktionary' => 'Wiktionary · CC BY-SA 4.0',
        'offline' => 'Từ điển ngoại tuyến · Wiktionary',
        'ai' => 'Dịch & Giải nghĩa AI',
        _ => 'Nghĩa từ điển',
      };

      for (final item in (lookup['meanings'] as List? ?? []).whereType<Map>()) {
        final meaning = _text(item['definition']);
        if (meaning.isEmpty) continue;
        final pos = _text(item['pos']);
        final normalizedPos = pos.isEmpty ? 'Từ vựng' : pos;
        if (!posList.contains(normalizedPos)) {
          posList.add(normalizedPos);
        }
        parsedEntries.add(
          _ReadingWordEntry(
            english: englishWord,
            meaning: meaning,
            phonetic: phonetic,
            partOfSpeech: pos,
            example: _text(item['example']),
            translation: _text(item['translation']),
            sourceLabel: srcLabel,
          ),
        );
      }

      if (lookup['availablePos'] is List) {
        for (final p in (lookup['availablePos'] as List).whereType<String>()) {
          final cleanPos = p.trim();
          if (cleanPos.isNotEmpty && !posList.contains(cleanPos)) {
            posList.add(cleanPos);
          }
        }
      }
    }

    setState(() {
      if (_entries.isEmpty && parsedEntries.isNotEmpty) {
        _entries = parsedEntries;
        _availablePos = posList;
        _selectedPos = posList.isNotEmpty ? posList.first : null;
        _selectedMeaningIndex = 0;
        _lemma = lemma.isNotEmpty ? lemma : null;
        _phonetic = phonetic;
        _isWiktionary = isWiktionary;
      }
      _lookingUp = false;
    });
  }

  Future<void> _playPronunciation() async {
    if (_isSpeakingAudio) return;
    widget.onInteraction?.call();
    final targetText = widget.word.trim();
    if (targetText.isEmpty) return;
    setState(() => _isSpeakingAudio = true);
    try {
      final spoken = await _tts.speak(targetText);
      if (!spoken && mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(VocabularyTtsHelper.unavailableMessage),
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isSpeakingAudio = false);
      }
    }
  }

  Future<void> _saveToTarget(
    _ReadingWordEntry entry, {
    required String? deckId,
    required String deckLabel,
  }) async {
    final vocabulary = widget.vocabulary;
    if (vocabulary == null || !vocabulary.active || _saving) return;
    final scopeKey = deckId ?? 'source:${widget.source}';
    final compositeKey = '$scopeKey::${entry.key}';

    setState(() {
      _selectedDeckId = deckId;
      _selectedDeckCustomName = deckId == null ? null : deckLabel;
      _saveError = null;
    });

    if (_savedDeckByScopeAndKey.containsKey(compositeKey)) {
      return;
    }

    setState(() => _saving = true);
    try {
      final result = deckId != null
          ? await vocabulary.saveLookupWordToDeck(deckId, entry.toJson())
          : await vocabulary.saveReadingWord(
              entry.toJson(),
              source: widget.source,
            );
      if (!vocabulary.active) {
        throw const ApiFailure('Phiên đăng nhập đã thay đổi.');
      }
      final deckName = _text((result['deck'] as Map?)?['name']);
      final resolvedName = deckName.isNotEmpty ? deckName : deckLabel;
      if (mounted) {
        setState(() {
          _savedDeckByScopeAndKey[compositeKey] = resolvedName;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _saveError = vocabulary.message(error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openSaveDeckDialog(_ReadingWordEntry entry) async {
    final vocabulary = widget.vocabulary;
    if (vocabulary == null || !vocabulary.active || _saving) return;
    widget.onInteraction?.call();

    if (vocabulary.decks.isEmpty && !_loadingDecks) {
      await _preloadDecks(vocabulary);
      if (!mounted) return;
    }

    final personalDecks = _personalDecks;
    final defaultSaved = _savedDeckByScopeAndKey.containsKey(
      'source:${widget.source}::${entry.key}',
    );

    final chosen = await showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.grey0,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lưu vào bộ từ vựng',
                            style: designHeading(18, color: AppColors.grey900),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Chọn nơi lưu “${widget.word}”',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(13, color: AppColors.grey600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Đóng chọn bộ từ',
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.grey700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SaveDeckPopupTile(
                        title: _defaultDeckName,
                        subtitle: defaultSaved
                            ? 'Đã lưu trong bộ này'
                            : 'Mặc định theo bài học',
                        icon: Icons.auto_stories_outlined,
                        highlighted: true,
                        saved: defaultSaved,
                        onTap: () => Navigator.of(
                          dialogContext,
                        ).pop(_defaultDeckChoice),
                      ),
                      if (personalDecks.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 6),
                          child: Text(
                            'Bộ từ của bạn',
                            style: designText(
                              12,
                              weight: FontWeight.w600,
                              color: AppColors.grey600,
                            ),
                          ),
                        ),
                        for (final deck in personalDecks) ...[
                          _SaveDeckPopupTile(
                            title: deck.name,
                            subtitle:
                                _savedDeckByScopeAndKey.containsKey(
                                  '${deck.id}::${entry.key}',
                                )
                                ? 'Đã lưu trong bộ này'
                                : '${deck.totalWords} từ',
                            icon: Icons.folder_outlined,
                            highlighted: false,
                            saved: _savedDeckByScopeAndKey.containsKey(
                              '${deck.id}::${entry.key}',
                            ),
                            onTap: () =>
                                Navigator.of(dialogContext).pop(deck.id),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || chosen == null) return;
    if (chosen == _defaultDeckChoice) {
      await _saveToTarget(entry, deckId: null, deckLabel: _defaultDeckName);
      return;
    }
    final matched = personalDecks.where((d) => d.id == chosen).toList();
    if (matched.isNotEmpty) {
      await _saveToTarget(
        entry,
        deckId: matched.first.id,
        deckLabel: matched.first.name,
      );
    }
  }

  void _openAiChatbot() {
    widget.onInteraction?.call();
    Navigator.pop(
      context,
      _LookupOpenAiRequest(
        selectedDeckId: _selectedDeckId,
        selectedDeckLabel: _selectedDeckLabel,
        phoneticFallback: _phonetic,
        savedDeckByScopeAndKey: Map<String, String>.from(
          _savedDeckByScopeAndKey,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tts.dispose();
    super.dispose();
  }

  ({Color bg, Color text}) _posStyle(String pos, bool selected) {
    final lower = pos.trim().toLowerCase();
    if (lower.contains('danh') || lower == 'noun' || lower == 'n') {
      return (
        bg: selected ? const Color(0xFFDCEAFE) : const Color(0xFFF0F6FF),
        text: const Color(0xFF1E3A8A),
      );
    }
    if (lower.contains('động') || lower == 'verb' || lower == 'v') {
      return (
        bg: selected ? AppColors.primary100 : AppColors.primary25,
        text: AppColors.primary800,
      );
    }
    if (lower.contains('tính') || lower.contains('adj')) {
      return (
        bg: selected ? const Color(0xFFFEF0C7) : const Color(0xFFFFFAEB),
        text: const Color(0xFF78350F),
      );
    }
    if (lower.contains('trạng') || lower.contains('adv')) {
      return (
        bg: selected ? const Color(0xFFEDE9FE) : const Color(0xFFF5F3FF),
        text: const Color(0xFF4C1D95),
      );
    }
    return (
      bg: selected ? AppColors.grey100 : AppColors.grey50,
      text: AppColors.grey800,
    );
  }

  List<VocabularyDeck> get _personalDecks {
    final vocabulary = widget.vocabulary;
    if (vocabulary == null) return const <VocabularyDeck>[];
    return vocabulary.decks.where((d) => !d.isSystem).toList();
  }

  Widget _buildMetaLine() {
    final singlePos = _availablePos.length == 1 ? _availablePos.first : null;
    final hasMeta =
        singlePos != null || _phonetic.isNotEmpty || _lemma != null;
    if (!hasMeta) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (singlePos != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _posStyle(singlePos, false).bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                singlePos,
                style: designText(
                  12,
                  weight: FontWeight.w600,
                  color: _posStyle(singlePos, false).text,
                ),
              ),
            ),
          if (_phonetic.isNotEmpty)
            Text(
              _phonetic,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.grey600,
              ),
            ),
          if (_lemma case final String lemma)
            Text(
              'Từ gốc: $lemma',
              style: designText(
                13,
                weight: FontWeight.w500,
                color: AppColors.primary700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPosSwitcher() {
    if (_availablePos.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final pos in _availablePos)
            Builder(
              builder: (_) {
                final selected = pos == _selectedPos;
                final palette = _posStyle(pos, selected);
                return ChoiceChip(
                  label: Text(
                    pos,
                    style: designText(
                      12,
                      weight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  backgroundColor: palette.bg,
                  selectedColor: palette.bg,
                  side: BorderSide(
                    color: selected ? AppColors.primary500 : Colors.transparent,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.pill),
                  onSelected: (_) {
                    setState(() {
                      _selectedPos = pos;
                      _selectedMeaningIndex = 0;
                      _meaningsExpanded = false;
                    });
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildActions(_ReadingWordEntry? active) {
    final canSave = active != null && widget.vocabulary?.active == true;
    final canAskAi = widget.tutor?.active == true;
    if (!canSave && !canAskAi) return const SizedBox.shrink();

    final savedName = canSave
        ? _savedDeckByScopeAndKey['$_targetScopeKey::${active.key}']
        : null;

    final aiButton = SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary800,
          backgroundColor: AppColors.primary25,
          side: const BorderSide(color: AppColors.primary200),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.buttonRadius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        onPressed: _saving ? null : _openAiChatbot,
        icon: const Icon(
          Icons.auto_awesome_rounded,
          size: 18,
          color: AppColors.primary700,
        ),
        label: Text(
          'Hỏi AI',
          style: designText(
            15,
            weight: FontWeight.w600,
            color: AppColors.primary800,
          ),
        ),
      ),
    );

    final saveButton = canSave
        ? SizedBox(
            height: 48,
            child: savedName != null
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.grey900,
                      backgroundColor: AppColors.grey25,
                      side: const BorderSide(color: AppColors.grey200),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _openSaveDeckDialog(active),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: AppColors.primary700,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            savedName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              14,
                              weight: FontWeight.w600,
                              color: AppColors.grey900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.grey0,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _openSaveDeckDialog(active),
                    child: Text(
                      _saving ? 'Đang lưu…' : 'Lưu từ',
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: AppColors.grey0,
                      ),
                    ),
                  ),
          )
        : null;

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackVertically =
              canSave && canAskAi && constraints.maxWidth < 290;
          if (stackVertically) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                saveButton!,
                const SizedBox(height: 10),
                aiButton,
              ],
            );
          }
          if (canSave && canAskAi) {
            return Row(
              children: [
                Expanded(child: aiButton),
                const SizedBox(width: 10),
                Expanded(child: saveButton!),
              ],
            );
          }
          return saveButton ?? aiButton;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    final filtered = _filteredEntries;
    final active = _activeEntry;
    final remainingCount = filtered.length > 1 ? filtered.length - 1 : 0;

    return LookupScope.disabled(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.grey0,
            borderRadius: AppRadius.bottomSheetRadius,
          ),
          child: SafeArea(
            top: false,
            child: Listener(
              onPointerDown: (_) => widget.onInteraction?.call(),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            widget.word,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(22, color: AppColors.grey900),
                          ),
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            tooltip: 'Nghe phát âm',
                            onPressed: _isSpeakingAudio
                                ? null
                                : _playPronunciation,
                            icon: Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: AppColors.primary25,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isSpeakingAudio
                                    ? Icons.volume_up_rounded
                                    : Icons.volume_up_outlined,
                                size: 20,
                                color: AppColors.primary700,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            tooltip: 'Đóng tra từ',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.grey700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _buildMetaLine(),
                    _buildPosSwitcher(),
                    const SizedBox(height: 14),
                    if (active != null) ...[
                      Text(
                        active.meaning,
                        style: designHeading(20, color: AppColors.grey900),
                      ),
                      if (active.example.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: AppColors.grey25,
                            borderRadius: AppRadius.cardSm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                active.example,
                                style: designText(
                                  14,
                                  weight: FontWeight.w500,
                                  color: AppColors.grey800,
                                  height: 1.4,
                                ),
                              ),
                              if (active.translation.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  active.translation,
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
                      ],
                      if (remainingCount > 0) ...[
                        const SizedBox(height: 6),
                        AnimatedSize(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: _meaningsExpanded
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 6),
                                    for (var i = 0; i < filtered.length; i++)
                                      if (i !=
                                          _selectedMeaningIndex.clamp(
                                            0,
                                            filtered.length - 1,
                                          ))
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: InkWell(
                                            borderRadius: AppRadius.cardSm,
                                            onTap: () => setState(
                                              () => _selectedMeaningIndex = i,
                                            ),
                                            child: Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: const BoxDecoration(
                                                color: AppColors.grey25,
                                                borderRadius: AppRadius.cardSm,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    filtered[i].meaning,
                                                    style: designText(
                                                      14,
                                                      weight: FontWeight.w600,
                                                      color: AppColors.grey900,
                                                    ),
                                                  ),
                                                  if (filtered[i]
                                                      .example
                                                      .isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      filtered[i].example,
                                                      style: designText(
                                                        13,
                                                        color:
                                                            AppColors.grey600,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              foregroundColor: AppColors.primary700,
                            ),
                            onPressed: () => setState(
                              () => _meaningsExpanded = !_meaningsExpanded,
                            ),
                            child: Text(
                              _meaningsExpanded
                                  ? 'Thu gọn'
                                  : 'Xem thêm $remainingCount nghĩa khác',
                            ),
                          ),
                        ),
                      ],
                      if (_isWiktionary) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Wiktionary · CC BY-SA 4.0',
                          style: designText(11, color: AppColors.grey600),
                        ),
                      ],
                    ] else if (_lookingUp) ...[
                      if (widget.word.trim().contains(' ')) ...[
                        Text(
                          'Đang dịch và giải nghĩa…',
                          style: designText(13, color: AppColors.grey600),
                        ),
                        const SizedBox(height: 8),
                      ],
                      const LinearProgressIndicator(
                        color: AppColors.primary500,
                        backgroundColor: AppColors.primary50,
                        semanticsLabel: 'Đang tra từ',
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Chưa tra được nghĩa từ điển.',
                              style: designText(14, color: AppColors.grey700),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _lookup,
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ],
                    if (_saveError case final String error) ...[
                      const SizedBox(height: 8),
                      Text(
                        error,
                        style: designText(13, color: AppColors.error200),
                      ),
                    ],
                    _buildActions(active),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SaveDeckPopupTile extends StatelessWidget {
  const _SaveDeckPopupTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.highlighted,
    required this.saved,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool highlighted;
  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? AppColors.primary25 : AppColors.grey25,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        borderRadius: AppRadius.cardSm,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardSm,
            border: Border.all(
              color: highlighted ? AppColors.primary200 : AppColors.grey100,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: highlighted ? AppColors.primary100 : AppColors.grey0,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  saved ? Icons.check_rounded : icon,
                  size: 18,
                  color: highlighted || saved
                      ? AppColors.primary700
                      : AppColors.grey700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        14,
                        weight: FontWeight.w600,
                        color: AppColors.grey900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        12,
                        color: saved ? AppColors.primary700 : AppColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                saved
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: saved ? AppColors.primary600 : AppColors.grey500,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingWordEntry {
  const _ReadingWordEntry({
    required this.english,
    required this.meaning,
    required this.sourceLabel,
    this.phonetic = '',
    this.partOfSpeech = '',
    this.example = '',
    this.translation = '',
  });

  final String english, meaning, sourceLabel;
  final String phonetic, partOfSpeech, example, translation;
  String get key => readingWordSaveKey(english, meaning);

  Json toJson() => {
    'english': english,
    'meaning': meaning,
    if (phonetic.isNotEmpty) 'phonetic': phonetic,
    if (partOfSpeech.isNotEmpty) 'partOfSpeech': partOfSpeech,
    if (example.isNotEmpty) 'example': example,
    if (translation.isNotEmpty) 'translation': translation,
  };
}
