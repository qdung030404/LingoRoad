import '../../core/api/api_client.dart';

class TutorVocabCard {
  const TutorVocabCard({
    required this.word,
    required this.phonetic,
    required this.partOfSpeech,
    required this.cefr,
    required this.meaningVi,
    required this.exampleEn,
    required this.exampleVi,
  });

  final String word;
  final String phonetic;
  final String partOfSpeech;
  final String cefr;
  final String meaningVi;
  final String exampleEn;
  final String exampleVi;

  factory TutorVocabCard.fromJson(Json json) => TutorVocabCard(
    word: (json['word'] ?? '').toString(),
    phonetic: (json['phonetic'] ?? '').toString(),
    partOfSpeech: (json['part_of_speech'] ?? json['partOfSpeech'] ?? '')
        .toString(),
    cefr: (json['cefr'] ?? 'A1').toString(),
    meaningVi: (json['meaning_vi'] ?? json['meaningVi'] ?? '').toString(),
    exampleEn: (json['example_en'] ?? json['exampleEn'] ?? '').toString(),
    exampleVi: (json['example_vi'] ?? json['exampleVi'] ?? '').toString(),
  );

  Json toJson() => {
    'word': word,
    'phonetic': phonetic,
    'part_of_speech': partOfSpeech,
    'cefr': cefr,
    'meaning_vi': meaningVi,
    'example_en': exampleEn,
    'example_vi': exampleVi,
  };
}

class TutorLessonCard {
  const TutorLessonCard({
    required this.lessonId,
    this.lessonCode = '',
    this.grammarTopicCode,
    required this.title,
    required this.kind,
    required this.cefr,
    required this.reasonVi,
  });

  final String lessonId;
  final String lessonCode;
  final String? grammarTopicCode;
  final String title;
  final String kind;
  final String cefr;
  final String reasonVi;

  factory TutorLessonCard.fromJson(Json json) => TutorLessonCard(
    lessonId: (json['lesson_id'] ?? json['lessonId'] ?? '').toString(),
    lessonCode: (json['lesson_code'] ?? json['lessonCode'] ?? '').toString(),
    grammarTopicCode:
        (json['grammar_topic_code'] ?? json['grammarTopicCode'])?.toString(),
    title: (json['title'] ?? '').toString(),
    kind: (json['kind'] ?? 'GRAMMAR').toString(),
    cefr: (json['cefr'] ?? 'A1').toString(),
    reasonVi: (json['reason_vi'] ?? json['reasonVi'] ?? '').toString(),
  );

  Json toJson() => {
    'lesson_id': lessonId,
    'lesson_code': lessonCode,
    if (grammarTopicCode != null) 'grammar_topic_code': grammarTopicCode,
    'title': title,
    'kind': kind,
    'cefr': cefr,
    'reason_vi': reasonVi,
  };
}

class TutorMiniQuiz {
  const TutorMiniQuiz({
    required this.topic,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanationVi,
  });

  final String topic;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanationVi;

