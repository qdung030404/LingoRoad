part of 'learning_preview.dart';

extension _LearningPreviewAiTutor on _LearningPreviewState {
  void _attachAiTutorOverlayHost() {
    final nextHost = AiTutorOverlayHost.maybeControllerOf(context);
    if (!identical(_aiTutorOverlayHost, nextHost)) {
      _aiTutorOverlayHost?.setBinding(_aiTutorBindingToken, null);
      _aiTutorOverlayHost?.setDictionaryBinding(_dictionaryBindingToken, null);
      _aiTutorOverlayHost = nextHost;
    }
    _syncAiTutorOverlayBinding();
    _syncDictionaryOverlayBinding();
  }

  void _syncDictionaryOverlayBinding() {
    final host = _aiTutorOverlayHost;
    if (host == null) return;
    host.setDictionaryBinding(
      _dictionaryBindingToken,
      DictionaryBubbleBinding(
        controller: offlineDictionary,
        onOpenSheet: _openOfflineDictionaryFromOverlay,
        onHideBubble: _hideDictionaryBubbleWithSnackBar,
      ),
    );
  }

  void _openOfflineDictionaryFromOverlay(BuildContext navigatorContext) {
    if (_isDictionarySheetOpen || !offlineDictionary.isInstalled) return;
    _isDictionarySheetOpen = true;
    unawaited(
      showOfflineDictionarySheet(
        context: navigatorContext,
        controller: offlineDictionary,
        vocabulary: vocabularyController,
        canAskAi: aiTutor != null,
      ).then((handoff) {
        _isDictionarySheetOpen = false;
        if (!mounted || handoff == null) return;
        final ctrl = aiTutor;
        if (ctrl == null || !ctrl.active) return;
        _openAiTutorSheet();
        unawaited(ctrl.requestAiTranslationUpgrade(handoff));
      }).catchError((Object _) {
        _isDictionarySheetOpen = false;
      }),
    );
  }

  void _hideDictionaryBubbleWithSnackBar(
    BuildContext navigatorContext, {
    required bool isAtRootTab,
    required double bottomClearance,
  }) {
    unawaited(offlineDictionary.setBubbleEnabled(false));
    final bottomInset = isAtRootTab
        ? PreviewNavigationBar.feedbackInsetOf(navigatorContext)
        : 0.0;
    showAppFeedback(
      navigatorContext,
      navigatorContext.tr('learning.preview.dictionaryHidden'),
      icon: Icons.visibility_off_outlined,
      bottomInset: bottomInset,
      actionLabel: navigatorContext.tr('learning.preview.undo'),
      onAction: () => unawaited(offlineDictionary.setBubbleEnabled(true)),
    );
  }

  void _syncAiTutorOverlayBinding() {
    final host = _aiTutorOverlayHost;
    if (host == null) return;
    final ctrl = aiTutor;
    if (ctrl == null) {
      host.setBinding(_aiTutorBindingToken, null);
      return;
    }
    host.setBinding(
      _aiTutorBindingToken,
      AiTutorBubbleBinding(
        controller: ctrl,
        hasUnreadUpdate: _hasAiTutorUnreadUpdate,
        onOpenSheet: _openAiTutorSheetFromOverlay,
        onHideBubble: _hideAiTutorBubbleWithSnackBar,
      ),
    );
  }

  void _syncAiTutorBubbleState() {
    final ctrl = aiTutor;
    final next = ctrl?.bubbleEnabled ?? true;
    if (_aiTutorBubbleEnabled.value != next) {
      _aiTutorBubbleEnabled.value = next;
    }
    if (ctrl != null && _initializedAiTutorSeenBaseline) {
      final latest = ctrl.messages.lastOrNull;
      if (_isAiTutorSheetOpen) {
        _lastSeenAiTutorMessageId = latest?.id;
        if (_hasAiTutorUnreadUpdate) {
          _hasAiTutorUnreadUpdate = false;
        }
      } else if (latest != null &&
          !latest.isUser &&
          latest.id != _lastSeenAiTutorMessageId) {
        _lastSeenAiTutorMessageId = latest.id;
        _hasAiTutorUnreadUpdate = true;
      }
    }
    _syncAiTutorOverlayBinding();
  }

  void _openAiTutorSheetFromOverlay(
    BuildContext navigatorContext,
    AiTutorScreenContext? screenContext,
  ) {
    _openAiTutorSheet(
      hostContext: navigatorContext,
      screenContext: screenContext,
    );
  }

