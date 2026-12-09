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
        padding: AppSpacing.cardCompactSymPadding,
        decoration: BoxDecoration(
          color: ProfilePalette.cefrGapBg,
          borderRadius: AppRadius.cardSm,
          border: AppBorders.solid(ProfilePalette.cefrGapBorder),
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
                context.tr(
                  'profile.cefr.maxLevelBadge',
                  args: {'cefr': normalizedCefr},
                ),
                style: designText(
                  AppTextSizes.base,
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
      statusText = context.tr(
        'profile.cefr.levelUpInProgress',
        args: {'from': normalizedCefr, 'to': nextCefr, 'done': done},
      );
      buttonText = context.tr(
        'profile.cefr.levelUpContinue',
        args: {'done': done},
      );
      buttonColor = AppColors.primary700;
      isOutlined = false;
    } else if (isCooldown) {
      final until = formatVietnamDateTime(overview?.cooldownUntil);
      statusText = context.tr(
        'profile.cefr.levelUpCooldown',
        args: {'from': normalizedCefr, 'to': nextCefr, 'until': until},
      );
      buttonText = context.tr('profile.cefr.levelUpViewDetail');
      buttonColor = null;
      isOutlined = true;
    } else if (isReady && milestone != null) {
      final pct = (milestone.ratio * 100).round();
      statusText = context.tr(
        'profile.cefr.levelUpReady',
        args: {'pct': pct, 'from': normalizedCefr},
      );
      buttonText = context.tr(
        'profile.cefr.levelUpAssessButton',
        args: {'from': normalizedCefr, 'to': nextCefr},
      );
      buttonColor = AppColors.primary700;
      isOutlined = false;
    } else if (milestone != null && milestone.totalLessons > 0) {
      statusText = context.tr(
        'profile.cefr.levelUpMilestoneProgress',
        args: {
          'from': normalizedCefr,
          'done': milestone.completedLessons,
          'total': milestone.totalLessons,
        },
      );
      buttonText = context.tr(
        'profile.cefr.levelUpAssessButton',
        args: {'from': normalizedCefr, 'to': nextCefr},
      );
      buttonColor = ProfilePalette.unassessedCta;
      isOutlined = false;
    } else {
      statusText = context.tr(
        'profile.cefr.levelUpDefaultStatus',
        args: {'to': nextCefr},
      );
      buttonText = context.tr(
        'profile.cefr.levelUpAssessButton',
        args: {'from': normalizedCefr, 'to': nextCefr},
      );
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
                      side: AppBorders.side(ProfilePalette.retakeButtonBorder),
                      shape: const StadiumBorder(),
                      padding: AppSpacing.symmetric(
                        horizontal: AppSpacing.s20,
                        vertical: AppSpacing.s12,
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
                      padding: AppSpacing.symmetric(
                        horizontal: AppSpacing.s20,
                        vertical: AppSpacing.s12,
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
