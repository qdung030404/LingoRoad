part of 'learning_controller.dart';

class LearningAttemptController extends ChangeNotifier {
  LearningAttemptController({required this.owner});
  final LearningController owner;
  LearningRepository get repository => owner.repository;
  LearningAttempt? attempt;
  bool loading = true, busy = false, syncing = false;
  String? error, notice;
  Json? _pending;
  String? _optimisticPhase;
  int? _optimisticIndex;
  bool _disposed = false;
  int _loadEpoch = 0;
  int _moveSeq = 0;
  Timer? _timer;
  Future<void> _storage = Future.value();
  Future<void> _progressQueue = Future.value();
  Future<void>? _pendingProgress;
  Future<void>? _inFlightFlushProgress;
  Future<bool>? _flush;
  Future<LearningAttempt> Function()? _failedAction;
  final Map<String, Json> _aiExplanations = {};
  final Set<String> _explainingQuestions = {};
  final Map<String, String> _explainErrors = {};
  bool get active => !_disposed && owner.active;
  bool get unsynced => _pending != null;
  Json? aiExplanation(String questionId) => _aiExplanations[questionId];
  bool isExplaining(String questionId) =>
      _explainingQuestions.contains(questionId);
  String? explainError(String questionId) => _explainErrors[questionId];
  String get _key => 'learning.pending.${owner.accountId}.${attempt!.id}';
  @override
  void notifyListeners() {
    if (active) super.notifyListeners();
  }

  String get phase => _optimisticPhase ?? attempt!.phase;
  int get index => _optimisticIndex ?? attempt!.index;
  String? selected(String questionId) {
    final answer = attempt!.answer(questionId);
    if (answer?['checked'] == true) return answer?['optionId'] as String?;
    if (_pending?['questionId'] == questionId) {
      return _pending?['optionId'] as String?;
    }
    return answer?['optionId'] as String?;
  }

  Future<void> _waitForPendingProgress() async {
    while (_pendingProgress != null) {
      final pending = _pendingProgress!;
      await pending.catchError((_) {});
      if (!active) return;
    }
  }

  Future<void> load({String? lessonId, String? attemptId}) async {
    final epoch = ++_loadEpoch;
    _moveSeq++;
    _optimisticPhase = null;
    _optimisticIndex = null;
    _pendingProgress = null;
    _inFlightFlushProgress = null;
    _timer?.cancel();
    loading = true;
    error = null;
    _aiExplanations.clear();
    _explainingQuestions.clear();
    _explainErrors.clear();
    notifyListeners();
    try {
      final result = attemptId != null
          ? await repository.attempt(attemptId)
          : await repository.start(lessonId!);
      if (!active || epoch != _loadEpoch) return;
      attempt = result;
      _pending = null;
      final prefs = await SharedPreferences.getInstance();
      if (!active || epoch != _loadEpoch) return;
      final raw = prefs.getString(_key);
      if (raw != null) {
        _pending = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        await _reconcile();
      }
    } catch (e) {
      if (active && epoch == _loadEpoch) error = _message(e);
    } finally {
      if (active && epoch == _loadEpoch) {
        loading = false;
        notifyListeners();
        if (_pending != null) {
          _timer = Timer(const Duration(milliseconds: 500), () {
            flush();
          });
        }
      }
    }
  }

  String _message(Object e) => e is ApiFailure
      ? e.message
      : AppLocalizations.current.tr('learning.attempt.saveProgressFailed');
  Future<void> _persist() {
    return _writeDraft(_key, _pending == null ? null : jsonEncode(_pending));
  }

