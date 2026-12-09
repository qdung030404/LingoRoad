part of 'profile_settings_page.dart';

class _PermissionWarningCard extends StatelessWidget {
  const _PermissionWarningCard({
    required this.reminderTime,
    required this.onOpenSystemSettings,
  });

  final String reminderTime;
  final VoidCallback onOpenSystemSettings;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.fromLTRB(AppSpacing.s14, 0, AppSpacing.s14, AppSpacing.s12),
    child: Container(
      key: const Key('notificationPermissionBox'),
      padding: AppSpacing.fromLTRB(AppSpacing.s12, AppSpacing.s12, AppSpacing.s12, AppSpacing.xs),
      decoration: BoxDecoration(
        color: ProfilePalette.permissionBg,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(ProfilePalette.permissionBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: ProfilePalette.permissionIconBg,
              borderRadius: AppRadius.controlSmRadius,
              border: AppBorders.solid(ProfilePalette.permissionIconBorder),
            ),
            alignment: Alignment.center,
            child: const ConceptSvgIcon(
              ConceptGlyph.bellOff,
              size: 18,
              color: ProfilePalette.permissionIconFg,
            ),
          ),
          AppSpacing.gapW10,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('profile.settings.permissionMissingTitle'),
                  style: designText(
                    AppTextSizes.base,
                    weight: FontWeight.w700,
                    color: ProfilePalette.ink,
                    height: 1.35,
                  ),
                ),
                AppSpacing.gapH3,
                Text(
                  context.tr(
                    'profile.settings.permissionMissingBody',
                    args: {'time': reminderTime},
                  ),
                  style: designText(
                    AppTextSizes.smPlus,
                    color: ProfilePalette.muted,
                    height: 1.4,
                  ),
                ),
                InkWell(
                  key: const Key('openNotificationSettingsButton'),
                  borderRadius: AppRadius.xsRadius,
                  onTap: onOpenSystemSettings,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.tr('profile.settings.permissionEnableButton'),
                          style: designText(
                            AppTextSizes.md,
                            weight: FontWeight.w700,
                            color: ProfilePalette.accent,
                          ),
                        ),
                        AppSpacing.gapW6,
                        const ConceptSvgIcon(
                          ConceptGlyph.arrow,
                          size: 15,
                          color: ProfilePalette.accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReminderTimeTile extends StatelessWidget {
  const _ReminderTimeTile({required this.reminder, required this.onTap});

  final ReminderUiState reminder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('reminderTimeRow'),
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.s12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: ProfilePalette.skillIconBg,
                borderRadius: AppRadius.cardSm,
              ),
              alignment: Alignment.center,
              child: const ConceptSvgIcon(
                ConceptGlyph.clock,
                size: 20,
                color: ProfilePalette.skillIconFg,
              ),
            ),
            AppSpacing.gapW13,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.tr('profile.settings.reminderTimeTitle'),
                    style: designText(
                      16.5,
                      weight: FontWeight.w600,
                      color: ProfilePalette.ink,
                    ),
                  ),
                  if (reminder.failedTime != null) ...[
                    AppSpacing.gapH3,
                    Text(
                      context.tr(
                        'profile.settings.reminderKeepFailed',
                        args: {
                          'serverTime': reminder.serverTime,
                          'failedTime': reminder.failedTime,
                        },
                      ),
                      style: designText(
                        AppTextSizes.md,
                        color: ProfilePalette.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AppSpacing.gapW8,
            Container(
              padding: AppSpacing.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s6),
              decoration: const BoxDecoration(
                color: AppColors.primary25,
                borderRadius: AppRadius.tagRadius,
              ),
              child: Text(
                reminder.time,
                key: const Key('reminderTimeValue'),
                style:
                    designText(
                      AppTextSizes.lg,
                      weight: FontWeight.w700,
                      color: ProfilePalette.accent,
                    ).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
            AppSpacing.gapW8,
            const ConceptSvgIcon(
              ConceptGlyph.chevron,
              size: 19,
              color: AppColors.grey600,
            ),
          ],
        ),
      ),
    ),
  );
}

class _VersionCheckTile extends StatelessWidget {
  const _VersionCheckTile();

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('checkAppVersion'),
    onTap: () => AppUpdateDialog.show(context),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.s12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: ProfilePalette.skillIconBg,
                borderRadius: AppRadius.cardSm,
              ),
              child: const Icon(
                Icons.system_update_rounded,
                size: 20,
                color: ProfilePalette.skillIconFg,
              ),
            ),
            AppSpacing.gapW13,
            Expanded(
              child: Text(
                context.tr('profile.settings.checkVersion'),
                style: designText(
                  16.5,
                  weight: FontWeight.w600,
                  color: ProfilePalette.ink,
                ),
              ),
            ),
            AppSpacing.gapW8,
            const ConceptSvgIcon(
              ConceptGlyph.chevron,
              size: 19,
              color: AppColors.grey600,
            ),
          ],
        ),
      ),
    ),
  );
}

