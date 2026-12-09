import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import 'offline_dictionary_controller.dart';
import 'offline_dictionary_models.dart';

Future<bool> showDictionaryDownloadDialog({
  required BuildContext context,
  required OfflineDictionaryController controller,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _DictionaryDownloadDialog(controller: controller),
  );
  return result == true;
}

class _DictionaryDownloadDialog extends StatefulWidget {
  const _DictionaryDownloadDialog({required this.controller});
  final OfflineDictionaryController controller;

  @override
  State<_DictionaryDownloadDialog> createState() =>
      _DictionaryDownloadDialogState();
}

class _DictionaryDownloadDialogState extends State<_DictionaryDownloadDialog> {
  bool _loadingManifest = false;
  String? _manifestError;

  @override
  void initState() {
    super.initState();
    if (widget.controller.availableManifest == null &&
        !widget.controller.isBusy) {
      unawaited(_loadManifest());
    }
  }

  Future<void> _loadManifest() async {
    setState(() {
      _loadingManifest = true;
      _manifestError = null;
    });
    try {
      await widget.controller.fetchManifest();
    } catch (e) {
      if (mounted) {
        _manifestError = e.toString();
      }
    } finally {
      if (mounted) setState(() => _loadingManifest = false);
    }
  }

  Future<void> _startDownload() async {
    final ok = await widget.controller.downloadAndInstallPack(
      manifest: widget.controller.availableManifest,
    );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final manifest = ctrl.availableManifest;
        final busy = ctrl.isBusy;
        final pct = (ctrl.downloadProgress * 100).round().clamp(0, 100);

        final stageLabel = switch (ctrl.state) {
          DictionaryPackState.checking =>
            context.tr('dictionary.download.stageChecking'),
          DictionaryPackState.downloading => context.tr(
            'dictionary.download.stageDownloading',
            args: {'percent': pct},
          ),
          DictionaryPackState.verifying =>
            context.tr('dictionary.download.stageVerifying'),
          DictionaryPackState.extracting =>
            context.tr('dictionary.download.stageExtracting'),
          _ => null,
        };

        return AlertDialog(
          backgroundColor: AppColors.grey0,
          surfaceTintColor: AppColors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.dialogRadius,
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.petrolIconBg,
                  borderRadius: AppRadius.cardSm,
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 20,
                  color: AppColors.petrolInk,
                ),
              ),
              AppSpacing.gapW10,
              Expanded(
                child: Text(
                  context.tr('dictionary.download.title'),
                  style: designHeading(17, color: AppColors.grey900),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('dictionary.download.description'),
                style: designText(
                  AppTextSizes.md,
                  color: AppColors.grey700,
                  height: 1.45,
                ),
              ),
              AppSpacing.gapH12,
              if (_loadingManifest)
                const Padding(
                  padding: AppSpacing.vertical12,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  ),
                )
              else if (manifest != null)
                Container(
                  padding: AppSpacing.all12,
                  decoration: const BoxDecoration(
                    color: AppColors.grey25,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.subtle,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoRow(
                        context.tr('dictionary.download.downloadSizeLabel'),
                        formatDictionaryBytes(manifest.compressedBytes),
                      ),
                      AppSpacing.gapH4,
                      _infoRow(
                        context.tr(
                          'dictionary.download.uncompressedSizeLabel',
                        ),
                        formatDictionaryBytes(manifest.uncompressedBytes),
                      ),
                      if (manifest.wordCount > 0) ...[
                        AppSpacing.gapH4,
                        _infoRow(
                          context.tr('dictionary.download.wordCountLabel'),
                          context.tr(
                            'dictionary.download.wordCountValue',
                            args: {'count': manifest.wordCount},
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              if (busy && stageLabel != null) ...[
                AppSpacing.gapH14,
                Text(
                  stageLabel,
                  style: designText(
                    AppTextSizes.mdSm,
                    weight: FontWeight.w600,
                    color: AppColors.petrolInk,
                  ),
                ),
                AppSpacing.gapH8,
                ClipRRect(
                  borderRadius: AppRadius.pill,
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    value: ctrl.state == DictionaryPackState.downloading
                        ? (ctrl.downloadProgress > 0
                              ? ctrl.downloadProgress
                              : null)
                        : null,
                    backgroundColor: AppColors.petrolTrack,
                    color: AppColors.petrol,
                  ),
                ),
                if (ctrl.state == DictionaryPackState.downloading &&
                    ctrl.totalBytes > 0) ...[
                  AppSpacing.gapH6,
                  Text(
                    '${formatDictionaryBytes(ctrl.downloadedBytes)} / ${formatDictionaryBytes(ctrl.totalBytes)}',
                    style: designText(
                      AppTextSizes.sm,
                      color: AppColors.grey600,
                    ),
                  ),
                ],
              ],
              if (!busy &&
                  (_manifestError != null || ctrl.errorMessage != null)) ...[
                AppSpacing.gapH12,
                Text(
                  ctrl.errorMessage ?? _manifestError!,
                  style: designText(
                    AppTextSizes.mdSm,
                    color: AppColors.error200,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (busy)
              TextButton(
                onPressed: ctrl.state == DictionaryPackState.downloading
                    ? ctrl.cancelDownload
                    : null,
                child: Text(context.tr('dictionary.download.cancelDownload')),
              )
            else ...[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(context.tr('dictionary.download.later')),
              ),
              FilledButton(
                key: const Key('dictionaryConfirmDownloadButton'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.petrol,
                  foregroundColor: AppColors.grey0,
                ),
                onPressed: _loadingManifest
                    ? null
                    : (_manifestError != null && manifest == null
                          ? _loadManifest
                          : _startDownload),
                child: Text(
                  _manifestError != null && manifest == null
                      ? context.tr('dictionary.download.retry')
                      : context.tr('dictionary.download.downloadAndActivate'),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: designText(AppTextSizes.smPlus, color: AppColors.grey600),
        ),
        Text(
          value,
          style: designText(
            AppTextSizes.smPlus,
            weight: FontWeight.w700,
            color: AppColors.grey900,
          ),
        ),
      ],
    );
  }
}
