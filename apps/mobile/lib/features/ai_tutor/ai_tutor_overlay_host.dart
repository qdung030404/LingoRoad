import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../dictionary/dictionary_floating_bubble.dart';
import '../dictionary/offline_dictionary_controller.dart';
import 'ai_tutor_controller.dart';
import 'ai_tutor_floating_bubble.dart';
part 'ai_tutor_overlay_widgets.dart';

typedef AiTutorScreenContext = ({
  String screenLabel,
  String promptSuggestion,
});

@immutable
class AiTutorSurfacePolicy {
  const AiTutorSurfacePolicy({
    this.visible = true,
    this.bottomClearance = 96.0,
    this.screenContext,
  });

  final bool visible;
  final double bottomClearance;
  final AiTutorScreenContext? screenContext;

  static const AiTutorSurfacePolicy hidden = AiTutorSurfacePolicy(
    visible: false,
  );
  static const AiTutorSurfacePolicy rootDefault = AiTutorSurfacePolicy(
    visible: true,
    bottomClearance: 96.0,
  );
  static const AiTutorSurfacePolicy compactDefault = AiTutorSurfacePolicy(
    visible: true,
    bottomClearance: 24.0,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AiTutorSurfacePolicy &&
          visible == other.visible &&
          bottomClearance == other.bottomClearance &&
          screenContext == other.screenContext;

  @override
  int get hashCode => Object.hash(visible, bottomClearance, screenContext);
}

@immutable
class AiTutorBubbleBinding {
  const AiTutorBubbleBinding({
    required this.controller,
    required this.onOpenSheet,
    required this.onHideBubble,
    this.hasUnreadUpdate = false,
  });

  final AiTutorController controller;
  final void Function(
    BuildContext navigatorContext,
    AiTutorScreenContext? screenContext,
  ) onOpenSheet;
  final void Function(
    BuildContext navigatorContext, {
    required bool isAtRootTab,
    required double bottomClearance,
  }) onHideBubble;
  final bool hasUnreadUpdate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AiTutorBubbleBinding &&
          identical(controller, other.controller) &&
          hasUnreadUpdate == other.hasUnreadUpdate &&
          onOpenSheet == other.onOpenSheet &&
          onHideBubble == other.onHideBubble;

  @override
  int get hashCode =>
      Object.hash(controller, hasUnreadUpdate, onOpenSheet, onHideBubble);
}

@immutable
class DictionaryBubbleBinding {
  const DictionaryBubbleBinding({
    required this.controller,
    required this.onOpenSheet,
    required this.onHideBubble,
  });

  final OfflineDictionaryController controller;
  final void Function(BuildContext navigatorContext) onOpenSheet;
  final void Function(
    BuildContext navigatorContext, {
    required bool isAtRootTab,
    required double bottomClearance,
  }) onHideBubble;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DictionaryBubbleBinding &&
          identical(controller, other.controller) &&
          onOpenSheet == other.onOpenSheet &&
          onHideBubble == other.onHideBubble;

  @override
  int get hashCode => Object.hash(controller, onOpenSheet, onHideBubble);
}

class AiTutorRouteObserver extends NavigatorObserver {
  final List<PageRoute<dynamic>> _pageRoutes = <PageRoute<dynamic>>[];
  final Set<Route<dynamic>> _popupRoutes = <Route<dynamic>>{};

  VoidCallback? _onChanged;
  void Function(Route<dynamic> route)? _onRouteRemoved;

  List<PageRoute<dynamic>> get pageRoutes =>
      List<PageRoute<dynamic>>.unmodifiable(_pageRoutes);

  PageRoute<dynamic>? get topPageRoute =>
      _pageRoutes.isEmpty ? null : _pageRoutes.last;

  int get popupCount => _popupRoutes.length;
  bool get hasOpenPopup => _popupRoutes.isNotEmpty;
  bool get isAtRootTab => _pageRoutes.length <= 1;

  static bool _isPopupRoute(Route<dynamic> route) =>
      route is PopupRoute<dynamic> ||
      (route is ModalRoute<dynamic> && route is! PageRoute<dynamic>);

  void _attach({
    required VoidCallback onChanged,
    required void Function(Route<dynamic> route) onRouteRemoved,
  }) {
    _onChanged = onChanged;
    _onRouteRemoved = onRouteRemoved;
  }

