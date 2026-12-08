part of 'writing_evaluation_result_page.dart';

extension _WritingEvaluationResultTabs on _WritingEvaluationResultPageState {
  Widget _buildFeedbackTabPane({
    required WritingEvaluationResult result,
    required int fbCount,
    required bool isNarrow,
  }) {
    final steps = result.improvementSteps;
    final cardPad = EdgeInsets.all(isNarrow ? 14 : 16);

    return Column(
      key: const ValueKey('result-pane-feedback'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FigmaCard(
          padding: cardPad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(
                icon: Icons.edit_note_rounded,
                title: 'Phân tích & Sửa từng câu',
                badgeText: fbCount == 0 ? '0 lỗi' : '$fbCount câu',
                badgeActive: fbCount == 0,
                isNarrow: isNarrow,
              ),
              if (fbCount > 0) ...[
                const SizedBox(height: 12),
                for (var i = 0; i < fbCount; i++) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(height: 1, color: AppColors.grey50),
                    ),
                  _buildFeedbackItem(result.feedback[i], i),
                ],
              ] else ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.success0,
                    borderRadius: AppRadius.cardSm,
                    border: Border.all(color: const Color(0xFF8CD9A3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.success200,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Không phát hiện lỗi câu cần sửa',
                              style: designText(
                                15,
                                weight: FontWeight.w700,
                                color: AppColors.success200,
                                height: 1.38,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Các câu văn được diễn đạt tự nhiên, chuẩn xác và bám sát ngữ cảnh bài viết.',
                              style: designText(
                                13.5,
                                color: AppColors.primary800,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (steps.isNotEmpty) ...[
          const SizedBox(height: 14),
          FigmaCard(
            key: const Key('resultStepsCard'),
            padding: cardPad,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader(
                  icon: Icons.lightbulb_outline_rounded,
                  title: 'Các bước cải thiện tiếp theo',
                  badgeText: '${steps.length} gợi ý',
                  warnIcon: true,
                  isNarrow: isNarrow,
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.only(top: 1),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: designText(
                            13,
                            color: AppColors.primary700,
                            weight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          steps[i],
                          style: designText(
                            14.5,
                            color: AppColors.grey900,
                            height: 1.52,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFeedbackItem(WritingFeedbackItem item, int index) {
    final indexLabel = (index + 1).toString().padLeft(2, '0');
    final issue = item.issueVi.trim();
    final explanation = item.explanationVi.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.error0,
            borderRadius: AppRadius.tagRadius,
            border: Border.all(color: AppColors.error25),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 15,
                  color: AppColors.error200,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  issue.isNotEmpty ? 'Câu $indexLabel · $issue' : 'Câu $indexLabel',
                  style: designText(
                    13,
                    weight: FontWeight.w600,
                    color: AppColors.error200,
                    height: 1.38,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _buildAccentCallout(
          muted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn đã viết',
                style: designText(
                  12.5,
                  weight: FontWeight.w700,
                  color: AppColors.grey700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              ContextualLookupText.plain(
                item.originalSentence,
                style: designText(
                  15.5,
                  color: AppColors.grey900,
                  weight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _buildAccentCallout(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gợi ý diễn đạt chuẩn',
                style: designText(
                  12.5,
                  color: AppColors.primary700,
                  weight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              ContextualLookupText.plain(
                item.suggestion,
                style: designText(
                  15.5,
                  color: AppColors.grey900,
                  weight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        if (explanation.isNotEmpty) ...[
          const SizedBox(height: 9),
          Text(
            explanation,
            style: designText(
              14,
              color: AppColors.grey800,
              height: 1.52,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGrammarTabPane({
    required WritingEvaluationResult result,
    required int masteredCount,
    required int totalGrammar,
    required bool isNarrow,
  }) {
    final checklist = result.grammarChecklist;

    return KeyedSubtree(
      key: const ValueKey('result-pane-grammar'),
      child: FigmaCard(
        padding: EdgeInsets.all(isNarrow ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              icon: Icons.checklist_rtl_rounded,
              title: 'Đối chiếu ngữ pháp mục tiêu',
              badgeText: '$masteredCount/$totalGrammar đạt',
              badgeActive: totalGrammar > 0 && masteredCount == totalGrammar,
              isNarrow: isNarrow,
            ),
            const SizedBox(height: 12),
            if (checklist.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.cardSm,
                  border: Border.all(color: AppColors.grey100),
                ),
                child: Text(
                  'Chưa có danh sách ngữ pháp mục tiêu cho đề bài này.',
                  style: designText(
                    14,
                    color: AppColors.grey800,
                    height: 1.5,
                  ),
                ),
              )
            else
              for (var i = 0; i < checklist.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                WritingGrammarFormulaCard(
                  rawGrammarPoint: checklist[i].grammarPoint,
                  tone: _grammarToneOf(checklist[i].status),
                  statusPill: _buildGrammarStatusPill(checklist[i]),
                  evidenceSentence: checklist[i].evidenceSentence.trim().isEmpty
                      ? null
                      : checklist[i].evidenceSentence.trim(),
                  feedbackVi: checklist[i].feedbackVi.trim().isEmpty
                      ? null
                      : checklist[i].feedbackVi.trim(),
                ),
              ],
          ],
        ),
      ),
    );
  }

  WritingGrammarCardTone _grammarToneOf(GrammarStatus status) {
    switch (status) {
      case GrammarStatus.mastered:
        return WritingGrammarCardTone.mastered;
      case GrammarStatus.attemptedWithErrors:
        return WritingGrammarCardTone.warning;
      case GrammarStatus.notUsed:
        return WritingGrammarCardTone.neutral;
    }
  }

  Widget _buildGrammarStatusPill(GrammarChecklistItem item) {
    final Color bg;
    final Color border;
    final Color ink;
    final IconData icon;

    switch (item.status) {
      case GrammarStatus.mastered:
        bg = AppColors.success0;
        border = const Color(0xFF8CD9A3);
        ink = AppColors.success200;
        icon = Icons.check_circle_outline_rounded;
      case GrammarStatus.attemptedWithErrors:
        bg = AppColors.warning0;
        border = const Color(0xFFF5DEC0);
        ink = AppColors.warning300;
        icon = Icons.error_outline_rounded;
      case GrammarStatus.notUsed:
        bg = AppColors.grey50;
        border = AppColors.grey200;
        ink = AppColors.grey800;
        icon = Icons.remove_circle_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.tagRadius,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: ink),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              item.statusLabelVi,
              style: designText(
                12,
                color: ink,
                weight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleTabPane({
    required String resolvedCefr,
    required String? sampleText,
    required bool hasSample,
    required String essayText,
    required int essayWords,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    final hasOriginal = essayText.isNotEmpty;
    final displayText = _showSampleTab
        ? (hasSample ? sampleText! : widget.prompt)
        : (hasOriginal ? essayText : 'Không còn nội dung bài nộp này.');
    final essayStyle = designText(15.5, color: AppColors.grey900, height: 1.62);

    final tipText = _showSampleTab
        ? (hasSample
            ? 'Bài mẫu tham khảo chuẩn CEFR $resolvedCefr — chạm hoặc nhấn giữ từ bất kỳ để tra nghĩa.'
            : 'Đề bài gốc — chạm hoặc nhấn giữ từ bất kỳ để tra nghĩa.')
        : (hasOriginal
              ? 'Bài viết đã gửi chấm — chạm hoặc nhấn giữ từ bất kỳ để tra nghĩa.'
              : 'Bạn vẫn có thể xem phần nhận xét đã lưu.');

    return KeyedSubtree(
      key: const ValueKey('result-pane-sample'),
      child: FigmaCard(
        padding: EdgeInsets.all(isNarrow ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              icon: Icons.menu_book_rounded,
              title: hasSample
                  ? 'Bài viết & Bài mẫu chuẩn $resolvedCefr'
                  : 'Bài viết & Đề bài',
              isNarrow: isNarrow,
            ),
            const SizedBox(height: 12),
            WritingSlidingSegmentedControl(
              compact: true,
              selectedIndex: _showSampleTab ? 1 : 0,
              onSelected: (index) {
                final next = index == 1;
                if (next != _showSampleTab) {
                  _setState(() => _showSampleTab = next);
                }
              },
              tabs: [
                WritingSegmentTab(
                  key: const Key('resultSubmittedEssayTab'),
                  label: essayText.isEmpty
                      ? 'Bài đã nộp'
                      : 'Bài đã nộp ($essayWords từ)',
                ),
                WritingSegmentTab(
                  key: const Key('resultSampleEssayTab'),
                  label:
                      hasSample ? 'Bài mẫu chuẩn $resolvedCefr' : 'Đề bài gốc',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.cardSm,
                border: Border.all(color: AppColors.grey100),
              ),
              child: AnimatedSwitcher(
                duration: disableAnim
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: KeyedSubtree(
                  key: ValueKey(_showSampleTab ? 'sample' : 'submitted'),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _showSampleTab || hasOriginal
                        ? ContextualLookupText.plain(
                            displayText,
                            style: essayStyle,
                          )
                        : Text(displayText, style: essayStyle),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tipText,
              style: designText(
                12.5,
                color: AppColors.grey700,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    String? badgeText,
    bool badgeActive = false,
    bool warnIcon = false,
    required bool isNarrow,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: warnIcon ? AppColors.warning0 : AppColors.primary25,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: warnIcon ? AppColors.warning300 : AppColors.primary700,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: designHeading(
              isNarrow ? 15.5 : 17,
              height: 1.25,
            ),
          ),
        ),
        if (badgeText != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
            decoration: BoxDecoration(
              color: badgeActive ? AppColors.primary25 : AppColors.grey50,
              borderRadius: AppRadius.pill,
            ),
            child: Text(
              badgeText,
              style: designText(
                12.5,
                weight: FontWeight.w600,
                color: badgeActive ? AppColors.primary700 : AppColors.grey700,
                height: 1.25,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAccentCallout({
    required Widget child,
    bool muted = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: muted ? AppColors.grey25 : AppColors.primary25,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: muted ? AppColors.grey100 : AppColors.primary100,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: muted ? AppColors.grey300 : AppColors.primary500,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    final rewriteButton = CustomAppButton(
      key: const Key('rewriteButton'),
      text: 'Viết lại để áp dụng góp ý',
      onPressed: () => Navigator.of(context).pop(true),
    );

    final doneButton = CustomAppButton(
      key: const Key('doneWritingResultButton'),
      text: 'Hoàn tất',
      fontSize: 14,
      isSecondary: true,
      onPressed: () {
        widget.onDone?.call();
        Navigator.of(context).pop(false);
      },
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        rewriteButton,
        const SizedBox(height: 8),
        if (widget.onNextItem != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final nextButton = CustomAppButton(
                key: const Key('nextWritingPromptButton'),
                text: 'Đề tiếp theo',
                fontSize: 14,
                isSecondary: true,
                onPressed: () {
                  widget.onNextItem!();
                  Navigator.of(context).pop(false);
                },
              );
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    nextButton,
                    const SizedBox(height: 8),
                    doneButton,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: nextButton),
                  const SizedBox(width: 8),
                  Expanded(child: doneButton),
                ],
              );
            },
          )
        else
          doneButton,
      ],
    );
  }
}
