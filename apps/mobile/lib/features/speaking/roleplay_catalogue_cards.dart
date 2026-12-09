part of 'roleplay_pages.dart';

class _CustomRoleplayPromoCard extends StatelessWidget {
  const _CustomRoleplayPromoCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.grey0, AppColors.mint45],
        ),
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(AppColors.primary200, width: 1.2),
        boxShadow: AppShadows.emeraldSoft,
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: AppRadius.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('roleplay-create-custom-card'),
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.fromLTRB(
              AppSpacing.md,
              AppSpacing.s14,
              AppSpacing.md,
              AppSpacing.s14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/illustrations/roleplay-custom.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                      cacheWidth: 220,
                    ),
                    AppSpacing.gapW14,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: AppSpacing.symmetric(
                              horizontal: AppSpacing.s9,
                              vertical: AppSpacing.s3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary25,
                              borderRadius: AppRadius.pill,
                              border: AppBorders.solid(
                                AppColors.primary200.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 12,
                                  color: AppColors.primary700,
                                ),
                                AppSpacing.gapW4,
                                Flexible(
                                  child: Text(
                                    context.tr('speaking.roleplay.aiAutoDesign'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: designText(
                                      10.5,
                                      weight: FontWeight.w700,
                                      color: AppColors.primary700,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppSpacing.gapH6,
                          Text(
                            context.tr('speaking.roleplay.createCustomTitle'),
                            style: designHeading(17, height: 1.25).copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          AppSpacing.gapH4,
                          Text(
                            context.tr('speaking.roleplay.createCustomDesc'),
                            style: designText(
                              13,
                              color: AppColors.grey700,
                              height: 1.38,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH14,
                SizedBox(
                  height: AppSpacing.s44 + AppSpacing.xxs,
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('roleplay-create-custom-cta'),
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      padding: AppSpacing.horizontal18,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: AppColors.primary300,
                        ),
                        AppSpacing.gapW8,
                        Flexible(
                          child: Text(
                            context.tr('speaking.roleplay.createNewScenario'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              14.5,
                              weight: FontWeight.w600,
                              color: AppColors.white,
                              height: 1.2,
                            ),
                          ),
                        ),
                        AppSpacing.gapW6,
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 17,
                          color: AppColors.white.withValues(alpha: 0.85),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleplayGridCard extends StatelessWidget {
  const _RoleplayGridCard({
    required this.item,
    required this.compact,
    required this.onTap,
    this.onDelete,
  });

  final Json item;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final code = item['code']?.toString() ?? '';
    final iconKey = item['iconKey']?.toString();
    final isCustom = item['isCustom'] == true || code.startsWith('roleplay-custom-');
    final title = item['title']?.toString() ?? item['text']?.toString() ?? '';
    final badgeLabel = item['badgeLabel']?.toString();
    final cefr = item['cefrLevel']?.toString() ?? 'A1';
    final total = (item['totalTasks'] as num?)?.toInt() ?? 3;
    final best = (item['bestCompletedTasks'] as num?)?.toInt() ?? 0;
    final attempts = (item['attemptCount'] as num?)?.toInt() ?? 0;
    final allDone = total > 0 && best >= total;
    final cartoonAsset = roleplayCartoonAsset(code, iconKey: iconKey);

    Widget statusBadge;
    if (attempts > 0 || best > 0) {
      statusBadge = Container(
        padding: AppSpacing.chipMdPadding,
        decoration: BoxDecoration(
          color: allDone ? AppColors.primary25 : AppColors.grey50,
          borderRadius: AppRadius.pill,
          border: AppBorders.solid(
            allDone ? AppColors.primary200 : AppColors.grey200,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 14,
              color: allDone ? AppColors.primary600 : AppColors.grey700,
            ),
            AppSpacing.gapW4,
            Text(
              '$best/$total',
              maxLines: 1,
              softWrap: false,
              style: designText(
                12,
                weight: FontWeight.w700,
                color: allDone ? AppColors.primary700 : AppColors.grey800,
              ),
            ),
          ],
        ),
      );
    } else if (isCustom) {
      statusBadge = Container(
        padding: AppSpacing.chipSmPadding,
        decoration: const BoxDecoration(
          color: AppColors.primary25,
          borderRadius: AppRadius.pill,
          border: AppBorders.primaryLight,
        ),
        child: Text(
          context.tr(
            'speaking.roleplay.customShortBadge',
            args: <String, Object?>{'cefr': cefr},
          ),
          maxLines: 1,
          softWrap: false,
          style: designText(
            11,
            weight: FontWeight.w700,
            color: AppColors.primary700,
          ),
        ),
      );
    } else if (badgeLabel != null && badgeLabel.isNotEmpty) {
      statusBadge = Container(
        padding: AppSpacing.badgePadding,
        decoration: const BoxDecoration(
          color: AppColors.primary500,
          borderRadius: AppRadius.pill,
        ),
        child: Text(
          badgeLabel.toUpperCase(),
          maxLines: 1,
          softWrap: false,
          style: designText(11, weight: FontWeight.w700, color: AppColors.white),
        ),
      );
    } else {
      statusBadge = Container(
        padding: AppSpacing.chipMdPadding,
        decoration: const BoxDecoration(
          color: AppColors.grey50,
          borderRadius: AppRadius.pill,
          border: AppBorders.outline,
        ),
        child: Text(
          cefr,
          maxLines: 1,
          softWrap: false,
          style: designText(
            12,
            weight: FontWeight.w600,
            color: AppColors.grey800,
          ),
        ),
      );
    }

    final thumbSize = compact ? 64.0 : 76.0;
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 156 : 172),
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        boxShadow: AppShadows.cardMedium,
      ),
      child: Material(
        color: AppColors.grey0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: AppBorders.side(
            allDone ? AppColors.primary200 : AppColors.grey100,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                child: InkWell(
                  key: ValueKey(
                    'roleplay-card-${code.isNotEmpty ? code : item['id']}',
                  ),
                  onTap: onTap,
                  child: Padding(
                    padding: AppSpacing.fromLTRB(
                      compact ? AppSpacing.s12 : AppSpacing.s14,
                      compact ? AppSpacing.s12 : AppSpacing.s14,
                      compact ? AppSpacing.sm : AppSpacing.s10,
                      compact ? AppSpacing.s10 : AppSpacing.s12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: AppSpacing.only(
                            right: onDelete != null
                                ? AppSpacing.s28
                                : AppSpacing.xs,
                          ),
                          child: Text(
                            title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              compact ? 15 : 16,
                              color: AppColors.grey900,
                              height: 1.28,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        AppSpacing.gapH10,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Padding(
                                padding: AppSpacing.only(bottom: AppSpacing.xxs),
                                child: statusBadge,
                              ),
                            ),
                            Semantics(
                              image: true,
                              label: title,
                              child: Image.asset(
                                cartoonAsset,
                                width: thumbSize,
                                height: thumbSize,
                                fit: BoxFit.contain,
                                cacheWidth: 256,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onDelete != null)
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  key: ValueKey('roleplay-delete-${item['id']}'),
                  tooltip: context.tr('speaking.roleplay.deleteCustomTooltip'),
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 30,
                  ),
                  padding: AppSpacing.zero,
                  onPressed: onDelete,
                  icon: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: AppColors.grey50,
                      shape: BoxShape.circle,
                      border: AppBorders.outline,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppColors.grey700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

