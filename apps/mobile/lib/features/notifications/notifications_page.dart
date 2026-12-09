import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/history_controls.dart';
import '../profile/app_update.dart';
import '../profile/app_update_dialog.dart';
import 'app_update_notice_card.dart';
import 'in_app_notification_banner.dart';
import 'notification_controller.dart';
import 'notification_models.dart';

String formatRelativeNotificationTime(DateTime createdAt, {DateTime? now}) {
  final current = (now ?? DateTime.now()).toLocal();
  final localCreated = createdAt.toLocal();
  final diff = current.difference(localCreated);

  final l10n = AppLocalizations.current;
  if (diff.isNegative || diff.inSeconds < 60) {
    return l10n.tr('notifications.time.justNow');
  }
  if (diff.inMinutes < 60) {
    return l10n.tr(
      'notifications.time.minutesAgo',
      args: <String, Object?>{'minutes': diff.inMinutes},
    );
  }
  if (diff.inHours < 24) {
    return l10n.tr(
      'notifications.time.hoursAgo',
      args: <String, Object?>{'hours': diff.inHours},
    );
  }

  final todayStart = DateTime(current.year, current.month, current.day);
  final createdDay = DateTime(
    localCreated.year,
    localCreated.month,
    localCreated.day,
  );
  final dayDiff = todayStart.difference(createdDay).inDays;
  if (dayDiff <= 1) {
    return l10n.tr('notifications.time.yesterday');
  }

  final day = localCreated.day.toString().padLeft(2, '0');
  final month = localCreated.month.toString().padLeft(2, '0');
  return '$day/$month';
}

Future<void> showNotificationsSheet(
  BuildContext context, {
  required NotificationController controller,
  FutureOr<void> Function(AppNotification notification)? onOpenNotification,
  ValueChanged<UpdateCheck>? onOpenAppUpdate,
  bool isPreview = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.transparent,
  barrierColor: AppColors.grey900.withValues(alpha: .36),
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 220),
          reverseDuration: Duration(milliseconds: 180),
        ),
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.86,
    child: NotificationsSheet(
      controller: controller,
      onOpenNotification: onOpenNotification,
      onOpenAppUpdate: onOpenAppUpdate,
      isPreview: isPreview,
    ),
  ),
);

class NotificationsSheet extends StatefulWidget {
  const NotificationsSheet({
    super.key,
    required this.controller,
    this.onOpenNotification,
    this.onOpenAppUpdate,
    this.isPreview = false,
  });

