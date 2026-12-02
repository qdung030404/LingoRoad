import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/vocabulary/curated_topic_detail_widgets.dart';
import 'package:mobile/features/vocabulary/lesson_vocabulary_section.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_deck_detail_widgets.dart';
import 'package:mobile/features/vocabulary/vocabulary_models.dart';
import 'package:mobile/features/vocabulary/vocabulary_pages.dart';
import 'package:mobile/features/vocabulary/vocabulary_word_card.dart';
import 'package:mobile/features/vocabulary/word_collection_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'vocabulary_controller_test.dart' show FakeVocabularyRepository, summary;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final String channel in const <String>[
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channel),
        (_) async => null,
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall call) async {
        if (call.method == 'create') {
          final Object? playerId = (call.arguments as Map<dynamic, dynamic>)['playerId'];
          messenger.setMockMethodCallHandler(
            MethodChannel('xyz.luan/audioplayers/events/$playerId'),
            (_) async => null,
          );
        }
        return null;
      },
    );
  });

  VocabularyController buildController({
    required String deckName,
    required List<Json> words,
    String? activeAttemptId,
  }) {
    final int remembered = words
        .where((Json w) => w['learningState'] == 'REMEMBERED')
        .length;
    final Json deckJson = <String, Object?>{
      'id': 'deck-1',
      'name': deckName,
      'version': 1,
      'totalWords': words.length,
      'rememberedWords': remembered,
      'needsReviewWords': words.length - remembered,
      'activeAttemptId': activeAttemptId,
    };

    final FakeVocabularyRepository repo = FakeVocabularyRepository((
      String method,
      String path,
      Json? body,
    ) async {
      if (path == '/vocabulary/summary') return summary();
      if (path == '/vocabulary/curated-topics') {
        return <String, Object?>{
          'topics': <Json>[
            <String, Object?>{
              'id': 'topic-travel',
              'slug': 'travel',
              'titleVi': 'Du lịch & Lữ hành',
              'titleEn': 'Travel & Tourism',
              'totalWords': 20,
            },
          ],
        };
      }
      if (path == '/vocabulary/decks/deck-1') {
        return <String, Object?>{'deck': deckJson};
      }
      if (path.startsWith('/vocabulary/decks/deck-1/words')) {
        final Uri uri = Uri.parse(path);
        final String q =
            (uri.queryParameters['query'] ?? '').trim().toLowerCase();
        final List<Json> items = q.isEmpty
            ? words
            : words.where((Json w) {
                final String en = (w['english'] as String? ?? '').toLowerCase();
                final String vi = (w['meaning'] as String? ?? '').toLowerCase();
                return en.contains(q) || vi.contains(q);
              }).toList();
        return <String, Object?>{'items': items, 'nextCursor': null};
      }
      return <String, Object?>{};
    });

    return VocabularyController(
      repository: repo,
      accountId: 'user-1',
      isCurrent: () => true,
    );
  }

  Future<void> mountDeckPage(
    WidgetTester tester,
    VocabularyController controller, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        key: ObjectKey(controller),
        theme: AppTheme.lightTheme,
        home: Navigator(
          key: ValueKey<int>(controller.hashCode),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) =>
                VocabularyDeckPage(controller: controller, deckId: 'deck-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Curated deck photo resolution helpers', () {
    test('matches canonical curated topic title even without loaded cache', () {
      final CuratedDeckMatch? match = resolveCuratedDeckMatch(
        'Du lịch & Lữ hành',
        const <Map<String, dynamic>>[],
      );
      expect(match, isNotNull);
      expect(match!.slug, 'travel');
      expect(match.titleEn, 'Travel & Tourism');
      expect(match.imageUrl, startsWith('assets/'));
    });

    test('resolves bundled offline photo for cloned curated word', () {
      final CuratedDeckMatch? match = resolveCuratedDeckMatch(
        'Du lịch & Lữ hành',
        const <Map<String, dynamic>>[],
      );
      final VocabularyWord luggage = VocabularyWord(<String, dynamic>{
        'id': 'w1',
        'english': 'luggage',
        'meaning': 'hành lý',
      });
      final VocabularyWord customWord = VocabularyWord(<String, dynamic>{
        'id': 'w2',
        'english': 'customword',
        'meaning': 'từ riêng',
        'imageUrl': 'https://cdn.example.com/photo.jpg',
      });

      final String? luggageUrl = resolveDeckWordImageUrl(luggage, match);
      if (luggageUrl != null) {
        expect(luggageUrl, startsWith('assets/'));
      }
      final VocabularyWord listeningWord = VocabularyWord(<String, dynamic>{
        'id': 'w-ready',
        'english': 'ready',
        'meaning': 'sẵn sàng, xong',
      });
      expect(
        resolveDeckWordImageUrl(listeningWord, null),
        'assets/illustrations/vocab-ready.jpg',
      );
      expect(
        resolveDeckWordImageUrl(customWord, null),
        'https://cdn.example.com/photo.jpg',
      );
    });
  });

  group('VocabularyDeckPage redesign', () {
    final List<Json> sampleWords = <Json>[
      <String, Object?>{
        'id': 'w-walk',
        'english': 'walk',
        'meaning': 'Sự đi bộ; sự bước.',
        'phonetic': '/ˈwɔːk/',
        'partOfSpeech': 'noun',
        'example': 'to come at a walk',
        'learningState': 'NEEDS_REVIEW',
      },
      <String, Object?>{
        'id': 'w-passport',
        'english': 'passport',
        'meaning': 'Hộ chiếu',
        'phonetic': '/ˈpɑːspɔːt/',
        'partOfSpeech': 'noun',
        'example': 'Keep your passport safe.',
        'learningState': 'REMEMBERED',
      },
    ];

    testWidgets(
      'renders hero progress, status filters, peek toggle and preserves keys',
      (WidgetTester tester) async {
        final VocabularyController controller = buildController(
          deckName: 'Du lịch & Lữ hành',
          words: sampleWords,
        );
        await mountDeckPage(tester, controller);

        expect(find.text('Travel & Tourism'), findsOneWidget);
        expect(find.text('Du lịch & Lữ hành'), findsWidgets);
        expect(find.text('1/2 đã nhớ · 50%'), findsOneWidget);
        expect(find.text('2 từ · 1 đã nhớ'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('deck-reset-filters')),
          findsNothing,
        );

        expect(find.byKey(const Key('vocabularyDeckMenu')), findsOneWidget);
        expect(find.byKey(const Key('vocabularyAddWord')), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const Key('vocabularyAddWord'))).top,
          tester
              .getRect(
                find.byKey(const ValueKey<String>('deck-hide-meanings-toggle')),
              )
              .top,
        );
        expect(find.byKey(const Key('vocabularyStartReview')), findsOneWidget);
        expect(find.text('Luyện tập'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('vocabulary-word-menu-w-walk')),
          findsOneWidget,
        );

        // Filter to REMEMBERED
        await tester.tap(
          find.byKey(const ValueKey<String>('deck-status-REMEMBERED')),
        );
        await tester.pumpAndSettle();
        expect(find.text('passport'), findsOneWidget);
        expect(find.text('walk'), findsNothing);
        expect(find.text('Hiển thị 1 / 2 từ'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('deck-reset-filters')),
          findsNothing,
        );

        // Select 'Tất cả' tab -> restores both words
        await tester.tap(
          find.byKey(const ValueKey<String>('deck-status-ALL')),
        );
        await tester.pumpAndSettle();
        expect(find.text('walk'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('deck-reset-filters')),
          findsNothing,
        );
        await tester.scrollUntilVisible(
          find.text('passport'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('passport'), findsOneWidget);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
        await tester.pumpAndSettle();

        // Toggle "Ẩn nghĩa" hides definition until card peek is tapped
        await tester.tap(
          find.byKey(const ValueKey<String>('deck-hide-meanings-toggle')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Sự đi bộ'), findsNothing);

        final Finder revealFinder = find.textContaining('Chạm để xem nghĩa');
        if (revealFinder.evaluate().isNotEmpty) {
          await tester.tap(revealFinder.first);
          await tester.pumpAndSettle();
          expect(find.textContaining('Sự đi bộ'), findsOneWidget);
        }

        // Open deck menu preserves all three management options
        await tester.tap(find.byKey(const Key('vocabularyDeckMenu')));
        await tester.pumpAndSettle();
        expect(find.text('Đổi tên bộ từ'), findsOneWidget);
        expect(find.text('Lịch sử ôn từ'), findsOneWidget);
        expect(find.text('Xóa bộ từ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'custom deck transitions top bar on scroll and avoids overflow at 320px',
      (WidgetTester tester) async {
        final VocabularyController controller = buildController(
          deckName: 'IELTS Writing Academic',
          words: sampleWords,
          activeAttemptId: 'attempt-99',
        );
        await mountDeckPage(
          tester,
          controller,
          size: const Size(320, 568),
        );

        expect(find.text('Bộ từ cá nhân'), findsOneWidget);
        expect(find.text('Tiếp tục học'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(CustomScrollView), const Offset(0, -160));
        await tester.pumpAndSettle();

        expect(find.text('IELTS Writing Academic'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'empty deck renders empty state card and search miss reset works cleanly',
      (WidgetTester tester) async {
        final VocabularyController emptyController = buildController(
          deckName: 'Bộ từ mới',
          words: const <Json>[],
        );
        await mountDeckPage(tester, emptyController);
        expect(find.text('Bộ từ chưa có từ vựng nào'), findsOneWidget);
        expect(find.text('Thêm từ đầu tiên'), findsOneWidget);
        expect(find.text('Tất cả'), findsOneWidget);
        expect(find.text('Cần ôn'), findsOneWidget);
        expect(find.text('Đã nhớ'), findsOneWidget);
        expect(
          tester.widget<GestureDetector>(
            find.byKey(const ValueKey<String>('deck-status-REMEMBERED')),
          ).onTap,
          isNull,
        );
        expect(
          tester.widget<InkWell>(
            find.byKey(const ValueKey<String>('deck-hide-meanings-toggle')),
          ).onTap,
          isNull,
        );
        expect(
          tester.getRect(find.byType(CuratedTopicHeroBackdrop)).bottom,
          tester.getRect(find.byType(CuratedTopicControlCard)).bottom,
        );

        final VocabularyController nonEmptyController = buildController(
          deckName: 'Từ vựng công nghệ',
          words: sampleWords,
        );
        await mountDeckPage(tester, nonEmptyController);
        await tester.enterText(
          find.byKey(const ValueKey<String>('vocabulary-deck-search')),
          'zzzznotfound',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Không tìm thấy từ phù hợp'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('vocabulary-deck-search-clear')),
        );
        await tester.pumpAndSettle();
        expect(find.text('walk'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WordCollectionHeader styles add deck button with white background and dark icon matching history button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: WordCollectionHeader(
                addKey: const Key('vocabularyAddDeck'),
                onAdd: () {},
                onHistory: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final IconButton historyBtn = tester.widget<IconButton>(
          find.byKey(const Key('vocabularyHistory')),
        );
        final IconButton addBtn = tester.widget<IconButton>(
          find.byKey(const Key('vocabularyAddDeck')),
        );
        expect(
          addBtn.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.surfaceLight,
        );
        expect(
          addBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
          AppColors.grey900,
        );
        expect(
          addBtn.style?.backgroundColor?.resolve(<WidgetState>{}),
          historyBtn.style?.backgroundColor?.resolve(<WidgetState>{}),
        );
        expect(
          addBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
          historyBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
        );
      },
    );

    testWidgets(
      'LessonVocabularySection forwards imageUrl and partOfSpeech when saving listening words',
      (WidgetTester tester) async {
        Json? postedBody;
        final FakeVocabularyRepository repo = FakeVocabularyRepository((
          String method,
          String path,
          Json? body,
        ) async {
          if (path == '/vocabulary/summary') return summary();
          if (path == '/vocabulary/lesson-words/listening') {
            if (method == 'GET') {
              return <String, Object?>{'deck': null, 'items': <Json>[]};
            }
            if (method == 'POST') {
              postedBody = body;
              return <String, Object?>{
                'deck': <String, Object?>{
                  'id': 'deck-listening',
                  'name': 'Từ vựng Bài nghe',
                  'version': 1,
                  'totalWords': 1,
                  'rememberedWords': 0,
                  'needsReviewWords': 1,
                },
                'word': <String, Object?>{
                  'id': 'w-ready',
                  'english': 'ready',
                  'meaning': 'sẵn sàng, xong',
                  'imageUrl': '/media/learning/v1/images/vocab-ready.jpg',
                },
                'alreadyExisted': false,
              };
            }
          }
          return <String, Object?>{};
        });
        final VocabularyController controller = VocabularyController(
          repository: repo,
          accountId: 'user-1',
          isCurrent: () => true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: LessonVocabularySection(
                  source: 'listening',
                  controller: controller,
                  items: const <Json>[
                    <String, Object?>{
                      'id': 'ready',
                      'word': 'ready',
                      'phonetic': '/ˈredi/',
                      'partOfSpeech': 'adj',
                      'meaning': 'sẵn sàng, xong',
                      'example': 'Your room is ready.',
                      'translation': 'Phòng của bạn đã sẵn sàng.',
                      'imageUrl': '/media/learning/v1/images/vocab-ready.jpg',
                    },
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('reading-save-word-ready')),
        );
        await tester.pumpAndSettle();

        expect(postedBody, isNotNull);
        expect(
          postedBody?['imageUrl'],
          '/media/learning/v1/images/vocab-ready.jpg',
        );
        expect(postedBody?['partOfSpeech'], 'adj');
      },
    );

    testWidgets(
      'VocabularyWordCard renders compact layout without placeholder banner when imageUrl is missing',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    VocabularyWordCard(
                      key: const ValueKey<String>('card-no-image'),
                      english: 'paraphrase',
                      phonetic: '/ˈpærəfreɪz/',
                      meaning: 'diễn giải lại bằng lời của mình',
                      example: 'Readers learn faster when they paraphrase.',
                      learningState: 'NEEDS_REVIEW',
                      onPlayAudio: () {},
                      topAction: const SizedBox(
                        key: ValueKey<String>('no-image-action'),
                        width: 36,
                        height: 36,
                      ),
                    ),
                    const SizedBox(height: 12),
                    VocabularyWordCard(
                      key: const ValueKey<String>('card-with-image'),
                      english: 'ready',
                      meaning: 'sẵn sàng, xong',
                      imageUrl: '/media/learning/v1/images/vocab-ready.jpg',
                      learningState: 'NEEDS_REVIEW',
                      onPlayAudio: () {},
                      topAction: const SizedBox(
                        key: ValueKey<String>('with-image-action'),
                        width: 36,
                        height: 36,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('no-image-action')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('card-no-image')),
            matching: find.byType(ClipRRect),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('card-with-image')),
            matching: find.byType(Image),
          ),
          findsOneWidget,
        );

        final Size compactSize = tester.getSize(
          find.byKey(const ValueKey<String>('card-no-image')),
        );
        final Size imagedSize = tester.getSize(
          find.byKey(const ValueKey<String>('card-with-image')),
        );
        expect(compactSize.height, lessThan(imagedSize.height - 100));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
