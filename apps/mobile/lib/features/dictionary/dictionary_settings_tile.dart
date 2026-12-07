import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../profile/profile_constants.dart';
import 'dictionary_download_dialog.dart';
import 'dictionary_floating_bubble.dart';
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
        title: const Text('Xóa gói từ điển ngoại tuyến?'),
        content: Text(
          'Hành động này sẽ giải phóng $sizeLabel bộ nhớ và tắt nút từ điển nổi. Bạn có thể tải lại bất cứ lúc nào.',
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
            'Đang tải gói từ điển (${(controller.downloadProgress * 100).round()}%)…',
          DictionaryPackState.verifying => 'Đang kiểm tra toàn vẹn gói…',
          DictionaryPackState.extracting => 'Đang giải nén dữ liệu từ điển…',
          DictionaryPackState.checking => 'Đang kiểm tra phiên bản gói…',
          DictionaryPackState.ready =>
            'Đã tải (${formatDictionaryBytes(controller.installedBytes)}) · Tra Anh ↔ Việt không cần AI',
          DictionaryPackState.error =>
            'Tải gói thất bại · Chạm để thử tải lại',
          DictionaryPackState.notInstalled =>
            'Cần tải gói từ điển Anh ↔ Việt về máy để kích hoạt',
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: const Key('dictionarySettingsTile'),
              onTap: () => unawaited(_handleToggle(context)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: DictionaryFloatingBubble.accentSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DictionaryFloatingBubble.accentBorder,
                          width: 1.5,
                        ),
                        boxShadow: AppShadows.level1,
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        size: 20,
                        color: DictionaryFloatingBubble.accentColor,
                      ),
                    ),
                    AppSpacing.gapSm,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Từ điển nổi ngoại tuyến (Anh ↔ Việt)',
                            style: designText(
                              15,
                              weight: FontWeight.w600,
                              color: ProfilePalette.ink,
                            ),
                          ),
                          AppSpacing.gapXs,
                          Text(
                            subtitle,
                            style: designText(
                              12,
                              color: controller.state == DictionaryPackState.error
                                  ? ProfilePalette.danger
                                  : ProfilePalette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapSm,
                    if (busy)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      switchBuilder(enabled),
                  ],
                ),
              ),
            ),
            if (installed && !busy)
              Padding(
                padding: const EdgeInsets.fromLTRB(64, 0, AppSpacing.md, 10),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (controller.hasUpdate)
                      InkWell(
                        onTap: () => unawaited(
                          showDictionaryDownloadDialog(
                            context: context,
                            controller: controller,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            'Cập nhật gói mới',
                            style: designText(
                              12.5,
                              weight: FontWeight.w600,
                              color: DictionaryFloatingBubble.accentColor,
                            ),
                          ),
                        ),
                      ),
                    InkWell(
                      key: const Key('dictionaryDeletePackButton'),
                      onTap: () => unawaited(_confirmDeletePack(context)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          'Xóa gói từ điển (${formatDictionaryBytes(controller.installedBytes)})',
                          style: designText(
                            12.5,
                            weight: FontWeight.w600,
                            color: ProfilePalette.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
