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
        border: Border.all(
          color: isInProgress ? AppColors.warning200 : AppColors.primary300,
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
        ? backendMilestone.ratio
        : (effectiveTotal > 0 ? effectiveCompleted / effectiveTotal : 0);
    final bool isReady = useBackendMilestone
        ? backendMilestone.isReady
        : (effectiveTotal > 0 && ratio >= 0.8);
    final bool hasActive = overview?.activeSession != null;
    final bool onCooldown = overview?.reasonCode == 'COOLDOWN_ACTIVE';

    final String title;
    final String subtitle;
    final String buttonText;
    if (hasActive) {
      final done = overview!.activeSession!.completedStagesCount;
      title = 'Phiên nâng bậc $milestoneCefr → $nextCefr đang mở';
      subtitle = 'Đã hoàn thành $done/4 kỹ năng. Bạn có thể làm tiếp bất kỳ lúc nào.';
      buttonText = 'Tiếp tục đánh giá ($done/4)';
    } else if (onCooldown) {
      final until = formatVietnamDateTime(overview?.cooldownUntil);
      title = 'Đang chờ mở khóa lại $milestoneCefr → $nextCefr';
      subtitle = 'Bạn có thể thi lại vào $until (GMT+7) (hoặc hoàn thành ≥ 80% bài học nếu từng thi vượt cấp).';
      buttonText = 'Xem chi tiết đánh giá';
    } else if (isReady) {
      title = 'Đủ điều kiện nâng bậc lên $nextCefr!';
      subtitle = 'Đã đạt ${(ratio * 100).round()}% bài học mốc $milestoneCefr. Vượt qua 4 chặng để nâng bậc chính thức.';
      buttonText = 'Bắt đầu đánh giá nâng bậc $nextCefr';
    } else {
      title = 'Thử sức nâng bậc $milestoneCefr → $nextCefr';
      subtitle = 'Hoàn thành ≥ 80% bài học ($effectiveCompleted/$effectiveTotal) để nhận nhắc mốc, hoặc thi vượt cấp ngay.';
      buttonText = 'Thi thử sức lên $nextCefr';
    }

    return Container(
      key: const Key('levelUpMilestoneBanner'),
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: isReady || hasActive ? AppColors.primary25 : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: isReady || hasActive
            ? Border.all(color: AppColors.primary300)
            : AppBorders.hairline(),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isReady || hasActive
                      ? AppColors.primary700
                      : AppColors.grey100,
                  borderRadius: AppRadius.tagRadius,
                ),
                child: Text(
                  '$milestoneCefr → $nextCefr',
                  style: AppTextStyles.caption.copyWith(
                    color: isReady || hasActive
                        ? AppColors.grey0
                        : AppColors.grey800,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.grey900,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            subtitle,
            style: AppTextStyles.body.copyWith(color: AppColors.grey700),
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const Key('levelUpMilestoneCta'),
            text: buttonText,
            isSecondary: !isReady && !hasActive && !onCooldown,
            onPressed: onOpenHub,
          ),
        ],
      ),
    );
  }
}
