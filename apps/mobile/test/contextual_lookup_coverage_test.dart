import 'dart:async';

import 'package:flip_card/flip_card_controller.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_read_aloud_page.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/learning/learning_attempt_result.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/reading_word_lookup_sheet.dart';
import 'package:mobile/features/learning/writing_evaluation_result_page.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_task_page.dart';
import 'package:mobile/features/placement/placement_pages.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_pages.dart';
import 'package:mobile/features/speaking/speaking_repository.dart'
    show ConversationSettings;
import 'package:mobile/features/speaking/speaking_word_sound_sheet.dart';
import 'package:mobile/features/speaking/voice_conversation_page.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_models.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'package:mobile/features/vocabulary/widgets/vocabulary_flip_card_item.dart';
import 'package:mobile/shared/contextual_lookup_text.dart';

import 'speaking_workflow_test.dart' show FakeRecorder, FakeSpeakingRepository;
import 'test_helpers.dart';
import 'voice_conversations_test.dart' show ConversationRepository;

class _CovVocabularyRepository implements VocabularyRepository {
  final Map<String, Json> dictionary = {};
  final List<String> lookedUp = [];
  final List<String> savedSources = [];
  bool failSave = false;

  @override
  Future<Json> uploadImage(String filePath) =>
      throw UnsupportedError('Unexpected upload');

  @override
  Future<Json> request(String method, String path, {Json? body}) async {
    final uri = Uri.parse(path);
    if (method == 'GET' && uri.path == '/vocabulary/lookup') {
      final word = uri.queryParameters['word'] ?? '';
      lookedUp.add(word);
      return dictionary[word.toLowerCase()] ?? {};
    }
    if (method == 'GET' &&
        (path == '/vocabulary/reading-words' ||
            path.startsWith('/vocabulary/lesson-words/'))) {
      final source = path == '/vocabulary/reading-words'
          ? 'reading'
          : path.replaceFirst('/vocabulary/lesson-words/', '');
      return {
        'deck': {
          'id': '$source-deck',
          'name': VocabularyController.deckNameForSource(source),
        },
        'items': <Json>[],
      };
    }
    if (method == 'POST' &&
        (path == '/vocabulary/reading-words' ||
            path.startsWith('/vocabulary/lesson-words/'))) {
      if (failSave) {
        throw const ApiFailure('Không thể lưu từ lúc này.');
      }
      final source = path == '/vocabulary/reading-words'
          ? 'reading'
          : path.replaceFirst('/vocabulary/lesson-words/', '');
      savedSources.add(source);
      final entry = Map<String, dynamic>.from(body ?? const {});
      return {
        'receipt': {'commandId': entry['commandId']},
        'deck': {
          'id': '$source-deck',
          'name': VocabularyController.deckNameForSource(source),
        },
        'word': {
          'id': 'w-${savedSources.length}',
          'english': entry['english'],
          'meaning': entry['meaning'],
        },
        'alreadyExisted': false,
      };
    }
    if (method == 'GET' && path.startsWith('/vocabulary/decks')) {
      return {'items': <Json>[], 'nextCursor': null};
    }
    if (method == 'GET' && path == '/vocabulary/summary') {
      return {'deckCount': 1, 'wordCount': 0, 'dueCount': 0, 'masteredCount': 0};
    }
    return {};
  }
}

class _CovTutorRepository implements AiTutorRepository {
  final List<String> sentMessages = [];
  final List<String?> sentActions = [];
  Completer<Json>? pendingReadAloudScore;

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      const TutorSuggestionsResult(
        currentCefr: 'B1',
        remainingDailyQuota: 19,
        dailyLimit: 20,
        suggestions: [
          TutorSuggestion(
            id: 'vocab',
            label: 'Giải thích từ',
            prompt: 'Giải thích từ vựng',
            quickAction: 'VOCAB_EXPLAIN',
          ),
        ],
      );

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async {
    sentMessages.add(message);
    sentActions.add(quickAction);
    return const TutorChatResult(
      status: 'ok',
      replyVi: 'Từ resilient friend mang nghĩa tích cực.',
      remainingDailyQuota: 18,
      vocabCard: TutorVocabCard(
        word: 'resilient',
        phonetic: '/rɪˈzɪliənt/',
        partOfSpeech: 'adjective',
        cefr: 'B2',
        meaningVi: 'kiên cường, mau phục hồi',
        exampleEn: 'She stayed resilient during hard times.',
        exampleVi: 'Cô ấy vẫn kiên cường trong lúc khó khăn.',
      ),
    );
  }

