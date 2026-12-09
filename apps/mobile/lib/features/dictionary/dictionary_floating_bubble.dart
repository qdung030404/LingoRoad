import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import 'offline_dictionary_controller.dart';

class DictionaryFloatingBubble extends StatefulWidget {
  const DictionaryFloatingBubble({
    super.key,
    required this.controller,
    required this.onTap,
    required this.onHideWithFeedback,
    this.isScrolling = false,
    this.bottomClearance = 96.0,
    this.peerVisible = false,
    this.peerDockedRight = true,
    this.peerYFraction = 1.0,
  });

  final OfflineDictionaryController controller;
  final VoidCallback onTap;
  final VoidCallback onHideWithFeedback;
  final bool isScrolling;
  final double bottomClearance;
  final bool peerVisible;
  final bool peerDockedRight;
  final double peerYFraction;

  static const double bubbleSize = 56.0;
  static const double edgeDockWidth = 34.0;
  static const double edgeDockHeight = 48.0;
  static const double edgeSafeMargin = AppSpacing.md;
  static const double minPeerGap = 64.0;
  static const double flingVelocityThreshold = 260.0;
  static const double edgeParkSnapThreshold = 8.0;
  static const double edgeParkStayThreshold = 14.0;
  static const double edgeParkFlingVelocityThreshold = 380.0;

  static const Color accentColor = AppColors.petrol;
  static const Color accentInk = AppColors.petrolInk;
  static const Color accentSoft = AppColors.petrolBg;
  static const Color accentIconBg = AppColors.petrolIconBg;
  static const Color accentBorder = AppColors.petrolBorder;

  /// Tính vị trí Y không bị đè lên nút AI Chatbot khi cả 2 cùng nằm trên 1 cạnh.
  static double resolveNonOverlappingY({
    required double desiredY,
    required double minY,
    required double maxY,
    required bool sameSide,
    required double? peerY,
    double minGap = minPeerGap,
  }) {
    final clamped = desiredY.clamp(minY, maxY).toDouble();
    if (!sameSide || peerY == null) return clamped;
    if ((clamped - peerY).abs() >= minGap) return clamped;

    final above = peerY - minGap;
    final below = peerY + minGap;
    if (clamped <= peerY) {
      if (above >= minY) return above;
      if (below <= maxY) return below;
    } else {
      if (below <= maxY) return below;
      if (above >= minY) return above;
    }
    return (peerY - minY) >= (maxY - peerY) ? minY : maxY;
  }

  @override
  State<DictionaryFloatingBubble> createState() =>
      _DictionaryFloatingBubbleState();
}

