import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/grammar/grammar_controller.dart';
import 'package:mobile/features/grammar/grammar_repository.dart';
import 'package:mobile/features/learning/daily_learning.dart';
import 'package:mobile/features/learning/home_cache.dart';
import 'package:mobile/features/learning/learning_catalogue.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/progress_dashboard.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'support/ui_fonts.dart';
import 'test_helpers.dart';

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

Future<void> _pumpApp(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(393, 852),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(loadUiFonts);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'opening CefrMilestoneDetailPage as bottom sheet from Tab 2 CEFR hides Tất cả, supports 6 skill chips, 2-way horizontal swipe, grammar locked dialog, and close button',
    (tester) async {
      final grammarController = GrammarController(
        repository: _StubGrammarRepository(),
      );
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-b1',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'B1',
              'milestones': [
                {
                  'cefrLevel': 'B1',
                  'totalLessons': 4,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning =
          LearningController(
              repository: _StubLearningRepository(),
              accountId: 'user-b1',
              daily: daily,
            )
            ..summary = {'completedLessonCount': 1, 'totalLessons': 4}
            ..lessons = [
              LearningLesson({
                'id': 'v-b1',
                'title': 'Từ vựng B1 Công việc',
                'kind': 'VOCABULARY',
                'cefrLevel': 'B1',
                'estimatedMinutes': 6,
                'state': 'NOT_STARTED',
              }),
              LearningLesson({
                'id': 'l-b1',
                'title': 'Nghe hiểu B1 Sân bay',
                'kind': 'LISTENING',
                'cefrLevel': 'B1',
                'estimatedMinutes': 7,
                'state': 'IN_PROGRESS',
              }),
              LearningLesson({
                'id': 'r-b1',
                'title': 'Đọc B1',
                'kind': 'READING',
                'cefrLevel': 'B1',
                'estimatedMinutes': 8,
                'state': 'COMPLETED',
              }),
            ];
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-b1',
              isCurrent: () => true,
            )
            ..curatedTopics = [
              {
                'id': 'ct-work',
                'slug': 'work',
                'titleVi': 'Chủ đề Công sở B1',
                'titleEn': 'Workplace',
                'cefrLevel': 'B1',
                'totalWords': 24,
              },
            ];
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-b1',
        isCurrent: () => true,
      );
      final writingService = _StubWritingEvaluationService();
      final model = PreviewModel();
      model.itemDrafts['w-custom-b1'] = 'Draft remote work email...';

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: model,
          level: 'B1',
          learning: learning,
          daily: daily,
          grammarController: grammarController,
          vocabularyController: vocab,
          speakingController: speaking,
          writingService: writingService,
        ),
      );

      // Navigate to Tab 2 (Lộ trình CEFR) then open CefrMilestoneDetailPage
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();

      final sheet = find.byType(CefrMilestoneDetailPage);
      expect(sheet, findsOneWidget);
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsOneWidget);
      expect(find.byKey(const Key('milestoneSheetClose')), findsOneWidget);
      expect(find.text('Mốc B1'), findsOneWidget);
      final expectedWritingCount =
          1 +
          WritingPracticeItem.defaultItems
              .where((item) => item.cefrLevel == 'B1')
              .length;
      final expectedExtendedCount = 2 + 3 + expectedWritingCount;
      expect(find.byKey(const Key('milestoneScopeSubtitle')), findsOneWidget);
      expect(
        find.text(
          '4 bài giáo trình + $expectedExtendedCount mục Từ vựng · Nói · Viết AI',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('milestoneSkillPager')), findsOneWidget);

      // "Tất cả" button is removed; only 6 horizontal skill chips exist
      expect(find.byKey(const Key('milestoneFilterAll')), findsNothing);
      expect(
        find.descendant(of: sheet, matching: find.textContaining('Tất cả')),
        findsNothing,
      );
      const skillChipKeys = <Key>[
        Key('milestoneFilterGrammar'),
        Key('milestoneFilterVocabulary'),
        Key('milestoneFilterListening'),
        Key('milestoneFilterSpeaking'),
        Key('milestoneFilterReading'),
        Key('milestoneFilterWriting'),
      ];
      for (final key in skillChipKeys) {
        expect(find.byKey(key), findsOneWidget);
      }

      // Defaults directly to Ngữ pháp
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Thì Hiện tại hoàn thành'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Thì Hiện tại hoàn thành tiếp diễn'),
        ),
        findsOneWidget,
      );

      final pager = find.byKey(const Key('milestoneSkillPager'));

      // Swipe 1: Ngữ pháp -> Từ vựng (objective lesson + curated topic)
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterVocabulary')),
        isTrue,
      );
      expect(find.byKey(const Key('milestoneLesson_v-b1')), findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Từ vựng B1 Công việc'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('milestoneVocabTopic_work')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Chủ đề Công sở B1')),
        findsOneWidget,
      );

      // Swipe 2: Từ vựng -> Nghe
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterListening')),
        isTrue,
      );
      expect(find.byKey(const Key('milestoneLesson_l-b1')), findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Nghe hiểu B1 Sân bay'),
        ),
        findsOneWidget,
      );

      // Swipe 3: Nghe -> Nói (topic + picture + read aloud + Đã luyện status)
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterSpeaking')),
        isTrue,
      );
      expect(
        find.byKey(const Key('milestoneSpeaking_topic-7')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Hội thoại Phỏng vấn B1'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('milestoneSpeaking_picture-3')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Miêu tả Văn phòng B1'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('milestoneSpeaking_read-aloud-6')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Đã luyện')),
        findsNWidgets(2),
      );

      // Swipe 4: Nói -> Đọc
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterReading')),
        isTrue,
      );
      expect(find.byKey(const Key('milestoneLesson_r-b1')), findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Đọc B1')),
        findsOneWidget,
      );

      // Swipe 5: Đọc -> Viết (custom writing item + draft status)
      await tester.drag(pager, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterWriting')),
        isTrue,
      );
      expect(
        find.byKey(const Key('milestoneWriting_w-custom-b1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Email đề xuất công việc B1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Đang viết')),
        findsOneWidget,
      );

      // Swipe back right: Viết -> Đọc
      await tester.drag(pager, const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterReading')),
        isTrue,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Đọc B1')),
        findsOneWidget,
      );

      // Tap chips directly to jump between skills
      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterVocabulary')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterVocabulary')));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterVocabulary')),
        isTrue,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Chủ đề Công sở B1')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterListening')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterListening')));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterListening')),
        isTrue,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Nghe hiểu B1 Sân bay'),
        ),
        findsOneWidget,
      );

      // Tap Grammar chip & verify locked dialog flow (A1 prereq exempted, B1 prereq blocks)
      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterGrammar')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterGrammar')));
      await tester.pumpAndSettle();
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );
      await tester.ensureVisible(
        find.byKey(
          const Key('milestoneGrammar_grammar.tenses.present_perfect_cont'),
        ),
      );
      await tester.tap(
        find.byKey(
          const Key('milestoneGrammar_grammar.tenses.present_perfect_cont'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Thì Hiện tại hoàn thành'), findsWidgets);
      expect(find.textContaining('Thì Hiện tại đơn'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('grammar-locked-learn')));
      await tester.pumpAndSettle();
      expect(find.byType(GrammarTopicDetailPage), findsOneWidget);
      expect(find.text('Thì Hiện tại hoàn thành'), findsOneWidget);

      // Navigate back to the bottom sheet and dismiss it with close button
      Navigator.of(tester.element(find.byType(GrammarTopicDetailPage))).pop();
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      await tester.tap(find.byKey(const Key('milestoneSheetClose')));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CefrMilestoneDetailPage shows clean empty state for skill without items',
    (tester) async {
      final grammarController = GrammarController(
        repository: _StubGrammarRepository(),
      );
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-b1-empty-listening',
      )..lessons = [
        LearningLesson({
          'id': 'r-b1',
          'title': 'Đọc B1',
          'kind': 'READING',
          'cefrLevel': 'B1',
          'estimatedMinutes': 8,
          'state': 'COMPLETED',
        }),
      ];

      await _pumpApp(
        tester,
        CefrMilestoneDetailPage(
          milestoneCefr: 'B1',
          placementCefr: 'B1',
          learningController: learning,
          grammarController: grammarController,
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterListening')),
      );
      await tester.tap(find.byKey(const Key('milestoneFilterListening')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài nghe ở mốc B1.'), findsOneWidget);
      expect(find.text('Đọc B1'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow 320px viewport on ProgressDashboard (3 tabs) and CefrMilestoneDetailPage (swiping tabs) renders without overflow',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-2',
              isCurrent: () => true,
            )
            ..progress = {
              'units': [],
              'days': [],
              'scoreStats': {'averageScore': null, 'deltaPercent': null},
              'totals': {'averageStudyMinutes': 0},
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-2',
        daily: daily,
      )..summary = {'completedLessonCount': 0, 'totalLessons': 4};

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          onLevelTap: () {},
          learning: learning,
          daily: daily,
        ),
        size: const Size(320, 640),
      );

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.byKey(const Key('progressThreeTabBar')), findsOneWidget);
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Tab 1 Kỹ năng at 320px
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có điểm'), findsOneWidget);
      expect(find.text('7 ngày đầu'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressOverallScoreCard')),
          matching: find.text('—'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Switch to Tab 2 Lộ trình CEFR at 320px and open Milestone Bottom Sheet
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsOneWidget);
      expect(find.byKey(const Key('milestoneFilterAll')), findsNothing);
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('milestoneSheetClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsNothing);

      // CefrMilestoneDetailPage at 320x640 swiping across all 6 skill tabs
      await _pumpApp(
        tester,
        const CefrMilestoneDetailPage(milestoneCefr: 'B1'),
        size: const Size(320, 640),
      );
      expect(find.text('Mốc B1'), findsOneWidget);
      expect(find.byKey(const Key('milestoneFilterAll')), findsNothing);
      expect(find.byKey(const Key('milestoneScopeSubtitle')), findsOneWidget);
      expect(
        find.text('4 bài giáo trình + 5 mục Từ vựng · Nói · Viết AI'),
        findsOneWidget,
      );
      expect(
        _isChipSelected(tester, const Key('milestoneFilterGrammar')),
        isTrue,
      );

      final pager = find.byKey(const Key('milestoneSkillPager'));
      const remainingKeys = <Key>[
        Key('milestoneFilterVocabulary'),
        Key('milestoneFilterListening'),
        Key('milestoneFilterSpeaking'),
        Key('milestoneFilterReading'),
        Key('milestoneFilterWriting'),
      ];
      for (final chipKey in remainingKeys) {
        await tester.drag(pager, const Offset(-260, 0));
        await tester.pumpAndSettle();
        expect(_isChipSelected(tester, chipKey), isTrue);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'LearningCatalogue hides < placementCefr by default and toggles previous levels',
    (tester) async {
      final repo = ApiLearningRepository(_B1PreviewApi());
      final learning = LearningController(
        repository: repo,
        accountId: 'user-b1',
        fetchHome: repo.home,
      );
      await tester.runAsync(learning.loadCatalogue);
      bool showPrevious = false;

      await _pumpApp(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: LearningCatalogue(
                controller: learning,
                kinds: const ['VOCABULARY'],
                placementCefr: 'B1',
                showPreviousLevels: showPrevious,
                onTogglePreviousLevels: () =>
                    setState(() => showPrevious = !showPrevious),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Từ vựng A1 Gia đình'), findsNothing);
      expect(find.text('Từ vựng B1 Công việc'), findsOneWidget);
      expect(
        find.byKey(const Key('catalogueTogglePreviousLevels')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('catalogueTogglePreviousLevels')),
      );
      await tester.tap(find.byKey(const Key('catalogueTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('Từ vựng A1 Gia đình'), findsOneWidget);
      expect(find.text('Ẩn các bậc trước đó'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LearningCatalogue shows placement hint instead of empty-published when all lessons are below placementCefr',
    (tester) async {
      final repo = ApiLearningRepository(_OnlyA1VocabApi());
      final learning = LearningController(
        repository: repo,
        accountId: 'user-b1-only-a1',
        fetchHome: repo.home,
      );
      await tester.runAsync(learning.loadCatalogue);
      bool showPrevious = false;

      await _pumpApp(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: LearningCatalogue(
                controller: learning,
                kinds: const ['VOCABULARY'],
                placementCefr: 'B1',
                showPreviousLevels: showPrevious,
                onTogglePreviousLevels: () =>
                    setState(() => showPrevious = !showPrevious),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa có bài học được xuất bản.'), findsNothing);
      expect(
        find.textContaining('Chưa có bài học từ bậc B1 trở lên'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('catalogueTogglePreviousLevels')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('catalogueTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('Từ vựng A1 Gia đình'), findsOneWidget);
      expect(find.text('Ẩn các bậc trước đó'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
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
