import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/grammar/grammar_controller.dart';
import 'package:mobile/features/grammar/grammar_detail_widgets.dart';
import 'package:mobile/shared/learning_detail_header.dart';
import 'package:mobile/features/grammar/grammar_repository.dart';
import 'package:mobile/features/grammar/grammar_topic_detail_page.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_repository.dart';

class _DetailLearningRepository implements LearningRepository {
  @override
  Future<Json> catalogue() async => <String, Object?>{'items': <Object?>[]};
  @override
  Future<Json> lesson(String lessonId) => throw UnimplementedError();
  @override
  Future<Json> summary() async => <String, Object?>{};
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
  Future<Json> history({String? cursor, String? kind}) async =>
      <String, Object?>{'items': <Object?>[]};
  @override
  String audioUrl(String path) => path;
}

class _DetailGrammarRepository extends GrammarRepository {
  _DetailGrammarRepository({this.lessonState = 'COMPLETED'});

  final String lessonState;

  @override
  Future<List<GrammarLevelSummary>> fetchLevels() async =>
      const <GrammarLevelSummary>[
        GrammarLevelSummary(
          cefrLevel: 'A1',
          topicCount: 1,
          lessonCount: 1,
          completedCount: 1,
        ),
        GrammarLevelSummary(
          cefrLevel: 'B2',
          topicCount: 1,
          lessonCount: 1,
          completedCount: 0,
        ),
        GrammarLevelSummary(
          cefrLevel: 'C1',
          topicCount: 1,
          lessonCount: 1,
          completedCount: 0,
        ),
        GrammarLevelSummary(
          cefrLevel: 'C2',
          topicCount: 1,
          lessonCount: 1,
          completedCount: 0,
        ),
      ];

  @override
  Future<List<GrammarTreeNode>> fetchTree() async => const <GrammarTreeNode>[
    GrammarTreeNode(
      id: 'grp-discourse',
      code: 'grammar.discourse_emphasis',
      parentCode: 'grammar',
      cefrLevel: 'C1',
      isLeaf: false,
      titleEn: 'Academic Syntax',
      titleVi: 'Cú pháp Học thuật & Đảo ngữ',
      summaryVi: 'Đảo ngữ và tu từ',
      orderIndex: 90,
      prerequisiteCodes: <String>[],
      lessonCount: 2,
      learnerStatus: null,
      children: <GrammarTreeNode>[
        GrammarTreeNode(
          id: 'leaf-cond3',
          code: 'grammar.conditionals.third',
          parentCode: 'grammar.discourse_emphasis',
          cefrLevel: 'B2',
          isLeaf: true,
          titleEn: 'Third Conditional',
          titleVi: 'Câu Điều kiện Loại 3',
          summaryVi: 'Giả định quá khứ',
          orderIndex: 704,
          prerequisiteCodes: <String>[],
          lessonCount: 1,
          learnerStatus: 'AVAILABLE',
          children: <GrammarTreeNode>[],
        ),
        GrammarTreeNode(
          id: 'leaf-inv',
          code: 'grammar.inversion',
          parentCode: 'grammar.discourse_emphasis',
          cefrLevel: 'C1',
          isLeaf: true,
          titleEn: 'Negative & Conditional Inversion',
          titleVi: 'Đảo ngữ với Trạng từ Phủ định & Đảo ngữ Điều kiện',
          summaryVi: 'Đảo ngữ điều kiện và phủ định',
          orderIndex: 901,
          prerequisiteCodes: <String>['grammar.conditionals.third'],
          lessonCount: 1,
          learnerStatus: 'LOCKED',
          children: <GrammarTreeNode>[],
        ),
      ],
    ),
  ];