class _DictionaryFloatingBubbleState extends State<DictionaryFloatingBubble>
    with SingleTickerProviderStateMixin {
  bool _isDragging = false;
  bool _isPressed = false;
  bool _justReleasedDrag = false;
  Offset? _dragPosition;
  bool _hoveringHideZone = false;
  bool _hoveringEdgeDock = false;

  late final AnimationController _hideZoneController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    reverseDuration: const Duration(milliseconds: 160),
  );
  late final Animation<double> _hideZoneOpacity = CurvedAnimation(
    parent: _hideZoneController,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<Offset> _hideZoneSlide =
      Tween<Offset>(begin: const Offset(0, 0.45), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _hideZoneController,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        ),
      );

  @override
  void initState() {
    super.initState();
    _hideZoneController.addStatusListener(_handleHideZoneStatus);
  }

  void _handleHideZoneStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _hideZoneController.removeStatusListener(_handleHideZoneStatus);
    _hideZoneController.dispose();
    super.dispose();
  }

  void _setHideZoneVisible(bool visible, {required bool disableAnimations}) {
    if (disableAnimations) {
      _hideZoneController.value = visible ? 1.0 : 0.0;
      return;
    }
    if (visible) {
      unawaited(_hideZoneController.forward());
    } else {
      unawaited(_hideZoneController.reverse());
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (!widget.controller.bubbleEnabled ||
        !widget.controller.isInstalled ||
        keyboardOpen) {
      return const SizedBox.shrink();
    }

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final safePadding = MediaQuery.paddingOf(context);
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        final minX = safePadding.left + DictionaryFloatingBubble.edgeSafeMargin;
        final maxX =
            (width -
                    safePadding.right -
                    DictionaryFloatingBubble.edgeSafeMargin -
                    DictionaryFloatingBubble.bubbleSize)
                .clamp(minX, width)
                .toDouble();

        final minY = safePadding.top + AppSpacing.md;
        final effectiveClearance = math.max(16.0, widget.bottomClearance);
        final maxY =
            (height -
                    safePadding.bottom -
                    effectiveClearance -
                    DictionaryFloatingBubble.bubbleSize)
                .clamp(minY, height)
                .toDouble();

        final isDockedRight = widget.controller.isDockedRight;
        final isEdgeParked = widget.controller.isEdgeParked;
        final dockedX = isDockedRight ? maxX : minX;

        final rawDockedY =
            (minY + (maxY - minY) * widget.controller.yFraction)
                .clamp(minY, maxY)
                .toDouble();
        final peerY = widget.peerVisible
            ? (minY + (maxY - minY) * widget.peerYFraction)
                .clamp(minY, maxY)
                .toDouble()
            : null;
        final dockedY = DictionaryFloatingBubble.resolveNonOverlappingY(
          desiredY: rawDockedY,
          minY: minY,
          maxY: maxY,
          sameSide:
              widget.peerVisible && (widget.peerDockedRight == isDockedRight),
          peerY: peerY,
        );

        final isEdgeDocked =
            !_isDragging && (isEdgeParked || widget.isScrolling);
        final rightEdgeLeft = math.max(
          0.0,
          width - safePadding.right - DictionaryFloatingBubble.edgeDockWidth,
        );
        final leftEdgeLeft = safePadding.left;
        final edgeLeft = isDockedRight ? rightEdgeLeft : leftEdgeLeft;
        final maxEdgeTop = math.max(
          minY,
          height - safePadding.bottom - DictionaryFloatingBubble.edgeDockHeight,
        );
        final edgeTop = (dockedY +
                (DictionaryFloatingBubble.bubbleSize -
                        DictionaryFloatingBubble.edgeDockHeight) /
                    2)
            .clamp(minY, maxEdgeTop)
            .toDouble();

        final minDragX =
            safePadding.left - DictionaryFloatingBubble.bubbleSize * 0.45;
        final maxDragX = math.max(
          minDragX,
          width - safePadding.right - DictionaryFloatingBubble.bubbleSize * 0.55,
        );
        final maxDragY = math.max(
          minY,
          height - safePadding.bottom - DictionaryFloatingBubble.bubbleSize,
        );

        final leftEdgeThreshold = (isEdgeParked && !isDockedRight)
            ? DictionaryFloatingBubble.edgeParkStayThreshold
            : DictionaryFloatingBubble.edgeParkSnapThreshold;
        final rightEdgeThreshold = (isEdgeParked && isDockedRight)
            ? DictionaryFloatingBubble.edgeParkStayThreshold
            : DictionaryFloatingBubble.edgeParkSnapThreshold;

        var visualEdgeDocked = isEdgeDocked;
        var visualDockedRight = isDockedRight;
        final double left;
        final double top;
        if (_isDragging && _dragPosition != null) {
          final clampedLeft = _dragPosition!.dx.clamp(minDragX, maxDragX);
          final clampedTop = _dragPosition!.dy.clamp(minY, maxDragY);
          final inLeftEdge =
              !_hoveringHideZone &&
              clampedLeft <= safePadding.left + leftEdgeThreshold;
          final inRightEdge =
              !_hoveringHideZone &&
              clampedLeft + DictionaryFloatingBubble.bubbleSize >=
                  width - safePadding.right - rightEdgeThreshold;
          if (inLeftEdge || inRightEdge) {
            visualEdgeDocked = true;
            visualDockedRight = inRightEdge;
            left = inRightEdge ? rightEdgeLeft : leftEdgeLeft;
            top = (clampedTop +
                    (DictionaryFloatingBubble.bubbleSize -
                            DictionaryFloatingBubble.edgeDockHeight) /
                        2)
                .clamp(minY, maxEdgeTop)
                .toDouble();
          } else {
            visualEdgeDocked = false;
            left = clampedLeft;
            top = clampedTop;
          }
        } else if (isEdgeDocked) {
          left = edgeLeft;
          top = edgeTop;
        } else {
          left = dockedX;
          top = dockedY;
        }

        final EdgeInsets hitPadding = isEdgeDocked
            ? (isDockedRight
                  ? AppSpacing.only(
                      left: AppSpacing.sm,
                      top: AppSpacing.xxs,
                      bottom: AppSpacing.xxs,
                    )
                  : AppSpacing.only(
                      right: AppSpacing.sm,
                      top: AppSpacing.xxs,
                      bottom: AppSpacing.xxs,
                    ))
            : AppSpacing.zero;

        final hideZoneTop = height - safePadding.bottom - 88.0;
        final showHideZone = _isDragging || !_hideZoneController.isDismissed;
        final snapDuration = _isDragging || disableAnimations
            ? Duration.zero
            : (_justReleasedDrag
                  ? const Duration(milliseconds: 280)
                  : const Duration(milliseconds: 200));
        final snapCurve = _justReleasedDrag
            ? const Cubic(0.18, 1.0, 0.30, 1.0)
            : Curves.easeOutCubic;

        final double interactionScale = _hoveringHideZone
            ? 0.84
            : (_isDragging ? 1.06 : (_isPressed ? 0.92 : 1.0));

        return Stack(
          children: [
            if (showHideZone)
              Positioned(
                left: 0,
                right: 0,
                bottom: safePadding.bottom + AppSpacing.lg,
                child: IgnorePointer(
                  child: FadeTransition(
                    opacity: _hideZoneOpacity,
                    child: SlideTransition(
                      position: _hideZoneSlide,
                      child: Center(
                        child: Material(
                          type: MaterialType.transparency,
                          child: AnimatedContainer(
                            key: const Key('dictionaryHideZone'),
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            padding: AppSpacing.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: _hoveringHideZone
                                  ? AppColors.error100
                                  : AppColors.grey900.withValues(alpha: 0.90),
                              borderRadius: AppRadius.pill,
                              boxShadow: AppShadows.level2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.grey0,
                                ),
                                AppSpacing.gapXs,
                                Text(
                                  context.tr('dictionary.bubble.dragToHide'),
                                  style: designText(
                                    AppTextSizes.mdSm,
                                    weight: FontWeight.w600,
                                    color: AppColors.grey0,
                                  ).copyWith(decoration: TextDecoration.none),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedPositioned(
              duration: snapDuration,
              curve: snapCurve,
              onEnd: () {
                if (_justReleasedDrag && mounted) {
                  setState(() => _justReleasedDrag = false);
                }
              },
              left: left - hitPadding.left,
              top: top - hitPadding.top,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) {
                  if (!_isPressed) setState(() => _isPressed = true);
                },
                onTapUp: (_) {
                  if (_isPressed) setState(() => _isPressed = false);
                },
                onTapCancel: () {
                  if (_isPressed) setState(() => _isPressed = false);
                },
                onPanStart: (_) {
                  final currentlyEdgeDocked =
                      isEdgeParked || widget.isScrolling;
                  final startX = currentlyEdgeDocked
                      ? (isDockedRight
                            ? rightEdgeLeft
                            : safePadding.left -
                                  (DictionaryFloatingBubble.bubbleSize -
                                      DictionaryFloatingBubble.edgeDockWidth))
                      : dockedX;
                  _setHideZoneVisible(
                    true,
                    disableAnimations: disableAnimations,
                  );
                  setState(() {
                    _isPressed = false;
                    _justReleasedDrag = false;
                    _isDragging = true;
                    _dragPosition = Offset(startX, dockedY);
                    _hoveringEdgeDock = currentlyEdgeDocked;
                  });
                },
                onPanUpdate: (details) {
                  final rawNext =
                      (_dragPosition ?? Offset(dockedX, dockedY)) +
                      details.delta;
                  final clampedLeft = rawNext.dx.clamp(minDragX, maxDragX);
                  final clampedTop = rawNext.dy.clamp(minY, maxDragY);
                  final centerX =
                      clampedLeft + DictionaryFloatingBubble.bubbleSize / 2;
                  final inHideBand =
                      clampedTop + DictionaryFloatingBubble.bubbleSize >=
                          hideZoneTop &&
                      (centerX - width / 2).abs() < 110;
                  final inEdgeBand =
                      !inHideBand &&
                      (clampedLeft <= safePadding.left + leftEdgeThreshold ||
                          clampedLeft + DictionaryFloatingBubble.bubbleSize >=
                              width - safePadding.right - rightEdgeThreshold);
                  if (inHideBand && !_hoveringHideZone) {
                    unawaited(HapticFeedback.mediumImpact());
                  } else if (inEdgeBand && !_hoveringEdgeDock) {
                    unawaited(HapticFeedback.selectionClick());
                  }
                  setState(() {
                    _dragPosition = Offset(clampedLeft, clampedTop);
                    _hoveringHideZone = inHideBand;
                    _hoveringEdgeDock = inEdgeBand;
                  });
                },
                onPanCancel: () {
                  _setHideZoneVisible(
                    false,
                    disableAnimations: disableAnimations,
                  );
                  setState(() {
                    _isPressed = false;
                    _isDragging = false;
                    _dragPosition = null;
                    _hoveringHideZone = false;
                    _hoveringEdgeDock = false;
                  });
                },
                onPanEnd: (details) {
                  final current = _dragPosition ?? Offset(dockedX, dockedY);
                  final clampedLeft = current.dx.clamp(minDragX, maxDragX);
                  final shouldHide = _hoveringHideZone;
                  _setHideZoneVisible(
                    false,
                    disableAnimations: disableAnimations,
                  );
                  setState(() {
                    _isPressed = false;
                    _isDragging = false;
                    _justReleasedDrag = !shouldHide;
                    _dragPosition = null;
                    _hoveringHideZone = false;
                    _hoveringEdgeDock = false;
                  });
                  if (shouldHide) {
                    widget.onHideWithFeedback();
                    return;
                  }
                  final vx = details.velocity.pixelsPerSecond.dx;
                  final inLeftEdge =
                      clampedLeft <= safePadding.left + leftEdgeThreshold;
                  final inRightEdge =
                      clampedLeft + DictionaryFloatingBubble.bubbleSize >=
                      width - safePadding.right - rightEdgeThreshold;
                  final flingOutLeft =
                      vx <
                          -DictionaryFloatingBubble
                              .edgeParkFlingVelocityThreshold &&
                      current.dx < width * 0.35;
                  final flingOutRight =
                      vx >
                          DictionaryFloatingBubble
                              .edgeParkFlingVelocityThreshold &&
                      current.dx + DictionaryFloatingBubble.bubbleSize >
                          width * 0.65;

                  final bool dockRight;
                  final bool nextEdgeParked;
                  if (flingOutLeft ||
                      (inLeftEdge &&
                          vx <=
                              DictionaryFloatingBubble
                                  .flingVelocityThreshold)) {
                    dockRight = false;
                    nextEdgeParked = true;
                  } else if (flingOutRight ||
                      (inRightEdge &&
                          vx >=
                              -DictionaryFloatingBubble
                                  .flingVelocityThreshold)) {
                    dockRight = true;
                    nextEdgeParked = true;
                  } else {
                    nextEdgeParked = false;
                    if (vx.abs() >
                        DictionaryFloatingBubble.flingVelocityThreshold) {
                      dockRight = vx > 0;
                    } else {
                      dockRight =
                          current.dx + DictionaryFloatingBubble.bubbleSize / 2 >=
                          width / 2;
                    }
                  }

                  final span = (maxY - minY).abs();
                  final nextFraction = span > 1
                      ? ((current.dy - minY) / span).clamp(0.12, 0.96)
                      : 0.68;
                  unawaited(HapticFeedback.selectionClick());
                  unawaited(
                    widget.controller.updateBubblePosition(
                      dockedRight: dockRight,
                      yFraction: nextFraction,
                      edgeParked: nextEdgeParked,
                    ),
                  );
                },
                onTap: widget.onTap,
                child: AnimatedPadding(
                  duration: _isDragging || disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: hitPadding,
                  child: Semantics(
                    key: const Key('offlineDictionaryBubble'),
                    button: true,
                    label: context.tr('dictionary.bubble.openTooltip'),
                    child: AnimatedScale(
                      scale: interactionScale,
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      child: _DictionaryBubbleVisual(
                        isEdgeDocked: visualEdgeDocked,
                        isDockedRight: visualDockedRight,
                        isDragging: _isDragging,
                        hoveringHideZone: _hoveringHideZone,
                        disableAnimations: disableAnimations,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DictionaryBubbleVisual extends StatelessWidget {
  const _DictionaryBubbleVisual({
    required this.isEdgeDocked,
    required this.isDockedRight,
    required this.isDragging,
    required this.hoveringHideZone,
    required this.disableAnimations,
  });

  final bool isEdgeDocked;
  final bool isDockedRight;
  final bool isDragging;
  final bool hoveringHideZone;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final targetWidth = isEdgeDocked
        ? DictionaryFloatingBubble.edgeDockWidth
        : DictionaryFloatingBubble.bubbleSize;
    final targetHeight = isEdgeDocked
        ? DictionaryFloatingBubble.edgeDockHeight
        : DictionaryFloatingBubble.bubbleSize;

    final BorderRadius borderRadius = isEdgeDocked
        ? (isDockedRight
              ? const BorderRadius.horizontal(left: AppRadius.pillPoint)
              : const BorderRadius.horizontal(right: AppRadius.pillPoint))
        : AppRadius.pill;

    final borderColor = hoveringHideZone
        ? AppColors.error100
        : (isEdgeDocked
              ? DictionaryFloatingBubble.accentBorder
              : DictionaryFloatingBubble.accentBorder);

    return Material(
      type: MaterialType.transparency,
      child: AnimatedContainer(
        key: isEdgeDocked
            ? const Key('dictionaryBubbleEdgeDock')
            : const Key('dictionaryBubbleFull'),
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: targetWidth,
        height: targetHeight,
        decoration: BoxDecoration(
          color: isEdgeDocked
              ? AppColors.grey0.withValues(alpha: 0.96)
              : AppColors.grey0,
          borderRadius: borderRadius,
          border: AppBorders.solid(
            borderColor,
            width: hoveringHideZone ? 2.2 : (isEdgeDocked ? 1.3 : 2.0),
          ),
          boxShadow: [
            if (isDragging) ...AppShadows.floatingBubble,
            ...AppShadows.level2,
          ],
        ),
        child: Center(
          child: isEdgeDocked ? _buildEdgeContent() : _buildFullContent(),
        ),
      ),
    );
  }

  Widget _buildFullContent() {
    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        color: AppColors.petrolIconBg,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.menu_book_rounded,
        size: 24,
        color: AppColors.petrolInk,
      ),
    );
  }

  Widget _buildEdgeContent() {
    const icon = Icon(
      Icons.menu_book_rounded,
      size: 18,
      color: AppColors.petrolInk,
    );
    final bar = Container(
      width: 3,
      height: 16,
      decoration: const BoxDecoration(
        color: AppColors.petrol,
        borderRadius: AppRadius.pill,
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: isDockedRight
          ? [icon, AppSpacing.gapW3, bar]
          : [bar, AppSpacing.gapW3, icon],
    );
  }
}
