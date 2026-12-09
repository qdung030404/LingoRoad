part of 'cefr_milestone_detail_page.dart';

_StatusPillSpec get _lockedMilestonePill => _StatusPillSpec(
    AppLocalizations.current.tr('learning.cefr.statusLocked'),
    _MilestoneStatusTone.muted,
  );

Set<String> _extractPracticedSpeakingIds(
    dynamic historyItems,
    dynamic conversationItems,
  ) {
    final Set<String> ids = <String>{};
    if (historyItems is List) {
      for (final dynamic entry in historyItems) {
        if (entry is! Map) continue;
        final String? status = entry['status']?.toString().toUpperCase();
        if (status != null && status.isNotEmpty && status != 'SUCCEEDED') {
          continue;
        }
        for (final dynamic candidate in <dynamic>[
          entry['promptId'],
          entry['code'],
          if (entry['prompt'] is Map) (entry['prompt'] as Map)['id'],
          if (entry['prompt'] is Map) (entry['prompt'] as Map)['code'],
        ]) {
          final String value = candidate?.toString().trim() ?? '';
          if (value.isNotEmpty) ids.add(value);
        }
      }
    }
    if (conversationItems is List) {
      for (final dynamic entry in conversationItems) {
        if (entry is! Map) continue;
        final String? status = entry['status']?.toString().toUpperCase();
        if (status != null &&
            status.isNotEmpty &&
            status != 'ENDED' &&
            status != 'INTERRUPTED') {
          continue;
        }
        final String topicId = entry['topicId']?.toString().trim() ?? '';
        if (topicId.isNotEmpty) ids.add(topicId);
      }
    }
    return ids;
  }

String _speakingTitle(Json item, String mode) {
    final String title = item['title']?.toString().trim() ?? '';
    final String text = item['text']?.toString().trim() ?? '';
    if (mode == 'READ_ALOUD') {
      if (text.isNotEmpty) return text;
      if (title.isNotEmpty) return title;
      return AppLocalizations.current.tr('learning.cefr.speakingReadAloudFallback');
    }
    if (title.isNotEmpty) return title;
    if (text.isNotEmpty) return text;
    return mode == 'PICTURE_DESCRIPTION'
        ? AppLocalizations.current.tr('learning.cefr.speakingPictureFallback')
        : AppLocalizations.current.tr('learning.cefr.speakingTopicFallback');
  }

String _speakingSubtitle(String mode) => switch (mode) {
    'TOPIC' => AppLocalizations.current.tr('learning.cefr.speakingSubTopic'),
    'PICTURE_DESCRIPTION' =>
      AppLocalizations.current.tr('learning.cefr.speakingSubPicture'),
    'READ_ALOUD' => AppLocalizations.current.tr('learning.cefr.speakingSubReadAloud'),
    _ => AppLocalizations.current.tr('learning.cefr.speakingSubDefault'),
  };


_StatusPillSpec _grammarStatus(String? status) => switch (status) {
    'COMPLETED' => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusDone'),
      _MilestoneStatusTone.positive,
    ),
    'IN_PROGRESS' => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusInProgress'),
      _MilestoneStatusTone.active,
    ),
    'LOCKED' => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusNeedsPrevious'),
      _MilestoneStatusTone.muted,
    ),
    _ => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusReady'),
      _MilestoneStatusTone.neutral,
    ),
  };

_StatusPillSpec _lessonStatus(String state) => switch (state) {
    'COMPLETED' => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusDone'),
      _MilestoneStatusTone.positive,
    ),
    'IN_PROGRESS' => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusInProgress'),
      _MilestoneStatusTone.active,
    ),
    _ => _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusReady'),
      _MilestoneStatusTone.neutral,
    ),
  };


