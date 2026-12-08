part of 'writing_evaluation_test.dart';

void _registerWritingWidgetCases1() {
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

}
