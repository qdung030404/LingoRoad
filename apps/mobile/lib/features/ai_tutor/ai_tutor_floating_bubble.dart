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
import '../../shared/figma_widgets.dart';
import 'ai_tutor_controller.dart';

class AiTutorFloatingBubble extends StatefulWidget {
  const AiTutorFloatingBubble({
    super.key,
    required this.controller,
    required this.onTap,
    required this.onHideWithFeedback,
    this.isScrolling = false,
    this.bottomClearance = 96.0,
    this.hasUnreadUpdate = false,
  });

  final AiTutorController controller;
  final VoidCallback onTap;
  final VoidCallback onHideWithFeedback;
  final bool isScrolling;
  final double bottomClearance;
  final bool hasUnreadUpdate;

  static const double bubbleSize = 56.0;
  static const double edgeDockWidth = 34.0;
  static const double edgeDockHeight = 48.0;
  static const double edgeSafeMargin = AppSpacing.md; // 16px
  static const double flingVelocityThreshold = 260.0;
  static const double edgeParkSnapThreshold = 8.0;
  static const double edgeParkStayThreshold = 14.0;
  static const double edgeParkFlingVelocityThreshold = 380.0;

  @override
  State<AiTutorFloatingBubble> createState() => _AiTutorFloatingBubbleState();
}

