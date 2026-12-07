import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/learning/learning_controller.dart';
import 'package:mobile/features/learning/learning_history_page.dart';
import 'package:mobile/features/learning/learning_lesson_intro_page.dart';
import 'package:mobile/features/learning/learning_repository.dart';
import 'package:mobile/features/learning/progress_charts_widgets.dart';
import 'package:mobile/features/speaking/assessment_details.dart';
import 'package:mobile/features/speaking/conversation_assessment.dart';
import 'package:mobile/features/speaking/recording_waveform.dart';
import 'package:mobile/features/speaking/speaking_controller.dart';
import 'package:mobile/features/speaking/speaking_recorder.dart';
import 'package:mobile/features/speaking/speaking_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_controller.dart';
import 'package:mobile/features/vocabulary/vocabulary_pages.dart';
import 'package:mobile/features/vocabulary/vocabulary_repository.dart';
import 'package:mobile/features/vocabulary/vocabulary_review_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _buildPcm16Wav({
  required int frames,
  required int Function(int index) sampleAt,
  int sampleRate = 16000,
}) {
  final dataSize = frames * 2;
  final out = Uint8List(44 + dataSize);
  final view = ByteData.sublistView(out);
  out.setRange(0, 4, 'RIFF'.codeUnits);
  view.setUint32(4, 36 + dataSize, Endian.little);
  out.setRange(8, 16, 'WAVEfmt '.codeUnits);
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, 1, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  out.setRange(36, 40, 'data'.codeUnits);
  view.setUint32(40, dataSize, Endian.little);
  for (var i = 0; i < frames; i++) {
    view.setInt16(44 + i * 2, sampleAt(i), Endian.little);
  }
  return out;
}

class _StubSpeakingRecorder implements SpeakingRecorder {
  _StubSpeakingRecorder(this.path);
  final String path;
  final _amps = StreamController<double>.broadcast();
  @override
  Stream<double> get amplitudes => _amps.stream;
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start() async {}
  @override
  Future<String?> stop() async => path;
  @override
  Future<void> clear() async {}
  @override
  Future<void> dispose() => _amps.close();
}

class _StubSpeakingRepo implements SpeakingRepository {
  int createCalls = 0;
  int uploadCalls = 0;
  @override
  Future<Json> prompts({String mode = 'READ_ALOUD', String? topicId}) async => {
    'items': [
      {'id': 'p1', 'mode': mode, 'sentence': 'My name is Anna'},
    ],
  };
  @override
  Future<Json> create(String promptId, String clientRequestId) async {
    createCalls++;
    return {'id': 's1', 'status': 'CREATED'};
  }
  @override
  Future<Json> upload(String submissionId, String filePath) async {
    uploadCalls++;
    return {'id': submissionId, 'status': 'SUCCEEDED'};
  }
  @override
  Future<Json> submission(String submissionId) async => {'id': submissionId};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SearchVocabRepo implements VocabularyRepository {
  @override
  Future<Json> request(
    String method,
    String path, {
    Json? body,
    bool idempotent = false,
  }) async {
    final uri = Uri.parse(path);
    if (uri.path == '/vocabulary/decks') {
      final q = (uri.queryParameters['query'] ?? '').toLowerCase();
      final all = [
        {
          'id': 'deck-travel',
          'name': 'Du lịch & Lữ hành',
          'version': 1,
          'totalWords': 2,
          'rememberedWords': 1,
          'needsReviewWords': 1,
        },
      ];
      return {
        'items': q.isEmpty
            ? all
            : all
                  .where((d) => (d['name'] as String).toLowerCase().contains(q))
                  .toList(),
      };
    }
    if (uri.path == '/vocabulary/decks/deck-travel/words') {
      final q = (uri.queryParameters['query'] ?? '').toLowerCase();
      final words = [
        {
          'id': 'w-passport',
          'deckId': 'deck-travel',
          'english': 'passport',
          'meaning': 'hộ chiếu',
          'phonetic': '/ˈpɑːspɔːt/',
          'learningState': 'REMEMBERED',
          'version': 1,
        },
      ];
      return {
        'items': words
            .where(
              (w) =>
                  (w['english'] as String).toLowerCase().contains(q) ||
                  (w['meaning'] as String).toLowerCase().contains(q),
            )
            .toList(),
      };
    }
    if (uri.path == '/vocabulary/lookup') {
      final word = (uri.queryParameters['word'] ?? '').toLowerCase();
      if (word == 'serendipity') {
        return {
          'word': 'serendipity',
          'phonetic': '/ˌser.ənˈdɪp.ə.ti/',
          'meanings': [
            {'pos': 'noun', 'definition': 'sự tình cờ may mắn'},
          ],
        };
      }
      return {};
    }
    if (uri.path == '/vocabulary/curated-topics') {
      return {'items': const <Json>[]};
    }
    return {};
  }

  @override
  Future<Json> uploadImage(String filePath) async => {};
}

class _ReviewBackVocabRepo implements VocabularyRepository {
  final Completer<void> batchGate = Completer<void>();
  int batchSubmitCalls = 0;
  bool batchSubmitted = false;