extension _CefrMilestoneDetailData on _CefrMilestoneDetailPageState {
  Future<void> _loadSpeakingCatalogue(SpeakingController sc, int epoch) async {
    _speakingLoading = true;
    if (mounted && epoch == _epoch) _setState(() {});

    Future<Json> safeCall(Future<Json> Function() fn) async {
      try {
        return await fn();
      } catch (_) {
        return const <String, dynamic>{};
      }
    }

    final List<Json> results = await Future.wait<Json>(<Future<Json>>[
      safeCall(sc.repository.conversationTopics),
      safeCall(() => sc.repository.promptsForMode('PICTURE_DESCRIPTION')),
      safeCall(() => sc.repository.promptsForMode('READ_ALOUD')),
      safeCall(sc.repository.history),
      safeCall(sc.repository.conversations),
    ]);

    if (!mounted || epoch != _epoch) return;

    final List<_SpeakingMilestoneItem> merged = <_SpeakingMilestoneItem>[];
    final Set<String> seenKeys = <String>{};

    void collect(dynamic rawItems, String mode) {
      if (rawItems is! List) return;
      for (final dynamic entry in rawItems) {
        if (entry is! Map) continue;
        final Json map = Map<String, dynamic>.from(entry);
        final String id = map['id']?.toString().trim() ?? '';
        final String code = map['code']?.toString().trim() ?? '';
        final String dedupKey = '${mode}_${id.isNotEmpty ? id : code}';
        if (dedupKey == '${mode}_' || seenKeys.contains(dedupKey)) continue;
        seenKeys.add(dedupKey);
        merged.add(
          _SpeakingMilestoneItem(
            id: id,
            code: code,
            mode: mode,
            cefrLevel: _resolveSpeakingCefr(map),
            title: _speakingTitle(map, mode),
            subtitle: _speakingSubtitle(mode),
          ),
        );
      }
    }

    collect(results[0]['items'], 'TOPIC');
    collect(results[1]['items'], 'PICTURE_DESCRIPTION');
    collect(results[2]['items'], 'READ_ALOUD');

    final Set<String> practiced = _extractPracticedSpeakingIds(
      results[3]['items'],
      results[4]['items'],
    );

    _setState(() {
      _speakingItems = merged;
      _practicedSpeakingIds = practiced;
      _speakingLoading = false;
    });
  }

  Future<void> _refreshSpeakingHistory() async {
    final SpeakingController? sc = widget.speakingController;
    if (sc == null || !mounted) return;
    final int epoch = _epoch;

    Future<Json> safeCall(Future<Json> Function() fn) async {
      try {
        return await fn();
      } catch (_) {
        return const <String, dynamic>{};
      }
    }

    final List<Json> results = await Future.wait<Json>(<Future<Json>>[
      safeCall(sc.repository.history),
      safeCall(sc.repository.conversations),
    ]);
    if (!mounted || epoch != _epoch) return;
    final Set<String> next = _extractPracticedSpeakingIds(
      results[0]['items'],
      results[1]['items'],
    );
    final bool changed =
        next.length != _practicedSpeakingIds.length ||
        !next.containsAll(_practicedSpeakingIds);
    _setState(() => _practicedSpeakingIds = next);
    if (changed) {
      widget.dailyController?.invalidateDetails();
      if (widget.dailyController != null) {
        unawaited(
          widget.dailyController!.loadDetails().catchError((Object _) {}),
        );
      }
    }
  }


  Future<void> _loadWritingItems(WritingEvaluationService ws, int epoch) async {
    _writingLoading = true;
    if (mounted && epoch == _epoch) _setState(() {});
    try {
      final List<WritingPracticeItem> fetched = await ws.fetchWritingItems();
      if (!mounted || epoch != _epoch) return;
      _setState(() {
        _allWritingItems = _mergeWithCuratedWritingItems(fetched);
        _writingLoading = false;
      });
    } catch (_) {
      if (!mounted || epoch != _epoch) return;
      _setState(() {
        _allWritingItems = _mergeWithCuratedWritingItems(const []);
        _writingLoading = false;
      });
    }
  }

  List<GrammarTreeNode> _grammarTopics() =>
      widget.grammarController?.topicsForLevel(_normalizedCefr) ??
      const <GrammarTreeNode>[];

  List<LearningLesson> _objectiveLessons(String kind) =>
      (widget.learningController?.lessons ?? const <LearningLesson>[])
          .where(
            (LearningLesson l) =>
                l.kind == kind &&
                (l.cefrLevel?.trim().toUpperCase() ?? '') == _normalizedCefr,
          )
          .toList();

  List<Map<String, dynamic>> _curatedVocabTopics() {
    final VocabularyController? vc = widget.vocabularyController;
    if (vc == null) return const <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> matched = <Map<String, dynamic>>[];
    for (int i = 0; i < vc.curatedTopics.length; i++) {
      final Map<String, dynamic> topic = vc.curatedTopics[i];
      if (_resolveCuratedTopicCefr(topic, i) == _normalizedCefr) {
        matched.add(topic);
      }
    }
    return matched;
  }

  List<_SpeakingMilestoneItem> _speakingItemsForLevel() => _speakingItems
      .where((_SpeakingMilestoneItem item) => item.cefrLevel == _normalizedCefr)
      .toList();

  List<WritingPracticeItem> _writingPracticeItemsForLevel() => _allWritingItems
      .where(
        (WritingPracticeItem item) =>
            item.cefrLevel.trim().toUpperCase() == _normalizedCefr,
      )
      .toList();

  bool _isSpeakingPracticed(_SpeakingMilestoneItem item) =>
      (item.id.isNotEmpty && _practicedSpeakingIds.contains(item.id)) ||
      (item.code.isNotEmpty && _practicedSpeakingIds.contains(item.code));

