import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_radius.dart';
import 'package:mobile/features/learning/preview_model.dart';
import 'package:mobile/features/learning/writing_evaluation_service.dart';
import 'package:mobile/features/learning/writing_practice_page.dart';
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

  group('WritingEvaluationResult', () {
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
      },
    );

    test(
      'defaultItems contain 22 curated prompts covering A1-C2 and all 6 categories',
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
        expect(byExternalId.resolvedCategory, WritingPracticeItem.categoryLetterEmail);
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
        expect(byPromptPrefix.displayTitle, 'Làm việc từ xa hay tại văn phòng?');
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
        expect(unknownItem.displayTitle, isNot('Bài luận (Opinion Essay) · B2'));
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
        expect(api.requestedPaths, contains('/api/v1/assessment/writing/items'));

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
      'WritingPracticeListPage hides status pills, merges server subset, and renders 7 category chips',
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
        expect(find.text('Ngân hàng Đề Luyện Viết (CEFR)'), findsNothing);
        expect(find.text('Bắt đầu viết'), findsNothing);
        expect(find.text('0.0'), findsNothing);
        expect(find.text('Chưa làm'), findsNothing);
        expect(find.text('Đang viết'), findsNothing);

        expect(
          find.byKey(const ValueKey('writing-level-dropdown')),
          findsOneWidget,
        );
        expect(find.text('Tất cả cấp độ'), findsOneWidget);

        final historyBtn = find.byKey(const ValueKey('writing-history'));
        expect(historyBtn, findsOneWidget);
        expect(
          tester.widget<IconButton>(historyBtn).tooltip,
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
          expect(find.byKey(ValueKey('writing-filter-$chipId')), findsOneWidget);
        }

        // First card is A1 curated prompt; remote UUID A2 item is also merged with Vietnamese title
        expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsOneWidget);
        expect(find.text('Email hỏi tìm áo khoác bỏ quên'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('writing-item-11111111-2222-4333-8444-555555555555')),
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

        // Even with a saved draft, no "Đang viết" or "Chưa làm" pill is displayed
        expect(find.text('Đang viết'), findsNothing);
        expect(find.text('Chưa làm'), findsNothing);

        // Filter to Báo cáo & Đề xuất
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

        // Filter CEFR dropdown to A1 while REPORT_PROPOSAL is selected -> empty state
        final dropdown = find.byKey(const ValueKey('writing-level-dropdown'));
        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
          expect(
            find.widgetWithText(CheckedPopupMenuItem<String>, level),
            findsOneWidget,
          );
        }
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<String>, 'A1'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cấp độ A1'), findsOneWidget);
        expect(find.text('Đặt lại bộ lọc'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('writing-reset-filters')));
        await tester.pumpAndSettle();
        expect(find.text('Tất cả cấp độ'), findsOneWidget);

        // Filter CEFR dropdown to C1 -> shows C1 prompts only
        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<String>, 'C1'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Cấp độ C1'), findsOneWidget);
        expect(
          find.text('Đô thị hóa nhanh và giao thông bền vững'),
          findsOneWidget,
        );
        expect(find.text('Giới thiệu bản thân với câu lạc bộ'), findsNothing);

        // Filter CEFR dropdown to C2 -> shows C2 prompts only
        await tester.ensureVisible(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<String>, 'C2'),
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
      'Custom writing prompt sheet supports 6 categories and A1-C2, enforces ui-dna multiline geometry, validates length, and opens WritingTaskPage',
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

        // Select category REPORT_PROPOSAL and level C1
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

        // Short prompt fails validation and stays in sheet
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
        expect(find.text('Luyện Viết'), findsNothing);

        // Fill sample for chosen category/level and submit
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

        expect(find.text('Luyện Viết'), findsOneWidget);
        expect(find.text('Báo cáo & Đề xuất'), findsOneWidget);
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

        // Populate 1 evaluated item and 1 drafted item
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
          const WritingEvaluationResult(
            levelEvaluation: LevelEvaluation(
              status: LevelEvaluationStatus.meetsExpectations,
              summaryVi: 'Bài làm tốt ở mức A2.',
              encouragementVi: 'Tiếp tục phát huy!',
            ),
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

        // Tap evaluated item -> opens result page -> rewrite clears eval & opens WritingTaskPage
        await tester.tap(
          find.byKey(ValueKey('writing-history-item-${gradedItem.id}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đánh giá Bài viết AI'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('rewriteButton')),
          200,
        );
        await tester.tap(find.byKey(const Key('rewriteButton')));
        await tester.pumpAndSettle();

        expect(find.text('Luyện Viết'), findsOneWidget);
        expect(model.itemEvaluations.containsKey(gradedItem.id), isFalse);

        // Back to history and tap draft item -> opens WritingTaskPage directly
        await tester.tap(find.byTooltip('Quay lại'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(ValueKey('writing-history-item-${draftItem.id}')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Luyện Viết'), findsOneWidget);
      },
    );

    testWidgets(
      'WritingTaskPage renders prompt, target grammars, and updates word count',
      (tester) async {
        final model = PreviewModel();
        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: WritingTaskPage(model: model, item: item),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Luyện Viết'), findsOneWidget);
        expect(find.text('Thư tín / Email'), findsOneWidget);
        expect(find.text('Thu gọn đề'), findsOneWidget);
        expect(find.text('Thử thách Ngữ pháp Mục tiêu'), findsOneWidget);
        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('writingInput')),
          200,
        );
        await tester.enterText(
          find.byKey(const Key('writingInput')),
          'Dear Sir, I am writing to report my lost jacket.',
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('10 từ', skipOffstage: false),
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
      'WritingTaskPage shows Xem đánh giá của AI when evaluated and reverts when rewriting',
      (tester) async {
        final model = PreviewModel();
        final item = WritingPracticeItem.defaultItems.firstWhere(
          (e) => e.id == 'cefr-write-a2-001',
        );
        await model.saveScore(item.id, 8.0);
        await model.saveEvaluation(
          item.id,
          const WritingEvaluationResult(
            levelEvaluation: LevelEvaluation(
              status: LevelEvaluationStatus.meetsExpectations,
              summaryVi: 'Bài viết đạt chuẩn A2.',
              encouragementVi: 'Tiếp tục luyện tập nhé!',
            ),
            grammarChecklist: [
              GrammarChecklistItem(
                grammarPoint: 'Thì quá khứ đơn',
                status: GrammarStatus.mastered,
                evidenceSentence: 'I stayed in room 302.',
                feedbackVi: 'Sử dụng tốt quá khứ đơn.',
              ),
            ],
            improvementSteps: ['Bổ sung thêm mô tả chi tiết'],
            feedback: [],
            overallCommentVi: 'Bài viết tốt.',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: WritingTaskPage(model: model, item: item),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xem đánh giá của AI'), findsOneWidget);
        expect(find.text('Gửi bài để AI đánh giá'), findsNothing);

        await tester.tap(find.text('Xem đánh giá của AI'));
        await tester.pumpAndSettle();

        expect(find.text('Đánh giá Bài viết AI'), findsOneWidget);
        expect(find.text('Thử thách Ngữ pháp Mục tiêu'), findsOneWidget);
        expect(find.text('Đã áp dụng tốt'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Viết lại để áp dụng góp ý'),
          200,
        );
        expect(find.text('Viết lại để áp dụng góp ý'), findsOneWidget);

        await tester.tap(find.text('Viết lại để áp dụng góp ý'));
        await tester.pumpAndSettle();

        expect(find.text('Gửi bài để AI đánh giá'), findsOneWidget);
        expect(find.text('Xem đánh giá của AI'), findsNothing);
      },
    );
  });
}
