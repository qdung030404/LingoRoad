import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_update.dart';

class AppUpdateCoordinator extends ChangeNotifier {
  AppUpdateCoordinator({
    AppUpdateService? service,
    this.checkCooldown = const Duration(minutes: 15),
    DateTime Function()? clock,
  }) : _ownsService = service == null,
       service = service ?? AppUpdateService(),
       _clock = clock ?? DateTime.now;

  static const readVersionPrefKey = 'app_update.read_version';
  static const osNotifiedVersionPrefKey = 'app_update.os_notified_version';

  final AppUpdateService service;
  final bool _ownsService;
  final Duration checkCooldown;
  final DateTime Function() _clock;

  UpdateCheck? _latestCheck;
  String? _readVersion;
  String? _osNotifiedVersion;
  String? _promptedVersionInSession;
  DateTime? _lastCheckedAt;
  Future<bool>? _inFlightCheck;
  bool _suppressNextAutoPrompt = false;
  bool _dialogOpen = false;
  bool _disposed = false;

  UpdateCheck? get latestCheck => _latestCheck;
  AppUpdateRelease? get availableRelease => _latestCheck?.release;
  bool get hasAvailableUpdate => availableRelease != null;
  bool get isDialogOpen => _dialogOpen;

  bool get isUnread {
    final release = availableRelease;
    if (release == null) return false;
    return _readVersion != release.version;
  }

  void setDialogOpen(bool open, {String? promptedVersion}) {
    _dialogOpen = open;
    if (open) {
      final version = promptedVersion ?? availableRelease?.version;
      if (version != null) {
        _promptedVersionInSession = version;
      }
    }
  }

  void suppressAutoPromptForLaunch() {
    _suppressNextAutoPrompt = true;
  }

  Future<void> adoptCheck(
    UpdateCheck check, {
    bool markAsRead = false,
  }) async {
    if (_disposed) return;
    final prefs = await SharedPreferences.getInstance();
    if (_disposed) return;
    _readVersion ??= prefs.getString(readVersionPrefKey);
    _osNotifiedVersion ??= prefs.getString(osNotifiedVersionPrefKey);
    _latestCheck = check;
    _lastCheckedAt = _clock();
    final release = check.release;
    if (release == null) {
      await service.cancelSystemNotification();
    } else if (markAsRead) {
      _readVersion = release.version;
      _promptedVersionInSession = release.version;
      await prefs.setString(readVersionPrefKey, release.version);
    }
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<bool> checkForUpdates({bool force = false}) {
    if (_disposed) return Future<bool>.value(false);
    final existing = _inFlightCheck;
    if (existing != null) return existing;
    final now = _clock();
    if (!force &&
        _lastCheckedAt != null &&
        now.difference(_lastCheckedAt!) < checkCooldown) {
      return Future<bool>.value(false);
    }
    final future = _performCheck();
    _inFlightCheck = future;
    return future.whenComplete(() {
      if (identical(_inFlightCheck, future)) {
        _inFlightCheck = null;
      }
    });
  }

  Future<bool> _performCheck() async {
    try {
      final check = await service.check();
      if (_disposed) return false;
      _lastCheckedAt = _clock();

      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return false;
      _readVersion = prefs.getString(readVersionPrefKey);
      _osNotifiedVersion = prefs.getString(osNotifiedVersionPrefKey);
      _latestCheck = check;

      final release = check.release;
      if (release == null) {
        await service.cancelSystemNotification();
        if (!_disposed) notifyListeners();
        return false;
      }

      if (!_disposed) notifyListeners();

      if (_osNotifiedVersion != release.version) {
        final shown = await service.showSystemNotification(release);
        if (_disposed) return false;
        if (shown) {
          _osNotifiedVersion = release.version;
          await prefs.setString(osNotifiedVersionPrefKey, release.version);
        }
      }

      if (_disposed) return false;
      if (_suppressNextAutoPrompt || _dialogOpen) {
        _suppressNextAutoPrompt = false;
        _promptedVersionInSession = release.version;
        return false;
      }
      if (_promptedVersionInSession == release.version) {
        return false;
      }
      _promptedVersionInSession = release.version;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> markRead() async {
    if (_disposed) return;
    final release = availableRelease;
    if (release == null || _readVersion == release.version) return;
    _readVersion = release.version;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (_disposed) return;
    await prefs.setString(readVersionPrefKey, release.version);
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsService) {
      service.dispose();
    }
    super.dispose();
  }
}
