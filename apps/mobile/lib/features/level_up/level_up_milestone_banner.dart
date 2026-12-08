import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import 'level_up_models.dart';

/// Compact Home card shown ONLY when a level-up session is active or milestone reached >= 80%.
class LevelUpHomeCard extends StatelessWidget {
  const LevelUpHomeCard({
    super.key,
    required this.banner,
    required this.onOpenHub,
  });

  final LevelUpBannerInfo banner;
  final VoidCallback onOpenHub;

  @override
  Widget build(BuildContext context) {
    final isInProgress = banner.isInProgress;
    final title = isInProgress
        ? 'Đang thi nâng bậc ${banner.fromCefr} → ${banner.toCefr}'
        : 'Sẵn sàng lên bậc ${banner.toCefr}!';
    final subtitle = isInProgress
        ? 'Đã xong ${banner.completedStages ?? 0}/${banner.totalStages ?? 4} kỹ năng · Tiếp tục khi sẵn sàng'
        : 'Bạn đã hoàn thành ${banner.completedLessons ?? 0}/${banner.totalLessons ?? 0} bài học mốc ${banner.fromCefr}';
    final buttonText = isInProgress
        ? 'Tiếp tục đánh giá'
        : 'Làm bài nâng bậc ${banner.toCefr}';

    return Container(
      key: const Key('levelUpHomeCard'),
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: isInProgress ? AppColors.warning0 : AppColors.primary25,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(
          isInProgress ? AppColors.warning200 : AppColors.primary300,
        ),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isInProgress
                      ? AppColors.warning200
                      : AppColors.primary700,
                  borderRadius: AppRadius.tagRadius,
                ),
                child: Icon(
                  isInProgress
                      ? Icons.timelapse_rounded
                      : Icons.workspace_premium_rounded,
                  color: AppColors.grey0,
                  size: 22,
                ),
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.heading2.copyWith(
                        color: AppColors.grey900,
                      ),
                    ),
                    AppSpacing.gapXs,
                    Text(
                      subtitle,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.grey800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const Key('levelUpHomeCta'),
            text: buttonText,
            onPressed: onOpenHub,
          ),
        ],
      ),
    );
  }
}

/// Banner embedded on CefrMilestoneDetailPage for the learner's current CEFR level.
class LevelUpMilestoneBanner extends StatelessWidget {
  const LevelUpMilestoneBanner({
    super.key,
    required this.milestoneCefr,
    required this.completedCount,
    required this.totalCount,
    required this.onOpenHub,
    this.overview,
  });

  final String milestoneCefr;
  final int completedCount;
  final int totalCount;
  final VoidCallback onOpenHub;
  final LevelUpOverview? overview;

