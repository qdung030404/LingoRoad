import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import 'notification_models.dart';

abstract class NotificationRepository {
  Future<NotificationPageResult> list({String? cursor, int limit = 20});

  Future<({AppNotification item, int unreadCount})> markRead(String id);

  Future<int> markAllRead();
  Future<int> hide(List<String> ids);
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this.api);

  final ApiClient api;

  @override
  Future<NotificationPageResult> list({String? cursor, int limit = 20}) async {
    final safeLimit = limit.clamp(1, 50);
    final queryParams = <String, String>{'limit': '$safeLimit'};
    final trimmedCursor = cursor?.trim();
    if (trimmedCursor != null && trimmedCursor.isNotEmpty) {
      queryParams['cursor'] = trimmedCursor;
    }
    final query = Uri(queryParameters: queryParams).query;
    final res = await api.request('GET', '/notifications?$query');
    return NotificationPageResult.fromJson(res);
  }

  @override
  Future<({AppNotification item, int unreadCount})> markRead(String id) async {
    final encodedId = Uri.encodeComponent(id);
    final res = await api.request('PATCH', '/notifications/$encodedId/read');
    final rawItem = res['item'];
    if (rawItem is! Map) {
      throw ApiFailure(
        AppLocalizations.current.tr('notifications.errors.invalidResponse'),
        code: 'NOTIFICATION_RESPONSE_INVALID',
      );
    }
    final item = AppNotification.fromJson(Map<String, dynamic>.from(rawItem));
    final unreadCount = (res['unreadCount'] as num?)?.toInt() ?? 0;
    return (item: item, unreadCount: unreadCount < 0 ? 0 : unreadCount);
  }

  @override
  Future<int> markAllRead() async {
    final res = await api.request('POST', '/notifications/read-all');
    final unreadCount = (res['unreadCount'] as num?)?.toInt() ?? 0;
    return unreadCount < 0 ? 0 : unreadCount;
  }

  @override
  Future<int> hide(List<String> ids) async {
    final res = await api.request(
      'POST',
      '/notifications/hide',
      data: {'ids': ids},
    );
    return (res['unreadCount'] as num?)?.toInt() ?? 0;
  }
}

class PreviewNotificationRepository implements NotificationRepository {
  PreviewNotificationRepository({
    List<AppNotification>? initialItems,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    final now = _clock();
    _items = List<AppNotification>.from(
      initialItems ?? _defaultPreviewItems(now),
    );
  }

  final DateTime Function() _clock;
  final _hiddenIds = <String>{};
  late final List<AppNotification> _items;

  static List<AppNotification> _defaultPreviewItems(DateTime now) {
    final l10n = AppLocalizations.current;
    return [
      AppNotification(
        id: 'preview-daily-plan',
        type: AppNotificationType.dailyPlanReady,
        title: l10n.tr('notifications.preview.dailyPlanTitle'),
        body: l10n.tr('notifications.preview.dailyPlanBody'),
        targetType: AppNotificationTargetType.dailyPlan,
        targetPayload: const {'preview': true},
        createdAt: now.subtract(const Duration(minutes: 15)),
      ),
      AppNotification(
        id: 'preview-vocab-due',
        type: AppNotificationType.vocabularyReviewDue,
        title: l10n.tr('notifications.preview.vocabDueTitle'),
        body: l10n.tr('notifications.preview.vocabDueBody'),
        targetType: AppNotificationTargetType.vocabularyReview,
        targetPayload: const {'preview': true, 'needsReviewCount': 5},
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: 'preview-daily-goal',
        type: AppNotificationType.dailyGoalMet,
        title: l10n.tr('notifications.preview.dailyGoalTitle'),
        body: l10n.tr('notifications.preview.dailyGoalBody'),
        targetType: AppNotificationTargetType.dailyPlan,
        targetPayload: const {'preview': true},
        readAt: now.subtract(const Duration(hours: 20)),
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  int get _unreadCount => _items
      .where((item) => item.isUnread && !_hiddenIds.contains(item.id))
      .length;

  @override
  Future<NotificationPageResult> list({String? cursor, int limit = 20}) async {
    final safeLimit = limit.clamp(1, 50);
    var startIndex = 0;
    if (cursor != null && cursor.isNotEmpty) {
      final parsed = int.tryParse(cursor);
      if (parsed != null && parsed >= 0) {
        startIndex = parsed;
      }
    }
    if (startIndex >= _items.length) {
      return NotificationPageResult(
        items: const <AppNotification>[],
        nextCursor: null,
        unreadCount: _unreadCount,
      );
    }
    final slice = <AppNotification>[];
    var endIndex = startIndex;
    while (endIndex < _items.length) {
      final item = _items[endIndex];
      if (!_hiddenIds.contains(item.id)) {
        if (slice.length == safeLimit) break;
        slice.add(item);
      }
      endIndex++;
    }
    final nextCursor = endIndex < _items.length ? '$endIndex' : null;
    return NotificationPageResult(
      items: List<AppNotification>.unmodifiable(slice),
      nextCursor: nextCursor,
      unreadCount: _unreadCount,
    );
  }

  @override
  Future<({AppNotification item, int unreadCount})> markRead(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1 || _hiddenIds.contains(id)) {
      throw ApiFailure(
        AppLocalizations.current.tr('notifications.errors.notFound'),
        code: 'NOTIFICATION_NOT_FOUND',
        status: 404,
      );
    }
    final current = _items[index];
    final updated = current.isUnread
        ? current.copyWith(readAt: _clock())
        : current;
    _items[index] = updated;
    return (item: updated, unreadCount: _unreadCount);
  }

  @override
  Future<int> markAllRead() async {
    final now = _clock();
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].isUnread) {
        _items[i] = _items[i].copyWith(readAt: now);
      }
    }
    return 0;
  }

  @override
  Future<int> hide(List<String> ids) async {
    _hiddenIds.addAll(ids);
    return _unreadCount;
  }
}
