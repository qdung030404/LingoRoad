part of 'ai_tutor_models.dart';

class TutorMessage {
  const TutorMessage({
    required this.id,
    required this.isUser,
    required this.text,
    this.isRefused = false,
    this.isStreaming = false,
    this.isOfflineAnswer = false,
    this.deepAiFollowUpWord,
    this.vocabCard,
    this.lessonCard,
    this.miniQuiz,
    this.miniQuizzes = const <TutorMiniQuiz>[],
    this.practicePromptCard,
    this.evaluationCard,
    this.deckDraftCard,
    this.scheduleActionCard,
    this.clozeStoryCard,
    this.translationCard,
    this.roleplayCard,
    this.weeklyDigestCard,
    this.promptStep = TutorPromptStep.none,
    this.selectedQuizOption,
    this.quizAnswers = const <int, int>{},
    this.currentQuizIndex = 0,
    this.savedDeckName,
    this.excludedDraftWordIndices = const <int>{},
    this.actionApplied = false,
    this.clozeAnswers = const <int, int>{},
  });

  final String id;
  final bool isUser;
  final String text;
  final bool isRefused;
  final bool isStreaming;
  final bool isOfflineAnswer;
  final String? deepAiFollowUpWord;
  final TutorVocabCard? vocabCard;
  final TutorLessonCard? lessonCard;
  final TutorMiniQuiz? miniQuiz;
  final List<TutorMiniQuiz> miniQuizzes;
  final TutorPracticePromptCard? practicePromptCard;
  final TutorEvaluationSummaryCard? evaluationCard;
  final TutorDeckDraftCard? deckDraftCard;
  final TutorScheduleActionCard? scheduleActionCard;
  final TutorClozeStoryCard? clozeStoryCard;
  final TutorTranslationCard? translationCard;
  final TutorRoleplayCard? roleplayCard;
  final TutorWeeklyDigestCard? weeklyDigestCard;
  final TutorPromptStep promptStep;
  final int? selectedQuizOption;
  final Map<int, int> quizAnswers;
  final int currentQuizIndex;
  final String? savedDeckName;
  final Set<int> excludedDraftWordIndices;
  final bool actionApplied;
  final Map<int, int> clozeAnswers;

  List<TutorMiniQuiz> get effectiveQuizzes =>
      miniQuizzes.isNotEmpty
          ? miniQuizzes
          : (miniQuiz != null ? [miniQuiz!] : const <TutorMiniQuiz>[]);

  TutorMessage copyWith({
    String? text,
    bool? isRefused,
    bool? isStreaming,
    bool? isOfflineAnswer,
    String? deepAiFollowUpWord,
    TutorVocabCard? vocabCard,
    TutorLessonCard? lessonCard,
    TutorMiniQuiz? miniQuiz,
    List<TutorMiniQuiz>? miniQuizzes,
    TutorPracticePromptCard? practicePromptCard,
    TutorDeckDraftCard? deckDraftCard,
    TutorScheduleActionCard? scheduleActionCard,
    TutorClozeStoryCard? clozeStoryCard,
    TutorTranslationCard? translationCard,
    TutorRoleplayCard? roleplayCard,
    TutorWeeklyDigestCard? weeklyDigestCard,
    int? selectedQuizOption,
    Map<int, int>? quizAnswers,
    int? currentQuizIndex,
    String? savedDeckName,
    Set<int>? excludedDraftWordIndices,
    bool? actionApplied,
    Map<int, int>? clozeAnswers,
  }) => TutorMessage(
    id: id,
    isUser: isUser,
    text: text ?? this.text,
    isRefused: isRefused ?? this.isRefused,
    isStreaming: isStreaming ?? this.isStreaming,
    isOfflineAnswer: isOfflineAnswer ?? this.isOfflineAnswer,
    deepAiFollowUpWord: deepAiFollowUpWord ?? this.deepAiFollowUpWord,
    vocabCard: vocabCard ?? this.vocabCard,
    lessonCard: lessonCard ?? this.lessonCard,
    miniQuiz: miniQuiz ?? this.miniQuiz,
    miniQuizzes: miniQuizzes ?? this.miniQuizzes,
    practicePromptCard: practicePromptCard ?? this.practicePromptCard,
    evaluationCard: evaluationCard,
    deckDraftCard: deckDraftCard ?? this.deckDraftCard,
    scheduleActionCard: scheduleActionCard ?? this.scheduleActionCard,
    clozeStoryCard: clozeStoryCard ?? this.clozeStoryCard,
    translationCard: translationCard ?? this.translationCard,
    roleplayCard: roleplayCard ?? this.roleplayCard,
    weeklyDigestCard: weeklyDigestCard ?? this.weeklyDigestCard,
    promptStep: promptStep,
    selectedQuizOption: selectedQuizOption ?? this.selectedQuizOption,
    quizAnswers: quizAnswers ?? this.quizAnswers,
    currentQuizIndex: currentQuizIndex ?? this.currentQuizIndex,
    savedDeckName: savedDeckName ?? this.savedDeckName,
    excludedDraftWordIndices:
        excludedDraftWordIndices ?? this.excludedDraftWordIndices,
    actionApplied: actionApplied ?? this.actionApplied,
    clozeAnswers: clozeAnswers ?? this.clozeAnswers,
  );

