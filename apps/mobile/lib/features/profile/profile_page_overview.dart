part of 'profile_page.dart';

extension _ProfilePageOverview on _ProfilePageState {
  Widget _buildOverviewScaffold(BuildContext context) {
    final user = widget.session.user ?? const {};
    final profile = widget.session.profile;
    final snap = _preferencesSnapshot;
    final displayName = (user['name'] as String? ?? '').trim();
    final email = user['email'] as String? ?? '';
    final avatarUrl = user['avatarUrl'] as String?;
    final isGoogle = user['provider'] == 'GOOGLE';

    final hasPlacement =
        widget.session.hasCompletedPlacement &&
        widget.session.currentCefr != null;
    final placementSkills =
        ((widget.session.placementResult?['skills'] ??
                    widget.session.placement['skillResults'])
                as Map?)
            ?.cast<String, dynamic>();
    final placementSessionId =
        (widget.session.placement['completedSessionId'] ??
                (widget.session.placement['status'] == 'COMPLETED'
                    ? widget.session.placement['currentSessionId']
                    : null) ??
                widget.session.placementResult?['sessionId'])
            as String?;

    final readingSnap =
        (snap?['readingLevel'] as Map?)?.cast<String, dynamic>();
    final targetCefr =
        (snap?['targetCefr'] as String?) ??
        (profile['targetCefr'] as String?) ??
        'B1';
    final learningPurpose =
        (snap?['learningPurpose'] as String?) ??
        (profile['learningPurpose'] as String?);
    final dailyMinutes =
        (snap?['dailyGoalMinutes'] as num?)?.toInt() ??
        (profile['dailyGoalMinutes'] as num?)?.toInt() ??
        10;
    final preferredKinds =
        ((snap?['preferredKinds'] as List?) ??
                (profile['preferredKinds'] as List?) ??
                allPreferredLearningKinds)
            .cast<String>();

    final showStatsStrip =
        widget.rememberedWords != null && widget.completedLessonCount != null;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = math.max(28.0, MediaQuery.paddingOf(context).bottom + 20);
    final canPop = Navigator.of(context).canPop();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 340;
        final heroBackdropHeight =
            topInset +
            (showStatsStrip
                ? (isNarrow ? 398.0 : 416.0)
                : (isNarrow ? 346.0 : 362.0));
        final lightStatusThreshold = math.max(
          48.0,
          heroBackdropHeight - topInset - 28.0,
        );

        return ValueListenableBuilder<double>(
          valueListenable: _overviewScrollOffset,
          builder: (context, scrollOffset, scrollChild) {
            final pastHero = scrollOffset >= lightStatusThreshold;
            final showHeroScrim = !pastHero && scrollOffset > 4.0;
            final overlayStyle =
                (pastHero
                        ? SystemUiOverlayStyle.dark
                        : SystemUiOverlayStyle.light)
                    .copyWith(
                      statusBarColor: AppColors.transparent,
                      systemNavigationBarColor: ProfilePalette.background,
                      systemNavigationBarIconBrightness: Brightness.dark,
                    );

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: Scaffold(
                backgroundColor: ProfilePalette.background,
                body: Stack(
                  children: [
                    scrollChild!,
                    if (topInset > 0 && (pastHero || showHeroScrim))
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: topInset,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            key: const Key('profileStatusBarScrim'),
                            decoration: pastHero
                                ? BoxDecoration(
                                    color: ProfilePalette.background,
                                    border: Border(
                                      bottom: AppBorders.side(
                                        AppColors.slate115,
                                        width: 0.5,
                                      ),
                                    ),
                                  )
                                : const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        AppColors.emeraldOverlay90,
                                        AppColors.emeraldOverlay65,
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
          child: SingleChildScrollView(
            controller: _overviewScrollController,
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroBackdropHeight,
                  child: const _ProfileHeroBackdrop(),
                ),
                SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HeroTopBar(
                            canPop: canPop,
                            onBack: () => Navigator.of(context).pop(),
                          ),
                          Padding(
                            padding: AppSpacing.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.xs,
                              AppSpacing.md,
                              AppSpacing.s20,
                            ),
                            child: _CenteredIdentityHero(
                              displayName: displayName,
                              email: email,
                              avatarUrl: avatarUrl,
                              isGoogle: isGoogle,
                              isNarrow: isNarrow,
                              savingAvatar: _savingAvatar,
                              onChangeAvatar: _changeAvatar,
                              onStartEdit: () => _openNameEditor(displayName),
                            ),
                          ),
                          Padding(
                            padding: AppSpacing.fromLTRB(
                              AppSpacing.md,
                              0,
                              AppSpacing.md,
                              bottomInset,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (showStatsStrip) ...[
                                  _ProfileStatsStrip(
                                      rememberedWords: widget.rememberedWords!,
                                      completedLessons:
                                          widget.completedLessonCount!,
                                      dailyMinutes: dailyMinutes,
                                      isNarrow: isNarrow,
                                    ),
                                    AppSpacing.gapH22,
                                  ],
                                  _CefrOverviewCard(
                                    hasPlacement: hasPlacement,
                                    currentCefr: widget.session.currentCefr,
                                    placementCefr: widget.session.placementCefr,
                                    placementSkills: placementSkills,
                                    readingSnap: readingSnap,
                                    targetCefr: targetCefr,
                                    isNarrow: isNarrow,
                                    levelUpOverview:
                                        widget.levelUpController?.overview,
                                    onOpenLevelUp: widget.onOpenLevelUp,
                                    onViewPlacement: placementSessionId == null
                                        ? null
                                        : () => Navigator.of(context).push<void>(
                                            MaterialPageRoute<void>(
                                              builder: (_) => ResultPage(
                                                session: widget.session,
                                                sessionId: placementSessionId,
                                              ),
                                            ),
                                          ),
                                    onStartPlacement: _openPlacementAssessment,
                                  ),
                                  AppSpacing.gapH22,
                                  _GoalsSummaryCard(
                                    purpose: learningPurpose,
                                    dailyMinutes: dailyMinutes,
                                    preferredKinds: preferredKinds,
                                    isNarrow: isNarrow,
                                    onEditGoals: _openGoalsEditor,
                                  ),
                                  AppSpacing.gapH22,
                                  ProfileSettingsSection(
                                    session: widget.session,
                                    reminderCoordinator: _reminderCoordinator!,
                                    isGoogle: isGoogle,
                                    hasFirebaseIdentity:
                                        widget.session.api.identity != null,
                                    onPickTime: (ctx) => _pickReminderTime(
                                      ctx,
                                      _reminderCoordinator!,
                                    ),
                                    onOpenChangePassword: () =>
                                        Navigator.of(context).push<void>(
                                          MaterialPageRoute<void>(
                                            builder: (_) => ChangePasswordPage(
                                              session: widget.session,
                                            ),
                                          ),
                                        ),
                                    aiTutorBubbleEnabled:
                                        widget.aiTutorBubbleEnabled,
                                    onToggleAiTutorBubble:
                                        widget.onToggleAiTutorBubble,
                                    offlineDictionary: widget.offlineDictionary,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
  }
}
