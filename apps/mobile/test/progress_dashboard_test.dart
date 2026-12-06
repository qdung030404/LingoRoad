import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/grammar/grammar_controller.dart';
import 'package:mobile/features/grammar/grammar_repository.dart';
import 'package:mobile/features/learning/daily_learning.dart';
import 'package:mobile/features/learning/home_cache.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_preview.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/progress_charts_widgets.dart'
    show
        ProgressActionPillButton,
        ProgressPalette,
        ProgressPillTone,
        ProgressTonePill;
import 'package:mobile/features/learning/progress_dashboard.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_practice_page.dart';
import 'package:mobile/features/placement/placement_pages.dart' show ResultPage;
import 'package:mobile/features/profile/profile_page.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'support/ui_fonts.dart';
import 'test_helpers.dart';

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

class _B1PreviewApi extends FakeApi {
  _B1PreviewApi() : super(signedIn: true, completed: true, targetCefr: 'B2');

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
    if (path == '/learning/progress/extended') {
      return {};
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
          {
            'id': 'r-b1',
            'title': 'Đọc hiểu B1 Công nghệ',
            'kind': 'READING',
            'cefrLevel': 'B1',
            'description': 'Bài đọc B1',
            'estimatedMinutes': 10,
            'state': 'COMPLETED',
          },
          {
            'id': 'l-b1',
            'title': 'Nghe hiểu B1 Du lịch',
            'kind': 'LISTENING',
            'cefrLevel': 'B1',
            'description': 'Bài nghe B1',
            'estimatedMinutes': 7,
            'state': 'NOT_STARTED',
          },
          {
            'id': 'w-b1',
            'title': 'Viết B1 Email',
            'kind': 'WRITING',
            'cefrLevel': 'B1',
            'description': 'Bài viết B1',
            'estimatedMinutes': 12,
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
            'topicCount': 1,
            'lessonCount': 1,
            'completedCount': 0,
          },
          {
            'cefrLevel': 'A2',
            'topicCount': 1,
            'lessonCount': 1,
            'completedCount': 0,
          },
          {
            'cefrLevel': 'B1',
            'topicCount': 1,
            'lessonCount': 1,
            'completedCount': 0,
          },
          {
            'cefrLevel': 'B2',
            'topicCount': 0,
            'lessonCount': 0,
            'completedCount': 0,
          },
          {
            'cefrLevel': 'C1',
            'topicCount': 0,
            'lessonCount': 0,
            'completedCount': 0,
          },
          {
            'cefrLevel': 'C2',
            'topicCount': 0,
            'lessonCount': 0,
            'completedCount': 0,
          },
        ],
      };
    }
    if (path.startsWith('/grammar/tree')) {
      return {
        'tree': [
          {
            'id': 'g-root',
            'code': 'grammar.tenses',
            'parentCode': 'grammar',
            'cefrLevel': 'A1',
            'isLeaf': false,
            'titleEn': 'Tenses',
            'titleVi': 'Các thì',
            'summaryVi': '',
            'orderIndex': 1,
            'prerequisiteCodes': [],
            'lessonCount': 3,
            'children': [
              {
                'id': 'g-a1',
                'code': 'grammar.a1_to_be',
                'parentCode': 'grammar.tenses',
                'cefrLevel': 'A1',
                'isLeaf': true,
                'titleEn': 'To Be A1',
                'titleVi': 'Động từ To Be (A1)',
                'summaryVi': '',
                'orderIndex': 1,
                'prerequisiteCodes': [],
                'lessonCount': 1,
                'learnerStatus': 'AVAILABLE',
                'children': [],
              },
              {
                'id': 'g-a2',
                'code': 'grammar.a2_past',
                'parentCode': 'grammar.tenses',
                'cefrLevel': 'A2',
                'isLeaf': true,
                'titleEn': 'Past Simple',
                'titleVi': 'Quá khứ đơn (A2)',
                'summaryVi': '',
                'orderIndex': 2,
                'prerequisiteCodes': [],
                'lessonCount': 1,
                'learnerStatus': 'AVAILABLE',
                'children': [],
              },
              {
                'id': 'g-b1',
                'code': 'grammar.b1_perfect',
                'parentCode': 'grammar.tenses',
                'cefrLevel': 'B1',
                'isLeaf': true,
                'titleEn': 'Present Perfect',
                'titleVi': 'Hiện tại hoàn thành (B1)',
                'summaryVi': '',
                'orderIndex': 3,
                'prerequisiteCodes': [],
                'lessonCount': 1,
                'learnerStatus': 'AVAILABLE',
                'children': [],
              },
            ],
          },
        ],
      };
    }
    if (path == '/vocabulary/summary') {
      return {
        'totals': {'totalWords': 20, 'rememberedWords': 10},
        'decks': [],
      };
    }
    if (path == '/vocabulary/curated-topics') {
      return {
        'topics': [
          {
            'slug': 'daily-life',
            'titleVi': 'Cuộc sống hằng ngày',
            'titleEn': 'Daily Life',
            'cefrLevel': 'B1',
            'totalWords': 10,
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

List<Json> _build28DaysPayload() {
  final anchor = DateTime(2026, 11, 13);
  return List<Json>.generate(28, (i) {
    final dt = anchor.subtract(Duration(days: 27 - i));
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final date = '${dt.year}-$mm-$dd';
    if (i < 5) {
      return {
        'date': date,
        'dailyGoalMinutes': 15,
        'activeSeconds': 0,
        'goalMet': false,
        'completedLessonCount': 0,
        'hasActivity': false,
        'timeMeasured': false,
      };
    }
    if (i == 27) {
      return {
        'date': date,
        'dailyGoalMinutes': 15,
        'activeSeconds': 1500,
        'goalMet': true,
        'completedLessonCount': 2,
        'hasActivity': true,
        'timeMeasured': true,
      };
    }
    if (i == 26) {
      return {
        'date': date,
        'dailyGoalMinutes': 15,
        'activeSeconds': 600,
        'goalMet': false,
        'completedLessonCount': 1,
        'hasActivity': true,
        'timeMeasured': true,
      };
    }
    if (i == 25) {
      return {
        'date': date,
        'dailyGoalMinutes': 15,
        'activeSeconds': 0,
        'goalMet': false,
        'completedLessonCount': 0,
        'hasActivity': false,
        'timeMeasured': true,
      };
    }
    final met = i.isEven;
    return {
      'date': date,
      'dailyGoalMinutes': 15,
      'activeSeconds': met ? 1200 : 480,
      'goalMet': met,
      'completedLessonCount': met ? 2 : 1,
      'hasActivity': true,
      'timeMeasured': true,
    };
  });
}

List<Json> _build4WeeksPayload() => const [
  {
    'key': 'W1',
    'startDate': '2026-10-17',
    'endDate': '2026-10-23',
    'activeSeconds': 1800,
    'goalMinutes': 105,
    'activeDays': 2,
    'completedLessonCount': 2,
    'avgMinutesPerDay': 15,
  },
  {
    'key': 'W2',
    'startDate': '2026-10-24',
    'endDate': '2026-10-30',
    'activeSeconds': 4200,
    'goalMinutes': 105,
    'activeDays': 5,
    'completedLessonCount': 6,
    'avgMinutesPerDay': 10,
  },
  {
    'key': 'W3',
    'startDate': '2026-10-31',
    'endDate': '2026-11-06',
    'activeSeconds': 5400,
    'goalMinutes': 105,
    'activeDays': 6,
    'completedLessonCount': 7,
    'avgMinutesPerDay': 13,
  },
  {
    'key': 'W4',
    'startDate': '2026-11-07',
    'endDate': '2026-11-13',
    'activeSeconds': 6900,
    'goalMinutes': 105,
    'activeDays': 6,
    'completedLessonCount': 9,
    'avgMinutesPerDay': 16,
  },
];

List<Json> _build6SkillActivities() => const [
  {
    'id': 'act-r',
    'skillKey': 'READING',
    'title': 'Đọc hiểu Công nghệ xanh',
    'date': '2026-11-13',
    'scoreText': '88%',
    'cefrLevel': 'B1',
  },
  {
    'id': 'act-l',
    'skillKey': 'LISTENING',
    'title': 'Nghe thông báo sân bay',
    'date': '2026-11-12',
    'scoreText': '75%',
    'cefrLevel': 'B1',
  },
  {
    'id': 'act-g',
    'skillKey': 'GRAMMAR',
    'title': 'Thì hiện tại hoàn thành',
    'date': '2026-11-07',
    'scoreText': '82%',
    'cefrLevel': 'B1',
  },
  {
    'id': 'act-v',
    'skillKey': 'VOCABULARY',
    'title': 'Ôn bộ từ Văn phòng',
    'date': '2026-11-10',
    'scoreText': '16/18',
    'cefrLevel': 'B1',
  },
  {
    'id': 'act-s',
    'skillKey': 'SPEAKING',
    'title': 'Hội thoại đặt cà phê',
    'date': '2026-11-09',
    'scoreText': '74%',
    'cefrLevel': 'B1',
  },
  {
    'id': 'act-w',
    'skillKey': 'WRITING',
    'title': 'Email xin nghỉ phép',
    'date': '2026-11-08',
    'scoreText': '7.8',
    'cefrLevel': 'B1',
  },
];

Json _buildRichProgress({bool includeRecommendedReading = true}) => {
  'placementCefr': 'B1',
  'targetCefr': 'B2',
  'today': {
    'date': '2026-11-13',
    'goalMinutes': 15,
    'activeMinutes': 25,
    'activeSeconds': 1500,
    'metGoal': true,
    'plannedCount': 2,
    'completedPlannedCount': 2,
    'timeMeasured': true,
  },
  'streak': {'currentDays': 3, 'longestDays': 5},
  'milestones': [
    {
      'cefrLevel': 'A1',
      'totalLessons': 12,
      'completedLessonCount': 12,
      'status': 'COMPLETED',
    },
    {
      'cefrLevel': 'A2',
      'totalLessons': 14,
      'completedLessonCount': 14,
      'status': 'COMPLETED',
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
  'scoreStats': {'averageScore': 84, 'deltaPercent': -5},
  'totals': {
    'activeSeconds': 6900,
    'averageStudyMinutes': 16,
    'completedLessonCount': 29,
    'totalLessons': 68,
  },
  if (includeRecommendedReading)
    'recommendedLevels': {
      'reading': {
        'cefrLevel': 'B1',
        'source': 'ADAPTIVE',
        'previousCefr': 'A2',
        'changedAt': DateTime.now().toIso8601String(),
      },
    },
};

Json _buildRichExtended({required bool allSixSkills}) => {
  'days28': _build28DaysPayload(),
  'weeks4': _build4WeeksPayload(),
  'streak': {'currentDays': 3, 'longestDays': 5},
  'skillStats': allSixSkills
      ? {
          'READING': {
            'attemptsCount': 5,
            'averageScore': 86,
            'latestCefr': 'B1',
          },
          'LISTENING': {
            'attemptsCount': 3,
            'averageScore': 72,
            'latestCefr': 'B1',
          },
          'GRAMMAR': {
            'attemptsCount': 4,
            'averageScore': 80,
            'latestCefr': 'B1',
          },
          'VOCABULARY': {
            'attemptsCount': 6,
            'averageScore': 78,
            'latestCefr': 'B1',
          },
          'WRITING': {
            'attemptsCount': 2,
            'averageScore': 76,
            'latestCefr': 'B1',
          },
          'SPEAKING': {
            'attemptsCount': 3,
            'averageScore': 74,
            'latestCefr': 'B1',
          },
        }
      : {
          'READING': {
            'attemptsCount': 4,
            'averageScore': 86,
            'latestCefr': 'B1',
          },
          'LISTENING': {
            'attemptsCount': 2,
            'averageScore': 72,
            'latestCefr': 'B1',
          },
          'GRAMMAR': {
            'attemptsCount': 3,
            'averageScore': 80,
            'latestCefr': 'B1',
          },
          'VOCABULARY': {
            'attemptsCount': 0,
            'averageScore': null,
            'latestCefr': null,
          },
          'WRITING': {
            'attemptsCount': 0,
            'averageScore': null,
            'latestCefr': null,
          },
          'SPEAKING': {
            'attemptsCount': 0,
            'averageScore': null,
            'latestCefr': null,
          },
        },
  'trendBySkill': {
    'READING': [
      {
        'id': 'tr-1',
        'title': 'Bài đọc Năng lượng',
        'score': 74,
        'rawDisplay': '7/10 câu',
        'date': '2026-11-05',
        'cefrLevel': 'B1',
      },
      {
        'id': 'tr-2',
        'title': 'Bài đọc Đô thị',
        'score': 82,
        'rawDisplay': '8/10 câu',
        'date': '2026-11-09',
        'cefrLevel': 'B1',
      },
      {
        'id': 'tr-3',
        'title': 'Bài đọc Công nghệ',
        'score': 90,
        'rawDisplay': '9/10 câu',
        'date': '2026-11-13',
        'cefrLevel': 'B1',
      },
    ],
    'GRAMMAR': [
      {
        'id': 'tg-1',
        'title': 'Mệnh đề quan hệ',
        'score': 76,
        'rawDisplay': '8/10 câu',
        'date': '2026-11-08',
        'cefrLevel': 'B1',
      },
      {
        'id': 'tg-2',
        'title': 'Câu bị động',
        'score': 84,
        'rawDisplay': '8/10 câu',
        'date': '2026-11-11',
        'cefrLevel': 'B1',
      },
    ],
    'LISTENING': const <Json>[],
    'WRITING': const <Json>[],
    'SPEAKING': const <Json>[],
  },
  'milestoneSkillCounts': {
    'A1': {
      'GRAMMAR': {'done': 5, 'total': 5},
      'LISTENING': {'done': 3, 'total': 3},
      'READING': {'done': 4, 'total': 4},
    },
    'A2': {
      'GRAMMAR': {'done': 6, 'total': 6},
      'LISTENING': {'done': 4, 'total': 4},
      'READING': {'done': 4, 'total': 4},
    },
    'B1': {
      'GRAMMAR': {'done': 1, 'total': 7},
      'LISTENING': {'done': 1, 'total': 5},
      'READING': {'done': 1, 'total': 6},
    },
    'B2': {
      'GRAMMAR': {'done': 0, 'total': 5},
      'LISTENING': {'done': 0, 'total': 4},
      'READING': {'done': 0, 'total': 4},
    },
    'C1': {
      'GRAMMAR': {'done': 0, 'total': 3},
      'LISTENING': {'done': 0, 'total': 2},
      'READING': {'done': 0, 'total': 2},
    },
    'C2': {
      'GRAMMAR': {'done': 0, 'total': 2},
      'LISTENING': {'done': 0, 'total': 1},
      'READING': {'done': 0, 'total': 1},
    },
  },
  'recentActivities': _build6SkillActivities(),
};

Future<void> _pumpApp(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(393, 852),
  bool settle = true,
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
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Finder _dashboardScrollable() => find
    .descendant(
      of: find.byKey(const PageStorageKey('preview-content-3')),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'sample preview hides Hero card, renders frosted-glass 3-tab nav and all 3 tabs',
    (tester) async {
      final model = PreviewModel();
      await _pumpApp(tester, LearningPreview(model: model));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      // Top bar & frosted-glass 3-tab nav (Hero card completely removed)
      expect(find.byKey(const Key('progressAvatar')), findsOneWidget);
      expect(find.byKey(const Key('progressHistoryBtn')), findsOneWidget);
      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.byKey(const Key('progressThreeTabBar')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressThreeTabBar')),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
      expect(find.text('Tiến độ'), findsWidgets);

      // No obsolete copy or extra encouragement
      expect(
        find.text(
          'Tiến độ minh họa trên thiết bị; không phải kết quả đánh giá.',
        ),
        findsNothing,
      );
      expect(find.text('Bạn đã tiến bộ thế nào'), findsNothing);
      expect(find.textContaining('so với tuần trước'), findsNothing);
      expect(find.text('Đã hoàn thành 3 trên 12 bài'), findsNothing);

      // Tab 0: Chuyên cần (3-tab bar renamed: Chuyên cần / Kỹ năng / Lộ trình)
      final tabBar = find.byKey(const Key('progressThreeTabBar'));
      expect(find.byKey(const Key('progressTabRhythm')), findsOneWidget);
      expect(find.byKey(const Key('progressTabSkills')), findsOneWidget);
      expect(find.byKey(const Key('progressTabCefr')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressTabRhythm')),
          matching: find.text('Chuyên cần'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('progressTabSkills')),
          matching: find.text('Kỹ năng'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('progressTabCefr')),
          matching: find.text('Lộ trình'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tabBar, matching: find.byType(Icon)),
        findsNothing,
      );
      expect(
        find.descendant(of: tabBar, matching: find.text('Nhịp độ')),
        findsNothing,
      );
      expect(
        find.descendant(of: tabBar, matching: find.text('Lộ trình CEFR')),
        findsNothing,
      );
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);
      expect(find.text('Thời gian học'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRhythmCard')),
          matching: find.byIcon(Icons.schedule_rounded),
        ),
        findsOneWidget,
      );
      final rhythmCardFinder = find.byKey(const Key('progressRhythmCard'));
      final avgPillFinder = find.descendant(
        of: rhythmCardFinder,
        matching: find.byType(ProgressTonePill),
      );
      expect(avgPillFinder, findsOneWidget);
      final avgPill = tester.widget<ProgressTonePill>(avgPillFinder);
      expect(avgPill.label, 'TB 20 phút/ngày');
      expect(avgPill.tone, ProgressPillTone.emerald);
      final streakCardContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.descendant(
                of: rhythmCardFinder,
                matching: find.text('Chuỗi ngày'),
              ),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (streakCardContainer.decoration! as BoxDecoration).color,
        ProgressPalette.white,
      );
      expect(
        find.byKey(const Key('progressTodayAchievementBanner')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: rhythmCardFinder,
          matching: find.byType(VerticalDivider),
        ),
        findsNothing,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('progressHeatmapCard')),
          matching: find.text('Chuyên cần'),
        ),
        findsOneWidget,
      );
      expect(find.text('Chuyên cần 28 ngày'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressHeatmapCard')),
          matching: find.byIcon(Icons.calendar_month_rounded),
        ),
        findsOneWidget,
      );

      // Tab 1: Kỹ năng
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressSkillsCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.byIcon(Icons.radar_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('radarVertex_READING')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('radarVertex_SPEAKING')),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Xu hướng'), findsOneWidget);
      expect(find.text('Xu hướng điểm'), findsNothing);
      expect(find.text('+6 điểm %'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressVocabSrsCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Từ vựng SRS'), findsOneWidget);
      expect(find.text('Đã thuộc'), findsOneWidget);
      expect(find.text('Đang ôn'), findsOneWidget);
      expect(find.text('Cần ôn'), findsOneWidget);

      // Tab 2: Lộ trình CEFR
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byIcon(Icons.route_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('progressMilestone_A1')), findsOneWidget);
      expect(find.byKey(const Key('progressMilestone_B1')), findsOneWidget);
      expect(find.byKey(const Key('progressMilestone_C2')), findsOneWidget);
      expect(find.text('A1 · Khởi đầu'), findsOneWidget);
      expect(find.text('3/12 bài'), findsOneWidget);
      expect(
        find.byKey(const Key('progressOpenMilestoneDetail')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress: avatar opens profile, history sheet filters 6 skills, Tab 0 rhythm toggle & heatmap navigation',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-live-0',
              isCurrent: () => true,
            )
            ..preferences = {'dailyTargetMinutes': 15}
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: false);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-live-0',
        daily: daily,
      )..summary = {'completedLessonCount': 29, 'totalLessons': 68};

      var openedProfile = false;
      var openedHistory = false;

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          onProfile: () => openedProfile = true,
          onOpenHistory: () => openedHistory = true,
          learning: learning,
          daily: daily,
        ),
      );

      // Avatar opens profile
      await tester.tap(find.byKey(const Key('progressAvatar')));
      await tester.pumpAndSettle();
      expect(openedProfile, isTrue);

      // History button opens Bottom Sheet with 6 skill filters + onOpenHistory
      await tester.tap(find.byKey(const Key('progressHistoryBtn')));
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử học tập'), findsOneWidget);
      for (final filterKey in const [
        'ALL',
        'READING',
        'LISTENING',
        'GRAMMAR',
        'VOCABULARY',
        'SPEAKING',
        'WRITING',
      ]) {
        expect(
          find.byKey(ValueKey('historyFilter_$filterKey')),
          findsOneWidget,
        );
      }
      expect(find.text('Đọc hiểu Công nghệ xanh'), findsAtLeastNWidgets(1));
      expect(find.text('Email xin nghỉ phép'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('historyFilter_SPEAKING')),
      );
      await tester.tap(find.byKey(const ValueKey('historyFilter_SPEAKING')));
      await tester.pumpAndSettle();
      expect(find.text('Hội thoại đặt cà phê'), findsOneWidget);
      expect(find.text('Email xin nghỉ phép'), findsNothing);

      await tester.ensureVisible(
        find.byKey(const ValueKey('historyFilter_WRITING')),
      );
      await tester.tap(find.byKey(const ValueKey('historyFilter_WRITING')));
      await tester.pumpAndSettle();
      expect(find.text('Email xin nghỉ phép'), findsOneWidget);
      expect(find.text('Hội thoại đặt cà phê'), findsNothing);

      await tester.tap(find.byKey(const Key('learningHistory')));
      await tester.pumpAndSettle();
      expect(openedHistory, isTrue);
      expect(find.text('Lịch sử học tập'), findsNothing);

      // Tab 0 Rhythm: toggle 7 ngày qua <-> 28 ngày qua + ⓘ goal explanation
      final rhythmCard = find.byKey(const Key('progressRhythmCard'));
      expect(
        find.byKey(const Key('progressTodayAchievementBanner')),
        findsNothing,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.byType(VerticalDivider)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Mục tiêu 15p/ngày'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('progressGoalInfoBtn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressGoalInfoBox')), findsOneWidget);
      await tester.tap(find.byKey(const Key('progressGoalInfoClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressGoalInfoBox')), findsNothing);
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('2 bài · Đạt mục tiêu'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('25 phút')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('progressRhythm4w')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Mục tiêu 105p/7 ngày'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('6/7 ngày · 9 bài'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('115 phút')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('progressRhythm7d')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Mục tiêu 15p/ngày'),
        ),
        findsOneWidget,
      );

      // Heatmap 28 days: 4 status labels + prev/next day navigation
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapPrev')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final heatmapCard = find.byKey(const Key('progressHeatmapCard'));
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.byKey(const Key('progressHeatmapLegendRow')),
        ),
        findsOneWidget,
      );
      final legendLabels = const [
        'Chưa có dữ liệu',
        'Không học',
        'Có học',
        'Đạt mục tiêu',
      ];
      double? firstLegendDy;
      for (final label in legendLabels) {
        final labelFinder = find.descendant(
          of: heatmapCard,
          matching: find.text(label),
        );
        expect(labelFinder, findsOneWidget);
        final dy = tester.getCenter(labelFinder).dy;
        firstLegendDy ??= dy;
        expect((dy - firstLegendDy).abs(), lessThan(1.5));
      }

      // Default selected is index 27 (2026-11-13 -> T6, 13/11 · Hôm nay)
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('T6, 13/11 · Hôm nay'),
        ),
        findsOneWidget,
      );

      // Prev -> index 26 (2026-11-12 -> T5, 12/11, 10 phút, 1 bài · Có học)
      await tester.tap(find.byKey(const Key('progressHeatmapPrev')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: heatmapCard, matching: find.text('T5, 12/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('1 bài · Có học')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('10 phút')),
        findsOneWidget,
      );

      // Prev -> index 25 (2026-11-11 -> T4, 11/11, 0 phút, 0 bài · Không học)
      await tester.tap(find.byKey(const Key('progressHeatmapPrev')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: heatmapCard, matching: find.text('T4, 11/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('0 bài · Không học'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('0 phút')),
        findsOneWidget,
      );

      // Next -> back to index 26 (T5, 12/11)
      await tester.tap(find.byKey(const Key('progressHeatmapNext')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: heatmapCard, matching: find.text('T5, 12/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('1 bài · Có học')),
        findsOneWidget,
      );

      // Tap untracked cell 0 -> shows Chưa có dữ liệu thời lượng
      await tester.ensureVisible(find.byKey(const ValueKey('heatmapCell_0')));
      await tester.pumpAndSettle();
      final heatmapCell0 = find.byKey(const ValueKey('heatmapCell_0'));
      final cell0Size = tester.getSize(heatmapCell0);
      expect((cell0Size.width - cell0Size.height).abs(), lessThan(0.5));
      expect(cell0Size.height, greaterThanOrEqualTo(36));
      final cellPadding = tester.widget<Padding>(
        find.descendant(of: heatmapCell0, matching: find.byType(Padding)).first,
      );
      expect(cellPadding.padding, const EdgeInsets.all(1.6));
      for (final container in tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: heatmapCell0,
          matching: find.byType(AnimatedContainer),
        ),
      )) {
        expect((container.decoration as BoxDecoration?)?.boxShadow, isNull);
      }
      await tester.tap(heatmapCell0);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('0 bài · Chưa có dữ liệu thời lượng'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress Tab 1 Skills: honest list (< 6 skills), adaptive badge, score trend (< 3 vs >= 3, điểm %) and Vocab SRS Donut',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-skills-partial',
              isCurrent: () => true,
            )
            ..preferences = {'dailyTargetMinutes': 15}
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: false);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-skills-partial',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-skills-partial',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 30,
                'rememberedWords': 18,
                'reviewedWords': 24,
                'learningWords': 6,
                'dueWords': 6,
              },
            };

      var reviewedVocab = false;

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
          onReviewVocabulary: () => reviewedVocab = true,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      // Clear Reading recommendation label & honest 5-skill list + separated Vocab SRS (NO fake Radar when < 5 scored skills)
      expect(find.text('Đọc B1 ↑'), findsNothing);
      expect(find.byKey(const Key('progressRecommendedLevel')), findsOneWidget);
      expect(find.text('Đọc · Gợi ý luyện B1 ↑'), findsOneWidget);
      expect(
        find.text('Mở biểu đồ Radar khi đủ 5 kỹ năng có điểm'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('radarVertex_READING')), findsNothing);
      for (final skillKey in const [
        'READING',
        'LISTENING',
        'GRAMMAR',
        'WRITING',
        'SPEAKING',
      ]) {
        expect(
          find.byKey(ValueKey('progressSkillRow_$skillKey')),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('progressVocabSeparatedSection')),
          matching: find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        ),
        findsOneWidget,
      );
      expect(find.text('Chưa luyện'), findsNWidgets(2));

      // Score trend card: unit điểm %, no '% so với tuần trước', >= 3 draws chart, < 3 locked
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      expect(find.text('Xu hướng'), findsOneWidget);
      expect(find.text('Xu hướng điểm'), findsNothing);
      expect(find.text('-5 điểm %'), findsOneWidget);
      expect(find.textContaining('so với tuần trước'), findsNothing);
      final trendCard = find.byKey(const Key('progressScoreTrendCard'));
      expect(
        find.descendant(
          of: trendCard,
          matching: find.text('Điểm bài mới nhất'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: trendCard,
          matching: find.textContaining('Bài liền trước:'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('TB 3 bài Đọc')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressTrendSkill_VOCABULARY')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.textContaining('Trước:')),
        findsNothing,
      );

      // READING has 3 points & average 86% (>= 80% -> Emerald selected chip)
      final readingChipContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const ValueKey('progressTrendSkill_READING')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(
        (readingChipContainer.decoration! as ShapeDecoration).color,
        ProgressPalette.emerald700,
      );
      expect(find.byKey(const ValueKey('trendPoint_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('trendPoint_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('trendPoint_2')), findsOneWidget);
      expect(find.text('Cần đủ 3 bài'), findsNothing);
      expect(find.text('Bài đọc Công nghệ'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('trendPoint_0')));
      await tester.pumpAndSettle();
      expect(find.text('Bài đọc Năng lượng'), findsOneWidget);
      expect(find.text('74%'), findsOneWidget);

      // Switch to GRAMMAR (2 points < 3) -> honest locked state, no fake chart
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_GRAMMAR')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cần đủ 3 bài'), findsOneWidget);
      expect(find.text('2/3 bài Ngữ pháp'), findsOneWidget);
      expect(find.byKey(const ValueKey('trendPoint_0')), findsNothing);

      // Switch to LISTENING (average 72% < 80% -> Petrol selected chip, 0 points < 3 -> locked)
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_LISTENING')),
      );
      await tester.pumpAndSettle();
      final listeningChipContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const ValueKey('progressTrendSkill_LISTENING')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(
        (listeningChipContainer.decoration! as ShapeDecoration).color,
        ProgressPalette.petrol,
      );
      expect(find.text('Cần đủ 3 bài'), findsOneWidget);
      expect(find.text('0/3 bài Nghe'), findsOneWidget);

      // Vocab SRS Donut card matches vocabularyController.summary
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressVocabReviewBtn')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressVocabSrsCard')), findsOneWidget);
      expect(find.text('Từ vựng SRS'), findsOneWidget);
      expect(find.text('60% thuộc'), findsOneWidget);
      expect(find.byKey(const ValueKey('vocabDonut_mastered')), findsOneWidget);
      expect(find.byKey(const ValueKey('vocabDonut_learning')), findsOneWidget);
      expect(find.byKey(const ValueKey('vocabDonut_due')), findsOneWidget);
      expect(find.text('Đã thuộc'), findsOneWidget);
      expect(find.text('Đang ôn'), findsOneWidget);
      expect(find.text('Cần ôn'), findsOneWidget);
      expect(find.text('18 (60%)'), findsOneWidget);
      expect(find.text('6 (20%)'), findsNWidgets(2));

      await tester.tap(find.byKey(const ValueKey('vocabDonut_due')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressVocabReviewBtn')));
      await tester.pumpAndSettle();
      expect(reviewedVocab, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress Tab 1 Skills draws 5-vertex Radar when all 5 scored skills have data and separates Vocabulary SRS',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-skills-full',
              isCurrent: () => true,
            )
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: true);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-skills-full',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      expect(find.text('Đọc B1 ↑'), findsNothing);
      expect(find.byKey(const Key('progressRecommendedLevel')), findsOneWidget);
      expect(find.text('Gợi ý luyện B1 ↑'), findsOneWidget);
      expect(find.text('Hiện tại'), findsOneWidget);
      expect(find.text('Mục tiêu 80%'), findsOneWidget);
      await tester.tap(find.byKey(const Key('progressRadarInfoBtn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRadarInfoBox')), findsOneWidget);
      expect(
        find.textContaining('không đồng nghĩa đạt chuẩn B2'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('progressRadarInfoClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRadarInfoBox')), findsNothing);
      expect(
        find.text('Mở biểu đồ Radar khi đủ 5 kỹ năng có điểm'),
        findsNothing,
      );
      expect(find.text('Chưa luyện'), findsNothing);

      for (final skillKey in const [
        'READING',
        'LISTENING',
        'GRAMMAR',
        'WRITING',
        'SPEAKING',
      ]) {
        expect(find.byKey(ValueKey('radarVertex_$skillKey')), findsOneWidget);
        expect(find.byKey(ValueKey('radarLabel_$skillKey')), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('radarVertex_VOCABULARY')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('progressVocabSeparatedSection')),
          matching: find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('radarLabel_SPEAKING')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.text('Nói AI'),
        ),
        findsNWidgets(2),
      );
      expect(find.text('74/100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live progress Tab 2 CEFR selects A1..C2 levels and opens CefrMilestoneDetailPage',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-cefr-tab',
              isCurrent: () => true,
            )
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: false);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-cefr-tab',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      for (final level in const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
        expect(find.byKey(Key('progressMilestone_$level')), findsOneWidget);
      }

      // Active milestone B1 selected initially
      expect(find.text('B1 · Trung cấp'), findsOneWidget);
      expect(find.text('3/18 bài'), findsOneWidget);
      expect(find.text('Xem chi tiết mốc B1 →'), findsOneWidget);

      // Select B2 on horizontal track -> summary updates
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      expect(find.text('B2 · Trung cao'), findsOneWidget);
      expect(find.text('0/13 bài'), findsOneWidget);
      expect(find.text('Xem chi tiết mốc B2 →'), findsOneWidget);

      // Tapping already-selected milestone B2 again MUST NOT open detail page
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      expect(find.byType(CefrMilestoneDetailPage), findsNothing);

      // Open CefrMilestoneDetailPage ONLY via dedicated button progressOpenMilestoneDetail
      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.text('Mốc B2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'loading progress shows spinner in Tab 2 Roadmap without Hero card and never 0/0 bài',
    (tester) async {
      final daily = DailyLearningController(
        repository: _StubDailyRepository(),
        accountId: 'user-loading',
        isCurrent: () => true,
      )..loading = true;
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-loading',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          learning: learning,
          daily: daily,
        ),
        settle: false,
      );

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.textContaining('0/0 bài'), findsNothing);
      expect(find.text('Đã hoàn thành 0 trên 0 bài'), findsNothing);

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('0/0 bài'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'B1 user keeps Roadmap 3/18 bài, syncs progressTogglePreviousLevels between Tab 5 and Tab 2, and opens ProfilePage',
    (tester) async {
      final api = _B1PreviewApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      // Go to Tab 5 (Progress)
      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);

      // Open Tab 2 (Lộ trình CEFR) inside ProgressDashboard
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressMilestone_B1')), findsOneWidget);
      expect(find.byKey(const Key('progressMilestone_C2')), findsOneWidget);
      expect(find.text('B1 · Trung cấp'), findsOneWidget);
      expect(find.text('3/18 bài'), findsWidgets);
      expect(find.text('Xem các bậc trước đó'), findsOneWidget);

      // Toggle previous levels ON in Tab 5
      await tester.ensureVisible(
        find.byKey(const Key('progressTogglePreviousLevels')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('3/18 bài'), findsWidgets);
      expect(find.text('Ẩn các bậc trước đó'), findsOneWidget);

      // Switch to Tab 2 (Học) and verify sync: expand "Các thì" to inspect A1 & B1 topics.
      await tester.tap(find.byKey(const Key('previewTab1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-group-grammar.tenses')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Động từ To Be (A1)'), findsOneWidget);
      final roadScrollable = find
          .descendant(
            of: find.byKey(const PageStorageKey('preview-content-1')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Hiện tại hoàn thành (B1)'),
        200,
        scrollable: roadScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('Hiện tại hoàn thành (B1)'), findsOneWidget);

      // Scroll back up so the segmented toggle is centered before tapping.
      tester.state<ScrollableState>(roadScrollable).position.jumpTo(0);
      await tester.pumpAndSettle();

      // Check Vocabulary sub-tab shows only CuratedTopicsCatalogue
      await tester.tap(find.text('Từ vựng'));
      await tester.pumpAndSettle();
      expect(find.text('Chủ đề từ vựng'), findsOneWidget);
      expect(find.text('Cuộc sống hằng ngày'), findsOneWidget);
      expect(find.text('Từ vựng A1 Gia đình'), findsNothing);

      // Switch back to Grammar, open CEFR dropdown menu & toggle previous levels OFF
      await tester.tap(find.text('Ngữ pháp'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grammarTogglePreviousLevels')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-filter-ALL')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Động từ To Be (A1)'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('grammar-topic-grammar.b1_perfect')),
        findsOneWidget,
      );

      // Switch back to Tab 5 and verify synced off + ProfilePage flow
      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressAvatar')),
        -200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.text('Xem các bậc trước đó'), findsOneWidget);
      expect(find.text('3/18 bài'), findsWidgets);

      await tester.tap(find.byKey(const Key('progressAvatar')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('viewPlacementResultButton')),
      );
      await tester.tap(find.byKey(const Key('viewPlacementResultButton')));
      await tester.pumpAndSettle();
      expect(find.byType(ResultPage), findsOneWidget);
      Navigator.of(tester.element(find.byType(ResultPage))).pop();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('logoutButton')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logoutButton')));
      await tester.pumpAndSettle();
      expect(session.user, isNull);
      expect(session.stage, SessionStage.signedOut);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'completed B1+B2 with empty C1/C2 shows last populated milestone B2 instead of 0/0',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-b2-done',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'B1',
              'totals': {'completedLessonCount': 4, 'totalLessons': 4},
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 2,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'A2',
                  'totalLessons': 2,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'B1',
                  'totalLessons': 2,
                  'completedLessonCount': 2,
                  'status': 'COMPLETED',
                },
                {
                  'cefrLevel': 'B2',
                  'totalLessons': 2,
                  'completedLessonCount': 2,
                  'status': 'COMPLETED',
                },
                {
                  'cefrLevel': 'C1',
                  'totalLessons': 0,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
                {
                  'cefrLevel': 'C2',
                  'totalLessons': 0,
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
                },
              ],
              'days': const [],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-b2-done',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          learning: learning,
          daily: daily,
        ),
      );

      expect(find.byKey(const Key('progressHeroCard')), findsNothing);
      expect(find.textContaining('0/0 bài'), findsNothing);

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.text('B2 · Trung cao'), findsOneWidget);
      expect(find.text('2/2 bài'), findsWidgets);
      expect(find.text('Xem chi tiết mốc B2 →'), findsOneWidget);
      expect(find.textContaining('0/0 bài'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fallback when progressExtended is empty populates history sheet & Grammar skill (3/3 on 02/12) instead of empty / Chưa luyện',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-fallback-history',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'targetCefr': 'B2',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 3,
                'activeSeconds': 180,
                'metGoal': false,
                'timeMeasured': true,
              },
              'days': [
                {
                  'date': '2026-12-02',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
              ],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
              'latestResults': [
                {
                  'kind': 'GRAMMAR',
                  'correctCount': 3,
                  'totalQuestions': 3,
                  'scoreRatio': 1.0,
                  'submittedAt': '2026-12-02T05:00:00.000Z',
                  'lessonTitle': 'Đại từ & Động từ To Be',
                },
              ],
            };

      final learning = LearningController(
        repository: _StubLearningRepository(
          historyItems: [
            {
              'id': 'att-g1',
              'status': 'COMPLETED',
              'lesson': {
                'id': 'lesson-g1',
                'kind': 'GRAMMAR',
                'title': 'Đại từ & Động từ To Be',
                'cefrLevel': 'A1',
                'questionCount': 3,
              },
              'result': {'correctCount': 3, 'totalQuestions': 3},
              'submittedAt': '2026-12-02T05:00:00.000Z',
            },
            {
              'id': 'att-r1',
              'status': 'COMPLETED',
              'lesson': {
                'id': 'lesson-r1',
                'kind': 'READING',
                'title': 'Chào hỏi cơ bản',
                'cefrLevel': 'A1',
                'questionCount': 5,
              },
              'result': {'correctCount': 4, 'totalQuestions': 5},
              'submittedAt': '2026-12-03T04:00:00.000Z',
            },
          ],
        ),
        accountId: 'user-fallback-history',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
        ),
      );

      // Recent activities card & modal history sheet must NOT be empty
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressRecentActivitiesCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có hoạt động học tập gần đây'), findsNothing);
      expect(find.text('Đại từ & Động từ To Be'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);

      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressHistoryBtn')));
      await tester.pumpAndSettle();
      expect(find.text('2 hoạt động gần đây'), findsOneWidget);
      expect(find.text('Đại từ & Động từ To Be'), findsWidgets);
      expect(find.text('Chào hỏi cơ bản'), findsWidgets);
      await tester.tap(find.byKey(const Key('progressHistorySheetClose')));
      await tester.pumpAndSettle();

      // Tab 1 Kỹ năng: GRAMMAR reflects 100/100 · 1 bài, NOT "Chưa luyện"
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final grammarRow = find.byKey(const ValueKey('progressSkillRow_GRAMMAR'));
      expect(grammarRow, findsOneWidget);
      expect(
        find.descendant(of: grammarRow, matching: find.text('Chưa luyện')),
        findsNothing,
      );
      expect(
        find.descendant(of: grammarRow, matching: find.text('100/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: grammarRow, matching: find.text('· 1 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: grammarRow,
          matching: find.text('Ít dữ liệu · 1 bài'),
        ),
        findsOneWidget,
      );

      // Tab 2 Lộ trình: Recent Activities section must NOT be duplicated here
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRecentActivitiesCard')), findsNothing);
      expect(find.text('Hoạt động gần đây'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overall score card strictly reconciles currentWeekAverage, previousWeekAverage, cumulativeAvg and deltaPercent while keeping per-skill trend isolated',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-score-sync',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'scoreStats': {
                'averageScore': 37,
                'currentWeekAverage': 40,
                'previousWeekAverage': 0,
                'deltaPercent': 40,
              },
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-score-sync',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final overallCard = find.byKey(const Key('progressOverallScoreCard'));
      final trendCard = find.byKey(const Key('progressScoreTrendCard'));
      expect(
        find.descendant(of: overallCard, matching: find.text('7 ngày qua')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('40%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('7 ngày trước')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('0%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('Tất cả bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('37%')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: overallCard,
          matching: find.textContaining('Trước:'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.textContaining('Trước:')),
        findsNothing,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('+40 điểm %')),
        findsOneWidget,
      );
      // Per-skill trend card MUST NOT leak global 40% / +40 điểm % into an ungraded skill
      await tester.ensureVisible(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: trendCard, matching: find.text('0/3 bài Nói AI')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('40%')),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('+40 điểm %')),
        findsNothing,
      );

      // Update to null weekly averages -> show cumulative 37% honestly, NO mismatched delta
      daily.progress = {
        ...?daily.progress,
        'scoreStats': {
          'averageScore': 37,
          'currentWeekAverage': null,
          'previousWeekAverage': null,
          'deltaPercent': null,
        },
      };
      daily.notifyListeners();
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: overallCard, matching: find.text('37%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('—')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: overallCard,
          matching: find.text('Chưa có bài chấm'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('Tất cả bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: overallCard,
          matching: find.text('Chưa có tuần này'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('+40 điểm %')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Writing AI skill reconciles 1-to-1 with WritingHistoryPage using overallScore (90/100 · 1 bài for 2 rewrites on 1 topic)',
    (tester) async {
      final model = PreviewModel();
      const firstEval = WritingEvaluationResult(
        levelEvaluation: LevelEvaluation(
          status: LevelEvaluationStatus.meetsExpectations,
          summaryVi: 'Đạt chuẩn A1.',
          encouragementVi: 'Cố gắng thêm!',
        ),
        overallCommentVi: 'Lần 1 tốt.',
        estimatedCefr: 'A1',
      );
      const secondEval = WritingEvaluationResult(
        levelEvaluation: LevelEvaluation(
          status: LevelEvaluationStatus.exceedsExpectations,
          summaryVi: 'Vượt kỳ vọng A1.',
          encouragementVi: 'Rất tốt!',
        ),
        overallCommentVi: 'Lần 2 xuất sắc.',
        estimatedCefr: 'A1',
      );

      await tester.runAsync(() async {
        await model.addSubmission(
          'cefr-write-a1-001',
          essay: 'Hello everyone! My name is Linh from Da Nang.',
          evaluation: firstEval,
          submittedAt: DateTime.utc(2026, 12, 1, 8, 0),
        );
        await model.addSubmission(
          'cefr-write-a1-001',
          essay:
              'Hi everyone! My name is Linh and I am from Da Nang. I love listening to music.',
          evaluation: secondEval,
          submittedAt: DateTime.utc(2026, 12, 2, 10, 0),
        );
        await model.saveScore('cefr-write-a1-001', secondEval.overallScore, 0);
        await model.saveEvaluation('cefr-write-a1-001', secondEval);
      });

      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-writing-sync',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-writing-sync',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: model,
          level: 'A1',
          learning: learning,
          daily: daily,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final writingRow = find.byKey(const ValueKey('progressSkillRow_WRITING'));
      expect(writingRow, findsOneWidget);
      expect(
        find.descendant(of: writingRow, matching: find.text('90/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: writingRow, matching: find.text('· 1 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: writingRow,
          matching: find.text('Ít dữ liệu · 1 bài'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: writingRow, matching: find.text('75/100')),
        findsNothing,
      );

      // Verify WritingHistoryPage matches 1-to-1: 1 topic card showing 9.0/10 & 2 lần nộp
      await _pumpApp(
        tester,
        WritingHistoryPage(
          model: model,
          items: WritingPracticeItem.defaultItems,
        ),
      );
      expect(
        find.byKey(const ValueKey('writing-history-item-cefr-write-a1-001')),
        findsOneWidget,
      );
      expect(find.textContaining('9.0/10 điểm'), findsOneWidget);
      expect(find.textContaining('2 lần nộp'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow 320x640 viewport renders all 3 tabs and history sheet with zero overflow',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-narrow',
              isCurrent: () => true,
            )
            ..preferences = {'dailyTargetMinutes': 15}
            ..progress = _buildRichProgress()
            ..progressExtended = _buildRichExtended(allSixSkills: true);
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-narrow',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-narrow',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 40,
                'rememberedWords': 24,
                'reviewedWords': 32,
                'learningWords': 8,
                'dueWords': 8,
              },
            };

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
          onTogglePreviousLevels: () {},
          onOpenHistory: () {},
        ),
        size: const Size(320, 640),
      );

      // Tab 0 Nhịp độ at 320x640
      await tester.tap(find.byKey(const Key('progressRhythm4w')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressRecentActivitiesCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tab 1 Kỹ năng (Radar + Score Trend + Donut stacked) at 320x640
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressVocabSrsCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tab 2 Lộ trình + ascending CEFR chart + Curriculum Distribution Sheet at 320x640
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('progressRoadmapChartCanvas')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressCurriculumSummaryCard')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressCurriculumSummaryCard')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('progressCurriculumDistributionSheet')),
        findsOneWidget,
      );
      expect(find.text('Phân bố giáo trình A1–C2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.byKey(const Key('progressCurriculumDistributionClose')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // History modal sheet at 320x640
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressHistoryBtn')));
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử học tập'), findsOneWidget);
      await tester.tap(find.byKey(const Key('progressHistorySheetClose')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reading CEFR stays unified at recommended A1 despite stray C2 history and CTA pre-filters Practice catalogue to A1',
    (tester) async {
      final api = _A1ReadingC2HistoryApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final skillsCard = find.byKey(const Key('progressSkillsCard'));
      expect(
        find.descendant(of: skillsCard, matching: find.text('Đọc A1')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: skillsCard,
          matching: find.text('Đọc · Gợi ý luyện A1 · Ít dữ liệu'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: skillsCard, matching: find.text('Luyện Đọc A1 →')),
        findsOneWidget,
      );
      expect(find.text('Đọc · Mức C2'), findsNothing);
      expect(find.text('Luyện Đọc C2 →'), findsNothing);

      // Tapping CTA switches to Tab 3 (Đọc) pre-filtered strictly to Cấp độ A1
      await tester.ensureVisible(find.text('Luyện Đọc A1 →'));
      await tester.tap(find.text('Luyện Đọc A1 →'));
      await tester.pumpAndSettle();

      final levelDropdown = find.byKey(
        const ValueKey<String>('practice-level-dropdown'),
      );
      expect(levelDropdown, findsOneWidget);
      expect(
        find.descendant(of: levelDropdown, matching: find.text('Cấp độ A1')),
        findsOneWidget,
      );
      expect(find.text('Bài đọc A1 Chào hỏi'), findsOneWidget);
      expect(find.text('Bài đọc C2 Học thuật'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ungraded Speaking sessions show Đã luyện · Chưa có điểm and keep Speaking trend isolated from global score',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-speaking-ungraded',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'scoreStats': {
                'averageScore': 60,
                'currentWeekAverage': 60,
                'previousWeekAverage': 20,
                'deltaPercent': 40,
              },
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 2,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-speaking-ungraded',
        daily: daily,
      );
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(
          conversationItems: const [
            {
              'id': 'conv-1',
              'status': 'ENDED',
              'topicSnapshot': {
                'titleVi': 'Đặt cà phê buổi sáng',
                'cefrLevel': 'A1',
              },
              'assessment': null,
              'endedAt': '2026-12-03T06:00:00.000Z',
            },
            {
              'id': 'conv-2',
              'status': 'ENDED',
              'topicSnapshot': {
                'titleVi': 'Hỏi đường đến nhà ga',
                'cefrLevel': 'A1',
              },
              'assessment': null,
              'endedAt': '2026-12-02T08:00:00.000Z',
            },
          ],
        ),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-speaking-ungraded',
        isCurrent: () => true,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
          speakingController: speaking,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final speakingRow = find.byKey(
        const ValueKey('progressSkillRow_SPEAKING'),
      );
      expect(speakingRow, findsOneWidget);
      expect(
        find.descendant(
          of: speakingRow,
          matching: find.text('Đã luyện · Chưa có điểm'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('· 2 phiên')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('Chưa luyện')),
        findsNothing,
      );

      // Select Speaking row -> compact action strip reflects ungraded status + Luyện Nói AI
      await tester.tap(speakingRow);
      await tester.pumpAndSettle();
      expect(find.text('Nói AI · Đã luyện · Chưa có điểm'), findsOneWidget);
      expect(find.text('Luyện Nói AI →'), findsOneWidget);

      // Global average card shows 60% & +40 điểm %, while Speaking trend stays isolated
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressScoreTrendCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final overallCard = find.byKey(const Key('progressOverallScoreCard'));
      expect(
        find.descendant(of: overallCard, matching: find.text('60%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overallCard, matching: find.text('+40 điểm %')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_SPEAKING')),
      );
      await tester.pumpAndSettle();

      final trendCard = find.byKey(const Key('progressScoreTrendCard'));
      expect(
        find.descendant(of: trendCard, matching: find.text('0/3 bài Nói AI')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: trendCard,
          matching: find.text('Đã luyện 2 phiên chưa có điểm'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('Cần đủ 3 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('60%')),
        findsNothing,
      );
      expect(
        find.descendant(of: trendCard, matching: find.text('+40 điểm %')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'low study time displays <1 phút/ngày instead of TB 0p/ngày and Vocabulary shows 1% đã thuộc instead of 1/100',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-rhythm-vocab',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 3,
                'activeSeconds': 180,
                'metGoal': false,
                'timeMeasured': true,
              },
              'streak': {'currentDays': 1, 'longestDays': 1},
              'days': [
                {
                  'date': '2026-12-03',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
              ],
              'totals': {
                'activeSeconds': 180,
                'averageStudyMinutes': 0,
                'completedLessonCount': 1,
                'totalLessons': 18,
              },
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-rhythm-vocab',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-rhythm-vocab',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 100,
                'rememberedWords': 1,
                'reviewedWords': 2,
                'learningWords': 1,
                'dueWords': 98,
              },
            };

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
        ),
      );

      // Tab 0 Nhịp độ: <1 phút/ngày + compact rhythm strip
      final rhythmCard = find.byKey(const Key('progressRhythmCard'));
      expect(
        find.descendant(of: rhythmCard, matching: find.text('<1 phút/ngày')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('TB 0p/ngày')),
        findsNothing,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('Tổng 7 ngày')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('Ngày học')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rhythmCard, matching: find.text('Chuỗi ngày')),
        findsOneWidget,
      );

      // Tab 1 Kỹ năng: Từ vựng shows 1% đã thuộc · 1/100 từ (never 1/100)
      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final vocabRow = find.byKey(
        const ValueKey('progressSkillRow_VOCABULARY'),
      );
      expect(vocabRow, findsOneWidget);
      expect(
        find.descendant(of: vocabRow, matching: find.text('1% đã thuộc')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: vocabRow,
          matching: find.text('Tiến độ SRS · 1/100 từ'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: vocabRow, matching: find.text('1/100')),
        findsNothing,
      );

      await tester.tap(vocabRow);
      await tester.pumpAndSettle();
      expect(find.text('Từ vựng · 1% đã thuộc'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'graded Speaking submissions & conversations extract 0-100 overall/pronunciation/content scores accurately',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-speaking-graded',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'days': const [],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 1,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-speaking-graded',
        daily: daily,
      );
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(
          historyItems: const [
            {
              'id': 'sp-1',
              'status': 'SUCCEEDED',
              'promptSnapshot': {'title': 'Đọc to câu mẫu', 'cefrLevel': 'A1'},
              'result': {'overall': 84, 'accuracy': 82},
              'completedAt': '2026-12-03T06:00:00.000Z',
            },
          ],
          conversationItems: const [
            {
              'id': 'conv-graded-1',
              'status': 'ENDED',
              'topicSnapshot': {
                'titleVi': 'Gọi món nhà hàng',
                'cefrLevel': 'A1',
              },
              'assessment': {
                'pronunciation': {'overall': 70},
                'content': {'overall': 82},
              },
              'endedAt': '2026-12-02T08:00:00.000Z',
            },
          ],
        ),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-speaking-graded',
        isCurrent: () => true,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
          speakingController: speaking,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      // Avg of 84 and ((70 + 82) / 2 = 76) == 80/100 · 2 bài
      final speakingRow = find.byKey(
        const ValueKey('progressSkillRow_SPEAKING'),
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('80/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: speakingRow, matching: find.text('· 2 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: speakingRow,
          matching: find.text('Ít dữ liệu · 2 bài'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'regression Tab 1 Skills: app target 80% scope, Vocab SRS separated from 5-axis Radar, label taps (10% Listening & Speaking), and Ít dữ liệu badge (< 3 attempts)',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-skills-15pt',
              isCurrent: () => true,
            )
            ..progress = _buildRichProgress()
            ..progressExtended = {
              'days28': _build28DaysPayload(),
              'weeks4': _build4WeeksPayload(),
              'streak': {'currentDays': 3, 'longestDays': 5},
              'skillStats': {
                'READING': {
                  'attemptsCount': 5,
                  'averageScore': 86,
                  'latestCefr': 'B1',
                },
                'LISTENING': {
                  'attemptsCount': 1,
                  'averageScore': 10,
                  'latestCefr': 'B1',
                },
                'GRAMMAR': {
                  'attemptsCount': 1,
                  'averageScore': 100,
                  'latestCefr': 'B1',
                },
                'VOCABULARY': {
                  'attemptsCount': 12,
                  'averageScore': 60,
                  'latestCefr': null,
                },
                'WRITING': {
                  'attemptsCount': 4,
                  'averageScore': 76,
                  'latestCefr': 'B1',
                },
                'SPEAKING': {
                  'attemptsCount': 3,
                  'averageScore': 74,
                  'latestCefr': 'B1',
                },
              },
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-skills-15pt',
        daily: daily,
      );
      final vocab =
          VocabularyController(
              repository: _StubVocabularyRepository(),
              accountId: 'user-skills-15pt',
              isCurrent: () => true,
            )
            ..summary = {
              'totals': {
                'totalWords': 50,
                'rememberedWords': 30,
                'reviewedWords': 40,
                'learningWords': 10,
                'dueWords': 10,
              },
            };

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'B1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          vocabularyController: vocab,
        ),
      );

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pumpAndSettle();

      final skillsCard = find.byKey(const Key('progressSkillsCard'));

      // 1) Concise Radar legend + ⓘ info popover explaining internal 80% target (no "Chuẩn B2")
      expect(
        find.descendant(of: skillsCard, matching: find.text('Mục tiêu 80%')),
        findsOneWidget,
      );
      expect(find.text('Chuẩn B2'), findsNothing);
      await tester.tap(find.byKey(const Key('progressRadarInfoBtn')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRadarInfoBox')),
          matching: find.textContaining('không đồng nghĩa đạt chuẩn B2'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('progressRadarInfoClose')));
      await tester.pumpAndSettle();

      // 1b) Honest 0–100% Radar geometry (10% Listening is NOT clamped up to 15%) + 48x48 vertex hit target
      final listeningVertex = find.byKey(
        const ValueKey('radarVertex_LISTENING'),
      );
      final readingVertex = find.byKey(const ValueKey('radarVertex_READING'));
      final writingVertex = find.byKey(const ValueKey('radarVertex_WRITING'));
      final grammarVertex = find.byKey(const ValueKey('radarVertex_GRAMMAR'));
      final speakingVertex = find.byKey(const ValueKey('radarVertex_SPEAKING'));
      expect(tester.getSize(listeningVertex), const Size(48, 48));
      // Derive radar center from symmetric horizontal/vertical axis positions:
      // Reading (-90°) sits vertically above center (x == center.dx);
      // Listening (-18°) has dx = +R*0.10*cos(-18°) and Reading has dy = -R*0.86.
      final Offset readingPos = tester.getCenter(readingVertex);
      final Offset listeningPos = tester.getCenter(listeningVertex);
      final Offset speakingPos = tester.getCenter(speakingVertex);
      final Offset grammarPos = tester.getCenter(grammarVertex);
      final Offset writingPos = tester.getCenter(writingVertex);
      expect(speakingPos.dx, lessThan(readingPos.dx));
      expect(grammarPos.dx, greaterThan(writingPos.dx));
      // dx of Listening (10%) relative to center.dx (readingPos.dx) vs expected 15% clamp:
      // cos(18°) ≈ 0.951; with 10% score, dx/R ≈ 0.0951, whereas 15% clamp would give dx/R ≈ 0.1427.
      final double listeningDx = (listeningPos.dx - readingPos.dx).abs();
      final double speakingDx = (speakingPos.dx - readingPos.dx).abs();
      // Ratio of Listening (10%) to Speaking (74%) horizontal offsets must be ~10/74 ≈ 0.135 (< 0.16), never 15/74 ≈ 0.203
      expect(listeningDx / speakingDx, lessThan(0.16));

      // 2) Vocabulary SRS separated from 5-axis Radar with concise "Ghi nhớ từ vựng" label
      expect(
        find.byKey(const ValueKey('radarVertex_VOCABULARY')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('radarLabel_VOCABULARY')), findsNothing);
      final vocabSection = find.byKey(
        const Key('progressVocabSeparatedSection'),
      );
      expect(vocabSection, findsOneWidget);
      expect(
        find.descendant(
          of: vocabSection,
          matching: find.text('Ghi nhớ từ vựng'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: vocabSection,
          matching: find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        ),
        findsOneWidget,
      );

      // 3) Tapping radarLabel_SPEAKING & low-score radarLabel_LISTENING (10%) updates selected skill
      await tester.tap(find.byKey(const ValueKey('radarLabel_SPEAKING')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: skillsCard, matching: find.text('74/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: skillsCard, matching: find.text('Đã chấm 3 bài')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('radarLabel_LISTENING')));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('progressSkillDetailIcon'))),
        const Size(46, 46),
      );
      expect(find.byKey(const Key('progressSkillTick50')), findsOneWidget);
      expect(find.byKey(const Key('progressSkillTick80')), findsOneWidget);
      final practiceBtnMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('progressSkillPracticeBtn')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(practiceBtnMaterial.color, ProgressPalette.white);
      expect(
        find.descendant(of: skillsCard, matching: find.text('Nghe hiểu')),
        findsOneWidget,
      );
      final listeningScoreFinder = find.descendant(
        of: skillsCard,
        matching: find.text('10/100'),
      );
      expect(listeningScoreFinder, findsOneWidget);
      expect(
        tester.widget<Text>(listeningScoreFinder).style?.color,
        ProgressPalette.amberInk,
      );
      expect(
        find.descendant(
          of: skillsCard,
          matching: find.text('Ít dữ liệu · 1/3 bài'),
        ),
        findsOneWidget,
      );

      // 4) Low-sample badge for < 3 attempts (GRAMMAR: 1 bài · 100/100 -> stays Emerald, not overridden to Amber)
      await tester.tap(find.byKey(const ValueKey('radarLabel_GRAMMAR')));
      await tester.pumpAndSettle();
      final grammarScoreFinder = find.descendant(
        of: skillsCard,
        matching: find.text('100/100'),
      );
      expect(grammarScoreFinder, findsOneWidget);
      expect(
        tester.widget<Text>(grammarScoreFinder).style?.color,
        ProgressPalette.emerald700,
      );
      expect(
        find.descendant(
          of: skillsCard,
          matching: find.text('Ít dữ liệu · 1/3 bài'),
        ),
        findsOneWidget,
      );

      // Also verify low-sample badge on the <5-skill honest list view
      daily.progressExtended = {
        ...daily.progressExtended!,
        'skillStats': {
          'GRAMMAR': {
            'attemptsCount': 1,
            'averageScore': 100,
            'latestCefr': 'A1',
          },
          'READING': {'attemptsCount': 0, 'averageScore': null},
          'LISTENING': {'attemptsCount': 0, 'averageScore': null},
          'WRITING': {'attemptsCount': 0, 'averageScore': null},
          'SPEAKING': {'attemptsCount': 0, 'averageScore': null},
        },
      };
      daily.notifyListeners();
      await tester.pumpAndSettle();

      final grammarRow = find.byKey(const ValueKey('progressSkillRow_GRAMMAR'));
      expect(grammarRow, findsOneWidget);
      expect(
        find.descendant(of: grammarRow, matching: find.text('100/100')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: grammarRow,
          matching: find.text('Ít dữ liệu · 1 bài'),
        ),
        findsOneWidget,
      );

      // Tab 2 Lộ trình: Recent Activities section must NOT be duplicated here
      tester.state<ScrollableState>(_dashboardScrollable()).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRecentActivitiesCard')), findsNothing);
      expect(find.text('Hoạt động gần đây'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'regression Tab 0 Rhythm: syncs 23/11 Speaking activity on unmeasured day, tracked-days pill, 28 ngày qua, liên tiếp có học, day numbers 1..31, and omits next-lesson/continue-today footer',
    (tester) async {
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-rhythm-15pt',
              isCurrent: () => true,
            )
            ..preferences = {'dailyGoalMinutes': 15}
            ..plan = {
              'items': [
                {
                  'lessonId': 'g-a1-nouns',
                  'kind': 'GRAMMAR',
                  'cefrLevel': 'A1',
                  'title': 'Danh từ Số ít & Số nhiều',
                  'estimatedMinutes': 8,
                  'completed': false,
                },
              ],
            }
            ..progress = {
              'placementCefr': 'A1',
              'targetCefr': 'B2',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 3,
                'activeSeconds': 180,
                'metGoal': false,
                'timeMeasured': true,
              },
              'streak': {'currentDays': 2, 'longestDays': 2},
              'days': [
                {
                  'date': '2026-12-02',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
                {
                  'date': '2026-12-03',
                  'activeSeconds': 180,
                  'completedLessonCount': 1,
                  'timeMeasured': true,
                },
              ],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-rhythm-15pt',
        daily: daily,
      );
      final speaking = SpeakingController(
        repository: _StubSpeakingRepository(
          historyItems: const [
            {
              'id': 'sp-anna-2311',
              'status': 'SUCCEEDED',
              'promptSnapshot': {'title': 'My name is Anna', 'cefrLevel': 'A1'},
              'result': {'overall': 97},
              // 2026-11-23 13:00 VN time (UTC+7)
              'completedAt': '2026-11-23T06:00:00.000Z',
            },
          ],
        ),
        recorder: _StubSpeakingRecorder(),
        accountId: 'user-rhythm-15pt',
        isCurrent: () => true,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          speakingController: speaking,
        ),
      );

      final rhythmCard = find.byKey(const Key('progressRhythmCard'));
      // Tab "28 ngày qua" + "liên tiếp có học", without next-lesson / continue-today footer
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRhythm4w')),
          matching: find.text('28 ngày qua'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('liên tiếp có học'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.textContaining('Tiếp theo:'),
        ),
        findsNothing,
      );
      expect(find.byKey(const Key('progressContinueTodayBtn')), findsNothing);
      expect(
        find.descendant(
          of: rhythmCard,
          matching: find.text('Học tiếp hôm nay →'),
        ),
        findsNothing,
      );

      // Heatmap 28 days: pill "ngày có dữ liệu", day numbers 1..31 (no '—'), and 23/11 activity synced
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final heatmapCard = find.byKey(const Key('progressHeatmapCard'));
      expect(
        find.descendant(of: heatmapCard, matching: find.text('Từ 23/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('Đã học 3 ngày · Có dữ liệu 3 ngày'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.textContaining('ngày có dữ liệu'),
        ),
        findsNothing,
      );

      // Verify all 28 calendar cells display numeric day 1..31 and NEVER '—'
      final anchor = DateTime(2026, 12, 3);
      for (var i = 0; i < 28; i++) {
        final expectedDay = anchor.subtract(Duration(days: 27 - i)).day;
        final cellFinder = find.byKey(ValueKey('heatmapCell_$i'));
        expect(cellFinder, findsOneWidget);
        expect(
          find.descendant(of: cellFinder, matching: find.text('$expectedDay')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: cellFinder, matching: find.text('—')),
          findsNothing,
        );
      }

      // Index 17 is 2026-11-23 (10 days before 2026-12-03) -> Speaking 'My name is Anna' synced!
      await tester.ensureVisible(find.byKey(const ValueKey('heatmapCell_17')));
      await tester.tap(find.byKey(const ValueKey('heatmapCell_17')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: heatmapCard, matching: find.text('T2, 23/11')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('1 hoạt động · Chưa có dữ liệu thời lượng'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('Chưa đo phút')),
        findsOneWidget,
      );
      expect(find.text('0 bài · Chưa ghi nhận'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'regression Tab 2 CEFR: distinguishes Đang học / Đang xem / Mục tiêu, no duplicate 4/18 bài, curriculum distribution sheet, and suggested lesson Tiếp tục A1 →',
    (tester) async {
      final grammarController = GrammarController(
        repository: _StubProgressGrammarRepository(),
      );
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-cefr-15pt',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'targetCefr': 'B2',
              'days': const <Json>[],
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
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
                  'completedLessonCount': 0,
                  'status': 'UPCOMING',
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
            };
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-cefr-15pt',
        daily: daily,
        grammar: grammarController,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          targetCefr: 'B2',
          learning: learning,
          daily: daily,
          grammarController: grammarController,
        ),
      );

      // Switching to Tab 2 renders enlarged scrollable CEFR roadmap without next-lesson card
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      final roadmapCard = find.byKey(const Key('progressRoadmapCard'));
      final a1Node = find.byKey(const Key('progressMilestone_A1'));
      final a2Node = find.byKey(const Key('progressMilestone_A2'));
      final b2Node = find.byKey(const Key('progressMilestone_B2'));

      expect(
        find.descendant(
          of: roadmapCard,
          matching: find.byKey(const Key('progressRoadmapChartCanvas')),
        ),
        findsOneWidget,
      );

      // 1) No duplicate "4/18 bài" or duplicate "Đang học" pill inside roadmapCard
      expect(
        find.descendant(of: roadmapCard, matching: find.text('4/18 bài')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: roadmapCard, matching: find.text('Đang học')),
        findsOneWidget,
      );

      // 2) Next-lesson card ("Tiếp theo: ..." & "Tiếp tục A1 →") is removed; track scrolls horizontally
      expect(find.byKey(const Key('progressRoadmapSuggestion')), findsNothing);
      expect(find.textContaining('Tiếp theo:'), findsNothing);
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);
      final trackScroll = find.byKey(const Key('progressRoadmapTrackScroll'));
      expect(trackScroll, findsOneWidget);
      expect(tester.getSize(a1Node).height, greaterThanOrEqualTo(96));
      await tester.drag(trackScroll, const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(roadmapCard, findsOneWidget);
      await tester.drag(trackScroll, const Offset(160, 0));
      await tester.pumpAndSettle();

      // 2b) Detail button on A1 uses identical petrolSecondary pill style as A2
      final a1DetailBtn = tester.widget<ProgressActionPillButton>(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      expect(a1DetailBtn.label, 'Xem chi tiết mốc A1 →');
      expect(a1DetailBtn.petrolSecondary, isTrue);

      // 3) Select A2 -> distinguishes all 3 labels simultaneously:
      //    A1 = Đang học, A2 = Đang xem, B2 = Mục tiêu
      await tester.tap(a2Node);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: a1Node, matching: find.text('Đang học')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: a2Node, matching: find.text('Đang xem')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: b2Node, matching: find.text('Mục tiêu')),
        findsOneWidget,
      );
      final a2DetailBtn = tester.widget<ProgressActionPillButton>(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      expect(a2DetailBtn.label, 'Xem chi tiết mốc A2 →');
      expect(a2DetailBtn.petrolSecondary, isTrue);

      // 4) Unified "Xem phân bố A1–C2 →" petrolSecondary button opens sheet A1-C2
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressOpenCurriculumDistBtn')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();
      final distBtnFinder = find.byKey(
        const Key('progressOpenCurriculumDistBtn'),
      );
      expect(distBtnFinder, findsOneWidget);
      final distBtn = tester.widget<ProgressActionPillButton>(distBtnFinder);
      expect(distBtn.label, 'Xem phân bố A1–C2 →');
      expect(distBtn.petrolSecondary, isTrue);
      await tester.tap(distBtnFinder);
      await tester.pumpAndSettle();

      final sheet = find.byKey(
        const Key('progressCurriculumDistributionSheet'),
      );
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Phân bố giáo trình A1–C2'),
        ),
        findsOneWidget,
      );
      for (final lvl in const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
        expect(find.byKey(ValueKey('curriculumDistRow_$lvl')), findsOneWidget);
      }

      await tester.tap(find.byKey(const ValueKey('curriculumDistRow_A2')));
      await tester.pumpAndSettle();
      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.text('Mốc A2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'heatmap displays Đã học 11 ngày · Có dữ liệu 15 ngày unambiguously on partial 28-day window',
    (tester) async {
      final anchor = DateTime(2026, 12, 3);
      final days28 = List<Json>.generate(28, (i) {
        final dt = anchor.subtract(Duration(days: 27 - i));
        final date =
            '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
        if (i < 13) {
          return {
            'date': date,
            'dailyGoalMinutes': 15,
            'activeSeconds': 0,
            'goalMet': false,
            'completedLessonCount': 0,
            'hasActivity': false,
            'timeMeasured': false,
          };
        }
        // Last 15 days measured: 11 studied, 4 no-study
        final studied = i >= 17;
        return {
          'date': date,
          'dailyGoalMinutes': 15,
          'activeSeconds': studied ? 900 : 0,
          'goalMet': studied,
          'completedLessonCount': studied ? 1 : 0,
          'hasActivity': studied,
          'timeMeasured': true,
        };
      });
      final daily =
          DailyLearningController(
              repository: _StubDailyRepository(),
              accountId: 'user-11-15',
              isCurrent: () => true,
            )
            ..progress = {
              'placementCefr': 'A1',
              'today': {
                'date': '2026-12-03',
                'goalMinutes': 15,
                'activeMinutes': 15,
                'activeSeconds': 900,
                'metGoal': true,
                'timeMeasured': true,
              },
              'milestones': [
                {
                  'cefrLevel': 'A1',
                  'totalLessons': 18,
                  'completedLessonCount': 4,
                  'status': 'IN_PROGRESS',
                },
              ],
            }
            ..progressExtended = {'days28': days28};
      final learning = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'user-11-15',
        daily: daily,
      );

      await _pumpApp(
        tester,
        ProgressDashboard(
          model: PreviewModel(),
          level: 'A1',
          learning: learning,
          daily: daily,
        ),
        size: const Size(320, 640),
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('progressHeatmapCard')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.pumpAndSettle();

      final heatmapCard = find.byKey(const Key('progressHeatmapCard'));
      expect(
        find.descendant(
          of: heatmapCard,
          matching: find.text('Đã học 11 ngày · Có dữ liệu 15 ngày'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heatmapCard, matching: find.text('Từ 19/11')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LearningPreview Lộ trình CEFR omits next-lesson card and opens WritingTaskPage via Xem chi tiết mốc A1',
    (tester) async {
      final api = _A1WritingPlanApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressRoadmapSuggestion')), findsNothing);
      expect(find.textContaining('Tiếp theo:'), findsNothing);
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);

      final detailBtn = find.byKey(const Key('progressOpenMilestoneDetail'));
      await tester.ensureVisible(detailBtn);
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterWriting')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('milestoneFilterWriting')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tin nhắn rủ bạn đi uống cà phê'));
      await tester.pumpAndSettle();

      expect(find.byType(WritingTaskPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LearningPreview Lộ trình CEFR with missing suggested writing lesson renders cleanly and opens CefrMilestoneDetailPage',
    (tester) async {
      final api = _A1WritingPlanApi(
        planLessonId: 'uuid-missing-writing-999',
        planTitle: 'Archived custom writing topic not in catalogue',
      );
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progressRoadmapSuggestion')), findsNothing);
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);

      final detailBtn = find.byKey(const Key('progressOpenMilestoneDetail'));
      await tester.ensureVisible(detailBtn);
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.byKey(const Key('cefrMilestoneDetailSheet')), findsOneWidget);
      expect(find.text('Mốc A1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'progress screen animations settle cleanly mid-flight across all 3 tabs, charts, and horizontal fling',
    (tester) async {
      await _pumpApp(
        tester,
        ProgressDashboard(model: PreviewModel()),
        settle: false,
      );
      // Sample mid-flight frame of initial stagger + bar/heatmap entrance
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);
      await tester.pumpAndSettle();

      // Tab 0: toggle 7 ngày qua <-> 28 ngày qua & tap bars + heatmap cells
      await tester.tap(find.byKey(const Key('progressRhythm4w')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressRhythm7d')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('rhythmBar_2')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('heatmapCell_10')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('heatmapCell_10')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('heatmapCell_10')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      // Horizontal fling left: Tab 0 (Nhịp độ) -> Tab 1 (Kỹ năng)
      await tester.fling(
        find.byKey(const Key('progressHeatmapCard')),
        const Offset(-280, 0),
        1200,
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressSkillsCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.byIcon(Icons.radar_rounded),
        ),
        findsOneWidget,
      );

      // Tab 1: Radar vertex/label selection + Vocab expand/collapse + Score Trend + Vocab Donut
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('radarLabel_WRITING')),
        -220,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(find.byKey(const ValueKey('radarLabel_WRITING')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
        200,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(
        find.byKey(const ValueKey('progressSkillRow_VOCABULARY')),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('progressTrendSkill_GRAMMAR')),
        220,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(
        find.byKey(const ValueKey('progressTrendSkill_GRAMMAR')),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('vocabDonut_mastered')),
        240,
        scrollable: _dashboardScrollable(),
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('vocabDonut_mastered')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vocabDonut_mastered')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      // Horizontal fling left: Tab 1 (Kỹ năng) -> Tab 2 (Lộ trình CEFR)
      await tester.fling(
        find.byKey(const Key('progressVocabSrsCard')),
        const Offset(-280, 0),
        1200,
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byIcon(Icons.route_rounded),
        ),
        findsOneWidget,
      );

      // Tab 2: Select different CEFR milestones smoothly
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressMilestone_B2')),
        -220,
        scrollable: _dashboardScrollable(),
      );
      await tester.tap(find.byKey(const Key('progressMilestone_B2')));
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();
      expect(find.text('B2 · Trung cao'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'progress screen respects disableAnimations=true and settles immediately across all 3 tabs',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(loadUiFonts);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(393, 852),
              disableAnimations: true,
            ),
            child: Scaffold(body: ProgressDashboard(model: PreviewModel())),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);

      await tester.tap(find.byKey(const Key('progressTabSkills')));
      await tester.pump();
      expect(find.byKey(const Key('progressSkillsCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressSkillsCard')),
          matching: find.byIcon(Icons.radar_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pump();
      expect(find.byKey(const Key('progressRoadmapCard')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('progressRoadmapCard')),
          matching: find.byIcon(Icons.route_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('progressRoadmapChartCanvas')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sequential CEFR roadmap locks higher milestones, hides % and blocks locked detail items even when stray B2/C2 trials exist',
    (tester) async {
      final api = _A1ReadingC2HistoryApi();
      final session = SessionController(api);
      await tester.runAsync(session.initialize);

      await _pumpApp(tester, LearningPreview(account: session));

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progressTabCefr')));
      await tester.pumpAndSettle();

      // Active A1 shows percentage, while locked A2..C2 show lock icons and NEVER show %
      final a1Node = find.byKey(const Key('progressMilestone_A1'));
      final b2Node = find.byKey(const Key('progressMilestone_B2'));
      final c2Node = find.byKey(const Key('progressMilestone_C2'));
      expect(
        find.descendant(of: a1Node, matching: find.text('6%')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressMilestoneLock_A2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressMilestoneLock_B2')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('progressMilestoneLock_C2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: b2Node, matching: find.textContaining('%')),
        findsNothing,
      );
      expect(
        find.descendant(of: c2Node, matching: find.textContaining('%')),
        findsNothing,
      );

      // Selecting locked C2 via horizontal scroll clamps to 0/4 bài, shows lock notice, hides Tiếp tục C2
      await tester.ensureVisible(c2Node);
      await tester.pumpAndSettle();
      await tester.tap(c2Node);
      await tester.pumpAndSettle();
      expect(find.text('C2 · Thành thạo'), findsOneWidget);
      expect(find.text('Chưa mở khóa'), findsOneWidget);
      expect(find.text('0/4 bài'), findsOneWidget);
      expect(
        find.byKey(const Key('progressLockedMilestoneNotice')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('progressContinueMilestone')), findsNothing);

      // Opening detail sheet for locked C2 shows locked banner & blocks lesson tap with SnackBar
      await tester.ensureVisible(
        find.byKey(const Key('progressOpenMilestoneDetail')),
      );
      await tester.tap(find.byKey(const Key('progressOpenMilestoneDetail')));
      await tester.pumpAndSettle();

      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(find.byKey(const Key('milestoneLockedBanner')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('milestoneFilterReading')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('milestoneFilterReading')));
      await tester.pumpAndSettle();
      final c2LessonTile = find.byKey(const Key('milestoneLesson_r-c2'));
      expect(c2LessonTile, findsOneWidget);
      expect(
        find.descendant(of: c2LessonTile, matching: find.text('Chưa mở khóa')),
        findsOneWidget,
      );

      await tester.tap(c2LessonTile);
      await tester.pumpAndSettle();
      expect(
        find.text('Hoàn thành mốc A1 trước để mở khóa mốc C2.'),
        findsOneWidget,
      );
      expect(find.byType(CefrMilestoneDetailPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switching from another page back to Progress replays entrance animations',
    (tester) async {
      final model = PreviewModel();
      await _pumpApp(tester, LearningPreview(model: model));

      // First visit: Home -> Progress
      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('progressRhythmCard')), findsOneWidget);

      FadeTransition rhythmFade() => tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const Key('progressRhythmCard')),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(rhythmFade().opacity.value, closeTo(1.0, 0.001));

      // Switch to Home, then back to Progress -> entrance animation restarts
      await tester.tap(find.byKey(const Key('previewTab0')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('previewTab4')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(rhythmFade().opacity.value, lessThan(0.95));

      await tester.pumpAndSettle();
      expect(rhythmFade().opacity.value, closeTo(1.0, 0.001));
    },
  );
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
