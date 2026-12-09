import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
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
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool isInProgress = banner.isInProgress;
    final String title = isInProgress
        ? 'Đang thi nâng bậc ${banner.fromCefr} → ${banner.toCefr}'
        : 'Sẵn sàng lên bậc ${banner.toCefr}!';
    final String subtitle = isInProgress
        ? 'Đã xong ${banner.completedStages ?? 0}/${banner.totalStages ?? 4} kỹ năng · Tiếp tục khi sẵn sàng'
        : 'Bạn đã hoàn thành ${banner.completedLessons ?? 0}/${banner.totalLessons ?? 0} bài học mốc ${banner.fromCefr}';
    final String buttonText = isInProgress
        ? 'Tiếp tục đánh giá'
        : 'Làm bài nâng bậc ${banner.toCefr}';

    return Container(
      key: const Key('levelUpHomeCard'),
      width: double.infinity,
      padding: AppSpacing.all(narrow ? 14 : 16),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(
          isInProgress ? AppColors.amber120 : AppColors.primary200,
        ),
        boxShadow: AppShadows.single(
          color: AppColors.emeraldShadow05,
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isInProgress ? AppColors.warning0 : AppColors.primary25,
                  borderRadius: AppRadius.cardSm,
                ),
                child: Icon(
                  isInProgress
                      ? Icons.timelapse_rounded
                      : Icons.workspace_premium_rounded,
                  color: isInProgress
                      ? AppColors.warning300
                      : AppColors.primary700,
                  size: 22,
                ),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.heading2.copyWith(
                        fontSize: narrow ? 15.5 : 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.grey900,
                        height: 1.25,
                      ),
                    ),
                    AppSpacing.gapH4,
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12.5,
                        color: AppColors.grey700,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapH14,
          SizedBox(
            height: 44,
            child: FilledButton(
              key: const Key('levelUpHomeCta'),
              onPressed: onOpenHub,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.grey900,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: Text(
                buttonText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.button.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card shown on the Progress -> Lộ trình tab for the learner's current CEFR level.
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

    final bool narrow = MediaQuery.sizeOf(context).width < 350;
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
    final int pct = (ratio * 100).round();
    final bool isReady = useBackendMilestone
        ? backendMilestone.isReady
        : (effectiveTotal > 0 && ratio >= 0.8);
    final bool hasActive = overview?.activeSession != null;
    final bool onCooldown = overview?.reasonCode == 'COOLDOWN_ACTIVE';
    final int activeDone = overview?.activeSession?.completedStagesCount ?? 0;

    final String title;
    final String buttonText;
    final String statusLabel;
    final String? statusMetric;
    if (hasActive) {
      title = 'Phiên nâng bậc đang mở';
      buttonText = 'Tiếp tục đánh giá ($activeDone/4)';
      statusLabel = 'Tiến độ 4 kỹ năng';
      statusMetric = '$activeDone/4 chặng';
    } else if (onCooldown) {
      final until = formatVietnamDateTime(overview?.cooldownUntil);
      title = 'Chờ mở khóa lại';
      buttonText = 'Xem chi tiết đánh giá';
      statusLabel = 'Mở thi lại từ $until (GMT+7)';
      statusMetric = effectiveTotal > 0 ? '$pct%' : null;
    } else if (isReady) {
      title = 'Sẵn sàng lên bậc $nextCefr';
      buttonText = 'Bắt đầu đánh giá lên $nextCefr';
      statusLabel = 'Đã đạt điều kiện mốc $milestoneCefr';
      statusMetric = '$effectiveCompleted/$effectiveTotal bài';
    } else {
      title = 'Đánh giá nâng bậc';
      buttonText = 'Thi thử sức lên $nextCefr';
      statusLabel = 'Ngưỡng đề xuất 80% mốc $milestoneCefr';
      statusMetric = effectiveTotal > 0
          ? '$effectiveCompleted/$effectiveTotal bài · $pct%'
          : null;
    }

    final Color iconBg = onCooldown ? AppColors.warning0 : AppColors.primary25;
    final Color iconFg = onCooldown
        ? AppColors.warning300
        : AppColors.primary700;
    final Color pillBg = onCooldown ? AppColors.warning0 : AppColors.primary25;
    final Color pillBorder = onCooldown
        ? AppColors.amber120
        : AppColors.primary200;
    final Color pillFg = onCooldown ? AppColors.amber850 : AppColors.primary700;
    final Color barBg = onCooldown ? AppColors.warning25 : AppColors.mint150;
    final Color barFg = onCooldown
        ? AppColors.warning200
        : AppColors.primary600;
    final IconData badgeIcon = hasActive
        ? Icons.timelapse_rounded
        : onCooldown
        ? Icons.schedule_rounded
        : Icons.workspace_premium_rounded;
    final double barProgress = hasActive
        ? (activeDone / 4.0).clamp(0.0, 1.0)
        : ratio;

    const stages = <(IconData, String)>[
      (Icons.menu_book_rounded, 'Đọc'),
      (Icons.headphones_rounded, 'Nghe'),
      (Icons.edit_note_rounded, 'Viết'),
      (Icons.mic_none_rounded, 'Nói'),
    ];

    return Container(
      key: const Key('levelUpMilestoneBanner'),
      width: double.infinity,
      padding: AppSpacing.all(narrow ? 14 : 16),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(
          onCooldown ? AppColors.warning25 : AppColors.grey100,
        ),
        boxShadow: AppShadows.single(
          color: AppColors.emeraldShadow05,
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: AppRadius.cardSm,
                ),
                child: Icon(badgeIcon, color: iconFg, size: 22),
              ),
              AppSpacing.gapW11,
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.heading2.copyWith(
                    fontSize: narrow ? 15.5 : 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey900,
                    height: 1.25,
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Container(
                padding: AppSpacing.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: AppRadius.pill,
                  border: AppBorders.solid(pillBorder),
                ),
                child: Text(
                  '$milestoneCefr → $nextCefr',
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12,
                    color: pillFg,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapH14,
          Row(
            children: [
              for (var i = 0; i < stages.length; i++) ...[
                if (i > 0) AppSpacing.gapW8,
                Expanded(
                  child: _LevelUpStageMiniTile(
                    icon: stages[i].$1,
                    label: stages[i].$2,
                    completed: hasActive && i < activeDone,
                    muted: onCooldown,
                  ),
                ),
              ],
            ],
          ),
          if (effectiveTotal > 0 || hasActive || onCooldown) ...[
            AppSpacing.gapH14,
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: onCooldown
                          ? AppColors.amber850
                          : isReady
                          ? AppColors.primary700
                          : AppColors.grey700,
                      height: 1.2,
                    ),
                  ),
                ),
                if (statusMetric != null) ...[
                  AppSpacing.gapW8,
                  Text(
                    statusMetric,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pillFg,
                      height: 1.2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
            if (effectiveTotal > 0 || hasActive) ...[
              AppSpacing.gapH7,
              LayoutBuilder(
                builder: (context, constraints) {
                  final double markerLeft = (constraints.maxWidth * 0.8)
                      .clamp(0.0, constraints.maxWidth - 2);
                  return SizedBox(
                    height: 7,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: AppRadius.pill,
                            child: LinearProgressIndicator(
                              value: barProgress,
                              minHeight: 7,
                              backgroundColor: barBg,
                              valueColor: AlwaysStoppedAnimation<Color>(barFg),
                            ),
                          ),
                        ),
                        if (!hasActive && !isReady)
                          Positioned(
                            left: markerLeft,
                            top: -1,
                            bottom: -1,
                            child: Container(
                              width: 2,
                              decoration: BoxDecoration(
                                color: AppColors.primary700.withValues(
                                  alpha: 0.45,
                                ),
                                borderRadius: AppRadius.pill,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
          AppSpacing.gapH14,
          SizedBox(
            height: 44,
            width: double.infinity,
            child: onCooldown
                ? OutlinedButton(
                    key: const Key('levelUpMilestoneCta'),
                    onPressed: onOpenHub,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.grey5,
                      foregroundColor: AppColors.grey900,
                      side: AppBorders.side(AppColors.grey200),
                      shape: const StadiumBorder(),
                      padding: AppSpacing.horizontal18,
                    ),
                    child: Text(
                      buttonText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.grey900,
                        height: 1.2,
                      ),
                    ),
                  )
                : FilledButton(
                    key: const Key('levelUpMilestoneCta'),
                    onPressed: onOpenHub,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                      padding: AppSpacing.horizontal18,
                    ),
                    child: Text(
                      buttonText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LevelUpStageMiniTile extends StatelessWidget {
  const _LevelUpStageMiniTile({
    required this.icon,
    required this.label,
    required this.completed,
    required this.muted,
  });

  final IconData icon;
  final String label;
  final bool completed;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final Color bg = completed
        ? AppColors.primary25
        : AppColors.grey25;
    final Color border = completed
        ? AppColors.primary200
        : AppColors.grey100;
    final Color iconColor = completed
        ? AppColors.primary700
        : muted
        ? AppColors.grey500
        : AppColors.primary700;
    final Color textColor = completed
        ? AppColors.primary700
        : muted
        ? AppColors.grey600
        : AppColors.grey800;

    return Container(
      padding: AppSpacing.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            completed ? Icons.check_circle_rounded : icon,
            size: 18,
            color: iconColor,
          ),
          AppSpacing.gapH4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: textColor,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
