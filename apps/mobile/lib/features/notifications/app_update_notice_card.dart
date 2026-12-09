import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import '../profile/app_update.dart';

class AppUpdateNoticeSection extends StatelessWidget {
  const AppUpdateNoticeSection({
    super.key,
    required this.update,
    required this.isUnread,
    required this.onInstall,
    this.enabled = true,
  });

  final UpdateCheck update;
  final bool isUnread;
  final VoidCallback onInstall;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final release = update.release;
    if (release == null) return const SizedBox.shrink();

    final title = context.tr(
      'notifications.update.title',
      args: <String, Object?>{'version': release.version},
    );
    final description = context.tr(
      'notifications.update.description',
      args: <String, Object?>{
        'currentVersion': update.currentVersion,
        'size': release.downloadSize,
      },
    );

    return Column(
      key: const Key('appUpdateNoticeSection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: AppSpacing.fromLTRB(
            AppSpacing.xxs,
            0,
            AppSpacing.xxs,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('notifications.update.sectionTitle'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    AppTextSizes.mdSm,
                    weight: FontWeight.w600,
                    color: AppColors.primary700,
                  ),
                ),
              ),
              Container(
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.s3,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.pill,
                  border: AppBorders.primarySoft,
                ),
                child: Text(
                  context.tr('notifications.update.badge'),
                  style: designText(
                    AppTextSizes.xs,
                    weight: FontWeight.w600,
                    color: AppColors.primary700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: enabled,
          label:
              '$title. $description${isUnread ? context.tr('notifications.update.unreadSemantic') : ''}',
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isUnread ? AppColors.grey0 : AppColors.grey5,
              borderRadius: AppRadius.cardRadius,
              border: isUnread ? AppBorders.primaryLight : AppBorders.primarySoft,
              boxShadow: isUnread ? AppShadows.level1 : null,
            ),
            child: Material(
              color: AppColors.transparent,
              borderRadius: AppRadius.cardRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('appUpdateNoticeCard'),
                borderRadius: AppRadius.cardRadius,
                onTap: enabled ? onInstall : null,
                child: Padding(
                  padding: AppSpacing.all14,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.cardSm,
                          border: AppBorders.primarySoft,
                        ),
                        child: const Icon(
                          Icons.system_update_rounded,
                          size: 22,
                          color: AppColors.primary600,
                        ),
                      ),
                      AppSpacing.gapW12,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: designText(
                                      AppTextSizes.lg,
                                      weight: FontWeight.w600,
                                      color: AppColors.grey900,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (isUnread) ...[
                                  AppSpacing.gapW8,
                                  Container(
                                    key: const Key('appUpdateUnreadDot'),
                                    width: 8,
                                    height: 8,
                                    margin: AppSpacing.top6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary500,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            AppSpacing.gapH4,
                            Text(
                              description,
                              style: designText(
                                AppTextSizes.base,
                                color: AppColors.grey800,
                                height: 1.45,
                              ),
                            ),
                            AppSpacing.gapH12,
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton.icon(
                                key: const Key('appUpdateSheetInstallButton'),
                                onPressed: enabled ? onInstall : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary500,
                                  foregroundColor: AppColors.grey0,
                                  minimumSize: const Size(48, 42),
                                  padding: AppSpacing.listTileSmPadding,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppRadius.buttonRadius,
                                  ),
                                  textStyle: designText(
                                    AppTextSizes.mdSm,
                                    weight: FontWeight.w600,
                                    color: AppColors.grey0,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  context.tr('notifications.update.installNow'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
