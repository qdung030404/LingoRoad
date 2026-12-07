import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

class _AiTutorFloatingBubbleState extends State<AiTutorFloatingBubble> {
  bool _isDragging = false;
  Offset? _dragPosition;
  bool _hoveringHideZone = false;
  bool _hoveringEdgeDock = false;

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
              ? const EdgeInsets.only(left: 8.0, top: 2.0, bottom: 2.0)
              : const EdgeInsets.only(right: 8.0, top: 2.0, bottom: 2.0);
        } else {
          hitPadding = EdgeInsets.zero;
        }

        final hideZoneTop = height - safePadding.bottom - 88.0;

        return Stack(
          children: [
            if (_isDragging)
              Positioned(
                left: 0,
                right: 0,
                bottom: safePadding.bottom + AppSpacing.lg,
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedScale(
                      scale: _hoveringHideZone ? 1.06 : 1.0,
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        key: const Key('aiTutorHideZone'),
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: _hoveringHideZone
                              ? AppColors.error100
                              : AppColors.grey900.withValues(alpha: 0.88),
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
                              'Kéo vào đây để ẩn',
                              style: designText(
                                13,
                                weight: FontWeight.w600,
                                color: AppColors.grey0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedPositioned(
              duration: _isDragging || disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: left - hitPadding.left,
              top: top - hitPadding.top,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (_) {
                  final currentlyEdgeDocked = isEdgeParked || widget.isScrolling;
                  final startX = currentlyEdgeDocked
                      ? (isDockedRight
                            ? rightEdgeLeft
                            : safePadding.left -
                                  (AiTutorFloatingBubble.bubbleSize -
                                      AiTutorFloatingBubble.edgeDockWidth))
                      : dockedX;
                  setState(() {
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
                onPanEnd: (details) {
                  final current = _dragPosition ?? Offset(dockedX, dockedY);
                  final clampedLeft = current.dx.clamp(minDragX, maxDragX);
                  final shouldHide = _hoveringHideZone;
                  setState(() {
                    _isDragging = false;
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
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: hitPadding,
                  child: Semantics(
                    key: const Key('aiTutorBubble'),
                    button: true,
                    label: 'Mở Trợ lý LingoRoad',
                    child: _AiTutorBubbleVisual(
                      isEdgeDocked: visualEdgeDocked,
                      isDockedRight: visualDockedRight,
                      isSending: widget.controller.isSending,
                      hasUnreadUpdate: widget.hasUnreadUpdate,
                      disableAnimations: disableAnimations,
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
    required this.hasUnreadUpdate,
    required this.disableAnimations,
  });

  final bool isEdgeDocked;
  final bool isDockedRight;
  final bool isSending;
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
          ? const BorderRadius.horizontal(left: Radius.circular(99))
          : const BorderRadius.horizontal(right: Radius.circular(99));
    } else {
      borderRadius = AppRadius.pill;
    }

    final borderColor = isSending
        ? AppColors.primary400
        : (isEdgeDocked ? AppColors.grey200 : AppColors.primary200);

    final shadows = <BoxShadow>[
      if (isSending)
        const BoxShadow(
          color: AppColors.primary100,
          blurRadius: 12,
          spreadRadius: 4,
        ),
      ...AppShadows.level2,
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          key: isEdgeDocked
              ? const Key('aiTutorBubbleEdgeDock')
              : const Key('aiTutorBubbleFull'),
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: targetWidth,
          height: targetHeight,
          decoration: BoxDecoration(
            color: isEdgeDocked
                ? AppColors.grey0.withValues(alpha: 0.95)
                : AppColors.grey0,
            borderRadius: borderRadius,
            border: Border.all(
              color: borderColor,
              width: isSending ? 2.2 : (isEdgeDocked ? 1.2 : 2.0),
            ),
            boxShadow: shadows,
          ),
          child: isEdgeDocked
              ? _buildEdgePeekContent()
              : const ClipOval(
                  child: ColoredBox(
                    color: AppColors.grey0,
                    child: Center(
                      child: FigmaAsset('brand/logo', size: 42),
                    ),
                  ),
                ),
        ),
        if (hasUnreadUpdate)
          Positioned(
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
                border: Border.all(color: AppColors.grey0, width: 2),
              ),
            ),
          ),
      ],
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
          ? [logo, const SizedBox(width: 3), accentBar]
          : [accentBar, const SizedBox(width: 3), logo],
    );
  }
}
