import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../features/learning/sub_tab_swipe.dart';
import 'figma_widgets.dart' show designHeading, designText;

/// Soft Botanical spring curve matching ProgressDashboard's signature motion.
const Cubic kBotanicalSpringCurve = Cubic(0.22, 1.0, 0.36, 1.0);

/// Soft Botanical sage header backdrop (`height: 420`) with a gentle sage
/// canopy on the right and a luminous lunar light halo behind the `#1F4524`
/// page title on the left, dissolving smoothly into [AppColors.grey25].
class SoftBotanicalBackdrop extends StatelessWidget {
  const SoftBotanicalBackdrop({
    super.key,
    required this.scroll,
    this.height = 420,
    this.scrollKey,
  });

  final ScrollController scroll;
  final double height;
  final Key? scrollKey;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: height,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: scroll,
            child: const RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  // Layer 1: Gentle sage base wash (baseAngle: -7°, baseTint: 30%, height: 420)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(-0.0792, -1.0),
                        end: Alignment(0.0515, 1.0),
                        colors: <Color>[
                          Color(0xFFD1E7DA),
                          Color(0xFFD7EAE0),
                          Color(0xFFE0EEE8),
                          Color(0xFFE8F2F0),
                          Color(0xFFEFF5F6),
                          AppColors.grey25,
                        ],
                        stops: <double>[0.0, 0.22, 0.45, 0.68, 0.85, 1.0],
                      ),
                    ),
                  ),
                  // Layer 2: Soft sage radial canopy anchored at (0.98, -0.77), radius 1.48 (greenStrength: 26%)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.98, -0.77),
                        radius: 1.48,
                        colors: <Color>[
                          Color(0x40478B60),
                          Color(0x325CA075),
                          Color(0x2276B58D),
                          Color(0x139DCEAE),
                          Color(0x08C1E2CC),
                          Color(0x02DFF1E5),
                          Color(0x00EEF7F2),
                        ],
                        stops: <double>[
                          0.0,
                          0.16,
                          0.33,
                          0.50,
                          0.68,
                          0.84,
                          1.0,
                        ],
                      ),
                    ),
                  ),
                  // Layer 3: Luminous lunar light halo centered at (-0.59, -0.65), radius 0.81 (lightStrength: 100%)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(-0.59, -0.65),
                        radius: 0.81,
                        colors: <Color>[
                          Color(0xF5FFFFFF),
                          Color(0xC2FFFFFF),
                          Color(0x70FCFEFD),
                          Color(0x29F3FAF6),
                          Color(0x00F3FAF6),
                        ],
                        stops: <double>[0.0, 0.24, 0.48, 0.72, 1.0],
                      ),
                    ),
                  ),
                  // Layer 4: Smooth vertical bottom dissolve into scaffold grey25 (fadeStart: 0.58)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Color(0x00F4F7FB),
                          Color(0x2BF4F7FB),
                          Color(0x82F4F7FB),
                          Color(0xD6F4F7FB),
                          AppColors.grey25,
                        ],
                        stops: <double>[0.58, 0.7102, 0.832, 0.9286, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            builder: (BuildContext context, Widget? child) {
              final double offset = scroll.hasClients
                  ? math.max(0.0, scroll.offset)
                  : 0.0;
              return Transform.translate(
                key: scrollKey,
                offset: Offset(0, -offset),
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Subtle tactile press-scale micro-interaction honoring reduced motion.
class BotanicalPressScale extends StatefulWidget {
  const BotanicalPressScale({
    super.key,
    required this.child,
    this.pressedScale = 0.93,
  });

  final Widget child;
  final double pressedScale;

  @override
  State<BotanicalPressScale> createState() => _BotanicalPressScaleState();
}

class _BotanicalPressScaleState extends State<BotanicalPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Standardized 44x44 rounded-square translucent botanical action button used on
/// tab headers. Blends softly into the sage gradient when inactive and fills
/// with rich [AppColors.primary700] when active.
class BotanicalHeaderActionButton extends StatelessWidget {
  const BotanicalHeaderActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    this.activeIcon,
    this.size = 44,
    this.radius = 14,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final Duration duration = reduce
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final IconData resolvedIcon = active ? (activeIcon ?? icon) : icon;
    final Color targetIconColor = active
        ? AppColors.grey0
        : AppColors.primary900;

    return BotanicalPressScale(
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: active ? AppColors.primary700 : const Color(0x45FFFFFF),
              borderRadius: borderRadius,
              border: Border.all(
                color: active ? AppColors.primary700 : const Color(0x241F4524),
              ),
              boxShadow: active
                  ? const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x361E713B),
                        offset: Offset(0, 2),
                        blurRadius: 10,
                      ),
                    ]
                  : const <BoxShadow>[],
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: borderRadius,
              child: InkWell(
                borderRadius: borderRadius,
                splashColor: AppColors.primary100.withValues(alpha: 0.35),
                highlightColor: AppColors.primary100.withValues(alpha: 0.16),
                onTap: onPressed,
                child: Center(
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: targetIconColor),
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    builder: (BuildContext context, Color? color, _) {
                      return AnimatedSwitcher(
                        duration: duration,
                        switchInCurve: kBotanicalSpringCurve,
                        switchOutCurve: Curves.easeOut,
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                              if (reduce) return child;
                              return FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween<double>(
                                    begin: 0.82,
                                    end: 1.0,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                        child: Icon(
                          resolvedIcon,
                          key: ValueKey<IconData>(resolvedIcon),
                          size: size <= 38 ? 18 : 21,
                          color: color ?? targetIconColor,
                        ),
                      );
                    },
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

/// Unified Soft Botanical tab title row using the app's Be Vietnam Pro font
/// and [AppColors.primary900] (#1F4524) forest ink.
class BotanicalTabHeader extends StatelessWidget {
  const BotanicalTabHeader({
    super.key,
    required this.title,
    this.actions = const <Widget>[],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: designHeading(
                narrow ? 28 : 30,
                color: AppColors.primary900,
                height: 1.14,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        if (actions.isNotEmpty) ...<Widget>[
          const SizedBox(width: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: actions,
          ),
        ],
      ],
    );
  }
}

/// Text-only pill segmented control ("Bo Pill" + "Tab Trắng nổi") with smooth
/// spring-curved sliding white thumb synced to [swipeController].
class BotanicalPillSegments extends StatelessWidget {
  const BotanicalPillSegments({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChange,
    this.swipeController,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChange;
  final SubTabSwipeController? swipeController;

  double _alignmentXFor(int count, double position) {
    if (count <= 1) return 0;
    final double clamped = position.clamp(0.0, (count - 1).toDouble());
    return -1.0 + 2.0 * clamped / (count - 1);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final bool compact = MediaQuery.sizeOf(context).width < 350;
    final Duration thumbDuration = reduce
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final Duration textDuration = reduce
        ? Duration.zero
        : const Duration(milliseconds: 200);

    Widget buildThumb() {
      final Widget thumbBox = FractionallySizedBox(
        widthFactor: 1 / labels.length,
        heightFactor: 1.0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: AppRadius.pill,
            border: Border.all(
              color: const Color(0x1A418A54),
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x17183A23),
                offset: Offset(0, 2),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      );

      if (swipeController == null || reduce) {
        return AnimatedAlign(
          alignment: Alignment(_alignmentXFor(labels.length, selected.toDouble()), 0),
          duration: thumbDuration,
          curve: kBotanicalSpringCurve,
          child: thumbBox,
        );
      }

      return ValueListenableBuilder<double>(
        valueListenable: swipeController!,
        builder: (BuildContext context, double dragOffset, Widget? child) {
          // Gently lean the pill thumb toward the user's horizontal drag.
          final double interactivePos = selected - dragOffset * 0.45;
          final bool dragging = dragOffset.abs() > 0.004;
          return AnimatedAlign(
            alignment: Alignment(_alignmentXFor(labels.length, interactivePos), 0),
            duration: dragging ? Duration.zero : thumbDuration,
            curve: kBotanicalSpringCurve,
            child: child,
          );
        },
        child: thumbBox,
      );
    }

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight.withValues(alpha: 0.84),
        borderRadius: AppRadius.pill,
        border: Border.all(color: const Color(0x30255B37)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x12183A23),
            offset: Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: buildThumb()),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < labels.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => onChange(i),
                      borderRadius: AppRadius.pill,
                      splashColor: AppColors.primary100.withValues(alpha: 0.35),
                      highlightColor: Colors.transparent,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: AnimatedDefaultTextStyle(
                            duration: textDuration,
                            curve: Curves.easeOutCubic,
                            style: designText(
                              compact
                                  ? 12.5
                                  : (labels.length >= 4 ? 13.5 : 14),
                              weight: selected == i
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: selected == i
                                  ? AppColors.primary900
                                  : const Color(0xFF354C3D),
                              height: 1.2,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Top padding computed identically to FigmaPage so Soft Botanical screens align
/// cleanly below the system status bar on all Android/iOS devices.
double softBotanicalTopPadding(BuildContext context) {
  final double statusTop = MediaQuery.paddingOf(context).top;
  return math.max(statusTop + 14.0, 56.0);
}
