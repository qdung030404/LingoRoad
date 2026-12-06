import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class SubTabSwipeController extends ValueNotifier<double> {
  SubTabSwipeController() : super(0);

  _SubTabSwipeHostState? _host;

  bool get isAttached => _host != null;

  void animateTo(int index) => _host?._animateToIndex(index);
}

class SubTabSwipeHost extends StatefulWidget {
  const SubTabSwipeHost({
    super.key,
    required this.controller,
    required this.index,
    required this.count,
    required this.onIndexChanged,
    required this.pageController,
    required this.page,
    required this.onCommitPage,
    required this.child,
  });

  final SubTabSwipeController controller;
  final int index;
  final int count;
  final ValueChanged<int> onIndexChanged;
  final PageController pageController;
  final int page;
  final ValueChanged<int> onCommitPage;
  final Widget child;

  @override
  State<SubTabSwipeHost> createState() => _SubTabSwipeHostState();
}

class _SubTabSwipeHostState extends State<SubTabSwipeHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  double? _startX;
  double _dragDx = 0;
  int _mode = 0; // 0 none, 1 inner, 2 outer
  bool _next = false;
  double _outerStart = 0;
  int _animToken = 0;

  bool get _reduce => MediaQuery.disableAnimationsOf(context);
  double get _width => context.size?.width ?? MediaQuery.sizeOf(context).width;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController.unbounded(vsync: this, value: 0)
      ..addListener(() => widget.controller.value = _anim.value);
    widget.controller._host = this;
  }

  @override
  void didUpdateWidget(covariant SubTabSwipeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller._host == this) {
        oldWidget.controller._host = null;
      }
      widget.controller._host = this;
      widget.controller.value = _anim.value;
    }
  }

  @override
  void dispose() {
    if (widget.controller._host == this) {
      widget.controller._host = null;
    }
    _anim.dispose();
    super.dispose();
  }

  void _animateToIndex(int target) {
    if (target < 0 || target >= widget.count || target == widget.index) return;
    _animToken++;
    final double dir = target > widget.index ? 1.0 : -1.0;
    widget.onIndexChanged(target);
    if (_reduce) {
      _anim.stop();
      _anim.value = 0;
      return;
    }
    _anim.value = dir;
    _anim.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onDragStart(DragStartDetails details) {
    _animToken++;
    _anim.stop();
    _startX = details.globalPosition.dx;
    _dragDx = 0;
    _mode = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_startX == null) return;
    _dragDx = details.globalPosition.dx - _startX!;
    if (_mode == 0) {
      if (_dragDx == 0) return;
      _next = _dragDx < 0;
      final bool hasInner = _next
          ? widget.index < widget.count - 1
          : widget.index > 0;
      if (hasInner) {
        _mode = 1;
      } else if (widget.pageController.hasClients) {
        _mode = 2;
        _outerStart = widget.pageController.position.pixels;
      } else {
        return;
      }
    }
    if (_mode == 1) {
      final double width = _width <= 0 ? 1 : _width;
      final double p = _dragDx / width;
      _anim.value = _next ? p.clamp(-1.0, 0.0) : p.clamp(0.0, 1.0);
    } else if (_mode == 2 && widget.pageController.hasClients) {
      final ScrollPosition pos = widget.pageController.position;
      final double w = pos.viewportDimension;
      final double dx = _next ? _dragDx.clamp(-w, 0.0) : _dragDx.clamp(0.0, w);
      widget.pageController.jumpTo(
        (_outerStart - dx).clamp(pos.minScrollExtent, pos.maxScrollExtent),
      );
    }
  }

  void _finish(double velocityDx) {
    final int mode = _mode;
    _mode = 0;
    _startX = null;
    final bool fling = velocityDx.abs() > 350 && (velocityDx < 0) == _next;
    if (mode == 1) {
      final int target = widget.index + (_next ? 1 : -1);
      final double moved = _next ? -_dragDx : _dragDx;
      final bool commit = moved > _width * 0.18 || fling;
      if (!commit) {
        if (_reduce) {
          _anim.value = 0;
        } else {
          _anim.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        }
        return;
      }
      if (_reduce) {
        widget.onIndexChanged(target);
        _anim.value = 0;
        return;
      }
      final int token = ++_animToken;
      final double outP = _next ? -1.0 : 1.0;
      final double remaining = (outP - _anim.value).abs();
      _anim
          .animateTo(
            outP,
            duration: Duration(milliseconds: (60 + 100 * remaining).round()),
            curve: Curves.easeIn,
          )
          .whenComplete(() {
            if (!mounted || token != _animToken) return;
            widget.onIndexChanged(target);
            _anim.value = -outP;
            _anim.animateTo(
              0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            );
          });
    } else if (mode == 2) {
      final PageController pc = widget.pageController;
      if (!pc.hasClients) return;
      final double moved = _next ? -_dragDx : _dragDx;
      if (moved > pc.position.viewportDimension * 0.25 || fling) {
        widget.onCommitPage(widget.page + (_next ? 1 : -1));
      } else {
        pc.animateToPage(
          widget.page,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: (details) =>
          _finish(details.velocity.pixelsPerSecond.dx),
      onHorizontalDragCancel: () => _finish(0),
      child: widget.child,
    );
  }
}

class SubTabSliverShift extends StatefulWidget {
  const SubTabSliverShift({
    super.key,
    required this.controller,
    required this.sliver,
  });

  final SubTabSwipeController controller;
  final Widget sliver;

  @override
  State<SubTabSliverShift> createState() => _SubTabSliverShiftState();
}

class _SubTabSliverShiftState extends State<SubTabSliverShift> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_repaintInk);
  }

  @override
  void didUpdateWidget(covariant SubTabSliverShift oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_repaintInk);
      widget.controller.addListener(_repaintInk);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_repaintInk);
    super.dispose();
  }

  void _repaintInk() {
    if (!mounted) return;
    Material.maybeOf(context)?.markNeedsPaint();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: widget.controller,
      child: widget.sliver,
      builder: (context, p, child) {
        final double w = MediaQuery.sizeOf(context).width;
        final double a = p.abs().clamp(0.0, 1.0);
        return _SliverHorizontalShift(
          dx: p * w * 0.32,
          sliver: SliverOpacity(
            opacity: 1 - 0.85 * a,
            sliver: child!,
          ),
        );
      },
    );
  }
}

class _SliverHorizontalShift extends SingleChildRenderObjectWidget {
  const _SliverHorizontalShift({
    required this.dx,
    required Widget sliver,
  }) : super(child: sliver);

  final double dx;

  @override
  _RenderSliverHorizontalShift createRenderObject(BuildContext context) =>
      _RenderSliverHorizontalShift(dx);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliverHorizontalShift renderObject,
  ) {
    renderObject.dx = dx;
  }
}

class _RenderSliverHorizontalShift extends RenderProxySliver {
  _RenderSliverHorizontalShift(this._dx);

  double _dx;
  double get dx => _dx;
  set dx(double value) {
    if (_dx == value) return;
    _dx = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child != null && child!.geometry!.visible) {
      context.paintChild(child!, offset + Offset(_dx, 0));
    }
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    transform.translateByDouble(_dx, 0.0, 0.0, 1.0);
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) {
    return child != null &&
        child!.geometry!.hitTestExtent > 0 &&
        child!.hitTest(
          result,
          mainAxisPosition: mainAxisPosition,
          crossAxisPosition: crossAxisPosition - _dx,
        );
  }
}
