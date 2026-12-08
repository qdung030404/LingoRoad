part of 'cefr_milestone_detail_page.dart';

class _SkillSectionData {
  const _SkillSectionData({
    required this.filter,
    required this.title,
    required this.emptyMessage,
    required this.tiles,
    required this.loading,
  });

  final _MilestoneFilter filter;
  final String title;
  final String emptyMessage;
  final List<Widget> tiles;
  final bool loading;
}

class _CefrMilestoneBadge extends StatelessWidget {
  const _CefrMilestoneBadge({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primary25,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.primary50),
    ),
    child: Text(
      level,
      style: AppTextStyles.caption.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.primary700,
        height: 1.2,
      ),
    ),
  );
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableAnim
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary700 : AppColors.grey25,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.primary700 : AppColors.grey100,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.grey0 : AppColors.grey900,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySkillCard extends StatelessWidget {
  const _EmptySkillCard({required this.visual, required this.message});

  final _SkillVisual visual;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.grey0,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.grey100),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.grey50,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(visual.icon, size: 18, color: AppColors.grey700),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.body.copyWith(
              fontSize: 13.5,
              color: AppColors.grey800,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MilestoneItemTile extends StatelessWidget {
  const _MilestoneItemTile({
    required this.tileKey,
    required this.visual,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onTap,
    this.locked = false,
  });

  final Key tileKey;
  final _SkillVisual visual;
  final String title;
  final String subtitle;
  final _StatusPillSpec status;
  final bool locked;
  final VoidCallback onTap;

  (Color bg, Color border, Color fg) _pillColors() => switch (status.tone) {
    _MilestoneStatusTone.positive => (
      AppColors.primary25,
      AppColors.primary50,
      AppColors.primary700,
    ),
    _MilestoneStatusTone.active => (
      AppColors.warning0,
      AppColors.warning25,
      const Color(0xFF9A5500),
    ),
    _MilestoneStatusTone.muted => (
      AppColors.grey50,
      AppColors.grey100,
      AppColors.grey800,
    ),
    _MilestoneStatusTone.neutral => (
      AppColors.grey25,
      AppColors.grey100,
      AppColors.grey800,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (Color pillBg, Color pillBorder, Color pillFg) = _pillColors();
    return ProgressPressScale(
      pressedScale: 0.985,
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.grey0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.grey100),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: tileKey,
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: locked ? AppColors.grey50 : visual.iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    visual.icon,
                    size: 19,
                    color: locked ? AppColors.grey700 : visual.iconFg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey900,
                          height: 1.3,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: AppColors.grey800,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 104),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: pillBorder),
                    ),
                    child: Text(
                      status.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: pillFg,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  locked
                      ? Icons.lock_outline_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.grey600,
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