  Json _item(String id, String english, String meaning, String state) => {
    'id': id,
    'state': state,
    'word': {
      'id': 'w-$id',
      'deckId': 'deck-travel',
      'english': english,
      'meaning': meaning,
      'phonetic': '/t/',
      'learningState': state == 'REVIEWED' ? 'NEEDS_REVIEW' : 'REMEMBERED',
      'version': 1,
      'contentVersion': 1,
    },
  };

  Json _attemptJson({required bool afterHard}) {
    final first = _item(
      'it-1',
      'relocate',
      'chuyển chỗ ở',
      afterHard ? 'REVIEWED' : 'PENDING',
    );
    final second = _item('it-2', 'walk', 'đi bộ', 'PENDING');
    return {
      'id': 'att-1',
      'deckId': 'deck-travel',
      'deckSnapshot': {'name': 'Du lịch & Lữ hành'},
      'version': afterHard ? 2 : 1,
      'phase': 'FRONT',
      'status': 'IN_PROGRESS',
      'items': [first, second],
      'queue': afterHard ? ['it-2'] : ['it-1', 'it-2'],
      'currentItem': afterHard ? second : first,
      'counts': {
        'reviewedCount': afterHard ? 1 : 0,
        'skippedCount': 0,
        'totalCount': 2,
      },
    };
  }

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? body,
    bool idempotent = false,
  }) async {
    if (method == 'GET' && path == '/vocabulary/summary') {
      final remembered = batchSubmitted ? 19 : 20;
      return {
        'totals': {
          'totalWords': 20,
          'rememberedWords': remembered,
          'needsReviewWords': 20 - remembered,
          'reviewedWords': 20,
          'completedReviewCount': 1,
        },
        'decks': [
          {
            'id': 'deck-travel',
            'name': 'Du lịch & Lữ hành',
            'version': 1,
            'totalWords': 20,
            'rememberedWords': remembered,
            'needsReviewWords': 20 - remembered,
          },
        ],
        'hasMoreDecks': false,
        'curatedDecks': const <String, String>{},
      };
    }
    if (method == 'POST' && path == '/vocabulary/decks/deck-travel/reviews') {
      return {
        'receipt': {'commandId': body?['commandId']},
        'attempt': _attemptJson(afterHard: false),
      };
    }
    if (method == 'POST' && path == '/vocabulary/reviews/att-1/batch-submit') {
      batchSubmitCalls++;
      await batchGate.future;
      batchSubmitted = true;
      return {
        'receipt': {'commandId': body?['commandId']},
        'attempt': _attemptJson(afterHard: true),
      };
    }
    if (method == 'POST' && path == '/vocabulary/reviews/att-1/commands') {
      return {
        'receipt': {'commandId': body?['commandId']},
        'attempt': {
          ..._attemptJson(afterHard: batchSubmitted),
          'version': batchSubmitted ? 3 : 2,
        },
      };
    }
    return {};
  }

  @override
  Future<Json> uploadImage(String filePath) async => {};
}

class _StubLearningRepo implements LearningRepository {
  @override
  Future<Json> lesson(String lessonId) async => {
    'id': lessonId,
    'title': 'Everyday Introductions',
    'kind': 'READING',
    'cefrLevel': 'A1',
    'description': 'Đọc đoạn giới thiệu ngắn về Anna.',
    'estimatedMinutes': 5,
    'questionCount': 5,
    'content': {'keyVocabulary': const <Json>[]},
  };

