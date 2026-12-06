import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_radius.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/writing_chrome_widgets.dart';
import 'package:mobile/features/learning/writing_evaluation_result_page.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_practice_page.dart';
import 'package:mobile/shared/learning_media_image.dart';
import 'package:mobile/shared/practice_level_filter.dart';
import 'test_helpers.dart';

class _RecordingWritingApi extends FakeApi {
  _RecordingWritingApi({this.writingItemsResponse = const []})
    : super(signedIn: true, completed: true);

  final List<Json> writingItemsResponse;
  final List<Json> evaluatePayloads = [];

  @override
  Future<Json> request(
    String method,
    String path, {
    Json? data,
    bool auth = true,
    Duration? receiveTimeout,
  }) async {
    if (path.startsWith('/api/v1/assessment/writing/items')) {
      requestedPaths.add(path);
      return {'items': writingItemsResponse};
    }
    if (path == '/api/v1/assessment/writing/evaluate') {
      requestedPaths.add(path);
      if (data != null) evaluatePayloads.add(Map<String, dynamic>.from(data));
      return {
        'levelEvaluation': {
          'status': 'MEETS_EXPECTATIONS',
          'summaryVi': 'Đạt chuẩn.',
          'encouragementVi': 'Tiếp tục phát huy!',
        },
        'grammarChecklist': const [],
        'improvementSteps': const [],
        'feedback': const [],
        'overallCommentVi': 'Bài viết tốt.',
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

WritingEvaluationResult _sampleEvaluation({
  LevelEvaluationStatus status = LevelEvaluationStatus.meetsExpectations,
  String summaryVi = 'Bài viết đạt chuẩn.',
  String encouragementVi = 'Tiếp tục luyện tập nhé!',
  String overallCommentVi = 'Bài viết tốt.',
  List<GrammarChecklistItem> grammarChecklist = const [],
  List<String> improvementSteps = const [],
  List<WritingFeedbackItem> feedback = const [],
  double scaledScore10 = 7.5,
  String estimatedCefr = 'A2',
}) {
  return WritingEvaluationResult(
    levelEvaluation: LevelEvaluation(
      status: status,
      summaryVi: summaryVi,
      encouragementVi: encouragementVi,
    ),
    grammarChecklist: grammarChecklist,
    improvementSteps: improvementSteps,
    feedback: feedback,
    overallCommentVi: overallCommentVi,
    scaledScore10: scaledScore10,
    estimatedCefr: estimatedCefr,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('explicit instructions override a stale writing word range', () {
    final item = WritingPracticeItem.fromJson({
      'id': 'jacket',
      'prompt': 'Write an email (60–80 words) to the receptionist.',
      'rubricCriteria': {
        'wordCount': {'min': 60, 'max': 100},
        'expectedPoints': ['Describe the jacket'],
      },
    });
    expect(item.minWords, 60);
    expect(item.maxWords, 80);
    expect(item.expectedPoints, ['Describe the jacket']);
  });

  test(
    'splitWritingGrammarPoint separates title and trailing formula safely',
    () {
      expect(
        splitWritingGrammarPoint(
          'Động từ to be ở hiện tại đơn (I am, My name is)',
        ),
        ('Động từ to be ở hiện tại đơn', 'I am, My name is'),
      );
      expect(splitWritingGrammarPoint('Mệnh đề thời gian với while / when'), (
        'Mệnh đề thời gian với while / when',
        null,
      ));
      expect(splitWritingGrammarPoint('Cấu trúc (A) hoặc (B)'), (
        'Cấu trúc (A) hoặc (B)',
        null,
      ));
    },
  );

  group('WritingEvaluationResult & WritingSubmissionRecord', () {
    test('parses full valid qualitative JSON correctly', () {
      final json = <String, dynamic>{
        'levelEvaluation': {
          'status': 'MEETS_EXPECTATIONS',
          'summaryVi': 'Bài viết đạt chuẩn kỳ vọng cho trình độ B2.',
          'encouragementVi': 'Cố gắng tiếp tục phát huy vốn từ vựng phong phú!',
        },
        'grammarChecklist': [
          {
            'grammarPoint': 'Mệnh đề quan hệ',
            'status': 'MASTERED',
            'evidenceSentence':
                'Students can easily access information which helps them.',
            'feedbackVi': 'Đã áp dụng tốt mệnh đề quan hệ.',
          },
          {
            'grammarPoint': 'Thì hiện tại hoàn thành',
            'status': 'NOT_USED',
            'evidenceSentence': '',
            'feedbackVi': 'Chưa thấy câu văn áp dụng thì hiện tại hoàn thành.',
          },
        ],
        'improvementSteps': [
          'Thêm ví dụ minh họa cụ thể cho luận điểm 2.',
          'Sử dụng liên từ nối đa dạng hơn.',
        ],
        'feedback': [
          {
            'originalSentence': 'I will going to market.',
            'issueVi': 'Sai cấu trúc thì tương lai đơn.',
            'suggestion': 'I will go to the market.',
            'explanationVi': 'Sau will là động từ nguyên mẫu.',
          },
        ],
        'overallCommentVi': 'Bài viết tốt, lập luận rõ ràng.',
      };

      final result = WritingEvaluationResult.fromJson(json);

      expect(
        result.levelEvaluation.status,
        LevelEvaluationStatus.meetsExpectations,
      );
      expect(result.levelEvaluation.labelVi, 'Đạt chuẩn kỳ vọng');
      expect(
        result.levelEvaluation.summaryVi,
        'Bài viết đạt chuẩn kỳ vọng cho trình độ B2.',
      );
      expect(result.grammarChecklist.length, 2);
      expect(result.grammarChecklist[0].status, GrammarStatus.mastered);
      expect(result.grammarChecklist[0].statusLabelVi, 'Đã áp dụng tốt');
      expect(result.grammarChecklist[1].status, GrammarStatus.notUsed);
      expect(result.grammarChecklist[1].statusLabelVi, 'Chưa sử dụng');
      expect(result.improvementSteps.length, 2);
      expect(result.feedback.length, 1);
      expect(result.feedback.first.originalSentence, 'I will going to market.');
      expect(result.feedback.first.issueVi, 'Sai cấu trúc thì tương lai đơn.');
      expect(result.feedback.first.suggestion, 'I will go to the market.');
      expect(
        result.feedback.first.explanationVi,
        'Sau will là động từ nguyên mẫu.',
      );
      expect(result.overallCommentVi, 'Bài viết tốt, lập luận rõ ràng.');
    });

    test(
      'handles empty or missing fields gracefully with fallback defaults',
      () {
        final json = <String, dynamic>{};

        final result = WritingEvaluationResult.fromJson(json);

        expect(
          result.levelEvaluation.status,
          LevelEvaluationStatus.meetsExpectations,
        );
        expect(result.grammarChecklist, isEmpty);
        expect(result.improvementSteps, isEmpty);
        expect(result.feedback, isEmpty);
        expect(result.overallCommentVi, '');
      },
    );

    test(
      'WritingSubmissionRecord round-trips JSON and safely parses edge timestamps/attempt numbers',
      () {
        final submittedAt = DateTime.utc(2026, 6, 15, 14, 30, 0);
        final eval = _sampleEvaluation(
          status: LevelEvaluationStatus.exceedsExpectations,
          summaryVi: 'Vượt chuẩn A1.',
          overallCommentVi: 'Rất tự nhiên.',
        );
        final original = WritingSubmissionRecord(
          id: 'sub-a1-2',
          attemptNumber: 2,
          submittedAt: submittedAt,
          essay: 'Hi everyone! My name is Linh and I am from Da Nang.',
          evaluation: eval,
        );

        final parsed = WritingSubmissionRecord.fromJson(original.toJson());
        expect(parsed.id, 'sub-a1-2');
        expect(parsed.attemptNumber, 2);
        expect(parsed.submittedAt.toUtc(), submittedAt);
        expect(parsed.essay, original.essay);
        expect(
          parsed.evaluation.levelEvaluation.status,
          LevelEvaluationStatus.exceedsExpectations,
        );
        expect(parsed.evaluation.overallCommentVi, 'Rất tự nhiên.');

        // Milliseconds + snake_case + fallback defaults
        final fromMillis = WritingSubmissionRecord.fromJson({
          'attempt_number': '3',
          'submitted_at': 1700000000000,
          'essay': 'Third attempt essay.',
          'evaluation': <String, dynamic>{},
        });
        expect(fromMillis.attemptNumber, 3);
        expect(
          fromMillis.submittedAt,
          DateTime.fromMillisecondsSinceEpoch(1700000000000),
        );
        expect(fromMillis.id, startsWith('sub-3-'));

        final fromEmpty = WritingSubmissionRecord.fromJson({
          'attemptNumber': 0,
          'submittedAt': '',
        });
        expect(fromEmpty.attemptNumber, 1);
        expect(fromEmpty.submittedAt, DateTime.fromMillisecondsSinceEpoch(0));
        expect(
          formatWritingSubmissionTime(DateTime.fromMillisecondsSinceEpoch(0)),
          'Lần nộp trước',
        );
      },
    );

    test('wordCount ignores standalone marks and keeps words and numbers', () {
      expect(wordCount(List.filled(20, '.').join(' ')), 0);
      expect(wordCount("Hello! ... don't 25 Hồ-Chí-Minh"), 4);
    });

    test(
      'editing an empty legacy submission keeps its essay unavailable',
      () async {
        final model = PreviewModel(accountId: 'old-writer');
        const key = 'cefr-write-a1-001';
        final result = _sampleEvaluation(
          status: LevelEvaluationStatus.exceedsExpectations,
        );
        await model.saveEvaluation(key, result);
        await model.saveItemDraft(key, 'This is a new draft.', 0);
        await model.clearEvaluation(key);

        final restored = PreviewModel(accountId: 'old-writer');
        await restored.ensureRestored();
        final oldAttempt = restored.getSubmissions(key, 0).single;
        expect(oldAttempt.essay, isEmpty);
        expect(oldAttempt.evaluation.overallScore, 9);
        expect(restored.getDraft(key, 0), 'This is a new draft.');
      },
    );

    test(
      'PreviewModel.addSubmission / getSubmissions persists multi-attempts, survives clearEvaluation, and stays backward-compatible with saveEvaluation',
      () async {
        final model = PreviewModel(accountId: 'writer-1');
        const key = 'cefr-write-a1-001';
        final eval1 = _sampleEvaluation(
          status: LevelEvaluationStatus.needsImprovement,
          summaryVi: 'Lần 1 cần bổ sung động từ to be.',
        );
        final eval2 = _sampleEvaluation(
          status: LevelEvaluationStatus.meetsExpectations,
          summaryVi: 'Lần 2 đã đạt chuẩn A1.',
        );
        final eval3 = _sampleEvaluation(
          status: LevelEvaluationStatus.exceedsExpectations,
          summaryVi: 'Lần 3 vượt chuẩn A1.',
        );

        // Backward compatibility: legacy saveEvaluation without subs_* yields 1 virtual record
        await model.saveItemDraft(key, 'Legacy essay attempt one.', 0);
        await model.saveEvaluation(key, eval1);
        final legacySubs = model.getSubmissions(key, 0);
        expect(legacySubs.length, 1);
        expect(legacySubs.first.attemptNumber, 1);
        expect(legacySubs.first.essay, 'Legacy essay attempt one.');
        expect(
          legacySubs.first.evaluation.levelEvaluation.status,
          LevelEvaluationStatus.needsImprovement,
        );

        // Adding a new submission with a different essay preserves legacy as attempt 1 and inserts attempt 2
        final sub2 = await model.addSubmission(
          key,
          essay: 'Improved second attempt essay for English club.',
          evaluation: eval2,
          submittedAt: DateTime(2026, 5, 10, 9, 30),
        );
        expect(sub2.attemptNumber, 2);

        final sub3 = await model.addSubmission(
          key,
          essay: 'Third polished essay with rich hobbies and clear grammar.',
          evaluation: eval3,
          submittedAt: DateTime(2026, 5, 11, 10, 15),
        );
        expect(sub3.attemptNumber, 3);

        final subs = model.getSubmissions(key, 0);
        expect(subs.map((e) => e.attemptNumber).toList(), [3, 2, 1]);

        // clearEvaluation removes active evaluation only, preserving topic submission history
        await model.clearEvaluation(key);
        expect(model.itemEvaluations.containsKey(key), isFalse);
        expect(model.getSubmissions(key, 0).length, 3);

        // Restoring a fresh PreviewModel reloads subs_* sorted descending by attemptNumber
        final restored = PreviewModel(accountId: 'writer-1');
        await restored.ensureRestored();
        final reloadedSubs = restored.getSubmissions(key, 0);
        expect(reloadedSubs.length, 3);
        expect(reloadedSubs.map((e) => e.attemptNumber).toList(), [3, 2, 1]);
        expect(
          reloadedSubs.first.essay,
          'Third polished essay with rich hobbies and clear grammar.',
        );
        expect(
          reloadedSubs.first.evaluation.levelEvaluation.status,
          LevelEvaluationStatus.exceedsExpectations,
        );
      },
    );

    test(
      'PreviewModel.getEvaluation fallback accurately maps full CEFR spectrum',
      () {
        final model = PreviewModel();
        model.itemScores['itm-c2'] = 9.8;
        model.itemScores['itm-c1'] = 8.8;
        model.itemScores['itm-b2'] = 7.5;
        model.itemScores['itm-b1'] = 6.0;
        model.itemScores['itm-a2'] = 4.0;
        model.itemScores['itm-a1'] = 2.0;

        expect(model.getEvaluation('itm-c2')?.estimatedCefr, 'C2');
        expect(model.getEvaluation('itm-c1')?.estimatedCefr, 'C1');
        expect(model.getEvaluation('itm-b2')?.estimatedCefr, 'B2');
        expect(model.getEvaluation('itm-b1')?.estimatedCefr, 'B1');
        expect(model.getEvaluation('itm-a2')?.estimatedCefr, 'A2');
        expect(model.getEvaluation('itm-a1')?.estimatedCefr, 'A1');
      },
    );
  });

  group('WritingPracticeItem & WritingEvaluationService', () {
    test(
      'parses database API json with rubricCriteria and targetGrammars correctly',
      () {
        final itemJson = <String, dynamic>{
          'id': 'cefr-write-b2-001',
          'groupId': 'grp-cefr-write-b2',
          'cefrLevel': 'B2',
          'skillCode': 'writing.opinion_essay',
          'prompt': 'Discuss remote work vs office work.',
          'rubricCriteria': {
            'wordCount': {'min': 140, 'max': 220},
            'expectedPoints': [
              'Benefits of WFH',
              'Benefits of Office',
              'Personal stance',
            ],
            'targetGrammars': [
              'Mệnh đề nhượng bộ (While, Whereas)',
              'Thể bị động (It is argued that)',
            ],
          },
        };

        final item = WritingPracticeItem.fromJson(itemJson);

        expect(item.id, 'cefr-write-b2-001');
        expect(item.cefrLevel, 'B2');
        expect(item.skillCode, 'writing.opinion_essay');
        expect(item.prompt, 'Discuss remote work vs office work.');
        expect(item.minWords, 140);
        expect(item.maxWords, 220);
        expect(item.targetGrammars.length, 2);
        expect(item.targetGrammars.first, 'Mệnh đề nhượng bộ (While, Whereas)');
        expect(item.expectedPoints, [
          'Benefits of WFH',
          'Benefits of Office',
          'Personal stance',
        ]);
        expect(item.skillTitle, 'Bài luận (Opinion Essay)');
        expect(item.displayTitle, 'Làm việc từ xa hay tại văn phòng?');
        expect(item.taskPillLabel, 'Bài luận');
        expect(item.resolvedCategory, WritingPracticeItem.categoryEssay);
        expect(item.sampleText, isNotNull);
        expect(
          item.coverImageAsset,
          'assets/illustrations/scene-reading-hybrid-office.jpg',
        );
      },
    );

    test(
      'defaultItems contain 22 curated prompts covering A1-C2, all 6 categories, valid coverImageAsset in kBundledIllustrations, and supportsQuickSampleFill only on cefr-write-a1-001',
      () {
        final items = WritingPracticeItem.defaultItems;
        expect(items.length, 22);

        final levelCounts = <String, int>{};
        final categories = <String>{};
        final skillCodePattern = RegExp(r'^[a-z_]+(\.[a-z_]+)+$');

        for (final item in items) {
          levelCounts[item.cefrLevel] = (levelCounts[item.cefrLevel] ?? 0) + 1;
          categories.add(item.resolvedCategory);
          expect(item.title, isNotNull);
          expect(item.title!.trim(), isNotEmpty);
          expect(item.displayTitle, item.title);
          expect(item.expectedPoints.length, 3);
          expect(item.targetGrammars.length, 3);
          expect(item.sampleText, isNotNull);
          expect(item.sampleText!.trim(), isNotEmpty);
          expect(skillCodePattern.hasMatch(item.skillCode), isTrue);

          // Every curated item maps to a real bundled illustration
          expect(
            item.coverImageAsset,
            startsWith('assets/illustrations/'),
            reason: 'Missing bundled asset prefix for ${item.id}',
          );
          final fileName = item.coverImageAsset.replaceFirst(
            'assets/illustrations/',
            '',
          );
          expect(
            kBundledIllustrations.contains(fileName),
            isTrue,
            reason:
                'Cover asset $fileName for ${item.id} not in kBundledIllustrations',
          );
          expect(
            resolveBundledIllustrationAsset(item.coverImageAsset),
            isNotNull,
          );

          // Only cefr-write-a1-001 supports quick sample fill
          expect(
            item.supportsQuickSampleFill,
            item.id == 'cefr-write-a1-001',
            reason: 'Unexpected supportsQuickSampleFill on ${item.id}',
          );
        }

        expect(levelCounts, {
          'A1': 4,
          'A2': 4,
          'B1': 4,
          'B2': 5,
          'C1': 3,
          'C2': 2,
        });
        expect(categories, WritingPracticeItem.validCategories);

        // UUID server item with externalId cefr-write-a1-001 -> true
        final uuidFirstItem = WritingPracticeItem.fromJson({
          'id': '00000000-1111-4222-8333-444444444444',
          'externalId': 'cefr-write-a1-001',
          'skillCode': 'writing.personal_note',
          'cefrLevel': 'A1',
          'prompt': WritingPracticeItem.defaultItems.first.prompt,
        });
        expect(uuidFirstItem.supportsQuickSampleFill, isTrue);
        expect(
          uuidFirstItem.coverImageAsset,
          'assets/illustrations/scene-reading-book-club.jpg',
        );

        // UUID server item matching cefr-write-a1-001 via prompt prefix -> true
        final prefixMatchedFirstItem = WritingPracticeItem.fromJson({
          'id': '00000000-1111-4222-8333-555555555555',
          'skillCode': 'writing.personal_note',
          'cefrLevel': 'A1',
          'prompt': WritingPracticeItem.defaultItems.first.prompt,
        });
        expect(prefixMatchedFirstItem.supportsQuickSampleFill, isTrue);

        // UUID server item for another prompt -> false
        final uuidOtherItem = WritingPracticeItem.fromJson({
          'id': '00000000-1111-4222-8333-666666666666',
          'externalId': 'cefr-write-a1-002',
          'skillCode': 'writing.message_postcard',
          'cefrLevel': 'A1',
          'prompt': WritingPracticeItem.defaultItems[1].prompt,
        });
        expect(uuidOtherItem.supportsQuickSampleFill, isFalse);

        // Custom prompt is always false (even if crafted with id cefr-write-a1-001)
        const customPrompt = WritingPracticeItem(
          id: 'cefr-write-a1-001',
          externalId: 'cefr-write-a1-001',
          skillCode: 'writing.opinion_essay',
          cefrLevel: 'B1',
          prompt: 'Write a custom essay about reading habits.',
          isCustomPrompt: true,
        );
        expect(customPrompt.supportsQuickSampleFill, isFalse);
        expect(
          resolveBundledIllustrationAsset(customPrompt.coverImageAsset),
          isNotNull,
        );

        // Explicit coverImageUrl takes precedence
        final explicitCover = WritingPracticeItem.fromJson({
          'id': 'custom-server-cover',
          'skillCode': 'writing.opinion_essay',
          'cefrLevel': 'B2',
          'prompt': 'Discuss urban transport.',
          'cover_image_url': 'assets/illustrations/scene-underground.jpg',
        });
        expect(
          explicitCover.coverImageAsset,
          'assets/illustrations/scene-underground.jpg',
        );

        final a2Email = items.firstWhere((e) => e.id == 'cefr-write-a2-001');
        expect(a2Email.skillTitle, 'Thư tín / Email');
        expect(a2Email.taskPillLabel, 'Email');
        expect(a2Email.taskType, 'TASK_1');

        final a2Review = items.firstWhere((e) => e.id == 'cefr-write-a2-004');
        expect(a2Review.skillTitle, 'Đánh giá & Blog');
        expect(a2Review.taskPillLabel, 'Đánh giá');
        expect(a2Review.taskType, 'TASK_2');

        final a1Note = items.firstWhere((e) => e.id == 'cefr-write-a1-001');
        expect(a1Note.skillTitle, 'Nhật ký & Kể chuyện');
        expect(a1Note.taskPillLabel, 'Nhật ký');
        expect(a1Note.taskType, 'TASK_1');

        final b1Story = items.firstWhere((e) => e.id == 'cefr-write-b1-003');
        expect(b1Story.taskPillLabel, 'Kể chuyện');
        expect(b1Story.taskType, 'TASK_1');

        final c2Proposal = items.firstWhere((e) => e.id == 'cefr-write-c2-002');
        expect(c2Proposal.skillTitle, 'Báo cáo & Đề xuất');
        expect(c2Proposal.taskPillLabel, 'Đề xuất');
        expect(c2Proposal.taskType, 'TASK_2');
      },
    );

    test(
      'fromJson matches UUID server items via externalId and prompt prefix, inheriting curated metadata',
      () {
        // Case 1: Server returns UUID id + externalId with sanitized rubricCriteria
        final byExternalId = WritingPracticeItem.fromJson({
          'id': '11111111-2222-4333-8444-555555555555',
          'externalId': 'cefr-write-a2-001',
          'skillCode': 'writing.transactional_letter',
          'cefrLevel': 'A2',
          'prompt':
              'You recently stayed at a hotel in Hanoi and left your jacket in the room. Write an email (60-80 words) to the hotel receptionist.',
          'rubricCriteria': {
            'wordCount': {'min': 60, 'max': 80},
          },
        });
        expect(byExternalId.id, '11111111-2222-4333-8444-555555555555');
        expect(byExternalId.externalId, 'cefr-write-a2-001');
        expect(byExternalId.displayTitle, 'Email hỏi tìm áo khoác bỏ quên');
        expect(
          byExternalId.resolvedCategory,
          WritingPracticeItem.categoryLetterEmail,
        );
        expect(byExternalId.expectedPoints, isNotEmpty);
        expect(byExternalId.targetGrammars, isNotEmpty);
        expect(byExternalId.sampleText, isNotNull);

        // Case 2: Server returns UUID id WITHOUT externalId, matched by normalized 48-char prompt prefix
        final byPromptPrefix = WritingPracticeItem.fromJson({
          'id': 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
          'skillCode': 'writing.opinion_essay',
          'cefrLevel': 'B2',
          'prompt':
              'Some people argue that working from home brings more benefits for employees, while others believe working in an office is better. Write an essay (220-260 words).',
          'rubricCriteria': {
            'wordCount': {'min': 220, 'max': 260},
          },
        });
        expect(
          byPromptPrefix.displayTitle,
          'Làm việc từ xa hay tại văn phòng?',
        );
        expect(byPromptPrefix.externalId, 'cefr-write-b2-001');
        expect(byPromptPrefix.targetGrammars, isNotEmpty);
        expect(byPromptPrefix.minWords, 220);
        expect(byPromptPrefix.maxWords, 260);

        // Case 3: Unknown server item with no title extracts clean short title from prompt
        final unknownItem = WritingPracticeItem.fromJson({
          'id': '99999999-1111-4222-8333-444444444444',
          'skillCode': 'writing.opinion_essay',
          'cefrLevel': 'B2',
          'prompt':
              'Public libraries remain vital hubs for community learning in the digital era. Write an essay (180-220 words) giving your view.',
        });
        expect(
          unknownItem.displayTitle,
          isNot('Bài luận (Opinion Essay) · B2'),
        );
        expect(unknownItem.displayTitle.length, lessThanOrEqualTo(48));
        expect(unknownItem.displayTitle, startsWith('Public libraries remain'));

        // Case 4: Custom item without title falls back cleanly
        const customFallback = WritingPracticeItem(
          id: 'custom-1',
          skillCode: 'writing.general',
          cefrLevel: 'B1',
          prompt: 'Describe your favorite weekend activity in detail.',
          isCustomPrompt: true,
        );
        expect(customFallback.displayTitle, 'Đề viết tự chọn · B1');
        expect(customFallback.taskPillLabel, 'Viết');
      },
    );

    test(
      'mergeWithCuratedWritingItems merges remote subset with 22 curated prompts sorted A1-C2 without duplicates',
      () {
        final remoteItems = [
          WritingPracticeItem.fromJson({
            'id': '11111111-2222-4333-8444-555555555555',
            'externalId': 'cefr-write-a2-001',
            'skillCode': 'writing.transactional_letter',
            'cefrLevel': 'A2',
            'prompt':
                'You recently stayed at a hotel in Hanoi and left your jacket in the room. Write an email (60-80 words) to the hotel receptionist.',
          }),
          WritingPracticeItem.fromJson({
            'id': '22222222-3333-4444-8555-666666666666',
            'skillCode': 'writing.opinion_essay',
            'cefrLevel': 'B2',
            'prompt':
                'Some people argue that working from home brings more benefits for employees, while others believe that working in an office fosters better collaboration. Write an essay (220-260 words).',
          }),
        ];

        final merged = mergeWithCuratedWritingItems(remoteItems);

        expect(merged.length, 22);
        expect(
          merged.any((e) => e.id == '11111111-2222-4333-8444-555555555555'),
          isTrue,
        );
        expect(
          merged.any((e) => e.id == '22222222-3333-4444-8555-666666666666'),
          isTrue,
        );
        expect(merged.first.cefrLevel, 'A1');
        expect(merged.last.cefrLevel, 'C2');

        const order = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
        for (var i = 1; i < merged.length; i++) {
          expect(
            order.indexOf(merged[i].cefrLevel),
            greaterThanOrEqualTo(order.indexOf(merged[i - 1].cefrLevel)),
          );
        }
      },
    );

    test(
      'WritingEvaluationService sends itemId only when valid UUID and preserves GET items path',
      () async {
        final api = _RecordingWritingApi();
        final service = WritingEvaluationService(client: api);

        await service.fetchWritingItems();
        expect(
          api.requestedPaths,
          contains('/api/v1/assessment/writing/items'),
        );

        await service.evaluateWriting(
          taskType: 'TASK_2',
          taskPrompt: 'Discuss sustainable transport in megacities.',
          essay: 'Word ' * 30,
          targetCefr: 'C1',
          itemId: 'cefr-write-c1-001',
        );
        expect(api.evaluatePayloads.last.containsKey('itemId'), isFalse);

        const validUuid = '11111111-2222-4333-8444-555555555555';
        await service.evaluateWriting(
          taskType: 'TASK_1',
          taskPrompt: 'Write an email about your jacket.',
          essay: 'Word ' * 30,
          targetCefr: 'A2',
          itemId: validUuid,
        );
        expect(api.evaluatePayloads.last['itemId'], validUuid);
      },
    );
  });

  group('WritingPracticeListPage & WritingTaskPage Widget Tests', () {
    testWidgets(
      'WritingPracticeListPage hides flag icon & status pills, merges server subset, and renders 7 category chips',
      (tester) async {
        final api = _RecordingWritingApi(
          writingItemsResponse: [
            {
              'id': '11111111-2222-4333-8444-555555555555',
              'externalId': 'cefr-write-a2-001',
              'skillCode': 'writing.transactional_letter',
              'cefrLevel': 'A2',
              'prompt':
                  'You recently stayed at a hotel in Hanoi and left your jacket in the room. Write an email (60-80 words) to the hotel receptionist.',
              'rubricCriteria': {
                'wordCount': {'min': 60, 'max': 80},
              },
            },
          ],
        );
        final service = WritingEvaluationService(client: api);
        final model = PreviewModel();

        await tester.pumpWidget(
          MaterialApp(
            home: WritingPracticeListPage(
              model: model,
              evaluationService: service,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Đề Luyện Viết (CEFR)'), findsOneWidget);
        expect(find.byTooltip('Báo vấn đề'), findsNothing);
        expect(find.text('Ngân hàng Đề Luyện Viết (CEFR)'), findsNothing);
        expect(find.text('Bắt đầu viết'), findsNothing);
        expect(find.text('0.0'), findsNothing);
        expect(find.text('Chưa làm'), findsNothing);
        expect(find.text('Đang viết'), findsNothing);

        expect(
          find.byKey(const ValueKey('writing-level-dropdown')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('writing-level-dropdown')),
            matching: find.text('Tất cả'),
          ),
          findsOneWidget,
        );

        final historyBtn = find.byKey(const ValueKey('writing-history'));
        expect(historyBtn, findsOneWidget);
        expect(
          tester.widget<PracticeFilterIconButton>(historyBtn).tooltip,
          'Lịch sử làm bài',
        );

        for (final chipId in [
          'ALL',
          WritingPracticeItem.categoryMessageNote,
          WritingPracticeItem.categoryLetterEmail,
          WritingPracticeItem.categoryStoryDiary,
          WritingPracticeItem.categoryReviewArticle,
          WritingPracticeItem.categoryReportProposal,
          WritingPracticeItem.categoryEssay,
        ]) {
          expect(
            find.byKey(ValueKey('writing-filter-$chipId')),
            findsOneWidget,
          );
        }

        // First card is A1 curated prompt; remote UUID A2 item is also merged with Vietnamese title
        expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsOneWidget);
        expect(find.text('Email hỏi tìm áo khoác bỏ quên'), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey('writing-item-11111111-2222-4333-8444-555555555555'),
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey('writing-custom-prompt')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Luyện thêm'), findsOneWidget);
        expect(find.text('Tự tạo đề viết riêng'), findsOneWidget);
      },
    );

    testWidgets(
      'WritingPracticeListPage filters across A1/C1/C2 dropdown and 6 categories, preserves real index, and resets empty state',
      (tester) async {
        final model = PreviewModel();
        final firstItem = WritingPracticeItem.defaultItems[0];
        await model.saveItemDraft(
          firstItem.id,
          'Hi everyone! My name is Linh and I am from Da Nang.',
          0,
        );

        await tester.pumpWidget(
          MaterialApp(home: WritingPracticeListPage(model: model)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Đang viết'), findsNothing);
        expect(find.text('Chưa làm'), findsNothing);

        final proposalChip = find.byKey(
          const ValueKey('writing-filter-REPORT_PROPOSAL'),
        );
        await tester.ensureVisible(proposalChip);
        await tester.tap(proposalChip);
        await tester.pumpAndSettle();

        expect(
          find.text('Đề xuất không gian xanh trong khuôn viên'),
          findsOneWidget,
        );
        expect(
          find.text('Báo cáo thử nghiệm làm việc 4 ngày/tuần'),
          findsOneWidget,
        );
        expect(
          find.text('Kiến nghị đạo đức dữ liệu cho đô thị thông minh'),
          findsOneWidget,
        );
        expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsNothing);

        final dropdown = find.byKey(const ValueKey('writing-level-dropdown'));
        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
          expect(
            find.byKey(ValueKey<String>('practice-level-option-$level')),
            findsOneWidget,
          );
        }
        await tester.tap(
          find.byKey(const ValueKey<String>('practice-level-option-A1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cấp độ A1'), findsOneWidget);
        expect(find.text('Đặt lại bộ lọc'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('writing-reset-filters')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: dropdown, matching: find.text('Tất cả')),
          findsOneWidget,
        );

        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('practice-level-option-C1')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Cấp độ C1'), findsOneWidget);
        expect(
          find.text('Đô thị hóa nhanh và giao thông bền vững'),
          findsOneWidget,
        );
        expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsNothing);

        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('practice-level-option-C2')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Cấp độ C2'), findsOneWidget);
        expect(
          find.text('Bảo tồn bản sắc văn hóa trong toàn cầu hóa'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Custom writing prompt sheet supports 6 categories and A1-C2, enforces ui-dna multiline geometry, validates length, and opens WritingTaskPage without fillSampleWritingButton',
      (tester) async {
        final model = PreviewModel();
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(home: WritingPracticeListPage(model: model)),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('writing-custom-prompt')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('writing-custom-prompt')));
        await tester.pumpAndSettle();

        expect(find.text('Tự tạo đề viết riêng'), findsWidgets);

        for (final cat in WritingPracticeItem.validCategories) {
          expect(find.byKey(ValueKey('custom-category-$cat')), findsOneWidget);
        }
        for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
          expect(find.byKey(ValueKey('custom-cefr-$level')), findsOneWidget);
        }

        await tester.ensureVisible(
          find.byKey(const ValueKey('custom-category-REPORT_PROPOSAL')),
        );
        await tester.tap(
          find.byKey(const ValueKey('custom-category-REPORT_PROPOSAL')),
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('custom-cefr-C1')),
        );
        await tester.tap(find.byKey(const ValueKey('custom-cefr-C1')));
        await tester.pumpAndSettle();

        final promptField = tester.widget<TextField>(
          find.byKey(const Key('customWritingPromptInput')),
        );
        expect(promptField.textAlignVertical, TextAlignVertical.top);
        final decoration = promptField.decoration!;
        expect(decoration.fillColor, AppColors.grey50);
        expect(decoration.contentPadding, const EdgeInsets.all(16));
        for (final border in [
          decoration.border,
          decoration.enabledBorder,
          decoration.focusedBorder,
          decoration.errorBorder,
          decoration.focusedErrorBorder,
        ]) {
          final outline = border as OutlineInputBorder;
          expect(outline.borderRadius, AppRadius.tagRadius);
          expect(outline.borderSide.width, 1.5);
        }

        await tester.enterText(
          find.byKey(const Key('customWritingPromptInput')),
          'Too short',
        );
        await tester.ensureVisible(
          find.byKey(const Key('startCustomWritingPrompt')),
        );
        await tester.tap(find.byKey(const Key('startCustomWritingPrompt')));
        await tester.pumpAndSettle();

        expect(
          find.text('Vui lòng nhập nội dung đề bài ít nhất 15 ký tự.'),
          findsOneWidget,
        );
        expect(find.text('Luyện viết'), findsNothing);

        await tester.ensureVisible(
          find.byKey(const ValueKey('custom-writing-sample-idea')),
        );
        await tester.tap(
          find.byKey(const ValueKey('custom-writing-sample-idea')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('startCustomWritingPrompt')),
        );
        await tester.tap(find.byKey(const Key('startCustomWritingPrompt')));
        await tester.pumpAndSettle();

        expect(find.text('Luyện viết'), findsOneWidget);
        expect(find.textContaining('Đề xuất · '), findsOneWidget);
        expect(
          find.byKey(const Key('fillSampleWritingButton'), skipOffstage: false),
          findsNothing,
        );
        expect(find.byTooltip('Báo vấn đề'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WritingHistoryPage shows empty state, hides status pills, opens result with rewrite flow, and opens task for draft',
      (tester) async {
        final emptyModel = PreviewModel();
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WritingPracticeListPage(model: emptyModel),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('writing-history')));
        await tester.pumpAndSettle();

        expect(find.text('Lịch sử luyện viết'), findsOneWidget);
        expect(
          find.text('Chưa có lượt luyện viết nào trong lịch sử.'),
          findsOneWidget,
        );

        final model = PreviewModel();
        final gradedItem = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );
        final draftItem = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-002',
        );
        final gradedIdx = WritingPracticeItem.defaultItems.indexOf(gradedItem);
        final draftIdx = WritingPracticeItem.defaultItems.indexOf(draftItem);

        await model.saveItemDraft(
          gradedItem.id,
          'Dear Receptionist, I stayed in room 302 and left my dark blue jacket there.',
          gradedIdx,
        );
        await model.saveScore(gradedItem.id, 8.2, gradedIdx);
        await model.saveEvaluation(
          gradedItem.id,
          _sampleEvaluation(
            summaryVi: 'Bài làm tốt ở mức A2.',
            encouragementVi: 'Tiếp tục phát huy!',
            overallCommentVi: 'Đủ ý chính và rõ ràng.',
            scaledScore10: 8.2,
            estimatedCefr: 'A2',
          ),
        );
        await model.saveItemDraft(
          draftItem.id,
          'Dear Mr. David, I cannot attend class tomorrow evening.',
          draftIdx,
        );

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WritingPracticeListPage(model: model),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('8.2/10 điểm'), findsOneWidget);
        expect(find.text('Chưa làm'), findsNothing);
        expect(find.text('Đang viết'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('writing-history')));
        await tester.pumpAndSettle();

        expect(find.text('Lịch sử luyện viết'), findsOneWidget);
        expect(find.text('Email hỏi tìm áo khoác bỏ quên'), findsOneWidget);
        expect(find.text('Email xin nghỉ lớp tiếng Anh'), findsOneWidget);
        expect(find.textContaining('Đang viết'), findsNothing);
        expect(find.textContaining('Chưa làm'), findsNothing);

        await tester.tap(
          find.byKey(ValueKey('writing-history-item-${gradedItem.id}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kết quả đánh giá'), findsOneWidget);

        await tester.tap(find.byKey(const Key('rewriteButton')));
        await tester.pumpAndSettle();

        expect(find.text('Luyện viết'), findsOneWidget);
        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);
        expect(model.itemEvaluations.containsKey(gradedItem.id), isFalse);

        await tester.tap(find.byTooltip('Quay lại'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(ValueKey('writing-history-item-${draftItem.id}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Luyện viết'), findsOneWidget);
      },
    );

    testWidgets(
      'fillSampleWritingButton appears ONLY on cefr-write-a1-001 (including UUID with externalId) and disappears on other prompts and when advancing via Đề tiếp theo',
      (tester) async {
        tester.view.physicalSize = const Size(414, 888);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final firstItem = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a1-001',
        );
        final secondItem = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a1-002',
        );
        final a2Item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );
        final b2Item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-b2-004',
        );

        // 1. First prompt (cefr-write-a1-001): button visible & fills sample draft
        final model = PreviewModel();
        await tester.pumpWidget(
          MaterialApp(
            home: WritingTaskPage(
              model: model,
              item: firstItem,
              candidateItems: [firstItem, secondItem],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final fillBtn = find.byKey(const Key('fillSampleWritingButton'));
        await tester.scrollUntilVisible(
          fillBtn,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(fillBtn, findsOneWidget);
        expect(find.text('Điền mẫu'), findsOneWidget);

        await tester.tap(fillBtn);
        await tester.pumpAndSettle();

        final editor = tester.widget<TextField>(
          find.byKey(const Key('writingInput')),
        );
        expect(editor.controller!.text, firstItem.sampleText);

        // 2. Server UUID item with externalId cefr-write-a1-001: button visible
        final uuidFirst = WritingPracticeItem.fromJson({
          'id': '12345678-1234-4321-8123-1234567890ab',
          'externalId': 'cefr-write-a1-001',
          'skillCode': 'writing.personal_note',
          'cefrLevel': 'A1',
          'prompt': firstItem.prompt,
        });
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WritingTaskPage(model: PreviewModel(), item: uuidFirst),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('fillSampleWritingButton'), skipOffstage: false),
          findsOneWidget,
        );

        // 3. Other curated prompts & custom prompt: findsNothing
        const customItem = WritingPracticeItem(
          id: 'custom-write-999',
          skillCode: 'writing.opinion_essay',
          cefrLevel: 'B1',
          prompt: 'Write an essay about your favourite weekend activity.',
          isCustomPrompt: true,
        );
        for (final other in [secondItem, a2Item, b2Item, customItem]) {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: WritingTaskPage(model: PreviewModel(), item: other),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const Key('fillSampleWritingButton'),
              skipOffstage: false,
            ),
            findsNothing,
            reason: 'fillSampleWritingButton must not render for ${other.id}',
          );
          expect(
            find.text('Điền mẫu', skipOffstage: false),
            findsNothing,
            reason: 'Label Điền mẫu must not render for ${other.id}',
          );
        }

        // 4. Advancing via Đề tiếp theo from item 1 -> item 2 hides fillSampleWritingButton
        final transitionModel = PreviewModel();
        await transitionModel.saveItemDraft(
          firstItem.id,
          firstItem.sampleText!,
          0,
        );
        await transitionModel.saveEvaluation(
          firstItem.id,
          _sampleEvaluation(summaryVi: 'Đạt chuẩn A1.', estimatedCefr: 'A1'),
        );

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WritingTaskPage(
              model: transitionModel,
              item: firstItem,
              candidateItems: [firstItem, secondItem],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('fillSampleWritingButton'), skipOffstage: false),
          findsOneWidget,
        );

        await tester.tap(find.text('Xem đánh giá của AI'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('nextWritingPromptButton')));
        await tester.pumpAndSettle();

        expect(find.text(secondItem.displayTitle), findsOneWidget);
        expect(
          find.byKey(const Key('fillSampleWritingButton'), skipOffstage: false),
          findsNothing,
        );
      },
    );

    testWidgets(
      'WritingTaskPage & WritingEvaluationResultPage hide flag, expose topic history button/badge, open history sheet, view past evaluation, and load old essay into editor',
      (tester) async {
        tester.view.physicalSize = const Size(414, 888);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final model = PreviewModel();
        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a1-001',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: WritingTaskPage(model: model, item: item),
          ),
        );
        await tester.pumpAndSettle();

        // No flag button; topic history button present without badge when 0 submissions
        expect(find.byTooltip('Báo vấn đề'), findsNothing);
        expect(
          find.byKey(const Key('writingTopicHistoryButton')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('writingTopicHistoryBadge')), findsNothing);

        // Open empty topic history bottom sheet
        await tester.tap(find.byKey(const Key('writingTopicHistoryButton')));
        await tester.pumpAndSettle();
        expect(find.text('Bài đã viết · Chủ đề này'), findsOneWidget);
        expect(
          find.text('Chưa có bài viết nào cho chủ đề này'),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Đóng'));
        await tester.pumpAndSettle();

        // Add 2 submissions -> badge updates to 2
        const essay1 =
            'Hello everyone. My name Linh, I from Da Nang. I study university. I like music and cook with my sister. Nice to meet you.';
        const essay2 =
            'Hi everyone! My name is Linh and I am from Da Nang. I am a university student. In my free time, I love listening to music and cooking with my sister.';
        final sub1 = await model.addSubmission(
          item.id,
          essay: essay1,
          evaluation: _sampleEvaluation(
            status: LevelEvaluationStatus.needsImprovement,
            summaryVi: 'Lần 1 cần bổ sung động từ to be.',
            overallCommentVi: 'Đủ ý nhưng còn lỗi câu.',
            estimatedCefr: 'A1',
          ),
          submittedAt: DateTime.now().subtract(const Duration(days: 1)),
        );
        final sub2 = await model.addSubmission(
          item.id,
          essay: essay2,
          evaluation: _sampleEvaluation(
            status: LevelEvaluationStatus.exceedsExpectations,
            summaryVi: 'Lần 2 viết rất tự nhiên.',
            overallCommentVi: 'Đạt vượt kỳ vọng A1.',
            estimatedCefr: 'A1',
          ),
          submittedAt: DateTime.now(),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('writingTopicHistoryBadge')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('writingTopicHistoryBadge')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );

        // Open topic history sheet -> inspect cards -> tap "Xem đánh giá AI" on attempt 1
        await tester.tap(find.byKey(const Key('writingTopicHistoryButton')));
        await tester.pumpAndSettle();
        expect(find.text('Bài đã viết · Chủ đề này'), findsOneWidget);
        expect(find.text('${item.displayTitle} · 2 lần viết'), findsOneWidget);
        expect(
          find.byKey(ValueKey('topicHistoryCard_${sub2.id}')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('topicHistoryCard_${sub1.id}')),
          findsOneWidget,
        );
        expect(find.text('Mới nhất'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(ValueKey('topicHistoryView_${sub1.id}')),
        );
        await tester.tap(find.byKey(ValueKey('topicHistoryView_${sub1.id}')));
        await tester.pumpAndSettle();

        // Result page opens showing Attempt 1 evaluation + topic history button with badge "2"
        expect(find.text('Kết quả đánh giá'), findsOneWidget);
        expect(find.byTooltip('Báo vấn đề'), findsNothing);
        expect(find.text('Lần nộp thứ 1'), findsOneWidget);
        expect(find.text('5.0'), findsOneWidget);
        expect(
          find.text('Lần 1 cần bổ sung động từ to be. Đủ ý nhưng còn lỗi câu.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('writingTopicHistoryButton')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('writingTopicHistoryBadge')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );

        // From Result page, switch to Attempt 2 via topic history sheet
        await tester.tap(find.byKey(const Key('writingTopicHistoryButton')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('topicHistoryView_${sub2.id}')));
        await tester.pumpAndSettle();

        expect(find.text('Lần nộp thứ 2'), findsOneWidget);
        expect(find.text('9.0'), findsOneWidget);
        expect(
          find.text('Lần 2 viết rất tự nhiên. Đạt vượt kỳ vọng A1.'),
          findsOneWidget,
        );

        // From Result page, tap "Đưa vào khung viết" on Attempt 1 -> pops back and populates writingInput
        await tester.tap(find.byKey(const Key('writingTopicHistoryButton')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(ValueKey('topicHistoryLoad_${sub1.id}')),
        );
        await tester.tap(find.byKey(ValueKey('topicHistoryLoad_${sub1.id}')));
        await tester.pumpAndSettle();

        expect(find.text('Luyện viết'), findsOneWidget);
        final editor = tester.widget<TextField>(
          find.byKey(const Key('writingInput')),
        );
        expect(editor.controller!.text, essay1);
        expect(
          find.text('Đã đưa nội dung Lần 1 vào khung viết.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'WritingTaskPage renders Option A 2-tab layout at 320px, strict ui-dna editor geometry, checklist without injecting hint text, and respects disableAnimations',
      (tester) async {
        final model = PreviewModel();
        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 720),
                disableAnimations: true,
              ),
              child: WritingTaskPage(model: model, item: item),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Luyện viết'), findsOneWidget);
        expect(find.text('Email hỏi tìm áo khoác bỏ quên'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('writing-task-hero-image')),
          findsOneWidget,
        );
        expect(find.byTooltip('Báo vấn đề'), findsNothing);
        expect(find.byKey(const Key('writingTabCompose')), findsOneWidget);
        expect(find.byKey(const Key('writingHints')), findsOneWidget);
        expect(find.text('Soạn bài'), findsOneWidget);
        expect(find.text('Dàn ý'), findsOneWidget);
        expect(find.text('Thu gọn đề'), findsOneWidget);
        expect(find.byKey(const Key('quickViewGuideButton')), findsNothing);
        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);
        // Guide tab content is hidden while Compose tab is active
        expect(find.text('Identity'), findsNothing);

        // Collapse and re-expand prompt card smoothly
        await tester.tap(find.byKey(const Key('togglePromptExpand')));
        await tester.pumpAndSettle();
        expect(find.text('Xem đề'), findsOneWidget);
        await tester.tap(find.byKey(const Key('togglePromptExpand')));
        await tester.pumpAndSettle();
        expect(find.text('Thu gọn đề'), findsOneWidget);

        // Switch to Dàn ý.
        await tester.tap(find.byKey(const Key('writingHints')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('expectedPoint_0')), findsOneWidget);
        expect(find.text('Identity'), findsOneWidget);
        expect(find.text('0/3 đã tích'), findsNothing);
        expect(find.text('3 cấu trúc'), findsNothing);
        expect(find.byKey(const Key('backToComposeTabButton')), findsNothing);

        await tester.tap(find.byKey(const Key('expectedPoint_0')));
        await tester.pumpAndSettle();
        expect(find.text('1/3 đã tích'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('writingGuideTabBadge')),
            matching: find.text('1/3'),
          ),
          findsOneWidget,
        );

        await Scrollable.ensureVisible(
          tester.element(find.byKey(const ValueKey('targetGrammarCard_0'))),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('targetGrammarCard_0')),
          findsOneWidget,
        );
        expect(find.text('Thì quá khứ đơn'), findsOneWidget);
        expect(
          find.textContaining('Past Simple: stayed, forgot'),
          findsOneWidget,
        );

        final chrome = tester.widget<AnimatedContainer>(
          find.byKey(const ValueKey('writingOverlayTopBarSurface')),
        );
        final header = chrome.decoration! as BoxDecoration;
        expect(header.color, AppColors.grey0);
        expect(
          header.borderRadius,
          const BorderRadius.vertical(bottom: Radius.circular(16)),
        );

        // The tabs also provide the way back to Compose.
        tester
            .widget<WritingHeroScaffold>(find.byType(WritingHeroScaffold))
            .scrollController
            .jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('writingTabCompose')));
        await tester.pumpAndSettle();

        await Scrollable.ensureVisible(
          tester.element(find.byKey(const Key('writingInput'))),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();

        // Checking expectedPoint must NOT inject text; verify strict ui-dna editor geometry
        final editor = tester.widget<TextField>(
          find.byKey(const Key('writingInput')),
        );
        expect(editor.controller!.text, isEmpty);
        expect(editor.textAlignVertical, TextAlignVertical.top);
        final decoration = editor.decoration!;
        expect(decoration.fillColor, AppColors.grey50);
        expect(decoration.contentPadding, const EdgeInsets.all(16));
        for (final border in [
          decoration.border,
          decoration.enabledBorder,
          decoration.focusedBorder,
          decoration.errorBorder,
          decoration.focusedErrorBorder,
        ]) {
          final outline = border as OutlineInputBorder;
          expect(outline.borderRadius, AppRadius.tagRadius);
          expect(outline.borderSide.width, 1.5);
        }

        await tester.enterText(
          find.byKey(const Key('writingInput')),
          'Dear Sir, I am writing to report my lost jacket.',
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(
          find.text('10 / 60–80 từ (cần ≥ 20)', skipOffstage: false),
          findsOneWidget,
        );

        final input = find.byKey(const Key('writingInput'));
        final handle = find.byKey(const Key('writingEditorResizeHandle'));
        await Scrollable.ensureVisible(tester.element(handle), alignment: 0.5);
        await tester.pumpAndSettle();
        final initialHeight = tester.getSize(input).height;

        await tester.drag(handle, const Offset(0, 100));
        await tester.pumpAndSettle();
        final expandedHeight = tester.getSize(input).height;
        expect(expandedHeight, greaterThan(initialHeight));

        await Scrollable.ensureVisible(tester.element(handle), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.drag(handle, const Offset(0, -160));
        await tester.pumpAndSettle();
        expect(tester.getSize(input).height, lessThan(initialHeight));
        expect(
          editor.controller!.text,
          'Dear Sir, I am writing to report my lost jacket.',
        );
        expect(
          model.getDraft(item.id),
          'Dear Sir, I am writing to report my lost jacket.',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WritingTaskPage supports 4-state adaptive CTA and previous evaluation link when editing after grading',
      (tester) async {
        final model = PreviewModel();
        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );
        tester.view.physicalSize = const Size(414, 888);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: WritingTaskPage(model: model, item: item),
          ),
        );
        await tester.pumpAndSettle();

        ElevatedButton ctaButton() => tester.widget<ElevatedButton>(
          find.descendant(
            of: find.byKey(const Key('writingAiEvaluate')),
            matching: find.byType(ElevatedButton),
          ),
        );

        // State 1: Not evaluated & < 20 words -> disabled
        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);
        expect(ctaButton().onPressed, isNull);

        // State 2: Not evaluated & >= 20 words -> enabled
        const longDraft =
            'Dear Hotel Receptionist, my name is Nam and I stayed in room 302 last weekend from Friday to Sunday. I left my blue jacket inside the closet.';
        await tester.enterText(
          find.byKey(const Key('writingInput')),
          longDraft,
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);
        expect(ctaButton().onPressed, isNotNull);

        // State 3: Evaluated & unchanged draft -> Xem đánh giá của AI
        await model.saveItemDraft(item.id, longDraft, 4);
        await model.saveEvaluation(
          item.id,
          _sampleEvaluation(
            summaryVi: 'Đạt chuẩn A2.',
            encouragementVi: 'Rất tốt!',
            overallCommentVi: 'Bố cục rõ ràng.',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WritingTaskPage(model: model, item: item),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Xem đánh giá của AI'), findsOneWidget);
        expect(ctaButton().onPressed, isNotNull);
        expect(
          find.byKey(const Key('viewPreviousEvaluationButton')),
          findsNothing,
        );

        // State 4: Evaluated & edited -> Chấm lại bài viết với AI + Xem đánh giá trước
        await tester.enterText(
          find.byKey(const Key('writingInput')),
          '$longDraft Could you please check with housekeeping and reply soon?',
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Chấm lại bài viết với AI'), findsOneWidget);
        expect(ctaButton().onPressed, isNotNull);
        await tester.scrollUntilVisible(
          find.byKey(const Key('viewPreviousEvaluationButton')),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('viewPreviousEvaluationButton')),
          findsOneWidget,
        );
      },
    );

    testWidgets('WritingReviewPage renders submitted content and rubric info', (
      tester,
    ) async {
      final model = PreviewModel();
      model.drafts[0] = 'My completed essay content here.';

      await tester.pumpWidget(
        MaterialApp(home: WritingReviewPage(model: model)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Bài viết 1/'), findsOneWidget);
      expect(find.text('My completed essay content here.'), findsOneWidget);
      expect(find.text('Chấm bài này với AI (CEFR)'), findsOneWidget);
      expect(
        find.text('Thông tin tiêu chí Rubric CEFR', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets(
      'WritingEvaluationResultPage renders Option A score circle, 3 sliding tabs (Sửa câu / Ngữ pháp / Bài mẫu), submitted vs sample switch, rewrite, and next prompt',
      (tester) async {
        final model = PreviewModel();
        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );
        final nextItem = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-002',
        );
        tester.view.physicalSize = const Size(414, 888);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const submittedEssay =
            'Dear Hotel Receptionist, my name is Nam and I stayed in room 302 last weekend. Yesterday I realize I forgot my dark blue jacket.';
        final evaluation = _sampleEvaluation(
          summaryVi: 'Bài viết đạt chuẩn A2.',
          encouragementVi: 'Tiếp tục luyện tập nhé!',
          grammarChecklist: const [
            GrammarChecklistItem(
              grammarPoint: 'Thì quá khứ đơn (Past Simple: stayed, forgot)',
              status: GrammarStatus.mastered,
              evidenceSentence: 'I stayed in room 302.',
              feedbackVi: 'Sử dụng tốt quá khứ đơn.',
            ),
            GrammarChecklistItem(
              grammarPoint: 'Câu hỏi đề nghị lịch sự (Can you / Could you)',
              status: GrammarStatus.notUsed,
              evidenceSentence: '',
              feedbackVi: 'Nên thêm câu hỏi lịch sự Could you...',
            ),
          ],
          improvementSteps: const ['Bổ sung thêm mô tả chi tiết'],
          feedback: const [
            WritingFeedbackItem(
              originalSentence: 'Yesterday I realize I forgot my jacket.',
              issueVi: 'Chưa chia quá khứ đơn',
              suggestion: 'Yesterday I realized that I had left my jacket.',
              explanationVi: 'Dùng realized với mốc Yesterday.',
            ),
          ],
          overallCommentVi: 'Bài viết tốt.',
        );

        await model.saveItemDraft(item.id, submittedEssay);
        await model.saveScore(item.id, 7.5);
        await model.saveEvaluation(item.id, evaluation);
        await model.addSubmission(
          item.id,
          essay: submittedEssay,
          evaluation: evaluation,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: WritingTaskPage(
              model: model,
              item: item,
              candidateItems: [item, nextItem],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xem đánh giá của AI'), findsOneWidget);
        expect(find.text('Gửi bài để AI đánh giá'), findsNothing);

        await tester.tap(find.text('Xem đánh giá của AI'));
        await tester.pumpAndSettle();

        Finder resultScrollable() => find.byType(Scrollable).first;

        expect(find.text('Kết quả đánh giá'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('writing-result-hero-image')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('writingResultScoreCircle')),
          findsOneWidget,
        );
        expect(find.text('7.5'), findsOneWidget);
        expect(find.text('/ 10'), findsOneWidget);
        expect(find.textContaining('/ 5.0'), findsNothing);
        expect(
          find.text('Bài viết đạt chuẩn A2. Bài viết tốt.'),
          findsOneWidget,
        );

        // Tab 0 (Sửa câu) is selected by default: sentence feedback + improvement steps card
        await tester.scrollUntilVisible(
          find.text('Phân tích & Sửa từng câu'),
          150,
          scrollable: resultScrollable(),
        );
        await tester.pumpAndSettle();
        expect(find.text('Phân tích & Sửa từng câu'), findsOneWidget);
        expect(
          find.text('Yesterday I realized that I had left my jacket.'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('resultStepsCard')),
          150,
          scrollable: resultScrollable(),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bổ sung thêm mô tả chi tiết'), findsOneWidget);

        // Tab 1 (Ngữ pháp): WritingGrammarFormulaCard + status pills
        await tester.scrollUntilVisible(
          find.byKey(const Key('resultGrammarAccordion')),
          -150,
          scrollable: resultScrollable(),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đã áp dụng tốt'), findsNothing);
        await tester.tap(find.byKey(const Key('resultGrammarAccordion')));
        await tester.pumpAndSettle();
        expect(find.text('Đối chiếu ngữ pháp mục tiêu'), findsOneWidget);
        expect(find.text('Đã áp dụng tốt'), findsOneWidget);
        expect(find.text('Chưa sử dụng'), findsOneWidget);

        // Tab 2 (Bài mẫu): switch between Bài đã nộp and Bài mẫu chuẩn A2
        await tester.tap(find.byKey(const Key('resultEssaySampleAccordion')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('resultSubmittedEssayTab')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('resultSampleEssayTab')), findsOneWidget);
        expect(find.textContaining('Yesterday I realize'), findsOneWidget);

        await tester.tap(find.byKey(const Key('resultSampleEssayTab')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('with two white pockets inside the closet'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('resultSubmittedEssayTab')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Yesterday I realize'), findsOneWidget);

        // Đề tiếp theo switches WritingTaskPage in-place to nextItem
        await tester.tap(find.byKey(const Key('nextWritingPromptButton')));
        await tester.pumpAndSettle();
        expect(find.text('Luyện viết'), findsOneWidget);
        expect(find.text(nextItem.displayTitle), findsOneWidget);

        // Re-open item 1 to verify Viết lại clears active evaluation while keeping topic history
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WritingTaskPage(
              model: model,
              item: item,
              candidateItems: [item, nextItem],
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Xem đánh giá của AI'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('rewriteButton')), findsOneWidget);
        await tester.tap(find.byKey(const Key('rewriteButton')));
        await tester.pumpAndSettle();

        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);
        expect(find.text('Xem đánh giá của AI'), findsNothing);
        expect(model.getSubmissions(item.id).length, 1);
      },
    );

    testWidgets(
      'WritingEvaluationResultPage renders zero-error state cleanly at 320px with animations disabled',
      (tester) async {
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-b2-004',
        );
        final result = _sampleEvaluation(
          status: LevelEvaluationStatus.exceedsExpectations,
          summaryVi: 'Vượt chuẩn B2.',
          encouragementVi: 'Xuất sắc!',
          overallCommentVi: 'Rất thuyết phục.',
          feedback: const [],
          estimatedCefr: 'B2',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 720),
                disableAnimations: true,
              ),
              child: WritingEvaluationResultPage(
                result: result,
                prompt: item.prompt,
                essay: item.sampleText!,
                item: item,
                attemptNumber: 1,
                onNextItem: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('9.0'), findsOneWidget);
        expect(find.text('Vượt kỳ vọng'), findsOneWidget);
        expect(find.text('0 lỗi câu'), findsOneWidget);
        expect(find.text('Không phát hiện lỗi câu cần sửa'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
