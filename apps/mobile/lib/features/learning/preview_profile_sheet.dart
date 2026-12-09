import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_borders.dart';
import '../../shared/app_button.dart';
import '../auth/session_controller.dart';
import '../dictionary/dictionary_settings_tile.dart';
import '../dictionary/offline_dictionary_controller.dart';
import '../placement/placement_pages.dart' show ResultPage;
import '../profile/profile_page.dart';
import '../profile/profile_settings_page.dart' show ConceptSwitchPill;
import 'learning_controller.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'weekly_plan_pages.dart';

/// Displays the learner account & preview summary modal bottom sheet.
void showPreviewProfileSheet({
  required BuildContext context,
  required SessionController? account,
  required PreviewModel model,
  required LearningController? learning,
  required bool loggingOut,
  required VoidCallback onLogout,
  OfflineDictionaryController? offlineDictionary,
  VoidCallback? onClosePreview,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.bottomSheetRadius,
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: AppSpacing.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              learningHeading(
                account?.user?['name'] as String? ??
                    sheetContext.tr('learning.preview.sampleAccountTitle'),
                size: 24,
              ),
              AppSpacing.gapMd,
              learningBody(
                account == null
                    ? sheetContext.tr(
                        'learning.preview.sampleAccountDescription',
                      )
                    : sheetContext.tr(
                        'learning.preview.signedInAccountDescription',
                      ),
              ),
              AppSpacing.gapLg,
              if (offlineDictionary != null) ...[
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.grey0,
                    borderRadius: AppRadius.cardRadius,
                    border: AppBorders.outline,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: DictionarySettingsTile(
                    controller: offlineDictionary,
                    switchBuilder: (enabled) =>
                        ConceptSwitchPill(checked: enabled),
                  ),
                ),
                AppSpacing.gapMd,
              ],
              if (account != null) ...[
                CustomAppButton(
                  text: sheetContext.tr('learning.preview.myProfile'),
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    previewPush<void>(
                      context,
                      ProfilePage(
                        session: account,
                        offlineDictionary: offlineDictionary,
                      ),
                    ).then((_) => learning?.refresh());
                  },
                ),
                AppSpacing.gapMd,
                Builder(
                  builder: (_) {
                    final placementSessionId =
                        (account.placement['currentSessionId'] ??
                                account.placementResult?['sessionId'])
                            as String?;
                    return CustomAppButton(
                      key: const Key('accountPlacementResult'),
                      text: sheetContext.tr('learning.preview.placementResult'),
                      isSecondary: true,
                      onPressed: placementSessionId == null
                          ? null
                          : () {
                              Navigator.pop(sheetContext);
                              previewPush(
                                context,
                                ResultPage(
                                  session: account,
                                  sessionId: placementSessionId,
                                ),
                              );
                            },
                    );
                  },
                ),
                AppSpacing.gapMd,
              ] else ...[
                CustomAppButton(
                  text: sheetContext.tr('learning.weekly.firstWeekTitle'),
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    previewPush(context, WeeklyPlanPage(model: model));
                  },
                ),
                AppSpacing.gapMd,
                CustomAppButton(
                  text: sheetContext.tr('learning.preview.closePreview'),
                  isSecondary: true,
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    if (onClosePreview != null) {
                      onClosePreview();
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
                AppSpacing.gapMd,
              ],
              CustomAppButton(
                key: const Key('previewLogout'),
                text: sheetContext.tr('learning.preview.logout'),
                isSecondary: true,
                onPressed: loggingOut
                    ? null
                    : () {
                        Navigator.pop(sheetContext);
                        onLogout();
                      },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
