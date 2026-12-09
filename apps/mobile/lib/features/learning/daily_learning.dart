import 'package:flutter/foundation.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';

typedef TodayDurationChange = ({
  String date,
  int? expectedPlanVersion,
  int minutes,
});

abstract class DailyRepository {
  Future<Json> ensurePlan();
  Future<Json> preferences();
  Future<Json> savePreferences(Json body);
  Future<Json> progress();
  Future<Json> openActivity(String attemptId, String runId);
  Future<Json> sendSegments(String sessionId, List<Json> segments);
}

/// Optional extended progress capability so existing `implements DailyRepository`
/// test stubs remain 100% backward-compatible without compile errors.
abstract interface class ExtendedDailyRepository implements DailyRepository {
  Future<Json> progressExtended();
}

extension DailyRepositoryExtended on DailyRepository {
  Future<Json> progressExtended() {
    if (this is ExtendedDailyRepository) {
      return (this as ExtendedDailyRepository).progressExtended();
    }
    return Future<Json>.value(const <String, dynamic>{});
  }
}

/// Optional merged progress capability (single HTTP round-trip for base + extended).
abstract interface class MergedDailyRepository implements DailyRepository {
  Future<Json> progressWithExtended();
}

class ApiDailyRepository
    implements DailyRepository, ExtendedDailyRepository, MergedDailyRepository {
  ApiDailyRepository(this.api);
  final ApiClient api;
  @override
  Future<Json> ensurePlan() =>
      api.request('POST', '/learning/plan/today', data: {});
  @override
  Future<Json> preferences() => api.request('GET', '/learning/preferences');
  @override
  Future<Json> savePreferences(Json body) =>
      api.request('PATCH', '/learning/preferences', data: body);
  @override
  Future<Json> progress() => api.request('GET', '/learning/progress');
  @override
  Future<Json> progressExtended() =>
      api.request('GET', '/learning/progress/extended');
  @override
  Future<Json> progressWithExtended() =>
      api.request('GET', '/learning/progress?includeExtended=true');
  @override
  Future<Json> openActivity(String attemptId, String runId) => api.request(
    'POST',
    '/learning/attempts/$attemptId/activity-sessions',
    data: {'clientRunId': runId},
  );
  @override
  Future<Json> sendSegments(String sessionId, List<Json> segments) =>
      api.request(
        'POST',
        '/learning/activity-sessions/$sessionId/segments',
        data: {'segments': segments},
      );
}

class DailyLearningController extends ChangeNotifier {
  DailyLearningController({
    required this.repository,
    required this.accountId,
    required this.isCurrent,
    this.onPreferences,
    this.onHomeChanged,
  });
  final DailyRepository repository;
  final String accountId;
  final bool Function() isCurrent;
  final void Function(Json preferences)? onPreferences;
  final Future<void> Function()? onHomeChanged;
  Future<void>? _details;
  DateTime? _detailsAt;
  int _detailsEpoch = 0;
  Json? plan, preferences, progress, progressExtended;
  String? error;
  bool loading = false, _disposed = false;
  int _epoch = 0;
  bool get active => !_disposed && isCurrent();
  Json get today => Map<String, dynamic>.from(progress?['today'] as Map? ?? {});
  @override
  void notifyListeners() {
    if (active) super.notifyListeners();
  }

  void applyHome(Json home) {
    if (!active) return;
    plan = (home['plan'] as Map?)?.cast<String, dynamic>();
    preferences = (home['preferences'] as Map).cast<String, dynamic>();
    onPreferences?.call(preferences!);
    progress = {
      ...?progress,
      'today': home['today'],
      'days': home['days'],
      'totals': {...?(progress?['totals'] as Map?), ...(home['totals'] as Map)},
      'milestones': home['milestones'] ?? progress?['milestones'],
      'placementCefr': home['placementCefr'] ?? progress?['placementCefr'],
    };
    error = null;
    notifyListeners();
  }

  void invalidateDetails() {
    _detailsEpoch++;
    loading = false;
    _detailsAt = null;
    _details = null;
  }

