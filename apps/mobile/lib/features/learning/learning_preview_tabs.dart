part of 'learning_preview.dart';

extension _LearningPreviewTabs on _LearningPreviewState {
  void _applyRoadIndex(int i) {
    final bool next = i == 1;
    if (next != vocabulary) {
      if (selectedTab.value == 1) LearningCue.select.play();
      _updateState(() => vocabulary = next);
    }
  }

  void _applyPracticeIndex(int i) {
    if (i != skill.index) {
      if (selectedTab.value == 3) LearningCue.select.play();
      _updateState(() {
        skill = PracticeSkill.values[i];
        _preferredPracticeLevel = null;
      });
    }
  }

  void _syncSubTabOnIncomingSwipe(ScrollNotification n) {
    if (n is! ScrollUpdateNotification ||
        n.depth != 0 ||
        n.dragDetails == null) {
      return;
    }
    final ScrollMetrics m = n.metrics;
    if (m is! PageMetrics || m.axis != Axis.horizontal) return;
    final double? page = m.page;
    if (page == null) return;
    final int from = selectedTab.value;
    if (from == 4 && page > 3 && page < 4) {
      _applyPracticeIndex(PracticeSkill.speaking.index);
    } else if (from == 2 && page > 2 && page < 3) {
      _applyPracticeIndex(PracticeSkill.listening.index);
    } else if (from == 0 && page > 0 && page < 1) {
      _applyRoadIndex(0);
    } else if (from == 2 && page > 1 && page < 2) {
      _applyRoadIndex(1);
    }
  }

  List<Widget> roadSlivers() => [
    SliverToBoxAdapter(
      child: Padding(
        padding: AppSpacing.only(bottom: learning == null ? 20 : 16),
        child: BotanicalPillSegments(
          labels: [
            context.tr('learning.preview.roadGrammarSegment'),
            context.tr('learning.preview.roadVocabSegment'),
          ],
          selected: vocabulary ? 1 : 0,
          swipeController: roadSwipe,
          onChange: (i) {
            if (roadSwipe.isAttached) {
              roadSwipe.animateTo(i);
            } else {
              _applyRoadIndex(i);
            }
          },
        ),
      ),
    ),
    SubTabSliverShift(
      controller: roadSwipe,
      sliver: KeyedSubtree(
        key: ValueKey<bool>(vocabulary),
        child: _roadContents(vocabulary),
      ),
    ),
  ];

  Widget _roadContents(bool showVocabulary) {
    if (learning != null) {
      if (showVocabulary) {
        return SliverToBoxAdapter(
          child: CuratedTopicsCatalogue(
            controller: vocabularyController,
            onOpenDeck: openWordDeck,
            externalSearchOpen: vocabularyController != null
                ? _vocabSearchOpen
                : null,
          ),
        );
      }
      if (grammarController case final controller?) {
        return GrammarRoadSection(
          grammarController: controller,
          learningController: learning,
          placementCefr: widget.account?.placementCefr,
          showPreviousLevels: showPreviousLevels.value,
          onTogglePreviousLevels: () =>
              showPreviousLevels.value = !showPreviousLevels.value,
          asSliver: true,
          externalSearchOpen: _grammarSearchOpen,
        );
      }
      return LearningCatalogue(
        controller: learning!,
        kinds: const ['GRAMMAR'],
        asSliver: true,
      );
    }
    final sampleWidgets = buildSampleRoadSections(
      context: context,
      vocabulary: showVocabulary,
      model: model,
      vocabularyController: vocabularyController,
      onOpenDeck: openWordDeck,
    );
    return SliverList.builder(
      itemCount: sampleWidgets.length,
      itemBuilder: (context, index) => sampleWidgets[index],
    );
  }

  Widget practiceCatalogue(String kind, {bool asSliver = false}) =>
      LearningCatalogue(
        key: ValueKey('practice-catalogue-$kind'),
        controller: learning!,
        kinds: [kind],
        preferredLevel: _preferredPracticeLevel,
        preferredLevelEpoch: _preferredPracticeLevelEpoch,
        asSliver: asSliver,
      );

  List<Widget> practiceSlivers() {
    final headerControl = SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BotanicalPillSegments(
            labels: PracticeSkill.values.map((s) => s.label).toList(),
            selected: skill.index,
            swipeController: practiceSwipe,
            onChange: (i) {
              if (practiceSwipe.isAttached) {
                practiceSwipe.animateTo(i);
              } else {
                _applyPracticeIndex(i);
              }
            },
          ),
          AppSpacing.gapH16,
        ],
      ),
    );
    Widget wrapBody(Widget sliver) => SubTabSliverShift(
      controller: practiceSwipe,
      sliver: KeyedSubtree(key: ValueKey<PracticeSkill>(skill), child: sliver),
    );
    if (speaking == null && skill == PracticeSkill.speaking) {
      final sampleWidgets = buildSamplePracticeSections(
        context: context,
        skill: skill,
        model: model,
      );
      return [
        headerControl,
        wrapBody(
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onSignIn != null)
                  TextButton(
                    key: const Key('speakingSignIn'),
                    onPressed: widget.onSignIn,
                    child: Text(
                      context.tr('learning.preview.signInToScoreSpeaking'),
                    ),
                  ),
                ...sampleWidgets,
              ],
            ),
          ),
        ),
      ];
    }
    if (speaking != null && skill == PracticeSkill.speaking) {
      return [
        headerControl,
        wrapBody(
          SliverToBoxAdapter(
            child: SpeakingTopicCatalogue(
              controller: speaking!,
              practicePage: () =>
                  SpeakingPreviewPage(model: model, speaking: speaking),
            ),
          ),
        ),
      ];
    }
    if (learning != null &&
        (skill == PracticeSkill.reading || skill == PracticeSkill.listening)) {
      return [
        headerControl,
        wrapBody(
          practiceCatalogue(
            skill == PracticeSkill.reading ? 'READING' : 'LISTENING',
            asSliver: true,
          ),
        ),
      ];
    }
    if (skill == PracticeSkill.writing) {
      return [
        headerControl,
        wrapBody(
          WritingPracticeSection(
            key: const ValueKey('practice-catalogue-WRITING'),
            model: model,
            evaluationService: writing,
            cachedItems: _cachedWritingItems,
            onItemsLoaded: (items) => _cachedWritingItems = items,
            asSliver: true,
            showInlineHistory: false,
            externalHistoryTrigger: _writingHistoryTrigger,
          ),
        ),
      ];
    }
    final sampleWidgets = buildSamplePracticeSections(
      context: context,
      skill: skill,
      model: model,
    );
    return [
      headerControl,
      wrapBody(
        SliverList.builder(
          itemCount: sampleWidgets.length,
          itemBuilder: (context, index) => sampleWidgets[index],
        ),
      ),
    ];
  }
}

