import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import 'ai_tutor_models.dart';

class TutorSuggestionsResult {
  const TutorSuggestionsResult({
    required this.currentCefr,
    required this.remainingDailyQuota,
    required this.dailyLimit,
    required this.suggestions,
  });

  final String currentCefr;
  final int remainingDailyQuota;
  final int dailyLimit;
  final List<TutorSuggestion> suggestions;
}

class TutorChatResult {
  const TutorChatResult({
    required this.status,
    required this.replyVi,
    required this.remainingDailyQuota,
    this.vocabCard,
    this.lessonCard,
    this.miniQuiz,
    this.miniQuizzes = const <TutorMiniQuiz>[],
    this.practicePromptCard,
    this.deckDraftCard,
    this.scheduleActionCard,
    this.clozeStoryCard,
    this.translationCard,
    this.roleplayCard,
  });

  final String status;
  final String replyVi;
  final int? remainingDailyQuota;
  final TutorVocabCard? vocabCard;
  final TutorLessonCard? lessonCard;
  final TutorMiniQuiz? miniQuiz;
  final List<TutorMiniQuiz> miniQuizzes;
  final TutorPracticePromptCard? practicePromptCard;
  final TutorDeckDraftCard? deckDraftCard;
  final TutorScheduleActionCard? scheduleActionCard;
  final TutorClozeStoryCard? clozeStoryCard;
  final TutorTranslationCard? translationCard;
  final TutorRoleplayCard? roleplayCard;

  factory TutorChatResult.fromJson(Json data) {
    final parsedMiniQuiz = data['mini_quiz'] is Map
        ? TutorMiniQuiz.fromJson(
            Map<String, dynamic>.from(data['mini_quiz'] as Map),
          )
        : null;
    final rawQuizzes = data['mini_quizzes'];
    final parsedMiniQuizzes = rawQuizzes is List
        ? rawQuizzes
              .whereType<Map>()
              .map((e) => TutorMiniQuiz.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : (parsedMiniQuiz != null ? [parsedMiniQuiz] : const <TutorMiniQuiz>[]);

    return TutorChatResult(
      status: (data['status'] ?? 'ok').toString(),
      replyVi: (data['reply_vi'] ?? '').toString(),
      remainingDailyQuota: (data['remainingDailyQuota'] as num?)?.toInt(),
      vocabCard: data['vocab_card'] is Map
          ? TutorVocabCard.fromJson(
              Map<String, dynamic>.from(data['vocab_card'] as Map),
            )
          : null,
      lessonCard: data['lesson_card'] is Map
          ? TutorLessonCard.fromJson(
              Map<String, dynamic>.from(data['lesson_card'] as Map),
            )
          : null,
      miniQuiz: parsedMiniQuiz,
      miniQuizzes: parsedMiniQuizzes,
      practicePromptCard: data['practice_prompt_card'] is Map
          ? TutorPracticePromptCard.fromJson(
              Map<String, dynamic>.from(data['practice_prompt_card'] as Map),
            )
          : null,
      deckDraftCard: data['deck_draft_card'] is Map
          ? TutorDeckDraftCard.fromJson(
              Map<String, dynamic>.from(data['deck_draft_card'] as Map),
            )
          : null,
      scheduleActionCard: data['schedule_action_card'] is Map
          ? TutorScheduleActionCard.fromJson(
              Map<String, dynamic>.from(data['schedule_action_card'] as Map),
            )
          : null,
      clozeStoryCard: data['cloze_story_card'] is Map
          ? TutorClozeStoryCard.fromJson(
              Map<String, dynamic>.from(data['cloze_story_card'] as Map),
            )
          : null,
      translationCard: data['translation_card'] is Map
          ? TutorTranslationCard.fromJson(
              Map<String, dynamic>.from(data['translation_card'] as Map),
            )
          : null,
      roleplayCard: data['roleplay_card'] is Map
          ? TutorRoleplayCard.fromJson(
              Map<String, dynamic>.from(data['roleplay_card'] as Map),
            )
          : null,
    );
  }
}

class TutorStreamEvent {
  const TutorStreamEvent.delta(String text)
    : delta = text,
      finalResult = null;

  const TutorStreamEvent.finalPayload(TutorChatResult result)
    : delta = null,
      finalResult = result;

  final String? delta;
  final TutorChatResult? finalResult;
  bool get isDelta => delta != null;
}

abstract class AiTutorRepository {
  Future<TutorSuggestionsResult> fetchSuggestions();

  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  });

  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  });
}

abstract class AiTutorSyncAndStreamRepository extends AiTutorRepository {
  Stream<TutorStreamEvent> streamMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  });

  Future<TutorChatResult> sendMessageWithOptions({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  });

  Future<List<TutorChatSession>> fetchRemoteSessions();
  Future<List<TutorChatSession>> syncRemoteSessions(
    List<TutorChatSession> sessions,
  );
  Future<void> deleteRemoteSession(String sessionId);
  Future<void> clearRemoteSessions();

  Future<List<TutorBookmarkItem>> fetchRemoteBookmarks();
  Future<TutorBookmarkItem> upsertRemoteBookmark({
    required String messageKey,
    required String sessionTitle,
    required String noteText,
    String? cardType,
    Json? cardSnapshot,
  });
  Future<void> deleteRemoteBookmark(String keyOrId);

  Future<TutorWeeklyDigestCard> fetchWeeklyDigest();
}

class ApiAiTutorRepository implements AiTutorSyncAndStreamRepository {
  ApiAiTutorRepository(this.api);
  final ApiClient api;

