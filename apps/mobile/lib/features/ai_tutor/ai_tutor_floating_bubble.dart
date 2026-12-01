import 'dart:math' as math;

import 'package:flutter/material.dart';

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
  });

  final AiTutorController controller;
  final VoidCallback onTap;
  final VoidCallback onHideWithFeedback;
  final bool isScrolling;

  static const double bubbleSize = 56.0;
  static const double edgeSafeMargin = AppSpacing.md; // 16px

  @override
  State<AiTutorFloatingBubble> createState() => _AiTutorFloatingBubbleState();
}

class _AiTutorFloatingBubbleState extends State<AiTutorFloatingBubble> {
  bool _isDragging = false;
  Offset? _dragPosition;
  bool _hoveringHideZone = false;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (!widget.controller.bubbleEnabled || keyboardOpen) {
      return const SizedBox.shrink();
    }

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
        // Keep above bottom navigation bar (~88px)
        final maxY = (height -
                safePadding.bottom -
                96.0 -
                AiTutorFloatingBubble.bubbleSize)
            .clamp(minY, height);

        final dockedX = widget.controller.isDockedRight ? maxX : minX;
        final dockedY = (minY + (maxY - minY) * widget.controller.yFraction)
            .clamp(minY, maxY);

        final maxDragX = math.max(0.0, width - AiTutorFloatingBubble.bubbleSize);
        final maxDragY = math.max(
          minY,
          height - safePadding.bottom - AiTutorFloatingBubble.bubbleSize,
        );
        final left = _isDragging && _dragPosition != null
            ? _dragPosition!.dx.clamp(0.0, maxDragX)
            : dockedX;
        final top = _isDragging && _dragPosition != null
            ? _dragPosition!.dy.clamp(minY, maxDragY)
            : dockedY;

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
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: _hoveringHideZone
                            ? AppColors.error100
                            : AppColors.grey900.withValues(alpha: 0.85),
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
            AnimatedPositioned(
              duration: _isDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: left,
              top: top,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: (!_isDragging && widget.isScrolling) ? 0.65 : 1.0,
                child: GestureDetector(
                  key: const Key('aiTutorBubble'),
                  onPanStart: (_) {
                    setState(() {
                      _isDragging = true;
                      _dragPosition = Offset(dockedX, dockedY);
                    });
                  },
                  onPanUpdate: (details) {
                    final next = (_dragPosition ?? Offset(dockedX, dockedY)) +
                        details.delta;
                    final centerX = next.dx + AiTutorFloatingBubble.bubbleSize / 2;
                    final inHideBand =
                        next.dy + AiTutorFloatingBubble.bubbleSize >= hideZoneTop &&
                            (centerX - width / 2).abs() < 110;
                    setState(() {
                      _dragPosition = next;
                      _hoveringHideZone = inHideBand;
                    });
                  },
                  onPanEnd: (_) {
                    final current = _dragPosition ?? Offset(dockedX, dockedY);
                    final shouldHide = _hoveringHideZone;
                    setState(() {
                      _isDragging = false;
                      _dragPosition = null;
                      _hoveringHideZone = false;
                    });
                    if (shouldHide) {
                      widget.onHideWithFeedback();
                      return;
                    }
                    final dockRight =
                        current.dx + AiTutorFloatingBubble.bubbleSize / 2 >=
                            width / 2;
                    final span = (maxY - minY).abs();
                    final nextFraction = span > 1
                        ? ((current.dy - minY) / span).clamp(0.0, 1.0)
                        : 0.72;
                    widget.controller.updateBubblePosition(
                      dockedRight: dockRight,
                      yFraction: nextFraction,
                    );
                  },
                  onTap: widget.onTap,
                  child: Semantics(
                    button: true,
                    label: 'Mở Trợ lý Học tập AI',
                    child: Container(
                      width: AiTutorFloatingBubble.bubbleSize,
                      height: AiTutorFloatingBubble.bubbleSize,
                      decoration: BoxDecoration(
                        color: AppColors.primary600,
                        borderRadius: AppRadius.pill,
                        boxShadow: AppShadows.level2,
                        border: Border.all(
                          color: AppColors.grey0,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.grey0,
                        size: 26,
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