  factory TutorMiniQuiz.fromJson(Json json) {
    final rawOpts = json['options'];
    final opts = rawOpts is List
        ? rawOpts.map((e) => e.toString()).toList()
        : const <String>[];
    return TutorMiniQuiz(
      topic: (json['topic'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      options: opts,
      correctIndex: (json['correct_index'] ?? json['correctIndex'] ?? 0) is int
          ? (json['correct_index'] ?? json['correctIndex'] ?? 0) as int
          : int.tryParse(
                  (json['correct_index'] ?? json['correctIndex'] ?? '0')
                      .toString(),
                ) ??
                0,
      explanationVi: (json['explanation_vi'] ?? json['explanationVi'] ?? '')
          .toString(),
    );
  }

  Json toJson() => {
    'topic': topic,
    'question': question,
    'options': options,
    'correct_index': correctIndex,
    'explanation_vi': explanationVi,
  };
}

class TutorPracticePromptCard {
  const TutorPracticePromptCard({
    required this.skill,
    required this.cefr,
    required this.title,
    required this.promptEn,
    required this.hintsVi,
    required this.suggestedWords,
  });

  final String skill;
  final String cefr;
  final String title;
  final String promptEn;
  final List<String> hintsVi;
  final List<String> suggestedWords;

  factory TutorPracticePromptCard.fromJson(Json json) {
    final rawHints = json['hints_vi'] ?? json['hintsVi'];
    final rawWords = json['suggested_words'] ?? json['suggestedWords'];
    return TutorPracticePromptCard(
      skill: (json['skill'] ?? 'WRITING').toString(),
      cefr: (json['cefr'] ?? 'A1').toString(),
      title: (json['title'] ?? '').toString(),
      promptEn: (json['prompt_en'] ?? json['promptEn'] ?? '').toString(),
      hintsVi: rawHints is List
          ? rawHints.map((e) => e.toString()).toList()
          : const <String>[],
      suggestedWords: rawWords is List
          ? rawWords.map((e) => e.toString()).toList()
          : const <String>[],
    );
  }

  Json toJson() => {
    'skill': skill,
    'cefr': cefr,
    'title': title,
    'prompt_en': promptEn,
    'hints_vi': hintsVi,
    'suggested_words': suggestedWords,
  };
}

enum TutorPromptStep {
  none,
  askVocabWord,
  chooseLessonSkill,
  chooseSkill,
  chooseTopic,
}

class TutorEvaluationSummaryCard {
  const TutorEvaluationSummaryCard({
    required this.skill,
    required this.title,
    required this.scoreLabel,
    required this.summaryVi,
    required this.highlights,
    required this.followUpPrompt,
    this.submittedText,
    this.detailedErrors = const <String>[],
  });

  final String skill;
  final String title;
  final String scoreLabel;
  final String summaryVi;
  final List<String> highlights;
  final String followUpPrompt;
  final String? submittedText;
  final List<String> detailedErrors;

  factory TutorEvaluationSummaryCard.fromJson(Json json) {
    final rawHighlights = json['highlights'];
    final rawErrors = json['detailedErrors'];
    return TutorEvaluationSummaryCard(
      skill: (json['skill'] ?? 'WRITING').toString(),
      title: (json['title'] ?? '').toString(),
      scoreLabel: (json['scoreLabel'] ?? '').toString(),
      summaryVi: (json['summaryVi'] ?? '').toString(),
      highlights: rawHighlights is List
          ? rawHighlights.map((e) => e.toString()).toList()
          : const <String>[],
      followUpPrompt: (json['followUpPrompt'] ?? '').toString(),
      submittedText: json['submittedText']?.toString(),
      detailedErrors: rawErrors is List
          ? rawErrors.map((e) => e.toString()).toList()
          : const <String>[],
    );
  }

  Json toJson() => {
    'skill': skill,
    'title': title,
    'scoreLabel': scoreLabel,
    'summaryVi': summaryVi,
    'highlights': highlights,
    'followUpPrompt': followUpPrompt,
    if (submittedText != null && submittedText!.isNotEmpty)
      'submittedText': submittedText,
    if (detailedErrors.isNotEmpty) 'detailedErrors': detailedErrors,
  };
}

class TutorSuggestion {
  const TutorSuggestion({
    required this.id,
    required this.label,
    required this.prompt,
    required this.quickAction,
  });

  final String id;
  final String label;
  final String prompt;
  final String quickAction;

  factory TutorSuggestion.fromJson(Json json) => TutorSuggestion(
    id: (json['id'] ?? '').toString(),
    label: (json['label'] ?? '').toString(),
    prompt: (json['prompt'] ?? '').toString(),
    quickAction: (json['quickAction'] ?? '').toString(),
  );
}

class TutorMessage {
  const TutorMessage({
    required this.id,
    required this.isUser,
    required this.text,
    this.isRefused = false,
    this.vocabCard,
    this.lessonCard,
    this.miniQuiz,
    this.miniQuizzes = const <TutorMiniQuiz>[],
    this.practicePromptCard,
    this.evaluationCard,
    this.promptStep = TutorPromptStep.none,
    this.selectedQuizOption,
    this.quizAnswers = const <int, int>{},
    this.currentQuizIndex = 0,
    this.savedDeckName,
  });

  final String id;
  final bool isUser;
  final String text;
  final bool isRefused;
  final TutorVocabCard? vocabCard;
  final TutorLessonCard? lessonCard;
  final TutorMiniQuiz? miniQuiz;
  final List<TutorMiniQuiz> miniQuizzes;
  final TutorPracticePromptCard? practicePromptCard;
  final TutorEvaluationSummaryCard? evaluationCard;
  final TutorPromptStep promptStep;
  final int? selectedQuizOption;
  final Map<int, int> quizAnswers;
  final int currentQuizIndex;
  final String? savedDeckName;

  List<TutorMiniQuiz> get effectiveQuizzes =>
      miniQuizzes.isNotEmpty
          ? miniQuizzes
          : (miniQuiz != null ? [miniQuiz!] : const <TutorMiniQuiz>[]);

  TutorMessage copyWith({
    int? selectedQuizOption,
    Map<int, int>? quizAnswers,
    int? currentQuizIndex,
    String? savedDeckName,
  }) => TutorMessage(
    id: id,
    isUser: isUser,
    text: text,
    isRefused: isRefused,
    vocabCard: vocabCard,
    lessonCard: lessonCard,
    miniQuiz: miniQuiz,
    miniQuizzes: miniQuizzes,
    practicePromptCard: practicePromptCard,
    evaluationCard: evaluationCard,
    promptStep: promptStep,
    selectedQuizOption: selectedQuizOption ?? this.selectedQuizOption,
    quizAnswers: quizAnswers ?? this.quizAnswers,
    currentQuizIndex: currentQuizIndex ?? this.currentQuizIndex,
    savedDeckName: savedDeckName ?? this.savedDeckName,
  );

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
    final parsedAnswers = <int, int>{};
    if (json['quizAnswers'] is Map) {
      for (final entry in (json['quizAnswers'] as Map).entries) {
        final k = int.tryParse(entry.key.toString());
        final v = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (k != null && v != null) parsedAnswers[k] = v;
      }
    } else if (json['selectedQuizOption'] is int) {
      parsedAnswers[0] = json['selectedQuizOption'] as int;
    }

    return TutorMessage(
      id: (json['id'] ?? '').toString(),
      isUser: json['isUser'] == true,
      text: (json['text'] ?? '').toString(),
      isRefused: json['isRefused'] == true,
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
      promptStep: step,
      selectedQuizOption: json['selectedQuizOption'] as int?,
      quizAnswers: parsedAnswers,
      currentQuizIndex: (json['currentQuizIndex'] as num?)?.toInt() ?? 0,
      savedDeckName: json['savedDeckName'] as String?,
    );
  }

  Json toJson() => {
    'id': id,
    'isUser': isUser,
    'text': text,
    'isRefused': isRefused,
    if (vocabCard != null) 'vocabCard': vocabCard!.toJson(),
    if (lessonCard != null) 'lessonCard': lessonCard!.toJson(),
    if (miniQuiz != null) 'miniQuiz': miniQuiz!.toJson(),
    if (miniQuizzes.isNotEmpty)
      'miniQuizzes': miniQuizzes.map((q) => q.toJson()).toList(),
    if (practicePromptCard != null)
      'practicePromptCard': practicePromptCard!.toJson(),
    if (evaluationCard != null) 'evaluationCard': evaluationCard!.toJson(),
    if (promptStep != TutorPromptStep.none) 'promptStep': promptStep.name,
    if (selectedQuizOption != null) 'selectedQuizOption': selectedQuizOption,
    if (quizAnswers.isNotEmpty)
      'quizAnswers': {
        for (final e in quizAnswers.entries) e.key.toString(): e.value,
      },
    if (currentQuizIndex > 0) 'currentQuizIndex': currentQuizIndex,
    if (savedDeckName != null) 'savedDeckName': savedDeckName,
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
