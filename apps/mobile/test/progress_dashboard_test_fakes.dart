part of 'progress_dashboard_test.dart';

class _StubLearningRepository implements LearningRepository {
  _StubLearningRepository({this.historyItems = const []});

  final List<Json> historyItems;

  @override
  Future<Json> catalogue() async => {'items': []};
  @override
  Future<Json> lesson(String lessonId) => throw UnimplementedError();
  @override
  Future<Json> summary() async => {};
  @override
  Future<LearningAttempt> start(String lessonId) => throw UnimplementedError();
  @override
  Future<LearningAttempt> attempt(String id) => throw UnimplementedError();
  @override
  Future<LearningAttempt> progress(String id, Json body) =>
      throw UnimplementedError();
  @override
  Future<LearningAttempt> check(String id, String questionId, Json body) =>
      throw UnimplementedError();
  @override
  Future<LearningAttempt> submit(String id, int version) =>
      throw UnimplementedError();
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> hideHistory(String id) async {}
  @override
  Future<void> hideHistoryBatch(List<String> ids) async {}
  @override
  Future<Json> explainAnswer(String id, String questionId) =>
      throw UnimplementedError();
  @override
  Future<Json> history({String? cursor, String? kind}) async => {
    'items': cursor == null ? historyItems : const <Json>[],
  };
  @override
  String audioUrl(String path) => path;
}

class _StubDailyRepository implements DailyRepository {
  @override
  Future<Json> ensurePlan() async => {};
  @override
  Future<Json> preferences() async => {};
  @override
  Future<Json> savePreferences(Json body) async => body;
  @override
  Future<Json> progress() async => {};
  @override
  Future<Json> openActivity(String attemptId, String runId) async => {};
  @override
  Future<Json> sendSegments(String sessionId, List<Json> segments) async => {};
}

class _StubVocabularyRepository implements VocabularyRepository {
  @override
  Future<Json> uploadImage(String filePath) =>
      throw UnsupportedError('Unexpected image upload');
  @override
  Future<Json> request(String method, String path, {Json? body}) async => {};
}

class _StubSpeakingRepository extends SpeakingRepository {
  _StubSpeakingRepository({
    this.historyItems = const [],
    this.conversationItems = const [],
  });

  final List<Json> historyItems;
  final List<Json> conversationItems;

  @override
  Future<Json> prompts() async => {'items': <Json>[]};

  @override
  Future<Json> create(String promptId, String requestId) =>
      throw UnimplementedError();

  @override
  Future<Json> submission(String id) => throw UnimplementedError();

  @override
  Future<Json> upload(String id, String path) => throw UnimplementedError();

  @override
  Future<Json> history({String? cursor}) async => {'items': historyItems};

  @override
  Future<Json> conversations({String? cursor}) async => {
    'items': conversationItems,
  };
}

class _StubSpeakingRecorder implements SpeakingRecorder {
  @override
  Stream<double> get amplitudes => const Stream<double>.empty();

  @override
  Future<void> clear() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start() async {}

  @override
  Future<String?> stop() async => null;
}