  Future<void> _writeDraft(String key, String? value) {
    final next = _storage.catchError((_) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final ok = value == null
          ? await prefs.remove(key)
          : await prefs.setString(key, value);
      if (!ok) throw StateError('Draft storage unavailable');
    });
    _storage = next;
    return next;
  }

  Future<void> _reconcile() async {
    final pending = _pending;
    if (pending == null) return;
    final answer = attempt!.answer(pending['questionId'] as String? ?? '');
    if (attempt!.completed ||
        answer?['checked'] == true ||
        pending['expectedVersion'] != attempt!.version) {
      // A newer server version can be a lost response or another device's edit.
      final same =
          attempt!.phase == pending['phase'] &&
          attempt!.index == pending['index'] &&
          (pending['questionId'] == null ||
              answer?['optionId'] == pending['optionId']);
      if (!same && !attempt!.completed) {
        notice = AppLocalizations.current.tr(
          'learning.attempt.progressChangedReselect',
        );
      }
      _pending = null;
      await _persist();
    }
  }

  Future<void> select(String questionId, String optionId) async {
    if (!active ||
        busy ||
        attempt == null ||
        attempt!.completed ||
        attempt!.answer(questionId)?['checked'] == true) {
      return;
    }
    if (attempt!.lesson.kind != 'LISTENING' &&
        selected(questionId) != optionId) {
      LearningCue.select.play();
    }
    _timer?.cancel();
    _pending = {
      'expectedVersion': attempt!.version,
      'phase': phase,
      'index': index,
      'questionId': questionId,
      'optionId': optionId,
    };
    error = null;
    notice = null;
    notifyListeners();
    try {
      await _persist();
    } catch (e) {
      if (active) {
        error = _message(e);
        notifyListeners();
      }
    }
  }

  Future<bool> flush() {
    _timer?.cancel();
    if (_flush != null) return _flush!;
    final future = _flushPending();
    _flush = future;
    return future.whenComplete(() {
      _flush = null;
    });
  }

  Future<bool> _flushPending() async {
    if (!active) return false;
    await _waitForPendingProgress();
    if (!active) return false;
    final pending = _pending;
    if (pending == null) return true;
    final flushFuture = _executeFlushPending(pending);
    _inFlightFlushProgress = flushFuture;
    try {
      return await flushFuture;
    } finally {
      if (identical(_inFlightFlushProgress, flushFuture)) {
        _inFlightFlushProgress = null;
      }
    }
  }

  Future<bool> _executeFlushPending(Json pending) async {
    syncing = true;
    error = null;
    notifyListeners();
    try {
      // Retry local storage as well as the network after a previous write failed.
      await _persist();
      if (!active) return false;
      final result = await repository.progress(attempt!.id, pending);
      if (!active) return false;
      attempt = result;
      if (identical(_pending, pending)) {
        _pending = null;
        await _persist();
      }
      return true;
    } catch (e) {
      if (!active) return false;
      if (e is ApiFailure && e.status == 409) {
        try {
          attempt = await repository.attempt(attempt!.id);
          if (!active) return false;
          await _reconcile();
        } catch (reloadError) {
          if (active) error = _message(reloadError);
          return false;
        }
      } else {
        error = _message(e);
      }
      return false;
    } finally {
      if (active) {
        syncing = false;
        notifyListeners();
      }
    }
  }

  Future<void> _action(
    Future<LearningAttempt> Function() action, {
    bool Function()? flushPending,
  }) async {
    if (!active || busy) return;
    busy = true;
    _failedAction = null;
    error = null;
    notice = null;
    notifyListeners();
    try {
      final hadPendingProgress = _pendingProgress != null;
      await _waitForPendingProgress();
      if (!active || attempt == null || attempt!.completed) return;
      if (hadPendingProgress && (error != null || notice != null)) return;
      if ((flushPending?.call() ?? true) && (!await flush() || !active)) return;
      final result = await action();
      if (!active) return;
      attempt = result;
    } catch (e) {
      if (!active) return;
      if (e is ApiFailure && e.status == 409) {
        try {
          attempt = await repository.attempt(attempt!.id);
          if (!active) return;
          await _reconcile();
          notice = AppLocalizations.current.tr(
            'learning.attempt.progressChangedReloaded',
          );
        } catch (reloadError) {
          if (active) {
            error = _message(reloadError);
            _failedAction = () => repository.attempt(attempt!.id);
          }
        }
      } else {
        error = _message(e);
        _failedAction = action;
      }
    } finally {
      if (active) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> retry() async {
    if (!active || busy || syncing) return;
    if (_failedAction != null) {
      await _action(_failedAction!, flushPending: () => false);
    } else if (_pending != null) {
      await flush();
    }
  }

  /// Optimistically updates position in 0ms while serializing server syncs
  /// so subsequent check/submit/move calls always read a fresh version.
  Future<void> move(String targetPhase, int targetIndex) {
    if (!active || busy || attempt == null || attempt!.completed) {
      return Future.value();
    }
    final loadEpoch = _loadEpoch;
    if (attempt!.lesson.kind != 'LISTENING' &&
        (targetPhase != phase || targetIndex != index)) {
      LearningCue.advance.play();
    }
    final moveToken = ++_moveSeq;
    _timer?.cancel();
    _optimisticPhase = targetPhase;
    _optimisticIndex = targetIndex;
    _failedAction = null;
    error = null;
    notice = null;
    final Json moveDraft = {
      'expectedVersion': attempt!.version,
      'phase': targetPhase,
      'index': targetIndex,
    };
    _pending = moveDraft;
    notifyListeners();

    final next = _progressQueue.catchError((_) {}).then((_) async {
      await _inFlightFlushProgress?.catchError((_) {});
      if (!active ||
          loadEpoch != _loadEpoch ||
          attempt == null ||
          attempt!.completed) {
        if (active && loadEpoch == _loadEpoch && moveToken == _moveSeq) {
          _optimisticPhase = null;
          _optimisticIndex = null;
          notifyListeners();
        }
        return;
      }
      if (moveToken != _moveSeq) return;
      final current = attempt!;
      final payload = <String, dynamic>{
        'expectedVersion': current.version,
        'phase': targetPhase,
        'index': targetIndex,
      };
      if (identical(_pending, moveDraft)) {
        _pending = payload;
      }
      try {
        if (identical(_pending, payload)) {
          await _persist();
          if (!active || loadEpoch != _loadEpoch) return;
        }
        final result = await repository.progress(current.id, payload);
        if (!active || loadEpoch != _loadEpoch) return;
        attempt = result;
        if (identical(_pending, payload) || identical(_pending, moveDraft)) {
          if (moveToken == _moveSeq) {
            _pending = null;
            await _persist().catchError((_) {});
          }
        } else if (_pending != null) {
          _pending!['expectedVersion'] = result.version;
          await _persist().catchError((_) {});
        }
        if (active && loadEpoch == _loadEpoch && moveToken == _moveSeq) {
          _optimisticPhase = null;
          _optimisticIndex = null;
          notifyListeners();
        }
      } catch (e) {
        if (!active || loadEpoch != _loadEpoch) return;
        if (e is ApiFailure && e.status == 409) {
          _moveSeq++;
          _optimisticPhase = null;
          _optimisticIndex = null;
          try {
            attempt = await repository.attempt(current.id);
            if (!active || loadEpoch != _loadEpoch) return;
            await _reconcile();
            notice = AppLocalizations.current.tr(
              'learning.attempt.progressChangedReloaded',
            );
          } catch (reloadError) {
            if (active && loadEpoch == _loadEpoch) {
              error = _message(reloadError);
              _failedAction = () => repository.attempt(current.id);
            }
          }
          if (active && loadEpoch == _loadEpoch) notifyListeners();
          return;
        }
        if (moveToken == _moveSeq) {
          _optimisticPhase = null;
          _optimisticIndex = null;
          error = _message(e);
          if (_pending == null || identical(_pending, moveDraft)) {
            _pending = payload;
          } else {
            _pending!['expectedVersion'] = current.version;
          }
          await _persist().catchError((_) {});
          if (active && loadEpoch == _loadEpoch) notifyListeners();
        }
      }
    });
    _progressQueue = next;
    late final Future<void> tracked;
    tracked = next.whenComplete(() {
      if (identical(_pendingProgress, tracked)) {
        _pendingProgress = null;
      }
    });
    _pendingProgress = tracked;
    return tracked;
  }

  Future<void> check(String questionId) => _action(
    () async {
      final option = selected(questionId);
      if (option == null) {
        throw ApiFailure(
          AppLocalizations.current.tr('learning.attempt.selectOptionFirst'),
        );
      }
      final result = await repository.check(attempt!.id, questionId, {
        'expectedVersion': attempt!.version,
        'optionId': option,
      });
      final answer = result.answer(questionId);
      if (active &&
          result.lesson.kind != 'LISTENING' &&
          answer?['checked'] == true &&
          answer?['isCorrect'] is bool) {
        (answer!['isCorrect'] == true ? LearningCue.correct : LearningCue.retry)
            .play();
      }
      if (active && _pending?['questionId'] == questionId) {
        _pending = null;
        await _persist();
      }
      return result;
    },
    flushPending: () =>
        _pending != null && _pending?['questionId'] != questionId,
  );
  Future<void> submit() => _action(() async {
    final submitted = await repository.submit(attempt!.id, attempt!.version);
    if (active) {
      if (submitted.completed &&
          const {'GRAMMAR', 'READING'}.contains(submitted.lesson.kind)) {
        unawaited(LearningSounds.instance.play(LearningCue.lesson));
      }
      final levelChange = submitted.levelChange;
      if (levelChange != null) {
        owner.onLevelChanged?.call(submitted, levelChange);
      }
      final levelUpReady = submitted.levelUpReady;
      if (levelUpReady != null) {
        owner.onLevelUpReady?.call(levelUpReady);
      }
      owner.invalidateHome();
    }
    return submitted;
  });

  Future<bool> cancel() async {
    final current = attempt;
    if (!active || current == null || current.completed) return true;
    if (busy) return false;
    final key = _key;
    _timer?.cancel();
    busy = true;
    error = null;
    notice = null;
    notifyListeners();
    try {
      await _waitForPendingProgress();
      await _flush?.catchError((_) => false);
      if (!active || attempt?.id != current.id || attempt?.completed == true) {
        return false;
      }
      try {
        await repository.cancel(current.id);
      } on ApiFailure catch (e) {
        if (e.status != 404 || e.code != 'LEARNING_ATTEMPT_NOT_FOUND') rethrow;
      }
      if (attempt?.id == current.id) _pending = null;
      await _writeDraft(key, null).catchError((_) {});
      if (active) owner.invalidateHome();
      return true;
    } on ApiFailure catch (e) {
      if (e.status == 409 && active) {
        try {
          final latest = await repository.attempt(current.id);
          if (!active) return false;
          attempt = latest;
          if (latest.completed) {
            await _reconcile();
            if (!active) return false;
            notice = AppLocalizations.current.tr(
              'learning.attempt.completedElsewhere',
            );
            return false;
          }
        } catch (_) {
          /* Preserve the cancellation error for retry. */
        }
      }
      if (active) error = e.message;
      return false;
    } catch (_) {
      if (active) {
        error = AppLocalizations.current.tr('learning.attempt.cancelFailed');
      }
      return false;
    } finally {
      if (active) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> explainQuestion(String questionId) async {
    final current = attempt;
    final previous = _aiExplanations[questionId];
    if (!active ||
        current == null ||
        !(current.lesson.kind == 'READING' ||
            (current.lesson.kind == 'LISTENING' && current.completed)) ||
        current.answer(questionId)?['checked'] != true ||
        previous?['source'] == 'AI' ||
        previous?['retryable'] == false ||
        _explainingQuestions.contains(questionId)) {
      return;
    }
    final epoch = _loadEpoch;
    _explainingQuestions.add(questionId);
    _explainErrors.remove(questionId);
    notifyListeners();
    try {
      final result = await repository.explainAnswer(current.id, questionId);
      if (!active || epoch != _loadEpoch) return;
      _aiExplanations[questionId] = result;
    } catch (e) {
      if (!active || epoch != _loadEpoch) return;
      _explainErrors[questionId] = e is ApiFailure
          ? e.message
          : AppLocalizations.current.tr('learning.attempt.explainFailed');
    } finally {
      if (active && epoch == _loadEpoch) {
        _explainingQuestions.remove(questionId);
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