  _StatusPillSpec _writingItemStatus(
    WritingPracticeItem item,
    int globalIndex,
  ) {
    final PreviewModel? model = widget.model ?? _fallbackModel;
    if (model == null) {
      return _StatusPillSpec(
        AppLocalizations.current.tr('learning.cefr.statusReady'),
        _MilestoneStatusTone.neutral,
      );
    }
    final int? fallbackIdx = globalIndex >= 0 ? globalIndex : null;
    final String? extId = item.externalId?.trim();
    final WritingEvaluationResult? eval =
        model.itemSubmissions[item.id]?.firstOrNull?.evaluation ??
        model.getEvaluation(item.id) ??
        (extId != null && extId.isNotEmpty
            ? (model.itemSubmissions[extId]?.firstOrNull?.evaluation ??
                  model.getEvaluation(extId))
            : null);
    final double score = model.getScore(item.id, fallbackIdx);
    if (eval != null || score > 0) {
      return _StatusPillSpec(
        AppLocalizations.current.tr('learning.cefr.statusGraded'),
        _MilestoneStatusTone.positive,
      );
    }
    final String draft = model.getDraft(item.id, fallbackIdx);
    final String extDraft = (extId != null && extId.isNotEmpty)
        ? model.getDraft(extId)
        : '';
    if (draft.trim().isNotEmpty || extDraft.trim().isNotEmpty) {
      return _StatusPillSpec(
        AppLocalizations.current.tr('learning.cefr.statusWriting'),
        _MilestoneStatusTone.active,
      );
    }
    return _StatusPillSpec(
      AppLocalizations.current.tr('learning.cefr.statusReady'),
      _MilestoneStatusTone.neutral,
    );
  }


  _CompletionSnapshot _captureSnapshot() {
    final List<GrammarTreeNode> topics = _grammarTopics();
    final List<LearningLesson> allObjective = <LearningLesson>[
      ..._objectiveLessons('VOCABULARY'),
      ..._objectiveLessons('LISTENING'),
      ..._objectiveLessons('SPEAKING'),
      ..._objectiveLessons('READING'),
      ..._objectiveLessons('WRITING'),
    ];
    return _CompletionSnapshot(
      grammarStatuses: <String, String?>{
        for (final GrammarTreeNode t in topics) t.code: t.learnerStatus,
      },
      grammarCompleted: widget.grammarController?.completedCountForLevel(
        _normalizedCefr,
      ),
      lessonStates: <String, String>{
        for (final LearningLesson l in allObjective) l.id: l.state,
      },
      summaryCompleted:
          (widget.learningController?.summary['completedLessonCount'] as num?)
              ?.toInt(),
      dailyTotalsCompleted:
          (widget.dailyController?.progress?['totals']?['completedLessonCount']
                  as num?)
              ?.toInt(),
    );
  }

  Future<void> _syncIfCompletionChanged(_CompletionSnapshot before) async {
    if (!mounted) return;
    final LearningController? lc = widget.learningController;
    if (lc != null && !lc.catalogueLoaded && lc.usesHomeApi) {
      await lc.loadCatalogue();
      if (!mounted) return;
    }
    if (!before.hasChangedComparedTo(_captureSnapshot())) return;
    widget.dailyController?.invalidateDetails();
    final List<Future<void>> tasks = <Future<void>>[
      if (widget.dailyController != null) widget.dailyController!.loadDetails(),
      if (lc != null) lc.refresh(),
      if (widget.grammarController != null)
        widget.grammarController!.load(force: true),
    ];
    if (tasks.isNotEmpty) await Future.wait<void>(tasks);
    if (mounted) _setState(() {});
  }

  Future<void> _openGrammarTopic(GrammarTreeNode topic) async {
    final GrammarController? ctrl = widget.grammarController;
    if (ctrl == null) return;
    final _CompletionSnapshot snapshot = _captureSnapshot();
    GrammarTreeNode target = topic;
    if (topic.learnerStatus == 'LOCKED') {
      final List<GrammarTreeNode> prereqs = ctrl.uncompletedPrerequisites(
        topic,
        minimumBlockingCefr: widget.placementCefr,
      );
      if (prereqs.isNotEmpty) {
        final GrammarTreeNode? chosen = await showGrammarLockedDialog(
          context: context,
          prerequisites: prereqs,
        );
        if (!mounted || chosen == null) return;
        target = chosen;
      }
    }
    await previewPush<void>(
      context,
      GrammarTopicDetailPage(
        controller: ctrl,
        topicCode: target.code,
        initialTitleVi: target.titleVi,
        initialCefrLevel: target.cefrLevel,
        learningController: widget.learningController,
        placementCefr: widget.placementCefr,
      ),
    );
    await _syncIfCompletionChanged(snapshot);
  }

