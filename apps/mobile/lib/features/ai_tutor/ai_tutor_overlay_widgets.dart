part of 'ai_tutor_overlay_host.dart';

class _InheritedAiTutorOverlay extends InheritedWidget {
  const _InheritedAiTutorOverlay({
    required this.controller,
    required super.child,
  });

  final AiTutorOverlayController controller;

  @override
  bool updateShouldNotify(_InheritedAiTutorOverlay oldWidget) =>
      !identical(controller, oldWidget.controller);
}

class AiTutorOverlayHost extends StatefulWidget {
  const AiTutorOverlayHost({
    super.key,
    required this.navigatorKey,
    required this.routeObserver,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final AiTutorRouteObserver routeObserver;
  final Widget child;

  static AiTutorOverlayController? maybeControllerOf(BuildContext context) =>
      context
          .getInheritedWidgetOfExactType<_InheritedAiTutorOverlay>()
          ?.controller;

  static BuildContext? maybeNavigatorContextOf(BuildContext context) =>
      maybeControllerOf(context)?.navigatorKey.currentContext;

  @override
  State<AiTutorOverlayHost> createState() => _AiTutorOverlayHostState();
}

class _AiTutorOverlayHostState extends State<AiTutorOverlayHost> {
  late AiTutorOverlayController _controller = AiTutorOverlayController(
    navigatorKey: widget.navigatorKey,
    routeObserver: widget.routeObserver,
  );

  @override
  void didUpdateWidget(covariant AiTutorOverlayHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.navigatorKey, widget.navigatorKey) ||
        !identical(oldWidget.routeObserver, widget.routeObserver)) {
      _controller.dispose();
      _controller = AiTutorOverlayController(
        navigatorKey: widget.navigatorKey,
        routeObserver: widget.routeObserver,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _InheritedAiTutorOverlay(
      controller: _controller,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              _controller.handleScrollNotification(notification);
              return false;
            },
            child: widget.child,
          ),
          _AiTutorOverlayBubbleLayer(hostController: _controller),
        ],
      ),
    );
  }
}

class _AiTutorOverlayBubbleLayer extends StatelessWidget {
  const _AiTutorOverlayBubbleLayer({required this.hostController});

