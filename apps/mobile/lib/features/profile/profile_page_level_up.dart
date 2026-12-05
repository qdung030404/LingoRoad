part of 'profile_page.dart';

class _ProfileLevelUpAction extends StatelessWidget {
  const _ProfileLevelUpAction({
    required this.currentCefr,
    required this.overview,
    required this.onOpenLevelUp,
  });

  final String currentCefr;
  final LevelUpOverview? overview;
  final VoidCallback onOpenLevelUp;

  @override
  Widget build(BuildContext context) {
    final normalizedCefr = currentCefr.trim().toUpperCase();
    final nextCefr = nextCefrTier(normalizedCefr);
    if (nextCefr == null || overview?.reasonCode == 'MAX_LEVEL') {
      return Container(
        key: const Key('profileLevelUpMaxBadge'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ProfilePalette.cefrGapBg,
          borderRadius: AppRadius.cardSm,
          border: Border.all(color: ProfilePalette.cefrGapBorder),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: ProfilePalette.accent,
              size: 20,
            ),
            AppSpacing.gapSm,
            Expanded(
              child: Text(
                'Đã đạt bậc CEFR cao nhất ($normalizedCefr)',
                style: designText(
                  14,
                  weight: FontWeight.w600,
                  color: ProfilePalette.accent,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final activeSession = overview?.activeSession;
    final milestone = overview?.milestoneProgress;
    final isCooldown = overview?.reasonCode == 'COOLDOWN_ACTIVE';
    final isReady = milestone?.isReady == true;

    final String statusText;
    final String buttonText;
    final Color? buttonColor;
    final bool isOutlined;

    if (activeSession != null) {
      final done = activeSession.completedStagesCount;
      statusText =
          'Đang thi nâng bậc $normalizedCefr → $nextCefr · Đã xong $done/4 chặng';
      buttonText = 'Tiếp tục nâng bậc ($done/4)';
      buttonColor = AppColors.primary700;
      isOutlined = false;
    } else if (isCooldown) {
      final until = formatVietnamDateTime(overview?.cooldownUntil);
      statusText =
          'Mở lại thi nâng bậc $normalizedCefr → $nextCefr sau $until (GMT+7)';
      buttonText = 'Xem chi tiết nâng bậc';
      buttonColor = null;
      isOutlined = true;
    } else if (isReady && milestone != null) {
      final pct = (milestone.ratio * 100).round();
      statusText =
          'Đã hoàn thành $pct% bài học mốc $normalizedCefr · Sẵn sàng nâng bậc';
      buttonText = 'Đánh giá nâng bậc $normalizedCefr → $nextCefr';
      buttonColor = AppColors.primary700;
      isOutlined = false;
    } else if (milestone != null && milestone.totalLessons > 0) {
      statusText =
          'Tiến độ mốc $normalizedCefr: ${milestone.completedLessons}/${milestone.totalLessons} bài học · Có thể thi vượt cấp';
      buttonText = 'Đánh giá nâng bậc $normalizedCefr → $nextCefr';
      buttonColor = ProfilePalette.unassessedCta;
      isOutlined = false;
    } else {
      statusText = 'Hoàn thành 4 chặng để nâng bậc chính thức lên $nextCefr';
      buttonText = 'Đánh giá nâng bậc $normalizedCefr → $nextCefr';
      buttonColor = ProfilePalette.unassessedCta;
      isOutlined = false;
    }

    return Column(
      key: const Key('profileLevelUpSection'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          statusText,
          style: designText(
            13,
            weight: FontWeight.w500,
            color: ProfilePalette.muted,
            height: 1.35,
          ),
        ),
        AppSpacing.gapSm,
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: SizedBox(
            width: double.infinity,
            child: isOutlined
                ? OutlinedButton(
                    key: const Key('profileLevelUpButton'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      backgroundColor: ProfilePalette.paper,
                      foregroundColor: ProfilePalette.ink,
                      side: const BorderSide(
                        color: ProfilePalette.retakeButtonBorder,
                      ),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: onOpenLevelUp,
                    child: Text(
                      buttonText,
                      textAlign: TextAlign.center,
                      style: designText(
                        14.5,
                        weight: FontWeight.w600,
                        color: ProfilePalette.ink,
                        height: 1.2,
                      ),
                    ),
                  )
                : ElevatedButton(
                    key: const Key('profileLevelUpButton'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      backgroundColor: buttonColor,
                      foregroundColor: AppColors.grey0,
                      elevation: 0,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: onOpenLevelUp,
                    child: Text(
                      buttonText,
                      textAlign: TextAlign.center,
                      style: designText(
                        14.5,
                        weight: FontWeight.w700,
                        color: AppColors.grey0,
                        height: 1.2,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