  Future<void> loadDetails() {
    if (!active) return Future.value();
    final at = _detailsAt;
    if (at != null &&
        DateTime.now().difference(at) < const Duration(seconds: 60)) {
      return Future.value();
    }
    return _details ??= _loadDetails(_detailsEpoch);
  }

  Future<void> _loadDetails(int epoch) async {
    await Future<void>.value();
    if (!active || epoch != _detailsEpoch) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      Json? baseProgress;
      Json? extended;
      if (repository is MergedDailyRepository) {
        try {
          final merged = await (repository as MergedDailyRepository)
              .progressWithExtended();
          final rawExt = merged['extended'];
          if (rawExt is Map && rawExt.isNotEmpty) {
            extended = rawExt.cast<String, dynamic>();
            baseProgress = Map<String, dynamic>.from(merged)
              ..remove('extended');
          } else if (merged.containsKey('today') ||
              merged.containsKey('totals') ||
              merged.containsKey('days')) {
            baseProgress = merged;
            extended = await repository
                .progressExtended()
                .then<Json?>((value) => value)
                .catchError((Object _) => null);
          }
        } catch (_) {
          // Fall back to legacy parallel endpoints (older backend or test stubs).
        }
      }
      if (baseProgress == null) {
        final results = await Future.wait<Object?>([
          repository.progress(),
          repository
              .progressExtended()
              .then<Json?>((value) => value)
              .catchError((Object _) => null),
        ]);
        baseProgress = results[0]! as Json;
        extended = results[1] as Json?;
      }
      if (!active || epoch != _detailsEpoch) return;
      progress = baseProgress;
      if (extended != null && extended.isNotEmpty) {
        progressExtended = extended;
      }
      _detailsAt = DateTime.now();
    } catch (e) {
      if (active && epoch == _detailsEpoch) {
        error = e is ApiFailure
            ? e.message
            : AppLocalizations.current.tr('learning.daily.loadProgressFailed');
      }
    } finally {
      if (active && epoch == _detailsEpoch) {
        loading = false;
        _details = null;
        notifyListeners();
      }
    }
  }

  Future<void> refresh() => onHomeChanged?.call() ?? refreshLegacy();

  Future<void> refreshLegacy() async {
    if (!active) return;
    final epoch = ++_epoch;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final response = await repository.ensurePlan();
      final results = await Future.wait([
        repository.preferences(),
        repository.progress(),
      ]);
      if (!active || epoch != _epoch) return;
      if (results[0]['dailyGoalMinutes'] is! num ||
          results[0]['version'] is! num ||
          results[0]['preferredKinds'] is! List ||
          results[1]['today'] is! Map ||
          results[1]['totals'] is! Map ||
          results[1]['days'] is! List) {
        throw ApiFailure(
          AppLocalizations.current.tr('learning.daily.incompletePlanResponse'),
          code: 'LEARNING_RESPONSE_INVALID',
        );
      }
      plan = (response['plan'] as Map?)?.cast<String, dynamic>();
      preferences = results[0];
      onPreferences?.call(preferences!);
      progress = results[1];
      _detailsAt = DateTime.now();
    } catch (e) {
      if (active && epoch == _epoch) {
        error = e is ApiFailure
            ? e.message
            : AppLocalizations.current.tr('learning.daily.loadPlanFailed');
      }
    } finally {
      if (active && epoch == _epoch) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> save(
    int minutes,
    List<String> kinds, {
    int? expectedVersion,
    TodayDurationChange? todayDuration,
  }) async {
    await repository.savePreferences({
      'dailyGoalMinutes': minutes,
      'preferredKinds': kinds,
      'expectedVersion': expectedVersion ?? preferences!['version'],
      if (todayDuration != null)
        'todayDuration': {
          'date': todayDuration.date,
          'expectedPlanVersion': todayDuration.expectedPlanVersion,
          'minutes': todayDuration.minutes,
        },
    });
    if (active) await refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    super.dispose();
  }
}
