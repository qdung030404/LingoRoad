import 'package:flutter/material.dart';

import '../core/theme/app_borders.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import 'soft_botanical_header.dart';

double practiceFilterControlHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(13.5) > 22 ? 52.0 : 44.0;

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
        ? 'Cấp độ ${widget.selected}'
        : 'Tất cả';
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
            borderRadius: BorderRadius.circular(10),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              key: widget.triggerKey,
              borderRadius: BorderRadius.circular(10),
              onTap: _toggleMenu,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary700
                        : AppColors.grey200,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 11 : 13),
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
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                buttonLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontFamilyFallback:
                                      AppTextStyles.fontFallback,
                                  fontSize: compact ? 12.5 : 13.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.15,
                                  color: resolvedFg,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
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
        shadowColor: const Color(0x281A2029),
        color: AppColors.grey0,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 236,
            maxWidth: 272,
            maxHeight: 400,
          ),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: AppBorders.hairline(),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _PracticeLevelOptionRow(
                  key: const ValueKey<String>('practice-level-option-ALL'),
                  label: 'Tất cả',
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
                    label: 'Cấp độ $lvl',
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
      color: selected ? AppColors.primary25 : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontFamilyFallback: AppTextStyles.fontFallback,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary700 : AppColors.grey900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontFamilyFallback: AppTextStyles.fontFallback,
                  fontSize: 12,
                  color: AppColors.grey600,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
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
        decoration: BoxDecoration(
          color: AppColors.primary25,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onPressed,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary100),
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
