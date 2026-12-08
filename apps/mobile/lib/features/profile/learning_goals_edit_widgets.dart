part of 'learning_goals_edit_page.dart';

class _PurposeOptionCard extends StatelessWidget {
  const _PurposeOptionCard({
    super.key,
    required this.glyph,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ConceptGlyph glyph;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.primary25 : AppColors.grey5,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardSm,
        side: AppBorders.side(
          selected ? AppColors.primary : ProfilePalette.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardSm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: AppSpacing.tileMdPadding,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary50 : AppColors.grey50,
                    borderRadius: AppRadius.smRadius,
                  ),
                  alignment: Alignment.center,
                  child: ConceptSvgIcon(
                    glyph,
                    size: 18,
                    color: selected ? ProfilePalette.accent : AppColors.grey700,
                  ),
                ),
                AppSpacing.gapW10,
                Expanded(
                  child: Text(
                    label,
                    softWrap: true,
                    style: designText(
                      AppTextSizes.lg,
                      weight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? ProfilePalette.accent : ProfilePalette.ink,
                      height: 1.25,
                    ),
                  ),
                ),
                if (selected) ...[
                  AppSpacing.gapW6,
                  Container(
                    width: 8.5,
                    height: 8.5,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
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

class _SkillKindCard extends StatelessWidget {
  const _SkillKindCard({
    super.key,
    required this.kind,
    required this.glyph,
    required this.label,
    required this.rank,
    required this.onTap,
  });
  final String kind;
  final ConceptGlyph glyph;
  final String label;
  final int? rank;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final selected = rank != null;
    final isPrimary = rank == 1;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: isPrimary
            ? AppColors.primary25
            : selected
            ? AppColors.mint15
            : AppColors.grey5,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardSm,
          side: AppBorders.side(
            isPrimary
                ? AppColors.primary
                : selected
                ? AppColors.primary200
                : ProfilePalette.line,
            width: isPrimary ? 1.6 : (selected ? 1.3 : 1),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardSm,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: AppSpacing.tileMdPadding,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary50 : AppColors.grey50,
                      borderRadius: AppRadius.smRadius,
                    ),
                    alignment: Alignment.center,
                    child: ConceptSvgIcon(
                      glyph,
                      size: 18,
                      color: selected ? ProfilePalette.accent : AppColors.grey700,
                    ),
                  ),
                  AppSpacing.gapW10,
                  Expanded(
                    child: Text(
                      label,
                      softWrap: true,
                      style: designText(
                        AppTextSizes.lg,
                        weight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected
                            ? ProfilePalette.accent
                            : ProfilePalette.ink,
                        height: 1.25,
                      ),
                    ),
                  ),
                  AppSpacing.gapW6,
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isPrimary
                          ? AppColors.primary
                          : selected
                          ? AppColors.primary50
                          : AppColors.transparent,
                      shape: BoxShape.circle,
                      border: isPrimary
                          ? null
                          : AppBorders.solid(
                              selected ? AppColors.primary : AppColors.grey300,
                              width: 1.5,
                            ),
                    ),
                    alignment: Alignment.center,
                    child: selected
                        ? Text(
                            '$rank',
                            style: designText(
                              AppTextSizes.mdSm,
                              weight: FontWeight.w800,
                              color: isPrimary
                                  ? AppColors.white
                                  : ProfilePalette.accent,
                              height: 1.1,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          )
                        : null,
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

class _GoalsErrorBanner extends StatelessWidget {
  const _GoalsErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: AppSpacing.all14,
      decoration: const BoxDecoration(
        color: AppColors.error0,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.errorSoft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: ProfilePalette.danger,
          ),
          AppSpacing.gapW10,
          Expanded(
            child: Text(
              message,
              style: designText(
                AppTextSizes.base,
                color: ProfilePalette.danger,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ConflictResolutionCard extends StatelessWidget {
  const _ConflictResolutionCard({
    required this.conflict,
    required this.onUseServer,
  });
  final _GoalConflictSnapshot conflict;
  final VoidCallback? onUseServer;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      key: const Key('goalsConflictBox'),
      padding: AppSpacing.all14,
      decoration: BoxDecoration(
        color: ProfilePalette.permissionBg,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(ProfilePalette.permissionBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Thiết lập vừa thay đổi trên thiết bị khác',
            style: designText(
              AppTextSizes.base,
              weight: FontWeight.w600,
              color: ProfilePalette.ink,
            ),
          ),
          AppSpacing.gapH6,
          Text(
            'Lựa chọn đang sửa của bạn (trái) khác với bản mới trên máy chủ (phải):',
            style: designText(
              AppTextSizes.base,
              color: ProfilePalette.muted,
              height: 1.4,
            ),
          ),
          AppSpacing.gapH6,
          for (final diff in conflict.diffs)
            Padding(
              padding: AppSpacing.bottom4,
              child: Text(
                '• ${diff.label}: ${diff.draftValue} ↔ ${diff.serverValue}',
                style: designText(
                  AppTextSizes.base,
                  color: ProfilePalette.ink,
                  height: 1.4,
                ),
              ),
            ),
          AppSpacing.gapH10,
          CustomAppButton(
            key: const Key('goalsUseServerButton'),
            text: 'Tải bản mới từ máy chủ',
            isSecondary: true,
            onPressed: onUseServer,
          ),
        ],
      ),
    ),
  );
}
