part of 'cefr_milestone_detail_test.dart';

class _StubLearningRepository implements LearningRepository {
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
  Future<Json> history({String? cursor, String? kind}) async => {'items': []};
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

class _StubSpeakingRecorder implements SpeakingRecorder {
  @override
  Stream<double> get amplitudes => const Stream.empty();
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start() async {}
  @override
  Future<String?> stop() async => null;
  @override
  Future<void> clear() async {}
  @override
  Future<void> dispose() async {}
}

class _StubSpeakingRepository extends SpeakingRepository {
  @override
  Future<Json> conversationTopics() async => {
    'enabled': true,
    'items': [
      {'id': 'sp-t7', 'code': 'topic-7', 'title': 'Hội thoại Phỏng vấn B1'},
    ],
  };

  @override
  Future<Json> prompts() async => {'items': <Json>[]};

  @override
  Future<Json> promptsForMode(String mode) async {
    if (mode == 'PICTURE_DESCRIPTION') {
      return {
        'items': [
          {'id': 'sp-p3', 'code': 'picture-3', 'title': 'Miêu tả Văn phòng B1'},
        ],
      };
    }
    if (mode == 'READ_ALOUD') {
      return {
        'items': [
          {
            'id': 'sp-ra6',
            'code': 'read-aloud-6',
            'text': 'Consistent practice builds confidence.',
          },
        ],
      };
    }
    return {'items': <Json>[]};
  }

  @override
  Future<Json> history({String? cursor}) async => {
    'items': [
      {'promptId': 'sp-p3', 'status': 'SUCCEEDED'},
    ],
  };

  @override
  Future<Json> conversations({String? cursor}) async => {
    'items': [
      {'topicId': 'sp-t7', 'status': 'ENDED'},
    ],
  };

  @override
  Future<Json> create(String promptId, String requestId) async => {};
  @override
  Future<Json> submission(String id) async => {};
  @override
  Future<Json> upload(String id, String path) async => {};
}

class _StubWritingEvaluationService extends WritingEvaluationService {
  _StubWritingEvaluationService()
    : super(client: FakeApi(signedIn: true, completed: true));

  @override
  Future<List<WritingPracticeItem>> fetchWritingItems({
    String? cefrLevel,
  }) async => const [
    WritingPracticeItem(
      id: 'w-custom-b1',
      externalId: 'w-custom-b1',
      skillCode: 'writing.email',
      category: WritingPracticeItem.categoryLetterEmail,
      cefrLevel: 'B1',
      title: 'Email đề xuất công việc B1',
      prompt: 'Write an email (100-140 words) proposing a remote work day.',
      rubricCriteria: {'minWords': 100, 'maxWords': 140},
    ),
  ];
}

class _StubGrammarRepository extends GrammarRepository {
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
    GrammarLevelSummary(
      cefrLevel: 'B1',
      topicCount: 2,
      lessonCount: 2,
      completedCount: 1,
    ),
  ];

