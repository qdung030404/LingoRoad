import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_cards.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_read_aloud_page.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_repository.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAiTutorRepository implements AiTutorRepository {
  _StubAiTutorRepository({Map<String, dynamic>? scoreResponse})
    : _scoreResponse =
          scoreResponse ??
          const {
            'overall': 78,
            'accuracy': 82,
            'fluency': 74,
            'completeness': 91,
            'words': [
              {'word': 'Sustainable', 'accuracyScore': 62},
              {'word': 'energy', 'accuracyScore': 79},
              {'word': 'matters', 'score': 93},
            ],
          };

  final Map<String, dynamic> _scoreResponse;

  @override
  Future<TutorSuggestionsResult> fetchSuggestions() async =>
      const TutorSuggestionsResult(
        currentCefr: 'B1',
        remainingDailyQuota: 19,
        dailyLimit: 20,
        suggestions: [],
      );

  @override
  Future<TutorChatResult> sendMessage({
    required String message,
    String? quickAction,
    required List<Map<String, String>> history,
    Map<String, dynamic>? wordContext,
  }) async => const TutorChatResult(
    status: 'ok',
    replyVi: 'Đã giải thích.',
    remainingDailyQuota: 18,
  );

  @override
  Future<Map<String, dynamic>> scoreReadAloud({
    required String filePath,
    required String promptText,
  }) async => _scoreResponse;
}

class _StubSpeakingRecorder implements SpeakingRecorder {
  @override
  Stream<double> get amplitudes => const Stream<double>.empty();

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start() async {}

  @override
  Future<String?> stop() async => '/tmp/read_aloud_sample.wav';