  static Map<int, int> _parseIntMap(dynamic raw) {
    final out = <int, int>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final k = int.tryParse(entry.key.toString());
        final v = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (k != null && v != null) out[k] = v;
      }
    }
    return out;
  }

  factory TutorMessage.fromJson(Json json) {
    final stepName = json['promptStep']?.toString();
    final step = TutorPromptStep.values.firstWhere(
      (e) => e.name == stepName,
      orElse: () => TutorPromptStep.none,
    );
    final rawQuizzes = json['miniQuizzes'];
    final parsedQuizzes = rawQuizzes is List
        ? rawQuizzes
              .whereType<Map>()
              .map((e) => TutorMiniQuiz.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const <TutorMiniQuiz>[];
    final parsedAnswers = _parseIntMap(json['quizAnswers']);
    if (parsedAnswers.isEmpty && json['selectedQuizOption'] is int) {
      parsedAnswers[0] = json['selectedQuizOption'] as int;
    }
    final excludedRaw = json['excludedDraftWordIndices'];
    final parsedExcluded = excludedRaw is List
        ? excludedRaw
              .map((e) => e is int ? e : int.tryParse(e.toString()))
              .whereType<int>()
              .toSet()
        : const <int>{};

    return TutorMessage(
      id: (json['id'] ?? '').toString(),
      isUser: json['isUser'] == true,
      text: (json['text'] ?? '').toString(),
      isRefused: json['isRefused'] == true,
      isOfflineAnswer: json['isOfflineAnswer'] == true,
      deepAiFollowUpWord: json['deepAiFollowUpWord']?.toString(),
      vocabCard: json['vocabCard'] is Map
          ? TutorVocabCard.fromJson(
              Map<String, dynamic>.from(json['vocabCard'] as Map),
            )
          : null,
      lessonCard: json['lessonCard'] is Map
          ? TutorLessonCard.fromJson(
              Map<String, dynamic>.from(json['lessonCard'] as Map),
            )
          : null,
      miniQuiz: json['miniQuiz'] is Map
          ? TutorMiniQuiz.fromJson(
              Map<String, dynamic>.from(json['miniQuiz'] as Map),
            )
          : null,
      miniQuizzes: parsedQuizzes,
      practicePromptCard: json['practicePromptCard'] is Map
          ? TutorPracticePromptCard.fromJson(
              Map<String, dynamic>.from(json['practicePromptCard'] as Map),
            )
          : null,
      evaluationCard: json['evaluationCard'] is Map
          ? TutorEvaluationSummaryCard.fromJson(
              Map<String, dynamic>.from(json['evaluationCard'] as Map),
            )
          : null,
      deckDraftCard: json['deckDraftCard'] is Map
          ? TutorDeckDraftCard.fromJson(
              Map<String, dynamic>.from(json['deckDraftCard'] as Map),
            )
          : null,
      scheduleActionCard: json['scheduleActionCard'] is Map
          ? TutorScheduleActionCard.fromJson(
              Map<String, dynamic>.from(json['scheduleActionCard'] as Map),
            )
          : null,
      clozeStoryCard: json['clozeStoryCard'] is Map
          ? TutorClozeStoryCard.fromJson(
              Map<String, dynamic>.from(json['clozeStoryCard'] as Map),
            )
          : null,
      translationCard: json['translationCard'] is Map
          ? TutorTranslationCard.fromJson(
              Map<String, dynamic>.from(json['translationCard'] as Map),
            )
          : null,
      roleplayCard: json['roleplayCard'] is Map
          ? TutorRoleplayCard.fromJson(
              Map<String, dynamic>.from(json['roleplayCard'] as Map),
            )
          : null,
      weeklyDigestCard: json['weeklyDigestCard'] is Map
          ? TutorWeeklyDigestCard.fromJson(
              Map<String, dynamic>.from(json['weeklyDigestCard'] as Map),
            )
          : null,
      promptStep: step,
      selectedQuizOption: json['selectedQuizOption'] as int?,
      quizAnswers: parsedAnswers,
      currentQuizIndex: (json['currentQuizIndex'] as num?)?.toInt() ?? 0,
      savedDeckName: json['savedDeckName'] as String?,
      excludedDraftWordIndices: parsedExcluded,
      actionApplied: json['actionApplied'] == true,
      clozeAnswers: _parseIntMap(json['clozeAnswers']),
    );
  }

  Json toJson() => {
    'id': id,
    'isUser': isUser,
    'text': text,
    'isRefused': isRefused,
    if (isOfflineAnswer) 'isOfflineAnswer': true,
    if (deepAiFollowUpWord != null && deepAiFollowUpWord!.isNotEmpty)
      'deepAiFollowUpWord': deepAiFollowUpWord,
    if (vocabCard != null) 'vocabCard': vocabCard!.toJson(),
    if (lessonCard != null) 'lessonCard': lessonCard!.toJson(),
    if (miniQuiz != null) 'miniQuiz': miniQuiz!.toJson(),
    if (miniQuizzes.isNotEmpty)
      'miniQuizzes': miniQuizzes.map((q) => q.toJson()).toList(),
    if (practicePromptCard != null)
      'practicePromptCard': practicePromptCard!.toJson(),
    if (evaluationCard != null) 'evaluationCard': evaluationCard!.toJson(),
    if (deckDraftCard != null) 'deckDraftCard': deckDraftCard!.toJson(),
    if (scheduleActionCard != null)
      'scheduleActionCard': scheduleActionCard!.toJson(),
    if (clozeStoryCard != null) 'clozeStoryCard': clozeStoryCard!.toJson(),
    if (translationCard != null) 'translationCard': translationCard!.toJson(),
    if (roleplayCard != null) 'roleplayCard': roleplayCard!.toJson(),
    if (weeklyDigestCard != null)
      'weeklyDigestCard': weeklyDigestCard!.toJson(),
    if (promptStep != TutorPromptStep.none) 'promptStep': promptStep.name,
    if (selectedQuizOption != null) 'selectedQuizOption': selectedQuizOption,
    if (quizAnswers.isNotEmpty)
      'quizAnswers': {
        for (final e in quizAnswers.entries) e.key.toString(): e.value,
      },
    if (currentQuizIndex > 0) 'currentQuizIndex': currentQuizIndex,
    if (savedDeckName != null) 'savedDeckName': savedDeckName,
    if (excludedDraftWordIndices.isNotEmpty)
      'excludedDraftWordIndices': excludedDraftWordIndices.toList(),
    if (actionApplied) 'actionApplied': true,
    if (clozeAnswers.isNotEmpty)
      'clozeAnswers': {
        for (final e in clozeAnswers.entries) e.key.toString(): e.value,
      },
  };
}