  final NotificationController controller;
  final FutureOr<void> Function(AppNotification notification)?
  onOpenNotification;
  final ValueChanged<UpdateCheck>? onOpenAppUpdate;
  final bool isPreview;

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  static const _maxSelection = 100;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _selected = <String>{};
  bool _selecting = false;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    if (!widget.controller.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.controller.active) {
          unawaited(widget.controller.refresh());
        }
      });
    }
  }

  Future<void> _handleTapNotification(AppNotification notification) async {
    unawaited(widget.controller.markRead(notification.id));
    await widget.onOpenNotification?.call(notification);
  }

  void _handleTapAppUpdate(
    BuildContext context,
    NotificationController ctrl,
    UpdateCheck update,
  ) {
    ctrl.markUpdateRead();
    if (widget.onOpenAppUpdate != null) {
      widget.onOpenAppUpdate!(update);
      return;
    }
    unawaited(
      AppUpdateDialog.show(
        context,
        initialCheck: update,
        service: ctrl.appUpdateService,
      ),
    );
  }

  void _endSelection() => setState(() {
    _selecting = false;
    _selected.clear();
  });

  void _toggleSelection(String id) => setState(() {
    if (!_selected.remove(id) && _selected.length < _maxSelection) {
      _selected.add(id);
    }
  });

  Future<void> _hideNotifications(List<AppNotification> items) async {
    final controller = widget.controller;
    if (items.isEmpty ||
        _confirming ||
        controller.hiding ||
        controller.markingAll) {
      return;
    }
    _confirming = true;
    try {
      final confirmed = await confirmHistoryHide(
        context,
        count: items.length,
        preview: [
          for (final item in items.take(3))
            (
              title: item.title,
              date: formatRelativeNotificationTime(item.createdAt),
            ),
        ],
        itemLabel: context.tr('notifications.itemLabel'),
        destinationLabel: context.tr('notifications.destinationLabel'),
        retentionMessage: context.tr('notifications.hideRetention'),
      );
      if (confirmed != true || !mounted || !controller.active) return;
      await controller.hide(items.map((item) => item.id).toList());
      if (!mounted || !controller.active) return;
      _endSelection();
      _messengerKey.currentState?.showSnackBar(
        historyHiddenMessage(
          items.length,
          itemLabel: context.tr('notifications.itemLabel'),
          destinationLabel: context.tr('notifications.destinationLabel'),
        ),
      );
    } catch (error) {
      if (!mounted || !controller.active) return;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure
                ? error.message
                : context.tr('notifications.hideFailed'),
          ),
        ),
      );
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final duration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180);
        return PopScope<void>(
          canPop: !_selecting && !ctrl.hiding,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _selecting && !ctrl.hiding) _endSelection();
          },
          child: Material(
            color: AppColors.grey25,
            borderRadius: AppRadius.topXl,
            clipBehavior: Clip.antiAlias,
            child: ScaffoldMessenger(
              key: _messengerKey,
              child: Scaffold(
                backgroundColor: AppColors.grey25,
                body: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSheetTop(context, ctrl),
                      if (widget.isPreview) _buildPreviewNotice(),
                      Expanded(child: _buildBody(context, ctrl)),
                      if (_selecting)
                        Padding(
                          padding: AppSpacing.fromLTRB(AppSpacing.s12, AppSpacing.s6, AppSpacing.s12, AppSpacing.sm),
                          child: HistorySelectionBar(
                            count: _selected.length,
                            itemLabel: context.tr('notifications.itemLabel'),
                            saving: ctrl.hiding,
                            duration: duration,
                            onDelete: () => _hideNotifications([
                              for (final item in ctrl.items)
                                if (_selected.contains(item.id)) item,
                            ]),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetTop(BuildContext context, NotificationController ctrl) {
    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSpacing.gapH10,
        Center(
          child: Container(
            key: const Key('notificationsSheetHandle'),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: AppRadius.pill,
            ),
          ),
        ),
        _buildHeader(context, ctrl),
      ],
    );
    if (!_selecting && !ctrl.hiding) return header;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: (_) {},
      child: header,
    );
  }

  Widget _buildHeader(BuildContext context, NotificationController ctrl) {
    return Padding(
      padding: AppSpacing.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.s12, AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.tr('notifications.title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: designHeading(AppTextSizes.headline, color: AppColors.grey900, height: 1.25),
            ),
          ),
          if (!_selecting && (ctrl.unreadCount > 0 || ctrl.markingAll)) ...[
            IconButton(
              key: const Key('notificationsMarkAllRead'),
              tooltip: context.tr('notifications.markAllRead'),
              onPressed:
                  ctrl.markingAll ||
                      ctrl.hiding ||
                      ctrl.loading ||
                      ctrl.loadingMore
                  ? null
                  : ctrl.markAllRead,
              style: IconButton.styleFrom(
                fixedSize: const Size.square(48),
                backgroundColor: AppColors.grey0,
                foregroundColor: AppColors.primary700,
                side: AppBorders.subtleSide,
              ),
              icon: const Icon(Icons.done_all_rounded),
            ),
            AppSpacing.gapW8,
          ],
          if (_selecting || ctrl.items.isNotEmpty)
            HistorySelectionAction(
              selecting: _selecting,
              itemLabel: context.tr('notifications.itemLabel'),
              onPressed: ctrl.hiding || ctrl.markingAll
                  ? null
                  : _selecting
                  ? _endSelection
                  : () => setState(() => _selecting = true),
            ),
          if (!_selecting) ...[
            AppSpacing.gapW4,
            IconButton(
              key: const Key('notificationsCloseButton'),
              tooltip: context.tr('notifications.closeTooltip'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: ctrl.hiding
                  ? null
                  : () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.close_rounded, color: AppColors.grey800),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPreviewNotice() {
    return Padding(
      padding: AppSpacing.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.s12),
      child: Container(
        padding: AppSpacing.tileSmPadding,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.cardSm,
          border: AppBorders.primarySoft,
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.primary700),
            AppSpacing.gapW8,
            Expanded(
              child: Text(
                context.tr('notifications.previewNotice'),
                style: designText(
                  AppTextSizes.sm,
                  weight: FontWeight.w500,
                  color: AppColors.primary800,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, NotificationController ctrl) {
    final update = ctrl.availableUpdate;
    if (ctrl.loading && ctrl.items.isEmpty && update == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primary500),
            AppSpacing.gapH12,
            Text(
              context.tr('notifications.loading'),
              style: designText(AppTextSizes.base, color: AppColors.grey800),
            ),
          ],
        ),
      );
    }

    if (ctrl.error != null && ctrl.items.isEmpty && update == null) {
      return RefreshIndicator(
        color: AppColors.primary500,
        onRefresh: ctrl.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSpacing.fromLTRB(AppSpacing.md, AppSpacing.xl, AppSpacing.md, AppSpacing.lg),
          children: [_buildErrorState(ctrl)],
        ),
      );
    }

    if (ctrl.items.isEmpty && update == null) {
      return RefreshIndicator(
        color: AppColors.primary500,
        onRefresh: ctrl.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSpacing.fromLTRB(AppSpacing.md, AppSpacing.xxl, AppSpacing.md, AppSpacing.lg),
          children: [_buildEmptyState()],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary500,
      notificationPredicate: (notification) =>
          !_selecting && !ctrl.hiding && notification.depth == 0,
      onRefresh: ctrl.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.lg),
        children: [
          if (update != null) ...[
            AppUpdateNoticeSection(
              update: update,
              isUnread: ctrl.hasUnreadUpdate,
              enabled: !ctrl.hiding,
              onInstall: () => _handleTapAppUpdate(context, ctrl, update),
            ),
            AppSpacing.gapH16,
          ],
          if (ctrl.loading && ctrl.items.isEmpty)
            Padding(
              padding: AppSpacing.symmetric(vertical: AppSpacing.xl),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.primary500),
                    AppSpacing.gapH12,
                    Text(
                      context.tr('notifications.loading'),
                      style: designText(AppTextSizes.base, color: AppColors.grey800),
                    ),
                  ],
                ),
              ),
            )
          else if (ctrl.error != null && ctrl.items.isEmpty)
            _buildErrorState(ctrl)
          else if (ctrl.items.isEmpty)
            _buildEmptyState()
          else ...[
            if (ctrl.error != null) ...[
              _buildInlineError(ctrl),
              AppSpacing.gapH12,
            ],
            for (var i = 0; i < ctrl.items.length; i++) ...[
              if (i > 0) AppSpacing.gapH10,
              _buildNotificationCard(ctrl.items[i]),
            ],
            if (ctrl.hasMore) ...[
              AppSpacing.gapH16,
              CustomAppButton(
                key: const Key('notificationsLoadMore'),
                text: context.tr('notifications.loadMore'),
                isSecondary: true,
                isLoading: ctrl.loadingMore,
                onPressed: ctrl.loadingMore || ctrl.hiding
                    ? null
                    : ctrl.loadMore,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState(NotificationController ctrl) {
    return Container(
      padding: AppSpacing.allLg,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.error0,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              size: 28,
              color: AppColors.error200,
            ),
          ),
          AppSpacing.gapH16,
          Text(
            context.tr('notifications.errorTitle'),
            textAlign: TextAlign.center,
            style: designHeading(AppTextSizes.title, color: AppColors.grey900),
          ),
          AppSpacing.gapH8,
          Semantics(
            liveRegion: true,
            child: Text(
              ctrl.error ?? context.tr('notifications.errorSubtitle'),
              textAlign: TextAlign.center,
              style: designText(AppTextSizes.base, color: AppColors.grey800, height: 1.45),
            ),
          ),
          AppSpacing.gapH20,
          CustomAppButton(
            key: const Key('notificationsRetryButton'),
            text: context.tr('common.actions.retry'),
            onPressed: ctrl.refresh,
          ),
        ],
      ),
    );
  }

  Widget _buildInlineError(NotificationController ctrl) {
    return Container(
      padding: AppSpacing.tileCompactPadding,
      decoration: const BoxDecoration(
        color: AppColors.error0,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.errorSoft,
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error200),
          AppSpacing.gapW8,
          Expanded(
            child: Text(
              ctrl.error ?? context.tr('notifications.inlineErrorFallback'),
              style: designText(AppTextSizes.mdSm, color: AppColors.error300, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: ctrl.refresh,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error200,
              minimumSize: const Size(48, 48),
              padding: AppSpacing.horizontalSm,
            ),
            child: Text(context.tr('common.actions.retry')),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: AppSpacing.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
      decoration: const BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.primary25, shape: BoxShape.circle),
            child: const Icon(Icons.notifications_none_rounded, size: 32, color: AppColors.primary600),
          ),
          AppSpacing.gapH16,
          Text(
            context.tr('notifications.emptyTitle'),
            textAlign: TextAlign.center,
            style: designHeading(AppTextSizes.title, color: AppColors.grey900),
          ),
          AppSpacing.gapH8,
          Text(
            context.tr('notifications.emptySubtitle'),
            textAlign: TextAlign.center,
            style: designText(AppTextSizes.base, color: AppColors.grey800, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification item) {
    final unread = item.isUnread;
    final selected = _selected.contains(item.id);
    final controller = widget.controller;
    final canSelect = selected || _selected.length < _maxSelection;
    final relativeTime = formatRelativeNotificationTime(item.createdAt);

    String cleanSentence(String raw) =>
        raw.trim().replaceFirst(RegExp(r'[.]+$'), '');
    final semanticParts = <String>[
      if (cleanSentence(item.title).isNotEmpty) cleanSentence(item.title),
      if (cleanSentence(item.body).isNotEmpty) cleanSentence(item.body),
      if (cleanSentence(relativeTime).isNotEmpty) cleanSentence(relativeTime),
      if (unread) context.tr('notifications.unread'),
    ];

    return Semantics(
      button: !_selecting,
      label: '${semanticParts.join('. ')}.',
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary25
              : unread
              ? AppColors.grey0
              : AppColors.grey5,
          borderRadius: AppRadius.cardRadius,
          border: selected ? AppBorders.primaryLight : unread ? AppBorders.primarySoft : AppBorders.subtle,
          boxShadow: unread ? AppShadows.level1 : null,
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: AppRadius.cardRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('notificationItem_${item.id}'),
            borderRadius: AppRadius.cardRadius,
            excludeFromSemantics: _selecting,
            onLongPress:
                _selecting || controller.hiding || controller.markingAll
                ? null
                : () => _hideNotifications([item]),
            onTap: controller.hiding
                ? null
                : _selecting
                ? canSelect
                      ? () => _toggleSelection(item.id)
                      : null
                : () => _handleTapNotification(item),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: AppSpacing.all14,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NotificationTypeIcon(type: item.type, size: 42),
                    AppSpacing.gapW12,
                    Expanded(
                      child: ExcludeSemantics(
                        excluding: !_selecting,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: designText(
                                      AppTextSizes.lg,
                                      weight: unread
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: AppColors.grey900,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (unread) ...[
                                  AppSpacing.gapW8,
                                  Container(
                                    key: Key('notificationUnreadDot_${item.id}'),
                                    width: 8,
                                    height: 8,
                                    margin: AppSpacing.top6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary500,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            AppSpacing.gapH4,
                            Text(
                              item.body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                AppTextSizes.base,
                                color: AppColors.grey800,
                                height: 1.45,
                              ),
                            ),
                            AppSpacing.gapH8,
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    relativeTime,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: designText(
                                      AppTextSizes.sm,
                                      color: AppColors.grey500,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (!_selecting &&
                                    item.targetType !=
                                        AppNotificationTargetType.none)
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: AppColors.grey500,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_selecting) ...[
                      AppSpacing.gapW12,
                      SizedBox.square(
                        dimension: 24,
                        child: HistorySelectionMark(
                          title: item.title,
                          itemLabel: context.tr('notifications.itemLabel'),
                          selected: selected,
                          onTap: canSelect && !controller.hiding
                              ? () => _toggleSelection(item.id)
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