  final AiTutorOverlayController hostController;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: hostController,
      builder: (context, _) {
        final aiBinding = hostController.activeBinding;
        final dictBinding = hostController.activeDictionaryBinding;
        final aiPolicy = hostController.resolveCurrentPolicy();
        final dictPolicy = hostController.resolveDictionaryPolicy();
        final showAiLayer = aiBinding != null && aiPolicy.visible;
        final showDictLayer = dictBinding != null && dictPolicy.visible;
        if (!showAiLayer && !showDictLayer) {
          return const SizedBox.shrink();
        }
        final baseVisible =
            !keyboardOpen && !hostController.routeObserver.hasOpenPopup;
        final listenables = <Listenable>[
          if (aiBinding != null) aiBinding.controller,
          if (dictBinding != null) dictBinding.controller,
        ];

        Widget buildSwitcher(Widget child) => AnimatedSwitcher(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          reverseDuration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            fit: StackFit.expand,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          ),
          transitionBuilder: (child, animation) => IgnorePointer(
            ignoring: animation.status == AnimationStatus.reverse,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: child,
        );

        return ListenableBuilder(
          listenable: Listenable.merge(listenables),
          builder: (context, _) {
            final aiVisible =
                showAiLayer &&
                baseVisible &&
                aiBinding.controller.bubbleEnabled;
            final dictVisible =
                showDictLayer &&
                baseVisible &&
                dictBinding.controller.isInstalled &&
                dictBinding.controller.bubbleEnabled;

            return Stack(
              fit: StackFit.expand,
              children: [
                if (showAiLayer)
                  buildSwitcher(
                    aiVisible
                        ? AiTutorFloatingBubble(
                            key: const ValueKey('aiTutorBubbleVisible'),
                            controller: aiBinding.controller,
                            isScrolling: hostController.isScrolling,
                            bottomClearance: aiPolicy.bottomClearance,
                            hasUnreadUpdate: aiBinding.hasUnreadUpdate,
                            onTap: () {
                              final navContext =
                                  hostController.navigatorKey.currentContext;
                              if (navContext == null) return;
                              aiBinding.onOpenSheet(
                                navContext,
                                aiPolicy.screenContext,
                              );
                            },
                            onHideWithFeedback: () {
                              final navContext =
                                  hostController.navigatorKey.currentContext;
                              if (navContext == null) return;
                              aiBinding.onHideBubble(
                                navContext,
                                isAtRootTab:
                                    hostController.routeObserver.isAtRootTab,
                                bottomClearance: aiPolicy.bottomClearance,
                              );
                            },
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('aiTutorBubbleHidden'),
                          ),
                  ),
                if (showDictLayer)
                  buildSwitcher(
                    dictVisible
                        ? DictionaryFloatingBubble(
                            key: const ValueKey(
                              'offlineDictionaryBubbleVisible',
                            ),
                            controller: dictBinding.controller,
                            isScrolling: hostController.isScrolling,
                            bottomClearance: dictPolicy.bottomClearance,
                            peerVisible: aiVisible,
                            peerDockedRight:
                                aiBinding?.controller.isDockedRight ?? true,
                            peerYFraction:
                                aiBinding?.controller.yFraction ?? 1.0,
                            onTap: () {
                              final navContext =
                                  hostController.navigatorKey.currentContext;
                              if (navContext == null) return;
                              dictBinding.onOpenSheet(navContext);
                            },
                            onHideWithFeedback: () {
                              final navContext =
                                  hostController.navigatorKey.currentContext;
                              if (navContext == null) return;
                              dictBinding.onHideBubble(
                                navContext,
                                isAtRootTab:
                                    hostController.routeObserver.isAtRootTab,
                                bottomClearance: dictPolicy.bottomClearance,
                              );
                            },
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('offlineDictionaryBubbleHidden'),
                          ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class AiTutorScreenPolicy extends StatefulWidget {
  const AiTutorScreenPolicy({
    super.key,
    this.visible = true,
    this.bottomClearance = 96.0,
    this.screenContext,
    required this.child,
  });

  final bool visible;
  final double bottomClearance;
  final AiTutorScreenContext? screenContext;
  final Widget child;

  @override
  State<AiTutorScreenPolicy> createState() => _AiTutorScreenPolicyState();
}

class _AiTutorScreenPolicyState extends State<AiTutorScreenPolicy> {
  final Object _token = Object();
  AiTutorOverlayController? _host;
  Route<dynamic>? _route;

  AiTutorSurfacePolicy get _policy => AiTutorSurfacePolicy(
    visible: widget.visible,
    bottomClearance: widget.bottomClearance,
    screenContext: widget.screenContext,
  );

  void _syncPolicy() {
    final host = _host;
    final route = _route;
    if (host == null || route == null) return;
    host.registerRoutePolicy(route, _token, _policy);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextHost = AiTutorOverlayHost.maybeControllerOf(context);
    final nextRoute = ModalRoute.of(context);
    if (!identical(_host, nextHost) || !identical(_route, nextRoute)) {
      if (_host != null && _route != null) {
        _host!.unregisterRoutePolicy(_route!, _token);
      }
      _host = nextHost;
      _route = nextRoute;
    }
    _syncPolicy();
  }

  @override
  void didUpdateWidget(covariant AiTutorScreenPolicy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible != widget.visible ||
        oldWidget.bottomClearance != widget.bottomClearance ||
        oldWidget.screenContext != widget.screenContext) {
      _syncPolicy();
    }
  }

  @override
  void dispose() {
    if (_host != null && _route != null) {
      _host!.unregisterRoutePolicy(_route!, _token);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
