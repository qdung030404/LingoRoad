part of 'learning_workflow_test.dart';

void _registerReadingWordLookupTests() {
  testWidgets(
    'opens contextual AI from the expanded passage and preserves the quiz selection',
    (tester) async {
      _usePhoneViewport(tester);
      final passage = [
        'Anna is a student.',
        for (var i = 0; i < 30; i++) 'She takes a new class at school.',
        'I like reading books with my friends.',
        'She goes to school.',
      ].join('\n');
      final dictionary = _MemoryVocabularyRepository()
        ..dictionary['reading'] = {
          'word': 'reading',
          'phonetic': '/ˈriːdɪŋ/',
          'meanings': [
            {'definition': 'bài đọc', 'pos': 'noun'},
          ],
        };
      final repository = MemoryLearningRepository()
        ..state['content'] = {'passage': passage};
      final tutorRepository = _ReadingTutorRepository();
      final tutor = AiTutorController(
        repository: tutorRepository,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final vocabulary = VocabularyController(
        repository: dictionary,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final owner = LearningController(
        repository: repository,
        accountId: 'reader',
        vocabulary: vocabulary,
        aiTutor: tutor,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningAttemptPage(owner: owner, lessonId: 'lesson'),
        ),
      );
      await tester.pumpAndSettle();
      final option = find.byKey(const ValueKey('learning-option-a'));
      await tester.tap(option);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xem toàn bộ'));
      await tester.pumpAndSettle();
      final passageScroll = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(Scrollbar),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      final readingOffset = passageScroll.maxScrollExtent;
      expect(readingOffset, greaterThan(0));
      passageScroll.jumpTo(readingOffset);
      await tester.pumpAndSettle();
      await _holdPassageText(tester, passage, 'reading');
      expect(find.text('bài đọc'), findsOneWidget);
      expect(find.text('Hỏi AI'), findsOneWidget);
      expect(find.text('Hỏi AI tại chỗ'), findsNothing);
      expect(dictionary.lookedUp, ['reading']);
      expect(tutorRepository.messages, isEmpty);
      expect(dictionary.savedBodies, isEmpty);

      await tester.tap(find.text('Hỏi AI'));
      await tester.pumpAndSettle();
      // Đóng bảng tra từ và mở khung bong bóng Chatbot AI Tutor
      expect(find.byTooltip('Đóng tra từ'), findsNothing);
      expect(find.text('Giải thích “reading”'), findsOneWidget);
      expect(tutorRepository.actions, ['VOCAB_EXPLAIN']);
      expect(tutorRepository.wordContexts, hasLength(1));
      expect(
        tutorRepository.wordContexts.single,
        containsPair('selectedText', 'reading'),
      );
      expect(
        tutorRepository.wordContexts.single,
        containsPair('sentence', 'I like reading books with my friends.'),
      );
      expect(
        tutorRepository.wordContexts.single,
        containsPair('surfaceKind', 'reading'),
      );
      expect(
        tutorRepository.messages.single,
        isNot(contains('Anna is a student.')),
      );
      expect(
        find.text('Trong câu này, “reading” nghĩa là đọc.'),
        findsOneWidget,
      );
      expect(tutor.remainingDailyQuota, 19);
      expect(dictionary.savedBodies, isEmpty);

      await tester.ensureVisible(find.text('Lưu từ').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu từ').last);
      await tester.pumpAndSettle();
      expect(dictionary.savedBodies.single, containsPair('meaning', 'đọc'));
      expect(dictionary.savedBodies.single, containsPair('english', 'reading'));
      expect(
        dictionary.savedBodies.single,
        containsPair('example', 'I enjoy reading stories.'),
      );
      expect(find.text('Đã lưu vào: Từ vựng Bài đọc'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Thêm một ví dụ.');
      await tester.tap(find.byKey(const Key('aiTutorSendButton')));
      await tester.pumpAndSettle();
      expect(tutorRepository.messages.last, contains('Thêm một ví dụ.'));
      expect(tutorRepository.actions.last, isNull);
      expect(
        tutorRepository.wordContexts.last,
        containsPair('sentence', 'I like reading books with my friends.'),
      );
      expect(tutor.messages, isEmpty);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'ai_tutor.history.reader',
        ),
        isNull,
      );

      // Đóng Chatbot 1 lần là quay thẳng về đoạn văn
      await tester.tap(find.byTooltip('Đóng').last);
      await tester.pumpAndSettle();
      expect(find.text('Quay lại câu hỏi'), findsOneWidget);
      expect(passageScroll.pixels, readingOffset);
      await tester.tap(find.text('Quay lại câu hỏi'));
      await tester.pumpAndSettle();
      expect(tester.widget<AnswerOption>(option).selected, isTrue);
      expect(find.text('Câu 1/5'), findsOneWidget);
      expect(repository.checks, 0);
      expect(dictionary.savedBodies, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      owner.dispose();
      tutor.dispose();
      vocabulary.dispose();
    },
  );

  testWidgets(
    'uses lesson vocabulary from the preview and keeps lookup retry available',
    (tester) async {
      _usePhoneViewport(tester);
      const passage = 'I like reading, but I also play chess.';
      final repository = MemoryLearningRepository()
        ..state['content'] = {
          'passage': passage,
          'keyVocabulary': [
            {
              'word': 'READING',
              'meaning': 'việc đọc sách',
              'example': 'Reading is my hobby.',
            },
          ],
        };
      final words = _MemoryVocabularyRepository();
      final vocabulary = VocabularyController(
        repository: words,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final owner = LearningController(
        repository: repository,
        accountId: 'reader',
        vocabulary: vocabulary,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningAttemptPage(owner: owner, lessonId: 'lesson'),
        ),
      );
      await tester.pumpAndSettle();
      await _holdPassageText(tester, passage, ',');
      expect(find.byTooltip('Đóng tra từ'), findsNothing);
      await _holdPassageText(tester, passage, 'reading');
      expect(find.text('việc đọc sách'), findsOneWidget);
      expect(find.text('Đổi bộ'), findsNothing);
      expect(words.lookedUp, isEmpty);
      await tester.tap(find.text('Lưu từ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Từ vựng Bài đọc'));
      await tester.pumpAndSettle();
      expect(
        words.savedBodies.single,
        containsPair('meaning', 'việc đọc sách'),
      );
      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();

      await _holdPassageText(tester, passage, 'chess');
      expect(find.text('Chưa tra được nghĩa từ điển.'), findsOneWidget);
      words.dictionary['chess'] = {
        'word': 'chess',
        'source': 'curated',
        'meanings': [
          {
            'definition': 'cờ vua',
            'pos': 'noun',
            'example': 'We play chess after school.',
            'translation': 'Chúng tôi chơi cờ vua sau giờ học.',
          },
        ],
      };
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('cờ vua'), findsOneWidget);
      expect(find.text('Chúng tôi chơi cờ vua sau giờ học.'), findsOneWidget);
      expect(words.lookedUp, ['chess', 'chess']);
      await tester.pumpWidget(const SizedBox());
      owner.dispose();
      vocabulary.dispose();
    },
  );

  testWidgets(
    'drags across words to select phrases, enforces 60-char & sentence bounds, and cleans overlay on cancel',
    (tester) async {
      _usePhoneViewport(tester);
      String? capturedWord;
      String? capturedSentence;
      const sample =
          'We look up idioms quickly. Never cross sentences or select an extraordinarily lengthy sequence exceeding sixty chars.';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: LookupScope(
                enabled: true,
                onOpenLookup: (_, word, sentence, _) async {
                  capturedWord = word;
                  capturedSentence = sentence;
                },
                child: const ContextualLookupText.plain(sample),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final lookCenter = _globalCenterOfSlice(tester, sample, 'look');
      final upCenter = _globalCenterOfSlice(tester, sample, 'up');

      final dragPhrase = await tester.startGesture(lookCenter);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.text('look'), findsOneWidget);

      await dragPhrase.moveTo(upCenter);
      await tester.pump();
      expect(find.text('look up'), findsOneWidget);

      await dragPhrase.up();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.search_rounded), findsNothing);
      expect(capturedWord, 'look up');
      expect(capturedSentence, 'We look up idioms quickly.');

      // Cross-sentence & > 60 chars drag stays clamped to valid phrase/word.
      capturedWord = null;
      final neverCenter = _globalCenterOfSlice(tester, sample, 'Never');
      final charsCenter = _globalCenterOfSlice(tester, sample, 'chars');
      final dragOver = await tester.startGesture(neverCenter);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await dragOver.moveTo(charsCenter);
      await tester.pump();
      await dragOver.up();
      await tester.pumpAndSettle();
      expect(capturedWord, 'Never');

      // Cancelling gesture cleans up magnifier overlay without opening sheet.
      capturedWord = null;
      final crossCenter = _globalCenterOfSlice(tester, sample, 'cross');
      final cancelled = await tester.startGesture(crossCenter);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.search_rounded), findsNothing);
      expect(capturedWord, isNull);
    },
  );

  testWidgets(
    'switches target deck to personal deck and calls idempotent saveLookupWordToDeck',
    (tester) async {
      _usePhoneViewport(tester);
      final words = _MemoryVocabularyRepository()
        ..personalDecks.add({
          'id': 'deck-1',
          'name': 'Từ vựng IELTS',
          'version': 1,
          'totalWords': 0,
          'rememberedWords': 0,
          'needsReviewWords': 0,
        })
        ..dictionary['focus'] = {
          'word': 'focus',
          'phonetic': '/ˈfəʊkəs/',
          'source': 'curated',
          'meanings': [
            {'definition': 'tập trung', 'pos': 'verb'},
            {'definition': 'tiêu điểm', 'pos': 'noun'},
          ],
        };
      final vocabulary = VocabularyController(
        repository: words,
        accountId: 'reader',
        isCurrent: () => true,
      );
      const sentence = 'Please focus on the speaker.';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: LookupScope(
              enabled: true,
              defaultSource: 'listening',
              vocabulary: vocabulary,
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: ContextualLookupText.plain(sentence),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _holdPassageText(tester, sentence, 'focus');
      expect(find.text('Đổi bộ'), findsNothing);
      await tester.tap(find.text('Lưu từ'));
      await tester.pumpAndSettle();
      expect(find.text('Từ vựng Bài nghe'), findsOneWidget);
      expect(find.text('Từ vựng IELTS'), findsOneWidget);

      await tester.tap(find.text('Từ vựng IELTS'));
      await tester.pumpAndSettle();

      expect(words.deckLookupSaved['deck-1'], hasLength(1));
      expect(
        words.deckLookupSaved['deck-1']!.single,
        containsPair('english', 'focus'),
      );
      expect(find.text('Từ vựng IELTS'), findsOneWidget);

      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      vocabulary.dispose();
    },
  );

  testWidgets(
    'AnswerOption/PracticeAnswerTile stay tappable while supporting lookup, and rich spans keep styling',
    (tester) async {
      _usePhoneViewport(tester);
      var optionTapped = false;
      var practiceTapped = false;
      final lookups = <String>[];
      const optionText = 'They appreciate nature.';
      const practiceText = 'She prefers hiking.';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: LookupScope(
              enabled: true,
              defaultSource: 'grammar',
              onOpenLookup: (_, word, _, _) async => lookups.add(word),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnswerOption(
                    index: 0,
                    text: optionText,
                    selected: false,
                    onTap: () => optionTapped = true,
                  ),
                  PracticeAnswerTile(
                    index: 1,
                    text: practiceText,
                    onTap: () => practiceTapped = true,
                  ),
                  const ContextualLookupText.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'He '),
                        TextSpan(
                          text: 'gives',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: ' up fast.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AnswerOption));
      await tester.tap(find.byType(PracticeAnswerTile));
      await tester.pump();
      expect(optionTapped, isTrue);
      expect(practiceTapped, isTrue);

      optionTapped = false;
      practiceTapped = false;
      await _holdPassageText(tester, optionText, 'appreciate');
      await _holdPassageText(tester, practiceText, 'prefers');
      expect(lookups, ['appreciate', 'prefers']);
      expect(optionTapped, isFalse);
      expect(practiceTapped, isFalse);

      await _holdPassageText(tester, 'He gives up fast.', 'gives');
      expect(lookups, ['appreciate', 'prefers', 'gives']);
      final rich = tester.widget<RichText>(find.byType(RichText).last);
      final outerSpan = rich.text as TextSpan;
      final rootSpan = outerSpan.children!.single as TextSpan;
      expect(rootSpan.children![1].style?.fontWeight, FontWeight.w700);
    },
  );

  testWidgets(
    'forbidden zones block lookup on LookupScope.disabled, VocabularyWordCard(hideMeaning), and VocabularyFlipCardItem front side',
    (tester) async {
      _usePhoneViewport(tester);
      final words = _MemoryVocabularyRepository()
        ..dictionary['hidden'] = {
          'word': 'hidden',
          'meanings': [
            {'definition': 'ẩn', 'pos': 'adj'},
          ],
        }
        ..dictionary['front'] = {
          'word': 'front',
          'meanings': [
            {'definition': 'mặt trước', 'pos': 'noun'},
          ],
        }
        ..dictionary['blocked'] = {
          'word': 'blocked',
          'meanings': [
            {'definition': 'bị chặn', 'pos': 'verb'},
          ],
        };
      final vocabulary = VocabularyController(
        repository: words,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final flipController = FlipCardController();
      final item = VocabularyReviewItem({
        'id': 'rev-1',
        'state': 'NEW',
        'word': {
          'id': 'w1',
          'english': 'front',
          'meaning': 'mặt trước',
          'example': 'Look at the front page.',
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: LookupScope(
                enabled: true,
                vocabulary: vocabulary,
                child: Column(
                  children: [
                    const LookupScope.disabled(
                      child: ContextualLookupText.plain('blocked'),
                    ),
                    const VocabularyWordCard(
                      english: 'hidden',
                      meaning: 'ẩn',
                      example: 'A hidden path.',
                      hideMeaning: true,
                    ),
                    VocabularyFlipCardItem(
                      item: item,
                      controller: flipController,
                      onFlipDone: (_) {},
                      cardHeight: 240,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.text('blocked'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('hidden'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('front').first);
      await tester.pumpAndSettle();

      expect(words.lookedUp, isEmpty);
      expect(find.byTooltip('Đóng tra từ'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      vocabulary.dispose();
    },
  );

  testWidgets(
    'lookup sheet shows lemma, expands multiple meanings, and renders inline AI at 320px without overflow',
    (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final words = _MemoryVocabularyRepository()
        ..dictionary['studied'] = {
          'word': 'studied',
          'lemma': 'study',
          'phonetic': '/ˈstʌdid/',
          'source': 'wiktionary',
          'meanings': [
            {'definition': 'học tập', 'pos': 'verb'},
            {'definition': 'nghiên cứu', 'pos': 'verb'},
            {'definition': 'xem xét kỹ', 'pos': 'verb'},
          ],
        };
      final vocabulary = VocabularyController(
        repository: words,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final tutorRepository = _ReadingTutorRepository();
      final tutor = AiTutorController(
        repository: tutorRepository,
        accountId: 'reader',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showContextualWordLookup(
                    context: context,
                    word: 'studied',
                    sentence: 'She studied English for five years.',
                    source: 'grammar',
                    vocabulary: vocabulary,
                    tutor: tutor,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Từ gốc: study'), findsOneWidget);
      expect(find.text('Wiktionary · CC BY-SA 4.0'), findsOneWidget);
      expect(find.text('Xem thêm 2 nghĩa khác'), findsOneWidget);

      await tester.tap(find.text('Xem thêm 2 nghĩa khác'));
      await tester.pumpAndSettle();
      expect(find.text('nghiên cứu'), findsOneWidget);
      expect(find.text('xem xét kỹ'), findsOneWidget);

      await tester.ensureVisible(find.text('Hỏi AI'));
      await tester.tap(find.text('Hỏi AI'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Giải thích “studied”'), findsOneWidget);

      await tester.tap(find.byTooltip('Đóng').last);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      tutor.dispose();
      vocabulary.dispose();
    },
  );

  testWidgets(
    'displays AI phrase lookup meaning cleanly without duplicate sentence clutter',
    (tester) async {
      _usePhoneViewport(tester);
      final dictionary = _MemoryVocabularyRepository()
        ..dictionary['I am a student'] = {
          'word': 'I am a student',
          'source': 'ai',
          'availablePos': ['Câu / Mệnh đề'],
          'meanings': [
            {
              'definition': 'Tôi là một học sinh / sinh viên',
              'pos': 'Câu / Mệnh đề',
              'example': 'I am a student at Hanoi University.',
              'translation': 'Tôi là sinh viên Đại học Hà Nội.',
            },
          ],
        };
      final vocabulary = VocabularyController(
        repository: dictionary,
        accountId: 'phrase-user',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  unawaited(
                    showContextualWordLookup(
                      context: context,
                      word: 'I am a student',
                      sentence: 'I am a student.',
                      source: 'reading',
                      vocabulary: vocabulary,
                    ),
                  );
                },
                child: const Text('Mở tra cụm'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mở tra cụm'));
      await tester.pumpAndSettle();

      expect(find.text('Tôi là một học sinh / sinh viên'), findsOneWidget);
      expect(find.text('I am a student.'), findsNothing);
      expect(find.text('Lưu từ'), findsOneWidget);

      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      vocabulary.dispose();
    },
  );
}

Offset _globalCenterOfSlice(
  WidgetTester tester,
  String fullText,
  String slice,
) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.text(fullText).last,
  );
  final start = fullText.indexOf(slice);
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + slice.length),
  );
  return paragraph.localToGlobal(boxes.first.toRect().center);
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 2.875;
  tester.view.physicalSize = const Size(1179, 2555);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _holdPassageText(
  WidgetTester tester,
  String passage,
  String target,
) async {
  final paragraph = tester.renderObject<RenderParagraph>(
    find
        .descendant(
          of: find.byWidgetPredicate(
            (widget) =>
                widget is GestureDetector && widget.onLongPressStart != null,
          ),
          matching: find.text(passage),
        )
        .last,
  );
  final start = passage.indexOf(target);
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + target.length),
  );
  await tester.longPressAt(
    paragraph.localToGlobal(boxes.first.toRect().center),
  );
  await tester.pumpAndSettle();
}

class _ReadingTutorRepository implements AiTutorRepository {
  final List<String> messages = [];
  final List<String?> actions = [];
  final List<Map<String, dynamic>?> wordContexts = [];

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async {
    messages.add(message);
    actions.add(quickAction);
    wordContexts.add(wordContext);
    return const TutorChatResult(
      status: 'ok',
      replyVi: 'Trong câu này, “reading” nghĩa là đọc.',
      remainingDailyQuota: 19,
      vocabCard: TutorVocabCard(
        word: 'reading',
        phonetic: '/ˈriːdɪŋ/',
        partOfSpeech: 'verb',
        cefr: 'A1',
        meaningVi: 'đọc',
        exampleEn: 'I enjoy reading stories.',
        exampleVi: 'Mình thích đọc truyện.',
      ),
    );
  }

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() =>
      throw UnsupportedError('Unexpected tutor suggestions');

  @override
  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) => throw UnsupportedError('Unexpected read-aloud score');
}
