import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_floating_bubble.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_overlay_host.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/learning/preview_navigation_bar.dart';
import 'package:mobile/features/level_up/level_up_controller.dart';
import 'package:mobile/features/level_up/level_up_repository.dart';
import 'package:mobile/features/level_up/level_up_writing_stage_page.dart';
import 'package:mobile/shared/app_feedback.dart';
import 'package:mobile/shared/contextual_lookup_text.dart';
import 'package:mobile/shared/figma_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAiTutorRepository implements AiTutorRepository {
  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      const TutorSuggestionsResult(
        currentCefr: 'A2',
        remainingDailyQuota: 18,
        dailyLimit: 20,
        suggestions: [
          TutorSuggestion(
            id: 'review_yesterday',
            label: 'Ôn bài hôm qua',
            prompt: 'Kiểm tra bài hôm qua',
            quickAction: 'REVIEW_YESTERDAY',
          ),
        ],
      );

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async => const TutorChatResult(
    status: 'ok',
    replyVi: 'Phản hồi thử nghiệm từ Lingo.',
    remainingDailyQuota: 17,
  );

  @override
  Future<Map<String, dynamic>> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => const {'overall': 85, 'accuracy': 86, 'fluency': 84};
}

class _FakeLevelUpRepository extends Fake implements LevelUpRepository {}

class _OverlayTestHarness extends StatelessWidget {
  const _OverlayTestHarness({
    required this.tutorController,
    required this.navigatorKey,
    required this.routeObserver,
    required this.homeBuilder,
    this.keyboardInset = 0,
    this.hasUnreadUpdate = false,
  });