  @override
  Future<Json> history({String? cursor, String? kind}) async => {
    'items': [
      {
        'id': 'att-read-1',
        'status': 'COMPLETED',
        'submittedAt': '2026-12-07T08:00:00Z',
        'result': {'correctCount': 5, 'totalQuestions': 5},
        'lesson': {'title': 'Everyday Introductions', 'kind': 'READING'},
      },
    ],
    'nextCursor': null,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Speaking WAV helpers & silence guard', () {
    test('computes exact WAV duration from bytes and file', () async {
      final wav = _buildPcm16Wav(frames: 48000, sampleAt: (_) => 0); // 3.0s
      expect(speakingWavDuration(wav), const Duration(seconds: 3));
      final dir = await Directory.systemTemp.createTemp('lingoroad-wav-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/sample.wav');
      await file.writeAsBytes(wav, flush: true);
      expect(await readSpeakingWavDuration(file.path), const Duration(seconds: 3));
    });

    test('rejects all-zero silence and stuck DC rail, accepts real speech wave', () {
      final silent = _buildPcm16Wav(frames: 1600, sampleAt: (_) => 0);
      final stuckDcRail = _buildPcm16Wav(frames: 1600, sampleAt: (_) => 32767);
      final sine = _buildPcm16Wav(
        frames: 1600,
        sampleAt: (i) => (math.sin(i * 0.2) * 2000).round(),
      );
      expect(speakingWavHasSpeechSignal(silent), isFalse);
      expect(speakingWavHasSpeechSignal(stuckDcRail), isFalse);
      expect(speakingWavHasSpeechSignal(sine), isTrue);
    });

    test('blocks sending silent recording while still allowing re-record', () async {
      SharedPreferences.setMockInitialValues({});
      final dir = await Directory.systemTemp.createTemp('lingoroad-ctrl-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/dc.wav');
      await file.writeAsBytes(
        _buildPcm16Wav(frames: 1600, sampleAt: (_) => -32768),
        flush: true,
      );
      final repo = _StubSpeakingRepo();
      final ctrl = SpeakingController(
        repository: repo,
        recorder: _StubSpeakingRecorder(file.path),
        accountId: 'acc',
        isCurrent: () => true,
        validateSpeechSignal: true,
      );
      addTearDown(ctrl.dispose);
      ctrl.prompt = {'id': 'p1', 'mode': 'READ_ALOUD', 'sentence': 'Hello'};

      await ctrl.start();
      await ctrl.stop();
      expect(ctrl.audioPath, file.path);
      expect(ctrl.error, SpeakingController.silentRecordingMessage);

      await ctrl.send();
      expect(repo.createCalls, 0);
      expect(repo.uploadCalls, 0);

      // Re-record must NOT be blocked by previous silent recording!
      await file.writeAsBytes(
        _buildPcm16Wav(
          frames: 1600,
          sampleAt: (i) => (math.sin(i * 0.25) * 3000).round(),
        ),
        flush: true,
      );
      await ctrl.start();
      expect(ctrl.recording, isTrue);
      await ctrl.stop();
      expect(ctrl.error, isNull);
    });
  });

  group('RecordingWaveform stuck 0 dBFS suppression', () {
    testWidgets('suppresses sustained flat 0 dBFS rail after 8 identical frames', (
      tester,
    ) async {
      final stream = StreamController<double>(sync: true);
      addTearDown(stream.close);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(body: RecordingWaveform(amplitudes: stream.stream)),
          ),
        ),
      );
      RecordingWaveformPainter painter() =>
          tester
              .widget<CustomPaint>(
                find.descendant(
                  of: find.byType(RecordingWaveform),
                  matching: find.byType(CustomPaint),
                ),
              )
              .painter! as RecordingWaveformPainter;

      // Single 0 dBFS peak remains full height.
      stream.add(0.0);
      await tester.pump();
      expect(painter().barHeight(31), 56);

      // After 8 identical consecutive 0 dBFS frames (emulator DC rail), collapse to floor.
      for (var i = 0; i < 7; i++) {
        stream.add(0.0);
      }
      await tester.pump();
      expect(painter().barHeight(31), 4);
      expect(painter().barHeight(25), 4);
    });
  });

  group('Roleplay task normalization & MissingBreak guard', () {
    test('reconciles contradictory legacy roleplay task row', () {
      final normalized = normalizeRoleplayTaskResults([
        {
          'id': 't1',
          'titleVi': 'Đề xuất giữ liên lạc',
          'completed': true,
          'quote': null,
          'feedbackVi': 'Bạn chưa đề xuất giữ liên lạc trong cuộc trò chuyện.',
        },
        {
          'id': 't2',
          'titleVi': 'Giới thiệu bản thân',
          'completed': true,
          'quote': 'My name is Hung.',
          'feedbackVi': 'Bạn đã giới thiệu bản thân rõ ràng.',
        },
      ]);
      expect(normalized[0]['completed'], isFalse);
      expect(normalized[1]['completed'], isTrue);
    });

    test('suppresses false-positive MissingBreak between unpunctuated words', () {
      final words = [
        {
          'word': 'Amy',
          'errorType': 'None',
          'prosody': {'missingBreakConfidence': 1.0},
        },
        {
          'word': 'is',
          'errorType': 'None',
          'prosody': {'missingBreakConfidence': 1.0},
        },
        {
          'word': 'my',
          'errorType': 'None',
          'prosody': {'missingBreakConfidence': 1.0},
        },
        {
          'word': 'friend',
          'errorType': 'None',
          'prosody': {'missingBreakConfidence': 1.0},
        },
        {
          'word': 'Today',
          'errorType': 'None',
          'prosody': {'missingBreakConfidence': 0.92},
        },
      ];
      final issues = speakingWordIssuesForReference(
        'Amy is my friend. Today',
        words,
      );
      expect(issues[0], isEmpty);
      expect(issues[1], isEmpty);
      expect(issues[2], isEmpty);
      expect(issues[3], isEmpty);
      expect(issues[4], {'MissingBreak'});
    });
  });

  group('VocabularyWordsTab unified search', () {
    testWidgets('finds saved word inside deck and quick dictionary entry', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final controller = VocabularyController(
        repository: _SearchVocabRepo(),
        accountId: 'tester',
        isCurrent: () => true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: VocabularyWordsTab(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Du lịch & Lữ hành'), findsOneWidget);

      // Search saved word 'passport' even when backend deck search returns empty.
      await tester.enterText(find.byKey(const Key('vocabularySearch')), 'passport');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Từ đã lưu (1)'), findsOneWidget);
      expect(find.text('hộ chiếu'), findsOneWidget);

      // Search dictionary word 'serendipity' not in any deck.
      await tester.enterText(
        find.byKey(const Key('vocabularySearch')),
        'serendipity',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Tra nhanh từ điển'), findsOneWidget);
      expect(find.text('sự tình cờ may mắn'), findsOneWidget);
    });
  });

  group('Codex QA report fixes (LR-01, LR-04, LR-05, LR-06)', () {
    testWidgets('ProgressRhythmCard totals activeSeconds matching Home floor and shows default goal note', (
      tester,
    ) async {
      final days7 = [
        for (var i = 0; i < 4; i++)
          ProgressDayEntry(
            date: '2026-12-0${i + 1}',
            weekdayLabel: 'T${i + 2}',
            dateShort: '0${i + 1}/12',
            dayNum: i + 1,
            minutes: 0,
            goalMinutes: 15,
            goalMet: false,
            lessons: 0,
            measured: true,
            activeSeconds: 0,
          ),
        const ProgressDayEntry(
          date: '2026-12-05',
          weekdayLabel: 'T4',
          dateShort: '05/12',
          dayNum: 5,
          minutes: 1,
          goalMinutes: 15,
          goalMet: false,
          lessons: 1,
          measured: true,
          hasActivity: true,
          activeSeconds: 30,
        ),
        const ProgressDayEntry(
          date: '2026-12-06',
          weekdayLabel: 'T6',
          dateShort: '06/12',
          dayNum: 6,
          minutes: 7,
          goalMinutes: 5,
          goalMet: true,
          lessons: 2,
          measured: true,
          hasActivity: true,
          activeSeconds: 390,
        ),
        const ProgressDayEntry(
          date: '2026-12-07',
          weekdayLabel: 'T2',
          dateShort: '07/12',
          dayNum: 7,
          minutes: 3,
          goalMinutes: 15,
          goalMet: false,
          lessons: 7,
          measured: true,
          hasActivity: true,
          isToday: true,
          activeSeconds: 161, // 30 + 390 + 161 = 581s -> 9 phút (not 1+7+3=11)
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SingleChildScrollView(
                child: ProgressRhythmCard(
                  days7: days7,
                  weeks4: const [],
                  avgMinutesPerDay: 1,
                  hasAnyStudyActivity: true,
                  streakDays: 2,
                  todayMinutes: 3,
                  todayGoalMinutes: 15,
                  defaultGoalMinutes: 5,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('9 phút'), findsOneWidget);
      expect(find.text('11 phút'), findsNothing);
      expect(find.textContaining('Mặc định 5p'), findsOneWidget);
    });

    testWidgets('LearningHistoryPage includes Speaking AI & Vocabulary with skill filters', (
      tester,
    ) async {
      final owner = LearningController(
        repository: _StubLearningRepo(),
        accountId: 'hist-user',
      );
      addTearDown(owner.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningHistoryPage(
            controller: owner,
            showSkillFilters: true,
            extraActivities: [
              ProgressActivityItem(
                id: 'sp-1',
                skillKey: 'SPEAKING',
                title: 'Gặp một người bạn mới',
                dateShort: '07/12',
                scoreText: '85%',
                timestamp: DateTime.utc(2026, 12, 7, 9, 0),
              ),
              ProgressActivityItem(
                id: 'vb-1',
                skillKey: 'VOCABULARY',
                title: 'Du lịch & Lữ hành',
                dateShort: '07/12',
                scoreText: '19/20',
                timestamp: DateTime.utc(2026, 12, 7, 10, 0),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Everyday Introductions'), findsOneWidget);
      expect(find.text('Gặp một người bạn mới'), findsOneWidget);
      expect(find.text('Du lịch & Lữ hành'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('fullHistoryFilter_SPEAKING')),
      );
      await tester.tap(find.byKey(const ValueKey('fullHistoryFilter_SPEAKING')));
      await tester.pumpAndSettle();
      expect(find.text('Gặp một người bạn mới'), findsOneWidget);
      expect(find.text('Everyday Introductions'), findsNothing);
      expect(find.text('Du lịch & Lữ hành'), findsNothing);
    });

    testWidgets('LearningLessonIntroPage populates metadata from API on cold start when catalogue is empty', (
      tester,
    ) async {
      final owner = LearningController(
        repository: _StubLearningRepo(),
        accountId: 'intro-user',
      );
      addTearDown(owner.dispose);
      expect(owner.lessons, isEmpty);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LearningLessonIntroPage(owner: owner, lessonId: 'lesson-read-1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Everyday Introductions'), findsOneWidget);
      expect(find.text('Trình độ A1'), findsOneWidget);
      expect(find.text('Đọc đoạn giới thiệu ngắn về Anna.'), findsOneWidget);
      expect(find.textContaining('— phút'), findsNothing);
    });

    testWidgets(
      'openVocabularyReview awaits checkpoint on Android system Back before refreshing summary (LR-03)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1179, 2555);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        final repo = _ReviewBackVocabRepo();
        final controller = VocabularyController(
          repository: repo,
          accountId: 'lr03-back-user',
          isCurrent: () => true,
        );
        addTearDown(controller.dispose);
        await controller.refresh(force: true);
        expect(controller.summary?['totals']?['rememberedWords'], 20);

        var launchCompleted = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const Key('launchReviewBtn'),
                    onPressed: () {
                      openVocabularyReview(
                        context,
                        controller,
                        'deck-travel',
                        scope: 'ALL',
                      ).whenComplete(() => launchCompleted = true);
                    },
                    child: const Text('Mở ôn tập'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('launchReviewBtn')));
        await tester.pumpAndSettle();
        expect(find.byType(VocabularyReviewPage), findsOneWidget);

        // Flip card to show SRS rating buttons, wait past 350ms flip debounce.
        await tester.tap(find.byKey(const Key('vocabularyReviewPrimaryBtn')));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        // Rate HARD via swipe button, allow CardSwiper animation to trigger rate().
        await tester.tap(find.byKey(const Key('vocabularyRateHARD')));
        await tester.pump();
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }

        // Simulate Android system Back button (keyevent 4 -> handlePopRoute).
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Checkpoint must have triggered batch-submit and route must NOT pop early.
        expect(repo.batchSubmitCalls, 1);
        expect(find.byType(VocabularyReviewPage), findsOneWidget);
        expect(launchCompleted, isFalse);

        // Complete server checkpoint; route pops and summary refreshes to 19.
        repo.batchGate.complete();
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(VocabularyReviewPage), findsNothing);
        expect(launchCompleted, isTrue);
        expect(controller.summary?['totals']?['rememberedWords'], 19);
      },
    );
  });
}