  @override
  Widget build(BuildContext context) {
    final nextCefr = nextCefrTier(milestoneCefr);
    if (nextCefr == null) return const SizedBox.shrink();

    final backendMilestone = overview?.milestoneProgress;
    final useBackendMilestone =
        backendMilestone != null && backendMilestone.cefrLevel == milestoneCefr;
    final effectiveCompleted = useBackendMilestone
        ? backendMilestone.completedLessons
        : completedCount;
    final effectiveTotal = useBackendMilestone
        ? backendMilestone.totalLessons
        : totalCount;
    final double ratio = useBackendMilestone
        ? backendMilestone.ratio.clamp(0.0, 1.0)
        : (effectiveTotal > 0
              ? (effectiveCompleted / effectiveTotal).clamp(0.0, 1.0)
              : 0.0);
    final bool isReady = useBackendMilestone
        ? backendMilestone.isReady
        : (effectiveTotal > 0 && ratio >= 0.8);
    final bool hasActive = overview?.activeSession != null;
    final bool onCooldown = overview?.reasonCode == 'COOLDOWN_ACTIVE';
    final int activeDone = overview?.activeSession?.completedStagesCount ?? 0;

    final String title;
    final String subtitle;
    final String buttonText;
    final String? progressBadgeText;
    if (hasActive) {
      title = 'Phiên nâng bậc $milestoneCefr → $nextCefr đang mở';
      subtitle =
          'Đã hoàn thành $activeDone/4 kỹ năng. Bạn có thể làm tiếp bất kỳ lúc nào.';
      buttonText = 'Tiếp tục đánh giá ($activeDone/4)';
      progressBadgeText = '$activeDone/4 kỹ năng';
    } else if (onCooldown) {
      final until = formatVietnamDateTime(overview?.cooldownUntil);
      title = 'Đang chờ mở khóa lại $milestoneCefr → $nextCefr';
      subtitle =
          'Bạn có thể thi lại vào $until (GMT+7) (hoặc đạt ≥ 80% bài học nếu từng thi vượt cấp).';
      buttonText = 'Xem chi tiết đánh giá';
      progressBadgeText = effectiveTotal > 0
          ? '$effectiveCompleted/$effectiveTotal bài'
          : null;
    } else if (isReady) {
      title = 'Đủ điều kiện nâng bậc lên $nextCefr!';
      subtitle =
          'Đã đạt ${(ratio * 100).round()}% bài học mốc $milestoneCefr. Vượt qua 4 chặng để nâng bậc chính thức.';
      buttonText = 'Bắt đầu đánh giá nâng bậc $nextCefr';
      progressBadgeText = '$effectiveCompleted/$effectiveTotal bài · ${(ratio * 100).round()}%';
    } else {
      title = 'Thử sức nâng bậc $milestoneCefr → $nextCefr';
      subtitle =
          'Đạt ≥ 80% bài học để nhận nhắc mốc, hoặc thử sức vượt cấp qua 4 kỹ năng ngay.';
      buttonText = 'Thi thử sức lên $nextCefr';
      progressBadgeText = effectiveTotal > 0
          ? '$effectiveCompleted/$effectiveTotal bài · ${(ratio * 100).round()}%'
          : null;
    }

    final List<Color> gradientColors = onCooldown
        ? const [AppColors.grey0, AppColors.amber15]
        : const [AppColors.grey0, AppColors.mint60];
    final Color borderColor = onCooldown
        ? AppColors.warning200
        : (isReady || hasActive ? AppColors.primary300 : AppColors.primary200);
    final IconData badgeIcon = hasActive
        ? Icons.timelapse_rounded
        : onCooldown
        ? Icons.schedule_rounded
        : Icons.workspace_premium_rounded;
    final double barProgress = hasActive
        ? (activeDone / 4.0).clamp(0.0, 1.0)
        : ratio;

    return Container(
      key: const Key('levelUpMilestoneBanner'),
      width: double.infinity,
      padding: AppSpacing.fromLTRB(
        AppSpacing.s14,
        AppSpacing.s13,
        AppSpacing.s14,
        AppSpacing.s13,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(borderColor, width: 1.2),
        boxShadow: [
          AppShadows.box(
            color: AppColors.primary900.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: onCooldown
                        ? const [AppColors.warning200, AppColors.warning300]
                        : const [AppColors.primary600, AppColors.primary800],
                  ),
                  borderRadius: AppRadius.cardCompactRadius,
                  boxShadow: [
                    AppShadows.box(
                      color: (onCooldown
                              ? AppColors.warning200
                              : AppColors.primary700)
                          .withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(badgeIcon, color: AppColors.grey0, size: 22),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: AppSpacing.symmetric(
                            horizontal: 8.5,
                            vertical: AppSpacing.s3,
                          ),
                          decoration: BoxDecoration(
                            color: onCooldown
                                ? AppColors.warning0
                                : AppColors.primary25,
                            borderRadius: AppRadius.pill,
                            border: AppBorders.solid(
                              onCooldown
                                  ? AppColors.warning200
                                  : AppColors.primary200,
                            ),
                          ),
                          child: Text(
                            '$milestoneCefr → $nextCefr',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11,
                              color: onCooldown
                                  ? AppColors.warning300
                                  : AppColors.primary700,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                        ),
                        if (progressBadgeText != null)
                          Text(
                            progressBadgeText,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11.5,
                              color: AppColors.grey700,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                    AppSpacing.gapH5,
                    Text(
                      title,
                      style: AppTextStyles.bodyStrong.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.grey900,
                        height: 1.25,
                      ),
                    ),
                    AppSpacing.gapH3,
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12.5,
                        color: AppColors.grey700,
                        height: 1.36,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (effectiveTotal > 0 || hasActive) ...[
            AppSpacing.gapH11,
            ClipRRect(
              borderRadius: AppRadius.pill,
              child: LinearProgressIndicator(
                value: barProgress,
                minHeight: 5.5,
                backgroundColor: onCooldown
                    ? AppColors.warning0
                    : AppColors.primary50,
                valueColor: AlwaysStoppedAnimation<Color>(
                  onCooldown ? AppColors.warning200 : AppColors.primary600,
                ),
              ),
            ),
          ],
          AppSpacing.gapH12,
          SizedBox(
            height: AppSpacing.s44,
            width: double.infinity,
            child: onCooldown
                ? OutlinedButton(
                    key: const Key('levelUpMilestoneCta'),
                    onPressed: onOpenHub,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.grey0,
                      foregroundColor: AppColors.grey900,
                      side: AppBorders.outlineSide,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: AppSpacing.screenPadding,
                    ),
                    child: Text(
                      buttonText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        fontSize: AppTextSizes.base,
                        fontWeight: FontWeight.w600,
                        color: AppColors.grey900,
                      ),
                    ),
                  )
                : FilledButton(
                    key: const Key('levelUpMilestoneCta'),
                    onPressed: onOpenHub,
                    style: FilledButton.styleFrom(
                      backgroundColor: isReady || hasActive
                          ? AppColors.primary700
                          : AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: AppSpacing.horizontal18,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isReady
                              ? Icons.emoji_events_rounded
                              : Icons.bolt_rounded,
                          size: 17,
                          color: isReady
                              ? AppColors.amber90
                              : AppColors.primary300,
                        ),
                        AppSpacing.gapW7,
                        Flexible(
                          child: Text(
                            buttonText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.button.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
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
    );
  }
}
