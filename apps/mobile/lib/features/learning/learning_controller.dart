import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_client.dart';
import '../../core/learning_sounds.dart';
import '../../core/l10n/app_localizations.dart';
import '../ai_tutor/ai_tutor_controller.dart';
import '../grammar/grammar_controller.dart';
import '../level_up/level_up_models.dart';
import '../vocabulary/vocabulary_controller.dart';
import 'learning_repository.dart';
import 'daily_learning.dart';
import 'activity_collector.dart';
import 'home_cache.dart';
part 'learning_attempt_controller.dart';

/// Owns one learner's server state. Pending edits never become graded answers.
class LearningController extends ChangeNotifier {
  LearningController({
    required this.repository,
    required this.accountId,
    this.isAccountCurrent,
    this.daily,
    this.vocabulary,
    this.aiTutor,
    this.grammar,
    this.fetchHome,
    this.onHome,
    this.onPlanReady,
    this.onHomeInvalidated,
    this.onHomeForbidden,
    this.onGoalJustMet,
    this.onLevelChanged,
    this.onLevelUpReady,
  });
  final LearningRepository repository;
  final String accountId;
  final bool Function()? isAccountCurrent;
  final DailyLearningController? daily;
  final VocabularyController? vocabulary;
  final AiTutorController? aiTutor;
  final GrammarController? grammar;
  final Future<Json> Function()? fetchHome;
  final void Function(Json value)? onHome;
  final void Function(Json value)? onPlanReady;
  final VoidCallback? onHomeInvalidated;
  final VoidCallback? onHomeForbidden;
  final VoidCallback? onGoalJustMet;
  final void Function(LearningAttempt attempt, Json levelChange)?
  onLevelChanged;
  final void Function(Json levelUpReady)? onLevelUpReady;
  int _catalogueEpoch = 0;
  Future<void>? _refreshing, _catalogueRequest;
  Future<Json>? _ensurePlanRequest;
  DateTime? _loadedAt, _catalogueAt;
  String? _loadedDate;
  Json? _home;
  LevelUpBannerInfo? _cachedLevelUpBanner;
  int? get unreadNotificationCount =>
      (_home?['unreadNotificationCount'] as num?)?.toInt();
  String? get currentCefr =>
      (_home?['currentCefr'] ?? _home?['placementCefr']) as String?;
  LevelUpBannerInfo? get levelUpBanner => _cachedLevelUpBanner;
  bool _legacy = false;
  bool catalogueLoading = false;
  bool get catalogueLoaded => _catalogueAt != null;
  String? catalogueError;
  bool get usesHomeApi => fetchHome != null && !_legacy;
  ActivityOutbox? _activity;
  ActivityOutbox? get activity => daily == null
      ? null
      : (_activity ??= ActivityOutbox(
          owner: daily!,
          onGoalJustMet: onGoalJustMet,
        ));
  List<LearningLesson> lessons = [];
  Json summary = {};
  bool loading = false;
  String? error;
  bool _disposed = false;
  int _epoch = 0;
  bool get active => !_disposed && (isAccountCurrent?.call() ?? true);
  @override
  void notifyListeners() {
    if (active) super.notifyListeners();
  }

  void showCachedHome(Json snapshot) {
    if (!validHomeSnapshot(snapshot)) return;
    final sameDate = snapshot['date'] == homeLearningDate();
    final value = sameDate
        ? snapshot
        : {
            ...snapshot,
            'plan': null,
            'continueLesson': null,
            'today': <String, dynamic>{},
          };
    _applyHome(value);
  }

  void _applyHome(Json value) {
    _home = value;
    final rawBanner = value['levelUpBanner'];
    _cachedLevelUpBanner = rawBanner is Map
        ? LevelUpBannerInfo.fromJson(Map<String, dynamic>.from(rawBanner))
        : null;
    summary = (value['totals'] as Map).cast<String, dynamic>();
    daily?.applyHome(value);
  }

  void invalidateHome() {
    if (!active) return;
    _epoch++;
    _refreshing = null;
    _loadedAt = null;
    _catalogueAt = null;
    _catalogueEpoch++;
    daily?.invalidateDetails();
    onHomeInvalidated?.call();
  }

  Future<void> refreshIfStale() {
    final at = _loadedAt;
    if (at != null &&
        _loadedDate == homeLearningDate() &&
        DateTime.now().difference(at) < const Duration(seconds: 60)) {
      return Future.value();
    }
    if (_home != null && _home!['date'] != homeLearningDate()) {
      showCachedHome(_home!);
    }
    return refresh();
  }

  Future<void> refresh() {
    if (!active) return Future.value();
    return _refreshing ??= _refresh(++_epoch);
  }

  Future<Json> _coalescedEnsurePlan() {
    final pending = _ensurePlanRequest;
    if (pending != null) return pending;
    final task = daily!.repository.ensurePlan();
    _ensurePlanRequest = task;
    return task.whenComplete(() {
      if (identical(_ensurePlanRequest, task)) {
        _ensurePlanRequest = null;
      }
    });
  }

