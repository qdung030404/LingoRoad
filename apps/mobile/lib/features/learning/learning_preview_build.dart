part of 'learning_preview.dart';

extension _LearningPreviewBuild on _LearningPreviewState {
  Listenable _buildTabListenable(int index) => switch (index) {
    0 => Listenable.merge([
      notifications,
      if (widget.account == null) model,
      if (vocabularyController == null) library,
      widget.account,
      learning,
      daily,
      _rememberedWordsCount,
      _dueWordsCount,
    ]),
    1 => Listenable.merge([
      if (widget.account == null) model,
      widget.account,
      learning,
      showPreviousLevels,
    ]),
    2 => Listenable.merge([if (vocabularyController == null) library]),
    3 => Listenable.merge([if (widget.account == null) model, learning]),
    _ => Listenable.merge([
      _isProgressTabActive,
      widget.account,
      showPreviousLevels,
      levelUpController,
    ]),
  };

  Listenable _tabListenable(int index) => _tabListenables[index.clamp(0, 4)];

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
                  _syncSubTabOnIncomingSwipe(notification);
                  return false;
                },
                child: PageView.builder(
                  key: const Key('learningPages'),
                  controller: tabs,
                  physics: const ClampingScrollPhysics(),
                  onPageChanged: (index) {
                    final target = _jumpingToTab;
                    if (target != null && index != target) return;
                    if (selectedTab.value != index) LearningCue.navigate.play();
                    selectedTab.value = index;
                    _syncProgressTabActive(index);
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
                bottom: 0,
                height: PreviewNavigationBar.feedbackInsetOf(context) + 28,
                child: const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.grey25Alpha00,
                          AppColors.grey25Alpha86,
                          AppColors.grey25,
                        ],
                        stops: [0.0, 0.45, 0.78],
                      ),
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
                  builder: (context, tab, _) => Padding(
                    padding: AppSpacing.only(top: 24, bottom: PreviewNavigationBar.bottomPadding),
                    child: PreviewNavigationBar(
                      selectedIndex: tab,
                      onSelected: switchTab,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      builder: (context, tab, child) => PopScope<void>(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && selectedTab.value != 0) {
            switchTab(0);
          }
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (tab == 0 || tab == 4
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(
                    statusBarColor: AppColors.transparent,
                    systemNavigationBarColor: AppColors.grey25,
                    systemNavigationBarIconBrightness: Brightness.dark,
                  ),
          child: child!,
        ),
      ),
    );
    return AiTutorScreenPolicy(
      visible: true,
      bottomClearance: 96,
      child: LookupScope.fromData(
        data: _previewLookupScopeData(),
        child: widget.account == null ? PreviewSurface(child: surface) : surface,
      ),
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
          onRefresh: _refreshHomeFromGesture,
          displayName: accountName,
          avatarUrl: accountAvatarUrl,
          level: widget.account == null
              ? 'A1'
              : (learning?.currentCefr ?? widget.account!.currentCefr),
          learning: learning,
          activeListenable: _isHomeTabActive,
          levelUpBanner: learning?.levelUpBanner,
          onOpenLevelUp: levelUpController != null ? openLevelUpHub : null,
          vocabularyWordsCount: _rememberedWordsCount.value,
          dueVocabularyWordsCount: _dueWordsCount.value,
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
          onOpenSpeakingTopic: (item) async {
            final topicId = (item['lessonId'] as String? ?? '').trim();
            if (speaking != null && topicId.isNotEmpty) {
              await openSpeakingTopicFromPlan(
                context,
                controller: speaking!,
                topicId: topicId,
                planItem: item,
                practicePage: () =>
                    SpeakingPreviewPage(model: model, speaking: speaking),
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
                previewMessage(context, context.tr('learning.preview.missingWritingSuggestion'));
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
            ? VocabularyWordsTab(
                controller: vocabularyController!,
                offlineDictionary: offlineDictionary,
              )
            : MyWordsTab(library: library, onNavigate: returnToTab),
      );
    }
    if (page == 4) {
      final targetCefr = widget.account?.profile['targetCefr'] as String?;
      return RepaintBoundary(
        child: ProgressDashboard(
          model: model,
          isPageActive: _isProgressTabActive.value,
          displayName: accountName,
          avatarUrl: accountAvatarUrl,
          level: widget.account == null
              ? 'A1'
              : (learning?.currentCefr ?? widget.account!.currentCefr),
          targetCefr: targetCefr,
          learning: learning,
          daily: daily,
          vocabularyController: vocabularyController,
          grammarController: grammarController,
          speakingController: speaking,
          writingService: writing,
          onOpenLevelUp: levelUpController != null ? openLevelUpHub : null,
          levelUpOverview: levelUpController?.overview,
          onSwipeBeyondStart: () {
            _applyPracticeIndex(PracticeSkill.speaking.index);
            switchTab(3);
          },
          showPreviousLevels: showPreviousLevels.value,
          onTogglePreviousLevels: () =>
              showPreviousLevels.value = !showPreviousLevels.value,
          onProfile: openProfile,
          onLevelTap: widget.account != null
              ? openProfile
              : () => previewMessage(
                  context,
                  context.tr('learning.preview.sampleLevelNotice'),
                ),
          onOpenDailyPlan: learning != null && daily != null
              ? () => previewPush(context, DailyPlanPage(learning: learning!))
              : null,
          onContinueToday: () async {
            Future<void> refreshAfter() async {
              if (!mounted) return;
              daily?.invalidateDetails();
              if (daily != null) {
                unawaited(daily!.loadDetails().catchError((Object _) {}));
              }
              if (learning?.active ?? false) {
                await learning!.refresh().catchError((Object _) {});
              }
            }

            if (learning != null) {
              final lesson = learning!.continueLesson;
              if (lesson != null) {
                if (lesson.kind == 'GRAMMAR' &&
                    lesson.state != 'COMPLETED' &&
                    learning!.grammar != null) {
                  await openUncompletedGrammarCard(
                    context,
                    learning!,
                    lessonId: lesson.id,
                    lessonCode: lesson.code,
                    grammarTopicCode: lesson.grammarTopicCode,
                    title: lesson.title,
                  );
                } else {
                  await openLearningLesson(
                    context,
                    learning!,
                    lessonId: lesson.id,
                  );
                }
                await refreshAfter();
                return;
              }
              final planItems = learningItems(daily?.plan?['items']);
              for (final item in planItems) {
                final status = (item['status'] as String?)
                    ?.trim()
                    .toUpperCase();
                final state = (item['state'] as String?)?.trim().toUpperCase();
                if (item['completed'] == true ||
                    status == 'COMPLETED' ||
                    status == 'COMPLETED_TODAY' ||
                    state == 'COMPLETED' ||
                    state == 'COMPLETED_TODAY') {
                  continue;
                }
                final kind = (item['kind'] as String? ?? '')
                    .trim()
                    .toUpperCase();
                final itemId =
                    (item['lessonId'] as String?)?.trim() ??
                    (item['id'] as String?)?.trim() ??
                    '';
                final rawTitle = (item['title'] as String?)?.trim() ?? '';
                if (kind == 'WRITING') {
                  final opened = await previewPush<bool>(
                    context,
                    _DeferredWritingTaskPage(
                      model: model,
                      itemId: itemId,
                      fallbackExternalId: (item['externalId'] as String?)
                          ?.trim(),
                      fallbackTitle: rawTitle,
                      fallbackCefr: (item['cefrLevel'] as String?)?.trim(),
                      evaluationService: writing,
                      cachedItems: _cachedWritingItems,
                      onItemsLoaded: (items) => _cachedWritingItems = items,
                    ),
                  );
                  if (opened == false && mounted) {
                    _updateState(() => skill = PracticeSkill.writing);
                    switchTab(3);
                    previewMessage(context, context.tr('learning.preview.missingWritingSuggestion'));
                    return;
                  }
                  await refreshAfter();
                  return;
                }
                if (kind == 'SPEAKING' &&
                    speaking != null &&
                    itemId.isNotEmpty) {
                  await openSpeakingTopicFromPlan(
                    context,
                    controller: speaking!,
                    topicId: itemId,
                    planItem: item,
                    practicePage: () =>
                        SpeakingPreviewPage(model: model, speaking: speaking),
                  );
                  await refreshAfter();
                  return;
                }
                if (itemId.isNotEmpty &&
                    (kind == 'READING' ||
                        kind == 'LISTENING' ||
                        kind == 'GRAMMAR' ||
                        kind == 'VOCABULARY')) {
                  await openLearningLesson(
                    context,
                    learning!,
                    lessonId: itemId,
                  );
                  await refreshAfter();
                  return;
                }
              }
              if (daily != null) {
                await previewPush(context, DailyPlanPage(learning: learning!));
              } else {
                switchTab(1);
              }
            } else {
              await previewPush(context, VocabularyLessonPage(model: model));
            }
          },
          onContinueMilestone: (cefrLevel, suggested) async {
            final String normalizedCefr = cefrLevel.trim().toUpperCase();
            final String placementCefr = widget.account == null
                ? 'A1'
                : (widget.account!.placementCefr ?? 'A1');

            Future<void> refreshAfter() async {
              if (!mounted) return;
              daily?.invalidateDetails();
              if (daily != null) {
                unawaited(daily!.loadDetails().catchError((Object _) {}));
              }
              if (learning?.active ?? false) {
                await learning!.refresh().catchError((Object _) {});
              }
              if (grammarController != null) {
                unawaited(
                  grammarController!
                      .load(force: true)
                      .catchError((Object _) {}),
                );
              }
            }

            void openMilestone({String? initialSkill, String? initialNotice}) {
              if (!mounted) return;
              final rawMilestones = learningItems(
                daily?.progress?['milestones'],
              );
              String? firstIncompleteCefr;
              final int startRank = GrammarController.cefrRank(placementCefr);
              for (final m in rawMilestones) {
                final lvl = (m['cefrLevel'] as String?)?.trim().toUpperCase();
                if (lvl == null || lvl.isEmpty) continue;
                final r = GrammarController.cefrRank(lvl);
                if (r < startRank) continue;
                final total = (m['totalLessons'] as num?)?.toInt() ?? 0;
                final done = (m['completedLessonCount'] as num?)?.toInt() ?? 0;
                final st = (m['status'] as String?)?.trim().toUpperCase();
                final bool completed =
                    st == 'COMPLETED' || (total > 0 && done >= total);
                if (st == 'IN_PROGRESS' || (total > 0 && !completed)) {
                  firstIncompleteCefr = lvl;
                  break;
                }
              }
              final bool milestoneLocked =
                  firstIncompleteCefr != null &&
                  GrammarController.cefrRank(normalizedCefr) >
                      GrammarController.cefrRank(firstIncompleteCefr);
              if (learning == null) {
                showCefrMilestoneDetailSheet(
                  context: context,
                  milestoneCefr: cefrLevel,
                  initialSkill: initialSkill,
                  initialNotice: initialNotice,
                  isMilestoneLocked: milestoneLocked,
                  unlockRequirementCefr: milestoneLocked
                      ? firstIncompleteCefr
                      : null,
                );
                return;
              }
              showCefrMilestoneDetailSheet(
                context: context,
                milestoneCefr: cefrLevel,
                placementCefr: placementCefr,
                learningController: learning,
                grammarController: grammarController,
                dailyController: daily,
                vocabularyController: vocabularyController,
                speakingController: speaking,
                writingService: writing,
                model: model,
                onOpenVocabularyDeck: openWordDeck,
                speakingPracticePageBuilder: () =>
                    SpeakingPreviewPage(model: model, speaking: speaking),
                initialSkill: initialSkill,
                initialNotice: initialNotice,
                isMilestoneLocked: milestoneLocked,
                unlockRequirementCefr: milestoneLocked
                    ? firstIncompleteCefr
                    : null,
              );
            }

            if (suggested != null) {
              final String skillKey = suggested.skillKey.trim().toUpperCase();
              final String? lessonId = suggested.lessonId?.trim();
              final String? externalId = suggested.externalId?.trim();
              final String? grammarCode = suggested.grammarTopicCode?.trim();

              if (skillKey == 'WRITING') {
                final opened = await previewPush<bool>(
                  context,
                  _DeferredWritingTaskPage(
                    model: model,
                    itemId: (lessonId != null && lessonId.isNotEmpty)
                        ? lessonId
                        : (externalId ?? ''),
                    fallbackExternalId: externalId,
                    fallbackTitle: suggested.title,
                    fallbackCefr: normalizedCefr,
                    evaluationService: writing,
                    cachedItems: _cachedWritingItems,
                    onItemsLoaded: (items) => _cachedWritingItems = items,
                  ),
                );
                if (opened == false && mounted) {
                  openMilestone(
                    initialSkill: 'WRITING',
                    initialNotice: context.tr('learning.preview.missingWritingSuggestion'),
                  );
                  return;
                }
                await refreshAfter();
                return;
              }

              if (skillKey == 'SPEAKING') {
                if (speaking != null &&
                    lessonId != null &&
                    lessonId.isNotEmpty) {
                  await openSpeakingTopicFromPlan(
                    context,
                    controller: speaking!,
                    topicId: lessonId,
                    practicePage: () =>
                        SpeakingPreviewPage(model: model, speaking: speaking),
                  );
                } else {
                  await previewPush<void>(
                    context,
                    SpeakingPreviewPage(model: model, speaking: speaking),
                  );
                }
                await refreshAfter();
                return;
              }

              if (learning != null) {
                if (skillKey == 'GRAMMAR' &&
                    grammarCode != null &&
                    grammarCode.isNotEmpty &&
                    grammarController != null) {
                  if (lessonId != null && lessonId.isNotEmpty) {
                    await openUncompletedGrammarCard(
                      context,
                      learning!,
                      lessonId: lessonId,
                      grammarTopicCode: grammarCode,
                      title: suggested.title,
                    );
                  } else {
                    await previewPush<void>(
                      context,
                      GrammarTopicDetailPage(
                        controller: grammarController!,
                        topicCode: grammarCode,
                        initialTitleVi: suggested.title,
                        initialCefrLevel: suggested.cefrLevel,
                        learningController: learning,
                        placementCefr: widget.account?.placementCefr,
                      ),
                    );
                  }
                  await refreshAfter();
                  return;
                }
                if (lessonId != null &&
                    lessonId.isNotEmpty &&
                    (skillKey == 'READING' ||
                        skillKey == 'LISTENING' ||
                        skillKey == 'GRAMMAR' ||
                        skillKey == 'VOCABULARY')) {
                  await openLearningLesson(
                    context,
                    learning!,
                    lessonId: lessonId,
                  );
                  await refreshAfter();
                  return;
                }
                if (skillKey == 'VOCABULARY') {
                  openReview();
                  return;
                }
              }
            }

            if (learning != null) {
              await Future.wait<void>([
                if (grammarController != null && !grammarController!.loaded)
                  grammarController!.load().catchError((Object _) {}),
                if (!learning!.catalogueLoaded)
                  learning!.loadCatalogue().catchError((Object _) {}),
              ]);
              if (!mounted) return;
              final topics =
                  grammarController?.topicsForLevel(normalizedCefr) ?? const [];
              final nextTopic =
                  topics
                      .where((t) => t.learnerStatus == 'IN_PROGRESS')
                      .firstOrNull ??
                  topics
                      .where((t) => t.learnerStatus == 'AVAILABLE')
                      .firstOrNull;
              if (nextTopic != null && grammarController != null) {
                await previewPush<void>(
                  context,
                  GrammarTopicDetailPage(
                    controller: grammarController!,
                    topicCode: nextTopic.code,
                    initialTitleVi: nextTopic.titleVi.trim().isNotEmpty
                        ? nextTopic.titleVi.trim()
                        : nextTopic.titleEn.trim(),
                    initialCefrLevel: nextTopic.cefrLevel,
                    learningController: learning,
                    placementCefr: widget.account?.placementCefr,
                  ),
                );
                await refreshAfter();
                return;
              }
              final matchingLessons = learning!.lessons.where(
                (l) =>
                    l.cefrLevel?.trim().toUpperCase() == normalizedCefr &&
                    l.state != 'COMPLETED',
              );
              final nextLesson =
                  matchingLessons
                      .where((l) => l.state == 'IN_PROGRESS')
                      .firstOrNull ??
                  matchingLessons.firstOrNull;
              if (nextLesson != null) {
                await openLearningLesson(
                  context,
                  learning!,
                  lessonId: nextLesson.id,
                );
                await refreshAfter();
                return;
              }
            }

            openMilestone(initialSkill: suggested?.skillKey);
          },
          onOpenHistory: learning != null
              ? () => previewPush(
                  context,
                  LearningHistoryPage(
                    controller: learning!,
                    showSkillFilters: true,
                  ),
                )
              : null,
          onOpenFullHistory: learning != null
              ? (activities) => previewPush(
                  context,
                  LearningHistoryPage(
                    controller: learning!,
                    showSkillFilters: true,
                    extraActivities: activities
                        .where(
                          (a) => !const {
                            'READING',
                            'LISTENING',
                            'GRAMMAR',
                          }.contains(a.skillKey.toUpperCase()),
                        )
                        .toList(growable: false),
                  ),
                )
              : null,
          onOpenWeeklyPlan: () =>
              previewPush(context, WeeklyPlanPage(model: model)),
          onReviewVocabulary: openReview,
          onOpenVocabularyDeck: openWordDeck,
          speakingPracticePageBuilder: () =>
              SpeakingPreviewPage(model: model, speaking: speaking),
          onOpenSkillPracticeWithLevel: (skillKey, cefrLevel) {
            final normalizedLevel = cefrLevel?.trim().toUpperCase();
            switch (skillKey.toUpperCase()) {
              case 'VOCABULARY':
                openReview();
              case 'GRAMMAR':
                _updateState(() => vocabulary = false);
                switchTab(1);
              case 'READING':
                _updateState(() {
                  skill = PracticeSkill.reading;
                  _preferredPracticeLevel =
                      (normalizedLevel != null && normalizedLevel.isNotEmpty)
                      ? normalizedLevel
                      : null;
                  _preferredPracticeLevelEpoch++;
                });
                switchTab(3);
              case 'LISTENING':
                _updateState(() {
                  skill = PracticeSkill.listening;
                  _preferredPracticeLevel =
                      (normalizedLevel != null && normalizedLevel.isNotEmpty)
                      ? normalizedLevel
                      : null;
                  _preferredPracticeLevelEpoch++;
                });
                switchTab(3);
              case 'WRITING':
                _updateState(() => skill = PracticeSkill.writing);
                switchTab(3);
              case 'SPEAKING':
                _updateState(() => skill = PracticeSkill.speaking);
                switchTab(3);
            }
          },
        ),
      );
    }
    final oldPage = page > 2 ? page - 1 : page;
    final bool isRoadTab = oldPage == 1;
    final ScrollController activeScroll = isRoadTab
        ? _roadScroll
        : _practiceScroll;
    final String tabTitle = isRoadTab
        ? context.tr('learning.preview.tabLearn')
        : context.tr('learning.preview.tabPractice');

    final List<Widget> headerActions = isRoadTab
        ? _buildRoadHeaderActions()
        : _buildPracticeHeaderActions();

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BotanicalTabHeader(title: tabTitle, actions: headerActions),
        const SizedBox(height: 14),
        if (restoreError != null)
          Padding(
            padding: AppSpacing.bottom12,
            child: Text(restoreError!),
          ),
      ],
    );
    return SubTabSwipeHost(
      controller: isRoadTab ? roadSwipe : practiceSwipe,
      index: isRoadTab ? (vocabulary ? 1 : 0) : skill.index,
      count: isRoadTab ? 2 : PracticeSkill.values.length,
      onIndexChanged: isRoadTab ? _applyRoadIndex : _applyPracticeIndex,
      pageController: tabs,
      page: page,
      onCommitPage: switchTab,
      child: RepaintBoundary(
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: AppColors.grey25,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: Scaffold(
            backgroundColor: AppColors.grey25,
            body: Stack(
              children: [
                SoftBotanicalBackdrop(
                  scroll: activeScroll,
                  scrollKey: Key(
                    isRoadTab
                        ? 'roadBackgroundScroll'
                        : 'practiceBackgroundScroll',
                  ),
                ),
                CustomScrollView(
                  key: PageStorageKey('preview-content-$oldPage'),
                  controller: activeScroll,
                  primary: false,
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        softBotanicalTopPadding(context),
                        16,
                        108,
                      ),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(child: header),
                          if (isRoadTab) ...roadSlivers(),
                          if (!isRoadTab) ...practiceSlivers(),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRoadHeaderActions() {
    if (learning == null) return const <Widget>[];
    if (vocabulary) {
      if (vocabularyController == null) return const <Widget>[];
      return <Widget>[
        ValueListenableBuilder<bool>(
          valueListenable: _vocabSearchOpen,
          builder: (context, open, _) => BotanicalHeaderActionButton(
            key: const ValueKey<String>('vocab-search-toggle'),
            icon: Icons.search_rounded,
            active: open,
            tooltip: open
                ? context.tr('learning.preview.hideVocabSearchTooltip')
                : context.tr('learning.preview.showVocabSearchTooltip'),
            onPressed: () => _toggleRoadSearch(_vocabSearchOpen),
          ),
        ),
      ];
    }
    if (grammarController == null) return const <Widget>[];
    return <Widget>[
      ValueListenableBuilder<bool>(
        valueListenable: _grammarSearchOpen,
        builder: (context, open, _) => BotanicalHeaderActionButton(
          key: const ValueKey<String>('grammar-search-toggle'),
          icon: Icons.search_rounded,
          active: open,
          tooltip: open
              ? context.tr('learning.preview.hideGrammarSearchTooltip')
              : context.tr('learning.preview.showGrammarSearchTooltip'),
          onPressed: () => _toggleRoadSearch(_grammarSearchOpen),
        ),
      ),
    ];
  }

  List<Widget> _buildPracticeHeaderActions() {
    if (learning != null &&
        (skill == PracticeSkill.reading || skill == PracticeSkill.listening)) {
      final String kind =
          skill == PracticeSkill.reading ? 'READING' : 'LISTENING';
      return <Widget>[
        PracticeFilterIconButton(
          key: const ValueKey('practice-history'),
          icon: Icons.history_rounded,
          tooltip: context.tr('learning.preview.practiceHistoryTooltip'),
          headerStyle: true,
          onPressed: () => previewPush<void>(
            context,
            LearningHistoryPage(controller: learning!, kind: kind),
          ),
        ),
      ];
    }
    if (skill == PracticeSkill.writing) {
      return <Widget>[
        PracticeFilterIconButton(
          key: const ValueKey('writing-history'),
          icon: Icons.history_rounded,
          tooltip: context.tr('learning.preview.practiceHistoryTooltip'),
          headerStyle: true,
          onPressed: () => _writingHistoryTrigger.value++,
        ),
      ];
    }
    if (speaking != null && skill == PracticeSkill.speaking) {
      return <Widget>[
        PracticeFilterIconButton(
          key: const ValueKey('speaking-history'),
          icon: Icons.history_rounded,
          tooltip: context.tr('learning.preview.speakingHistoryTooltip'),
          headerStyle: true,
          onPressed: () => previewPush<void>(
            context,
            SpeakingHistoryPage(controller: speaking!),
          ),
        ),
      ];
    }
    return const <Widget>[];
  }

}
