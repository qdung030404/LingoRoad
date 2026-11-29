import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_update.dart';

class AppUpdateDialog extends StatefulWidget {
  const AppUpdateDialog({super.key});

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  final _service = AppUpdateService();
  UpdateCheck? _check;
  File? _apk;
  String? _message;
  int? _progress;
  bool _busy = false;
  bool _installing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_checkForUpdate());
  }

  Future<void> _checkForUpdate() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await _service.check();
      if (mounted) setState(() => _check = result);
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Chưa kiểm tra được phiên bản. Hãy thử lại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadAndInstall(AppUpdateRelease release) async {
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
          _message =
              'Cho phép LingoRoad cài ứng dụng trong cài đặt Android, '
              'rồi quay lại và bấm Cài đặt.';
        });
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      if (error.code == 'invalid_update' && _apk != null) {
        unawaited(_service.discard(_apk!));
        _apk = null;
      }
      setState(() {
        _message = error.message ?? 'Chưa cài được bản cập nhật. Hãy thử lại.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Chưa tải được bản cập nhật. Hãy thử lại.');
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
    _service.dispose();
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
    return PopScope<void>(
      canPop: !_installing,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Kiểm tra phiên bản'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (check != null) Text('Đang dùng v${check.currentVersion}'),
            if (release != null) ...[
              const SizedBox(height: 8),
              Text('Bản mới v${release.version} · ${release.downloadSize}'),
            ] else if (check != null) ...[
              const SizedBox(height: 8),
              const Text('Bạn đang dùng phiên bản mới nhất.'),
            ],
            if (_busy) ...[
              if (check != null) const SizedBox(height: 16),
              Text(
                _installing
                    ? 'Đang xác minh APK…'
                    : progress != null
                    ? 'Đang tải · $progress%'
                    : 'Đang kiểm tra…',
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress == null ? null : progress / 100,
              ),
            ],
            if (message != null) ...[
              if (check != null) const SizedBox(height: 12),
              Text(message),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _installing ? null : () => Navigator.of(context).pop(),
            child: Text(progress == null ? 'Đóng' : 'Hủy tải'),
          ),
          if (release != null)
            FilledButton(
              onPressed: _busy ? null : () => _downloadAndInstall(release),
              child: Text(_apk == null ? 'Tải và cài đặt' : 'Cài đặt'),
            )
          else if (check == null && !_busy)
            FilledButton(
              onPressed: _checkForUpdate,
              child: const Text('Thử lại'),
            ),
        ],
      ),
    );
  }
}
