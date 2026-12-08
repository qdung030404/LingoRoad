part of 'cefr_milestone_detail_page.dart';

extension _CefrMilestoneDetailTiles on _CefrMilestoneDetailPageState {
  List<(String, String, String, bool)> _sampleItems(_MilestoneFilter skill) {
    final String lvl = widget.milestoneCefr;
    return switch (skill) {
      _MilestoneFilter.grammar => <(String, String, String, bool)>[
        ('g1', 'Cấu trúc trọng tâm $lvl · Phần 1', 'Grammar Focus $lvl', lvl == 'A1'),
        ('g2', 'Cấu trúc trọng tâm $lvl · Phần 2', 'Sentence Patterns $lvl', false),
      ],
      _MilestoneFilter.vocabulary => <(String, String, String, bool)>[
        ('v1', 'Từ vựng cốt lõi $lvl', '20 từ vựng', lvl == 'A1'),
        ('v2', 'Cụm từ giao tiếp $lvl', '16 từ vựng', false),
      ],
      _MilestoneFilter.listening => <(String, String, String, bool)>[
        ('l1', 'Nghe hiểu ngữ cảnh $lvl', 'Nghe · 8 phút', false),
      ],
      _MilestoneFilter.speaking => <(String, String, String, bool)>[
        ('s1', 'Hội thoại chủ đề $lvl', 'Hội thoại AI', false),
        ('s2', 'Luyện phát âm câu mẫu $lvl', 'Luyện phát âm', false),
      ],
      _MilestoneFilter.reading => <(String, String, String, bool)>[
        ('r1', 'Đọc hiểu đoạn văn $lvl', 'Đọc · 9 phút', lvl == 'A1'),
      ],
      _MilestoneFilter.writing => <(String, String, String, bool)>[
        ('w1', 'Bài viết thực hành $lvl', 'Email · 80–120 từ', false),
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
                    ? const _StatusPillSpec(
                        'Đã xong',
                        _MilestoneStatusTone.positive,
                      )
                    : const _StatusPillSpec(
                        'Sẵn sàng',
                        _MilestoneStatusTone.neutral,
                      )),
          onTap: milestoneLocked
              ? _showLockedMilestoneMessage
              : () => _showSheetMessage(
                  'Nội dung minh họa cho mốc ${widget.milestoneCefr}.',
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
              : 'Ngữ pháp · ${t.cefrLevel}',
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
              ? 'Từ vựng · ${l.minutes} phút'
              : (l.description.trim().isNotEmpty
                    ? l.description.trim()
                    : 'Bài từ vựng'),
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
                  : (titleEn.isNotEmpty ? titleEn : 'Chủ đề từ vựng'),
              subtitle: totalWords > 0
                  ? '$totalWords từ vựng'
                  : (titleEn.isNotEmpty ? titleEn : 'Chủ đề từ vựng'),
              locked: milestoneLocked,
              status: milestoneLocked
                  ? _lockedMilestonePill
                  : (saved
                        ? const _StatusPillSpec(
                            'Đã lưu',
                            _MilestoneStatusTone.positive,
                          )
                        : const _StatusPillSpec(
                            'Sẵn sàng',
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
              ? '$skillPrefix · ${l.minutes} phút'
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
        'Nói',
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
                    ? const _StatusPillSpec(
                        'Đã luyện',
                        _MilestoneStatusTone.positive,
                      )
                    : const _StatusPillSpec(
                        'Sẵn sàng',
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
        'Viết',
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
              subtitle:
                  '${item.taskPillLabel} · ${item.minWords}–${item.maxWords} từ',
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
            'Ngữ pháp ($grammarCount)',
          ),
          (
            _MilestoneFilter.vocabulary,
            const Key('milestoneFilterVocabulary'),
            'Từ vựng ($vocabularyCount)',
          ),
          (
            _MilestoneFilter.listening,
            const Key('milestoneFilterListening'),
            'Nghe ($listeningCount)',
          ),
          (
            _MilestoneFilter.speaking,
            const Key('milestoneFilterSpeaking'),
            'Nói ($speakingCount)',
          ),
          (
            _MilestoneFilter.reading,
            const Key('milestoneFilterReading'),
            'Đọc ($readingCount)',
          ),
          (
            _MilestoneFilter.writing,
            const Key('milestoneFilterWriting'),
            'Viết ($writingCount)',
          ),
        ];

    final List<_SkillSectionData> sections = <_SkillSectionData>[
      _SkillSectionData(
        filter: _MilestoneFilter.grammar,
        title: 'Ngữ pháp',
        emptyMessage:
            'Chưa có chủ điểm ngữ pháp ở mốc ${widget.milestoneCefr}.',
        tiles: grammarTiles,
        loading: waitingGrammar,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.vocabulary,
        title: 'Từ vựng',
        emptyMessage: 'Chưa có chủ đề từ vựng ở mốc ${widget.milestoneCefr}.',
        tiles: vocabularyTiles,
        loading: waitingVocab,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.listening,
        title: 'Nghe',
        emptyMessage: 'Chưa có bài nghe ở mốc ${widget.milestoneCefr}.',
        tiles: listeningTiles,
        loading: waitingLearning,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.speaking,
        title: 'Nói',
        emptyMessage: 'Chưa có bài nói ở mốc ${widget.milestoneCefr}.',
        tiles: speakingTiles,
        loading: _speakingLoading,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.reading,
        title: 'Đọc',
        emptyMessage: 'Chưa có bài đọc ở mốc ${widget.milestoneCefr}.',
        tiles: readingTiles,
        loading: waitingLearning,
      ),
      _SkillSectionData(
        filter: _MilestoneFilter.writing,
        title: 'Viết',
        emptyMessage: 'Chưa có bài viết ở mốc ${widget.milestoneCefr}.',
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
            border: Border(bottom: BorderSide(color: AppColors.grey100)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD6DF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.flag_rounded,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  'Mốc ${widget.milestoneCefr}',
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
                              const SizedBox(width: 8),
                              _CefrMilestoneBadge(level: _normalizedCefr),
                            ],
                          ),
                          const SizedBox(height: 3),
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
                    const SizedBox(width: 10),
                    Semantics(
                      button: true,
                      label: 'Đóng chi tiết mốc',
                      child: Material(
                        color: AppColors.grey50,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          key: const Key('milestoneSheetClose'),
                          borderRadius: BorderRadius.circular(12),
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
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 12),
                child: Row(
                  children: <Widget>[
                    for (final (
                          int idx,
                          (_MilestoneFilter f, Key k, String label),
                        )
                        in tabs.indexed) ...<Widget>[
                      if (idx > 0) const SizedBox(width: 8),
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
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
            child: Container(
              key: const Key('milestoneLockedBanner'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.grey50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: AppColors.grey800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mốc $_normalizedCefr đang khóa · Hoàn thành mốc ${(widget.unlockRequirementCefr ?? '').trim().isNotEmpty ? widget.unlockRequirementCefr!.trim() : 'hiện tại'} trước để mở khóa làm bài.',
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
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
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
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
            child: LearningError(
              gc!.error!,
              retry: () => gc.load(force: true),
            ),
          ),
        if (lc?.catalogueError != null)
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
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
        padding: EdgeInsets.fromLTRB(hPad, 14, hPad, bottomPadding),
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
      padding: EdgeInsets.fromLTRB(hPad, 14, hPad, bottomPadding),
      itemCount: section.tiles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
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
