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
import '../ai_tutor/ai_tutor_controller.dart';
import '../ai_tutor/ai_tutor_models.dart';
import '../ai_tutor/ai_tutor_sheet.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../vocabulary/vocabulary_controller.dart';
import '../vocabulary/vocabulary_models.dart';
import '../vocabulary/vocabulary_tts_helper.dart';

part 'reading_word_lookup_actions.dart';
part 'reading_word_lookup_views.dart';

const _defaultDeckChoice = '__default__';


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
        backgroundColor: AppColors.transparent,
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
        ? AppLocalizations.current.tr(
            'learning.lookup.aiPromptWithSentence',
            args: {'word': trimmedWord},
          )
        : AppLocalizations.current.tr(
            'learning.lookup.aiPromptWithoutSentence',
            args: {'word': trimmedWord},
          );
    final display = trimmedSentence.isNotEmpty
        ? AppLocalizations.current.tr(
            'learning.lookup.aiDisplayWithSentence',
            args: {'word': trimmedWord},
          )
        : AppLocalizations.current.tr(
            'learning.lookup.aiDisplayWithoutSentence',
            args: {'word': trimmedWord},
          );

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
        sourceLabel: AppLocalizations.current.tr('learning.lookup.srcAiMeaning'),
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
                    throw ApiFailure(
                      AppLocalizations.current.tr(
                        'learning.lookup.sessionChanged',
                      ),
                    );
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
                    throw ApiFailure(
                      AppLocalizations.current.tr(
                        'learning.lookup.sessionChanged',
                      ),
                    );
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
  void _setState(VoidCallback fn) => setState(fn);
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
        .where(
          (e) =>
              (e.partOfSpeech.isEmpty
                  ? AppLocalizations.current.tr('learning.lookup.defaultPos')
                  : e.partOfSpeech) ==
              pos,
        )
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
          sourceLabel: AppLocalizations.current.tr(
            'learning.lookup.srcInLesson',
          ),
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


  @override
  void dispose() {
    _tts.dispose();
    super.dispose();
  }

  ({Color bg, Color text}) _posStyle(String pos, bool selected) {
    final lower = pos.trim().toLowerCase();
    if (lower.contains('danh') || lower == 'noun' || lower == 'n') {
      return (
        bg: selected ? AppColors.blue175 : AppColors.blue50,
        text: AppColors.blue900,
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
        bg: selected ? AppColors.amber70 : AppColors.amber20,
        text: AppColors.amber950,
      );
    }
    if (lower.contains('trạng') || lower.contains('adv')) {
      return (
        bg: selected ? AppColors.violet100 : AppColors.violet50,
        text: AppColors.violet900,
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
                padding: AppSpacing.fromLTRB(20, 10, 20, 20 + bottomInset),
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
                    AppSpacing.gapH12,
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
                        AppSpacing.gapW4,
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            tooltip: context.tr(
                              'learning.lookup.listenPronunciation',
                            ),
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
                            tooltip: context.tr('learning.lookup.closeLookup'),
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
                    AppSpacing.gapH14,
                    if (active != null) ...[
                      Text(
                        active.meaning,
                        style: designHeading(20, color: AppColors.grey900),
                      ),
                      if (active.example.isNotEmpty) ...[
                        AppSpacing.gapH12,
                        Container(
                          padding: AppSpacing.all12,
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
                                AppSpacing.gapH4,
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
                        AppSpacing.gapH6,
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
                                    AppSpacing.gapH6,
                                    for (var i = 0; i < filtered.length; i++)
                                      if (i !=
                                          _selectedMeaningIndex.clamp(
                                            0,
                                            filtered.length - 1,
                                          ))
                                        Padding(
                                          padding: AppSpacing.bottom8,
                                          child: InkWell(
                                            borderRadius: AppRadius.cardSm,
                                            onTap: () => setState(
                                              () => _selectedMeaningIndex = i,
                                            ),
                                            child: Container(
                                              padding: AppSpacing.all10,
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
                                                    AppSpacing.gapH2,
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
                              padding: AppSpacing.symmetric(horizontal: 4),
                              foregroundColor: AppColors.primary700,
                            ),
                            onPressed: () => setState(
                              () => _meaningsExpanded = !_meaningsExpanded,
                            ),
                            child: Text(
                              _meaningsExpanded
                                  ? context.tr('learning.lookup.collapse')
                                  : context.tr(
                                      'learning.lookup.showMoreMeanings',
                                      args: {'count': remainingCount},
                                    ),
                            ),
                          ),
                        ),
                      ],
                      if (_isWiktionary) ...[
                        AppSpacing.gapH4,
                        Text(
                          'Wiktionary · CC BY-SA 4.0',
                          style: designText(11, color: AppColors.grey600),
                        ),
                      ],
                    ] else if (_lookingUp) ...[
                      if (widget.word.trim().contains(' ')) ...[
                        Text(
                          context.tr('learning.lookup.translating'),
                          style: designText(13, color: AppColors.grey600),
                        ),
                        AppSpacing.gapH8,
                      ],
                      LinearProgressIndicator(
                        color: AppColors.primary500,
                        backgroundColor: AppColors.primary50,
                        semanticsLabel: context.tr('learning.lookup.lookingUp'),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.tr('learning.lookup.notFound'),
                              style: designText(14, color: AppColors.grey700),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _lookup,
                            child: Text(context.tr('learning.lookup.retry')),
                          ),
                        ],
                      ),
                    ],
                    if (_saveError case final String error) ...[
                      AppSpacing.gapH8,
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