class _A1ReadingC2HistoryApi extends FakeApi {
  _A1ReadingC2HistoryApi()
    : super(signedIn: true, completed: true, targetCefr: 'B2');

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    requestedPaths.add(path);
    if (path == '/placement/status') {
      return {
        'status': 'COMPLETED',
        'estimatedCefr': 'A1',
        'currentIndex': 10,
        'currentSessionId': 'session-a1',
        'totalItems': 10,
      };
    }
    if (path == '/learning/home') {
      final todayStr = homeLearningDate();
      return {
        'date': todayStr,
        'planStatus': 'ready',
        'placementCefr': 'A1',
        'plan': {'items': []},
        'continueLesson': null,
        'preferences': {
          'dailyGoalMinutes': 15,
          'preferredKinds': ['READING'],
        },
        'today': {
          'date': todayStr,
          'goalMinutes': 15,
          'activeMinutes': 3,
          'activeSeconds': 180,
          'metGoal': false,
          'plannedCount': 1,
          'completedPlannedCount': 0,
          'timeMeasured': true,
        },
        'days': [
          {'date': todayStr, 'activeSeconds': 180, 'timeMeasured': true},
        ],
        'totals': {'completedLessonCount': 1, 'totalLessons': 18},
      };
    }
    if (path == '/learning/progress') {
      final todayStr = homeLearningDate();
      return {
        'placementCefr': 'A1',
        'targetCefr': 'B2',
        'today': {
          'date': todayStr,
          'goalMinutes': 15,
          'activeMinutes': 3,
          'activeSeconds': 180,
          'metGoal': false,
          'timeMeasured': true,
        },
        'streak': {'currentDays': 1, 'longestDays': 1},
        'days': [
          {'date': todayStr, 'activeSeconds': 180, 'timeMeasured': true},
        ],
        'milestones': [
          {
            'cefrLevel': 'A1',
            'totalLessons': 18,
            'completedLessonCount': 1,
            'status': 'IN_PROGRESS',
          },
          {
            'cefrLevel': 'C2',
            'totalLessons': 4,
            'completedLessonCount': 1,
            'status': 'UPCOMING',
          },
        ],
        'recommendedLevels': {
          'reading': {'cefrLevel': 'A1', 'source': 'PLACEMENT'},
        },
        'scoreStats': {
          'averageScore': 80,
          'currentWeekAverage': 80,
          'previousWeekAverage': null,
          'deltaPercent': null,
        },
        'totals': {
          'activeSeconds': 180,
          'averageStudyMinutes': 0,
          'completedLessonCount': 1,
          'totalLessons': 22,
        },
      };
    }
    if (path == '/learning/progress/extended') {
      return {};
    }
    if (path.startsWith('/learning/history')) {
      return {
        'items': [
          {
            'id': 'att-r-c2',
            'status': 'COMPLETED',
            'lesson': {
              'id': 'r-c2',
              'kind': 'READING',
              'title': 'Bài đọc C2 Học thuật',
              'cefrLevel': 'C2',
              'questionCount': 5,
            },
            'result': {'correctCount': 4, 'totalQuestions': 5},
            'submittedAt': '2026-12-03T04:00:00.000Z',
          },
        ],
      };
    }
    if (path == '/learning/lessons') {
      return {
        'items': [
          {
            'id': 'r-a1',
            'title': 'Bài đọc A1 Chào hỏi',
            'kind': 'READING',
            'cefrLevel': 'A1',
            'description': 'Đọc cơ bản A1',
            'estimatedMinutes': 5,
            'state': 'NOT_STARTED',
          },
          {
            'id': 'r-c2',
            'title': 'Bài đọc C2 Học thuật',
            'kind': 'READING',
            'cefrLevel': 'C2',
            'description': 'Đọc nâng cao C2',
            'estimatedMinutes': 12,
            'state': 'COMPLETED',
          },
        ],
      };
    }
    if (path == '/learning/preferences') {
      return {
        'dailyGoalMinutes': 15,
        'version': 1,
        'preferredKinds': ['READING'],
      };
    }
    return super.request(
      method,
      path,
      data: data,
      auth: auth,
      receiveTimeout: receiveTimeout,
    );
  }
}


class _A1WritingPlanApi extends FakeApi {
  _A1WritingPlanApi({
    this.planLessonId = 'uuid-backend-write-a1-002',
    this.planTitle = 'Write a short message (25–40 w…',
  }) : super(signedIn: true, completed: true, targetCefr: 'B2');