  void _openAiTutorSheet({
    BuildContext? hostContext,
    AiTutorScreenContext? screenContext,
  }) {
    final ctrl = aiTutor;
    if (ctrl == null || _isAiTutorSheetOpen) return;
    final sheetContext =
        hostContext ??
        AiTutorOverlayHost.maybeNavigatorContextOf(context) ??
        context;
    final effectiveScreenContext =
        screenContext ??
        _aiTutorOverlayHost?.resolveCurrentPolicy().screenContext;

    _isAiTutorSheetOpen = true;
    _lastSeenAiTutorMessageId = ctrl.messages.lastOrNull?.id;
    if (_hasAiTutorUnreadUpdate) {
      _hasAiTutorUnreadUpdate = false;
      _syncAiTutorOverlayBinding();
    }

    unawaited(
      showAiTutorSheet(
        context: sheetContext,
        controller: ctrl,
        vocabularyController: vocabularyController,
        offlineDictionary: offlineDictionary,
        screenContext: effectiveScreenContext,
        onOpenLesson: _openTutorLesson,
        onOpenPracticePrompt: _openTutorPracticePrompt,
        onApplyScheduleAction: _applyTutorScheduleAction,
      ).whenComplete(() {
        _isAiTutorSheetOpen = false;
        if (mounted) {
          _lastSeenAiTutorMessageId = ctrl.messages.lastOrNull?.id;
        }
      }),
    );
  }

  void _openTutorPracticePrompt(TutorPracticePromptCard card) {
    final navContext =
        AiTutorOverlayHost.maybeNavigatorContextOf(context) ?? context;
    if (card.skill == 'WRITING') {
      final item = WritingPracticeItem(
        id: 'ai-tutor-${DateTime.now().millisecondsSinceEpoch}',
        skillCode: 'writing.ai_tutor',
        cefrLevel: card.cefr,
        prompt: card.promptEn,
        rubricCriteria: const {'minWords': 40, 'maxWords': 150},
        isCustomPrompt: true,
      );
      previewPush<bool>(
        navContext,
        WritingTaskPage(
          model: model,
          item: item,
          evaluationService: writing,
          onEvaluated: (result, essay) {
            final statusText =
                '${result.levelEvaluation.labelVi} (${card.cefr})';
            final highlights = <String>[
              ...result.improvementSteps.take(3),
              if (result.feedback.isNotEmpty)
                AppLocalizations.current.tr(
                  'learning.preview.tutorSuggestionPrefix',
                  args: <String, Object?>{
                    'original': result.feedback.first.originalSentence,
                    'suggestion': result.feedback.first.suggestion,
                  },
                ),
            ];
            final detailedErrors = result.feedback
                .take(5)
                .map(
                  (f) =>
                      '"${f.originalSentence}" (${f.issueVi}) → "${f.suggestion}"',
                )
                .toList();
            aiTutor?.recordEvaluationSummary(
              TutorEvaluationSummaryCard(
                skill: 'WRITING',
                title: card.title,
                scoreLabel: statusText,
                summaryVi: result.levelEvaluation.summaryVi.isNotEmpty
                    ? result.levelEvaluation.summaryVi
                    : result.overallCommentVi,
                highlights: highlights,
                submittedText: essay.trim(),
                detailedErrors: detailedErrors,
                followUpPrompt: AppLocalizations.current.tr(
                  'learning.preview.aiTutorWritingFollowUp',
                  args: <String, Object?>{'title': card.title},
                ),
              ),
            );
          },
        ),
      ).then((reopenChat) {
        if (reopenChat == true && mounted) {
          _openAiTutorSheet();
        }
      });
      return;
    }

    if (card.skill == 'SPEAKING_READ_ALOUD' &&
        aiTutor != null &&
        _accountId != null) {
      previewPush<bool>(
        navContext,
        AiTutorReadAloudPage(
          card: card,
          controller: aiTutor!,
          accountId: _accountId,
        ),
      ).then((reopenChat) {
        if (reopenChat == true && mounted) {
          _openAiTutorSheet();
        }
      });
      return;
    }

    _updateState(() => skill = PracticeSkill.speaking);
    returnToTab(3);
  }

