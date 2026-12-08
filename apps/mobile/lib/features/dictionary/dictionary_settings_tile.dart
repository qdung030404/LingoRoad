import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import '../profile/profile_constants.dart';
import 'dictionary_download_dialog.dart';
import 'offline_dictionary_controller.dart';
import 'offline_dictionary_models.dart';

class DictionarySettingsTile extends StatelessWidget {
  const DictionarySettingsTile({
    super.key,
    required this.controller,
    required this.switchBuilder,
  });

  final OfflineDictionaryController controller;
  final Widget Function(bool enabled) switchBuilder;

  Future<void> _handleToggle(BuildContext context) async {
    if (controller.isBusy) return;
    if (!controller.isInstalled) {
      await showDictionaryDownloadDialog(
        context: context,
        controller: controller,
      );
      return;
    }
    await controller.setBubbleEnabled(!controller.bubbleEnabled);
  }

  Future<void> _confirmDeletePack(BuildContext context) async {
    final sizeLabel = formatDictionaryBytes(controller.installedBytes);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.grey0,
        surfaceTintColor: AppColors.transparent,
        title: const Text('Xóa gói từ điển ngoại tuyến?'),
        content: Text(
          'Hành động này sẽ giải phóng $sizeLabel bộ nhớ (gồm dữ liệu tra từ & dịch câu) và tắt nút từ điển nổi. Bạn có thể tải lại bất cứ lúc nào.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: ProfilePalette.danger),
            child: const Text('Xóa gói'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deletePack();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final installed = controller.isInstalled;
        final enabled = installed && controller.bubbleEnabled;
        final busy = controller.isBusy;

        final subtitle = switch (controller.state) {
          DictionaryPackState.downloading =>
            'Đang tải gói (${(controller.downloadProgress * 100).round()}%)…',
          DictionaryPackState.verifying => 'Đang kiểm tra toàn vẹn…',
          DictionaryPackState.extracting => 'Đang giải nén dữ liệu…',
          DictionaryPackState.checking => 'Đang kiểm tra gói…',
          DictionaryPackState.ready =>
            'Anh ↔ Việt · ${formatDictionaryBytes(controller.installedBytes)}',
          DictionaryPackState.error => 'Tải thất bại · Chạm để thử lại',
          DictionaryPackState.notInstalled => 'Chạm để tải gói Anh ↔ Việt',
        };

        return Semantics(
          toggled: enabled,
          label: 'Từ điển ngoại tuyến',
          child: InkWell(
            key: const Key('dictionarySettingsTile'),
            onTap: () => unawaited(_handleToggle(context)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: AppSpacing.inputPadding,
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.petrolIconBg,
                        borderRadius: AppRadius.cardSm,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.menu_book_rounded,
                        size: 20,
                        color: AppColors.petrolInk,
                      ),
                    ),
                    AppSpacing.gapW13,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Từ điển ngoại tuyến',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              16.5,
                              weight: FontWeight.w600,
                              color: ProfilePalette.ink,
                            ),
                          ),
                          AppSpacing.gapH3,
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: designText(
                                    AppTextSizes.base,
                                    color:
                                        controller.state ==
                                            DictionaryPackState.error
                                        ? ProfilePalette.danger
                                        : ProfilePalette.muted,
                                  ),
                                ),
                              ),
                              if (installed && !busy && controller.hasUpdate)
                                Padding(
                                  padding: AppSpacing.left8,
                                  child: GestureDetector(
                                    onTap: () => unawaited(
                                      showDictionaryDownloadDialog(
                                        context: context,
                                        controller: controller,
                                      ),
                                    ),
                                    child: Container(
                                      padding: AppSpacing.pillXsPadding,
                                      decoration: const BoxDecoration(
                                        color: AppColors.petrolIconBg,
                                        borderRadius: AppRadius.xsRadius,
                                      ),
                                      child: Text(
                                        'Cập nhật',
                                        style: designText(
                                          AppTextSizes.xsLg,
                                          weight: FontWeight.w700,
                                          color: AppColors.petrolInk,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (installed && !busy) ...[
                      AppSpacing.gapW6,
                      Tooltip(
                        message: 'Xóa gói từ điển',
                        child: Material(
                          color: AppColors.grey50,
                          borderRadius: AppRadius.smRadius,
                          child: InkWell(
                            key: const Key('dictionaryDeletePackButton'),
                            borderRadius: AppRadius.smRadius,
                            onTap: () => unawaited(_confirmDeletePack(context)),
                            child: const SizedBox(
                              width: 34,
                              height: 34,
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.grey700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    AppSpacing.gapW10,
                    if (busy)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.petrol,
                        ),
                      )
                    else
                      switchBuilder(enabled),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