  @override
  Future<void> clear() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'Smart cards and Read Aloud modules respect line limits, re-export public APIs, and avoid persona-lingo.jpg',
    () {
      final limits = <String, int>{
        'lib/features/ai_tutor/ai_tutor_cards.dart': 450,
        'lib/features/ai_tutor/ai_tutor_quiz_card.dart': 450,
        'lib/features/ai_tutor/ai_tutor_practice_cards.dart': 450,
        'lib/features/ai_tutor/ai_tutor_action_cards.dart': 450,
        'lib/features/ai_tutor/ai_tutor_drill_cards.dart': 450,
        'lib/features/ai_tutor/ai_tutor_roleplay_card.dart': 450,
        'lib/features/ai_tutor/ai_tutor_read_aloud_page.dart': 700,
      };

      for (final entry in limits.entries) {
        final file = File(entry.key);
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Expected ${entry.key} to exist',
        );
        final content = file.readAsStringSync();
        final lineCount = content
            .replaceFirst(RegExp(r'\r?\n$'), '')
            .split(RegExp(r'\r?\n'))
            .length;
        expect(
          lineCount,
          lessThan(entry.value),
          reason: '${entry.key} has $lineCount lines (limit < ${entry.value})',
        );
        expect(lineCount, lessThan(800));
        expect(content.contains('persona-lingo.jpg'), isFalse);
      }
    },
  );

  testWidgets(
    'TutorVocabCardView plays TTS for word and example, styles IPA pill, and lays out horizontal actions in wordFocus mode',
    (tester) async {
      final spoken = <String>[];
      var skipped = false;
      var saved = false;

      const vocabCard = TutorVocabCard(
        word: 'sustainable',
        phonetic: '/səˈsteɪ.nə.bəl/',
        partOfSpeech: 'adj',
        cefr: 'B2',
        meaningVi: 'bền vững',
        exampleEn: 'Sustainable habits protect nature.',
        exampleVi: 'Thói quen bền vững bảo vệ thiên nhiên.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: TutorVocabCardView(
                card: vocabCard,
                onSpeak: (text) async => spoken.add(text),
                onSkipSave: () => skipped = true,
                onSaveWord: () => saved = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final phoneticContainer = tester.widget<Container>(
        find.byKey(const Key('tutorVocabPhoneticPill')),
      );
      final phoneticDeco = phoneticContainer.decoration! as BoxDecoration;
      expect(phoneticDeco.color, AppColors.grey25);
      expect(find.text('/səˈsteɪ.nə.bəl/'), findsOneWidget);
      expect(find.byKey(const Key('tutorVocabPosBadge')), findsOneWidget);

      final exampleBox = tester.widget<Container>(
        find.byKey(const Key('tutorVocabExampleBox')),
      );
      final exampleDeco = exampleBox.decoration! as BoxDecoration;
      expect(exampleDeco.color, AppColors.grey25);

      await tester.tap(find.byKey(const Key('tutorVocabSpeakWordButton')));
      await tester.pumpAndSettle();
      expect(spoken, ['sustainable']);

      await tester.tap(find.byKey(const Key('tutorVocabSpeakExampleButton')));
      await tester.pumpAndSettle();
      expect(spoken, ['sustainable', 'Sustainable habits protect nature.']);

      final skipRect = tester.getRect(
        find.byKey(const Key('tutorVocabSkipButton')),
      );
      final saveRect = tester.getRect(
        find.byKey(const Key('tutorVocabSaveButton')),
      );
      expect((skipRect.center.dy - saveRect.center.dy).abs(), lessThan(1.0));
      expect(skipRect.left, lessThan(saveRect.left));

      await tester.tap(find.byKey(const Key('tutorVocabSkipButton')));
      await tester.tap(find.byKey(const Key('tutorVocabSaveButton')));
      expect(skipped, isTrue);
      expect(saved, isTrue);
    },
  );

  testWidgets(
    'TutorLessonCardView localizes all skill badges in Vietnamese and renders cleanly even when onStartLesson is null',
    (tester) async {
      const expectations = <String, String>{
        'GRAMMAR': 'Ngữ pháp',
        'READING': 'Đọc hiểu',
        'LISTENING': 'Nghe hiểu',
        'SPEAKING': 'Luyện nói',
        'WRITING': 'Luyện viết',
      };

      for (final entry in expectations.entries) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TutorLessonCardView(
                card: TutorLessonCard(
                  lessonId: 'l-${entry.key}',
                  title: 'Bài học ${entry.value}',
                  kind: entry.key,
                  cefr: 'B1',
                  reasonVi: 'Phù hợp mục tiêu tuần này.',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text(entry.key), findsNothing);
        expect(find.text('CEFR B1'), findsOneWidget);
        expect(find.text('Bài học ${entry.value}'), findsOneWidget);
        expect(find.text('Phù hợp mục tiêu tuần này.'), findsOneWidget);
        expect(find.byKey(const Key('tutorLessonStartButton')), findsNothing);
      }

      var started = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TutorLessonCardView(
              card: const TutorLessonCard(
                lessonId: 'l-open',
                title: 'Thì hiện tại hoàn thành',
                kind: 'GRAMMAR',
                cefr: 'A2',
                reasonVi: 'Ôn tập cấu trúc vừa sai.',
              ),
              onStartLesson: () => started = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mở bài học'), findsOneWidget);
      await tester.tap(find.text('Mở bài học'));
      expect(started, isTrue);
    },
  );

  testWidgets(
    'TutorMiniQuizView renders 5-segment progress bar, A/B/C/D option badges, and wrong-answers follow-up CTA',
    (tester) async {
      final quizzes = List<TutorMiniQuiz>.generate(
        5,
        (i) => TutorMiniQuiz(
          topic: 'Grammar',
          question: 'Question number ${i + 1}?',
          options: ['Opt A${i + 1}', 'Opt B${i + 1}', 'Opt C${i + 1}', 'Opt D${i + 1}'],
          correctIndex: 0,
          explanationVi: 'Giải thích câu ${i + 1}.',
        ),
      );

      final answers = <int, int>{};
      var currentIndex = 0;
      String? followUpPrompt;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TutorMiniQuizView(
                  quizzes: quizzes,
                  quizAnswers: answers,
                  currentIndex: currentIndex,
                  onSelectOption: (qIdx, optIdx) {
                    setState(() => answers[qIdx] = optIdx);
                  },
                  onNextQuestion: () {
                    setState(() => currentIndex += 1);
                  },
                  onAskFollowUp: (prompt) => followUpPrompt = prompt,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('miniQuizSegmentedProgressBar')),
        findsOneWidget,
      );
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);

      Color segmentColor(int index) {
        final box = tester.widget<AnimatedContainer>(
          find.byKey(Key('miniQuizSegment_$index')),
        );
        return (box.decoration! as BoxDecoration).color!;
      }

      // Initial state: Q1 active, Q2..Q5 pending
      expect(segmentColor(0), AppColors.primary500);
      expect(segmentColor(1), AppColors.grey100);

      // Q1: answer correctly (A)
      await tester.tap(find.text('Opt A1'));
      await tester.pumpAndSettle();
      expect(find.text('Chính xác!'), findsOneWidget);
      expect(segmentColor(0), AppColors.success100);

      await tester.tap(find.text('Câu tiếp theo (2/5)'));
      await tester.pumpAndSettle();
      expect(segmentColor(1), AppColors.primary500);

      // Q2: answer wrongly (B)
      await tester.tap(find.text('Opt B2'));
      await tester.pumpAndSettle();
      expect(segmentColor(1), AppColors.error100);
      await tester.tap(find.text('Câu tiếp theo (3/5)'));
      await tester.pumpAndSettle();

      // Q3: answer correctly (A)
      await tester.tap(find.text('Opt A3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Câu tiếp theo (4/5)'));
      await tester.pumpAndSettle();

      // Q4: answer wrongly (C)
      await tester.tap(find.text('Opt C4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Câu tiếp theo (5/5)'));
      await tester.pumpAndSettle();

      // Q5: answer correctly (A)
      await tester.tap(find.text('Opt A5'));
      await tester.pumpAndSettle();

      expect(find.text('Hoàn thành: 3/5 câu đúng!'), findsOneWidget);
      final explainBtn = find.byKey(const Key('miniQuizExplainWrongButton'));
      expect(explainBtn, findsOneWidget);
      expect(find.text('Nhờ LingoRoad giải thích các câu sai'), findsOneWidget);

      await tester.tap(explainBtn);
      await tester.pumpAndSettle();
      expect(followUpPrompt, isNotNull);
      expect(followUpPrompt, contains('Câu 2'));
      expect(followUpPrompt, contains('Opt B2'));
      expect(followUpPrompt, contains('Câu 4'));
      expect(followUpPrompt, contains('Opt C4'));
    },
  );

  testWidgets(
    'TutorPracticePromptCardView shows TTS sample button only for SPEAKING_READ_ALOUD and preserves choice chip labels',
    (tester) async {
      final spoken = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  TutorLessonSkillChoiceCard(onChooseSkill: (_, _) {}),
                  TutorSkillChoiceCard(onChooseSkill: (_, _) {}),
                  TutorTopicChoiceCard(onRandomTopic: () {}),
                  TutorPracticePromptCardView(
                    card: const TutorPracticePromptCard(
                      skill: 'SPEAKING_READ_ALOUD',
                      cefr: 'B1',
                      title: 'Clean Energy',
                      promptEn: 'Solar power helps reduce carbon emissions.',
                      hintsVi: ['Đọc rõ âm cuối emissions'],
                      suggestedWords: ['solar', 'emissions'],
                    ),
                    onStartPractice: () {},
                    onSpeak: (text) async => spoken.add(text),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in [
        'Ngữ pháp',
        'Đọc hiểu',
        'Nghe hiểu',
        'AI tự chọn',
        'Luyện Viết',
        'Nói: Đọc đoạn văn',
        'Nói: Hội thoại AI',
        'Chủ đề ngẫu nhiên',
        'Luyện ngay',
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      final speakBtn = find.byKey(const Key('tutorPracticePromptSpeakButton'));
      expect(speakBtn, findsOneWidget);
      await tester.tap(speakBtn);
      await tester.pumpAndSettle();
      expect(spoken, ['Solar power helps reduce carbon emissions.']);
    },
  );

  testWidgets(
    'AiTutorReadAloudPage replaces AppBar, stops TTS on record & dispose, renders 3 component metrics, and highlights weak words < 70 with tap-to-speak',
    (tester) async {
      final controller = AiTutorController(
        repository: _StubAiTutorRepository(),
        accountId: 'acc-read-aloud',
        isCurrent: () => true,
      );
      await controller.initialize();

      final spoken = <String>[];
      var stopCalls = 0;

      const card = TutorPracticePromptCard(
        skill: 'SPEAKING_READ_ALOUD',
        cefr: 'B1',
        title: 'Green Future',
        promptEn: 'Sustainable energy matters.',
        hintsVi: ['Nhấn trọng âm âm tiết thứ hai của sustainable'],
        suggestedWords: ['sustainable'],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AiTutorReadAloudPage(
            card: card,
            controller: controller,
            accountId: 'acc-read-aloud',
            recorder: _StubSpeakingRecorder(),
            onSpeak: (text) async => spoken.add(text),
            onStopSpeak: () async => stopCalls += 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Uses clean FigmaPage header instead of Material AppBar
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Luyện nói · B1'), findsOneWidget);

      // Tap "Nghe mẫu"
      final sampleBtn = find.byKey(const Key('readAloudListenSampleButton'));
      expect(sampleBtn, findsOneWidget);
      await tester.tap(sampleBtn);
      await tester.pumpAndSettle();
      expect(spoken, ['Sustainable energy matters.']);

      // Tapping "Bắt đầu ghi âm" immediately stops TTS
      await tester.tap(find.text('Bắt đầu ghi âm'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(stopCalls, 1);
      expect(find.text('Đang ghi âm...'), findsOneWidget);

      // Stop & score
      await tester.tap(find.text('Dừng & Chấm điểm'));
      await tester.pumpAndSettle();

      expect(find.text('Kết quả phát âm: 78/100'), findsOneWidget);
      expect(find.text('Chính xác'), findsOneWidget);
      expect(find.text('82'), findsOneWidget);
      expect(find.text('Trôi chảy'), findsOneWidget);
      expect(find.text('74'), findsOneWidget);
      expect(find.text('Đầy đủ'), findsOneWidget);
      expect(find.text('91'), findsOneWidget);

      // Word map coloring: weak word < 70 ('Sustainable': 62) uses error0 bg & bold error200 text
      final weakChipInk = find.byKey(const Key('readAloudWordChip_0'));
      expect(weakChipInk, findsOneWidget);
      final weakMaterial = tester.widget<Material>(
        find
            .ancestor(of: weakChipInk, matching: find.byType(Material))
            .first,
      );
      expect(weakMaterial.color, AppColors.error0);

      final weakText = tester.widget<Text>(
        find.descendant(
          of: weakChipInk,
          matching: find.text('Sustainable'),
        ),
      );
      expect(weakText.style?.color, AppColors.error200);
      expect(weakText.style?.fontWeight, FontWeight.w700);

      // Medium word (79) uses warning0 & good word (93) uses success0
      final mediumChipInk = find.byKey(const Key('readAloudWordChip_1'));
      final mediumMaterial = tester.widget<Material>(
        find
            .ancestor(of: mediumChipInk, matching: find.byType(Material))
            .first,
      );
      expect(mediumMaterial.color, AppColors.warning0);

      final goodChipInk = find.byKey(const Key('readAloudWordChip_2'));
      final goodMaterial = tester.widget<Material>(
        find
            .ancestor(of: goodChipInk, matching: find.byType(Material))
            .first,
      );
      expect(goodMaterial.color, AppColors.success0);

      // Tapping weak word plays its pronunciation via TTS
      await tester.ensureVisible(weakChipInk);
      await tester.tap(weakChipInk);
      await tester.pumpAndSettle();
      expect(spoken.last, 'Sustainable');

      // Disposing the page stops TTS cleanly
      final stopsBeforeDispose = stopCalls;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(stopCalls, greaterThan(stopsBeforeDispose));

      // Disposing immediately before ever starting recording does not throw Ticker errors
      await tester.pumpWidget(
        MaterialApp(
          home: AiTutorReadAloudPage(
            card: card,
            controller: controller,
            accountId: 'acc-read-aloud',
            recorder: _StubSpeakingRecorder(),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