  @override
  Future<Json> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async {
    if (pendingReadAloudScore != null) {
      return pendingReadAloudScore!.future;
    }
    return {
      'overall': 88,
      'accuracy': 90,
      'fluency': 86,
      'completeness': 88,
      'feedbackVi': 'Đọc rõ ràng.',
    };
  }
}

class _CovLearningRepository implements LearningRepository {
  _CovLearningRepository(this._attempt);
  final LearningAttempt _attempt;

  @override
  Future<Json> catalogue() async => {'items': []};
  @override
  Future<Json> lesson(String lessonId) async => _attempt.lesson.json;
  @override
  Future<Json> summary() async => {};
  @override
  Future<LearningAttempt> attempt(String id) async => _attempt;
  @override
  Future<LearningAttempt> start(String lessonId) async => _attempt;
  @override
  Future<LearningAttempt> progress(String id, Json body) async => _attempt;
  @override
  Future<LearningAttempt> check(String id, String questionId, Json body) async =>
      _attempt;
  @override
  Future<LearningAttempt> submit(String id, int version) async => _attempt;
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<Json> explainAnswer(String id, String questionId) async => {};
  @override
  Future<Json> history({String? kind, String? cursor}) async => {'items': []};
  @override
  Future<void> hideHistory(String id) async {}
  @override
  Future<void> hideHistoryBatch(List<String> ids) async {}
  @override
  String audioUrl(String path) => path;
}

class _PendingCreateConversationRepository extends ConversationRepository {
  Completer<Json>? pendingCreate;