  Future<void> _openObjectiveLesson(LearningLesson lesson) async {
    final LearningController? lc = widget.learningController;
    if (lc == null) return;
    final _CompletionSnapshot snapshot = _captureSnapshot();
    await openLearningLesson(context, lc, lessonId: lesson.id);
    await _syncIfCompletionChanged(snapshot);
  }

  Future<void> _openCuratedTopic(Map<String, dynamic> topic) async {
    final VocabularyController? vc = widget.vocabularyController;
    if (vc == null) return;
    final String topicId = topic['id']?.toString() ?? '';
    final bool wasCloned = vc.getClonedDeckId(topicId) != null;
    await previewPush<void>(
      context,
      ScaffoldMessenger(
        child: CuratedTopicDetailPage(
          controller: vc,
          topic: topic,
          onOpenDeck: widget.onOpenVocabularyDeck,
        ),
      ),
    );
    if (!mounted) return;
    final bool isCloned = vc.getClonedDeckId(topicId) != null;
    if (isCloned != wasCloned) {
      widget.dailyController?.invalidateDetails();
    }
    _setState(() {});
  }

  Future<void> _openSpeakingItem(_SpeakingMilestoneItem item) async {
    final SpeakingController? sc = widget.speakingController;
    if (sc == null) return;
    final PreviewModel effectiveModel =
        widget.model ?? (_fallbackModel ??= PreviewModel());
    final Widget Function() practicePage =
        widget.speakingPracticePageBuilder ??
        () => SpeakingPreviewPage(model: effectiveModel, speaking: sc);

    if (item.mode == 'TOPIC' && item.id.isNotEmpty) {
      await openSpeakingTopicFromPlan(
        context,
        controller: sc,
        topicId: item.id,
        practicePage: practicePage,
      );
    } else {
      await previewPush<void>(
        context,
        SpeakingModesPage(
          controller: sc,
          practicePage: practicePage,
          initialMode: item.mode,
        ),
      );
    }
    if (!mounted) return;
    await _refreshSpeakingHistory();
  }

  Future<void> _openWritingItem(
    WritingPracticeItem item,
    int globalIdx,
    List<WritingPracticeItem> levelItems,
  ) async {
    final PreviewModel effectiveModel =
        widget.model ?? (_fallbackModel ??= PreviewModel());
    await effectiveModel.ensureRestored().catchError((Object _) {});
    if (!mounted) return;
    final int beforeSubmissions = effectiveModel
        .getSubmissions(item.id, globalIdx >= 0 ? globalIdx : 0)
        .length;
    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: effectiveModel,
        item: item,
        itemIndex: globalIdx >= 0 ? globalIdx : 0,
        evaluationService: widget.writingService,
        candidateItems: levelItems.isNotEmpty ? levelItems : _allWritingItems,
      ),
    );
    if (!mounted) return;
    final int afterSubmissions = effectiveModel
        .getSubmissions(item.id, globalIdx >= 0 ? globalIdx : 0)
        .length;
    if (afterSubmissions != beforeSubmissions) {
      widget.dailyController?.invalidateDetails();
      if (widget.dailyController != null) {
        unawaited(
          widget.dailyController!.loadDetails().catchError((Object _) {}),
        );
      }
    }
    _setState(() {});
  }

  void _selectFilter(_MilestoneFilter target) {
    if (_filter == target) return;
    final int pageIndex = target.index;
    _setState(() => _filter = target);
    _scrollChipIntoView(target);
    if (!_pageController.hasClients) return;
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      _programmaticTargetPage = null;
      _pageController.jumpToPage(pageIndex);
      return;
    }
    _programmaticTargetPage = pageIndex;
    unawaited(
      _pageController
          .animateToPage(
            pageIndex,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (_programmaticTargetPage == pageIndex) {
              _programmaticTargetPage = null;
            }
          }),
    );
  }

  void _onPageChanged(int index) {
    if (index < 0 || index >= _MilestoneFilter.values.length) return;
    final int? target = _programmaticTargetPage;
    if (target != null && index != target) return;
    if (target == index) _programmaticTargetPage = null;
    final _MilestoneFilter next = _MilestoneFilter.values[index];
    if (next == _filter) return;
    _setState(() => _filter = next);
    _scrollChipIntoView(next);
  }

  void _scrollChipIntoView(_MilestoneFilter filter) {
    final BuildContext? chipContext = _chipKeys[filter]?.currentContext;
    if (chipContext == null || !mounted) return;
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    unawaited(
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        duration: disableAnim
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      ),
    );
  }

}
