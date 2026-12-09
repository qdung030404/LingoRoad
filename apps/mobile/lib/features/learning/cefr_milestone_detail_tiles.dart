part of 'cefr_milestone_detail_page.dart';

extension _CefrMilestoneDetailTiles on _CefrMilestoneDetailPageState {
  List<(String, String, String, bool)> _sampleItems(_MilestoneFilter skill) {
    final String lvl = widget.milestoneCefr;
    return switch (skill) {
      _MilestoneFilter.grammar => <(String, String, String, bool)>[
        (
          'g1',
          AppLocalizations.current.tr('learning.cefr.sampleGrammar1', args: <String, Object?>{'level': lvl}),
          'Grammar Focus $lvl',
          lvl == 'A1',
        ),
        (
          'g2',
          AppLocalizations.current.tr('learning.cefr.sampleGrammar2', args: <String, Object?>{'level': lvl}),
          'Sentence Patterns $lvl',
          false,
        ),
      ],
      _MilestoneFilter.vocabulary => <(String, String, String, bool)>[
        (
          'v1',
          AppLocalizations.current.tr('learning.cefr.sampleVocab1', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.wordCount', args: <String, Object?>{'count': 20}),
          lvl == 'A1',
        ),
        (
          'v2',
          AppLocalizations.current.tr('learning.cefr.sampleVocab2', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.wordCount', args: <String, Object?>{'count': 16}),
          false,
        ),
      ],
      _MilestoneFilter.listening => <(String, String, String, bool)>[
        (
          'l1',
          AppLocalizations.current.tr('learning.cefr.sampleListening1', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.sampleListeningSub', args: <String, Object?>{'minutes': 8}),
          false,
        ),
      ],
      _MilestoneFilter.speaking => <(String, String, String, bool)>[
        (
          's1',
          AppLocalizations.current.tr('learning.cefr.sampleSpeaking1', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.speakingSubTopic'),
          false,
        ),
        (
          's2',
          AppLocalizations.current.tr('learning.cefr.sampleSpeaking2', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.speakingSubReadAloud'),
          false,
        ),
      ],
      _MilestoneFilter.reading => <(String, String, String, bool)>[
        (
          'r1',
          AppLocalizations.current.tr('learning.cefr.sampleReading1', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.sampleReadingSub', args: <String, Object?>{'minutes': 9}),
          lvl == 'A1',
        ),
      ],
      _MilestoneFilter.writing => <(String, String, String, bool)>[
        (
          'w1',
          AppLocalizations.current.tr('learning.cefr.sampleWriting1', args: <String, Object?>{'level': lvl}),
          AppLocalizations.current.tr('learning.cefr.sampleWritingSub', args: <String, Object?>{'min': 80, 'max': 120}),
          false,
        ),
      ],
    };
  }

  List<Widget> _sampleTiles(BuildContext context, _MilestoneFilter skill) {
    final _SkillVisual visual = _skillVisuals[skill]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final (String code, String title, String sub, bool done)
          in _sampleItems(skill))
        _MilestoneItemTile(
          tileKey: Key('milestoneSample_$code'),
          visual: visual,
          title: title,
          subtitle: sub,
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : (done
                    ? _StatusPillSpec(
                        context.tr('learning.cefr.statusDone'),
                        _MilestoneStatusTone.positive,
                      )
                    : _StatusPillSpec(
                        context.tr('learning.cefr.statusReady'),
                        _MilestoneStatusTone.neutral,
                      )),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _showSheetMessage(
                  context.tr(
                    'learning.cefr.sampleMessage',
                    args: <String, Object?>{'level': widget.milestoneCefr},
                  ),
                ),
        ),
    ];
  }

  List<Widget> _buildGrammarTiles(
    BuildContext context,
    List<GrammarTreeNode> topics,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.grammar);
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.grammar]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final GrammarTreeNode t in topics)
        _MilestoneItemTile(
          tileKey: Key('milestoneGrammar_${t.code}'),
          visual: visual,
          title: t.titleVi,
          subtitle: t.titleEn.trim().isNotEmpty
              ? t.titleEn.trim()
              : context.tr(
                  'learning.cefr.grammarLevelPrefix',
                  args: <String, Object?>{'level': t.cefrLevel},
                ),
          status: milestoneLocked
              ? _lockedMilestonePill
              : _grammarStatus(t.learnerStatus),
          locked: milestoneLocked || t.learnerStatus == 'LOCKED',
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openGrammarTopic(t),
        ),
    ];
  }