  @override
  Future<Json> createConversation(
    String topicId,
    String requestId, {
    ConversationSettings? settings,
  }) async {
    createCalls++;
    if (pendingCreate != null) {
      return pendingCreate!.future;
    }
    return super.createConversation(topicId, requestId, settings: settings);
  }
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 2.5;
  tester.view.physicalSize = const Size(1080, 2400);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _longPressTextSlice(
  WidgetTester tester,
  String fullText,
  String target, {
  bool settle = true,
  bool tap = false,
}) async {
  final finder = find.byWidgetPredicate((widget) {
    if (widget is RichText) {
      return widget.text.toPlainText() == fullText;
    }
    return false;
  });
  expect(finder, findsAtLeastNWidgets(1));
  final paragraph = tester.renderObject<RenderParagraph>(finder.last);
  final start = fullText.indexOf(target);
  expect(start, greaterThanOrEqualTo(0));
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + target.length),
  );
  final center = paragraph.localToGlobal(boxes.first.toRect().center);
  if (tap) {
    await tester.tapAt(center);
  } else {
    final gesture = await tester.startGesture(center);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 80));
    await gesture.up();
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void _mockAudioChannels() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'xyz.luan/audioplayers.global',
    'xyz.luan/audioplayers.global/events',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
  }
  messenger.setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers'),
    (call) async {
      if (call.method == 'create') {
        final id = (call.arguments as Map)['playerId'];
        messenger.setMockMethodCallHandler(
          MethodChannel('xyz.luan/audioplayers/events/$id'),
          (_) async => null,
        );
      }
      return null;
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _mockAudioChannels();
  });

  testWidgets(
    'showCompactWordSheet renders pronunciation details cleanly without Nghĩa nhanh card',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['friends'] = {
          'word': 'friends',
          'lemma': 'friend',
          'phonetic': '/frendz/',
          'meanings': [
            {'definition': 'những người bạn', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'tester',
        isCurrent: () => true,
      );
      final tutor = AiTutorController(
        repository: _CovTutorRepository(),
        accountId: 'tester',
        isCurrent: () => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'speaking',
            vocabulary: vocab,
            tutor: tutor,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showCompactWordSheet(
                      context,
                      word: const {
                        'word': 'friends',
                        'phonetic': 'frendz',
                        'accuracy': 68,
                      },
                      issues: const {},
                      isIpa: false,
                      inlineDetails: false,
                      useSharedScoreLayout: true,
                      canPlayLocal: false,
                    ),
                    child: const Text('Inspect word'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Inspect word'));
      await tester.pumpAndSettle();
      expect(find.text('friends'), findsOneWidget);
      expect(find.text('68.0'), findsOneWidget);
      expect(find.text('Nghĩa nhanh'), findsNothing);
      expect(find.text('Hỏi AI'), findsNothing);
      expect(vocabRepo.lookedUp, isEmpty);

      await tester.tap(find.byTooltip('Đóng chi tiết'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
      tutor.dispose();
    },
  );

  testWidgets(
    'LearningAttemptResultView -> PracticeReviewPage -> ListeningTranscript inherits LookupScope via previewPush',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['museum'] = {
          'word': 'museum',
          'phonetic': '/mjuːˈziːəm/',
          'meanings': [
            {'definition': 'bảo tàng', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'reader',
        isCurrent: () => true,
      );
      final tutor = AiTutorController(
        repository: _CovTutorRepository(),
        accountId: 'reader',
        isCurrent: () => true,
      );
      final attempt = LearningAttempt({
        'id': 'attempt-listening',
        'version': 1,
        'status': 'SUBMITTED',
        'lesson': {
          'id': 'lesson-listen',
          'title': 'City Museum',
          'kind': 'LISTENING',
          'cefrLevel': 'A2',
        },
        'position': {'phase': 'RESULT', 'index': 0},
        'content': {
          'transcriptSegments': [
            {
              'id': 'seg-1',
              'speaker': 'Anna',
              'text': 'We visited the museum yesterday.',
              'translationVi': 'Chúng tôi đã thăm bảo tàng hôm qua.',
              'startMs': 0,
              'endMs': 2500,
            },
          ],
        },
        'questions': [
          {
            'id': 'q0',
            'prompt': 'Where did they go?',
            'options': [
              {'id': 'a', 'text': 'The museum'},
              {'id': 'b', 'text': 'The park'},
            ],
          },
        ],
        'answers': [
          {'questionId': 'q0', 'optionId': 'a', 'isCorrect': true},
        ],
        'result': {'correctCount': 1, 'totalQuestions': 1},
      });
      final owner = LearningController(
        repository: _CovLearningRepository(attempt),
        accountId: 'reader',
        vocabulary: vocab,
        aiTutor: tutor,
      );
      final attemptController = LearningAttemptController(owner: owner);
      await attemptController.load(attemptId: 'attempt-listening');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningAttemptResultView(
            owner: owner,
            attempt: attempt,
            controller: attemptController,
            audio: null,
            onLeave: () async {},
            onRetryStandard: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xem lại đáp án'));
      await tester.pumpAndSettle();
      expect(find.text('Xem lại câu 1/1'), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bản chép lời'));
      await tester.pumpAndSettle();

      await _longPressTextSlice(
        tester,
        'We visited the museum yesterday.',
        'museum',
      );
      expect(find.byTooltip('Đóng tra từ'), findsOneWidget);
      expect(find.text('bảo tàng'), findsOneWidget);
      expect(find.text('Đổi bộ'), findsNothing);

      await tester.ensureVisible(find.text('Lưu từ'));
      await tester.tap(find.text('Lưu từ'));
      await tester.pumpAndSettle();
      expect(find.text('Từ vựng Bài nghe'), findsOneWidget);
      await tester.tap(find.text('Từ vựng Bài nghe'));
      await tester.pumpAndSettle();
      expect(vocabRepo.savedSources, ['listening']);

      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
      tutor.dispose();
      attemptController.dispose();
      owner.dispose();
    },
  );

  testWidgets('tap on the Writing prompt shows the curated club meaning', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    final repository = _CovVocabularyRepository()
      ..dictionary['club'] = {
        'word': 'club',
        'meanings': [
          {'definition': 'Dùi cui', 'pos': 'Danh từ'},
        ],
      };
    final vocabulary = VocabularyController(
      repository: repository,
      accountId: 'writer',
      isCurrent: () => true,
    );
    final item = WritingPracticeItem.defaultItems.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LookupScope(
          vocabulary: vocabulary,
          child: WritingTaskPage(model: PreviewModel(), item: item),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _longPressTextSlice(tester, item.prompt, 'club', tap: true);
    expect(find.text('câu lạc bộ'), findsOneWidget);
    expect(find.text('Dùi cui'), findsNothing);
  });

  testWidgets(
    'WritingTaskPage & WritingEvaluationResultPage support lookup with source writing while TextField stays editable',
    (tester) async {
      _usePhoneViewport(tester);
      final vocabRepo = _CovVocabularyRepository()
        ..dictionary['commute'] = {
          'word': 'commute',
          'phonetic': '/kəˈmjuːt/',
          'meanings': [
            {'definition': 'đi lại hàng ngày', 'pos': 'Động từ'},
          ],
        }
        ..dictionary['clarity'] = {
          'word': 'clarity',
          'phonetic': '/ˈklærəti/',
          'meanings': [
            {'definition': 'sự rõ ràng', 'pos': 'Danh từ'},
          ],
        };
      final vocab = VocabularyController(
        repository: vocabRepo,
        accountId: 'writer',
        isCurrent: () => true,
      );
      final model = PreviewModel(accountId: 'writer');
      final item = WritingPracticeItem.fromJson({
        'id': 'w1',
        'prompt': 'Describe your daily commute to work.',
        'rubricCriteria': {
          'wordCount': {'min': 40, 'max': 80},
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'writing',
            vocabulary: vocab,
            child: WritingTaskPage(model: model, item: item),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _longPressTextSlice(
        tester,
        'Describe your daily commute to work.',
        'commute',
      );
      expect(find.text('đi lại hàng ngày'), findsOneWidget);
      await tester.tap(find.text('Lưu từ'));
      await tester.pumpAndSettle();
      expect(find.text('Lưu vào bộ từ vựng'), findsOneWidget);
      expect(find.text('Từ vựng Luyện viết'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng chọn bộ từ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'I commute by bus.');
      await tester.longPress(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Đóng tra từ'), findsNothing);

      final result = WritingEvaluationResult.fromJson({
        'levelEvaluation': {
          'status': 'MEETS_EXPECTATIONS',
          'summaryVi': 'Bài viết đạt chuẩn.',
          'encouragementVi': 'Tiếp tục phát huy!',
        },
        'feedback': [
          {
            'originalSentence': 'I go bus.',
            'issueVi': 'Thiếu giới từ.',
            'suggestion': 'Improve clarity by saying I travel by bus.',
            'explanationVi': 'Dùng travel by bus để tự nhiên hơn.',
          },
        ],
        'overallCommentVi': 'Tốt.',
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LookupScope(
            enabled: true,
            defaultSource: 'writing',
            vocabulary: vocab,
            child: WritingEvaluationResultPage(
              result: result,
              prompt: item.prompt,
              essay: 'I commute by bus.',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _longPressTextSlice(
        tester,
        'Improve clarity by saying I travel by bus.',
        'clarity',
      );
      expect(find.text('sự rõ ràng'), findsOneWidget);
      await tester.tap(find.text('Lưu từ'));
      await tester.pumpAndSettle();
      expect(find.text('Lưu vào bộ từ vựng'), findsOneWidget);
      expect(find.text('Từ vựng Luyện viết'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng chọn bộ từ'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Đóng tra từ'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      vocab.dispose();
      model.dispose();
    },
  );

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