  void _detach(VoidCallback onChanged) {
    if (_onChanged == onChanged) {
      _onChanged = null;
      _onRouteRemoved = null;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    var changed = false;
    if (route is PageRoute<dynamic> && !_pageRoutes.contains(route)) {
      _pageRoutes.add(route);
      changed = true;
    } else if (_isPopupRoute(route) && _popupRoutes.add(route)) {
      changed = true;
    }
    if (changed) _onChanged?.call();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    final removedPage = _pageRoutes.remove(route);
    final removedPopup = _popupRoutes.remove(route);
    _onRouteRemoved?.call(route);
    if (removedPage || removedPopup) {
      _onChanged?.call();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    final removedPage = _pageRoutes.remove(route);
    final removedPopup = _popupRoutes.remove(route);
    _onRouteRemoved?.call(route);
    if (removedPage || removedPopup) {
      _onChanged?.call();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    var changed = false;
    if (oldRoute != null) {
      if (oldRoute is PageRoute<dynamic>) {
        final pageIdx = _pageRoutes.indexOf(oldRoute);
        if (pageIdx >= 0) {
          if (newRoute is PageRoute<dynamic>) {
            _pageRoutes[pageIdx] = newRoute;
          } else {
            _pageRoutes.removeAt(pageIdx);
          }
          changed = true;
        } else if (newRoute is PageRoute<dynamic> &&
            !_pageRoutes.contains(newRoute)) {
          _pageRoutes.add(newRoute);
          changed = true;
        }
      } else if (newRoute is PageRoute<dynamic> &&
          !_pageRoutes.contains(newRoute)) {
        _pageRoutes.add(newRoute);
        changed = true;
      }
      if (_popupRoutes.remove(oldRoute)) {
        changed = true;
      }
      _onRouteRemoved?.call(oldRoute);
    } else if (newRoute is PageRoute<dynamic> &&
        !_pageRoutes.contains(newRoute)) {
      _pageRoutes.add(newRoute);
      changed = true;
    }
    if (newRoute != null &&
        _isPopupRoute(newRoute) &&
        _popupRoutes.add(newRoute)) {
      changed = true;
    }
    if (changed) _onChanged?.call();
  }
}

class AiTutorOverlayController extends ChangeNotifier {
  AiTutorOverlayController({
    required this.navigatorKey,
    required this.routeObserver,
  }) {
    routeObserver._attach(
      onChanged: _handleRouteStackChanged,
      onRouteRemoved: _handleRouteRemoved,
    );
  }

  static const Set<String> defaultHiddenRouteNames = <String>{
    'AiTutorReadAloudPage',
    'PlacementHome',
    'placement-home',
    'QuestionPage',
    'LevelUpHubPage',
    'LevelUpMcqStagePage',
    'LevelUpWritingStagePage',
    'LevelUpSpeakingStagePage',
    'LevelUpResultPage',
    'VocabularyReviewPage',
    '_VocabularyReviewLauncherPage',
    'SrsReviewPage',
    'WritingTaskPage',
    '_DeferredWritingTaskPage',
    'ChangePasswordPage',
    'VoiceConversationPage',
  };

  static const Set<String> dictionaryHiddenRouteNames = <String>{
    'AiTutorReadAloudPage',
    'PlacementHome',
    'placement-home',
    'QuestionPage',
    'LevelUpHubPage',
    'LevelUpMcqStagePage',
    'LevelUpWritingStagePage',
    'LevelUpSpeakingStagePage',
    'LevelUpResultPage',
    'VocabularyReviewPage',
    '_VocabularyReviewLauncherPage',
    'SrsReviewPage',
    'ChangePasswordPage',
    'VoiceConversationPage',
  };

  static const Set<String> defaultCompactClearanceRouteNames = <String>{
    'ProfilePage',
    'ProfileSettingsPage',
    'LearningGoalsEditPage',
    'DailyPlanPage',
    'LearningHistoryPage',
    'SpeakingHistoryPage',
    'SpeakingHistoryDetail',
    'VocabularyHistoryPage',
    'VocabularyBatchAddPage',
    'VoiceConversationsPage',
    'ConversationHistoryDetail',
    'ConversationResultPage',
    'SpeakingModesPage',
    'RoleplayCataloguePage',
    'WritingPracticePage',
    'WritingReviewPage',
    'NotificationsPage',
  };

  static const Duration scrollEdgePeekIdleDuration = Duration(
    milliseconds: 450,
  );

  final GlobalKey<NavigatorState> navigatorKey;
  final AiTutorRouteObserver routeObserver;

  final List<({Object token, AiTutorBubbleBinding binding})> _bindings =
      <({Object token, AiTutorBubbleBinding binding})>[];
  final List<({Object token, DictionaryBubbleBinding binding})>
  _dictionaryBindings = <({Object token, DictionaryBubbleBinding binding})>[];
  final Map<Route<dynamic>, List<({Object token, AiTutorSurfacePolicy policy})>>
  _routePolicies =
      <Route<dynamic>, List<({Object token, AiTutorSurfacePolicy policy})>>{};

  Timer? _scrollIdleTimer;
  bool _isScrolling = false;
  bool _notifyScheduled = false;
  bool _disposed = false;

  bool get isScrolling => _isScrolling;
  AiTutorBubbleBinding? get activeBinding =>
      _bindings.isEmpty ? null : _bindings.last.binding;
  DictionaryBubbleBinding? get activeDictionaryBinding =>
      _dictionaryBindings.isEmpty ? null : _dictionaryBindings.last.binding;

  static AiTutorSurfacePolicy fallbackPolicyForRouteName(String routeName) {
    if (defaultHiddenRouteNames.contains(routeName)) {
      return AiTutorSurfacePolicy.hidden;
    }
    if (defaultCompactClearanceRouteNames.contains(routeName)) {
      return AiTutorSurfacePolicy.compactDefault;
    }
    return AiTutorSurfacePolicy.rootDefault;
  }

  static AiTutorSurfacePolicy fallbackDictionaryPolicyForRouteName(
    String routeName,
  ) {
    if (dictionaryHiddenRouteNames.contains(routeName)) {
      return AiTutorSurfacePolicy.hidden;
    }
    if (defaultCompactClearanceRouteNames.contains(routeName) ||
        routeName == 'WritingTaskPage' ||
        routeName == '_DeferredWritingTaskPage') {
      return AiTutorSurfacePolicy.compactDefault;
    }
    return AiTutorSurfacePolicy.rootDefault;
  }

  AiTutorSurfacePolicy resolveCurrentPolicy() {
    final pages = routeObserver._pageRoutes;
    if (pages.isEmpty) {
      return AiTutorSurfacePolicy.rootDefault;
    }
    return _resolvePolicyAt(pages, pages.length - 1);
  }

  AiTutorSurfacePolicy resolveDictionaryPolicy() {
    final pages = routeObserver._pageRoutes;
    if (pages.isEmpty) {
      return AiTutorSurfacePolicy.rootDefault;
    }
    return _resolveDictionaryPolicyAt(pages, pages.length - 1);
  }

  AiTutorSurfacePolicy _resolvePolicyAt(
    List<PageRoute<dynamic>> pages,
    int index,
  ) {
    final route = pages[index];
    final entries = _routePolicies[route];
    if (entries != null && entries.isNotEmpty) {
      return entries.last.policy;
    }
    final routeName = route.settings.name;
    if (routeName != null && routeName.isNotEmpty) {
      return fallbackPolicyForRouteName(routeName);
    }
    if (index > 0) {
      final parentPolicy = _resolvePolicyAt(pages, index - 1);
      if (!parentPolicy.visible) {
        return AiTutorSurfacePolicy.hidden;
      }
    }
    return AiTutorSurfacePolicy.rootDefault;
  }

  AiTutorSurfacePolicy _resolveDictionaryPolicyAt(
    List<PageRoute<dynamic>> pages,
    int index,
  ) {
    final route = pages[index];
    final entries = _routePolicies[route];
    if (entries != null && entries.isNotEmpty) {
      return entries.last.policy;
    }
    final routeName = route.settings.name;
    if (routeName != null && routeName.isNotEmpty) {
      return fallbackDictionaryPolicyForRouteName(routeName);
    }
    if (index > 0) {
      final parentPolicy = _resolveDictionaryPolicyAt(pages, index - 1);
      if (!parentPolicy.visible) {
        return AiTutorSurfacePolicy.hidden;
      }
    }
    return AiTutorSurfacePolicy.rootDefault;
  }

  void setBinding(Object token, AiTutorBubbleBinding? binding) {
    if (_disposed) return;
    final idx = _bindings.indexWhere((e) => identical(e.token, token));
    if (binding == null) {
      if (idx < 0) return;
      _bindings.removeAt(idx);
      _resetScrollState(notify: false);
      _notifySafely();
      return;
    }
    if (idx >= 0) {
      if (_bindings[idx].binding == binding) return;
      _bindings[idx] = (token: token, binding: binding);
    } else {
      _bindings.add((token: token, binding: binding));
    }
    _notifySafely();
  }

  void setDictionaryBinding(Object token, DictionaryBubbleBinding? binding) {
    if (_disposed) return;
    final idx = _dictionaryBindings.indexWhere(
      (e) => identical(e.token, token),
    );
    if (binding == null) {
      if (idx < 0) return;
      _dictionaryBindings.removeAt(idx);
      _resetScrollState(notify: false);
      _notifySafely();
      return;
    }
    if (idx >= 0) {
      if (_dictionaryBindings[idx].binding == binding) return;
      _dictionaryBindings[idx] = (token: token, binding: binding);
    } else {
      _dictionaryBindings.add((token: token, binding: binding));
    }
    _notifySafely();
  }

  void registerRoutePolicy(
    Route<dynamic> route,
    Object token,
    AiTutorSurfacePolicy policy,
  ) {
    if (_disposed) return;
    final list = _routePolicies.putIfAbsent(
      route,
      () => <({Object token, AiTutorSurfacePolicy policy})>[],
    );
    final idx = list.indexWhere((e) => identical(e.token, token));
    if (idx >= 0) {
      if (list[idx].policy == policy) return;
      list[idx] = (token: token, policy: policy);
    } else {
      list.add((token: token, policy: policy));
    }
    if (identical(route, routeObserver.topPageRoute)) {
      _notifySafely();
    }
  }

  void unregisterRoutePolicy(Route<dynamic> route, Object token) {
    if (_disposed) return;
    final list = _routePolicies[route];
    if (list == null) return;
    final beforeLen = list.length;
    list.removeWhere((e) => identical(e.token, token));
    if (list.isEmpty) {
      _routePolicies.remove(route);
    }
    if (list.length != beforeLen &&
        identical(route, routeObserver.topPageRoute)) {
      _notifySafely();
    }
  }

  void handleScrollNotification(ScrollNotification notification) {
    if (_disposed) return;
    final aiBinding = activeBinding;
    final dictBinding = activeDictionaryBinding;
    final aiActive = aiBinding != null && aiBinding.controller.bubbleEnabled;
    final dictActive =
        dictBinding != null &&
        dictBinding.controller.isInstalled &&
        dictBinding.controller.bubbleEnabled;
    if ((!aiActive && !dictActive) || routeObserver.hasOpenPopup) {
      return;
    }
    if (notification.metrics is PageMetrics &&
        notification.metrics.axis == Axis.horizontal) {
      return;
    }
    if (notification is ScrollStartNotification ||
        notification is ScrollUpdateNotification) {
      final anyVisible =
          (aiActive && resolveCurrentPolicy().visible) ||
          (dictActive && resolveDictionaryPolicy().visible);
      if (!anyVisible) return;
      if (!_isScrolling) {
        _isScrolling = true;
        _notifySafely();
      }
      _scrollIdleTimer?.cancel();
      _scrollIdleTimer = Timer(scrollEdgePeekIdleDuration, () {
        _scrollIdleTimer = null;
        if (_disposed || !_isScrolling) return;
        _isScrolling = false;
        _notifySafely();
      });
    }
  }

  void _handleRouteRemoved(Route<dynamic> route) {
    _routePolicies.remove(route);
  }

  void _handleRouteStackChanged() {
    _resetScrollState(notify: false);
    _notifySafely();
  }

  void _resetScrollState({required bool notify}) {
    _scrollIdleTimer?.cancel();
    _scrollIdleTimer = null;
    if (_isScrolling) {
      _isScrolling = false;
      if (notify) _notifySafely();
    }
  }

  void _notifySafely() {
    if (_disposed) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.persistentCallbacks) {
      notifyListeners();
      return;
    }
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyScheduled = false;
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _scrollIdleTimer?.cancel();
    _scrollIdleTimer = null;
    routeObserver._detach(_handleRouteStackChanged);
    _bindings.clear();
    _dictionaryBindings.clear();
    _routePolicies.clear();
    super.dispose();
  }
}
