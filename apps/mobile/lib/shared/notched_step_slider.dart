import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'figma_widgets.dart';

class NotchedStepSlider<T> extends StatelessWidget {
  const NotchedStepSlider({
    super.key,
    required this.sliderKey,
    required this.stops,
    required this.value,
    required this.enabled,
    required this.itemKeyBuilder,
    required this.labelBuilder,
    required this.semanticLabelBuilder,
    required this.onChanged,
  });

  final Key sliderKey;
  final List<T> stops;
  final T value;
  final bool enabled;
  final Key Function(T stop) itemKeyBuilder;
  final String Function(T stop) labelBuilder;
  final String Function(T stop) semanticLabelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final count = stops.length;
    if (count == 0) return const SizedBox.shrink();
    final rawIdx = stops.indexOf(value);
    final selectedIndex = rawIdx >= 0 ? rawIdx : 0;
    final maxVal = math.max(1, count - 1).toDouble();

    return Container(
      padding: AppSpacing.fromLTRB(
        AppSpacing.sm,
        AppSpacing.s12,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.grey5,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final horizontalInset = box.maxWidth / (2 * count);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 40,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 7.5,
                    trackShape: _NotchedRulerTrackShape(
                      stopCount: count,
                      selectedIndex: selectedIndex,
                      horizontalInset: horizontalInset,
                    ),
                    thumbShape: const _NotchedRulerThumbShape(),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 18,
                    ),
                    tickMarkShape: SliderTickMarkShape.noTickMark,
                    overlayColor: AppColors.primary.withValues(alpha: 0.14),
                  ),
                  child: Slider(
                    key: sliderKey,
                    min: 0,
                    max: maxVal,
                    divisions: count > 1 ? count - 1 : null,
                    value: selectedIndex.toDouble().clamp(0, maxVal),
                    semanticFormatterCallback: (raw) {
                      final idx = raw.round().clamp(0, count - 1);
                      return semanticLabelBuilder(stops[idx]);
                    },
                    onChanged: !enabled || count <= 1
                        ? null
                        : (raw) {
                            final nextIdx = raw.round().clamp(0, count - 1);
                            if (nextIdx != selectedIndex) {
                              HapticFeedback.selectionClick();
                              onChanged(stops[nextIdx]);
                            }
                          },
                  ),
                ),
              ),
              AppSpacing.gapH2,
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: _NotchStopButton(
                        key: itemKeyBuilder(stops[i]),
                        label: labelBuilder(stops[i]),
                        semanticLabel: semanticLabelBuilder(stops[i]),
                        selected: i == selectedIndex,
                        passed: i < selectedIndex,
                        onTap: !enabled
                            ? null
                            : () {
                                if (i != selectedIndex) {
                                  HapticFeedback.selectionClick();
                                }
                                onChanged(stops[i]);
                              },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NotchStopButton extends StatelessWidget {
  const _NotchStopButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.passed,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final bool passed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: semanticLabel,
    child: Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.tagRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              padding: AppSpacing.allXs,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary50 : AppColors.transparent,
                borderRadius: AppRadius.tagRadius,
                border: selected ? AppBorders.primaryLight : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style:
                      designText(
                        AppTextSizes.mdSm,
                        weight: selected
                            ? FontWeight.w800
                            : passed
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: selected
                            ? AppColors.primaryDark
                            : passed
                            ? AppColors.grey800
                            : AppColors.grey600,
                        height: 1.15,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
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

class _NotchedRulerTrackShape extends SliderTrackShape {
  const _NotchedRulerTrackShape({
    required this.stopCount,
    required this.selectedIndex,
    required this.horizontalInset,
  });

  final int stopCount;
  final int selectedIndex;
  final double horizontalInset;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackHeight = sliderTheme.trackHeight ?? 6;
    final inset = horizontalInset.clamp(
      12.0,
      math.max(12.0, parentBox.size.width / 2),
    );
    final trackLeft = offset.dx + inset;
    final trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    final trackWidth = math.max(0.0, parentBox.size.width - inset * 2);
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (trackRect.width <= 0) return;

    final canvas = context.canvas;
    final radius = AppRadius.point(trackRect.height / 2);

    // Base inactive rail
    final inactivePaint = Paint()
      ..color = AppColors.grey200
      ..style = PaintingStyle.fill;
    canvas.drawRRect(RRect.fromRectAndRadius(trackRect, radius), inactivePaint);

    // Active emerald gradient rail
    final activeRight = thumbCenter.dx.clamp(trackRect.left, trackRect.right);
    if (activeRight > trackRect.left) {
      final activeRect = Rect.fromLTRB(
        trackRect.left,
        trackRect.top,
        activeRight,
        trackRect.bottom,
      );
      final activePaint = Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
        ).createShader(activeRect)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(activeRect, radius),
        activePaint,
      );
    }

    // Ruler notches & nodes at each division
    if (stopCount <= 1) return;
    final step = trackRect.width / (stopCount - 1);
    final cy = trackRect.center.dy;
    final tickTop = trackRect.bottom + 3.5;
    final tickBottom = tickTop + 4.5;

    final passedTickPaint = Paint()
      ..color = AppColors.primary200
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final futureTickPaint = Paint()
      ..color = AppColors.grey300
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final passedDotPaint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill;
    final futureNodeFill = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill;
    final futureNodeBorder = Paint()
      ..color = AppColors.grey300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (var i = 0; i < stopCount; i++) {
      final x = trackRect.left + step * i;
      canvas.drawLine(
        Offset(x, tickTop),
        Offset(x, tickBottom),
        i <= selectedIndex ? passedTickPaint : futureTickPaint,
      );
      if (i == selectedIndex) continue;
      if (i < selectedIndex) {
        canvas.drawCircle(Offset(x, cy), 2.2, passedDotPaint);
      } else {
        canvas.drawCircle(Offset(x, cy), 3.6, futureNodeFill);
        canvas.drawCircle(Offset(x, cy), 3.6, futureNodeBorder);
      }
    }
  }
}

