import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import 'soft_botanical_header.dart';

double practiceFilterControlHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(AppTextSizes.md) > 22 ? 52.0 : 44.0;

class PracticeLevelDropdown extends StatefulWidget {
  const PracticeLevelDropdown({
    super.key,
    this.triggerKey,
    required this.levels,
    required this.selected,
    required this.counts,
    required this.totalCount,
    required this.onSelected,
  });

  final Key? triggerKey;
  final List<String> levels;
  final String? selected;
  final Map<String, int> counts;
  final int totalCount;
  final ValueChanged<String?> onSelected;

  @override
  State<PracticeLevelDropdown> createState() => _PracticeLevelDropdownState();
}

class _PracticeLevelDropdownState extends State<PracticeLevelDropdown> {
  final OverlayPortalController _menuController = OverlayPortalController();
  final LayerLink _dropdownLink = LayerLink();

  void _toggleMenu() {
    setState(() {
      if (_menuController.isShowing) {
        _menuController.hide();
      } else {
        _menuController.show();
      }
    });
  }

  void _closeMenu() {
    if (_menuController.isShowing) {
      setState(_menuController.hide);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool compact = MediaQuery.sizeOf(context).width < 360;
    final bool isSelected = widget.selected != null;
    final Color fg = isSelected ? AppColors.grey0 : AppColors.grey900;
    final String buttonLabel = isSelected
        ? context.tr(
            L10nKeys.commonSharedLevelLabel,
            args: <String, Object?>{'level': widget.selected},
          )
        : context.tr(L10nKeys.commonActionsAll);
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final double controlHeight = practiceFilterControlHeight(context);

    return OverlayPortal(
      controller: _menuController,
      overlayChildBuilder: (BuildContext _) => Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeMenu,
            ),
          ),
          CompositedTransformFollower(
            link: _dropdownLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomLeft,
            followerAnchor: Alignment.topLeft,
            offset: const Offset(0, 6),
            child: _buildDropdownMenuCard(context),
          ),
        ],
      ),
      child: CompositedTransformTarget(
        link: _dropdownLink,
        child: AnimatedContainer(
          duration: animDuration,
          curve: Curves.easeOutCubic,
          height: controlHeight,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary700 : AppColors.grey0,
            borderRadius: AppRadius.smRadius,
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: AppRadius.smRadius,
            child: InkWell(
              key: widget.triggerKey,
              borderRadius: AppRadius.smRadius,
              onTap: _toggleMenu,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.smRadius,
                  border: AppBorders.solid(
                    isSelected ? AppColors.primary700 : AppColors.grey200,
                  ),
                ),
                child: Padding(
                  padding: AppSpacing.symmetric(
                    horizontal: compact ? AppSpacing.s11 : AppSpacing.s13,
                  ),
                  child: AnimatedSize(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: fg),
                      duration: animDuration,
                      curve: Curves.easeOutCubic,
                      builder: (BuildContext context, Color? animFg, _) {
                        final Color resolvedFg = animFg ?? fg;
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.tune_rounded,
                              size: 16,
                              color: resolvedFg,
                            ),
                            AppSpacing.gapW7,
                            Flexible(
                              child: Text(
                                buttonLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.custom(
                                  size: compact
                                      ? AppTextSizes.smPlus
                                      : AppTextSizes.md,
                                  weight: FontWeight.w600,
                                  height: 1.15,
                                  color: resolvedFg,
                                ),
                              ),
                            ),
                            AppSpacing.gapW6,
                            AnimatedRotation(
                              turns: _menuController.isShowing ? 0.5 : 0,
                              duration: animDuration,
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.expand_more_rounded,
                                size: 16,
                                color: resolvedFg,
                              ),
                            ),
                          ],
                        );
                      },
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

  Widget _buildDropdownMenuCard(BuildContext context) {
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: animDuration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double t, Widget? child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            alignment: Alignment.topLeft,
            scale: 0.94 + 0.06 * t,
            child: child,
          ),
        );
      },
      child: Material(
        elevation: 8,
        shadowColor: AppColors.grey900Alpha16,
        color: AppColors.grey0,
        borderRadius: AppRadius.mdRadius,
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 236,
            maxWidth: 272,
            maxHeight: 400,
          ),
          padding: AppSpacing.all6,
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdRadius,
            border: AppBorders.hairline(),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _PracticeLevelOptionRow(
                  key: const ValueKey<String>('practice-level-option-ALL'),
                  label: context.tr(L10nKeys.commonActionsAll),
                  count: widget.totalCount,
                  selected: widget.selected == null,
                  onTap: () {
                    widget.onSelected(null);
                    _closeMenu();
                  },
                ),
                for (final String lvl in widget.levels)
                  _PracticeLevelOptionRow(
                    key: ValueKey<String>('practice-level-option-$lvl'),
                    label: context.tr(
                      L10nKeys.commonSharedLevelLabel,
                      args: <String, Object?>{'level': lvl},
                    ),
                    count: widget.counts[lvl] ?? 0,
                    selected: widget.selected == lvl,
                    onTap: () {
                      widget.onSelected(widget.selected == lvl ? null : lvl);
                      _closeMenu();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PracticeLevelOptionRow extends StatelessWidget {
  const _PracticeLevelOptionRow({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.transparent,
      borderRadius: AppRadius.controlSmRadius,
      child: InkWell(
        borderRadius: AppRadius.controlSmRadius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: AppSpacing.chipCompactPadding,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.custom(
                    size: AppTextSizes.md,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary700 : AppColors.grey900,
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Text(
                '$count',
                style: AppTextStyles.tabular(
                  size: AppTextSizes.sm,
                  weight: FontWeight.w400,
                  color: AppColors.grey600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PracticeFilterIconButton extends StatelessWidget {
  const PracticeFilterIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.headerStyle = false,
    this.size,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool headerStyle;
  final double? size;

  @override
  Widget build(BuildContext context) {
    if (headerStyle) {
      final double resolvedSize = size ?? 44;
      final double radius = resolvedSize <= 38 ? 11 : 14;
      final BorderRadius borderRadius = BorderRadius.circular(radius);
      return BotanicalPressScale(
        child: Tooltip(
          message: tooltip,
          child: Semantics(
            button: true,
            label: tooltip,
            child: Container(
              width: resolvedSize,
              height: resolvedSize,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: borderRadius,
                border: Border.all(color: AppColors.grey200),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x0D183A23),
                    offset: Offset(0, 2),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: borderRadius,
                child: InkWell(
                  borderRadius: borderRadius,
                  onTap: onPressed,
                  child: Center(
                    child: Icon(
                      icon,
                      size: resolvedSize <= 38 ? 18 : 21,
                      color: AppColors.grey900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final double controlHeight = practiceFilterControlHeight(context);
    return Tooltip(
      message: tooltip,
      child: Container(
        width: controlHeight,
        height: controlHeight,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.smRadius,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.smRadius,
          child: InkWell(
            borderRadius: AppRadius.smRadius,
            onTap: onPressed,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                borderRadius: AppRadius.smRadius,
                border: AppBorders.primarySoft,
              ),
              child: Center(
                child: Icon(icon, size: 20, color: AppColors.primary800),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