  final String planLessonId;
  final String planTitle;

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    requestedPaths.add(path);
    if (path == '/placement/status') {
      return {
        'status': 'COMPLETED',
        'estimatedCefr': 'A1',
        'currentIndex': 10,
        'currentSessionId': 'session-a1-w',
        'totalItems': 10,
      };
    }
    if (path == '/learning/home') {
      final todayStr = homeLearningDate();
      return {
        'date': todayStr,
        'planStatus': 'ready',
        'placementCefr': 'A1',
        'plan': {
          'items': [
            {
              'id': 'plan-w-a1',
              'lessonId': planLessonId,
              'kind': 'WRITING',
              'title': planTitle,
              'estimatedMinutes': 12,
              'completed': false,
            },
          ],
        },
        'continueLesson': null,
        'preferences': {
          'dailyGoalMinutes': 15,
          'preferredKinds': ['WRITING'],
        },
        'today': {
          'date': todayStr,
          'goalMinutes': 15,
          'activeMinutes': 3,
          'activeSeconds': 180,
          'metGoal': false,
          'plannedCount': 1,
          'completedPlannedCount': 0,
          'timeMeasured': true,
        },
        'days': [
          {'date': todayStr, 'activeSeconds': 180, 'timeMeasured': true},
        ],
        'totals': {'completedLessonCount': 4, 'totalLessons': 18},
      };
    }
    if (path == '/learning/progress') {
      final todayStr = homeLearningDate();
      return {
        'placementCefr': 'A1',
        'targetCefr': 'B2',
        'today': {
          'date': todayStr,
          'goalMinutes': 15,
          'activeMinutes': 3,
          'activeSeconds': 180,
          'metGoal': false,
          'timeMeasured': true,
        },
        'days': [
          {'date': todayStr, 'activeSeconds': 180, 'timeMeasured': true},
        ],
        'milestones': [
          {
            'cefrLevel': 'A1',
            'totalLessons': 18,
            'completedLessonCount': 4,
            'status': 'IN_PROGRESS',
          },
          {
            'cefrLevel': 'B2',
            'totalLessons': 13,
            'completedLessonCount': 0,
            'status': 'UPCOMING',
          },
        ],
        'totals': {
          'activeSeconds': 180,
          'averageStudyMinutes': 0,
          'completedLessonCount': 4,
          'totalLessons': 31,
        },
      };
    }
    if (path == '/learning/progress/extended') {
      return {};
    }
    if (path == '/learning/preferences') {
      return {
        'dailyGoalMinutes': 15,
        'version': 1,
        'preferredKinds': ['WRITING'],
      };
    }
    return super.request(
      method,
      path,
      data: data,
      auth: auth,
      receiveTimeout: receiveTimeout,
    );
  }
}

class _StubProgressGrammarRepository extends GrammarRepository {
  @override
  Future<List<GrammarLevelSummary>> fetchLevels() async => const [
    GrammarLevelSummary(
      cefrLevel: 'A1',
      topicCount: 1,
      lessonCount: 1,
      completedCount: 0,
    ),
    GrammarLevelSummary(
      cefrLevel: 'A2',
      topicCount: 1,
      lessonCount: 1,
      completedCount: 0,
    ),
  ];

  @override
  Future<List<GrammarTreeNode>> fetchTree() async => const [
    GrammarTreeNode(
      id: 'grp-nouns',
      code: 'grammar.nouns_group',
      parentCode: 'grammar',
      cefrLevel: 'A1',
      isLeaf: false,
      titleEn: 'Nouns',
      titleVi: 'Danh từ',
      summaryVi: '',
      orderIndex: 1,
      prerequisiteCodes: [],
      lessonCount: 2,
      learnerStatus: null,
      children: [
        GrammarTreeNode(
          id: 't-a1-nouns',
          code: 'grammar.a1_nouns',
          parentCode: 'grammar.nouns_group',
          cefrLevel: 'A1',
          isLeaf: true,
          titleEn: 'Singular & Plural Nouns',
          titleVi: 'Danh từ Số ít & Số nhiều',
          summaryVi: '',
          orderIndex: 1,
          prerequisiteCodes: [],
          lessonCount: 2,
          learnerStatus: 'IN_PROGRESS',
          children: [],
        ),
        GrammarTreeNode(
          id: 't-a2-past',
          code: 'grammar.a2_past',
          parentCode: 'grammar.nouns_group',
          cefrLevel: 'A2',
          isLeaf: true,
          titleEn: 'Past Simple',
          titleVi: 'Quá khứ đơn cơ bản',
          summaryVi: '',
          orderIndex: 2,
          prerequisiteCodes: [],
          lessonCount: 1,
          learnerStatus: 'AVAILABLE',
          children: [],
        ),
      ],
    ),
  ];

  @override
  Future<GrammarTopicDetail> fetchTopicDetail(String code) async =>
      GrammarTopicDetail(
        id: 'detail-$code',
        code: code,
        cefrLevel: 'A1',
        titleEn: code,
        titleVi: 'Danh từ Số ít & Số nhiều',
        summaryVi: '',
        parent: null,
        formulas: const [],
        usageNotes: const [],
        examples: const [],
        prerequisites: const [],
        dependents: const [],
        lessons: const [],
      );
}