class _AiTutorFloatingBubbleState extends State<AiTutorFloatingBubble>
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
  late final Animation<Offset> _hideZoneSlide = Tween<Offset>(
    begin: const Offset(0, 0.45),
    end: Offset.zero,
  ).animate(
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
    if (!widget.controller.bubbleEnabled || keyboardOpen) {
      return const SizedBox.shrink();
    }

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final safePadding = MediaQuery.paddingOf(context);
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        final minX = safePadding.left + AiTutorFloatingBubble.edgeSafeMargin;
        final maxX = (width -
                safePadding.right -
                AiTutorFloatingBubble.edgeSafeMargin -
                AiTutorFloatingBubble.bubbleSize)
            .clamp(minX, width);

        final minY = safePadding.top + AppSpacing.md;
        final effectiveClearance = math.max(16.0, widget.bottomClearance);
        final maxY = (height -
                safePadding.bottom -
                effectiveClearance -
                AiTutorFloatingBubble.bubbleSize)
            .clamp(minY, height);

        final isDockedRight = widget.controller.isDockedRight;
        final isEdgeParked = widget.controller.isEdgeParked;
        final dockedX = isDockedRight ? maxX : minX;
        final dockedY = (minY + (maxY - minY) * widget.controller.yFraction)
            .clamp(minY, maxY);

        final isEdgeDocked =
            !_isDragging && (isEdgeParked || widget.isScrolling);
        final rightEdgeLeft = math.max(
          0.0,
          width - safePadding.right - AiTutorFloatingBubble.edgeDockWidth,
        );
        final leftEdgeLeft = safePadding.left;
        final edgeLeft = isDockedRight ? rightEdgeLeft : leftEdgeLeft;
        final maxEdgeTop = math.max(
          minY,
          height - safePadding.bottom - AiTutorFloatingBubble.edgeDockHeight,
        );
        final double edgeTop = (dockedY +
                (AiTutorFloatingBubble.bubbleSize -
                        AiTutorFloatingBubble.edgeDockHeight) /
                    2)
            .clamp(minY, maxEdgeTop)
            .toDouble();

        final minDragX =
            safePadding.left - AiTutorFloatingBubble.bubbleSize * 0.45;
        final maxDragX = math.max(
          minDragX,
          width - safePadding.right - AiTutorFloatingBubble.bubbleSize * 0.55,
        );
        final maxDragY = math.max(
          minY,
          height - safePadding.bottom - AiTutorFloatingBubble.bubbleSize,
        );

        final leftEdgeThreshold = (isEdgeParked && !isDockedRight)
            ? AiTutorFloatingBubble.edgeParkStayThreshold
            : AiTutorFloatingBubble.edgeParkSnapThreshold;
        final rightEdgeThreshold = (isEdgeParked && isDockedRight)
            ? AiTutorFloatingBubble.edgeParkStayThreshold
            : AiTutorFloatingBubble.edgeParkSnapThreshold;

        bool visualEdgeDocked = isEdgeDocked;
        bool visualDockedRight = isDockedRight;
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
              clampedLeft + AiTutorFloatingBubble.bubbleSize >=
                  width - safePadding.right - rightEdgeThreshold;
          if (inLeftEdge || inRightEdge) {
            visualEdgeDocked = true;
            visualDockedRight = inRightEdge;
            left = inRightEdge ? rightEdgeLeft : leftEdgeLeft;
            top = (clampedTop +
                    (AiTutorFloatingBubble.bubbleSize -
                            AiTutorFloatingBubble.edgeDockHeight) /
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

        final EdgeInsets hitPadding;
        if (isEdgeDocked) {
          hitPadding = isDockedRight
              ? AppSpacing.only(
                  left: AppSpacing.sm,
                  top: AppSpacing.xxs,
                  bottom: AppSpacing.xxs,
                )
              : AppSpacing.only(
                  right: AppSpacing.sm,
                  top: AppSpacing.xxs,
                  bottom: AppSpacing.xxs,
                );
        } else {
          hitPadding = AppSpacing.zero;
        }

        final hideZoneTop = height - safePadding.bottom - 88.0;
        final showHideZone =
            _isDragging || !_hideZoneController.isDismissed;
        final snapDuration = _isDragging || disableAnimations
            ? Duration.zero
            : (_justReleasedDrag
                  ? const Duration(milliseconds: 280)
                  : const Duration(milliseconds: 200));
        final snapCurve = _justReleasedDrag
            ? const Cubic(0.18, 1.0, 0.30, 1.0)
            : Curves.easeOutCubic;
        final double interactionScale;
        if (_hoveringHideZone) {
          interactionScale = 0.84;
        } else if (_isDragging) {
          interactionScale = 1.06;
        } else if (_isPressed) {
          interactionScale = 0.92;
        } else {
          interactionScale = 1.0;
        }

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
                        child: AnimatedScale(
                          scale: _hoveringHideZone ? 1.07 : 1.0,
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 160),
                          curve: Curves.easeOutBack,
                          child: Material(
                            type: MaterialType.transparency,
                            child: AnimatedContainer(
                              key: const Key('aiTutorHideZone'),
                              duration: disableAnimations
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              curve: Curves.easeOutCubic,
                              padding: AppSpacing.tileSmPadding.copyWith(
                                left: AppSpacing.md,
                                right: AppSpacing.md,
                              ),
                              decoration: BoxDecoration(
                                color: _hoveringHideZone
                                    ? AppColors.error100
                                    : AppColors.grey900.withValues(alpha: 0.90),
                                borderRadius: AppRadius.pill,
                                border: AppBorders.solid(
                                  _hoveringHideZone
                                      ? AppColors.grey0.withValues(alpha: 0.55)
                                      : AppColors.grey0.withValues(alpha: 0.14),
                                  width: 1,
                                ),
                                boxShadow: [
                                  if (_hoveringHideZone)
                                    AppShadows.box(
                                      color: AppColors.error100.withValues(
                                        alpha: 0.36,
                                      ),
                                      blurRadius: 16,
                                      spreadRadius: 2,
                                    ),
                                  ...AppShadows.level2,
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedScale(
                                    scale: _hoveringHideZone ? 1.15 : 1.0,
                                    duration: disableAnimations
                                        ? Duration.zero
                                        : const Duration(milliseconds: 160),
                                    curve: Curves.easeOutBack,
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: AppColors.grey0,
                                    ),
                                  ),
                                  AppSpacing.gapXs,
                                  Text(
                                    context.tr('ai_tutor.bubble.dragToHide'),
                                    style: designText(
                                      13,
                                      weight: FontWeight.w600,
                                      color: AppColors.grey0,
                                    ).copyWith(
                                      decoration: TextDecoration.none,
                                    ),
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
                  final currentlyEdgeDocked = isEdgeParked || widget.isScrolling;
                  final startX = currentlyEdgeDocked
                      ? (isDockedRight
                            ? rightEdgeLeft
                            : safePadding.left -
                                  (AiTutorFloatingBubble.bubbleSize -
                                      AiTutorFloatingBubble.edgeDockWidth))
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
                  final next = Offset(clampedLeft, clampedTop);
                  final centerX =
                      clampedLeft + AiTutorFloatingBubble.bubbleSize / 2;
                  final inHideBand =
                      clampedTop + AiTutorFloatingBubble.bubbleSize >=
                          hideZoneTop &&
                      (centerX - width / 2).abs() < 110;
                  final inEdgeBand =
                      !inHideBand &&
                      (clampedLeft <= safePadding.left + leftEdgeThreshold ||
                          clampedLeft + AiTutorFloatingBubble.bubbleSize >=
                              width - safePadding.right - rightEdgeThreshold);
                  if (inHideBand && !_hoveringHideZone) {
                    unawaited(HapticFeedback.mediumImpact());
                  } else if (inEdgeBand && !_hoveringEdgeDock) {
                    unawaited(HapticFeedback.selectionClick());
                  }
                  setState(() {
                    _dragPosition = next;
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
                      clampedLeft + AiTutorFloatingBubble.bubbleSize >=
                      width - safePadding.right - rightEdgeThreshold;
                  final flingOutLeft =
                      vx <
                          -AiTutorFloatingBubble
                              .edgeParkFlingVelocityThreshold &&
                      current.dx < width * 0.35;
                  final flingOutRight =
                      vx >
                          AiTutorFloatingBubble
                              .edgeParkFlingVelocityThreshold &&
                      current.dx + AiTutorFloatingBubble.bubbleSize >
                          width * 0.65;

                  final bool dockRight;
                  final bool nextEdgeParked;
                  if (flingOutLeft ||
                      (inLeftEdge &&
                          vx <=
                              AiTutorFloatingBubble.flingVelocityThreshold)) {
                    dockRight = false;
                    nextEdgeParked = true;
                  } else if (flingOutRight ||
                      (inRightEdge &&
                          vx >=
                              -AiTutorFloatingBubble.flingVelocityThreshold)) {
                    dockRight = true;
                    nextEdgeParked = true;
                  } else {
                    nextEdgeParked = false;
                    if (vx.abs() >
                        AiTutorFloatingBubble.flingVelocityThreshold) {
                      dockRight = vx > 0;
                    } else {
                      dockRight =
                          current.dx + AiTutorFloatingBubble.bubbleSize / 2 >=
                          width / 2;
                    }
                  }

                  final span = (maxY - minY).abs();
                  final nextFraction = span > 1
                      ? ((current.dy - minY) / span).clamp(0.0, 1.0)
                      : 1.0;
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
                    key: const Key('aiTutorBubble'),
                    button: true,
                    label: context.tr('ai_tutor.bubble.openSemanticLabel'),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: disableAnimations ? 1.0 : 0.84,
                        end: 1.0,
                      ),
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutBack,
                      builder: (context, appearScale, child) =>
                          Transform.scale(scale: appearScale, child: child),
                      child: AnimatedScale(
                        scale: interactionScale,
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        curve: _isPressed
                            ? Curves.easeOutCubic
                            : Curves.easeOutBack,
                        child: _AiTutorBubbleVisual(
                          isEdgeDocked: visualEdgeDocked,
                          isDockedRight: visualDockedRight,
                          isSending: widget.controller.isSending,
                          isDragging: _isDragging,
                          hoveringHideZone: _hoveringHideZone,
                          hasUnreadUpdate: widget.hasUnreadUpdate,
                          disableAnimations: disableAnimations,
                        ),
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

class _AiTutorBubbleVisual extends StatelessWidget {
  const _AiTutorBubbleVisual({
    required this.isEdgeDocked,
    required this.isDockedRight,
    required this.isSending,
    required this.isDragging,
    required this.hoveringHideZone,
    required this.hasUnreadUpdate,
    required this.disableAnimations,
  });

  final bool isEdgeDocked;
  final bool isDockedRight;
  final bool isSending;
  final bool isDragging;
  final bool hoveringHideZone;
  final bool hasUnreadUpdate;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final targetWidth = isEdgeDocked
        ? AiTutorFloatingBubble.edgeDockWidth
        : AiTutorFloatingBubble.bubbleSize;
    final targetHeight = isEdgeDocked
        ? AiTutorFloatingBubble.edgeDockHeight
        : AiTutorFloatingBubble.bubbleSize;

    final BorderRadius borderRadius;
    if (isEdgeDocked) {
      borderRadius = isDockedRight
          ? const BorderRadius.horizontal(left: AppRadius.pillPoint)
          : const BorderRadius.horizontal(right: AppRadius.pillPoint);
    } else {
      borderRadius = AppRadius.pill;
    }

    final borderColor = hoveringHideZone
        ? AppColors.error100
        : (isSending
              ? AppColors.primary400
              : (isEdgeDocked ? AppColors.grey200 : AppColors.primary200));

    final shadows = <BoxShadow>[
      if (hoveringHideZone)
        AppShadows.box(
          color: AppColors.error100.withValues(alpha: 0.30),
          blurRadius: 14,
          spreadRadius: 2,
        )
      else if (isSending)
        AppShadows.box(
          color: AppColors.primary100,
          blurRadius: 12,
          spreadRadius: 4,
        )
      else if (isDragging)
        AppShadows.box(
          color: AppColors.grey900.withValues(alpha: 0.16),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ...AppShadows.level2,
    ];

    final morphDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            key: isEdgeDocked
                ? const Key('aiTutorBubbleEdgeDock')
                : const Key('aiTutorBubbleFull'),
            duration: morphDuration,
            curve: Curves.easeOutCubic,
            width: targetWidth,
            height: targetHeight,
            decoration: BoxDecoration(
              color: isEdgeDocked
                  ? AppColors.grey0.withValues(alpha: 0.95)
                  : AppColors.grey0,
              borderRadius: borderRadius,
              border: AppBorders.solid(
                borderColor,
                width: hoveringHideZone
                    ? 2.2
                    : (isSending ? 2.2 : (isEdgeDocked ? 1.2 : 2.0)),
              ),
              boxShadow: shadows,
            ),
            child: ClipRRect(
              borderRadius: borderRadius,
              child: AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 170),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.84, end: 1.0).animate(
                      animation,
                    ),
                    child: child,
                  ),
                ),
                child: isEdgeDocked
                    ? Center(
                        key: ValueKey('edge_${isDockedRight ? 'r' : 'l'}'),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _buildEdgePeekContent(),
                        ),
                      )
                    : const ClipOval(
                        key: ValueKey('full'),
                        child: ColoredBox(
                          color: AppColors.grey0,
                          child: Center(
                            child: FigmaAsset('brand/logo', size: 42),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          if (hasUnreadUpdate)
            AnimatedPositioned(
              duration: morphDuration,
              curve: Curves.easeOutCubic,
              top: isEdgeDocked ? 2 : 1,
              right: isEdgeDocked && isDockedRight ? null : 1,
              left: isEdgeDocked && isDockedRight ? 2 : null,
              child: Container(
                key: const Key('aiTutorUnreadBadge'),
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: AppColors.primary600,
                  shape: BoxShape.circle,
                  border: AppBorders.solid(AppColors.grey0, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEdgePeekContent() {
    const logo = ClipOval(
      child: SizedBox.square(
        dimension: 22,
        child: ColoredBox(
          color: AppColors.grey0,
          child: Center(
            child: FigmaAsset('brand/logo', size: 20),
          ),
        ),
      ),
    );
    final accentBar = Container(
      width: 3,
      height: 16,
      decoration: const BoxDecoration(
        color: AppColors.primary600,
        borderRadius: AppRadius.pill,
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: isDockedRight
          ? [logo, AppSpacing.gapW3, accentBar]
          : [accentBar, AppSpacing.gapW3, logo],
    );
  }
}
