import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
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

    final title = 'Đã có phiên bản mới v${release.version}';
    final description =
        'Đang dùng v${update.currentVersion} · ${release.downloadSize}. '
        'Bấm để tải và cài đặt phiên bản mới.';

    return Column(
      key: const Key('appUpdateNoticeSection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Phiên bản mới',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    13,
                    weight: FontWeight.w600,
                    color: AppColors.primary700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.pill,
                  border: Border.all(color: AppColors.primary100),
                ),
                child: Text(
                  'Cập nhật ứng dụng',
                  style: designText(
                    11,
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
          label: '$title. $description${isUnread ? ' Chưa đọc.' : ''}',
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isUnread ? AppColors.grey0 : AppColors.grey5,
              borderRadius: AppRadius.cardRadius,
              border: Border.all(
                color: isUnread ? AppColors.primary200 : AppColors.primary100,
              ),
              boxShadow: isUnread ? AppShadows.level1 : null,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: AppRadius.cardRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('appUpdateNoticeCard'),
                borderRadius: AppRadius.cardRadius,
                onTap: enabled ? onInstall : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.cardSm,
                          border: Border.all(color: AppColors.primary100),
                        ),
                        child: const Icon(
                          Icons.system_update_rounded,
                          size: 22,
                          color: AppColors.primary600,
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                      15,
                                      weight: FontWeight.w600,
                                      color: AppColors.grey900,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (isUnread) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    key: const Key('appUpdateUnreadDot'),
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(top: 6),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary500,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: designText(
                                14,
                                color: AppColors.grey800,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton.icon(
                                key: const Key('appUpdateSheetInstallButton'),
                                onPressed: enabled ? onInstall : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary500,
                                  foregroundColor: AppColors.grey0,
                                  minimumSize: const Size(48, 42),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppRadius.buttonRadius,
                                  ),
                                  textStyle: designText(
                                    13,
                                    weight: FontWeight.w600,
                                    color: AppColors.grey0,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 17,
                                ),
                                label: const Text('Cài đặt ngay'),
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
