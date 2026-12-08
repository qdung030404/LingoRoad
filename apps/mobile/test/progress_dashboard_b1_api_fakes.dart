part of 'progress_dashboard_test.dart';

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
