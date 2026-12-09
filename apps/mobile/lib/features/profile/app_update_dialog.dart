import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import 'app_update.dart';

class AppUpdateDialog extends StatefulWidget {
  const AppUpdateDialog({
    super.key,
    this.initialCheck,
    this.service,
    this.onCheckLoaded,
  });

  final UpdateCheck? initialCheck;
  final AppUpdateService? service;
  final ValueChanged<UpdateCheck>? onCheckLoaded;

  static Future<void> show(
    BuildContext context, {
    UpdateCheck? initialCheck,
    AppUpdateService? service,
    ValueChanged<UpdateCheck>? onCheckLoaded,
  }) => showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => AppUpdateDialog(
      initialCheck: initialCheck,
      service: service,
      onCheckLoaded: onCheckLoaded,
    ),
  );

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  bool get _ownsService => widget.service == null;

  UpdateCheck? _check;
  File? _apk;
  String? _message;
  int? _progress;
  bool _busy = false;
  bool _installing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCheck != null) {
      _check = widget.initialCheck;
    } else {
      unawaited(_checkForUpdate());
    }
  }

  Future<void> _checkForUpdate() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await _service.check();
      widget.onCheckLoaded?.call(result);
      if (mounted) setState(() => _check = result);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = context.tr('profile.update.errorCheckFailed'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadAndInstall(AppUpdateRelease release) async {
    unawaited(_service.cancelSystemNotification());
    setState(() {
      _busy = true;
      _message = null;
      if (_apk == null) _progress = 0;
    });
    try {
      if (_apk == null) {
        final file = await _service.download(release, (percent) {
          if (mounted) setState(() => _progress = percent);
        });
        if (!mounted) {
          await _service.discard(file);
          return;
        }
        _apk = file;
      }
      setState(() {
        _progress = null;
        _installing = true;
      });
      final opened = await _service.install(_apk!, release);
      if (mounted && !opened) {
        setState(() {
          _message = context.tr('profile.update.errorAllowInstall');
        });
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      if (error.code == 'invalid_update' && _apk != null) {
        unawaited(_service.discard(_apk!));
        _apk = null;
      }
      setState(() {
        _message =
            error.message ?? context.tr('profile.update.errorInstallFailed');
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = context.tr('profile.update.errorDownloadFailed'),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _installing = false;
          _progress = null;
        });
      }
    }
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.dispose();
    }
    final apk = _apk;
    if (apk != null) unawaited(_service.discard(apk));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final check = _check;
    final release = check?.release;
    final progress = _progress;
    final message = _message;
    final notes = release?.releaseNotes;
    return PopScope<void>(
      canPop: !_installing,
      child: AlertDialog(
        key: const Key('appUpdateDialog'),
        scrollable: true,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: Text(
          release != null
              ? context.tr('profile.update.titleAvailable')
              : context.tr('profile.update.titleCheck'),
          style: designHeading(19, color: AppColors.grey900),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (check != null)
              Text(
                context.tr(
                  'profile.update.currentVersion',
                  args: {'version': check.currentVersion},
                ),
                style: designText(14, color: AppColors.grey700),
              ),
            if (release != null) ...[
              AppSpacing.gapH8,
              Text(
                context.tr(
                  'profile.update.newVersionInfo',
                  args: {
                    'version': release.version,
                    'size': release.downloadSize,
                  },
                ),
                style: designText(
                  AppTextSizes.lg,
                  weight: FontWeight.w600,
                  color: AppColors.primary700,
                ),
              ),
              AppSpacing.gapH8,
              Text(
                context.tr('profile.update.availableDesc'),
                style: designText(
                  AppTextSizes.base,
                  color: AppColors.grey800,
                  height: 1.45,
                ),
              ),
              if (notes != null && notes.isNotEmpty) ...[
                AppSpacing.gapH12,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all12,
                  decoration: const BoxDecoration(
                    color: AppColors.grey25,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.subtle,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('profile.update.whatsNew'),
                        style: designText(
                          AppTextSizes.sm,
                          weight: FontWeight.w600,
                          color: AppColors.grey700,
                        ),
                      ),
                      AppSpacing.gapH4,
                      Text(
                        notes,
                        style: designText(
                          AppTextSizes.mdSm,
                          color: AppColors.grey800,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ] else if (check != null) ...[
              AppSpacing.gapH8,
              Text(
                context.tr('profile.update.upToDate'),
                style: designText(AppTextSizes.base, color: AppColors.grey800),
              ),
            ],
            if (_busy) ...[
              if (check != null) AppSpacing.gapH16,
              Text(
                _installing
                    ? context.tr('profile.update.verifyingApk')
                    : progress != null
                    ? context.tr(
                        'profile.update.downloadingProgress',
                        args: {'percent': progress},
                      )
                    : context.tr('profile.update.checking'),
                style: designText(AppTextSizes.mdSm, color: AppColors.grey800),
              ),
              AppSpacing.gapH8,
              LinearProgressIndicator(
                color: AppColors.primary500,
                value: progress == null ? null : progress / 100,
              ),
            ],
            if (message != null) ...[
              if (check != null) AppSpacing.gapH12,
              Text(
                message,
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
          TextButton(
            key: const Key('appUpdateDismissButton'),
            onPressed: _installing ? null : () => Navigator.of(context).pop(),
            child: Text(
              progress != null
                  ? context.tr('profile.update.cancelDownload')
                  : release != null
                  ? context.tr('profile.update.later')
                  : context.tr('profile.update.close'),
            ),
          ),
          if (release != null)
            FilledButton(
              key: const Key('appUpdatePrimaryButton'),
              onPressed: _busy ? null : () => _downloadAndInstall(release),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary500,
                foregroundColor: AppColors.grey0,
              ),
              child: Text(
                _apk == null
                    ? context.tr('profile.update.downloadAndInstall')
                    : context.tr('profile.update.install'),
              ),
            )
          else if (check == null && !_busy)
            FilledButton(
              key: const Key('appUpdateRetryButton'),
              onPressed: _checkForUpdate,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary500,
                foregroundColor: AppColors.grey0,
              ),
              child: Text(context.tr('profile.update.retry')),
            ),
        ],
      ),
    );
  }
}
