import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/learning_sounds.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import 'level_up_models.dart';
import 'level_up_repository.dart';

class LevelUpController extends ChangeNotifier {
  LevelUpController({
    required this.repository,
    this.onPromoted,
    this.onSessionChanged,
  });

  final LevelUpRepository repository;
  final Future<void> Function(LevelUpSession promoted)? onPromoted;
  final VoidCallback? onSessionChanged;

  LevelUpOverview? overview;
  LevelUpSession? session;
  bool loading = false;
  bool busy = false;
  String? error;
  bool _disposed = false;
  final Set<String> _notifiedPromotedSessions = <String>{};

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> loadOverview() async {
    if (_disposed) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await repository.overview();
      if (_disposed) return;
      overview = result;
      session = result.activeSession;
    } catch (e) {
      if (_disposed) return;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.loadOverview');
    } finally {
      if (!_disposed) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<LevelUpSession?> startOrResumeSession() async {
    if (_disposed || busy) return session;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.startSession();
      if (_disposed) return null;
      session = next;
      onSessionChanged?.call();
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.startSession');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<LevelUpSession?> refreshSession(String sessionId) async {
    if (_disposed) return null;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.getSession(sessionId);
      if (_disposed) return null;
      session = next;
      await _checkPromoted(next, playSound: false);
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.loadSession');
      return null;
    } finally {
      if (!_disposed) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<LevelUpSession?> startStage(
    String sessionId,
    String skill, {
    bool retry = false,
  }) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.startStage(sessionId, skill, retry: retry);
      if (_disposed) return null;
      session = next;
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.startStage');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<({LevelUpSession session, bool? lastAnswerCorrect, bool timedOut})?>
  answerMcq(
    String sessionId,
    String skill, {
    required String itemId,
    required String selectedOption,
  }) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final res = await repository.answerMcq(
        sessionId,
        skill,
        itemId: itemId,
        selectedOption: selectedOption,
      );
      if (_disposed) return null;
      session = res.session;
      await _checkPromoted(res.session);
      onSessionChanged?.call();
      return res;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.answerMcq');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<LevelUpSession?> timeoutStage(String sessionId, String skill) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.timeoutStage(sessionId, skill);
      if (_disposed) return null;
      session = next;
      await _checkPromoted(next);
      onSessionChanged?.call();
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.timeoutStage');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<({LevelUpSession session, bool processing})?> submitSpeaking(
    String sessionId, {
    required String submissionId,
  }) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final res = await repository.submitSpeaking(
        sessionId,
        submissionId: submissionId,
      );
      if (_disposed) return null;
      session = res.session;
      await _checkPromoted(res.session);
      onSessionChanged?.call();
      return res;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.submitSpeaking');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<({LevelUpSession session, bool processing})?> syncSpeaking(
    String sessionId,
  ) async {
    if (_disposed) return null;
    try {
      final res = await repository.syncSpeaking(sessionId);
      if (_disposed) return null;
      session = res.session;
      await _checkPromoted(res.session);
      if (!res.processing) {
        onSessionChanged?.call();
      }
      notifyListeners();
      return res;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.syncSpeaking');
      notifyListeners();
      return null;
    }
  }

  Future<LevelUpSession?> submitWriting(
    String sessionId, {
    required String essay,
  }) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.submitWriting(sessionId, essay: essay);
      if (_disposed) return null;
      session = next;
      await _checkPromoted(next);
      onSessionChanged?.call();
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.submitWriting');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<LevelUpSession?> finalizeSession(String sessionId) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.finalizeSession(sessionId);
      if (_disposed) return null;
      session = next;
      await _checkPromoted(next);
      onSessionChanged?.call();
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.finalizeSession');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<LevelUpSession?> abandonSession(String sessionId) async {
    if (_disposed || busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final next = await repository.abandonSession(sessionId);
      if (_disposed) return null;
      session = next;
      overview = null;
      onSessionChanged?.call();
      return next;
    } catch (e) {
      if (_disposed) return null;
      error = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('level_up.errors.abandonSession');
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> raiseTargetCefr(String nextCefr) async {
    await repository.updateTargetCefr(nextCefr);
  }

  Future<void> _checkPromoted(
    LevelUpSession next, {
    bool playSound = true,
  }) async {
    if (next.status == 'PASSED' &&
        next.id.isNotEmpty &&
        onPromoted != null &&
        _notifiedPromotedSessions.add(next.id)) {
      if (playSound) {
        unawaited(LearningSounds.instance.play(LearningCue.promotion));
      }
      try {
        await onPromoted!(next);
      } catch (_) {}
    }
  }
}