  Future<void> _refresh(int epoch) async {
    await Future<void>.value();
    if (!active || epoch != _epoch) return;
    loading = true;
    error = null;
    var notifiedFinal = false;
    notifyListeners();
    try {
      if (usesHomeApi) {
        final value = await _requestHome();
        if (!active || epoch != _epoch) return;
        if (value != null) {
          if (!validHomeSnapshot(value)) {
            throw ApiFailure(
              AppLocalizations.current.tr(
                'learning.controller.homeResponseInvalid',
              ),
              code: 'LEARNING_RESPONSE_INVALID',
            );
          }
          final initialPlanStatus = value['planStatus']?.toString() ?? 'missing';
          final needsPlan = initialPlanStatus != 'ready' && daily != null;
          if (needsPlan) {
            daily!.loading = true;
            daily!.error = null;
          } else {
            _loadedAt = DateTime.now();
            _loadedDate = value['date'] as String;
          }
          _applyHome(value);
          loading = false;
          if (!needsPlan) {
            _refreshing = null;
            notifiedFinal = true;
          }
          notifyListeners();
          onHome?.call(value);
          if (!needsPlan) {
            onPlanReady?.call(value);
            return;
          }
          try {
            final response = await _coalescedEnsurePlan();
            if (!active || epoch != _epoch) return;
            if (response['date'] != value['date']) {
              daily!.loading = false;
              _refreshing = null;
              notifiedFinal = true;
              Timer.run(() {
                if (active && epoch == _epoch) refresh();
              });
              return;
            }
            final updated = <String, dynamic>{
              ...value,
              'plan': response['plan'],
              'continueLesson': response.containsKey('continueLesson')
                  ? response['continueLesson']
                  : value['continueLesson'],
              'planStatus': 'ready',
            };
            daily!.loading = false;
            _applyHome(updated);
            _loadedAt = DateTime.now();
            _loadedDate = updated['date'] as String;
            _refreshing = null;
            notifiedFinal = true;
            notifyListeners();
            onHome?.call(updated);
            onPlanReady?.call(updated);
          } catch (e) {
            if (!active || epoch != _epoch) return;
            if (e is ApiFailure && e.status == 403) {
              onHomeForbidden?.call();
              return;
            }
            daily!.loading = false;
            daily!.error = e is ApiFailure
                ? e.message
                : AppLocalizations.current.tr(
                    'learning.controller.loadPlanFailed',
                  );
            daily!.notifyListeners();
          }
          return;
        }
        _legacy = true;
        _home = null;
      }
      final result = await Future.wait([
        repository.catalogue(),
        repository.summary(),
      ]);
      if (!active || epoch != _epoch) return;
      lessons = learningItems(
        result[0]['items'],
      ).map(LearningLesson.new).toList();
      summary = result[1];
      _catalogueAt = DateTime.now();
      await daily?.refreshLegacy();
      if (active && epoch == _epoch) {
        _loadedAt = DateTime.now();
        _loadedDate = homeLearningDate();
      }
    } catch (e) {
      if (active && epoch == _epoch) {
        if (usesHomeApi && e is ApiFailure && e.status == 403) {
          onHomeForbidden?.call();
          return;
        }
        error = e is ApiFailure
            ? e.message
            : AppLocalizations.current.tr(
                'learning.controller.loadLessonsFailed',
              );
      }
    } finally {
      if (epoch == _epoch) {
        loading = false;
        _refreshing = null;
        if (active && !notifiedFinal) {
          notifyListeners();
        }
      }
    }
  }

  Future<Json?> _requestHome() async {
    try {
      return await fetchHome!();
    } on ApiFailure catch (e) {
      if (e.status == 404 && e.code != 'LEARNING_RECORD_NOT_FOUND') return null;
      rethrow;
    }
  }

  Future<void> loadCatalogue() {
    if (!active || !usesHomeApi) return Future.value();
    final at = _catalogueAt;
    if (at != null &&
        DateTime.now().difference(at) < const Duration(minutes: 20)) {
      return Future.value();
    }
    return _catalogueRequest ??= _loadCatalogue();
  }

  Future<void> _loadCatalogue() async {
    final epoch = _catalogueEpoch;
    await Future<void>.value();
    if (!active || epoch != _catalogueEpoch) return;
    catalogueLoading = true;
    catalogueError = null;
    notifyListeners();
    try {
      final value = await repository.catalogue();
      if (!active || epoch != _catalogueEpoch) return;
      lessons = learningItems(value['items']).map(LearningLesson.new).toList();
      _catalogueAt = DateTime.now();
    } catch (e) {
      if (active && epoch == _catalogueEpoch) {
        catalogueError = e is ApiFailure
            ? e.message
            : AppLocalizations.current.tr(
                'learning.controller.loadCatalogueFailed',
              );
      }
    } finally {
      if (epoch == _catalogueEpoch) {
        _catalogueRequest = null;
        catalogueLoading = false;
        if (active) notifyListeners();
      }
    }
  }

  LearningLesson? get continueLesson {
    final home = _home;
    if (home != null) {
      final next = home['continueLesson'];
      return next is Map ? LearningLesson(next.cast<String, dynamic>()) : null;
    }
    final id = daily?.plan?['continueLessonId'] ?? summary['continueLessonId'];
    if (daily?.plan != null && daily!.plan!['continueLessonId'] == null) {
      return null;
    }
    for (final lesson in lessons) {
      if (lesson.id == id) return lesson;
    }
    for (final lesson in lessons) {
      if (lesson.state != 'COMPLETED') return lesson;
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _activity?.dispose();
    super.dispose();
  }
}
