import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_text_field.dart';
import '../../shared/figma_dropdown.dart';
import '../../shared/figma_widgets.dart';
import '../auth/session_controller.dart';
import '../common.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../level_up/level_up_controller.dart';
import '../level_up/level_up_models.dart';
import '../placement/placement_pages.dart';
import 'cefr_road_chart.dart';
import 'learning_goals_edit_page.dart';
import 'profile_constants.dart';
import 'profile_edit_dialog.dart';
import 'profile_settings_page.dart';
import 'reminder_coordinator.dart';

export 'profile_constants.dart' show learningPurposes;

part 'profile_page_hero.dart';
part 'profile_page_level_up.dart';
part 'profile_page_skills.dart';
part 'profile_page_password.dart';
part 'profile_page_overview.dart';
part 'profile_page_goals.dart';


class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.session,
    this.onboarding = false,
    this.reminderPlatform,
    this.onPickAvatarImage,
    this.rememberedWords,
    this.completedLessonCount,
    this.aiTutorBubbleEnabled,
    this.onToggleAiTutorBubble,
    this.offlineDictionary,
    this.levelUpController,
    this.onOpenLevelUp,
  });

  final SessionController session;
  final bool onboarding;
  final ReminderNotificationPlatform? reminderPlatform;
  final Future<String?> Function()? onPickAvatarImage;
  final int? rememberedWords;
  final int? completedLessonCount;
  final ValueListenable<bool>? aiTutorBubbleEnabled;
  final ValueChanged<bool>? onToggleAiTutorBubble;
  final OfflineDictionaryController? offlineDictionary;
  final LevelUpController? levelUpController;
  final VoidCallback? onOpenLevelUp;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with WidgetsBindingObserver {
  final _onboardingForm = GlobalKey<FormState>();
  late final TextEditingController _nameController = TextEditingController(
    text: widget.session.user?['name'] as String? ?? '',
  );

  // Onboarding state
  late String? _onboardingPurpose =
      widget.session.profile['learningPurpose'] as String?;
  late int _onboardingMinutes =
      widget.session.profile['dailyGoalMinutes'] as int? ?? 10;
  late String _onboardingLevel =
      widget.session.profile['selfAssessedCefr'] as String? ?? 'UNKNOWN';
  bool _onboardingBusy = false;
  String? _onboardingError;
  String? _onboardingNotice;

  // Profile overview state
  final ScrollController _overviewScrollController = ScrollController();
  final ValueNotifier<double> _overviewScrollOffset = ValueNotifier<double>(0);
  ReminderCoordinator? _reminderCoordinator;
  Json? _preferencesSnapshot;
  bool _savingAvatar = false;

  void _handleOverviewScroll() {
    if (!_overviewScrollController.hasClients) return;
    final next = _overviewScrollController.offset;
    if ((next - _overviewScrollOffset.value).abs() >= 1.0 ||
        (next <= 0 && _overviewScrollOffset.value != 0)) {
      _overviewScrollOffset.value = next;
    }
  }

  @override
  void initState() {
    super.initState();
    _overviewScrollController.addListener(_handleOverviewScroll);
    if (!widget.onboarding) {
      WidgetsBinding.instance.addObserver(this);
      _reminderCoordinator = ReminderCoordinator(
        session: widget.session,
        platform: widget.reminderPlatform,
      )..initialize();
      _loadPreferences();
      _ensureLevelUpOverviewLoaded();
    }
  }

  void _ensureLevelUpOverviewLoaded() {
    final controller = widget.levelUpController;
    if (widget.onboarding ||
        controller == null ||
        controller.overview != null ||
        controller.loading) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.session.hasCompletedPlacement &&
          controller.overview == null &&
          !controller.loading) {
        unawaited(controller.loadOverview());
      }
    });
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onboarding != widget.onboarding) {
      if (widget.onboarding) {
        WidgetsBinding.instance.removeObserver(this);
      } else {
        WidgetsBinding.instance.addObserver(this);
      }
    }
    if (oldWidget.session != widget.session ||
        oldWidget.reminderPlatform != widget.reminderPlatform ||
        oldWidget.onboarding != widget.onboarding) {
      _reminderCoordinator?.dispose();
      _reminderCoordinator = null;
      _preferencesSnapshot = null;
      _savingAvatar = false;
      _nameController.text = widget.session.user?['name'] as String? ?? '';
      if (!widget.onboarding) {
        _reminderCoordinator = ReminderCoordinator(
          session: widget.session,
          platform: widget.reminderPlatform,
        )..initialize();
        _loadPreferences();
      }
    }
    if (oldWidget.levelUpController != widget.levelUpController ||
        oldWidget.onboarding != widget.onboarding) {
      _ensureLevelUpOverviewLoaded();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.onboarding && state == AppLifecycleState.resumed) {
      _reminderCoordinator?.recheckPermission();
    }
  }

  @override
  void dispose() {
    _overviewScrollController.removeListener(_handleOverviewScroll);
    _overviewScrollController.dispose();
    _overviewScrollOffset.dispose();
    if (!widget.onboarding) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _reminderCoordinator?.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await widget.session.api.request(
        'GET',
        '/learning/preferences',
      );
      if (!mounted) return;
      setState(() => _preferencesSnapshot = prefs);
    } catch (_) {
      // Fallback gracefully to cached session profile data.
    }
  }

  Future<void> _saveOnboarding() async {
    if (!_onboardingForm.currentState!.validate()) return;
    setState(() {
      _onboardingBusy = true;
      _onboardingError = null;
      _onboardingNotice = null;
    });
    try {
      await widget.session.saveProfile({
        'name': _nameController.text.trim(),
        'learningPurpose': _onboardingPurpose,
        'dailyGoalMinutes': _onboardingMinutes,
        'selfAssessedCefr': _onboardingLevel == 'UNKNOWN'
            ? null
            : _onboardingLevel,
      });
      if (mounted) {
        setState(
          () => _onboardingNotice = context.tr('profile.onboarding.savedNotice'),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _onboardingError = errorMessage(e));
    } finally {
      if (mounted) setState(() => _onboardingBusy = false);
    }
  }

  Future<void> _openNameEditor(String displayName) => showDialog<void>(
    context: context,
    barrierColor: AppColors.overlayPopup,
    barrierDismissible: false,
    builder: (_) => ProfileNameEditDialog(
      initialName: displayName,
      onSave: (name) => widget.session.saveProfile({'name': name}),
    ),
  );

  Future<void> _changeAvatar() async {
    if (_savingAvatar) return;
    setState(() => _savingAvatar = true);
    try {
      final url = await _pickAndUploadAvatar();
      if (!mounted) return;
      if (url == null || url.trim().isEmpty) {
        setState(() => _savingAvatar = false);
        return;
      }
      await widget.session.saveProfile({'avatarUrl': url.trim()});
      if (!mounted) return;
      setState(() => _savingAvatar = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingAvatar = false);
      _showFloatingFeedback(errorMessage(e), isError: true);
    }
  }

  Future<String?> _pickAndUploadAvatar() async {
    if (widget.onPickAvatarImage != null) {
      return widget.onPickAvatarImage!();
    }
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final uploaded = await widget.session.api.multipartRequest(
      'POST',
      '/vocabulary/upload-image',
      factory: () async => FormData.fromMap({
        'file': await MultipartFile.fromFile(picked.path),
      }),
    );
    return uploaded['url'] as String?;
  }

  Future<void> _openGoalsEditor() async {
    final p = widget.session.profile;
    final snap = _preferencesSnapshot;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      isDismissible: false,
      backgroundColor: AppColors.transparent,
      barrierColor: AppColors.overlayPopup,
      builder: (_) => LearningGoalsEditDialog(
        session: widget.session,
        initialVersion:
            (snap?['version'] as num?)?.toInt() ??
            (p['preferencesVersion'] as num?)?.toInt(),
        initialPurpose:
            (snap?['learningPurpose'] as String?) ??
            (p['learningPurpose'] as String?),
        initialTargetCefr:
            (snap?['targetCefr'] as String?) ?? (p['targetCefr'] as String?),
        initialMinutes:
            (snap?['dailyGoalMinutes'] as num?)?.toInt() ??
            (p['dailyGoalMinutes'] as num?)?.toInt(),
        initialKinds:
            ((snap?['preferredKinds'] as List?) ??
                    (p['preferredKinds'] as List?))
                ?.cast<String>(),
      ),
    );
    if (!mounted) return;
    if (saved == true) {
      await _loadPreferences();
    }
  }

  Future<void> _openPlacementAssessment() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuestionPage(session: widget.session),
      ),
    );
    if (!mounted) return;
    try {
      await widget.session.refreshPlacement();
      await _loadPreferences();
      final levelUpController = widget.levelUpController;
      if (mounted &&
          widget.session.hasCompletedPlacement &&
          levelUpController != null) {
        unawaited(levelUpController.loadOverview());
      }
    } catch (_) {
      // Keep screen stable if refresh fails.
    }
  }

  Future<void> _pickReminderTime(
    BuildContext pickerContext,
    ReminderCoordinator coordinator,
  ) async {
    final parts = coordinator.state.time.split(':');
    final initial = TimeOfDay(
      hour: parts.length == 2 ? (int.tryParse(parts[0]) ?? 19) : 19,
      minute: parts.length == 2 ? (int.tryParse(parts[1]) ?? 30) : 30,
    );
    final picked = await showTimePicker(
      context: pickerContext,
      initialTime: initial,
    );
    if (!mounted || picked == null) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    await coordinator.setTime('$hh:$mm');
  }

  void _showFloatingFeedback(String message, {bool isError = false}) {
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

  @override
  Widget build(BuildContext context) => widget.onboarding
      ? _buildOnboardingScaffold()
      : ListenableBuilder(
          listenable: Listenable.merge([
            widget.session,
            ?_reminderCoordinator,
            ?widget.levelUpController,
          ]),
          builder: (context, _) => _buildOverviewScaffold(context),
        );

  Widget _buildOnboardingScaffold() => FigmaPage(
    title: context.tr('profile.onboarding.pageTitle'),
    color: ProfilePalette.background,
    titleStyle: designText(
      19,
      weight: FontWeight.w700,
      color: ProfilePalette.ink,
    ).copyWith(letterSpacing: -0.6),
    child: Form(
      key: _onboardingForm,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: AppSpacing.fromLTRB(
              AppSpacing.md,
              AppSpacing.s12,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: AppSpacing.allMd,
                  decoration: BoxDecoration(
                    color: ProfilePalette.paper,
                    borderRadius: AppRadius.cardRadius,
                    border: AppBorders.solid(ProfilePalette.heroBorder),
                    boxShadow: AppShadows.single(
                      color: ProfilePalette.heroShadow,
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ),
                  child: BrandHeading(
                    title: context.tr('profile.onboarding.headingTitle'),
                    description: context.tr('profile.onboarding.headingDesc'),
                  ),
                ),
                AppSpacing.gapH14,
                Container(
                  padding: AppSpacing.allMd,
                  decoration: BoxDecoration(
                    color: ProfilePalette.paper,
                    borderRadius: AppRadius.cardRadius,
                    border: AppBorders.solid(ProfilePalette.heroBorder),
                    boxShadow: AppShadows.single(
                      color: ProfilePalette.heroShadow,
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CustomAppTextField(
                        label: context.tr('profile.onboarding.nameLabel'),
                        controller: _nameController,
                        validator: requiredName,
                        enabled: !_onboardingBusy,
                      ),
                      AppSpacing.gapH14,
                      FigmaDropdown(
                        key: const Key('learningPurpose'),
                        label: context.tr('profile.onboarding.purposeLabel'),
                        value: _onboardingPurpose,
                        items: localizedLearningPurposes(context.l10n),
                        onChanged: _onboardingBusy
                            ? null
                            : (value) =>
                                  setState(() => _onboardingPurpose = value),
                        validator: (value) => value == null
                            ? context.tr('profile.onboarding.purposeRequired')
                            : null,
                      ),
                      AppSpacing.gapH14,
                      Text(
                        context.tr('profile.onboarding.dailyDurationLabel'),
                        style: designText(
                          AppTextSizes.base,
                          weight: FontWeight.w600,
                          color: ProfilePalette.ink,
                        ),
                      ),
                      AppSpacing.gapH8,
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (final value in [5, 10, 20])
                            ChoiceChip(
                              label: Text(
                                context.tr(
                                  'profile.onboarding.minuteOption',
                                  args: {'minutes': value},
                                ),
                              ),
                              selected: _onboardingMinutes == value,
                              selectedColor: ProfilePalette.skillAdaptiveBg,
                              checkmarkColor: ProfilePalette.skillAdaptiveFg,
                              labelStyle: TextStyle(
                                color: _onboardingMinutes == value
                                    ? ProfilePalette.skillAdaptiveFg
                                    : ProfilePalette.ink,
                              ),
                              onSelected: _onboardingBusy
                                  ? null
                                  : (_) => setState(
                                      () => _onboardingMinutes = value,
                                    ),
                            ),
                        ],
                      ),
                      AppSpacing.gapH14,
                      FigmaDropdown(
                        label: context.tr('profile.onboarding.selfAssessedLabel'),
                        value: _onboardingLevel,
                        items: {
                          for (final value in ['UNKNOWN', 'A1', 'A2', 'B1', 'B2'])
                            value: value == 'UNKNOWN'
                                ? context.tr('profile.onboarding.unknownLevel')
                                : value,
                        },
                        onChanged: _onboardingBusy
                            ? null
                            : (value) =>
                                  setState(() => _onboardingLevel = value),
                      ),
                    ],
                  ),
                ),
                if (_onboardingError != null) ...[
                  AppSpacing.gapH12,
                  ErrorNotice(_onboardingError!),
                ],
                if (_onboardingNotice != null) ...[
                  AppSpacing.gapH12,
                  Text(_onboardingNotice!, semanticsLabel: _onboardingNotice),
                ],
                AppSpacing.gapH16,
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ProfilePalette.ink,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.controlSmRadius,
                      ),
                    ),
                    onPressed: _onboardingBusy ? null : _saveOnboarding,
                    child: _onboardingBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Text(
                            context.tr('profile.onboarding.saveAndContinue'),
                            style: designText(
                              AppTextSizes.lg,
                              weight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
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
