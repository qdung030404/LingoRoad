part of 'reading_word_lookup_sheet.dart';

extension _ReadingWordLookupActions on _ReadingWordLookupSheetState {
  Future<void> _loadSaved(VocabularyController vocabulary) async {
    try {
      final result = await vocabulary.readingWords(source: widget.source);
      if (!mounted || !vocabulary.active) return;
      final deckName = _text((result['deck'] as Map?)?['name']);
      final resolvedName = deckName.isEmpty ? _defaultDeckName : deckName;
      final scopeKey = 'source:${widget.source}';
      _setState(() {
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

    _setState(() => _lookingUp = true);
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
        'curated' => AppLocalizations.current.tr('learning.lookup.srcCurated'),
        'wiktionary' => 'Wiktionary · CC BY-SA 4.0',
        'offline' => AppLocalizations.current.tr('learning.lookup.srcOffline'),
        'ai' => AppLocalizations.current.tr('learning.lookup.srcAi'),
        _ => AppLocalizations.current.tr('learning.lookup.srcDefault'),
      };

      for (final item in (lookup['meanings'] as List? ?? []).whereType<Map>()) {
        final meaning = _text(item['definition']);
        if (meaning.isEmpty) continue;
        final pos = _text(item['pos']);
        final normalizedPos = pos.isEmpty
            ? AppLocalizations.current.tr('learning.lookup.defaultPos')
            : pos;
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

    _setState(() {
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
    _setState(() => _isSpeakingAudio = true);
    try {
      final spoken = await _tts.speak(targetText);
      if (!spoken && mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(VocabularyTtsHelper.unavailableMessage),
            ),
          );
      }
    } finally {
      if (mounted) {
        _setState(() => _isSpeakingAudio = false);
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

    _setState(() {
      _selectedDeckId = deckId;
      _selectedDeckCustomName = deckId == null ? null : deckLabel;
      _saveError = null;
    });

    if (_savedDeckByScopeAndKey.containsKey(compositeKey)) {
      return;
    }

    _setState(() => _saving = true);
    try {
      final result = deckId != null
          ? await vocabulary.saveLookupWordToDeck(deckId, entry.toJson())
          : await vocabulary.saveReadingWord(
              entry.toJson(),
              source: widget.source,
            );
      if (!vocabulary.active) {
        throw ApiFailure(
          AppLocalizations.current.tr('learning.lookup.sessionChanged'),
        );
      }
      final deckName = _text((result['deck'] as Map?)?['name']);
      final resolvedName = deckName.isNotEmpty ? deckName : deckLabel;
      if (mounted) {
        _setState(() {
          _savedDeckByScopeAndKey[compositeKey] = resolvedName;
        });
      }
    } catch (error) {
      if (mounted) {
        _setState(() => _saveError = vocabulary.message(error));
      }
    } finally {
      if (mounted) _setState(() => _saving = false);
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
        surfaceTintColor: AppColors.transparent,
        insetPadding: AppSpacing.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgRadius,
        ),
        child: Padding(
          padding: AppSpacing.fromLTRB(20, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: AppSpacing.top4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dialogContext.tr(
                              'learning.lookup.saveToDeckTitle',
                            ),
                            style: designHeading(18, color: AppColors.grey900),
                          ),
                          AppSpacing.gapH2,
                          Text(
                            dialogContext.tr(
                              'learning.lookup.chooseDeckSubtitle',
                              args: {'word': widget.word},
                            ),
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
                      tooltip: dialogContext.tr(
                        'learning.lookup.closeDeckPickerTooltip',
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.grey700,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH14,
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
                            ? dialogContext.tr('learning.lookup.savedInThisDeck')
                            : dialogContext.tr(
                                'learning.lookup.defaultByLesson',
                              ),
                        icon: Icons.auto_stories_outlined,
                        highlighted: true,
                        saved: defaultSaved,
                        onTap: () => Navigator.of(
                          dialogContext,
                        ).pop(_defaultDeckChoice),
                      ),
                      if (personalDecks.isNotEmpty) ...[
                        AppSpacing.gapH12,
                        Padding(
                          padding: AppSpacing.only(left: 4, bottom: 6),
                          child: Text(
                            dialogContext.tr('learning.lookup.yourDecks'),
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
                                ? dialogContext.tr(
                                    'learning.lookup.savedInThisDeck',
                                  )
                                : dialogContext.tr(
                                    'learning.lookup.wordsCount',
                                    args: {'count': deck.totalWords},
                                  ),
                            icon: Icons.folder_outlined,
                            highlighted: false,
                            saved: _savedDeckByScopeAndKey.containsKey(
                              '${deck.id}::${entry.key}',
                            ),
                            onTap: () =>
                                Navigator.of(dialogContext).pop(deck.id),
                          ),
                          AppSpacing.gapH8,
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

}
