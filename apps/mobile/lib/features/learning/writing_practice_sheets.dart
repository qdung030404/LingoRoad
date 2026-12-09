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
      if (option.$1 == category) return option.$3;
    }
    return 'Thư & Email';
  }

  void _fillSamplePrompt() {
    final (minW, maxW) = _wordRangeFor(_cefrLevel);
    final (sampleTitle, samplePrompt) = switch (_category) {
      WritingPracticeItem.categoryMessageNote => (
        'Lời nhắn rủ bạn đi chơi cuối tuần',
        'Write a short message ($minW-$maxW words) to your friend about meeting this Saturday: suggest an activity, give the time and place, and ask for a quick reply.',
      ),
      WritingPracticeItem.categoryLetterEmail => (
        'Email kể về cuối tuần của bạn',
        'Write an email ($minW-$maxW words) to your pen pal about your recent weekend: say where you went, who you were with, and what made it memorable.',
      ),
      WritingPracticeItem.categoryStoryDiary => (
        'Nhật ký một ngày đáng nhớ',
        'Write a short story or diary entry ($minW-$maxW words) about an unexpected moment that changed your week: describe the setting, what happened, and what you learned.',
      ),
      WritingPracticeItem.categoryReviewArticle => (
        'Đánh giá cuốn sách hoặc bộ phim yêu thích',
        'Write a review ($minW-$maxW words) of a book, film, or cafe you recently experienced: summarize what stands out, discuss pros and cons, and say who would enjoy it.',
      ),
      WritingPracticeItem.categoryReportProposal => (
        'Đề xuất cải thiện không gian học tập',
        'Write a proposal ($minW-$maxW words) suggesting two practical improvements to your study or work environment, explaining the current issues and expected benefits.',
      ),
      _ => (
        'Học trực tuyến hay học trực tiếp?',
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
        _validationError = 'Vui lòng nhập nội dung đề bài ít nhất 15 ký tự.';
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
          'Chia thì động từ chính xác theo ngữ cảnh ($_cefrLevel)',
          'Liên từ kết nối ý mạch lạc (because, although, however)',
          'Giữ văn phong phù hợp thể loại $categoryLabel',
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
                  child: Text('Tự tạo đề viết riêng', style: designHeading(20)),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            AppSpacing.gapH4,
            Text(
              'Nhập chủ đề bất kỳ để luyện tập và nhận đánh giá 4 tiêu chí CEFR từ AI.',
              style: designText(13, color: AppColors.grey800, height: 1.4),
            ),
            AppSpacing.gapH16,
            Text(
              'Chủ đề / Thể loại viết',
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
                          label: _customCategoryOptions[i].$3,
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
                                label: _customCategoryOptions[i + 1].$3,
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
              'Cấp độ mục tiêu (CEFR)',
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
              'Tên chủ đề ngắn (tùy chọn)',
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
                hintText: 'Ví dụ: Email kể về cuối tuần của bạn',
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
                    'Nội dung đề bài tiếng Anh',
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
                  child: const Text('Điền gợi ý mẫu'),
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
                hintText:
                    'Nhập yêu cầu đề bài tiếng Anh (tối thiểu 15 ký tự)...',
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
              text: 'Bắt đầu viết đề này',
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
  static const _maxSelection = 100;

  late final WritingEvaluationService _service =
      widget.evaluationService ?? WritingEvaluationService();
  final Set<String> _selected = <String>{};
  bool _selecting = false;
  bool _hiding = false;

  @override
  void initState() {
    super.initState();
    if (!widget.model.isRestored) {
      unawaited(widget.model.ensureRestored().catchError((Object _) {}));
    }
  }

  void _endSelection() => setState(() {
    _selecting = false;
    _selected.clear();
  });

  void _toggleSelection(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  String _previewDate(ReconciledWritingTopicSummary summary) {
    final submittedAt = summary.latestSubmittedAt;
    if (submittedAt != null && submittedAt.millisecondsSinceEpoch > 0) {
      return formatVietnamHistoryDate(
        submittedAt.toUtc().toIso8601String(),
        compact: true,
      );
    }
    return summary.complete ? summary.item.cefrLevel : 'Bản nháp';
  }

  Future<void> _hideEntries(
    List<ReconciledWritingTopicSummary> targets,
  ) async {
    if (_hiding || targets.isEmpty) return;
    final count = targets.length;
    final hasCompleted = targets.any((t) => t.complete);
    final hasDrafts = targets.any((t) => !t.complete);
    final retentionMessage = hasCompleted && hasDrafts
        ? 'Điểm và tiến độ bài đã nộp vẫn được giữ; bản nháp đã chọn sẽ bị xóa.'
        : hasCompleted
        ? 'Điểm và tiến độ học đã ghi nhận vẫn được giữ.'
        : 'Bản nháp đã chọn sẽ bị xóa khỏi thiết bị.';

    final confirmed = await confirmHistoryHide(
      context,
      count: count,
      retentionMessage: retentionMessage,
      preview: [
        for (final summary in targets.take(2))
          (title: summary.item.displayTitle, date: _previewDate(summary)),
      ],
    );
    if (confirmed != true || !mounted) return;

    setState(() => _hiding = true);
    try {
      await widget.model.hideWritingHistoryEntries([
        for (final summary in targets)
          (
            candidateKeys: summary.candidateKeys,
            completed: summary.complete,
            legacyDraftIndex: summary.legacyDraftIndex,
          ),
      ]);
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _selecting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(historyHiddenMessage(count));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa xóa được lượt luyện viết. Hãy thử lại.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _hiding = false);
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
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final reconciled = reconcileWritingProgress(
          model: widget.model,
          knownItems: widget.items,
          includeHidden: false,
        );
        final summaries = reconciled.topics;
        final visibleIds = <String>{for (final s in summaries) s.item.id};
        _selected.removeWhere((id) => !visibleIds.contains(id));

        return AiTutorScreenPolicy(
          visible: !_selecting,
          bottomClearance: 24,
          child: PopScope<void>(
            canPop: !_selecting && !_hiding,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && _selecting && !_hiding) _endSelection();
            },
            child: FigmaPage(
              title: 'Lịch sử luyện viết',
              titleStyle: historyHeading(20),
              headerPadding: AppSpacing.horizontal12,
              headerHeight:
                  52 +
                  (MediaQuery.textScalerOf(context).scale(20) - 20)
                          .clamp(0, double.infinity)
                          .toDouble() *
                      2,
              leading: IconButton(
                tooltip: 'Quay lại',
                onPressed: _hiding
                    ? null
                    : _selecting
                    ? _endSelection
                    : () => Navigator.maybePop(context),
                icon: const HistoryIcon(HistoryIcon.back),
              ),
              trailing: HistorySelectionAction(
                selecting: _selecting,
                onPressed: _hiding
                    ? null
                    : _selecting
                    ? _endSelection
                    : summaries.isNotEmpty
                    ? () => setState(() => _selecting = true)
                    : null,
              ),
              bottom: _selecting
                  ? HistorySelectionBar(
                      count: _selected.length,
                      saving: _hiding,
                      duration: duration,
                      onDelete: () => _hideEntries(
                        summaries
                            .where((s) => _selected.contains(s.item.id))
                            .toList(growable: false),
                      ),
                    )
                  : null,
              child: ListView(
                padding: AppSpacing.fromLTRB(16, 16, 16, 12),
                children: [
                  if (summaries.isEmpty)
                    learningBody('Chưa có lượt luyện viết nào trong lịch sử.')
                  else
                    for (final summary in summaries)
                      Padding(
                        padding: AppSpacing.bottom10,
                        child: _buildHistoryCard(summary, duration),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryCard(
    ReconciledWritingTopicSummary summary,
    Duration duration,
  ) {
    final item = summary.item;
    final progress = (
      words: summary.words,
      eval: summary.latestEvaluation,
      effectiveScore: summary.effectiveScore10,
      complete: summary.complete,
      inProgress: summary.inProgress,
      submissionCount: summary.submissions.length,
      storageKey: summary.storageKey,
    );
    final selected = _selected.contains(item.id);
    final allowToggle = !_hiding && (selected || _selected.length < _maxSelection);
    final attemptsSuffix = progress.submissionCount > 1
        ? '  ·  ${progress.submissionCount} lần nộp'
        : '';
    final meta = progress.complete
        ? (progress.eval != null
              ? '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm  ·  ${progress.eval!.levelEvaluation.labelVi}  ·  ${item.cefrLevel}$attemptsSuffix'
              : '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm  ·  ${item.cefrLevel}$attemptsSuffix')
        : 'Bản nháp  ·  ${progress.words} từ  ·  ${item.cefrLevel}  ·  Tiếp tục';

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 80),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary25 : AppColors.grey5,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(
          selected ? AppColors.primary200 : AppColors.grey100,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('writing-history-item-${item.id}'),
          borderRadius: AppRadius.cardRadius,
          excludeFromSemantics: _selecting,
          onLongPress: !_selecting && !_hiding
              ? () => _hideEntries([summary])
              : null,
          onTap: _hiding
              ? null
              : _selecting
              ? (allowToggle ? () => _toggleSelection(item.id) : null)
              : () => _openEntry(item, summary.realIndex, progress),
          child: Padding(
            padding: AppSpacing.all15,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.displayTitle, style: historyHeading(18)),
                      AppSpacing.gapH6,
                      Text(
                        meta,
                        style: historyText(12, color: AppColors.grey800),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapW12,
                SizedBox.square(
                  dimension: 24,
                  child: _selecting
                      ? HistorySelectionMark(
                          key: ValueKey('writing-history-select-${item.id}'),
                          title: item.displayTitle,
                          selected: selected,
                          onTap: allowToggle
                              ? () => _toggleSelection(item.id)
                              : null,
                        )
                      : const HistoryIcon(
                          HistoryIcon.next,
                          color: AppColors.grey800,
                        ),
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
