part of 'learning_preview.dart';

extension _LearningPreviewBuild on _LearningPreviewState {
  Listenable _tabListenable(int index) => switch (index) {
    0 => Listenable.merge([
      notifications,
      if (widget.account == null) model,
      if (vocabularyController == null) library,
      widget.account,
      learning,
      daily,
      _rememberedWordsCount,
    ]),
    1 => Listenable.merge([
      if (widget.account == null) model,
      widget.account,
      learning,
      showPreviousLevels,
    ]),
    2 => Listenable.merge([
      if (vocabularyController == null) library,
    ]),
    3 => Listenable.merge([
      if (widget.account == null) model,
      learning,
    ]),
    _ => Listenable.merge([
      if (widget.account == null) model,
      widget.account,
      learning,
      daily,
      _rememberedWordsCount,
      showPreviousLevels,
    ]),
  };

  Widget _buildPreviewScaffold(BuildContext context) {
    final surface = ValueListenableBuilder<int>(
      valueListenable: selectedTab,
      child: InAppNotificationBannerHost(
        controller: notifications,
        onTapBanner: (banner) =>
            _openNotificationTarget(banner.targetType, banner.targetPayload),
        child: Scaffold(
          backgroundColor: AppColors.grey25,
          body: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  _onPreviewScroll(notification);
                  return false;
                },
                child: PageView.builder(
                  key: const Key('learningPages'),
                  controller: tabs,
                  physics: const ClampingScrollPhysics(),
                  onPageChanged: (index) {
                    final target = _jumpingToTab;
                    if (target != null && index != target) return;
                    selectedTab.value = index;
                    _loadTab(index);
                  },
                  itemCount: 5,
                  itemBuilder: (context, index) => RetainedTab(
                    key: ValueKey(index),
                    child: AnimatedBuilder(
                      animation: _tabListenable(index),
                      builder: (context, _) => tabContent(index),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: PreviewNavigationBar.bottomInsetOf(context),
                child: ValueListenableBuilder<int>(
                  valueListenable: selectedTab,
                  builder: (context, tab, _) => Container(
                    padding: const EdgeInsets.only(
                      top: 24,
                      bottom: PreviewNavigationBar.bottomPadding,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00FFFFFF), Colors.white],
                        stops: [0, .48],
                      ),
                    ),
                    child: PreviewNavigationBar(
                      selectedIndex: tab,
                      onSelected: switchTab,
                    ),
                  ),
                ),
              ),
              if (aiTutor != null)
                AnimatedBuilder(
                  animation: Listenable.merge([
                    aiTutor!,
                    _isTutorScrollDimmed,
                  ]),
                  builder: (context, _) => AiTutorFloatingBubble(
                    controller: aiTutor!,
                    isScrolling: _isTutorScrollDimmed.value,
                    onTap: _openAiTutorSheet,
                    onHideWithFeedback: _hideAiTutorBubbleWithSnackBar,
                  ),
                ),
            ],
          ),
        ),
      ),
      builder: (context, tab, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (tab == 0 || tab == 4
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: AppColors.grey25,
                  systemNavigationBarIconBrightness: Brightness.dark,
                ),
        child: child!,
      ),
    );
    return LookupScope.fromData(
      data: _previewLookupScopeData(),
      child: widget.account == null ? PreviewSurface(child: surface) : surface,
    );
  }

  Widget tabContent(int page) {
    final accountName =
        ((widget.account?.user?['name'] ??
                widget.account?.cachedAccount?['name'])
            as String?) ??
        'Anna';
    final accountAvatarUrl =
        (widget.account?.user?['avatarUrl'] ??
                widget.account?.cachedAccount?['avatarUrl'])
            as String?;
    if (page == 0) {
      return RepaintBoundary(
        child: HomeDashboard(
          model: model,
          library: library,
          onProfile: openProfile,
          displayName: accountName,
          avatarUrl: accountAvatarUrl,
          level: widget.account == null ? 'A1' : widget.account!.placementCefr,
          learning: learning,
          vocabularyWordsCount: _rememberedWordsCount.value,
          vocabularySection: vocabularyController == null
              ? null
              : VocabularyHomeSection(
                  controller: vocabularyController!,
                  onWords: () => switchTab(2),
                  onDeck: openWordDeck,
                  onReview: () => switchTab(2),
                ),
          onLesson: () {
            final lesson = learning?.continueLesson;
            if (learning != null) {
              if (lesson != null) {
                if (lesson.kind == 'GRAMMAR' &&
                    lesson.state != 'COMPLETED' &&
                    learning!.grammar != null) {
                  openUncompletedGrammarCard(
                    context,
                    learning!,
                    lessonId: lesson.id,
                    lessonCode: lesson.code,
                    grammarTopicCode: lesson.grammarTopicCode,
                    title: lesson.title,
                  );
                } else {
                  openLearningLesson(context, learning!, lessonId: lesson.id);
                }
              } else {
                switchTab(1);
              }
            } else {
              previewPush(context, VocabularyLessonPage(model: model));
            }
          },
          onGrammar: () =>
              previewPush(context, GrammarLessonPage(model: model)),
          onWords: () => switchTab(2),
          onReview: openReview,
          onNotifications: openNotifications,
          unreadNotificationCount: notifications.unreadCount,
          onDeck: openWordDeck,
          onOpenSpeakingTopic: (topicId) async {
            if (speaking != null && topicId.isNotEmpty) {
              await openSpeakingTopicFromPlan(
                context,
                controller: speaking!,
                topicId: topicId,
                practicePage: () => SpeakingPreviewPage(
                  model: model,
                  speaking: speaking,
                ),
              );
              if (mounted && (learning?.active ?? false)) {
                await learning!.refresh();
              }
            } else {
              _updateState(() => skill = PracticeSkill.speaking);
              switchTab(3);
            }
          },
          onOpenWritingItem: (itemId) async {
            if (itemId.isNotEmpty) {
              final opened = await previewPush<bool>(
                context,
                _DeferredWritingTaskPage(
                  model: model,
                  itemId: itemId,
                  evaluationService: writing,
                  cachedItems: _cachedWritingItems,
                  onItemsLoaded: (items) => _cachedWritingItems = items,
                ),
              );
              if (opened == false && mounted) {
                _updateState(() => skill = PracticeSkill.writing);
                switchTab(3);
                return;
              }
              if (mounted && (learning?.active ?? false)) {
                await learning!.refresh();
              }
              return;
            }
            _updateState(() => skill = PracticeSkill.writing);
            switchTab(3);
          },
        ),
      );
    }
    if (page == 2) {
      return RepaintBoundary(
        child: vocabularyController != null
            ? VocabularyWordsTab(controller: vocabularyController!)
            : MyWordsTab(library: library, onNavigate: returnToTab),
      );
    }
    if (page == 4) {
      return RepaintBoundary(
        child: ProgressDashboard(
          model: model,
          displayName: accountName,
          avatarUrl: accountAvatarUrl,
          level: widget.account == null ? 'A1' : widget.account!.placementCefr,
          learning: learning,
          daily: daily,
          vocabularyController: vocabularyController,
          grammarController: grammarController,
          showPreviousLevels: showPreviousLevels.value,
          onTogglePreviousLevels: () =>
              showPreviousLevels.value = !showPreviousLevels.value,
          onProfile: openProfile,
          onLevelTap: widget.account != null
              ? openProfile
              : () => previewMessage(
                  context,
                  'A1 là mức minh họa của bản xem trước.',
                ),
          onOpenDailyPlan: learning != null && daily != null
              ? () => previewPush(context, DailyPlanPage(learning: learning!))
              : null,
          onOpenHistory: learning != null
              ? () => previewPush(context, LearningHistoryPage(controller: learning!))
              : null,
          onOpenWeeklyPlan: () => previewPush(context, WeeklyPlanPage(model: model)),
        ),
      );
    }
    final oldPage = page > 2 ? page - 1 : page;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                ['Hello, Anna!', 'Học', 'Luyện tập', 'Tiến độ'][oldPage],
                style: designHeading(36, height: 1),
              ),
            ),
            PreviewLevelBadge(
              label: widget.account == null
                  ? 'A1'
                  : widget.account!.placementCefr ?? '—',
              onTap: () => previewMessage(
                context,
                widget.account == null
                    ? 'A1 là mức minh họa của bản xem trước.'
                    : 'Mức tạm tính từ bài kiểm tra Đọc/Nghe; chưa đánh giá Nói/Viết.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (restoreError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(restoreError!),
          ),
      ],
    );
    return RepaintBoundary(
      child: FigmaPage(
        titleStyle: designHeading(18),
        child: CustomScrollView(
          key: PageStorageKey('preview-content-$oldPage'),
          primary: false,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(child: header),
                  if (oldPage == 1) ...roadSlivers(),
                  if (oldPage == 2) ...practiceSlivers(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> roadSlivers() => [
    SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(bottom: learning == null ? 24 : 16),
        child: learningSegments(['Ngữ pháp', 'Từ vựng'], vocabulary ? 1 : 0, (
          i,
        ) {
          final bool next = i == 1;
          if (next != vocabulary) _updateState(() => vocabulary = next);
        }),
      ),
    ),
    _LearningRoadTransition(
      vocabulary: vocabulary,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      buildSection: _roadContents,
    ),
  ];

  Widget _roadContents(bool showVocabulary) {
    if (learning != null) {
      if (showVocabulary) {
        return SliverToBoxAdapter(
          child: CuratedTopicsCatalogue(
            controller: vocabularyController,
            onOpenDeck: openWordDeck,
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
        controller: learning!,
        kinds: [kind],
        asSliver: asSliver,
        onOpenHistory: () => previewPush<void>(
          context,
          LearningHistoryPage(controller: learning!, kind: kind),
        ),
      );

  List<Widget> practiceSlivers() {
    final headerControl = SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          learningSegments(
            PracticeSkill.values.map((s) => s.label).toList(),
            skill.index,
            (i) => _updateState(() => skill = PracticeSkill.values[i]),
            icons: [
              'imgVuesaxLinearHeadphone',
              'imgVuesaxLinearBook',
              'imgVuesaxOutlineNoteText',
              'imgVuesaxLinearMicrophone2',
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
    if (speaking == null && skill == PracticeSkill.speaking) {
      final sampleWidgets = buildSamplePracticeSections(
        context: context,
        skill: skill,
        model: model,
      );
      return [
        headerControl,
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.onSignIn != null)
                TextButton(
                  key: const Key('speakingSignIn'),
                  onPressed: widget.onSignIn,
                  child: const Text('Đăng nhập để chấm giọng thật'),
                ),
              ...sampleWidgets,
            ],
          ),
        ),
      ];
    }
    if (speaking != null && skill == PracticeSkill.speaking) {
      return [
        headerControl,
        SliverToBoxAdapter(
          child: SpeakingTopicCatalogue(
            controller: speaking!,
            practicePage: () =>
                SpeakingPreviewPage(model: model, speaking: speaking),
          ),
        ),
      ];
    }
    if (learning != null &&
        (skill == PracticeSkill.reading || skill == PracticeSkill.listening)) {
      return [
        headerControl,
        practiceCatalogue(
          skill == PracticeSkill.reading ? 'READING' : 'LISTENING',
          asSliver: true,
        ),
      ];
    }
    if (skill == PracticeSkill.writing) {
      return [
        headerControl,
        SliverToBoxAdapter(
          child: WritingPracticeSection(
            model: model,
            evaluationService: writing,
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
      SliverList.builder(
        itemCount: sampleWidgets.length,
        itemBuilder: (context, index) => sampleWidgets[index],
      ),
    ];
  }
}

class _LearningRoadTransition extends StatefulWidget {
  const _LearningRoadTransition({
    required this.vocabulary,
    required this.reduceMotion,
    required this.buildSection,
  });

  final bool vocabulary;
  final bool reduceMotion;
  final Widget Function(bool vocabulary) buildSection;

  @override
  State<_LearningRoadTransition> createState() =>
      _LearningRoadTransitionState();
}

class _LearningRoadTransitionState extends State<_LearningRoadTransition>
    with SingleTickerProviderStateMixin<_LearningRoadTransition> {
  late bool _showVocabulary = widget.vocabulary;
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 170),
    reverseDuration: const Duration(milliseconds: 90),
    value: 1,
  )..addStatusListener(_onFadeStatus);
  late final Animation<double> _opacity = _fade.drive(
    CurveTween(curve: Curves.easeInOutCubic),
  );

  @override
  void didUpdateWidget(covariant _LearningRoadTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _showVocabulary = widget.vocabulary;
      _fade.value = 1;
    } else if (widget.vocabulary != oldWidget.vocabulary) {
      if (_showVocabulary == widget.vocabulary) {
        _fade.forward();
      } else {
        _fade.reverse();
      }
    }
  }

  void _onFadeStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      setState(() => _showVocabulary = widget.vocabulary);
      _fade.forward();
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(
      opacity: _opacity,
      sliver: SliverIgnorePointer(
        ignoring: _showVocabulary != widget.vocabulary,
        sliver: KeyedSubtree(
          key: ValueKey<bool>(_showVocabulary),
          child: widget.buildSection(_showVocabulary),
        ),
      ),
    );
  }
}

class _DeferredWritingTaskPage extends StatefulWidget {
  const _DeferredWritingTaskPage({
    required this.model,
    required this.itemId,
    required this.evaluationService,
    required this.cachedItems,
    required this.onItemsLoaded,
  });

  final PreviewModel model;
  final String itemId;
  final WritingEvaluationService? evaluationService;
  final List<WritingPracticeItem>? cachedItems;
  final ValueChanged<List<WritingPracticeItem>> onItemsLoaded;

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

  Future<void> _resolve() async {
    List<WritingPracticeItem> items =
        widget.cachedItems ?? WritingPracticeItem.defaultItems;
    final restoreFuture = widget.model.ensureRestored().catchError((Object _) {});
    if (widget.cachedItems == null) {
      try {
        final fetched = await (widget.evaluationService ??
                WritingEvaluationService())
            .fetchWritingItems();
        if (fetched.isNotEmpty) {
          items = fetched;
          widget.onItemsLoaded(fetched);
        }
      } catch (_) {}
    }
    await restoreFuture;
    if (!mounted) return;
    final index = items.indexWhere((e) => e.id == widget.itemId);
    final matched = index >= 0 ? items[index] : items.firstOrNull;
    if (matched == null) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _matched = matched;
      _matchedIndex = index >= 0 ? index : 0;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _matched == null) {
      return FigmaPage(
        titleStyle: designHeading(18),
        title: 'Luyện Viết',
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
