import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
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

  if (diff.isNegative || diff.inSeconds < 60) {
    return 'Vừa xong';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} phút trước';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} giờ trước';
  }

  final todayStart = DateTime(current.year, current.month, current.day);
  final createdDay = DateTime(
    localCreated.year,
    localCreated.month,
    localCreated.day,
  );
  final dayDiff = todayStart.difference(createdDay).inDays;
  if (dayDiff <= 1) {
    return 'Hôm qua';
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
  backgroundColor: Colors.transparent,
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
        itemLabel: 'thông báo',
        destinationLabel: 'hộp thông báo',
        retentionMessage:
            'Bạn sẽ không còn thấy các thông báo này trong danh sách.',
      );
      if (confirmed != true || !mounted || !controller.active) return;
      await controller.hide(items.map((item) => item.id).toList());
      if (!mounted || !controller.active) return;
      _endSelection();
      _messengerKey.currentState?.showSnackBar(
        historyHiddenMessage(
          items.length,
          itemLabel: 'thông báo',
          destinationLabel: 'hộp thông báo',
        ),
      );
    } catch (error) {
      if (!mounted || !controller.active) return;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure
                ? error.message
                : 'Chưa xóa được thông báo. Hãy thử lại.',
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
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                          child: HistorySelectionBar(
                            count: _selected.length,
                            itemLabel: 'thông báo',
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
        const SizedBox(height: 10),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Thông báo',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: designHeading(20, color: AppColors.grey900, height: 1.25),
            ),
          ),
          if (!_selecting && (ctrl.unreadCount > 0 || ctrl.markingAll)) ...[
            IconButton(
              key: const Key('notificationsMarkAllRead'),
              tooltip: 'Đọc tất cả',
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
                side: const BorderSide(color: AppColors.grey100),
              ),
              icon: const Icon(Icons.done_all_rounded),
            ),
            const SizedBox(width: 8),
          ],
          if (_selecting || ctrl.items.isNotEmpty)
            HistorySelectionAction(
              selecting: _selecting,
              itemLabel: 'thông báo',
              onPressed: ctrl.hiding || ctrl.markingAll
                  ? null
                  : _selecting
                  ? _endSelection
                  : () => setState(() => _selecting = true),
            ),
          if (!_selecting) ...[
            const SizedBox(width: 4),
            IconButton(
              key: const Key('notificationsCloseButton'),
              tooltip: 'Đóng thông báo',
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
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.cardSm,
          border: Border.all(color: AppColors.primary100),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: AppColors.primary700,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Chế độ xem trước · Thông báo minh họa dữ liệu mẫu',
                style: designText(
                  12,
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
            const SizedBox(height: 12),
            Text(
              'Đang tải thông báo...',
              style: designText(14, color: AppColors.grey800),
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
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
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
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 24),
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (update != null) ...[
            AppUpdateNoticeSection(
              update: update,
              isUnread: ctrl.hasUnreadUpdate,
              enabled: !ctrl.hiding,
              onInstall: () => _handleTapAppUpdate(context, ctrl, update),
            ),
            const SizedBox(height: 16),
          ],
          if (ctrl.loading && ctrl.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: AppColors.primary500,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Đang tải thông báo...',
                      style: designText(14, color: AppColors.grey800),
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
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < ctrl.items.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildNotificationCard(ctrl.items[i]),
            ],
            if (ctrl.hasMore) ...[
              const SizedBox(height: 16),
              CustomAppButton(
                key: const Key('notificationsLoadMore'),
                text: 'Tải thêm',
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
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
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
          const SizedBox(height: 16),
          Text(
            'Không tải được thông báo',
            textAlign: TextAlign.center,
            style: designHeading(18, color: AppColors.grey900),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              ctrl.error ?? 'Vui lòng kiểm tra kết nối mạng và thử lại.',
              textAlign: TextAlign.center,
              style: designText(14, color: AppColors.grey800, height: 1.45),
            ),
          ),
          const SizedBox(height: 20),
          CustomAppButton(
            key: const Key('notificationsRetryButton'),
            text: 'Thử lại',
            onPressed: ctrl.refresh,
          ),
        ],
      ),
    );
  }

  Widget _buildInlineError(NotificationController ctrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error0,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: AppColors.error25),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.error200,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ctrl.error ?? 'Có lỗi xảy ra. Vui lòng thử lại.',
              style: designText(13, color: AppColors.error300, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: ctrl.refresh,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error200,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary25,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 32,
              color: AppColors.primary600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Chưa có thông báo nào',
            textAlign: TextAlign.center,
            style: designHeading(18, color: AppColors.grey900),
          ),
          const SizedBox(height: 8),
          Text(
            'Lộ trình học mỗi ngày, nhắc ôn từ vựng và kết quả bài luyện sẽ hiện tại đây.',
            textAlign: TextAlign.center,
            style: designText(14, color: AppColors.grey800, height: 1.45),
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
      if (unread) 'Chưa đọc',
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
          border: Border.all(
            color: selected
                ? AppColors.primary200
                : unread
                ? AppColors.primary100
                : AppColors.grey100,
          ),
          boxShadow: unread ? AppShadows.level1 : null,
        ),
        child: Material(
          color: Colors.transparent,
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
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NotificationTypeIcon(type: item.type, size: 42),
                    const SizedBox(width: 12),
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
                                      15,
                                      weight: unread
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: AppColors.grey900,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (unread) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    key: Key('notificationUnreadDot_${item.id}'),
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(top: 6),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary500,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                14,
                                color: AppColors.grey800,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    relativeTime,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: designText(
                                      12,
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
                      const SizedBox(width: 12),
                      SizedBox.square(
                        dimension: 24,
                        child: HistorySelectionMark(
                          title: item.title,
                          itemLabel: 'thông báo',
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
