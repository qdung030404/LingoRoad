part of 'learning_preview.dart';

extension _LearningPreviewAppUpdate on _LearningPreviewState {
  void _bindAppUpdates() {
    appUpdates.addListener(_syncAppUpdateToNotifications);
    _syncAppUpdateToNotifications();
  }

  void _disposeAppUpdates() {
    appUpdates.removeListener(_syncAppUpdateToNotifications);
    if (widget.appUpdateCoordinator == null) {
      appUpdates.dispose();
    }
  }

  void _syncAppUpdateToNotifications() {
    notifications.setAppUpdateState(
      update: appUpdates.latestCheck,
      isUnread: appUpdates.isUnread,
      onMarkRead: () => unawaited(appUpdates.markRead()),
      service: appUpdates.service,
    );
  }

  Future<void> _handleStartupNotificationsAndUpdates() async {
    final openedUpdate = await _checkLaunchNotificationTarget();
    if (!mounted || openedUpdate) return;
    await _checkAndPromptAppUpdate(force: false);
  }

  Future<void> _handleResumeNotificationsAndUpdates() async {
    final openedUpdate = await _checkLaunchNotificationTarget();
    if (!mounted || openedUpdate) return;
    await _checkAndPromptAppUpdate(force: false);
  }

  Future<bool> _checkLaunchNotificationTarget() async {
    try {
      final target = await _reminderPlatform.consumeLaunchTarget();
      if (!mounted || target == null || target.isEmpty) return false;
      if (target == 'DAILY_PLAN') {
        _openNotificationTarget(AppNotificationTargetType.dailyPlan, null);
        return false;
      }
      if (target == 'APP_UPDATE') {
        appUpdates.suppressAutoPromptForLaunch();
        unawaited(appUpdates.markRead());
        unawaited(
          _openAppUpdateDialog(
            initialCheck: appUpdates.latestCheck,
            markRead: true,
          ),
        );
        return true;
      }
    } catch (_) {
      // Ignore platform channel unavailability during tests or non-Android hosts.
    }
    return false;
  }

  Future<void> _checkAndPromptAppUpdate({required bool force}) async {
    final shouldPrompt = await appUpdates.checkForUpdates(force: force);
    if (!mounted || !shouldPrompt || appUpdates.isDialogOpen) return;
    final check = appUpdates.latestCheck;
    if (check?.release == null) return;
    await _openAppUpdateDialog(initialCheck: check);
  }

  Future<void> _openAppUpdateDialog({
    UpdateCheck? initialCheck,
    bool markRead = false,
  }) async {
    if (!mounted || appUpdates.isDialogOpen) return;
    if (markRead) {
      unawaited(appUpdates.markRead());
    }
    appUpdates.setDialogOpen(
      true,
      promptedVersion: initialCheck?.release?.version,
    );
    try {
      await AppUpdateDialog.show(
        context,
        initialCheck: initialCheck,
        service: appUpdates.service,
        onCheckLoaded: (loaded) {
          unawaited(appUpdates.adoptCheck(loaded, markAsRead: markRead));
        },
      );
    } finally {
      appUpdates.setDialogOpen(false);
    }
  }
}
