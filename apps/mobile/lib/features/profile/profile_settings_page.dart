import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/l10n_keys.dart';
import '../../core/l10n/language_picker_sheet.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_settings_tile.dart';
import '../auth/session_controller.dart';
import '../common.dart';
import '../dictionary/dictionary_settings_tile.dart';
import '../dictionary/offline_dictionary_controller.dart';
import 'app_update_dialog.dart';
import 'cefr_road_chart.dart';
import 'profile_constants.dart';
import 'profile_page.dart';
import 'reminder_coordinator.dart';

part 'profile_settings_widgets.dart';

class ProfileSettingsSection extends StatefulWidget {
  const ProfileSettingsSection({
    super.key,
    required this.session,
    required this.reminderCoordinator,
    required this.isGoogle,
    required this.hasFirebaseIdentity,
    required this.onPickTime,
    required this.onOpenChangePassword,
    this.aiTutorBubbleEnabled,
    this.onToggleAiTutorBubble,
    this.offlineDictionary,
    this.localeController,
  });

  final SessionController session;
  final ReminderCoordinator reminderCoordinator;
  final bool isGoogle;
  final bool hasFirebaseIdentity;
  final Future<void> Function(BuildContext context) onPickTime;
  final VoidCallback onOpenChangePassword;
  final ValueListenable<bool>? aiTutorBubbleEnabled;
  final ValueChanged<bool>? onToggleAiTutorBubble;
  final OfflineDictionaryController? offlineDictionary;
  final LocaleController? localeController;

  @override
  State<ProfileSettingsSection> createState() => _ProfileSettingsSectionState();
}

class _ProfileSettingsSectionState extends State<ProfileSettingsSection> {
  bool _busy = false;

  void _showFeedback(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: designText(
              14,
              weight: FontWeight.w500,
              color: AppColors.grey0,
            ),
          ),
          backgroundColor: isError ? ProfilePalette.danger : ProfilePalette.ink,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2500),
          margin: AppSpacing.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.s12,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.cardRadius,
          ),
        ),
      );
  }

  Future<void> _resetPasswordViaEmail() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.session.resetPassword(
        widget.session.user!['email'] as String,
      );
      if (mounted) {
        _showFeedback(context.tr('profile.settings.resetPasswordSent'));
      }
    } catch (e) {
      if (mounted) {
        _showFeedback(errorMessage(e), isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.session.logout();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rem = widget.reminderCoordinator.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionHeader(
          title: context.tr('profile.settings.sectionTitle'),
        ),
        AppSpacing.gapH10,
        Container(
          decoration: BoxDecoration(
            color: ProfilePalette.paper,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.solid(ProfilePalette.heroBorder),
            boxShadow: AppShadows.single(
              color: ProfilePalette.cardShadow,
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.aiTutorBubbleEnabled != null &&
                  widget.onToggleAiTutorBubble != null) ...[
                AiTutorSettingsTile(
                  enabledListenable: widget.aiTutorBubbleEnabled!,
                  onToggle: widget.onToggleAiTutorBubble!,
                  switchBuilder: (enabled) =>
                      ConceptSwitchPill(checked: enabled),
                ),
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: ProfilePalette.line,
                ),
              ],
              if (widget.offlineDictionary != null) ...[
                DictionarySettingsTile(
                  controller: widget.offlineDictionary!,
                  switchBuilder: (enabled) =>
                      ConceptSwitchPill(checked: enabled),
                ),
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: ProfilePalette.line,
                ),
              ],
              if ((widget.localeController ?? LocaleScope.maybeOf(context))
                  case final LocaleController localeCtrl) ...[
                _LanguageActionTile(controller: localeCtrl),
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: ProfilePalette.line,
                ),
              ],
              _ReminderToggleTile(
                reminder: rem,
                onToggle: (val) => widget.reminderCoordinator.setEnabled(val),
              ),
              if (rem.needsPermissionBanner)
                _PermissionWarningCard(
                  reminderTime: rem.time,
                  onOpenSystemSettings:
                      widget.reminderCoordinator.refreshPermissionAndSchedule,
                ),
              if (rem.enabled) ...[
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: ProfilePalette.line,
                ),
                _ReminderTimeTile(
                  reminder: rem,
                  onTap: () => widget.onPickTime(context),
                ),
              ],
              if (!kIsWeb &&
                  defaultTargetPlatform == TargetPlatform.android) ...[
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: ProfilePalette.line,
                ),
                const _VersionCheckTile(),
              ],
              if (!widget.isGoogle) ...[
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: ProfilePalette.line,
                ),
                _PasswordActionTile(
                  hasFirebaseIdentity: widget.hasFirebaseIdentity,
                  busy: _busy,
                  onTap: widget.hasFirebaseIdentity
                      ? _resetPasswordViaEmail
                      : widget.onOpenChangePassword,
                ),
              ],
            ],
          ),
        ),
        if (rem.errorMessage != null) ...[
          AppSpacing.gapH12,
          _ReminderErrorCard(
            message: rem.errorMessage!,
            saving: rem.saving,
            onRetry: widget.reminderCoordinator.retryLastFailed,
          ),
        ],
        AppSpacing.gapH12,
        _LogoutCard(busy: _busy, onTap: _logout),
      ],
    );
  }
}

