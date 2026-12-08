part of 'writing_chrome_widgets.dart';

class WritingSegmentTab {
  const WritingSegmentTab({
    required this.key,
    required this.label,
    this.icon,
    this.badgeText,
    this.badgeKey,
  });

  final Key key;
  final String label;
  final IconData? icon;
  final String? badgeText;
  final Key? badgeKey;
}

/// Thanh chuyển tab dạng viên thuốc trượt mượt theo Phương án A.
class WritingSlidingSegmentedControl extends StatelessWidget {
  const WritingSlidingSegmentedControl({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.compact = false,
  });

  final List<WritingSegmentTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (tabs.isEmpty) return const SizedBox.shrink();

    final count = tabs.length;
    final safeIndex = selectedIndex.clamp(0, count - 1);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final outerRadius = compact ? BorderRadius.circular(10) : AppRadius.pill;
    final innerRadius = compact ? BorderRadius.circular(8) : AppRadius.pill;
    final trackPadding = compact ? 3.0 : 4.0;

    return Container(
      padding: EdgeInsets.all(trackPadding),
      decoration: BoxDecoration(
        color: compact ? AppColors.grey50 : const Color(0xF0E8EEF4),
        borderRadius: outerRadius,
        border: compact
            ? null
            : Border.all(color: AppColors.grey0.withValues(alpha: 0.85)),
        boxShadow: compact
            ? null
            : const [
                BoxShadow(
                  color: Color(0x14132C1C),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          final tabWidth = maxWidth / count;
          final isNarrow = maxWidth < 330;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: _kWritingSpringCurve,
                top: 0,
                bottom: 0,
                left: tabWidth * safeIndex,
                width: tabWidth,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.grey0,
                      borderRadius: innerRadius,
                      border: compact
                          ? null
                          : Border.all(color: const Color(0xFFE4EBE6)),
                      boxShadow: [
                        BoxShadow(
                          color: compact
                              ? const Color(0x171A2029)
                              : const Color(0x1A183020),
                          blurRadius: compact ? 5 : 8,
                          offset: Offset(0, compact ? 1 : 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: _buildTabButton(
                        tab: tabs[i],
                        selected: i == safeIndex,
                        isNarrow: isNarrow,
                        radius: innerRadius,
                        onTap: () => onSelected(i),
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

  Widget _buildTabButton({
    required WritingSegmentTab tab,
    required bool selected,
    required bool isNarrow,
    required BorderRadius radius,
    required VoidCallback onTap,
  }) {
    final hasBadge = tab.badgeText != null && tab.badgeText!.trim().isNotEmpty;
    final showIcon = tab.icon != null && !(isNarrow && hasBadge);
    final labelColor = selected
        ? (compact ? AppColors.grey900 : AppColors.primary800)
        : AppColors.grey800;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: tab.key,
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 38 : 40),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 4 : 8,
                vertical: 6,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showIcon) ...[
                    Icon(tab.icon, size: isNarrow ? 14 : 16, color: labelColor),
                    SizedBox(width: isNarrow ? 4 : 6),
                  ],
                  Flexible(
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: designText(
                        isNarrow ? 12 : (compact ? 13 : 13.5),
                        weight: FontWeight.w600,
                        color: labelColor,
                        height: 1.25,
                      ),
                    ),
                  ),
                  if (hasBadge) ...[
                    SizedBox(width: isNarrow ? 4 : 6),
                    _BumpBadge(
                      key: tab.badgeKey,
                      text: tab.badgeText!.trim(),
                      backgroundColor: selected
                          ? AppColors.primary25
                          : const Color(0x121A2029),
                      textColor: selected
                          ? AppColors.primary700
                          : AppColors.grey800,
                      fontSize: isNarrow ? 10.5 : 11.5,
                      horizontalPadding: isNarrow ? 5 : 6,
                      verticalPadding: 1.5,
                      minWidth: isNarrow ? 18 : 22,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BumpBadge extends StatefulWidget {
  const _BumpBadge({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.fontSize = 11.5,
    this.horizontalPadding = 6.0,
    this.verticalPadding = 1.5,
    this.minWidth = 20.0,
    this.height,
    this.boxShadow,
  });

  final String text;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final double borderWidth;
  final double fontSize;
  final double horizontalPadding;
  final double verticalPadding;
  final double minWidth;
  final double? height;
  final List<BoxShadow>? boxShadow;

  @override
  State<_BumpBadge> createState() => _BumpBadgeState();
}

class _BumpBadgeState extends State<_BumpBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.2,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.2,
        end: 1.0,
      ).chain(CurveTween(curve: _kWritingSpringCurve)),
      weight: 55,
    ),
  ]).animate(_controller);

  bool _disableAnimations = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(covariant _BumpBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text && !_disableAnimations) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        constraints: BoxConstraints(
          minWidth: widget.minWidth,
          minHeight: widget.height ?? 0,
        ),
        height: widget.height,
        padding: EdgeInsets.symmetric(
          horizontal: widget.horizontalPadding,
          vertical: widget.verticalPadding,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: AppRadius.pill,
          border: widget.borderColor == null
              ? null
              : Border.all(
                  color: widget.borderColor!,
                  width: widget.borderWidth,
                ),
          boxShadow: widget.boxShadow,
        ),
        child: Text(
          widget.text,
          maxLines: 1,
          style: designText(
            widget.fontSize,
            weight: FontWeight.w700,
            color: widget.textColor,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Chuyển nội dung tab bằng hiệu ứng trượt ngang nhẹ theo hướng chuyển tab + fade.
class WritingDirectionalTabSwitcher extends StatefulWidget {
  const WritingDirectionalTabSwitcher({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<WritingDirectionalTabSwitcher> createState() =>
      _WritingDirectionalTabSwitcherState();
}

class _WritingDirectionalTabSwitcherState
    extends State<WritingDirectionalTabSwitcher> {
  int _direction = 1;

  @override
  void didUpdateWidget(covariant WritingDirectionalTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final keyedChild = widget.child.key != null
        ? widget.child
        : KeyedSubtree(key: ValueKey<int>(widget.index), child: widget.child);
    final activeKey = keyedChild.key;

    return AnimatedSwitcher(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 240),
      reverseDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 160),
      switchInCurve: _kWritingSpringCurve,
      switchOutCurve: Curves.easeOut,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (child, animation) {
        if (disableAnimations) return child;
        final isIncoming = child.key == activeKey;
        final offsetTween = Tween<Offset>(
          begin: Offset(isIncoming ? _direction * 0.04 : -_direction * 0.04, 0),
          end: Offset.zero,
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetTween.animate(animation),
            child: child,
          ),
        );
      },
      child: keyedChild,
    );
  }
}

enum WritingGrammarCardTone { target, mastered, warning, neutral }

/// Thẻ công thức ngữ pháp 1 lớp chuẩn bản mẫu, tách phần tên tiếng Việt và
/// công thức tiếng Anh hỗ trợ tra từ ngữ cảnh.
class WritingGrammarFormulaCard extends StatelessWidget {
  const WritingGrammarFormulaCard({
    super.key,
    required this.rawGrammarPoint,
    this.indexNumber,
    this.statusPill,
    this.evidenceSentence,
    this.feedbackVi,
    this.tone = WritingGrammarCardTone.target,
  });

  final String rawGrammarPoint;
  final int? indexNumber;
  final Widget? statusPill;
  final String? evidenceSentence;
  final String? feedbackVi;
  final WritingGrammarCardTone tone;

  (Color bg, Color border, Color titleColor, Color accentBar) _palette() {
    switch (tone) {
      case WritingGrammarCardTone.target:
      case WritingGrammarCardTone.mastered:
        return (
          const Color(0xFFFAFDFB),
          const Color(0xFFCFE9D8),
          AppColors.primary800,
          AppColors.primary500,
        );
      case WritingGrammarCardTone.warning:
        return (
          const Color(0xFFFFFDF8),
          const Color(0xFFF5DEC0),
          const Color(0xFF9A5500),
          AppColors.warning200,
        );
      case WritingGrammarCardTone.neutral:
        return (
          const Color(0xFFF9FBFD),
          AppColors.grey100,
          AppColors.grey900,
          AppColors.grey300,
        );
    }
  }

  Widget _buildIndexBadge(int index) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary50,
        borderRadius: AppRadius.xsRadius,
      ),
      child: Text(
        '$index',
        style: designText(
          12.5,
          weight: FontWeight.w800,
          color: AppColors.primary800,
          height: 1.1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, formula) = splitWritingGrammarPoint(rawGrammarPoint);
    final (bg, border, titleColor, accentBar) = _palette();
    final evidence = evidenceSentence?.trim() ?? '';
    final feedback = feedbackVi?.trim() ?? '';
    final titleStyle = designText(
      14,
      weight: FontWeight.w700,
      color: titleColor,
      height: 1.38,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (statusPill == null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (indexNumber != null) ...[
                  _buildIndexBadge(indexNumber!),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: indexNumber != null ? 1 : 0),
                    child: Text(title, style: titleStyle),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (indexNumber != null) ...[
                        _buildIndexBadge(indexNumber!),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: indexNumber != null ? 1 : 0,
                          ),
                          child: Text(title, style: titleStyle),
                        ),
                      ),
                    ],
                  ),
                  statusPill!,
                ],
              ),
            ),
          if (formula != null && formula.isNotEmpty) ...[
            const SizedBox(height: 7),
            ContextualLookupText.plain(
              formula,
              style: designText(
                15.5,
                weight: FontWeight.w600,
                color: AppColors.grey900,
                height: 1.48,
              ),
            ),
          ],
          if (evidence.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.grey0,
                borderRadius: AppRadius.tagRadius,
                border: Border.all(color: AppColors.grey100),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 3,
                      decoration: BoxDecoration(
                        color: accentBar,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ContextualLookupText.plain(
                        '“$evidence”',
                        style: designText(
                          14,
                          color: AppColors.grey900,
                          height: 1.48,
                        ).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (feedback.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              feedback,
              style: designText(13.5, color: AppColors.grey800, height: 1.48),
            ),
          ],
        ],
      ),
    );
  }
}