class _PasswordActionTile extends StatelessWidget {
  const _PasswordActionTile({
    required this.hasFirebaseIdentity,
    required this.busy,
    required this.onTap,
  });

  final bool hasFirebaseIdentity;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('accountPasswordActionRow'),
    onTap: busy ? null : onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.s12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: ProfilePalette.skillIconBg,
                borderRadius: AppRadius.cardSm,
              ),
              alignment: Alignment.center,
              child: const ConceptSvgIcon(
                ConceptGlyph.lock,
                size: 20,
                color: ProfilePalette.skillIconFg,
              ),
            ),
            AppSpacing.gapW13,
            Expanded(
              child: Text(
                hasFirebaseIdentity
                    ? context.tr('profile.settings.resetPassword')
                    : context.tr('profile.settings.changePassword'),
                style: designText(
                  16.5,
                  weight: FontWeight.w600,
                  color: ProfilePalette.ink,
                ),
              ),
            ),
            const ConceptSvgIcon(
              ConceptGlyph.chevron,
              size: 19,
              color: AppColors.grey600,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReminderErrorCard extends StatelessWidget {
  const _ReminderErrorCard({
    required this.message,
    required this.saving,
    required this.onRetry,
  });

  final String message;
  final bool saving;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('reminderErrorBanner'),
    padding: AppSpacing.all14,
    decoration: BoxDecoration(
      color: ProfilePalette.dangerBg,
      borderRadius: AppRadius.cardSm,
      border: AppBorders.solid(ProfilePalette.dangerBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: ProfilePalette.danger,
            ),
            AppSpacing.gapW8,
            Expanded(
              child: Text(
                message,
                style: designText(
                  AppTextSizes.md,
                  color: ProfilePalette.danger,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        AppSpacing.gapH10,
        CustomAppButton(
          key: const Key('retryReminderSaveButton'),
          text: context.tr('profile.settings.retryReminderSave'),
          isSecondary: true,
          borderRadius: AppRadius.smRadius,
          onPressed: saving ? null : onRetry,
        ),
      ],
    ),
  );
}

class _LogoutCard extends StatelessWidget {
  const _LogoutCard({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: AppRadius.pill,
      boxShadow: AppShadows.single(
        color: ProfilePalette.cardShadow,
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ),
    child: Material(
      color: ProfilePalette.paper,
      shape: StadiumBorder(
        side: AppBorders.side(ProfilePalette.logoutBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('logoutButton'),
        customBorder: const StadiumBorder(),
        hoverColor: ProfilePalette.dangerBg,
        splashColor: ProfilePalette.dangerBg,
        onTap: busy ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: AppSpacing.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: ProfilePalette.danger,
                    ),
                  )
                else
                  const _FigmaLogoutIcon(
                    size: 17,
                    color: ProfilePalette.danger,
                  ),
                AppSpacing.gapW8,
                Text(
                  context.tr('profile.settings.logout'),
                  style: designText(
                    14.5,
                    weight: FontWeight.w500,
                    color: ProfilePalette.danger,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _FigmaLogoutIcon extends StatelessWidget {
  const _FigmaLogoutIcon({required this.color, this.size = 17});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hex = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2);
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 17 17" fill="none">'
        '<path d="M6.30417 5.355C6.52375 2.805 7.83417 1.76375 10.7029 1.76375H10.795C13.9612 1.76375 15.2292 3.03167 15.2292 6.19792V10.8163C15.2292 13.9825 13.9612 15.2504 10.795 15.2504H10.7029C7.85542 15.2504 6.545 14.2233 6.31125 11.7158" stroke="#$hex" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M10.625 8.5H2.56417" stroke="#$hex" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M4.14375 6.12708L1.77083 8.5L4.14375 10.8729" stroke="#$hex" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '</svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}

class ConceptSwitchPill extends StatelessWidget {
  const ConceptSwitchPill({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 180),
      width: 48,
      height: 28,
      padding: AppSpacing.all3,
      decoration: BoxDecoration(
        color: checked ? ProfilePalette.toggleOn : ProfilePalette.toggleOff,
        borderRadius: AppRadius.pill,
      ),
      child: AnimatedAlign(
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 180),
        alignment: checked ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
