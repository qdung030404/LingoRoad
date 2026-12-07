import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/learning/learning_catalogue.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/learning/practice_item_card.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_practice_page.dart';
import 'package:mobile/shared/learning_media_image.dart';
import 'package:mobile/shared/practice_level_filter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'PracticeLevelDropdown shows Tất cả, displays counts in menu, selects level, and updates trigger label',
    (tester) async {
      String? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: PracticeLevelDropdown(
                    triggerKey: const ValueKey('test-level-dropdown'),
                    levels: const ['A1', 'A2'],
                    selected: selected,
                    counts: const {'A1': 3, 'A2': 1},
                    totalCount: 4,
                    onSelected: (value) => setState(() => selected = value),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.text('Cấp độ A1'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('test-level-dropdown')));
      await tester.pumpAndSettle();

      expect(find.text('Cấp độ A1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Cấp độ A2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('practice-level-option-A1')),
      );
      await tester.pumpAndSettle();

      expect(selected, 'A1');
      // Menu closed (option row keys gone) and trigger now shows 'Cấp độ A1'
      expect(
        find.byKey(const ValueKey<String>('practice-level-option-ALL')),
        findsNothing,
      );
      expect(find.text('Cấp độ A1'), findsOneWidget);
    },
  );

  testWidgets(
    'PracticeItemCard omits Chưa học when notStarted and renders LearningMediaImage for writing asset',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: PracticeItemCard(
                inkKey: const ValueKey('test-practice-card'),
                title: 'Giới thiệu bản thân với câu lạc bộ',
                description: 'You just joined an English club.',
                imageUrl: 'assets/illustrations/scene-campus-cafe.jpg',
                fallbackIcon: Icons.edit_note_rounded,
                status: PracticeItemStatus.notStarted,
                onTap: () {},
                pills: const [
                  LearningPill('25–40 từ', small: true),
                  LearningPill('A1', small: true),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa học'), findsNothing);
      expect(find.byType(LearningMediaImage), findsOneWidget);
      expect(
        tester.widget<LearningMediaImage>(find.byType(LearningMediaImage)).cacheWidth,
        kPracticeThumbnailCacheWidth,
      );
      expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsOneWidget);
    },
  );

  testWidgets(
    'LearningCatalogue renders 5 listening lessons initially, preserves full CEFR counts, and loads +5 batches on user scroll',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = LearningController(
        repository: _StubLearningRepository(),
        accountId: 'learner-1',
      )..lessons = [
          for (var i = 1; i <= 12; i++)
            LearningLesson({
              'id': 'listen-$i',
              'title': 'Bài nghe số $i',
              'description': 'Mô tả bài nghe $i',
              'kind': 'LISTENING',
              'estimatedMinutes': 5,
              'cefrLevel': i <= 4
                  ? 'A1'
                  : i <= 8
                  ? 'A2'
                  : 'B1',
            }),
        ];
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CustomScrollView(
              cacheExtent: 1200,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: LearningCatalogue(
                    controller: controller,
                    kinds: const ['LISTENING'],
                    asSliver: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Only 5 items exist in the sliver list initially (even inside 1200px cacheExtent)
      expect(find.text('Bài nghe số 1', skipOffstage: false), findsOneWidget);
      expect(find.text('Bài nghe số 5', skipOffstage: false), findsOneWidget);
      expect(find.text('Bài nghe số 6', skipOffstage: false), findsNothing);
      expect(
        find.byKey(
          const ValueKey('practice-catalogue-load-more'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );

      // Full CEFR level counts across all 12 items remain intact in dropdown
      await tester.tap(find.byKey(const ValueKey('practice-level-dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Cấp độ A1'), findsOneWidget);
      expect(find.text('Cấp độ A2'), findsOneWidget);
      expect(find.text('Cấp độ B1'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('practice-level-option-ALL')),
      );
      await tester.pumpAndSettle();

      // User scrolls down -> loads next 5 items (total 10, item 11 still unloaded)
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('Bài nghe số 6', skipOffstage: false), findsOneWidget);
      expect(find.text('Bài nghe số 10', skipOffstage: false), findsOneWidget);
      expect(find.text('Bài nghe số 11', skipOffstage: false), findsNothing);

      // User scrolls further -> loads remaining 2 items (11 & 12) and hides load-more
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(find.text('Bài nghe số 12', skipOffstage: false), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey('practice-catalogue-load-more'),
          skipOffstage: false,
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'WritingPracticeSection(asSliver: true) renders 5 prompts initially, loads +5 on scroll, and reuses session cachedItems without refetching',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final model = PreviewModel();
      await model.ensureRestored();
      final service = _CountingWritingService();
      List<WritingPracticeItem>? sessionCache;

      Widget buildHost({required Key sectionKey}) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: CustomScrollView(
            cacheExtent: 1200,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: WritingPracticeSection(
                  key: sectionKey,
                  model: model,
                  evaluationService: service,
                  cachedItems: sessionCache,
                  onItemsLoaded: (items) => sessionCache = items,
                  asSliver: true,
                ),
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(buildHost(sectionKey: const ValueKey('mount-1')));
      await tester.pumpAndSettle();

      expect(service.fetchCalls, 1);
      expect(sessionCache, isNotNull);

      final sixthTitle = WritingPracticeItem.defaultItems[5].displayTitle;
      final eleventhTitle = WritingPracticeItem.defaultItems[10].displayTitle;
      expect(
        find.byType(PracticeItemCard, skipOffstage: false),
        findsNWidgets(kPracticePageSize),
      );
      expect(find.text(sixthTitle, skipOffstage: false), findsNothing);

      // Scroll down -> expands from 5 to 10 items
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -550));
      await tester.pumpAndSettle();
      expect(find.text(sixthTitle, skipOffstage: false), findsOneWidget);
      expect(find.text(eleventhTitle, skipOffstage: false), findsNothing);

      // Remount with sessionCache (simulating switching Nghe -> Viết) -> instant render, 0 extra network calls
      await tester.pumpWidget(buildHost(sectionKey: const ValueKey('mount-2')));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(service.fetchCalls, 1);
      expect(
        find.byType(PracticeItemCard, skipOffstage: false),
        findsNWidgets(kPracticePageSize),
      );
    },
  );
}

class _CountingWritingService extends WritingEvaluationService {
  int fetchCalls = 0;

  @override
  Future<List<WritingPracticeItem>> fetchWritingItems({
    String? cefrLevel,
  }) async {
    fetchCalls++;
    return const <WritingPracticeItem>[];
  }
}

class _StubLearningRepository implements LearningRepository {
  @override
  Future<Json> catalogue() async => {'items': const <Json>[]};

  @override
  Future<Json> lesson(String lessonId) => throw UnimplementedError();

  @override
  Future<Json> summary() async => const <String, dynamic>{};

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
  Future<void> cancel(String id) => throw UnimplementedError();

  @override
  Future<Json> explainAnswer(String id, String questionId) =>
      throw UnimplementedError();

  @override
  Future<Json> history({String? cursor, String? kind}) async =>
      const <String, dynamic>{'items': <Json>[]};

  @override
  Future<void> hideHistory(String id) async {}

  @override
  Future<void> hideHistoryBatch(List<String> ids) async {}

  @override
  String audioUrl(String path) => path;
}
