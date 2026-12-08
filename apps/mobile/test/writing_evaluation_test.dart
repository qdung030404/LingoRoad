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
part 'writing_evaluation_widget_cases_1.dart';
part 'writing_evaluation_widget_cases_2.dart';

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
    _registerWritingWidgetCases1();
    _registerWritingWidgetCases2();
  });
}