  @override
  Future<GrammarTopicDetail> fetchTopicDetail(String code) async {
    if (code == 'grammar.conditionals.third') {
      return const GrammarTopicDetail(
        id: 'leaf-cond3',
        code: 'grammar.conditionals.third',
        cefrLevel: 'B2',
        titleEn: 'Third Conditional',
        titleVi: 'Câu Điều kiện Loại 3',
        summaryVi: 'Giả định trái ngược quá khứ.',
        parent: null,
        formulas: <GrammarFormula>[
          GrammarFormula(
            form: 'AFFIRMATIVE',
            labelVi: 'Cấu trúc chuẩn',
            structure:
                'If + S + had + V3/ed, S + would / could / might + have + V3/ed',
          ),
        ],
        usageNotes: <GrammarUsageNote>[],
        examples: <GrammarExample>[],
        prerequisites: <GrammarRelatedTopic>[],
        dependents: <GrammarRelatedTopic>[],
        lessons: <GrammarLinkedLesson>[
          GrammarLinkedLesson(
            id: 'lesson-cond3',
            code: 'qz-cond3',
            title: 'Luyện tập: Câu Điều kiện Loại 3',
            description: 'Giả định quá khứ',
            estimatedMinutes: 5,
            state: 'AVAILABLE',
          ),
        ],
      );
    }

    return GrammarTopicDetail(
      id: 'leaf-tobe',
      code: code,
      cefrLevel: 'A1',
      titleEn: 'Pronouns & Verb “to be”',
      titleVi: 'Đại từ nhân xưng, Sở hữu & Động từ “to be”',
      summaryVi:
          'Cách dùng đại từ chủ ngữ, tân ngữ, tính từ sở hữu và chia động từ to be ở hiện tại.',
      parent: const GrammarRelatedTopic(
        id: 'grp-foundations',
        code: 'grammar.foundations',
        cefrLevel: 'A1',
        titleEn: 'Foundations & Parts of Speech',
        titleVi: 'Từ loại & Nền tảng Câu',
      ),
      formulas: const <GrammarFormula>[
        GrammarFormula(
          form: 'AFFIRMATIVE',
          labelVi: 'Khẳng định với to be',
          structure: 'I + am | He/She/It + is | You/We/They + are + N/Adj',
        ),
        GrammarFormula(
          form: 'NEGATIVE',
          labelVi: 'Phủ định với to be',
          structure: 'S + am/is/are + not + N/Adj',
        ),
        GrammarFormula(
          form: 'QUESTION',
          labelVi: 'Nghi vấn với to be',
          structure: 'Am/Is/Are + S + N/Adj?',
          noteVi: 'Đảo động từ to be lên đầu câu.',
        ),
      ],
      usageNotes: const <GrammarUsageNote>[
        GrammarUsageNote(
          useCaseVi:
              'Thay thế danh từ làm chủ ngữ và nối với danh từ hoặc tính từ.',
          signalWords: <String>['today', 'now'],
          commonMistakeVi: 'Nhầm lẫn giữa its và it’s.',
        ),
      ],
      examples: const <GrammarExample>[
        GrammarExample(
          highlight: 'She is ... my ... they are her',
          sentenceEn: 'She is my younger sister, and they are her classmates.',
          translationVi:
              'Cô ấy là em gái tôi, còn họ là bạn cùng lớp của cô ấy.',
        ),
      ],
      prerequisites: const <GrammarRelatedTopic>[
        GrammarRelatedTopic(
          id: 'leaf-done',
          code: 'grammar.nouns',
          cefrLevel: 'A1',
          titleEn: 'Singular & Plural Nouns',
          titleVi: 'Danh từ Số ít & Số nhiều',
          learnerStatus: 'COMPLETED',
        ),
      ],
      dependents: const <GrammarRelatedTopic>[
        GrammarRelatedTopic(
          id: 'leaf-inv',
          code: 'grammar.inversion',
          cefrLevel: 'C1',
          titleEn: 'Negative & Conditional Inversion',
          titleVi: 'Đảo ngữ với Trạng từ Phủ định & Đảo ngữ Điều kiện',
          learnerStatus: 'LOCKED',
        ),
      ],
      lessons: <GrammarLinkedLesson>[
        GrammarLinkedLesson(
          id: 'lesson-tobe',
          code: 'qz-tobe',
          title: 'Luyện tập: Đại từ & to be',
          description: 'Luyện chia to be',
          estimatedMinutes: 5,
          cefrLevel: 'A1',
          state: lessonState,
        ),
      ],
      learnerStatus: lessonState,
    );
  }
}