class TutorChatSession {
  const TutorChatSession({
    required this.id,
    required this.title,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    required this.messages,
  });

  final String id;
  final String title;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final List<TutorMessage> messages;

  String get previewText {
    if (messages.isEmpty) return '';
    final last = messages.last;
    final trimmed = last.text.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (last.evaluationCard != null) {
      return '${last.evaluationCard!.title} (${last.evaluationCard!.scoreLabel})';
    }
    if (last.weeklyDigestCard != null) {
      return last.weeklyDigestCard!.summaryVi;
    }
    return '';
  }

  TutorChatSession copyWith({
    String? title,
    DateTime? updatedAtUtc,
    List<TutorMessage>? messages,
  }) => TutorChatSession(
    id: id,
    title: title ?? this.title,
    createdAtUtc: createdAtUtc,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    messages: messages ?? this.messages,
  );

  factory TutorChatSession.fromJson(Json json) {
    final rawMessages = json['messages'];
    final parsedMessages = rawMessages is List
        ? rawMessages
              .whereType<Map>()
              .map((e) => TutorMessage.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const <TutorMessage>[];
    final created =
        DateTime.tryParse((json['createdAtUtc'] ?? '').toString())?.toUtc() ??
        DateTime.now().toUtc();
    final updated =
        DateTime.tryParse((json['updatedAtUtc'] ?? '').toString())?.toUtc() ??
        created;
    return TutorChatSession(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      createdAtUtc: created,
      updatedAtUtc: updated,
      messages: parsedMessages,
    );
  }

  Json toJson() => {
    'id': id,
    'title': title,
    'createdAtUtc': createdAtUtc.toIso8601String(),
    'updatedAtUtc': updatedAtUtc.toIso8601String(),
    'messages': messages.map((m) => m.toJson()).toList(),
  };
}
