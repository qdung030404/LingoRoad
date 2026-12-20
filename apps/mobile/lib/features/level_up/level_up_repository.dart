import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import 'level_up_models.dart';

abstract class LevelUpRepository {
  Future<LevelUpOverview> overview();
  Future<LevelUpSession> startSession();
  Future<LevelUpSession> getSession(String sessionId);
  Future<LevelUpSession> abandonSession(String sessionId);
  Future<LevelUpSession> finalizeSession(String sessionId);
  Future<LevelUpSession> startStage(
    String sessionId,
    String skill, {
    bool retry = false,
  });
  Future<({LevelUpSession session, bool? lastAnswerCorrect, bool timedOut})>
  answerMcq(
    String sessionId,
    String skill, {
    required String itemId,
    required String selectedOption,
  });
  Future<LevelUpSession> timeoutStage(String sessionId, String skill);
  Future<({LevelUpSession session, bool processing})> submitSpeaking(
    String sessionId, {
    required String submissionId,
  });
  Future<({LevelUpSession session, bool processing})> syncSpeaking(
    String sessionId,
  );
  Future<LevelUpSession> submitWriting(
    String sessionId, {
    required String essay,
  });
  Future<void> updateTargetCefr(String targetCefr);
  String resolveMediaUrl(String path);
}

class ApiLevelUpRepository implements LevelUpRepository {
  ApiLevelUpRepository(this.api);

  final ApiClient api;

  Map<String, dynamic> _requireSessionMap(Map<String, dynamic> json) {
    final raw = json['session'];
    if (raw is! Map) {
      throw ApiFailure(
        AppLocalizations.current.tr('level_up.errors.invalidSessionData'),
      );
    }
    return Map<String, dynamic>.from(raw);
  }

  @override
  Future<LevelUpOverview> overview() async {
    final json = await api.request('GET', '/level-up/overview');
    return LevelUpOverview.fromJson(json);
  }

  @override
  Future<LevelUpSession> startSession() async {
    final json = await api.request('POST', '/level-up/sessions', data: {});
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<LevelUpSession> getSession(String sessionId) async {
    final json = await api.request('GET', '/level-up/sessions/$sessionId');
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<LevelUpSession> abandonSession(String sessionId) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/abandon',
      data: {},
    );
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<LevelUpSession> finalizeSession(String sessionId) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/finalize',
      data: {},
    );
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<LevelUpSession> startStage(
    String sessionId,
    String skill, {
    bool retry = false,
  }) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/stages/$skill/start',
      data: {'retry': retry},
    );
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<({LevelUpSession session, bool? lastAnswerCorrect, bool timedOut})>
  answerMcq(
    String sessionId,
    String skill, {
    required String itemId,
    required String selectedOption,
  }) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/stages/$skill/answer',
      data: {'itemId': itemId, 'selectedOption': selectedOption},
    );
    final rawSession = _requireSessionMap(json);
    return (
      session: LevelUpSession.fromJson(rawSession),
      lastAnswerCorrect: json['lastAnswerCorrect'] as bool?,
      timedOut: json['timedOut'] == true,
    );
  }

  @override
  Future<LevelUpSession> timeoutStage(String sessionId, String skill) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/stages/$skill/timeout',
      data: {},
    );
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<({LevelUpSession session, bool processing})> submitSpeaking(
    String sessionId, {
    required String submissionId,
  }) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/stages/SPEAKING/submit',
      data: {'submissionId': submissionId},
      receiveTimeout: const Duration(seconds: 45),
    );
    return (
      session: LevelUpSession.fromJson(_requireSessionMap(json)),
      processing: json['processing'] == true,
    );
  }

  @override
  Future<({LevelUpSession session, bool processing})> syncSpeaking(
    String sessionId,
  ) async {
    final json = await api.request(
      'GET',
      '/level-up/sessions/$sessionId/stages/SPEAKING/sync',
    );
    return (
      session: LevelUpSession.fromJson(_requireSessionMap(json)),
      processing: json['processing'] == true,
    );
  }

  @override
  Future<LevelUpSession> submitWriting(
    String sessionId, {
    required String essay,
  }) async {
    final json = await api.request(
      'POST',
      '/level-up/sessions/$sessionId/stages/WRITING/submit',
      data: {'essay': essay},
      receiveTimeout: const Duration(seconds: 60),
    );
    return LevelUpSession.fromJson(json);
  }

  @override
  Future<void> updateTargetCefr(String targetCefr) async {
    final preferences = await api.request('GET', '/learning/preferences');
    await api.request(
      'PATCH',
      '/learning/preferences',
      data: {
        'targetCefr': targetCefr,
        'expectedVersion': preferences['version'],
        'dailyGoalMinutes': preferences['dailyGoalMinutes'],
        'preferredKinds': preferences['preferredKinds'],
      },
    );
  }

  @override
  String resolveMediaUrl(String path) => api.config.resolve(path).toString();
}