class _NotchedRulerThumbShape extends SliderComponentShape {
  const _NotchedRulerThumbShape();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(24, 24);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    // Soft emerald aura
    canvas.drawCircle(
      center,
      13 + activationAnimation.value * 2,
      Paint()..color = AppColors.primary.withValues(alpha: 0.16),
    );
    // Crisp white outer disc with subtle elevation shadow
    canvas.drawShadow(
      Path()..addOval(Rect.fromCircle(center: center, radius: 10)),
      AppColors.grey900.withValues(alpha: 0.28),
      3,
      false,
    );
    canvas.drawCircle(center, 10, Paint()..color = AppColors.white);
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    // Emerald core dot
    canvas.drawCircle(center, 4.5, Paint()..color = AppColors.primary);
  }
}

const List<int> dailyGoalMinuteOptions = [5, 10, 15, 20, 30, 45, 60, 90, 120];

String shortDurationStopLabel(int minutes) => switch (minutes) {
  60 => '1h',
  90 => '1.5h',
  120 => '2h',
  _ => '${minutes}p',
};

String formatDailyDurationLabel(int minutes, [AppLocalizations? l10n]) {
  final AppLocalizations resolved = l10n ?? AppLocalizations.current;
  if (minutes < 60) {
    return resolved.tr(
      L10nKeys.commonTimeMinutes,
      args: <String, Object?>{'minutes': minutes},
    );
  }
  final int hours = minutes ~/ 60;
  final int rem = minutes % 60;
  if (rem == 0) {
    return resolved.tr(
      L10nKeys.commonTimeMinutesHours,
      args: <String, Object?>{'minutes': minutes, 'hours': hours},
    );
  }
  return resolved.tr(
    L10nKeys.commonTimeMinutesHoursMinutes,
    args: <String, Object?>{
      'minutes': minutes,
      'hours': hours,
      'rem': rem.toString().padLeft(2, '0'),
    },
  );
}