void main() {
  group('grammar detail helpers', () {
    test('distributes shared copula tail cleanly across all branches', () {
      expect(
        splitGrammarFormulaBranches(
          'I + am | He/She/It + is | You/We/They + are + N/Adj',
        ),
        <String>[
          'I + am + N/Adj',
          'He/She/It + is + N/Adj',
          'You/We/They + are + N/Adj',
        ],
      );

      expect(
        splitGrammarFormulaBranches(
          'I/You/We/They + V_bare | He/She/It + V(s/es)',
        ),
        <String>['I/You/We/They + V_bare', 'He/She/It + V(s/es)'],
      );
    });

    test(
      'builds beginner notation legend and preserves plain example text',
      () {
        final legend = extractFormulaNotationLegend(
          cefrLevel: 'A1',
          formulas: const <GrammarFormula>[
            GrammarFormula(
              form: 'AFFIRMATIVE',
              labelVi: 'Khẳng định',
              structure: 'I/You/We/They + V_bare | He/She/It + V(s/es)',
            ),
            GrammarFormula(
              form: 'NEGATIVE',
              labelVi: 'Phủ định',
              structure: 'S + do/does + not + V_bare',
            ),
          ],
        );
        expect(legend.map((e) => e.token).toList(), <String>[
          'S',
          'V_bare',
          'V(s/es)',
        ]);

        const String sentence =
            'She is my younger sister, and they are her classmates.';
        final TextSpan span = TextSpan(
          children: buildExampleHighlightSpans(
            sentence,
            'She is ... my ... they are her',
            baseStyle: const TextStyle(fontSize: 14),
          ),
        );
        expect(span.toPlainText(), sentence);
        expect(span.children, hasLength(6));
      },
    );
  });

  for (final (viewport, textScale) in const <(Size, double)>[
    (Size(393, 844), 1),
    (Size(320, 760), 1),
    (Size(320, 760), 1.25),
  ]) {
    testWidgets(
      'renders grammar detail at ${viewport.width.toInt()}px with text scale $textScale',
      (WidgetTester tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final GrammarController grammarCtrl = GrammarController(
          repository: _DetailGrammarRepository(lessonState: 'COMPLETED'),
        );
        await grammarCtrl.load();
        final LearningController learningCtrl = LearningController(
          repository: _DetailLearningRepository(),
          accountId: 'user-1',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Builder(
              builder: (BuildContext ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GrammarTopicDetailPage(
                            controller: grammarCtrl,
                            topicCode: 'grammar.pronouns',
                            initialTitleVi:
                                'Đại từ nhân xưng, Sở hữu & Động từ “to be”',
                            initialCefrLevel: 'A1',
                            learningController: learningCtrl,
                          ),
                        ),
                      );
                    },
                    child: const Text('Mở bài'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Mở bài'));
        await tester.pumpAndSettle();

        final Finder topBar = find.byType(LearningDetailTopBar);
        final Finder navTitle = find.text('Chi tiết ngữ pháp');
        const String lessonTitle = 'Đại từ nhân xưng, Sở hữu & Động từ “to be”';
        final double navSize = tester.widget<Text>(navTitle).style!.fontSize!;
        expect(navSize, greaterThanOrEqualTo(20));
        expect(
          tester.widget<Text>(find.text(lessonTitle)).style!.fontSize,
          greaterThan(navSize),
        );

        // Status text tags ("Đã hoàn thành", "Đang học", "Đã xong") are omitted.
        expect(find.text('Đã hoàn thành'), findsNothing);
        expect(find.text('Đang học'), findsNothing);
        expect(find.text('Đã xong'), findsNothing);

        // Centered parent pill, title, complete distributed branches, and legend.
        expect(find.text('Từ loại & Nền tảng Câu'), findsOneWidget);
        expect(find.text('I + am + N/Adj'), findsOneWidget);
        expect(find.text('He/She/It + is + N/Adj'), findsOneWidget);
        expect(find.text('You/We/They + are + N/Adj'), findsOneWidget);
        expect(find.text('Ký hiệu:'), findsOneWidget);

        // Compact bottom dock button without separate duration pill.
        expect(find.text('Làm lại bài tập · 5 phút'), findsOneWidget);
        final Rect hero = tester.getRect(find.byType(GrammarHeroHeader));
        final Rect formulas = tester.getRect(
          find.byType(GrammarFormulasSection),
        );
        final Rect practice = tester.getRect(
          find.byKey(const ValueKey<String>('grammar-start-practice-button')),
        );
        expect(formulas.top - hero.bottom, 14);
        expect(practice.left, formulas.left);
        expect(practice.right, formulas.right);
        expect(practice.height, greaterThanOrEqualTo(44));

        // Scroll deep into related section: pinned back button & AppBar remain visible.
        await tester.scrollUntilVisible(
          find.text('Mạch kiến thức liên quan'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Quay lại'), findsOneWidget);
        expect(
          find.descendant(of: topBar, matching: find.text(lessonTitle)),
          findsOneWidget,
        );
        expect(find.text('Mạch kiến thức liên quan'), findsOneWidget);

        // Tapping locked related topic opens dialog with prerequisite navigation.
        final Finder lockedRow = find.byKey(
          const ValueKey<String>('grammar-related-grammar.inversion'),
        );
        await tester.ensureVisible(lockedRow);
        await tester.tap(lockedRow);
        await tester.pumpAndSettle();

        expect(find.text('Mở bài cần học trước'), findsOneWidget);
        expect(find.textContaining('Câu Điều kiện Loại 3'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('grammar-locked-learn')),
        );
        await tester.pumpAndSettle();

        // Navigates to the missing prerequisite (Third Conditional), not the locked item.
        expect(find.text('Câu Điều kiện Loại 3'), findsOneWidget);
        expect(find.text('Làm bài kiểm tra · 5 phút'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('practice dock CTA label reflects IN_PROGRESS state', (
    WidgetTester tester,
  ) async {
    final GrammarController grammarCtrl = GrammarController(
      repository: _DetailGrammarRepository(lessonState: 'IN_PROGRESS'),
    );
    await grammarCtrl.load();
    final LearningController learningCtrl = LearningController(
      repository: _DetailLearningRepository(),
      accountId: 'user-1',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GrammarTopicDetailPage(
          controller: grammarCtrl,
          topicCode: 'grammar.pronouns',
          initialTitleVi: 'Đại từ nhân xưng, Sở hữu & Động từ “to be”',
          initialCefrLevel: 'A1',
          learningController: learningCtrl,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đang học'), findsNothing);
    expect(find.text('Tiếp tục làm bài · 5 phút'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
