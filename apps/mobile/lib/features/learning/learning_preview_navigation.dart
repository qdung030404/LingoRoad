part of 'learning_preview.dart';

extension _LearningPreviewNavigation on _LearningPreviewState {
  void openLevelUpHub() {
    final controller = levelUpController;
    final account = widget.account;
    if (controller == null || account == null) return;
    LearningCue.navigate.play();
    previewPush<void>(
      context,
      LevelUpHubPage(
        controller: controller,
        speakingRepository: ApiSpeakingRepository(account.api),
        apiClient: account.api,
        accountId: _accountId ?? 'learner',
        onTargetCefrRaised: (_) => _refreshAfterChange(),
      ),
    );
  }

  void openNotifications() {
    LearningCue.navigate.play();
    unawaited(
      showNotificationsSheet(
        context,
        controller: notifications,
        isPreview: widget.account == null,
        onOpenAppUpdate: (update) => unawaited(
          _openAppUpdateDialog(initialCheck: update, markRead: true),
        ),
        onOpenNotification: (notification) => _openNotificationTarget(
          notification.targetType,
          notification.targetPayload,
          popCurrent: true,
        ),
      ),
    );
  }

  Future<void> _openNotificationTarget(
    AppNotificationTargetType targetType,
    Map<String, dynamic>? payload, {
    bool popCurrent = false,
  }) async {
    if (!mounted) return;
    if (popCurrent && targetType != AppNotificationTargetType.none) {
      await Navigator.of(context).maybePop();
    }
    if (!mounted) return;
    if (targetType == AppNotificationTargetType.speaking) {
      final controller = speaking;
      final conversationId = payload?['conversationId']?.toString().trim();
      if (controller != null && controller.active) {
        if (conversationId != null && conversationId.isNotEmpty) {
          previewPush<void>(
            context,
            ConversationHistoryDetail(
              controller: controller,
              id: conversationId,
            ),
          );
          return;
        }
      }
    }
    switch (targetType) {
      case AppNotificationTargetType.dailyPlan:
        previewPush<void>(
          context,
          daily == null
              ? WeeklyPlanPage(model: model)
              : DailyPlanPage(learning: learning!),
        );
      case AppNotificationTargetType.lesson:
        final lessonId = payload?['lessonId']?.toString();
        if (learning != null && lessonId != null && lessonId.isNotEmpty) {
          unawaited(openLearningLesson(context, learning!, lessonId: lessonId));
        } else {
          switchTab(1);
        }
      case AppNotificationTargetType.vocabularyReview:
        final deckId = payload?['deckId']?.toString();
        if (deckId != null && deckId.isNotEmpty) {
          openWordDeck(deckId);
        } else {
          openReview();
        }
      case AppNotificationTargetType.profile:
        openProfile();
      case AppNotificationTargetType.speaking:
        _updateState(() => skill = PracticeSkill.speaking);
        switchTab(3);
      case AppNotificationTargetType.levelUp:
        openLevelUpHub();
      case AppNotificationTargetType.none:
        break;
    }
  }

  void openProfile() {
    LearningCue.navigate.play();
    final account = widget.account;
    if (account != null) {
      final rememberedWords = _rememberedWordsCount.value;
      final completedLessons =
          (learning?.summary['completedLessonCount'] as num?)?.toInt();
      final beforePrefsVersion = account.profile['preferencesVersion'];
      final beforeGoalMinutes = account.profile['dailyGoalMinutes'];
      final beforeTargetCefr = account.profile['targetCefr'];
      final beforePurpose = account.profile['learningPurpose'];
      final beforeKinds = List<Object?>.from(
        account.profile['preferredKinds'] as List? ?? const [],
      );
      final beforePlacementCefr = account.placementCefr;
      final beforeCompletedPlacementId =
          account.placement['completedSessionId'];
      final beforeHasCompleted = account.hasCompletedPlacement;
      final beforeCurrentCefr = account.currentCefr;
      previewPush<void>(
        context,
        ProfilePage(
          session: account,
          rememberedWords: rememberedWords,
          completedLessonCount: completedLessons,
          aiTutorBubbleEnabled: aiTutor == null ? null : _aiTutorBubbleEnabled,
          onToggleAiTutorBubble: aiTutor == null
              ? null
              : (value) => unawaited(aiTutor!.setBubbleEnabled(value)),
          offlineDictionary: offlineDictionary,
          levelUpController: levelUpController,
          onOpenLevelUp: levelUpController != null ? openLevelUpHub : null,
        ),
      ).then((_) {
        if (!mounted) return;
        final afterKinds =
            (account.profile['preferredKinds'] as List?)?.cast<Object?>() ??
            const <Object?>[];
        final learningChanged =
            account.profile['preferencesVersion'] != beforePrefsVersion ||
            account.profile['dailyGoalMinutes'] != beforeGoalMinutes ||
            account.profile['targetCefr'] != beforeTargetCefr ||
            account.profile['learningPurpose'] != beforePurpose ||
            !listEquals(afterKinds, beforeKinds) ||
            account.placementCefr != beforePlacementCefr ||
            account.placement['completedSessionId'] !=
                beforeCompletedPlacementId ||
            account.hasCompletedPlacement != beforeHasCompleted ||
            account.currentCefr != beforeCurrentCefr;
        if (learningChanged) {
          _refreshAfterChange();
        }
      });
      return;
    }
    showPreviewProfileSheet(
      context: context,
      account: null,
      model: model,
      learning: learning,
      loggingOut: loggingOut,
      onLogout: logout,
      offlineDictionary: offlineDictionary,
      onClosePreview: widget.onClosePreview,
    );
  }

  void returnToTab(int index) {
    final route = ModalRoute.of(context);
    Navigator.of(context).popUntil((candidate) => candidate == route);
    if (index == 5) {
      openProfile();
    } else {
      switchTab(index);
    }
  }

  void openReview() {
    LearningCue.navigate.play();
    if (vocabularyController != null) {
      unawaited(
        openActiveVocabularyReview(
          context,
          vocabularyController!,
          onNoActiveReview: () {
            if (mounted) switchTab(2);
          },
          onReturnToVocabulary: () {
            if (mounted) returnToTab(2);
          },
        ),
      );
      return;
    }
    previewPush(
      context,
      SrsReviewPage(
        library: library,
        deckId: library.decks.firstOrNull?.id ?? 'default',
        onNavigate: returnToTab,
      ),
    );
  }

  void openWordDeck(String deckId) => previewPush(
    context,
    vocabularyController != null
        ? VocabularyDeckPage(controller: vocabularyController!, deckId: deckId)
        : WordListPage(
            library: library,
            deckId: deckId,
            onNavigate: returnToTab,
          ),
  );

}
