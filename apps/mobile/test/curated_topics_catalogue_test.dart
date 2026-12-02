import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/vocabulary/curated_topic_detail_page.dart';
import 'package:mobile/shared/learning_detail_header.dart';
import 'package:mobile/features/vocabulary/curated_topics_widgets.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_pending_store.dart';
import 'package:mobile/features/vocabulary/vocabulary_pages.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_word_card.dart';
import 'package:mobile/features/vocabulary/word_collection_widgets.dart';
import 'test_helpers.dart';

class _CuratedTopicsApi extends FakeApi {
  _CuratedTopicsApi() : super(signedIn: true);

  final List<Map<String, Object?>> decks = <Map<String, Object?>>[
    <String, Object?>{
      'id': 'deck-travel',
      'name': 'Chuyến đi của tôi',
      'totalWords': 20,
      'rememberedWords': 5,
      'needsReviewWords': 15,
    },
    <String, Object?>{'id': 'deck-other', 'name': 'Family', 'totalWords': 2},
  ];
  final Map<String, String> saved = {'topic-travel': 'deck-travel'};

  final List<Map<String, Object?>> topics = <Map<String, Object?>>[
    <String, Object?>{
      'id': 'topic-travel',
      'slug': 'travel',
      'titleVi': 'Du lịch & Lữ hành',
      'titleEn': 'Travel & Tourism',
      'description': 'Từ vựng du lịch',
      'totalWords': 20,
    },
    <String, Object?>{
      'id': 'topic-technology',
      'slug': 'technology',
      'titleVi': 'Công nghệ & Máy tính',
      'titleEn': 'Technology & Computing',
      'description': 'Từ vựng công nghệ',
      'totalWords': 20,
    },
    <String, Object?>{
      'slug': 'business',
      'titleVi': 'Kinh doanh & Tài chính',
      'titleEn': 'Business & Finance',
      'description': 'Từ vựng kinh doanh',
      'totalWords': 20,
    },
    <String, Object?>{
      'slug': 'food',
      'titleVi': 'Ẩm thực & Ăn uống',
      'titleEn': 'Food & Dining',
      'description': 'Từ vựng ẩm thực',
      'totalWords': 20,
    },
    <String, Object?>{
      'slug': 'health',
      'titleVi': 'Sức khỏe & Y tế',
      'titleEn': 'Health & Medicine',
      'description': 'Từ vựng sức khỏe',
      'totalWords': 20,
    },
    <String, Object?>{
      'slug': 'work',
      'titleVi': 'Công việc & Sự nghiệp',
      'titleEn': 'Jobs & Career',
      'description': 'Từ vựng nghề nghiệp',
      'totalWords': 20,
    },
  ];

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    if (path == '/vocabulary/summary') {
      return <String, Object?>{
        'totals': <String, Object?>{'totalWords': 20, 'rememberedWords': 5},
        'decks': decks.take(2).toList(),
        'curatedDecks': Map<String, String>.of(saved),
      };
    }
    if (method == 'GET' && Uri.parse(path).path == '/vocabulary/decks') {
      return {'items': List.of(decks), 'nextCursor': null};
    }
    if (path == '/vocabulary/curated-topics') {
      return <String, Object?>{'topics': topics};
    }
    if (method == 'GET' &&
        path.startsWith('/vocabulary/curated-topics/technology/words')) {
      return <String, Object?>{
        'items': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'w-alg',
            'word': 'algorithm',
            'phonetic': '/ˈæl.ɡə.rɪ.ðəm/',
            'partOfSpeech': 'Danh từ',
            'meaningVi': 'Thuật toán xử lý dữ liệu.',
            'exampleEn': 'Every search engine runs an algorithm.',
            'exampleVi': 'Mỗi công cụ tìm kiếm đều chạy một thuật toán.',
            'audioUrl': 'https://example.com/algorithm.mp3',
          },
          <String, Object?>{
            'id': 'w-cmp',
            'word': 'compute',
            'phonetic': '/kəmˈpjuːt/',
            'partOfSpeech': 'Động từ',
            'meaningVi': 'Tính toán bằng máy tính.',
            'exampleEn': '',
            'exampleVi': '',
            'audioUrl': 'https://example.com/compute.mp3',
          },
          <String, Object?>{
            'id': 'w-dig',
            'word': 'digital',
            'phonetic': '/ˈdɪdʒ.ɪ.təl/',
            'partOfSpeech': 'Tính từ',
            'meaningVi': 'Thuộc về kỹ thuật số.',
            'exampleEn': 'digital transformation',
            'exampleVi': 'chuyển đổi số',
            'audioUrl': 'https://example.com/digital.mp3',
          },
        ],
      };
    }
    if (method == 'POST' &&
        path == '/vocabulary/curated-topics/technology/clone') {
      saved['topic-technology'] = 'deck-technology';
      decks.add(<String, Object?>{
        'id': 'deck-technology',
        'name': 'Công nghệ & Máy tính',
        'totalWords': 20,
        'needsReviewWords': 20,
      });
      return <String, Object?>{
        'deckId': 'deck-technology',
        'deckName': 'Công nghệ & Máy tính',
        'importedWordsCount': 20,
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

class _InMemoryPendingStore extends VocabularyPendingStore {
  _InMemoryPendingStore() : super('user-curated');

  final Map<String, Json> _data = <String, Json>{};

  @override
  Future<Json?> read(String name) async => _data[name];

  @override
  Future<void> write(String name, Json? value) async {
    if (value == null) {
      _data.remove(name);
    } else {
      _data[name] = value;
    }
  }
}

void main() {
  testWidgets(
    'renders all curated topics in 2-column grid, searches with reset, and clones to Mở bộ từ with >=44px target',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _CuratedTopicsApi api = _CuratedTopicsApi();
      final VocabularyController ctrl = VocabularyController(
        repository: ApiVocabularyRepository(api),
        accountId: 'user-curated',
        isCurrent: () => true,
        store: _InMemoryPendingStore(),
      );
      addTearDown(ctrl.dispose);
      await ctrl.refresh();

      String? openedDeckId;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CuratedTopicsCatalogue(
                controller: ctrl,
                onOpenDeck: (String id) => openedDeckId = id,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shows heading + count note, NO 'Hiện thêm', ALL 6 topics visible.
      expect(find.text('Chủ đề từ vựng'), findsOneWidget);
      expect(find.text('6 chủ đề'), findsOneWidget);
      expect(find.textContaining('Hiện thêm'), findsNothing);
      expect(find.text('Du lịch & Lữ hành'), findsOneWidget);
      expect(find.text('Công việc & Sự nghiệp'), findsOneWidget);

      // Separated bottom action buttons meet >= 44px touch height.
      final Rect saveRect = tester.getRect(
        find.byKey(const ValueKey<String>('vocab-action-technology')),
      );
      expect(saveRect.height, greaterThanOrEqualTo(44));

      // Pre-cloned card shows saved bookmark icon (without 'Mở bộ từ' text) and tapping opens deck directly.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('vocab-action-travel')),
          matching: find.byIcon(Icons.bookmark_added_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('vocab-action-travel')),
          matching: find.text('Mở bộ từ'),
        ),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('vocab-action-travel')),
      );
      await tester.pumpAndSettle();
      expect(openedDeckId, 'deck-travel');

      // Clones 'technology' -> switches footer icon to saved bookmark cleanly.
      await tester.tap(
        find.byKey(const ValueKey<String>('vocab-action-technology')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('vocab-action-technology')),
          matching: find.byIcon(Icons.bookmark_added_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('vocab-action-technology')),
          matching: find.text('Mở bộ từ'),
        ),
        findsNothing,
      );
      final Finder toast = find.text('Đã lưu 20 từ');
      expect(toast, findsOneWidget);
      expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isFalse);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(toast, findsNothing);

      // Search toggle reveals box, filters (accent-insensitive), shows empty state, clears on close.
      await tester.tap(
        find.byKey(const ValueKey<String>('vocab-search-toggle')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('vocab-search-input')),
        'cong nghe',
      );
      await tester.pumpAndSettle();
      expect(find.text('1/6 chủ đề khớp'), findsOneWidget);
      expect(find.text('Du lịch & Lữ hành'), findsNothing);
      expect(find.text('Công nghệ & Máy tính'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('vocab-search-input')),
        'xyznomatch',
      );
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy chủ đề từ vựng'), findsOneWidget);

      // Closing search toggle clears query automatically.
      await tester.tap(
        find.byKey(const ValueKey<String>('vocab-search-toggle')),
      );
      await tester.pumpAndSettle();
      expect(find.text('6 chủ đề'), findsOneWidget);
      expect(find.text('Du lịch & Lữ hành'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('refreshes the retained My Words tab after saving a topic', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = _CuratedTopicsApi();
    final ctrl = VocabularyController(
      repository: ApiVocabularyRepository(api),
      accountId: 'user-curated',
      isCurrent: () => true,
      store: _InMemoryPendingStore(),
    );
    addTearDown(ctrl.dispose);
    await ctrl.refresh();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.25)),
          child: child!,
        ),
        home: Scaffold(body: VocabularyWordsTab(controller: ctrl)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Công nghệ & Máy tính'), findsNothing);
    expect(find.text('Đã nhớ 5/20'), findsOneWidget);
    expect(find.text('15 cần ôn'), findsOneWidget);

    await ctrl.cloneCuratedTopic('technology', topicId: 'topic-technology');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Công nghệ & Máy tính'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Công nghệ & Máy tính'), findsOneWidget);
    expect(ctrl.getClonedDeckId('topic-technology'), 'deck-technology');
    final tile = tester.widget<WordCollectionTile>(
      find.byKey(const Key('vocabulary-deck-deck-technology')),
    );
    expect(tile.cover, 'assets/vocabulary/photos/cover-technology.webp');
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders cleanly at 320px narrow width with zero overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final _CuratedTopicsApi api = _CuratedTopicsApi();
    final VocabularyController ctrl = VocabularyController(
      repository: ApiVocabularyRepository(api),
      accountId: 'user-curated',
      isCurrent: () => true,
      store: _InMemoryPendingStore(),
    );
    addTearDown(ctrl.dispose);
    await ctrl.refresh();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(10),
            child: CuratedTopicsCatalogue(controller: ctrl),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Công nghệ & Máy tính'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CuratedTopicDetailPage renders hero gradient, single-row POS bar, hide-meanings peek, classic image cards, opaque scrolled AppBar, and clones topic',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _CuratedTopicsApi api = _CuratedTopicsApi();
      final VocabularyController ctrl = VocabularyController(
        repository: ApiVocabularyRepository(api),
        accountId: 'user-curated',
        isCurrent: () => true,
        store: _InMemoryPendingStore(),
      );
      addTearDown(ctrl.dispose);
      await ctrl.refresh();

      String? openedDeckId;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: CuratedTopicDetailPage(
            controller: ctrl,
            topic: api.topics[1],
            onOpenDeck: (String id) => openedDeckId = id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hero & classic VocabularyWordCard content present
      expect(find.text('Công nghệ & Máy tính'), findsOneWidget);
      final Finder topBar = find.byType(LearningDetailTopBar);
      final double navSize = tester
          .widget<Text>(find.text('Chi tiết từ vựng'))
          .style!
          .fontSize!;
      expect(
        navSize,
        greaterThanOrEqualTo(
          tester.widget<Text>(find.text('algorithm')).style!.fontSize!,
        ),
      );
      expect(
        tester.widget<Text>(find.text('Công nghệ & Máy tính')).style!.fontSize,
        greaterThan(navSize),
      );
      expect(find.text('Technology & Computing'), findsOneWidget);
      expect(find.text('3 từ vựng'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('topic-reset-filters')),
        findsNothing,
      );
      expect(find.byType(VocabularyWordCard), findsAtLeastNWidgets(1));
      expect(find.textContaining('Thuật toán xử lý dữ liệu.'), findsOneWidget);

      // Single-row POS segmented tabs share identical vertical row Y
      final double allY = tester
          .getRect(find.byKey(const ValueKey<String>('topic-pos-ALL')))
          .top;
      final double nounY = tester
          .getRect(find.byKey(const ValueKey<String>('topic-pos-Danh từ')))
          .top;
      final double verbY = tester
          .getRect(find.byKey(const ValueKey<String>('topic-pos-Động từ')))
          .top;
      final double adjY = tester
          .getRect(find.byKey(const ValueKey<String>('topic-pos-Tính từ')))
          .top;
      expect(nounY, allY);
      expect(verbY, allY);
      expect(adjY, allY);

      // Filter by POS -> narrows strictly to 'digital' without reset filter button
      await tester.tap(find.byKey(const ValueKey<String>('topic-pos-Tính từ')));
      await tester.pumpAndSettle();
      expect(find.text('Hiển thị 1 / 3 từ'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('topic-reset-filters')),
        findsNothing,
      );
      expect(find.text('digital'), findsOneWidget);
      expect(find.text('algorithm'), findsNothing);

      // Select 'Tất cả' -> restores all 3
      await tester.tap(find.byKey(const ValueKey<String>('topic-pos-ALL')));
      await tester.pumpAndSettle();

      // Search & clear
      await tester.enterText(
        find.byKey(const ValueKey<String>('curated-topic-search')),
        'algorithm',
      );
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(VocabularyWordCard),
          matching: find.text('algorithm'),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('curated-topic-search-clear')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('topic-reset-filters')),
        findsNothing,
      );
      expect(find.byType(VocabularyWordCard), findsAtLeastNWidgets(1));

      // Toggle 'Ẩn nghĩa' self-check mode & reveal card
      await tester.tap(
        find.byKey(const ValueKey<String>('topic-hide-meanings-toggle')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chạm để xem nghĩa tiếng Việt'), findsWidgets);
      await tester.tap(find.text('Chạm để xem nghĩa tiếng Việt').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Thuật toán xử lý dữ liệu.'), findsOneWidget);

      // Scroll down -> pinned top bar becomes opaque white with topic title
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final DecoratedBox topBarBox = tester.widget<DecoratedBox>(
        find.descendant(of: topBar, matching: find.byType(DecoratedBox)).first,
      );
      final BoxDecoration topDecoration = topBarBox.decoration as BoxDecoration;
      expect(topDecoration.color, AppColors.surfaceLight);
      expect(
        find.descendant(
          of: topBar,
          matching: find.text('Công nghệ & Máy tính'),
        ),
        findsOneWidget,
      );

      // A saved topic opens the existing deck directly.
      await tester.tap(
        find.byKey(const ValueKey<String>('topic-save-to-library')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Đã lưu vào Từ của tôi'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('topic-study-now')),
        findsOneWidget,
      );
      expect(find.text('Mở bộ từ đã lưu'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('topic-study-now')));
      await tester.pump();
      expect(openedDeckId, 'deck-technology');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CuratedTopicDetailPage renders cleanly at 320px narrow width with single-row POS bar and zero overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _CuratedTopicsApi api = _CuratedTopicsApi();
      final VocabularyController ctrl = VocabularyController(
        repository: ApiVocabularyRepository(api),
        accountId: 'user-curated',
        isCurrent: () => true,
        store: _InMemoryPendingStore(),
      );
      addTearDown(ctrl.dispose);
      await ctrl.refresh();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: CuratedTopicDetailPage(controller: ctrl, topic: api.topics[1]),
        ),
      );
      await tester.pumpAndSettle();

      final double allY = tester
          .getRect(find.byKey(const ValueKey<String>('topic-pos-ALL')))
          .top;
      final Rect adjRect = tester.getRect(
        find.byKey(const ValueKey<String>('topic-pos-Tính từ')),
      );
      expect(adjRect.top, allY);
      expect(adjRect.right, lessThanOrEqualTo(320));
      expect(find.byType(VocabularyWordCard), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