  @override
  Future<List<GrammarTreeNode>> fetchTree() async => const [
    GrammarTreeNode(
      id: 'grp-1',
      code: 'grammar.tenses',
      parentCode: 'grammar',
      cefrLevel: 'A1',
      isLeaf: false,
      titleEn: 'Tenses',
      titleVi: 'Các thì động từ',
      summaryVi: '',
      orderIndex: 1,
      prerequisiteCodes: [],
      lessonCount: 4,
      learnerStatus: null,
      children: [
        GrammarTreeNode(
          id: 't-a1',
          code: 'grammar.tenses.present_simple',
          parentCode: 'grammar.tenses',
          cefrLevel: 'A1',
          isLeaf: true,
          titleEn: 'Present Simple',
          titleVi: 'Thì Hiện tại đơn',
          summaryVi: '',
          orderIndex: 1,
          prerequisiteCodes: [],
          lessonCount: 1,
          learnerStatus: 'AVAILABLE',
          children: [],
        ),
        GrammarTreeNode(
          id: 't-b1-open',
          code: 'grammar.tenses.present_perfect',
          parentCode: 'grammar.tenses',
          cefrLevel: 'B1',
          isLeaf: true,
          titleEn: 'Present Perfect',
          titleVi: 'Thì Hiện tại hoàn thành',
          summaryVi: '',
          orderIndex: 2,
          prerequisiteCodes: ['grammar.tenses.present_simple'],
          lessonCount: 1,
          learnerStatus: 'AVAILABLE',
          children: [],
        ),
        GrammarTreeNode(
          id: 't-b1-locked',
          code: 'grammar.tenses.present_perfect_cont',
          parentCode: 'grammar.tenses',
          cefrLevel: 'B1',
          isLeaf: true,
          titleEn: 'Present Perfect Continuous',
          titleVi: 'Thì Hiện tại hoàn thành tiếp diễn',
          summaryVi: '',
          orderIndex: 3,
          prerequisiteCodes: [
            'grammar.tenses.present_simple',
            'grammar.tenses.present_perfect',
          ],
          lessonCount: 1,
          learnerStatus: 'LOCKED',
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
        cefrLevel: code.contains('present_simple') ? 'A1' : 'B1',
        titleEn: code,
        titleVi: code == 'grammar.tenses.present_perfect'
            ? 'Thì Hiện tại hoàn thành'
            : 'Chi tiết $code',
        summaryVi: 'Tóm tắt $code',
        parent: null,
        formulas: const [],
        usageNotes: const [],
        examples: const [],
        prerequisites: const [],
        dependents: const [],
        lessons: const [],
      );
}

class _B1PreviewApi extends FakeApi {
  _B1PreviewApi() : super(signedIn: true, completed: true);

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
        'estimatedCefr': 'B1',
        'currentIndex': 10,
        'currentSessionId': 'session-b1',
        'totalItems': 10,
      };
    }
    if (path == '/learning/home') {
      final todayStr = homeLearningDate();
      return {
        'date': todayStr,
        'planStatus': 'ready',
        'placementCefr': 'B1',
        'plan': {'items': []},
        'continueLesson': null,
        'preferences': {
          'dailyGoalMinutes': 15,
          'preferredKinds': ['READING'],
        },
        'today': {
          'date': todayStr,
          'goalMinutes': 15,
          'activeMinutes': 10,
          'activeSeconds': 600,
          'metGoal': false,
          'plannedCount': 2,
          'completedPlannedCount': 1,
          'timeMeasured': true,
        },
        'days': [
          {'date': todayStr, 'activeSeconds': 600, 'timeMeasured': true},
        ],
        'totals': {'completedLessonCount': 3, 'totalLessons': 68},
      };
    }
    if (path == '/learning/progress') {
      final todayStr = homeLearningDate();
      return {
        'placementCefr': 'B1',
        'today': {
          'date': todayStr,
          'goalMinutes': 15,
          'activeMinutes': 10,
          'activeSeconds': 600,
          'metGoal': false,
          'plannedCount': 2,
          'completedPlannedCount': 1,
          'timeMeasured': true,
        },
        'streak': {'currentDays': 2, 'longestDays': 4},
        'days': [
          {'date': todayStr, 'activeSeconds': 600, 'timeMeasured': true},
        ],
        'milestones': [
          {
            'cefrLevel': 'A1',
            'totalLessons': 12,
            'completedLessonCount': 0,
            'status': 'UPCOMING',
          },
          {
            'cefrLevel': 'A2',
            'totalLessons': 14,
            'completedLessonCount': 0,
            'status': 'UPCOMING',
          },
          {
            'cefrLevel': 'B1',
            'totalLessons': 18,
            'completedLessonCount': 3,
            'status': 'IN_PROGRESS',
          },
          {
            'cefrLevel': 'B2',
            'totalLessons': 13,
            'completedLessonCount': 0,
            'status': 'UPCOMING',
          },
          {
            'cefrLevel': 'C1',
            'totalLessons': 7,
            'completedLessonCount': 0,
            'status': 'UPCOMING',
          },
          {
            'cefrLevel': 'C2',
            'totalLessons': 4,
            'completedLessonCount': 0,
            'status': 'UPCOMING',
          },
        ],
        'scoreStats': {'averageScore': 88, 'deltaPercent': 4},
        'totals': {
          'averageStudyMinutes': 15,
          'completedLessonCount': 3,
          'totalLessons': 68,
        },
      };
    }
    if (path == '/learning/lessons') {
      return {
        'items': [
          {
            'id': 'v-a1',
            'title': 'Từ vựng A1 Gia đình',
            'kind': 'VOCABULARY',
            'cefrLevel': 'A1',
            'description': 'Từ vựng cơ bản',
            'estimatedMinutes': 5,
            'state': 'NOT_STARTED',
          },
          {
            'id': 'v-b1',
            'title': 'Từ vựng B1 Công việc',
            'kind': 'VOCABULARY',
            'cefrLevel': 'B1',
            'description': 'Từ vựng trung cấp',
            'estimatedMinutes': 8,
            'state': 'NOT_STARTED',
          },
        ],
      };
    }
    if (path == '/grammar/levels') {
      return {
        'levels': [
          {
            'cefrLevel': 'A1',
            'topicCount': 0,
            'lessonCount': 0,
            'completedCount': 0,
          },
          {
            'cefrLevel': 'B1',
            'topicCount': 0,
            'lessonCount': 0,
            'completedCount': 0,
          },
        ],
      };
    }
    if (path.startsWith('/grammar/tree')) {
      return {'tree': []};
    }
    if (path == '/vocabulary/summary') {
      return {
        'totals': {'totalWords': 20, 'rememberedWords': 10},
        'decks': [],
      };
    }
    if (path == '/vocabulary/curated-topics') {
      return {'topics': []};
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

bool _isChipSelected(WidgetTester tester, Key chipKey) {
  final semantics = tester.widget<Semantics>(
    find
        .descendant(
          of: find.byKey(chipKey),
          matching: find.byType(Semantics),
        )
        .first,
  );
  return semantics.properties.selected == true;
}


class _OnlyA1VocabApi extends _B1PreviewApi {
  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    if (path == '/learning/lessons') {
      return {
        'items': [
          {
            'id': 'v-a1',
            'code': 'vocab-a1',
            'kind': 'VOCABULARY',
            'title': 'Từ vựng A1 Gia đình',
            'description': 'A1',
            'estimatedMinutes': 5,
            'cefrLevel': 'A1',
            'state': 'NOT_STARTED',
          },
        ],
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