  Future<void> _applyTutorScheduleAction(TutorScheduleActionCard card) async {
    final account = widget.account;
    final dailyCtrl = daily;
    final hasPlanChange =
        card.todayGoalMinutes != null ||
        card.dailyGoalMinutes != null ||
        card.preferredKinds.isNotEmpty;

    if (hasPlanChange && dailyCtrl != null) {
      final prefs =
          dailyCtrl.preferences ?? await dailyCtrl.repository.preferences();
      final currentDaily =
          (prefs['dailyGoalMinutes'] as num?)?.toInt() ??
          model.dailyMinutes;
      final currentKinds = prefs['preferredKinds'] is List
          ? (prefs['preferredKinds'] as List)
                .map((e) => e.toString())
                .toList()
          : <String>['GRAMMAR', 'VOCABULARY', 'READING', 'LISTENING'];
      final expectedVersion = (prefs['version'] as num?)?.toInt() ?? 0;

      final nextDaily = card.dailyGoalMinutes ?? currentDaily;
      final nextKinds = card.preferredKinds.isNotEmpty
          ? card.preferredKinds
          : currentKinds;

      TodayDurationChange? todayDuration;
      if (card.todayGoalMinutes != null) {
        final planMap = dailyCtrl.plan;
        final planDate =
            planMap?['date']?.toString() ?? homeLearningDate();
        final planVersion = (planMap?['version'] as num?)?.toInt();
        todayDuration = (
          date: planDate,
          expectedPlanVersion: planVersion,
          minutes: card.todayGoalMinutes!,
        );
      }

      await dailyCtrl.save(
        nextDaily,
        nextKinds,
        expectedVersion: expectedVersion,
        todayDuration: todayDuration,
      );
      if (card.dailyGoalMinutes != null) {
        model.dailyMinutes = card.dailyGoalMinutes!;
      }
      if (account != null) {
        unawaited(account.loadAccount().catchError((Object _) {}));
      }
    }

    final hasReminderChange =
        card.reminderEnabled != null || card.reminderTime != null;
    if (hasReminderChange && account != null && _accountId != null) {
      final currentEnabled =
          account.profile['reminderEnabled'] as bool? ?? true;
      final currentTime =
          account.profile['reminderTime']?.toString() ?? '19:30';
      final expectedReminderVersion =
          (account.profile['reminderVersion'] as num?)?.toInt() ?? 0;
      final nextEnabled = card.reminderEnabled ?? currentEnabled;
      final nextTime = card.reminderTime ?? currentTime;

      await account.api.request(
        'PATCH',
        '/auth/me',
        data: {
          'reminderEnabled': nextEnabled,
          'reminderTime': nextTime,
          'expectedReminderVersion': expectedReminderVersion,
        },
      );
      unawaited(account.loadAccount().catchError((Object _) {}));
      await syncAccountReminderSchedule(
        platform: _reminderPlatform,
        accountId: _accountId,
        enabled: nextEnabled,
        localTime: nextTime,
      );
    }
  }

  void _openTutorLesson(TutorLessonCard card) {
    final lc = learning;
    if (lc == null || card.lessonId.isEmpty) return;
    final navContext =
        AiTutorOverlayHost.maybeNavigatorContextOf(context) ?? context;
    if (card.kind.toUpperCase() == 'GRAMMAR' && lc.grammar != null) {
      openUncompletedGrammarCard(
        navContext,
        lc,
        lessonId: card.lessonId,
        lessonCode: card.lessonCode.isNotEmpty ? card.lessonCode : null,
        grammarTopicCode: card.grammarTopicCode,
        title: card.title,
      );
      return;
    }
    unawaited(openLearningLesson(navContext, lc, lessonId: card.lessonId));
  }

  void _hideAiTutorBubbleWithSnackBar(
    BuildContext navigatorContext, {
    required bool isAtRootTab,
    required double bottomClearance,
  }) {
    final ctrl = aiTutor;
    if (ctrl == null) return;
    unawaited(ctrl.setBubbleEnabled(false));
    final bottomInset = isAtRootTab
        ? PreviewNavigationBar.feedbackInsetOf(navigatorContext)
        : 0.0;
    showAppFeedback(
      navigatorContext,
      navigatorContext.tr('learning.preview.aiTutorHidden'),
      icon: Icons.visibility_off_outlined,
      bottomInset: bottomInset,
      actionLabel: navigatorContext.tr('learning.preview.undo'),
      onAction: () => unawaited(ctrl.setBubbleEnabled(true)),
    );
  }
}
