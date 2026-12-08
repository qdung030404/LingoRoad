part of 'contextual_lookup_coverage_test.dart';

void _registerContextualLookupExtraCases() {
  testWidgets(
    'SpeakingRecordPage enables lookup when idle and disables it during recording or upload busy',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['friend'] = {
          'word': 'friend',
          'phonetic': '/frend/',
          'meanings': [
            {'definition': 'người bạn', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'speaker',
        isCurrent: () => true,
      );
      final uploadGate = Completer<Json>();
      final speakingRepo = FakeSpeakingRepository()..pendingUpload = uploadGate;
      final speakingController = SpeakingController(
        repository: speakingRepo,
        recorder: FakeRecorder('/tmp/speaking.m4a'),
        accountId: 'speaker',
        isCurrent: () => true,
        vocabulary: vocab,
      )..prompt = {'id': 'p1', 'text': 'Hello friend today.'};

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SpeakingRecordPage(controller: speakingController),
        ),
      );
      await tester.pumpAndSettle();

      await _longPressTextSlice(tester, 'Hello friend today.', 'friend');
      expect(find.text('người bạn'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ghi âm'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(speakingController.recording, isTrue);

      await _longPressTextSlice(
        tester,
        'Hello friend today.',
        'friend',
        settle: false,
      );
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      speakingController.recording = false;
      speakingController.busy = true;
      await speakingController.discard();
      speakingController.busy = true;
      speakingController.notifyListeners();
      await tester.pump(const Duration(milliseconds: 80));

      await _longPressTextSlice(
        tester,
        'Hello friend today.',
        'friend',
        settle: false,
      );
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      speakingController.busy = false;
      if (!uploadGate.isCompleted) {
        uploadGate.complete({'id': 'sub-1', 'status': 'SUCCEEDED'});
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      speakingController.dispose();
      vocab.dispose();
    },
  );

  testWidgets(
    'AiTutorReadAloudPage disables lookup while recording or scoring and enables when idle',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['morning'] = {
          'word': 'morning',
          'phonetic': '/ˈmɔːrnɪŋ/',
          'meanings': [
            {'definition': 'buổi sáng', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final scoreGate = Completer<Json>();
      final tutorRepo = _CovTutorRepository()
        ..pendingReadAloudScore = scoreGate;
      final tutor = AiTutorController(
        repository: tutorRepo,
        accountId: 'reader',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'ai_tutor',
            vocabulary: vocab,
            tutor: tutor,
            child: AiTutorReadAloudPage(
              card: const TutorPracticePromptCard(
                skill: 'SPEAKING',
                cefr: 'A2',
                title: 'Morning routine',
                promptEn: 'I wake up early every morning.',
                hintsVi: ['Nói rõ ràng'],
                suggestedWords: ['morning'],
              ),
              controller: tutor,
              accountId: 'reader',
              recorder: FakeRecorder('/tmp/read_aloud.m4a'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _longPressTextSlice(
        tester,
        'I wake up early every morning.',
        'morning',
      );
      expect(find.text('buổi sáng'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bắt đầu ghi âm'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Dừng & Chấm điểm'), findsOneWidget);

      await _longPressTextSlice(
        tester,
        'I wake up early every morning.',
        'morning',
        settle: false,
      );
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      await tester.tap(find.text('Dừng & Chấm điểm'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const ValueKey('ai-tutor-scoring')), findsOneWidget);

      await _longPressTextSlice(
        tester,
        'I wake up early every morning.',
        'morning',
        settle: false,
      );
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      scoreGate.complete({
        'overall': 90,
        'accuracy': 90,
        'fluency': 90,
        'completeness': 90,
      });
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      tutor.dispose();
      vocab.dispose();
    },
  );

  testWidgets(
    'VoiceConversationPage disables LookupScope when connecting',
    (tester) async {
      _usePhoneViewport(tester);
      final createGate = Completer<Json>();
      final repo = _PendingCreateConversationRepository()
        ..pendingCreate = createGate;
      final speakingController = SpeakingController(
        repository: repo,
        recorder: FakeRecorder('/tmp/unused.m4a'),
        accountId: 'speaker',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: VoiceConversationPage(
            controller: speakingController,
            topic: const {'id': 'topic-0', 'text': 'My hometown'},
            skipPreparation: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      bool isScaffoldScopeEnabled() {
        final scaffoldCtx = tester.element(find.byType(Scaffold));
        return LookupScope.maybeUnlistenedOf(scaffoldCtx)?.enabled ?? false;
      }

      expect(isScaffoldScopeEnabled(), isTrue);

      await tester.tap(find.text('Bắt đầu hội thoại'));
      await tester.pump(const Duration(milliseconds: 80));

      expect(isScaffoldScopeEnabled(), isFalse);

      await tester.tap(find.text('Hủy kết nối'));
      await tester.pump(const Duration(milliseconds: 80));
      expect(isScaffoldScopeEnabled(), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      speakingController.dispose();
    },
  );

  testWidgets(
    'PlacementHome, QuestionPage, and ReviewPage block contextual lookup',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['hanoi'] = {
          'word': 'hanoi',
          'meanings': [
            {'definition': 'Hà Nội', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'tester',
        isCurrent: () => true,
      );

      final pendingApi = FakeApi(signedIn: true, completed: false);
      final session = SessionController(pendingApi);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'general',
            vocabulary: vocab,
            child: PlacementHome(session: session),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final homeScope = LookupScope.maybeUnlistenedOf(
        tester.element(find.text('Cùng tìm điểm xuất phát của bạn')),
      );
      expect(homeScope?.enabled, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'general',
            vocabulary: vocab,
            child: QuestionPage(session: session),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _longPressTextSlice(tester, 'Anna lives in Hanoi.', 'Hanoi');
      expect(vocabRepo.lookedUp, isEmpty);
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      final completedApi = FakeApi(signedIn: true, completed: true)..index = 1;
      final completedSession = SessionController(completedApi);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'general',
            vocabulary: vocab,
            child: ReviewPage(session: completedSession, sessionId: 'session'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _longPressTextSlice(tester, 'Anna lives in Hanoi.', 'Hanoi');
      expect(vocabRepo.lookedUp, isEmpty);
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
    },
  );

  testWidgets(
    'AiTutorSheet lookup sets isInsideAiTutorSheet without spawning nested inline AI and delegates follow-up to chat',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['resilient'] = {
          'word': 'resilient',
          'phonetic': '/rɪˈzɪliənt/',
          'meanings': [
            {'definition': 'kiên cường', 'pos': 'Tính từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'learner',
        isCurrent: () => true,
      );
      final tutorRepo = _CovTutorRepository();
      final tutor = AiTutorController(
        repository: tutorRepo,
        accountId: 'learner',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAiTutorSheet(
                  context: context,
                  controller: tutor,
                  vocabularyController: vocab,
                ),
                child: const Text('Open Tutor'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Tutor'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Explain resilient');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      await _longPressTextSlice(
        tester,
        'Từ resilient friend mang nghĩa tích cực.',
        'resilient',
      );
      expect(find.text('kiên cường'), findsOneWidget);
      expect(find.text('Hỏi AI'), findsOneWidget);

      final beforeCount = tutorRepo.sentMessages.length;
      await tester.tap(find.text('Hỏi AI'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Đóng tra từ'), findsNothing);
      expect(tutorRepo.sentMessages.length, beforeCount + 1);
      expect(tutorRepo.sentActions.last, 'VOCAB_EXPLAIN');
      expect(tutorRepo.sentMessages.last, contains('resilient'));

      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
      tutor.dispose();
    },
  );

  testWidgets(
    'VocabularyFlipCardItem blocks lookup on front side and enables lookup on back side',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['journey'] = {
          'word': 'journey',
          'phonetic': '/ˈdʒɜːrni/',
          'meanings': [
            {'definition': 'hành trình', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'learner',
        isCurrent: () => true,
      );
      final flipController = FlipCardController();
      final item = VocabularyReviewItem({
        'id': 'rev-1',
        'state': 'NEW',
        'word': {
          'id': 'w1',
          'english': 'journey',
          'meaning': 'chuyến đi',
          'phonetic': '/ˈdʒɜːrni/',
          'partOfSpeech': 'Danh từ',
          'example': 'This journey changed my life.',
          'translation': 'Hành trình này đã thay đổi cuộc đời tôi.',
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'general',
            vocabulary: vocab,
            child: Scaffold(
              body: Center(
                child: VocabularyFlipCardItem(
                  item: item,
                  controller: flipController,
                  onFlipDone: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final frontScope = LookupScope.maybeUnlistenedOf(
        tester.element(find.text('journey').first),
      );
      expect(frontScope?.enabled, isFalse);

      await _longPressTextSlice(tester, 'journey', 'journey');
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      if (find.text('Định nghĩa').evaluate().isEmpty) {
        await tester.tap(find.text('Chạm để xem nghĩa'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Định nghĩa'), findsOneWidget);

      await _longPressTextSlice(
        tester,
        'This journey changed my life.',
        'journey',
      );
      expect(find.byTooltip('Đóng tra từ'), findsOneWidget);
      expect(find.text('hành trình'), findsOneWidget);

      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
    },
  );

  testWidgets(
    'inline AI card save error appears next to Lưu thẻ từ AI button without scrolling up',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..failSave = true
        ..dictionary['resilient'] = {
          'word': 'resilient',
          'phonetic': '/rɪˈzɪliənt/',
          'meanings': [
            {'definition': 'kiên cường', 'pos': 'Tính từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'learner',
        isCurrent: () => true,
      );
      final tutor = AiTutorController(
        repository: _CovTutorRepository(),
        accountId: 'learner',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showContextualWordLookup(
                  context: context,
                  word: 'resilient',
                  sentence: 'She is resilient.',
                  source: 'reading',
                  vocabulary: vocab,
                  tutor: tutor,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hỏi AI'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Lưu từ').last);
      await tester.tap(find.text('Lưu từ').last);
      await tester.pumpAndSettle();

      expect(find.text('Không thể lưu từ lúc này.'), findsOneWidget);

      await tester.tap(find.byTooltip('Đóng').last);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
      tutor.dispose();
    },
  );
}
