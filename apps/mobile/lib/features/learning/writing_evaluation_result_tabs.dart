part of 'writing_evaluation_result_page.dart';

extension _WritingEvaluationResultTabs on _WritingEvaluationResultPageState {
  Widget _buildFeedbackTabPane({
    required WritingEvaluationResult result,
    required int fbCount,
    required bool isNarrow,
  }) {
    final steps = result.improvementSteps;
    final cardPad = AppSpacing.all(isNarrow ? 14 : 16);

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
                title: context.tr('learning.writing.result.feedback_section_title'),
                badgeText: fbCount == 0
                    ? context.tr('learning.writing.result.feedback_zero_badge')
                    : context.tr(
                        'learning.writing.result.feedback_count_badge',
                        args: {'count': fbCount},
                      ),
                badgeActive: fbCount == 0,
                isNarrow: isNarrow,
              ),
              if (fbCount > 0) ...[
                AppSpacing.gapH12,
                for (var i = 0; i < fbCount; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: AppSpacing.symmetric(vertical: 14),
                      child: Divider(height: 1, color: AppColors.grey50),
                    ),
                  _buildFeedbackItem(result.feedback[i], i),
                ],
              ] else ...[
                AppSpacing.gapH10,
                Container(
                  padding: AppSpacing.all14,
                  decoration: BoxDecoration(
                    color: AppColors.success0,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.emeraldMint320),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: AppSpacing.top1,
                        child: Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.success200,
                          size: 20,
                        ),
                      ),
                      AppSpacing.gapW10,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'learning.writing.result.no_sentence_errors_title',
                              ),
                              style: designText(
                                15,
                                weight: FontWeight.w700,
                                color: AppColors.success200,
                                height: 1.38,
                              ),
                            ),
                            AppSpacing.gapH4,
                            Text(
                              context.tr(
                                'learning.writing.result.no_sentence_errors_body',
                              ),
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
          AppSpacing.gapH14,
          FigmaCard(
            key: const Key('resultStepsCard'),
            padding: cardPad,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader(
                  icon: Icons.lightbulb_outline_rounded,
                  title: context.tr(
                    'learning.writing.result.improvement_steps_title',
                  ),
                  badgeText: context.tr(
                    'learning.writing.result.improvement_steps_badge',
                    args: {'count': steps.length},
                  ),
                  warnIcon: true,
                  isNarrow: isNarrow,
                ),
                AppSpacing.gapH12,
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) AppSpacing.gapH10,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        margin: AppSpacing.top1,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.chipSmRadius,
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
                      AppSpacing.gapW10,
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
          padding: AppSpacing.badgePadding,
          decoration: BoxDecoration(
            color: AppColors.error0,
            borderRadius: AppRadius.tagRadius,
            border: AppBorders.errorSoft,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: AppSpacing.top1,
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 15,
                  color: AppColors.error200,
                ),
              ),
              AppSpacing.gapW6,
              Flexible(
                child: Text(
                  issue.isNotEmpty
                      ? context.tr(
                          'learning.writing.result.sentence_issue_title',
                          args: {'index': indexLabel, 'issue': issue},
                        )
                      : context.tr(
                          'learning.writing.result.sentence_title',
                          args: {'index': indexLabel},
                        ),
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
        AppSpacing.gapH8,
        _buildAccentCallout(
          muted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('learning.writing.result.you_wrote_label'),
                style: designText(
                  12.5,
                  weight: FontWeight.w700,
                  color: AppColors.grey700,
                  height: 1.3,
                ),
              ),
              AppSpacing.gapH3,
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
        AppSpacing.gapH8,
        _buildAccentCallout(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('learning.writing.result.suggestion_label'),
                style: designText(
                  12.5,
                  color: AppColors.primary700,
                  weight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              AppSpacing.gapH3,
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
          AppSpacing.gapH9,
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
        padding: AppSpacing.all(isNarrow ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              icon: Icons.checklist_rtl_rounded,
              title: context.tr('learning.writing.result.grammar_section_title'),
              badgeText: context.tr(
                'learning.writing.result.grammar_achieved_badge',
                args: {'mastered': masteredCount, 'total': totalGrammar},
              ),
              badgeActive: totalGrammar > 0 && masteredCount == totalGrammar,
              isNarrow: isNarrow,
            ),
            AppSpacing.gapH12,
            if (checklist.isEmpty)
              Container(
                width: double.infinity,
                padding: AppSpacing.all14,
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.cardSm,
                  border: AppBorders.subtle,
                ),
                child: Text(
                  context.tr('learning.writing.result.grammar_empty'),
                  style: designText(
                    14,
                    color: AppColors.grey800,
                    height: 1.5,
                  ),
                ),
              )
            else
              for (var i = 0; i < checklist.length; i++) ...[
                if (i > 0) AppSpacing.gapH10,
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
        border = AppColors.emeraldMint320;
        ink = AppColors.success200;
        icon = Icons.check_circle_outline_rounded;
      case GrammarStatus.attemptedWithErrors:
        bg = AppColors.warning0;
        border = AppColors.amber120;
        ink = AppColors.warning300;
        icon = Icons.error_outline_rounded;
      case GrammarStatus.notUsed:
        bg = AppColors.grey50;
        border = AppColors.grey200;
        ink = AppColors.grey800;
        icon = Icons.remove_circle_outline_rounded;
    }

    return Container(
      padding: AppSpacing.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.tagRadius,
        border: AppBorders.solid(border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: ink),
          AppSpacing.gapW4,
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
        : (hasOriginal
              ? essayText
              : context.tr('learning.writing.history_sheet.no_essay_content'));
    final essayStyle = designText(15.5, color: AppColors.grey900, height: 1.62);

    final tipText = _showSampleTab
        ? (hasSample
            ? context.tr(
                'learning.writing.result.tip_sample',
                args: {'cefr': resolvedCefr},
              )
            : context.tr('learning.writing.result.tip_prompt'))
        : (hasOriginal
              ? context.tr('learning.writing.result.tip_submitted')
              : context.tr('learning.writing.result.tip_no_content'));

    return KeyedSubtree(
      key: const ValueKey('result-pane-sample'),
      child: FigmaCard(
        padding: AppSpacing.all(isNarrow ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              icon: Icons.menu_book_rounded,
              title: hasSample
                  ? context.tr(
                      'learning.writing.result.sample_section_title',
                      args: {'cefr': resolvedCefr},
                    )
                  : context.tr(
                      'learning.writing.result.sample_prompt_section_title',
                    ),
              isNarrow: isNarrow,
            ),
            AppSpacing.gapH12,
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
                      ? context.tr('learning.writing.result.submitted_tab_empty')
                      : context.tr(
                          'learning.writing.result.submitted_tab_words',
                          args: {'count': essayWords},
                        ),
                ),
                WritingSegmentTab(
                  key: const Key('resultSampleEssayTab'),
                  label: hasSample
                      ? context.tr(
                          'learning.writing.result.sample_tab_cefr',
                          args: {'cefr': resolvedCefr},
                        )
                      : context.tr('learning.writing.result.sample_tab_prompt'),
                ),
              ],
            ),
            AppSpacing.gapH10,
            Container(
              width: double.infinity,
              padding: AppSpacing.all14,
              decoration: BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.subtle,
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
            AppSpacing.gapH8,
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
            borderRadius: AppRadius.smRadius,
          ),
          child: Icon(
            icon,
            size: 18,
            color: warnIcon ? AppColors.warning300 : AppColors.primary700,
          ),
        ),
        AppSpacing.gapW10,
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
          AppSpacing.gapW8,
          Container(
            padding: AppSpacing.symmetric(horizontal: 9, vertical: 3.5),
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
      padding: AppSpacing.tilePadding,
      decoration: BoxDecoration(
        color: muted ? AppColors.grey25 : AppColors.primary25,
        borderRadius: AppRadius.smRadius,
        border: AppBorders.solid(muted ? AppColors.grey100 : AppColors.primary100),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: muted ? AppColors.grey300 : AppColors.primary500,
                borderRadius: AppRadius.microRadius,
              ),
            ),
            AppSpacing.gapW10,
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    final rewriteButton = CustomAppButton(
      key: const Key('rewriteButton'),
      text: context.tr('learning.writing.result.rewrite_button'),
      onPressed: () => Navigator.of(context).pop(true),
    );

    final doneButton = CustomAppButton(
      key: const Key('doneWritingResultButton'),
      text: context.tr('learning.practice.backHome'),
      fontSize: 14,
      isSecondary: true,
      onPressed: () {
        if (LearningHomeNavigation.hasHome(context)) {
          LearningHomeNavigation.go(context);
        } else {
          widget.onDone?.call();
          Navigator.of(context).pop(false);
        }
      },
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        rewriteButton,
        AppSpacing.gapH8,
        if (widget.onNextItem != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final nextButton = CustomAppButton(
                key: const Key('nextWritingPromptButton'),
                text: context.tr('learning.writing.result.next_prompt_button'),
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
                    AppSpacing.gapH8,
                    doneButton,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: nextButton),
                  AppSpacing.gapW8,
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