  final AiTutorController tutorController;
  final GlobalKey<NavigatorState> navigatorKey;
  final AiTutorRouteObserver routeObserver;
  final WidgetBuilder homeBuilder;
  final double keyboardInset;
  final bool hasUnreadUpdate;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Builder(
        builder: (appContext) => MediaQuery(
          data: MediaQuery.of(appContext).copyWith(
            size: const Size(400, 800),
            viewInsets: EdgeInsets.only(bottom: keyboardInset),
          ),
          child: LookupScopeHost(
            child: AiTutorOverlayHost(
              navigatorKey: navigatorKey,
              routeObserver: routeObserver,
              child: _BindingRegistrar(
                tutorController: tutorController,
                hasUnreadUpdate: hasUnreadUpdate,
                onOpenSheet: (navContext, screenContext) => unawaited(
                  showAiTutorSheet(
                    context: navContext,
                    controller: tutorController,
                    vocabularyController: null,
                    screenContext: screenContext,
                  ),
                ),
                child: NavigatorPopHandler<void>(
                  onPopWithResult: (_) =>
                      navigatorKey.currentState?.maybePop(),
                  child: Navigator(
                    key: navigatorKey,
                    observers: [routeObserver],
                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                      settings: const RouteSettings(name: 'learning-home'),
                      builder: (routeCtx) => LookupScope(
                        enabled: true,
                        tutor: tutorController,
                        child: AiTutorScreenPolicy(
                          visible: true,
                          bottomClearance: 96,
                          child: homeBuilder(routeCtx),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BindingRegistrar extends StatefulWidget {
  const _BindingRegistrar({
    required this.tutorController,
    required this.hasUnreadUpdate,
    required this.onOpenSheet,
    required this.child,
  });

  final AiTutorController tutorController;
  final bool hasUnreadUpdate;
  final void Function(BuildContext, AiTutorScreenContext?) onOpenSheet;
  final Widget child;

  @override
  State<_BindingRegistrar> createState() => _BindingRegistrarState();
}

class _BindingRegistrarState extends State<_BindingRegistrar> {
  final Object _token = Object();
  AiTutorOverlayController? _host;

  void _sync() {
    _host?.setBinding(
      _token,
      AiTutorBubbleBinding(
        controller: widget.tutorController,
        hasUnreadUpdate: widget.hasUnreadUpdate,
        onOpenSheet: widget.onOpenSheet,
        onHideBubble: (navCtx, {required isAtRootTab, required bottomClearance}) {
          unawaited(widget.tutorController.setBubbleEnabled(false));
          showAppFeedback(
            navCtx,
            'Đã ẩn Trợ lý LingoRoad',
            bottomInset: isAtRootTab
                ? PreviewNavigationBar.feedbackInsetOf(navCtx)
                : 0.0,
            actionLabel: 'Hoàn tác',
            onAction: () =>
                unawaited(widget.tutorController.setBubbleEnabled(true)),
          );
        },
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _host = AiTutorOverlayHost.maybeControllerOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant _BindingRegistrar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _host?.setBinding(_token, null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _MockGrammarSubPage extends StatelessWidget {
  const _MockGrammarSubPage();
  @override
  Widget build(BuildContext context) => AiTutorScreenPolicy(
    visible: true,
    bottomClearance: 76,
    screenContext: (
      screenLabel: 'Ngữ pháp · Thì hiện tại đơn',
      promptSuggestion:
          'Giải thích nhanh chủ điểm Thì hiện tại đơn kèm ví dụ dễ nhớ',
    ),
    child: Scaffold(
      appBar: AppBar(title: const Text('Chi tiết Ngữ pháp')),
      body: ListView.builder(
        itemCount: 30,
        itemBuilder: (_, i) => ListTile(title: Text('Mục ngữ pháp $i')),
      ),
    ),
  );
}

class _MockWritingTaskPage extends StatelessWidget {
  const _MockWritingTaskPage();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Làm bài viết')),
    body: Center(
      child: ElevatedButton(
        onPressed: () => previewPush<void>(
          context,
          AiTutorScreenPolicy(
            visible: true,
            bottomClearance: 144,
            screenContext: (
              screenLabel: 'Kết quả bài viết',
              promptSuggestion:
                  'Hướng dẫn mình cách sửa các lỗi chính trong bài viết vừa nộp',
            ),
            child: Scaffold(appBar: AppBar(title: const Text('Kết quả bài viết'))),
          ),
          routeName: 'WritingEvaluationResultPage',
        ),
        child: const Text('Xem kết quả viết'),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<AiTutorController> createController([String id = 'acc-overlay']) async {
    final ctrl = AiTutorController(
      repository: _FakeAiTutorRepository(),
      accountId: id,
      isCurrent: () => true,
    );
    await ctrl.initialize();
    return ctrl;
  }

  testWidgets(
    'Bubble uses official app logo avatar, persists across previewPush sub-pages, and respects topPageRoute policy',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = await createController();
      final navKey = GlobalKey<NavigatorState>();
      final observer = AiTutorRouteObserver();
      late StateSetter rebuildRoot;

      await tester.pumpWidget(
        _OverlayTestHarness(
          tutorController: ctrl,
          navigatorKey: navKey,
          routeObserver: observer,
          hasUnreadUpdate: true,
          homeBuilder: (_) => StatefulBuilder(
            builder: (ctx, setRootState) {
              rebuildRoot = setRootState;
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton(
                        onPressed: () =>
                            previewPush<void>(ctx, const _MockGrammarSubPage()),
                        child: const Text('Mở Ngữ pháp'),
                      ),
                      ElevatedButton(
                        onPressed: () => previewPush<void>(
                          ctx,
                          Scaffold(
                            appBar: AppBar(title: const Text('Hồ sơ học viên')),
                          ),
                          routeName: 'ProfilePage',
                        ),
                        child: const Text('Mở Hồ sơ'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bubbleFinder = find.byKey(const Key('aiTutorBubble'));
      expect(bubbleFinder, findsOneWidget);
      expect(find.byKey(const Key('aiTutorUnreadBadge')), findsOneWidget);
      expect(
        find.descendant(
          of: bubbleFinder,
          matching: find.byWidgetPredicate(
            (w) => w is FigmaAsset && w.asset == 'brand/logo',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.getRect(bubbleFinder).bottom, closeTo(800 - 96, 0.5));

      await tester.tap(find.text('Mở Ngữ pháp'));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết Ngữ pháp'), findsOneWidget);
      expect(bubbleFinder, findsOneWidget);
      expect(tester.getRect(bubbleFinder).bottom, closeTo(800 - 76, 0.5));

      // Background root rebuild must not overwrite topPageRoute policy
      rebuildRoot(() {});
      await tester.pumpAndSettle();
      expect(tester.getRect(bubbleFinder).bottom, closeTo(800 - 76, 0.5));

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.getRect(bubbleFinder).bottom, closeTo(800 - 96, 0.5));

      await tester.tap(find.text('Mở Hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('Hồ sơ học viên'), findsOneWidget);
      expect(bubbleFinder, findsOneWidget);
      expect(tester.getRect(bubbleFinder).bottom, closeTo(800 - 24, 0.5));
    },
  );

  testWidgets(
    'Bubble auto-hides on LevelUp (with LookupScope.disabled), AiTutorReadAloudPage, WritingTaskPage, and restores on pop',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = await createController('acc-exam');
      final navKey = GlobalKey<NavigatorState>();
      final observer = AiTutorRouteObserver();
      final levelUpCtrl = LevelUpController(repository: _FakeLevelUpRepository());

      await tester.pumpWidget(
        _OverlayTestHarness(
          tutorController: ctrl,
          navigatorKey: navKey,
          routeObserver: observer,
          homeBuilder: (ctx) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: () => previewPush<void>(
                      ctx,
                      Scaffold(
                        appBar: AppBar(title: const Text('Luyện nói Đọc to')),
                      ),
                      routeName: 'AiTutorReadAloudPage',
                    ),
                    child: const Text('Mở Đọc to'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => LevelUpWritingStagePage(
                          controller: levelUpCtrl,
                          sessionId: 'sess-1',
                        ),
                      ),
                    ),
                    child: const Text('Mở Thi LevelUp'),
                  ),
                  ElevatedButton(
                    onPressed: () => previewPush<void>(
                      ctx,
                      const _MockWritingTaskPage(),
                      routeName: 'WritingTaskPage',
                    ),
                    child: const Text('Mở Bài Viết'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bubbleFinder = find.byKey(const Key('aiTutorBubble'));
      expect(bubbleFinder, findsOneWidget);

      await tester.tap(find.text('Mở Đọc to'));
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsNothing);

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);

      await tester.tap(find.text('Mở Thi LevelUp'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Đánh giá Writing'), findsOneWidget);
      expect(bubbleFinder, findsNothing);
      final examTitleCtx = tester.element(find.text('Đánh giá Writing'));
      expect(LookupScope.maybeOf(examTitleCtx)?.enabled, isFalse);

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);

      await tester.tap(find.text('Mở Bài Viết'));
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsNothing);

      await tester.tap(find.text('Xem kết quả viết'));
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);
      expect(tester.getRect(bubbleFinder).bottom, closeTo(800 - 144, 0.5));

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsNothing);

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);
    },
  );

  testWidgets(
    'Bubble hides during ModalBottomSheet, AlertDialog, and keyboard open, and Android Back closes AiTutorSheet without popping sub-page',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = await createController('acc-popups');
      final navKey = GlobalKey<NavigatorState>();
      final observer = AiTutorRouteObserver();
      var keyboardInset = 0.0;
      late StateSetter updateKeyboard;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (_, setOuterState) {
            updateKeyboard = setOuterState;
            return _OverlayTestHarness(
              tutorController: ctrl,
              navigatorKey: navKey,
              routeObserver: observer,
              keyboardInset: keyboardInset,
              homeBuilder: (rootCtx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => previewPush<void>(
                      rootCtx,
                      Builder(
                        builder: (subCtx) => AiTutorScreenPolicy(
                          visible: true,
                          bottomClearance: 76,
                          screenContext: (
                            screenLabel: 'Ngữ pháp · Câu điều kiện',
                            promptSuggestion: 'Giải thích câu điều kiện loại 1',
                          ),
                          child: Scaffold(
                            appBar: AppBar(title: const Text('Trang Bài Học Con')),
                            body: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ElevatedButton(
                                  onPressed: () => showModalBottomSheet<void>(
                                    context: subCtx,
                                    useRootNavigator: false,
                                    builder: (_) => const SizedBox(
                                      height: 160,
                                      child: Center(child: Text('Sheet Phụ')),
                                    ),
                                  ),
                                  child: const Text('Mở BottomSheet'),
                                ),
                                ElevatedButton(
                                  onPressed: () => showDialog<void>(
                                    context: subCtx,
                                    useRootNavigator: false,
                                    builder: (dCtx) => AlertDialog(
                                      title: const Text('Hộp Thoại'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(dCtx).pop(),
                                          child: const Text('Đóng hộp thoại'),
                                        ),
                                      ],
                                    ),
                                  ),
                                  child: const Text('Mở AlertDialog'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Vào Bài Học Con'),
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Vào Bài Học Con'));
      await tester.pumpAndSettle();
      final bubbleFinder = find.byKey(const Key('aiTutorBubble'));
      expect(find.text('Trang Bài Học Con'), findsOneWidget);
      expect(bubbleFinder, findsOneWidget);

      await tester.tap(find.text('Mở BottomSheet'));
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsNothing);
      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);

      await tester.tap(find.text('Mở AlertDialog'));
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsNothing);
      await tester.tap(find.text('Đóng hộp thoại'));
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);

      updateKeyboard(() => keyboardInset = 280);
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsNothing);

      updateKeyboard(() => keyboardInset = 0);
      await tester.pumpAndSettle();
      expect(bubbleFinder, findsOneWidget);

      await tester.tap(bubbleFinder);
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý LingoRoad'), findsOneWidget);
      expect(bubbleFinder, findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý LingoRoad'), findsNothing);
      expect(find.text('Trang Bài Học Con'), findsOneWidget);
      expect(bubbleFinder, findsOneWidget);
    },
  );

  testWidgets(
    'Scrolling sub-page activates Edge-Peek pill dock, restores after 450ms idle, supports horizontal fling and compact SnackBar on hide',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = await createController('acc-scroll');
      final navKey = GlobalKey<NavigatorState>();
      final observer = AiTutorRouteObserver();

      await tester.pumpWidget(
        _OverlayTestHarness(
          tutorController: ctrl,
          navigatorKey: navKey,
          routeObserver: observer,
          homeBuilder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () =>
                    previewPush<void>(ctx, const _MockGrammarSubPage()),
                child: const Text('Mở Ngữ pháp dài'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mở Ngữ pháp dài'));
      await tester.pumpAndSettle();

      final bubbleFinder = find.byKey(const Key('aiTutorBubble'));
      expect(find.byKey(const Key('aiTutorBubbleFull')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).width, AiTutorFloatingBubble.bubbleSize);
      expect(tester.getRect(bubbleFinder).right, closeTo(400 - 16, 0.5));

      final gesture = await tester.startGesture(const Offset(200, 400));
      await gesture.moveBy(const Offset(0, -140));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('aiTutorBubbleEdgeDock')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).width, AiTutorFloatingBubble.edgeDockWidth);
      expect(tester.getRect(bubbleFinder).right, closeTo(400, 0.5));

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('aiTutorBubbleFull')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).width, AiTutorFloatingBubble.bubbleSize);
      expect(tester.getRect(bubbleFinder).right, closeTo(400 - 16, 0.5));

      await tester.fling(bubbleFinder, const Offset(-50, 0), 900);
      await tester.pumpAndSettle();
      expect(ctrl.isDockedRight, isFalse);
      expect(tester.getRect(bubbleFinder).left, closeTo(16, 0.5));

      final startCenter = tester.getCenter(bubbleFinder);
      final targetCenter = const Offset(200, 755);
      final stepDelta = (targetCenter - startCenter) / 8;
      final hideDrag = await tester.startGesture(startCenter);
      for (var i = 0; i < 8; i++) {
        await hideDrag.moveBy(stepDelta);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byKey(const Key('aiTutorHideZone')), findsOneWidget);
      final hideLabelFinder = find.text('Kéo vào đây để ẩn');
      expect(hideLabelFinder, findsOneWidget);
      // Must have a Material ancestor and TextDecoration.none (no yellow double underline).
      expect(
        find.ancestor(of: hideLabelFinder, matching: find.byType(Material)),
        findsAtLeastNWidgets(1),
      );
      expect(
        tester.widget<Text>(hideLabelFinder).style?.decoration,
        TextDecoration.none,
      );
      await hideDrag.up();
      await tester.pumpAndSettle();

      expect(ctrl.bubbleEnabled, isFalse);
      expect(bubbleFinder, findsNothing);
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect((snackBar.margin! as EdgeInsets).bottom, lessThan(40));
    },
  );

  testWidgets(
    'Dragging bubble to/beyond left or right edge parks it permanently, supports vertical edge slide, keeps parked across Sheet open/close, and unparks when pulled inward',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = await createController('acc-edge-park');
      final navKey = GlobalKey<NavigatorState>();
      final observer = AiTutorRouteObserver();

      await tester.pumpWidget(
        _OverlayTestHarness(
          tutorController: ctrl,
          navigatorKey: navKey,
          routeObserver: observer,
          homeBuilder: (_) => const Scaffold(
            body: Center(child: Text('Trang Chủ Học Tập')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bubbleFinder = find.byKey(const Key('aiTutorBubble'));
      expect(ctrl.isEdgeParked, isFalse);
      expect(find.byKey(const Key('aiTutorBubbleFull')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).right, closeTo(400 - 16, 0.5));

      // (a) Drag outward beyond right edge -> permanently parked on right edge
      await tester.drag(bubbleFinder, const Offset(80, 0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(ctrl.isEdgeParked, isTrue);
      expect(ctrl.isDockedRight, isTrue);
      expect(find.byKey(const Key('aiTutorBubbleEdgeDock')), findsOneWidget);
      expect(
        tester.getRect(bubbleFinder).width,
        AiTutorFloatingBubble.edgeDockWidth,
      );
      expect(tester.getRect(bubbleFinder).right, closeTo(400, 0.5));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('ai_tutor.edge_parked.acc-edge-park'), isTrue);
      final reloadedRight = await createController('acc-edge-park');
      expect(reloadedRight.isEdgeParked, isTrue);
      expect(reloadedRight.isDockedRight, isTrue);

      // Pull inward from right edge -> unparks back to full round bubble
      await tester.drag(bubbleFinder, const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(ctrl.isEdgeParked, isFalse);
      expect(find.byKey(const Key('aiTutorBubbleFull')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).right, closeTo(400 - 16, 0.5));

      // (a) Drag across and beyond left edge -> permanently parked on left edge
      await tester.drag(bubbleFinder, const Offset(-360, 0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(ctrl.isEdgeParked, isTrue);
      expect(ctrl.isDockedRight, isFalse);
      expect(find.byKey(const Key('aiTutorBubbleEdgeDock')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).left, closeTo(0, 0.5));
      expect(prefs.getBool('ai_tutor.edge_parked.acc-edge-park'), isTrue);
      expect(prefs.getBool('ai_tutor.docked_right.acc-edge-park'), isFalse);

      // (b) Slide vertically along the parked edge -> stays edge-parked at new height
      final topBeforeSlide = tester.getRect(bubbleFinder).top;
      await tester.drag(bubbleFinder, const Offset(0, -180));
      await tester.pumpAndSettle();

      expect(ctrl.isEdgeParked, isTrue);
      expect(ctrl.isDockedRight, isFalse);
      expect(find.byKey(const Key('aiTutorBubbleEdgeDock')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).left, closeTo(0, 0.5));
      expect(tester.getRect(bubbleFinder).top, lessThan(topBeforeSlide - 100));

      // (c) Tap parked edge tab -> opens AiTutorSheet; closing keeps edge-parked
      await tester.tap(bubbleFinder);
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý LingoRoad'), findsOneWidget);
      expect(ctrl.isEdgeParked, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý LingoRoad'), findsNothing);
      expect(ctrl.isEdgeParked, isTrue);
      expect(find.byKey(const Key('aiTutorBubbleEdgeDock')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).left, closeTo(0, 0.5));

      // (d) Drag inward from left edge -> unparks back to full round bubble at 16px
      await tester.drag(bubbleFinder, const Offset(110, 0));
      await tester.pumpAndSettle();
      expect(ctrl.isEdgeParked, isFalse);
      expect(ctrl.isDockedRight, isFalse);
      expect(find.byKey(const Key('aiTutorBubbleFull')), findsOneWidget);
      expect(tester.getRect(bubbleFinder).left, closeTo(16, 0.5));
      expect(prefs.getBool('ai_tutor.edge_parked.acc-edge-park'), isFalse);
    },
  );
}
