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
  });

  final String status;
  final String replyVi;
  final int? remainingDailyQuota;
  final TutorVocabCard? vocabCard;
  final TutorLessonCard? lessonCard;
  final TutorMiniQuiz? miniQuiz;
  final List<TutorMiniQuiz> miniQuizzes;
  final TutorPracticePromptCard? practicePromptCard;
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

class ApiAiTutorRepository implements AiTutorRepository {
  ApiAiTutorRepository(this.api);
  final ApiClient api;

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async {
    final res = await api.request('GET', '/ai-tutor/suggestions');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : res;
    final rawList = data['suggestions'] is List
        ? data['suggestions'] as List
        : const <Object?>[];
    return TutorSuggestionsResult(
      currentCefr: (data['currentCefr'] ?? 'A1').toString(),
      remainingDailyQuota: (data['remainingDailyQuota'] as num?)?.toInt() ?? 20,
      dailyLimit: (data['dailyLimit'] as num?)?.toInt() ?? 20,
      suggestions: rawList
          .whereType<Map>()
          .map((e) => TutorSuggestion.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async {
    final body = <String, dynamic>{
      'message': message,
      if (quickAction != null && quickAction.isNotEmpty)
        'quickAction': quickAction,
      if (history.isNotEmpty) 'history': history,
      if (wordContext != null && wordContext.isNotEmpty)
        'wordContext': wordContext,
    };
    final res = await api.request(
      'POST',
      '/ai-tutor/chat',
      data: body,
      receiveTimeout: const Duration(seconds: 25),
    );
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : res;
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
    );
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
    return res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : res;
  }
}
