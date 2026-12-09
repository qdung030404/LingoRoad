part of 'writing_practice_page.dart';

class _CustomWritingPromptSheet extends StatefulWidget {
  const _CustomWritingPromptSheet({
    required this.initialCefr,
    this.initialCategory = WritingPracticeItem.categoryLetterEmail,
  });

  final String initialCefr;
  final String initialCategory;

  @override
  State<_CustomWritingPromptSheet> createState() =>
      _CustomWritingPromptSheetState();
}

class _CustomWritingPromptSheetState extends State<_CustomWritingPromptSheet> {
  final _titleController = TextEditingController();
  final _promptController = TextEditingController();
  late String _category =
      WritingPracticeItem.validCategories.contains(widget.initialCategory)
      ? widget.initialCategory
      : WritingPracticeItem.categoryLetterEmail;
  late String _cefrLevel = _cefrOrder.contains(widget.initialCefr)
      ? widget.initialCefr
      : 'A1';
  String? _validationError;

  @override
  void dispose() {
    _titleController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  OutlineInputBorder _singleLineBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.inputRadius,
    borderSide: AppBorders.side(color, width: 1.5),
  );

  OutlineInputBorder _multilineBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.tagRadius,
    borderSide: AppBorders.side(color, width: 1.5),
  );

  (int minWords, int maxWords) _wordRangeFor(String level) => switch (level) {
    'A1' => (25, 45),
    'A2' => (45, 80),
    'B1' => (80, 140),
    'B2' => (150, 220),
    'C1' => (220, 270),
    _ => (260, 320),
  };

  String _skillCodeFor(String category) {
    for (final option in _customCategoryOptions) {
      if (option.$1 == category) return option.$2;
    }
    return 'writing.transactional_letter';
  }

  String _categoryLabelFor(String category) {
    for (final option in _customCategoryOptions) {
      if (option.$1 == category) return context.tr(option.$3);
    }
    return context.tr('learning.writing.practice.category_letter_email');
  }

  void _fillSamplePrompt() {
    final (minW, maxW) = _wordRangeFor(_cefrLevel);
    final (sampleTitle, samplePrompt) = switch (_category) {
      WritingPracticeItem.categoryMessageNote => (
        context.tr('learning.writing.practice.custom_sample_title_message'),
        'Write a short message ($minW-$maxW words) to your friend about meeting this Saturday: suggest an activity, give the time and place, and ask for a quick reply.',
      ),
      WritingPracticeItem.categoryLetterEmail => (
        context.tr('learning.writing.practice.custom_sample_title_email'),
        'Write an email ($minW-$maxW words) to your pen pal about your recent weekend: say where you went, who you were with, and what made it memorable.',
      ),
      WritingPracticeItem.categoryStoryDiary => (
        context.tr('learning.writing.practice.custom_sample_title_story'),
        'Write a short story or diary entry ($minW-$maxW words) about an unexpected moment that changed your week: describe the setting, what happened, and what you learned.',
      ),
      WritingPracticeItem.categoryReviewArticle => (
        context.tr('learning.writing.practice.custom_sample_title_review'),
        'Write a review ($minW-$maxW words) of a book, film, or cafe you recently experienced: summarize what stands out, discuss pros and cons, and say who would enjoy it.',
      ),
      WritingPracticeItem.categoryReportProposal => (
        context.tr('learning.writing.practice.custom_sample_title_proposal'),
        'Write a proposal ($minW-$maxW words) suggesting two practical improvements to your study or work environment, explaining the current issues and expected benefits.',
      ),
      _ => (
        context.tr('learning.writing.practice.custom_sample_title_essay'),
        'Some people prefer studying online at home, while others learn better in a traditional classroom. Write an essay ($minW-$maxW words) discussing both views and giving your own opinion.',
      ),
    };

    setState(() {
      _titleController.text = sampleTitle;
      _promptController.text = samplePrompt;
      _validationError = null;
    });
  }

  void _submit() {
    final promptText = _promptController.text.trim();
    if (promptText.length < 15) {
      setState(() {
        _validationError = context.tr(
          'learning.writing.practice.custom_prompt_error',
        );
      });
      return;
    }

    final (minWords, maxWords) = _wordRangeFor(_cefrLevel);
    final rawTitle = _titleController.text.trim();
    final skillCode = _skillCodeFor(_category);
    final categoryLabel = _categoryLabelFor(_category).toLowerCase();

    final item = WritingPracticeItem(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      skillCode: skillCode,
      category: _category,
      cefrLevel: _cefrLevel,
      title: rawTitle.isNotEmpty ? rawTitle : null,
      prompt: promptText,
      isCustomPrompt: true,
      rubricCriteria: {
        'minWords': minWords,
        'maxWords': maxWords,
        'expectedPoints': const [
          'Clear opening',
          'Main details',
          'Natural closing',
        ],
        'targetGrammars': [
          context.tr(
            'learning.writing.practice.custom_grammar_tense',
            args: {'cefr': _cefrLevel},
          ),
          context.tr('learning.writing.practice.custom_grammar_connectors'),
          context.tr(
            'learning.writing.practice.custom_grammar_register',
            args: {'category': categoryLabel},
          ),
        ],
      },
    );
    Navigator.of(context).pop(item);
  }

  Widget _choiceButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Key? buttonKey,
  }) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.grey0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: AppBorders.side(selected ? AppColors.primary500 : AppColors.grey200),
      ),
      child: InkWell(
        key: buttonKey,
        borderRadius: AppRadius.tagRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: AppSpacing.chipCompactPadding,
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.primary700 : AppColors.grey800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasError = _validationError != null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: AppSpacing.fromLTRB(16, 0, 16, bottomInset + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('learning.writing.practice.custom_sheet_title'),
                    style: designHeading(20),
                  ),
                ),
                IconButton(
                  tooltip: context.tr(
                    'learning.writing.practice.custom_sheet_close',
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            AppSpacing.gapH4,
            Text(
              context.tr('learning.writing.practice.custom_sheet_subtitle'),
              style: designText(13, color: AppColors.grey800, height: 1.4),
            ),
            AppSpacing.gapH16,
            Text(
              context.tr('learning.writing.practice.custom_category_label'),
              style: designText(13, weight: FontWeight.w600),
            ),
            AppSpacing.gapH6,
            Column(
              spacing: 8,
              children: [
                for (var i = 0; i < _customCategoryOptions.length; i += 2)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: _choiceButton(
                          buttonKey: ValueKey(
                            'custom-category-${_customCategoryOptions[i].$1}',
                          ),
                          label: context.tr(_customCategoryOptions[i].$3),
                          selected: _category == _customCategoryOptions[i].$1,
                          onTap: () => setState(
                            () => _category = _customCategoryOptions[i].$1,
                          ),
                        ),
                      ),
                      Expanded(
                        child: i + 1 < _customCategoryOptions.length
                            ? _choiceButton(
                                buttonKey: ValueKey(
                                  'custom-category-${_customCategoryOptions[i + 1].$1}',
                                ),
                                label: context.tr(
                                  _customCategoryOptions[i + 1].$3,
                                ),
                                selected:
                                    _category ==
                                    _customCategoryOptions[i + 1].$1,
                                onTap: () => setState(
                                  () => _category =
                                      _customCategoryOptions[i + 1].$1,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ],
            ),
            AppSpacing.gapH14,
            Text(
              context.tr('learning.writing.practice.custom_cefr_label'),
              style: designText(13, weight: FontWeight.w600),
            ),
            AppSpacing.gapH6,
            Column(
              spacing: 8,
              children: [
                for (var i = 0; i < _cefrOrder.length; i += 3)
                  Row(
                    spacing: 8,
                    children: [
                      for (
                        var j = i;
                        j < math.min(i + 3, _cefrOrder.length);
                        j++
                      )
                        Expanded(
                          child: _choiceButton(
                            buttonKey: ValueKey('custom-cefr-${_cefrOrder[j]}'),
                            label: _cefrOrder[j],
                            selected: _cefrLevel == _cefrOrder[j],
                            onTap: () =>
                                setState(() => _cefrLevel = _cefrOrder[j]),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            AppSpacing.gapH14,
            Text(
              context.tr('learning.writing.practice.custom_title_label'),
              style: designText(13, weight: FontWeight.w600),
            ),
            AppSpacing.gapH6,
            TextField(
              key: const Key('customWritingTitleInput'),
              controller: _titleController,
              maxLines: 1,
              textCapitalization: TextCapitalization.sentences,
              style: designText(14.5),
              decoration: InputDecoration(
                hintText: context.tr(
                  'learning.writing.practice.custom_title_hint',
                ),
                hintStyle: designText(14, color: AppColors.grey600),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: AppSpacing.inputPadding,
                border: _singleLineBorder(AppColors.grey200),
                enabledBorder: _singleLineBorder(AppColors.grey200),
                focusedBorder: _singleLineBorder(AppColors.primary500),
                errorBorder: _singleLineBorder(AppColors.error100),
                focusedErrorBorder: _singleLineBorder(AppColors.error100),
              ),
            ),
            AppSpacing.gapH14,
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('learning.writing.practice.custom_prompt_label'),
                    style: designText(13, weight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  key: const ValueKey('custom-writing-sample-idea'),
                  onPressed: _fillSamplePrompt,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary700,
                    padding: AppSpacing.chipSmPadding,
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    context.tr('learning.writing.practice.custom_fill_sample'),
                  ),
                ),
              ],
            ),
            AppSpacing.gapH6,
            TextField(
              key: const Key('customWritingPromptInput'),
              controller: _promptController,
              minLines: 4,
              maxLines: 6,
              textAlignVertical: TextAlignVertical.top,
              textCapitalization: TextCapitalization.sentences,
              style: designText(15, height: 1.5),
              onChanged: (_) {
                if (_validationError != null &&
                    _promptController.text.trim().length >= 15) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                hintText: context.tr(
                  'learning.writing.practice.custom_prompt_hint',
                ),
                hintStyle: designText(14, color: AppColors.grey600),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: AppSpacing.allMd,
                border: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                enabledBorder: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                focusedBorder: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.primary500,
                ),
                errorBorder: _multilineBorder(AppColors.error100),
                focusedErrorBorder: _multilineBorder(AppColors.error100),
              ),
            ),
            if (_validationError != null) ...[
              AppSpacing.gapH6,
              Text(
                _validationError!,
                style: designText(
                  13,
                  weight: FontWeight.w500,
                  color: AppColors.error200,
                ),
              ),
            ],
            AppSpacing.gapH16,
            CustomAppButton(
              key: const Key('startCustomWritingPrompt'),
              text: context.tr('learning.writing.practice.custom_start_button'),
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Màn hình lịch sử luyện viết (đồng bộ bố cục với LearningHistoryPage)
class WritingHistoryPage extends StatefulWidget {
  const WritingHistoryPage({
    super.key,
    required this.model,
    required this.items,
    this.evaluationService,
  });

  final PreviewModel model;
  final List<WritingPracticeItem> items;
  final WritingEvaluationService? evaluationService;

  @override
  State<WritingHistoryPage> createState() => _WritingHistoryPageState();
}

class _WritingHistoryPageState extends State<WritingHistoryPage> {
  late final WritingEvaluationService _service =
      widget.evaluationService ?? WritingEvaluationService();

  @override
  void initState() {
    super.initState();
    if (!widget.model.isRestored) {
      unawaited(widget.model.ensureRestored().catchError((Object _) {}));
    }
  }

  Future<void> _openEntry(
    WritingPracticeItem item,
    int realIndex,
    _WritingItemProgress progress,
  ) async {
    await widget.model.ensureRestored();
    if (!mounted) return;

    if (progress.complete && progress.eval != null) {
      WritingSubmissionRecord? pendingLoadRecord;
      final submissions = _collectTopicSubmissions(
        widget.model,
        _writingCandidateKeys(item),
      );
      final latestSubmission = submissions.isNotEmpty
          ? submissions.first
          : widget.model
                .getSubmissions(progress.storageKey, realIndex)
                .firstOrNull;
      final shouldRewrite = await previewPush<bool>(
        context,
        WritingEvaluationResultPage(
          result: latestSubmission?.evaluation ?? progress.eval!,
          prompt: item.prompt,
          essay: latestSubmission?.essay ?? '',
          item: item,
          model: widget.model,
          itemIndex: realIndex,
          attemptNumber: latestSubmission?.attemptNumber,
          onLoadEssayIntoEditor: (record) {
            pendingLoadRecord = record;
          },
        ),
      );
      if (pendingLoadRecord != null && mounted) {
        final loaded = pendingLoadRecord!;
        await widget.model.saveItemDraft(
          progress.storageKey,
          loaded.essay,
          realIndex,
        );
        if (!mounted) return;
        await previewPush<Object?>(
          context,
          WritingTaskPage(
            model: widget.model,
            item: item,
            itemIndex: realIndex,
            evaluationService: _service,
            candidateItems: widget.items,
            startInRewriteMode: true,
          ),
        );
      } else if (shouldRewrite == true && mounted) {
        await widget.model.clearEvaluation(progress.storageKey, realIndex);
        if (!mounted) return;
        await previewPush<Object?>(
          context,
          WritingTaskPage(
            model: widget.model,
            item: item,
            itemIndex: realIndex,
            evaluationService: _service,
            candidateItems: widget.items,
            startInRewriteMode: true,
          ),
        );
      }
      if (mounted) setState(() {});
      return;
    }

    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: widget.model,
        item: item,
        itemIndex: realIndex,
        evaluationService: _service,
        candidateItems: widget.items,
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final reconciled = reconcileWritingProgress(
          model: widget.model,
          knownItems: widget.items,
        );
        final entries =
            <
              (
                WritingPracticeItem item,
                int index,
                _WritingItemProgress progress,
              )
            >[
              for (final summary in reconciled.topics)
                (
                  summary.item,
                  summary.realIndex,
                  (
                    words: summary.words,
                    eval: summary.latestEvaluation,
                    effectiveScore: summary.effectiveScore10,
                    complete: summary.complete,
                    inProgress: summary.inProgress,
                    submissionCount: summary.submissions.length,
                    storageKey: summary.storageKey,
                  ),
                ),
            ];

        return FigmaPage(
          title: context.tr('learning.writing.practice.history_page_title'),
          titleStyle: designHeading(18),
          child: ListView(
            padding: AppSpacing.fromLTRB(16, 16, 16, 12),
            children: [
              if (entries.isEmpty)
                learningBody(
                  context.tr('learning.writing.practice.history_empty'),
                )
              else
                for (final entry in entries)
                  Padding(
                    padding: AppSpacing.bottom10,
                    child: _buildHistoryCard(entry.$1, entry.$2, entry.$3),
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryCard(
    WritingPracticeItem item,
    int realIndex,
    _WritingItemProgress progress,
  ) {
    final attemptsSuffix = progress.submissionCount > 1
        ? context.tr(
            'learning.writing.practice.history_attempts_suffix',
            args: {'count': progress.submissionCount},
          )
        : '';
    final meta = progress.complete
        ? (progress.eval != null
              ? context.tr(
                  'learning.writing.practice.history_meta_complete_eval',
                  args: {
                    'score': progress.effectiveScore.toStringAsFixed(1),
                    'label': progress.eval!.levelEvaluation.labelVi,
                    'cefr': item.cefrLevel,
                    'suffix': attemptsSuffix,
                  },
                )
              : context.tr(
                  'learning.writing.practice.history_meta_complete',
                  args: {
                    'score': progress.effectiveScore.toStringAsFixed(1),
                    'cefr': item.cefrLevel,
                    'suffix': attemptsSuffix,
                  },
                ))
        : context.tr(
            'learning.writing.practice.history_meta_draft',
            args: {'words': progress.words, 'cefr': item.cefrLevel},
          );

    return Material(
      color: AppColors.grey5,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: AppBorders.subtleSide,
      ),
      child: InkWell(
        key: ValueKey('writing-history-item-${item.id}'),
        borderRadius: AppRadius.cardRadius,
        onTap: () => _openEntry(item, realIndex, progress),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: AppSpacing.all15,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.displayTitle, style: designHeading(18)),
                      AppSpacing.gapH6,
                      Text(
                        meta,
                        style: designText(12, color: AppColors.grey800),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapW12,
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 24,
                  color: AppColors.grey800,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Màn hình 1: Danh sách Đề bài Luyện Viết từ Ngân hàng Đề thi Database (Single-Task Selection)
