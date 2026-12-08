part of 'writing_evaluation_test.dart';

void _registerWritingWidgetCases2() {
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
}
