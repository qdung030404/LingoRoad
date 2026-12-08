part of 'grammar_catalogue_test.dart';

void _registerGrammarCatalogueExtraCases() {
  test(
    'topicsForLevel ignores filters and uncompletedPrerequisites exempts < placementCefr',
    () async {
      final GrammarController controller = GrammarController(
        repository: FakeGrammarRepository(),
      );
      await controller.load();

      controller.setMinimumVisibleCefr('B1');
      controller.setSelectedCefr('C1');
      controller.setSearchQuery('Đảo ngữ');

      // visibleLeafCount excludes A1, ignores C1 filter & search.
      expect(controller.totalLeafCount, 3);
      expect(controller.visibleLeafCount, 2);

      // topicsForLevel('A1') ignores minimumVisibleCefr, selectedCefr, searchQuery.
      final List<GrammarTreeNode> a1Topics = controller.topicsForLevel('A1');
      expect(a1Topics.length, 1);
      expect(a1Topics.single.code, 'grammar.tenses.present_simple');

      final GrammarTreeNode b1Topic = controller.findTopicByCode(
        'grammar.tenses.present_perfect',
      )!;
      // Without minimumBlockingCefr, A1 prereq blocks B1 topic.
      expect(controller.uncompletedPrerequisites(b1Topic).length, 1);
      // With minimumBlockingCefr: 'B1', A1 prereq is exempted.
      expect(
        controller.uncompletedPrerequisites(
          b1Topic,
          minimumBlockingCefr: 'B1',
        ),
        isEmpty,
      );
    },
  );

  testWidgets(
    'hides < placementCefr topics & chips by default and toggles via grammarTogglePreviousLevels',
    (WidgetTester tester) async {
      final GrammarController controller = GrammarController(
        repository: FakeGrammarRepository(),
      );
      bool showPreviousLevels = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Scaffold(
                body: SingleChildScrollView(
                  child: GrammarRoadSection(
                    grammarController: controller,
                    placementCefr: 'B1',
                    showPreviousLevels: showPreviousLevels,
                    onTogglePreviousLevels: () {
                      setState(() => showPreviousLevels = !showPreviousLevels);
                    },
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dropdown label & result bar reflect hidden < B1 levels.
      expect(find.text('Bậc B1–C2'), findsOneWidget);
      expect(find.text('2 nhóm · 2 cấu trúc'), findsNothing);
      expect(find.text('Đang ẩn A1–A2'), findsOneWidget);

      // Open CEFR dropdown -> A1/A2 options hidden, B1 visible, toggle inside menu!
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('grammar-filter-A1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('grammar-filter-A2')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('grammar-filter-B1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('grammarTogglePreviousLevels')),
        findsOneWidget,
      );
      expect(find.text('Hiện A1–A2 (1)'), findsOneWidget);

      // Tap toggle inside menu -> menu stays open & reveals A1/A2 immediately.
      await tester.tap(find.byKey(const Key('grammarTogglePreviousLevels')));
      await tester.pumpAndSettle();

      expect(find.text('2 nhóm · 3 cấu trúc'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('grammar-filter-A1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('grammar-filter-A2')),
        findsOneWidget,
      );
      expect(find.text('Ẩn A1–A2 (1)'), findsOneWidget);

      // Close menu & expand group -> verifies both A1 and B1 topics appear.
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-filter-ALL')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-group-grammar.tenses')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thì Hiện tại đơn'), findsOneWidget);

      // Tapping B1 LOCKED topic whose only prereq is A1 opens detail directly (exempted).
      final Finder lockedB1Topic = find.byKey(
        const ValueKey<String>(
          'grammar-topic-grammar.tenses.present_perfect',
        ),
      );
      await tester.ensureVisible(lockedB1Topic);
      await tester.pumpAndSettle();
      await tester.tap(lockedB1Topic);
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết ngữ pháp'), findsOneWidget);
    },
  );

  testWidgets(
    'updates group description dynamically on filter, hides redundant single-level child CEFR badge, and renders cleanly at 320px',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final GrammarController controller = GrammarController(
        repository: FakeGrammarRepository(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(10),
              child: GrammarCatalogueView(controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unfiltered Tenses spotlight mentions concrete tenses including used to/would
      expect(
        find.text('Hiện tại đơn, Quá khứ đơn, Hiện tại hoàn thành, used to/would…'),
        findsOneWidget,
      );
      final Rect searchButton = tester.getRect(
        find.byKey(const ValueKey<String>('grammar-search-toggle')),
      );
      expect(searchButton.right, 310);
      final Rect dropdownBefore = tester.getRect(
        find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
      );
      expect(dropdownBefore.height, searchButton.height);

      // Filter by A1 -> description narrows strictly to Hiện tại đơn; child omits duplicate 'A1' badge!
      await tester.tap(
        find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('grammar-filter-A1')));
      // Verify mid-transition pump renders smoothly without layout jump
      await tester.pump(const Duration(milliseconds: 90));
      expect(
        tester
            .getRect(
              find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
            )
            .height,
        dropdownBefore.height,
      );
      await tester.pumpAndSettle();

      final Rect dropdownAfter = tester.getRect(
        find.byKey(const ValueKey<String>('grammar-cefr-dropdown')),
      );
      expect(dropdownAfter.height, dropdownBefore.height);

      expect(find.text('Hiện tại đơn'), findsOneWidget);
      expect(find.text('Thì Hiện tại đơn'), findsOneWidget);
      // Leaf tile height meets >= 44px even at 320px compact width
      final Rect leafRect = tester.getRect(
        find.byKey(
          const ValueKey<String>('grammar-topic-grammar.tenses.present_simple'),
        ),
      );
      expect(leafRect.height, greaterThanOrEqualTo(44));
      // Only group meta pill shows 'A1', child tile does not duplicate 'A1' badge
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey<String>('grammar-topic-grammar.tenses.present_simple'),
          ),
          matching: find.text('A1'),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'replaces Đã xong tag with GrammarGroupProgressRing across not-started, partial, and complete groups',
    (WidgetTester tester) async {
      final _ConfigurableGrammarRepository repo =
          _ConfigurableGrammarRepository(
            onFetchLevels: () async => const <GrammarLevelSummary>[
              GrammarLevelSummary(
                cefrLevel: 'A1',
                topicCount: 5,
                lessonCount: 5,
                completedCount: 3,
              ),
            ],
            onFetchTree: () async => const <GrammarTreeNode>[
              GrammarTreeNode(
                id: 'root',
                code: 'grammar',
                parentCode: null,
                cefrLevel: 'A1',
                isLeaf: false,
                titleEn: 'Grammar',
                titleVi: 'Ngữ pháp',
                summaryVi: '',
                orderIndex: 0,
                prerequisiteCodes: <String>[],
                lessonCount: 5,
                learnerStatus: null,
                children: <GrammarTreeNode>[
                  GrammarTreeNode(
                    id: 'g-partial',
                    code: 'grammar.foundations',
                    parentCode: 'grammar',
                    cefrLevel: 'A1',
                    isLeaf: false,
                    titleEn: 'Foundations',
                    titleVi: 'Từ loại & Nền tảng Câu',
                    summaryVi: '',
                    orderIndex: 1,
                    prerequisiteCodes: <String>[],
                    lessonCount: 2,
                    learnerStatus: null,
                    children: <GrammarTreeNode>[
                      GrammarTreeNode(
                        id: 't1',
                        code: 'grammar.foundations.pronouns',
                        parentCode: 'grammar.foundations',
                        cefrLevel: 'A1',
                        isLeaf: true,
                        titleEn: 'Pronouns',
                        titleVi: 'Đại từ',
                        summaryVi: '',
                        orderIndex: 1,
                        prerequisiteCodes: <String>[],
                        lessonCount: 1,
                        learnerStatus: 'COMPLETED',
                        children: <GrammarTreeNode>[],
                      ),
                      GrammarTreeNode(
                        id: 't2',
                        code: 'grammar.foundations.nouns',
                        parentCode: 'grammar.foundations',
                        cefrLevel: 'A1',
                        isLeaf: true,
                        titleEn: 'Nouns',
                        titleVi: 'Danh từ',
                        summaryVi: '',
                        orderIndex: 2,
                        prerequisiteCodes: <String>[],
                        lessonCount: 1,
                        learnerStatus: 'AVAILABLE',
                        children: <GrammarTreeNode>[],
                      ),
                    ],
                  ),
                  GrammarTreeNode(
                    id: 'g-complete',
                    code: 'grammar.questions',
                    parentCode: 'grammar',
                    cefrLevel: 'A1',
                    isLeaf: false,
                    titleEn: 'Questions',
                    titleVi: 'Các Cấu trúc Câu hỏi',
                    summaryVi: '',
                    orderIndex: 2,
                    prerequisiteCodes: <String>[],
                    lessonCount: 2,
                    learnerStatus: null,
                    children: <GrammarTreeNode>[
                      GrammarTreeNode(
                        id: 'q1',
                        code: 'grammar.questions.yes_no',
                        parentCode: 'grammar.questions',
                        cefrLevel: 'A1',
                        isLeaf: true,
                        titleEn: 'Yes/No',
                        titleVi: 'Câu hỏi Yes/No',
                        summaryVi: '',
                        orderIndex: 1,
                        prerequisiteCodes: <String>[],
                        lessonCount: 1,
                        learnerStatus: 'COMPLETED',
                        children: <GrammarTreeNode>[],
                      ),
                      GrammarTreeNode(
                        id: 'q2',
                        code: 'grammar.questions.wh',
                        parentCode: 'grammar.questions',
                        cefrLevel: 'A1',
                        isLeaf: true,
                        titleEn: 'Wh',
                        titleVi: 'Câu hỏi Wh',
                        summaryVi: '',
                        orderIndex: 2,
                        prerequisiteCodes: <String>[],
                        lessonCount: 1,
                        learnerStatus: 'COMPLETED',
                        children: <GrammarTreeNode>[],
                      ),
                    ],
                  ),
                  GrammarTreeNode(
                    id: 'g-zero',
                    code: 'grammar.quantifiers',
                    parentCode: 'grammar',
                    cefrLevel: 'A1',
                    isLeaf: false,
                    titleEn: 'Quantifiers',
                    titleVi: 'Lượng từ',
                    summaryVi: '',
                    orderIndex: 3,
                    prerequisiteCodes: <String>[],
                    lessonCount: 1,
                    learnerStatus: null,
                    children: <GrammarTreeNode>[
                      GrammarTreeNode(
                        id: 'u1',
                        code: 'grammar.quantifiers.some_any',
                        parentCode: 'grammar.quantifiers',
                        cefrLevel: 'A1',
                        isLeaf: true,
                        titleEn: 'Some/Any',
                        titleVi: 'Some và Any',
                        summaryVi: '',
                        orderIndex: 1,
                        prerequisiteCodes: <String>[],
                        lessonCount: 1,
                        learnerStatus: 'AVAILABLE',
                        children: <GrammarTreeNode>[],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );

      final GrammarController controller = GrammarController(repository: repo);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: GrammarCatalogueView(controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Old text pills "Đã xong ..." are removed across all groups.
      expect(find.textContaining('Đã xong'), findsNothing);

      final GrammarGroupProgressRing partialRing = tester
          .widget<GrammarGroupProgressRing>(
            find.byKey(
              const ValueKey<String>(
                'grammar-group-progress-grammar.foundations',
              ),
            ),
          );
      expect(partialRing.doneCount, 1);
      expect(partialRing.totalCount, 2);
      expect(partialRing.isComplete, isFalse);
      expect(partialRing.progress, closeTo(0.5, 0.001));

      final GrammarGroupProgressRing completeRing = tester
          .widget<GrammarGroupProgressRing>(
            find.byKey(
              const ValueKey<String>(
                'grammar-group-progress-grammar.questions',
              ),
            ),
          );
      expect(completeRing.doneCount, 2);
      expect(completeRing.totalCount, 2);
      expect(completeRing.isComplete, isTrue);
      expect(completeRing.progress, 1.0);

      final GrammarGroupProgressRing zeroRing = tester
          .widget<GrammarGroupProgressRing>(
            find.byKey(
              const ValueKey<String>(
                'grammar-group-progress-grammar.quantifiers',
              ),
            ),
          );
      expect(zeroRing.doneCount, 0);
      expect(zeroRing.totalCount, 1);
      expect(zeroRing.isComplete, isFalse);
      expect(zeroRing.progress, 0.0);

      // Group tags use LearningPill (white count pill + primary25 CEFR pill) matching Reading/Listening.
      final Finder foundationsGroup = find.byKey(
        const ValueKey<String>('grammar-group-grammar.foundations'),
      );
      final List<LearningPill> groupPills = tester
          .widgetList<LearningPill>(
            find.descendant(
              of: foundationsGroup,
              matching: find.byType(LearningPill),
            ),
          )
          .toList();
      expect(groupPills, hasLength(2));
      expect(groupPills[0].text, '2 chủ điểm');
      expect(groupPills[0].small, isTrue);
      expect(groupPills[0].icon, isNotNull);
      expect(groupPills[1].text, 'A1');
      expect(groupPills[1].fill, AppColors.primary25);
      expect(groupPills[1].color, AppColors.primary700);

      final Text titleText = tester.widget<Text>(
        find.descendant(
          of: foundationsGroup,
          matching: find.text('Từ loại & Nền tảng Câu'),
        ),
      );
      expect(titleText.style?.fontSize, 20);
    },
  );
}