class _DeferredWritingTaskPage extends StatefulWidget {
  const _DeferredWritingTaskPage({
    required this.model,
    required this.itemId,
    required this.evaluationService,
    required this.cachedItems,
    required this.onItemsLoaded,
    this.fallbackExternalId,
    this.fallbackTitle,
    this.fallbackCefr,
  });

  final PreviewModel model;
  final String itemId;
  final WritingEvaluationService? evaluationService;
  final List<WritingPracticeItem>? cachedItems;
  final ValueChanged<List<WritingPracticeItem>> onItemsLoaded;
  final String? fallbackExternalId;
  final String? fallbackTitle;
  final String? fallbackCefr;

  @override
  State<_DeferredWritingTaskPage> createState() =>
      _DeferredWritingTaskPageState();
}

class _DeferredWritingTaskPageState extends State<_DeferredWritingTaskPage> {
  WritingPracticeItem? _matched;
  int _matchedIndex = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  List<WritingPracticeItem> _mergeWithDefaults(
    List<WritingPracticeItem> remoteItems,
  ) {
    final merged = <WritingPracticeItem>[...remoteItems];
    final seenIds = <String>{
      for (final item in remoteItems) ...[
        item.id.trim().toLowerCase(),
        if (item.externalId != null && item.externalId!.trim().isNotEmpty)
          item.externalId!.trim().toLowerCase(),
      ],
    };
    for (final fallback in WritingPracticeItem.defaultItems) {
      final idKey = fallback.id.trim().toLowerCase();
      final extKey = fallback.externalId?.trim().toLowerCase() ?? '';
      if (!seenIds.contains(idKey) &&
          (extKey.isEmpty || !seenIds.contains(extKey))) {
        merged.add(fallback);
      }
    }
    return merged;
  }

  WritingPracticeItem? _findMatch(List<WritingPracticeItem> candidates) =>
      WritingPracticeItem.resolveMatchingItem(
        itemId: widget.itemId,
        externalId: widget.fallbackExternalId,
        rawTitleOrPrompt: widget.fallbackTitle,
        cefrLevel: widget.fallbackCefr,
        candidates: candidates,
      );

  Future<void> _resolve() async {
    List<WritingPracticeItem> remoteItems =
        widget.cachedItems ?? const <WritingPracticeItem>[];
    final restoreFuture = widget.model.ensureRestored().catchError(
      (Object _) {},
    );
    var fetchedRemote = false;
    if (widget.cachedItems == null && widget.evaluationService != null) {
      fetchedRemote = true;
      try {
        final fetched = await widget.evaluationService!.fetchWritingItems();
        if (fetched.isNotEmpty) {
          remoteItems = fetched;
          widget.onItemsLoaded(fetched);
        }
      } catch (_) {}
    }
    await restoreFuture;
    if (!mounted) return;

    List<WritingPracticeItem> merged = _mergeWithDefaults(remoteItems);
    WritingPracticeItem? matched = _findMatch(merged);

    // If cached items didn't contain a newly-added server prompt, refresh once.
    if (matched == null && !fetchedRemote && widget.evaluationService != null) {
      try {
        final fetched = await widget.evaluationService!.fetchWritingItems();
        if (fetched.isNotEmpty) {
          remoteItems = fetched;
          widget.onItemsLoaded(fetched);
          merged = _mergeWithDefaults(remoteItems);
          matched = _findMatch(merged);
        }
      } catch (_) {}
      if (!mounted) return;
    }

    if (matched == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop(false);
        }
      });
      return;
    }
    final WritingPracticeItem resolved = matched;
    final index = merged.indexWhere(
      (e) => identical(e, resolved) || e.id == resolved.id,
    );
    setState(() {
      _matched = resolved;
      _matchedIndex = index >= 0 ? index : 0;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _matched == null) {
      return FigmaPage(
        titleStyle: designHeading(18),
        title: context.tr('learning.preview.writingTitle'),
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.primary500),
        ),
      );
    }
    return WritingTaskPage(
      model: widget.model,
      item: _matched!,
      itemIndex: _matchedIndex,
      evaluationService: widget.evaluationService,
    );
  }
}