class _LanguageActionTile extends StatelessWidget {
  const _LanguageActionTile({required this.controller});

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    final String activeLabel = controller.isEnglish
        ? context.tr(L10nKeys.commonLanguageEn)
        : context.tr(L10nKeys.commonLanguageVi);
    return InkWell(
      key: const Key('profileLanguageSettingRow'),
      onTap: () => showLanguagePickerSheet(context, controller: controller),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.s14,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: ProfilePalette.skillIconBg,
                  borderRadius: AppRadius.cardSm,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.language_rounded,
                  size: 20,
                  color: ProfilePalette.skillIconFg,
                ),
              ),
              AppSpacing.gapW13,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      context.tr(L10nKeys.profileSettingsLanguageTitle),
                      style: designText(
                        16.5,
                        weight: FontWeight.w600,
                        color: ProfilePalette.ink,
                      ),
                    ),
                    AppSpacing.gapH3,
                    Text(
                      activeLabel,
                      key: const Key('profileLanguageSubtitle'),
                      style: designText(
                        AppTextSizes.base,
                        color: ProfilePalette.muted,
                      ),
                    ),
                  ],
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
}

class _ReminderToggleTile extends StatelessWidget {
  const _ReminderToggleTile({required this.reminder, required this.onToggle});

  final ReminderUiState reminder;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: reminder.enabled,
    label: context.tr('profile.settings.reminderTitle'),
    child: InkWell(
      key: const Key('reminderToggleSwitch'),
      onTap: () => onToggle(!reminder.enabled),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.s14,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.cardSm,
                ),
                alignment: Alignment.center,
                child: const ConceptSvgIcon(
                  ConceptGlyph.bell,
                  size: 20,
                  color: ProfilePalette.accent,
                ),
              ),
              AppSpacing.gapW13,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr('profile.settings.reminderTitle'),
                      style: designText(
                        16.5,
                        weight: FontWeight.w600,
                        color: ProfilePalette.ink,
                      ),
                    ),
                    AppSpacing.gapH3,
                    Text(
                      reminder.enabled
                          ? context.tr(
                              'profile.settings.reminderEnabledAt',
                              args: {'time': reminder.time},
                            )
                          : context.tr('profile.settings.reminderDisabled'),
                      key: const Key('reminderToggleSubtitle'),
                      style: designText(
                        AppTextSizes.base,
                        color: ProfilePalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapW10,
              ConceptSwitchPill(checked: reminder.enabled),
            ],
          ),
        ),
      ),
    ),
  );
}
