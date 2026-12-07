import '../../core/api/api_client.dart';

List<String> _stringList(dynamic raw) =>
    raw is List ? raw.map((e) => e.toString()).toList() : const <String>[];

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

  TutorVocabCard copyWith({
    String? phonetic,
    String? partOfSpeech,
  }) => TutorVocabCard(
    word: word,
    phonetic: phonetic ?? this.phonetic,
    partOfSpeech: partOfSpeech ?? this.partOfSpeech,
    cefr: cefr,
    meaningVi: meaningVi,
    exampleEn: exampleEn,
    exampleVi: exampleVi,
  );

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
    final rawIdx = json['correct_index'] ?? json['correctIndex'] ?? 0;
    return TutorMiniQuiz(
      topic: (json['topic'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      options: _stringList(json['options']),
      correctIndex: rawIdx is int
          ? rawIdx
          : int.tryParse(rawIdx.toString()) ?? 0,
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

  factory TutorPracticePromptCard.fromJson(Json json) =>
      TutorPracticePromptCard(
        skill: (json['skill'] ?? 'WRITING').toString(),
        cefr: (json['cefr'] ?? 'A1').toString(),
        title: (json['title'] ?? '').toString(),
        promptEn: (json['prompt_en'] ?? json['promptEn'] ?? '').toString(),
        hintsVi: _stringList(json['hints_vi'] ?? json['hintsVi']),
        suggestedWords: _stringList(
          json['suggested_words'] ?? json['suggestedWords'],
        ),
      );

  Json toJson() => {
    'skill': skill,
    'cefr': cefr,
    'title': title,
    'prompt_en': promptEn,
    'hints_vi': hintsVi,
    'suggested_words': suggestedWords,
  };
}

class TutorDeckDraftCard {
  const TutorDeckDraftCard({
    required this.deckName,
    required this.cefr,
    required this.words,
  });

  final String deckName;
  final String cefr;
  final List<TutorVocabCard> words;

  factory TutorDeckDraftCard.fromJson(Json json) {
    final rawWords = json['words'];
    return TutorDeckDraftCard(
      deckName: (json['deck_name'] ?? json['deckName'] ?? 'Bộ từ Trợ lý AI')
          .toString(),
      cefr: (json['cefr'] ?? 'A1').toString(),
      words: rawWords is List
          ? rawWords
                .whereType<Map>()
                .map((e) => TutorVocabCard.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const <TutorVocabCard>[],
    );
  }

  Json toJson() => {
    'deck_name': deckName,
    'cefr': cefr,
    'words': words.map((w) => w.toJson()).toList(),
  };
}

class TutorScheduleActionCard {
  const TutorScheduleActionCard({
    required this.summaryVi,
    this.todayGoalMinutes,
    this.dailyGoalMinutes,
    this.preferredKinds = const <String>[],
    this.reminderEnabled,
    this.reminderTime,
  });

  final String summaryVi;
  final int? todayGoalMinutes;
  final int? dailyGoalMinutes;
  final List<String> preferredKinds;
  final bool? reminderEnabled;
  final String? reminderTime;

  factory TutorScheduleActionCard.fromJson(Json json) =>
      TutorScheduleActionCard(
        summaryVi: (json['summary_vi'] ?? json['summaryVi'] ?? '').toString(),
        todayGoalMinutes:
            ((json['today_goal_minutes'] ?? json['todayGoalMinutes']) as num?)
                ?.toInt(),
        dailyGoalMinutes:
            ((json['daily_goal_minutes'] ?? json['dailyGoalMinutes']) as num?)
                ?.toInt(),
        preferredKinds: _stringList(
          json['preferred_kinds'] ?? json['preferredKinds'],
        ),
        reminderEnabled:
            (json['reminder_enabled'] ?? json['reminderEnabled']) as bool?,
        reminderTime:
            (json['reminder_time'] ?? json['reminderTime'])?.toString(),
      );

  Json toJson() => {
    'summary_vi': summaryVi,
    if (todayGoalMinutes != null) 'today_goal_minutes': todayGoalMinutes,
    if (dailyGoalMinutes != null) 'daily_goal_minutes': dailyGoalMinutes,
    if (preferredKinds.isNotEmpty) 'preferred_kinds': preferredKinds,
    if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
    if (reminderTime != null) 'reminder_time': reminderTime,
  };
}

class TutorClozeStoryCard {
  const TutorClozeStoryCard({
    required this.title,
    required this.cefr,
    required this.storyEn,
    required this.storyVi,
    this.targetWords = const <String>[],
    required this.blanks,
  });

  final String title;
  final String cefr;
  final String storyEn;
  final String storyVi;
  final List<String> targetWords;
  final List<TutorMiniQuiz> blanks;

  factory TutorClozeStoryCard.fromJson(Json json) {
    final rawBlanks = json['blanks'];
    return TutorClozeStoryCard(
      title: (json['title'] ?? '').toString(),
      cefr: (json['cefr'] ?? 'A1').toString(),
      storyEn: (json['story_en'] ?? json['storyEn'] ?? '').toString(),
      storyVi: (json['story_vi'] ?? json['storyVi'] ?? '').toString(),
      targetWords: _stringList(json['target_words'] ?? json['targetWords']),
      blanks: rawBlanks is List
          ? rawBlanks
                .whereType<Map>()
                .map((e) => TutorMiniQuiz.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const <TutorMiniQuiz>[],
    );
  }

  Json toJson() => {
    'title': title,
    'cefr': cefr,
    'story_en': storyEn,
    'story_vi': storyVi,
    'target_words': targetWords,
    'blanks': blanks.map((b) => b.toJson()).toList(),
  };
}

class TutorTranslationCard {
  const TutorTranslationCard({
    this.direction = 'VI_TO_EN',
    required this.sourceText,
    this.learnerText = '',
    this.naturalEn = '',
    this.upgradeEn = '',
    this.fixesVi = const <String>[],
    this.hintsEn = const <String>[],
    this.nextSourceText = '',
  });

  final String direction;
  final String sourceText;
  final String learnerText;
  final String naturalEn;
  final String upgradeEn;
  final List<String> fixesVi;
  final List<String> hintsEn;
  final String nextSourceText;

  bool get isEvaluated =>
      learnerText.trim().isNotEmpty || naturalEn.trim().isNotEmpty;

  factory TutorTranslationCard.fromJson(Json json) => TutorTranslationCard(
    direction: (json['direction'] ?? 'VI_TO_EN').toString(),
    sourceText: (json['source_text'] ?? json['sourceText'] ?? '').toString(),
    learnerText: (json['learner_text'] ?? json['learnerText'] ?? '').toString(),
    naturalEn: (json['natural_en'] ?? json['naturalEn'] ?? '').toString(),
    upgradeEn: (json['upgrade_en'] ?? json['upgradeEn'] ?? '').toString(),
    fixesVi: _stringList(json['fixes_vi'] ?? json['fixesVi']),
    hintsEn: _stringList(json['hints_en'] ?? json['hintsEn']),
    nextSourceText:
        (json['next_source_text'] ?? json['nextSourceText'] ?? '').toString(),
  );

  Json toJson() => {
    'direction': direction,
    'source_text': sourceText,
    'learner_text': learnerText,
    'natural_en': naturalEn,
    'upgrade_en': upgradeEn,
    'fixes_vi': fixesVi,
    'hints_en': hintsEn,
    'next_source_text': nextSourceText,
  };
}

class TutorRoleplayCard {
  const TutorRoleplayCard({
    this.scenarioId = 'general',
    required this.scenarioTitle,
    this.learnerRole = 'Học viên',
    this.aiRole = 'Đối tác',
    required this.aiReplyEn,
    this.aiReplyVi = '',
    this.correctionVi = '',
    this.betterEn = '',
    this.suggestedRepliesEn = const <String>[],
  });

  final String scenarioId;
  final String scenarioTitle;
  final String learnerRole;
  final String aiRole;
  final String aiReplyEn;
  final String aiReplyVi;
  final String correctionVi;
  final String betterEn;
  final List<String> suggestedRepliesEn;

  factory TutorRoleplayCard.fromJson(Json json) => TutorRoleplayCard(
    scenarioId: (json['scenario_id'] ?? json['scenarioId'] ?? 'general')
        .toString(),
    scenarioTitle: (json['scenario_title'] ?? json['scenarioTitle'] ?? '')
        .toString(),
    learnerRole: (json['learner_role'] ?? json['learnerRole'] ?? 'Học viên')
        .toString(),
    aiRole: (json['ai_role'] ?? json['aiRole'] ?? 'Đối tác').toString(),
    aiReplyEn: (json['ai_reply_en'] ?? json['aiReplyEn'] ?? '').toString(),
    aiReplyVi: (json['ai_reply_vi'] ?? json['aiReplyVi'] ?? '').toString(),
    correctionVi: (json['correction_vi'] ?? json['correctionVi'] ?? '')
        .toString(),
    betterEn: (json['better_en'] ?? json['betterEn'] ?? '').toString(),
    suggestedRepliesEn: _stringList(
      json['suggested_replies_en'] ?? json['suggestedRepliesEn'],
    ),
  );

  Json toJson() => {
    'scenario_id': scenarioId,
    'scenario_title': scenarioTitle,
    'learner_role': learnerRole,
    'ai_role': aiRole,
    'ai_reply_en': aiReplyEn,
    'ai_reply_vi': aiReplyVi,
    'correction_vi': correctionVi,
    'better_en': betterEn,
    'suggested_replies_en': suggestedRepliesEn,
  };
}

class TutorWeeklyDigestCard {
  const TutorWeeklyDigestCard({
    required this.weekKey,
    required this.totalMinutes,
    required this.completedLessons,
    required this.rememberedWords,
    required this.currentCefr,
    required this.targetCefr,
    required this.summaryVi,
    required this.focusNextWeekVi,
    this.recommendedLesson,
    this.isNew = false,
  });

  final String weekKey;
  final int totalMinutes;
  final int completedLessons;
  final int rememberedWords;
  final String currentCefr;
  final String targetCefr;
  final String summaryVi;
  final String focusNextWeekVi;
  final TutorLessonCard? recommendedLesson;
  final bool isNew;

  factory TutorWeeklyDigestCard.fromJson(Json json) => TutorWeeklyDigestCard(
    weekKey: (json['weekKey'] ?? '').toString(),
    totalMinutes: (json['totalMinutes'] as num?)?.toInt() ?? 0,
    completedLessons: (json['completedLessons'] as num?)?.toInt() ?? 0,
    rememberedWords: (json['rememberedWords'] as num?)?.toInt() ?? 0,
    currentCefr: (json['currentCefr'] ?? 'A1').toString(),
    targetCefr: (json['targetCefr'] ?? 'B1').toString(),
    summaryVi: (json['summaryVi'] ?? '').toString(),
    focusNextWeekVi: (json['focusNextWeekVi'] ?? '').toString(),
    recommendedLesson: json['recommendedLesson'] is Map
        ? TutorLessonCard.fromJson(
            Map<String, dynamic>.from(json['recommendedLesson'] as Map),
          )
        : null,
    isNew: json['isNew'] == true,
  );

  Json toJson() => {
    'weekKey': weekKey,
    'totalMinutes': totalMinutes,
    'completedLessons': completedLessons,
    'rememberedWords': rememberedWords,
    'currentCefr': currentCefr,
    'targetCefr': targetCefr,
    'summaryVi': summaryVi,
    'focusNextWeekVi': focusNextWeekVi,
    if (recommendedLesson != null)
      'recommendedLesson': recommendedLesson!.toJson(),
    'isNew': isNew,
  };
}

class TutorBookmarkItem {
  const TutorBookmarkItem({
    required this.id,
    required this.messageKey,
    this.sessionTitle = '',
    required this.noteText,
    this.cardType,
    this.cardSnapshot,
    required this.createdAtUtc,
  });

  final String id;
  final String messageKey;
  final String sessionTitle;
  final String noteText;
  final String? cardType;
  final Json? cardSnapshot;
  final DateTime createdAtUtc;

  factory TutorBookmarkItem.fromJson(Json json) => TutorBookmarkItem(
    id: (json['id'] ?? '').toString(),
    messageKey: (json['messageKey'] ?? '').toString(),
    sessionTitle: (json['sessionTitle'] ?? '').toString(),
    noteText: (json['noteText'] ?? '').toString(),
    cardType: json['cardType']?.toString(),
    cardSnapshot: json['cardSnapshot'] is Map
        ? Map<String, dynamic>.from(json['cardSnapshot'] as Map)
        : null,
    createdAtUtc:
        DateTime.tryParse((json['createdAtUtc'] ?? '').toString())?.toUtc() ??
        DateTime.now().toUtc(),
  );

  Json toJson() => {
    'id': id,
    'messageKey': messageKey,
    'sessionTitle': sessionTitle,
    'noteText': noteText,
    if (cardType != null) 'cardType': cardType,
    if (cardSnapshot != null) 'cardSnapshot': cardSnapshot,
    'createdAtUtc': createdAtUtc.toIso8601String(),
  };
}

enum TutorPromptStep {
  none,
  askVocabWord,
  chooseLessonSkill,
  chooseSkill,
  chooseTopic,
  askDeckTopic,
  chooseRoleplayScenario,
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

  factory TutorEvaluationSummaryCard.fromJson(Json json) =>
      TutorEvaluationSummaryCard(
        skill: (json['skill'] ?? 'WRITING').toString(),
        title: (json['title'] ?? '').toString(),
        scoreLabel: (json['scoreLabel'] ?? '').toString(),
        summaryVi: (json['summaryVi'] ?? '').toString(),
        highlights: _stringList(json['highlights']),
        followUpPrompt: (json['followUpPrompt'] ?? '').toString(),
        submittedText: json['submittedText']?.toString(),
        detailedErrors: _stringList(json['detailedErrors']),
      );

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