  List<Widget> _buildVocabularyTiles(
    BuildContext context,
    List<LearningLesson> lessons,
    List<Map<String, dynamic>> topics,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.vocabulary);
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.vocabulary]!;
    final VocabularyController? vc = widget.vocabularyController;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final LearningLesson l in lessons)
        _MilestoneItemTile(
          tileKey: Key('milestoneLesson_${l.id}'),
          visual: visual,
          title: l.title,
          subtitle: l.minutes > 0
              ? context.tr(
                  'learning.cefr.vocabMinutes',
                  args: <String, Object?>{'minutes': l.minutes},
                )
              : (l.description.trim().isNotEmpty
                    ? l.description.trim()
                    : context.tr('learning.cefr.vocabLessonFallback')),
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : _lessonStatus(l.state),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openObjectiveLesson(l),
        ),
      for (final Map<String, dynamic> topic in topics)
        Builder(
          builder: (_) {
            final String id = topic['id']?.toString() ?? '';
            final String slug = topic['slug']?.toString() ?? '';
            final String titleVi = topic['titleVi']?.toString().trim() ?? '';
            final String titleEn = topic['titleEn']?.toString().trim() ?? '';
            final int totalWords =
                (topic['totalWords'] as num?)?.toInt() ??
                int.tryParse(topic['totalWords']?.toString() ?? '') ??
                0;
            final bool saved = vc != null && vc.getClonedDeckId(id) != null;
            return _MilestoneItemTile(
              tileKey: Key(
                'milestoneVocabTopic_${slug.isNotEmpty ? slug : id}',
              ),
              visual: visual,
              title: titleVi.isNotEmpty
                  ? titleVi
                  : (titleEn.isNotEmpty
                        ? titleEn
                        : context.tr('learning.cefr.vocabTopicFallback')),
              subtitle: totalWords > 0
                  ? context.tr(
                      'learning.cefr.wordCount',
                      args: <String, Object?>{'count': totalWords},
                    )
                  : (titleEn.isNotEmpty
                        ? titleEn
                        : context.tr('learning.cefr.vocabTopicFallback')),
              locked: milestoneLocked,
              status: milestoneLocked
                  ? _lockedMilestonePill
                  : (saved
                        ? _StatusPillSpec(
                            context.tr('learning.cefr.statusSaved'),
                            _MilestoneStatusTone.positive,
                          )
                        : _StatusPillSpec(
                            context.tr('learning.cefr.statusReady'),
                            _MilestoneStatusTone.neutral,
                          )),
              onTap: milestoneLocked
                  ? _showLockedMilestoneMessage
                  : () => _openCuratedTopic(topic),
            );
          },
        ),
    ];
  }

  List<Widget> _buildObjectiveLessonTiles(
    BuildContext context,
    List<LearningLesson> lessons,
    _MilestoneFilter skill,
    String skillPrefix,
  ) {
    if (_isSample) return _sampleTiles(context, skill);
    final _SkillVisual visual = _skillVisuals[skill]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final LearningLesson l in lessons)
        _MilestoneItemTile(
          tileKey: Key('milestoneLesson_${l.id}'),
          visual: visual,
          title: l.title,
          subtitle: l.minutes > 0
              ? context.tr(
                  'learning.cefr.skillMinutes',
                  args: <String, Object?>{
                    'skill': skillPrefix,
                    'minutes': l.minutes,
                  },
                )
              : (l.description.trim().isNotEmpty
                    ? l.description.trim()
                    : skillPrefix),
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : _lessonStatus(l.state),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openObjectiveLesson(l),
        ),
    ];
  }

  List<Widget> _buildSpeakingTiles(
    BuildContext context,
    List<_SpeakingMilestoneItem> speakingItems,
    List<LearningLesson> fallbackLessons,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.speaking);
    if (widget.speakingController == null) {
      return _buildObjectiveLessonTiles(
        context,
        fallbackLessons,
        _MilestoneFilter.speaking,
        context.tr('learning.cefr.skillSpeak'),
      );
    }
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.speaking]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final _SpeakingMilestoneItem item in speakingItems)
        _MilestoneItemTile(
          tileKey: Key(
            'milestoneSpeaking_${item.code.isNotEmpty ? item.code : item.id}',
          ),
          visual: visual,
          title: item.title,
          subtitle: item.subtitle,
          locked: milestoneLocked,
          status: milestoneLocked
              ? _lockedMilestonePill
              : (_isSpeakingPracticed(item)
                    ? _StatusPillSpec(
                        context.tr('learning.cefr.statusPracticed'),
                        _MilestoneStatusTone.positive,
                      )
                    : _StatusPillSpec(
                        context.tr('learning.cefr.statusReady'),
                        _MilestoneStatusTone.neutral,
                      )),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _openSpeakingItem(item),
        ),
    ];
  }

  List<Widget> _buildWritingTiles(
    BuildContext context,
    List<WritingPracticeItem> writingItems,
    List<LearningLesson> fallbackLessons,
  ) {
    if (_isSample) return _sampleTiles(context, _MilestoneFilter.writing);
    final bool useFallbackLessons =
        widget.writingService == null && fallbackLessons.isNotEmpty;
    if (useFallbackLessons) {
      return _buildObjectiveLessonTiles(
        context,
        fallbackLessons,
        _MilestoneFilter.writing,
        context.tr('learning.cefr.skillWrite'),
      );
    }
    final _SkillVisual visual = _skillVisuals[_MilestoneFilter.writing]!;
    final bool milestoneLocked = widget.isMilestoneLocked;
    return <Widget>[
      for (final WritingPracticeItem item in writingItems)
        Builder(
          builder: (_) {
            final int globalIdx = _allWritingItems.indexWhere(
              (WritingPracticeItem e) => e.id == item.id,
            );
            return _MilestoneItemTile(
              tileKey: Key('milestoneWriting_${item.id}'),
              visual: visual,
              title: item.displayTitle,
              subtitle: context.tr(
                'learning.cefr.writingWordRange',
                args: <String, Object?>{
                  'pill': item.taskPillLabel,
                  'min': item.minWords,
                  'max': item.maxWords,
                },
              ),
              locked: milestoneLocked,
              status: milestoneLocked
                  ? _lockedMilestonePill
                  : _writingItemStatus(item, globalIdx),
              onTap: milestoneLocked
                  ? _showLockedMilestoneMessage
                  : () => _openWritingItem(item, globalIdx, writingItems),
            );
          },
        ),
    ];
  }


  Widget _buildBody(
    BuildContext context, {
    required String headerSubtitle,
    required GrammarController? gc,
    required LearningController? lc,
    required List<Widget> grammarTiles,
    required List<Widget> vocabularyTiles,
    required List<Widget> listeningTiles,
    required List<Widget> speakingTiles,
    required List<Widget> readingTiles,
    required List<Widget> writingTiles,
    required bool waitingGrammar,
    required bool waitingLearning,
    required bool waitingVocab,
    required bool isInitialLoading,
    required int completedCoreCount,
    required int totalCoreCount,
  }) {
    final int grammarCount = grammarTiles.length;
    final int vocabularyCount = vocabularyTiles.length;
    final int listeningCount = listeningTiles.length;
    final int speakingCount = speakingTiles.length;
    final int readingCount = readingTiles.length;
    final int writingCount = writingTiles.length;

    final double hPad = MediaQuery.sizeOf(context).width < 360 ? 12.0 : 16.0;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final bool showLevelUpBanner =
        !_isSample &&
        widget.onOpenLevelUp != null &&
        widget.milestoneCefr == (widget.placementCefr ?? widget.milestoneCefr) &&
        widget.milestoneCefr != 'C2';
    final List<(_MilestoneFilter, Key, String)> tabs =
        <(_MilestoneFilter, Key, String)>[
          (
            _MilestoneFilter.grammar,
            const Key('milestoneFilterGrammar'),
            context.tr(
              'learning.cefr.filterGrammar',
              args: <String, Object?>{'count': grammarCount},
            ),
          ),
          (
            _MilestoneFilter.vocabulary,
            const Key('milestoneFilterVocabulary'),
            context.tr(
              'learning.cefr.filterVocabulary',
              args: <String, Object?>{'count': vocabularyCount},
            ),
          ),
          (
            _MilestoneFilter.listening,
            const Key('milestoneFilterListening'),
            context.tr(
              'learning.cefr.filterListening',
              args: <String, Object?>{'count': listeningCount},
            ),
          ),
          (
            _MilestoneFilter.speaking,
            const Key('milestoneFilterSpeaking'),
            context.tr(
              'learning.cefr.filterSpeaking',
              args: <String, Object?>{'count': speakingCount},
            ),
          ),
          (
            _MilestoneFilter.reading,
            const Key('milestoneFilterReading'),
            context.tr(
              'learning.cefr.filterReading',
              args: <String, Object?>{'count': readingCount},
            ),
          ),
          (
            _MilestoneFilter.writing,
            const Key('milestoneFilterWriting'),
            context.tr(
              'learning.cefr.filterWriting',
              args: <String, Object?>{'count': writingCount},
            ),
          ),
        ];

    final List<_SkillSectionData> sections = <_SkillSectionData>[
      _SkillSectionData(
        filter: _MilestoneFilter.grammar,
        title: context.tr('learning.cefr.skillGrammar'),
        emptyMessage: context.tr(
          'learning.cefr.emptyGrammar',
          args: <String, Object?>{'level': widget.milestoneCefr},
        ),
        tiles: grammarTiles,
        loading: waitingGrammar,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.vocabulary,
        title: context.tr('learning.cefr.skillVocabulary'),
        emptyMessage: context.tr(
          'learning.cefr.emptyVocabulary',
          args: <String, Object?>{'level': widget.milestoneCefr},
        ),
        tiles: vocabularyTiles,
        loading: waitingVocab,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.listening,
        title: context.tr('learning.cefr.skillListen'),
        emptyMessage: context.tr(
          'learning.cefr.emptyListening',
          args: <String, Object?>{'level': widget.milestoneCefr},
        ),
        tiles: listeningTiles,
        loading: waitingLearning,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.speaking,
        title: context.tr('learning.cefr.skillSpeak'),
        emptyMessage: context.tr(
          'learning.cefr.emptySpeaking',
          args: <String, Object?>{'level': widget.milestoneCefr},
        ),
        tiles: speakingTiles,
        loading: _speakingLoading,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.reading,
        title: context.tr('learning.cefr.skillRead'),
        emptyMessage: context.tr(
          'learning.cefr.emptyReading',
          args: <String, Object?>{'level': widget.milestoneCefr},
        ),
        tiles: readingTiles,
        loading: waitingLearning,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.writing,
        title: context.tr('learning.cefr.skillWrite'),
        emptyMessage: context.tr(
          'learning.cefr.emptyWriting',
          args: <String, Object?>{'level': widget.milestoneCefr},
        ),
        tiles: writingTiles,
        loading: _writingLoading,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          decoration: const BoxDecoration(
            color: AppColors.grey0,
            border: Border(bottom: AppBorders.subtleSide),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppSpacing.gapH10,
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.slate170,
                    borderRadius: AppRadius.pill,
                  ),
                ),
              ),
              AppSpacing.gapH10,
              Padding(
                padding: AppSpacing.symmetric(horizontal: hPad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: AppRadius.smRadius,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.flag_rounded,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    AppSpacing.gapW10,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  context.tr(
                                    'learning.cefr.milestoneLabel',
                                    args: <String, Object?>{
                                      'level': widget.milestoneCefr,
                                    },
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.heading2.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.grey900,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              AppSpacing.gapW8,
                              _CefrMilestoneBadge(level: _normalizedCefr),
                            ],
                          ),
                          AppSpacing.gapH3,
                          Text(
                            headerSubtitle,
                            key: const Key('milestoneScopeSubtitle'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 12,
                              color: AppColors.grey800,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapW10,
                    Semantics(
                      button: true,
                      label: context.tr('learning.cefr.closeLabel'),
                      child: Material(
                        color: AppColors.grey50,
                        borderRadius: AppRadius.cardSm,
                        child: InkWell(
                          key: const Key('milestoneSheetClose'),
                          borderRadius: AppRadius.cardSm,
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: AppColors.grey900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapH12,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: AppSpacing.fromLTRB(hPad, 0, hPad, 12),
                child: Row(
                  children: <Widget>[
                    for (final (
                          int idx,
                          (_MilestoneFilter f, Key k, String label),
                        )
                        in tabs.indexed) ...<Widget>[
                      if (idx > 0) AppSpacing.gapW8,
                      KeyedSubtree(
                        key: _chipKeys[f],
                        child: _FilterChipButton(
                          key: k,
                          label: label,
                          selected: _filter == f,
                          onTap: () => _selectFilter(f),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.isMilestoneLocked)
          Padding(
            padding: AppSpacing.fromLTRB(hPad, 10, hPad, 0),
            child: Container(
              key: const Key('milestoneLockedBanner'),
              width: double.infinity,
              padding: AppSpacing.tilePadding,
              decoration: BoxDecoration(
                color: AppColors.grey50,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.outline,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: AppSpacing.top1,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: AppColors.grey800,
                    ),
                  ),
                  AppSpacing.gapW8,
                  Expanded(
                    child: Text(
                      context.tr(
                        'learning.cefr.lockedBanner',
                        args: <String, Object?>{
                          'level': _normalizedCefr,
                          'req': (widget.unlockRequirementCefr ?? '')
                                  .trim()
                                  .isNotEmpty
                              ? widget.unlockRequirementCefr!.trim()
                              : context.tr('learning.cefr.currentMilestone'),
                        },
                      ),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.grey800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (showLevelUpBanner && !widget.isMilestoneLocked)
          Padding(
            padding: AppSpacing.fromLTRB(hPad, 12, hPad, 0),
            child: LevelUpMilestoneBanner(
              milestoneCefr: widget.milestoneCefr,
              completedCount: completedCoreCount,
              totalCount: totalCoreCount,
              overview: widget.levelUpOverview,
              onOpenHub: widget.onOpenLevelUp!,
            ),
          ),
        if (gc?.error != null)
          Padding(
            padding: AppSpacing.fromLTRB(hPad, 10, hPad, 0),
            child: LearningError(
              gc!.error!,
              retry: () => gc.load(force: true),
            ),
          ),
        if (lc?.catalogueError != null)
          Padding(
            padding: AppSpacing.fromLTRB(hPad, 10, hPad, 0),
            child: LearningError(lc!.catalogueError!, retry: lc.loadCatalogue),
          ),
        Expanded(
          child: NotificationListener<ScrollStartNotification>(
            onNotification: (ScrollStartNotification notification) {
              if (notification.dragDetails != null) {
                _programmaticTargetPage = null;
              }
              return false;
            },
            child: PageView(
              key: const Key('milestoneSkillPager'),
              controller: _pageController,
              onPageChanged: _onPageChanged,
              children: <Widget>[
                for (final _SkillSectionData section in sections)
                  isInitialLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary700,
                          ),
                        )
                      : _buildSingleSkillPage(
                          hPad: hPad,
                          bottomPadding: 24 + bottomInset,
                          section: section,
                        ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSingleSkillPage({
    required double hPad,
    required double bottomPadding,
    required _SkillSectionData section,
  }) {
    if (section.loading && section.tiles.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary700),
      );
    }
    if (section.tiles.isEmpty) {
      return ListView(
        key: PageStorageKey<String>('milestone-page-${section.filter.name}'),
        padding: AppSpacing.fromLTRB(hPad, 14, hPad, bottomPadding),
        children: <Widget>[
          _EmptySkillCard(
            visual: _skillVisuals[section.filter]!,
            message: section.emptyMessage,
          ),
        ],
      );
    }
    return ListView.separated(
      key: PageStorageKey<String>('milestone-page-${section.filter.name}'),
      padding: AppSpacing.fromLTRB(hPad, 14, hPad, bottomPadding),
      itemCount: section.tiles.length,
      separatorBuilder: (_, _) => AppSpacing.gapH10,
      itemBuilder: (_, int index) {
        final Widget tile = section.tiles[index];
        if (index >= 8) return tile;
        return ProgressStaggerEntrance(
          index: index,
          duration: const Duration(milliseconds: 240),
          slideDy: 0.04,
          child: tile,
        );
      },
    );
  }
}