  Json _unwrap(Json res) =>
      res['data'] is Map ? Map<String, dynamic>.from(res['data'] as Map) : res;

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async {
    final data = _unwrap(await api.request('GET', '/ai-tutor/suggestions'));
    final rawList = data['suggestions'] is List
        ? data['suggestions'] as List
        : const <Object?>[];
    return TutorSuggestionsResult(
      currentCefr: (data['currentCefr'] ?? 'A1').toString(),
      remainingDailyQuota: (data['remainingDailyQuota'] as num?)?.toInt() ?? 30,
      dailyLimit: (data['dailyLimit'] as num?)?.toInt() ?? 30,
      suggestions: rawList
          .whereType<Map>()
          .map((e) => TutorSuggestion.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Json _buildChatBody({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  }) => <String, dynamic>{
    'message': message,
    if (quickAction != null && quickAction.isNotEmpty)
      'quickAction': quickAction,
    if (history.isNotEmpty) 'history': history,
    if (wordContext != null && wordContext.isNotEmpty)
      'wordContext': wordContext,
    if (attemptId != null && attemptId.isNotEmpty) 'attemptId': attemptId,
    if (recentLookupWords != null && recentLookupWords.isNotEmpty)
      'recentLookupWords': recentLookupWords,
  };

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) => sendMessageWithOptions(
    message: message,
    quickAction: quickAction,
    history: history,
    wordContext: wordContext,
  );

  @override
  Future<TutorChatResult> sendMessageWithOptions({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  }) async {
    final res = await api.request(
      'POST',
      '/ai-tutor/chat',
      data: _buildChatBody(
        message: message,
        quickAction: quickAction,
        history: history,
        wordContext: wordContext,
        attemptId: attemptId,
        recentLookupWords: recentLookupWords,
      ),
      receiveTimeout: const Duration(seconds: 28),
    );
    return TutorChatResult.fromJson(_unwrap(res));
  }

  @override
  Stream<TutorStreamEvent> streamMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
    String? attemptId,
    List<String>? recentLookupWords,
  }) async* {
    final body = _buildChatBody(
      message: message,
      quickAction: quickAction,
      history: history,
      wordContext: wordContext,
      attemptId: attemptId,
      recentLookupWords: recentLookupWords,
    );
    await for (final frame in api.streamSse(
      'POST',
      '/ai-tutor/chat/stream',
      data: body,
    )) {
      if (frame.event == 'delta') {
        final piece = frame.data['delta']?.toString() ?? '';
        if (piece.isNotEmpty) {
          yield TutorStreamEvent.delta(piece);
        }
      } else if (frame.event == 'final') {
        yield TutorStreamEvent.finalPayload(
          TutorChatResult.fromJson(frame.data),
        );
      }
    }
  }

  @override
  Future<List<TutorChatSession>> fetchRemoteSessions() async {
    final data = _unwrap(await api.request('GET', '/ai-tutor/sessions'));
    final raw = data['sessions'];
    if (raw is! List) return const <TutorChatSession>[];
    return raw
        .whereType<Map>()
        .map((e) => TutorChatSession.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<TutorChatSession>> syncRemoteSessions(
    List<TutorChatSession> sessions,
  ) async {
    final data = _unwrap(
      await api.request(
        'POST',
        '/ai-tutor/sessions/sync',
        data: {'sessions': sessions.map((s) => s.toJson()).toList()},
      ),
    );
    final raw = data['sessions'];
    if (raw is! List) return const <TutorChatSession>[];
    return raw
        .whereType<Map>()
        .map((e) => TutorChatSession.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<void> deleteRemoteSession(String sessionId) async {
    await api.request(
      'DELETE',
      '/ai-tutor/sessions/${Uri.encodeComponent(sessionId)}',
    );
  }

  @override
  Future<void> clearRemoteSessions() async {
    await api.request('DELETE', '/ai-tutor/sessions');
  }

  @override
  Future<List<TutorBookmarkItem>> fetchRemoteBookmarks() async {
    final data = _unwrap(await api.request('GET', '/ai-tutor/bookmarks'));
    final raw = data['bookmarks'];
    if (raw is! List) return const <TutorBookmarkItem>[];
    return raw
        .whereType<Map>()
        .map((e) => TutorBookmarkItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<TutorBookmarkItem> upsertRemoteBookmark({
    required String messageKey,
    required String sessionTitle,
    required String noteText,
    String? cardType,
    Json? cardSnapshot,
  }) async {
    final data = _unwrap(
      await api.request(
        'POST',
        '/ai-tutor/bookmarks',
        data: {
          'messageKey': messageKey,
          'sessionTitle': sessionTitle,
          'noteText': noteText,
          'cardType': ?cardType,
          'cardSnapshot': ?cardSnapshot,
        },
      ),
    );
    final raw = data['bookmark'];
    return TutorBookmarkItem.fromJson(
      raw is Map ? Map<String, dynamic>.from(raw) : data,
    );
  }

  @override
  Future<void> deleteRemoteBookmark(String keyOrId) async {
    await api.request(
      'DELETE',
      '/ai-tutor/bookmarks/${Uri.encodeComponent(keyOrId)}',
    );
  }

  @override
  Future<TutorWeeklyDigestCard> fetchWeeklyDigest() async {
    final data = _unwrap(await api.request('GET', '/ai-tutor/weekly-digest'));
    return TutorWeeklyDigestCard.fromJson(data);
  }

  @override
  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async {
    final res = await api.multipartRequest(
      'POST',
      '/ai-tutor/speaking/score-read-aloud',
      factory: () async => FormData.fromMap({
        'promptText': promptText,
        'file': await MultipartFile.fromFile(
          filePath,
          filename: 'recording.wav',
        ),
      }),
    );
    return _unwrap(res);
  }
}
