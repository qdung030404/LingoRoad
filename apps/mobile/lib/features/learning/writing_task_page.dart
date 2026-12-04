import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'writing_chrome_widgets.dart';
import 'writing_evaluation_result_page.dart';
import 'writing_evaluation_service.dart';

/// Màn hình 2: Màn hình Viết bài Tập trung cho 1 Đề bài Độc lập (Single-Task Writing Page)
class WritingTaskPage extends StatefulWidget {
  const WritingTaskPage({
    super.key,
    required this.model,
    required this.item,
    this.itemIndex = 0,
    this.evaluationService,
    this.onEvaluated,
    this.candidateItems,
    this.startInRewriteMode = false,
  });

  final PreviewModel model;
  final WritingPracticeItem item;
  final int itemIndex;
  final WritingEvaluationService? evaluationService;
  final void Function(WritingEvaluationResult result, String essay)?
      onEvaluated;
  final List<WritingPracticeItem>? candidateItems;
  final bool startInRewriteMode;

  @override
  State<WritingTaskPage> createState() => _WritingTaskPageState();
}

class _WritingTaskPageState extends State<WritingTaskPage> {
  static const Cubic _springCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const double _minEditorHeight = 132;

  late WritingPracticeItem _currentItem = widget.item;
  late int _currentItemIndex = widget.itemIndex;

  bool _promptExpanded = true;
  double? _editorHeight;
  bool _resizingEditor = false;
  int _activeTab = 0;
  bool _saving = false;
  bool _isSubmitted = false;
  bool _ignoreInitialEvalForRewrite = false;
  String? _evaluatedDraft;
  String? _validationError;
  String _autosaveStatus = 'Tự động lưu nháp';
  final Set<String> _checkedPoints = {};

  late final WritingEvaluationService service =
      widget.evaluationService ?? WritingEvaluationService();
  late final TextEditingController controller;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _editorFocusNode = FocusNode();
  Timer? _autoSaveTimer;

  @override
  void initState() {
    super.initState();
    _ignoreInitialEvalForRewrite = widget.startInRewriteMode;
    final initialDraft = widget.model.getDraft(
      _currentItem.id,
      _currentItemIndex,
    );
    controller = TextEditingController(text: initialDraft);
    _syncEvaluationStateFromModel(initialDraft);

    if (!widget.model.isRestored) {
      unawaited(
        widget.model.ensureRestored().then((_) {
          if (!mounted) return;
          final restoredDraft = widget.model.getDraft(
            _currentItem.id,
            _currentItemIndex,
          );
          if (controller.text.isEmpty && restoredDraft.isNotEmpty) {
            controller.text = restoredDraft;
          }
          setState(() {
            _syncEvaluationStateFromModel(controller.text);
          });
        }).catchError((Object _) {}),
      );
    }
  }

  @override
  void didUpdateWidget(covariant WritingTaskPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.id != oldWidget.item.id) {
      _autoSaveTimer?.cancel();
      _currentItem = widget.item;
      _currentItemIndex = widget.itemIndex;
      _ignoreInitialEvalForRewrite = widget.startInRewriteMode;
      final draft = widget.model.getDraft(_currentItem.id, _currentItemIndex);
      controller.text = draft;
      controller.selection = TextSelection.collapsed(offset: draft.length);
      _promptExpanded = true;
      _editorHeight = null;
      _resizingEditor = false;
      _activeTab = 0;
      _checkedPoints.clear();
      _validationError = null;
      _autosaveStatus = 'Tự động lưu nháp';
      _syncEvaluationStateFromModel(draft);
    }
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _scrollController.dispose();
    _editorFocusNode.dispose();
    controller.dispose();
    super.dispose();
  }

  void _syncEvaluationStateFromModel(String currentText) {
    if (_ignoreInitialEvalForRewrite) {
      _isSubmitted = false;
      _evaluatedDraft = null;
      return;
    }
    final latest = widget.model.getSubmissions(
      _currentItem.id,
      _currentItemIndex,
    ).firstOrNull;
    _isSubmitted = latest != null ||
        widget.model.getEvaluation(_currentItem.id) != null;
    _evaluatedDraft = _isSubmitted
        ? (latest?.essay ?? currentText).trim()
        : null;
  }

  bool get _isDirty =>
      _isSubmitted &&
      _evaluatedDraft != null &&
      controller.text.trim() != _evaluatedDraft!;

  void _onDraftChanged(String _) {
    _autoSaveTimer?.cancel();
    setState(() {
      _validationError = null;
      _autosaveStatus = 'Đang lưu nháp...';
    });
    _autoSaveTimer = Timer(const Duration(milliseconds: 450), () async {
      await save();
      if (mounted) {
        setState(() {
          _autosaveStatus = 'Đã tự lưu nháp';
        });
      }
    });
  }

  Future<void> save({bool announce = false}) async {
    if (_saving) return;
    _saving = true;
    try {
      await widget.model.saveItemDraft(
        _currentItem.id,
        controller.text,
        _currentItemIndex,
      );
      if (announce && mounted) {
        previewMessage(context, 'Đã lưu bản nháp trên thiết bị.');
      }
    } catch (_) {
      if (mounted) {
        previewMessage(context, 'Không lưu được bản nháp. Vui lòng thử lại.');
      }
    } finally {
      _saving = false;
    }
  }

  WritingPracticeItem? _findNextItem() {
    if (_currentItem.isCustomPrompt) return null;
    final pool =
        (widget.candidateItems != null && widget.candidateItems!.isNotEmpty)
            ? widget.candidateItems!
            : WritingPracticeItem.defaultItems;
    if (pool.length <= 1) return null;
    final currentIdx = pool.indexWhere((e) => e.id == _currentItem.id);
    if (currentIdx < 0) {
      for (final candidate in pool) {
        if (candidate.id != _currentItem.id) return candidate;
      }
      return null;
    }
    final next = pool[(currentIdx + 1) % pool.length];
    return next.id == _currentItem.id ? null : next;
  }

  void _switchToItem(WritingPracticeItem nextItem) {
    _autoSaveTimer?.cancel();
    unawaited(save());
    final defaultIdx = WritingPracticeItem.defaultItems.indexWhere(
      (e) => e.id == nextItem.id,
    );
    _currentItem = nextItem;
    _currentItemIndex = defaultIdx >= 0 ? defaultIdx : 0;
    _ignoreInitialEvalForRewrite = false;

    final nextDraft = widget.model.getDraft(
      _currentItem.id,
      _currentItemIndex,
    );
    controller.text = nextDraft;
    controller.selection = TextSelection.collapsed(offset: nextDraft.length);

    setState(() {
      _promptExpanded = true;
      _editorHeight = null;
      _resizingEditor = false;
      _activeTab = 0;
      _checkedPoints.clear();
      _validationError = null;
      _autosaveStatus = 'Tự động lưu nháp';
      _syncEvaluationStateFromModel(nextDraft);
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    previewMessage(
      context,
      'Chuyển sang đề tiếp theo: ${nextItem.displayTitle}',
    );
  }

  Future<void> _openResultPage({
    required WritingEvaluationResult result,
    required String essay,
    int? attemptNumber,
  }) async {
    final nextItem = _findNextItem();
    var goNext = false;
    var finishExit = false;

    final shouldRewrite = await previewPush<bool>(
      context,
      WritingEvaluationResultPage(
        result: result,
        prompt: _currentItem.prompt,
        essay: essay,
        item: _currentItem,
        model: widget.model,
        itemIndex: _currentItemIndex,
        attemptNumber: attemptNumber,
        onLoadEssayIntoEditor: _loadSubmissionIntoEditor,
        onNextItem: nextItem == null
            ? null
            : () {
                goNext = true;
              },
        onDone: () {
          finishExit = true;
        },
      ),
    );
    if (!mounted) return;

    if (shouldRewrite == true) {
      await widget.model.clearEvaluation(_currentItem.id);
      if (!mounted) return;
      setState(() {
        _isSubmitted = false;
        _evaluatedDraft = null;
        _ignoreInitialEvalForRewrite = true;
        _activeTab = 0;
      });
      _editorFocusNode.requestFocus();
    } else if (goNext && nextItem != null) {
      _switchToItem(nextItem);
    } else if (finishExit) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(_currentItem.isCustomPrompt);
      }
    }
  }

  Future<void> _openTopicHistorySheet() async {
    FocusScope.of(context).unfocus();
    final submissions = widget.model.getSubmissions(
      _currentItem.id,
      _currentItemIndex,
    );
    final action = await showWritingTopicHistorySheet(
      context: context,
      item: _currentItem,
      submissions: submissions,
    );
    if (!mounted || action == null) return;
    switch (action.type) {
      case WritingHistorySheetActionType.viewEvaluation:
        await _openResultPage(
          result: action.record.evaluation,
          essay: action.record.essay,
          attemptNumber: action.record.attemptNumber,
        );
        break;
      case WritingHistorySheetActionType.loadIntoEditor:
        _loadSubmissionIntoEditor(action.record);
        break;
    }
  }

  void _loadSubmissionIntoEditor(WritingSubmissionRecord record) {
    _autoSaveTimer?.cancel();
    controller.text = record.essay;
    controller.selection = TextSelection.collapsed(offset: record.essay.length);
    if (mounted) {
      setState(() {
        _activeTab = 0;
        _validationError = null;
        _autosaveStatus = 'Đã tải lại Lần ${record.attemptNumber}';
      });
      previewMessage(
        context,
        'Đã đưa nội dung Lần ${record.attemptNumber} vào khung viết.',
      );
    }
    unawaited(save());
  }

  Future<void> evaluateWithAi() async {
    final text = controller.text.trim();
    final words = wordCount(text);
    if (words < 20) {
      final errMsg =
          'Bài viết cần tối thiểu 20 từ để AI đánh giá (hiện có $words từ).';
      setState(() {
        _activeTab = 0;
        _validationError = errMsg;
      });
      _editorFocusNode.requestFocus();
      previewMessage(context, errMsg);
      return;
    }

    FocusScope.of(context).unfocus();
    _autoSaveTimer?.cancel();
    await save();

    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Dialog(
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.dialogRadius,
          ),
          child: Padding(
            padding: AppSpacing.dialogPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.primary500),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'AI đang đánh giá bài viết...',
                  textAlign: TextAlign.center,
                  style: designHeading(17),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'AI đang phân tích bài viết theo trình độ ${_currentItem.cefrLevel} và checklist ngữ pháp.',
                  textAlign: TextAlign.center,
                  style: designText(
                    14,
                    color: AppColors.grey700,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final result = await service.evaluateWriting(
        taskType: _currentItem.taskType,
        taskPrompt: _currentItem.prompt,
        essay: text,
        targetCefr: _currentItem.cefrLevel,
        itemId: _currentItem.isCustomPrompt ? null : _currentItem.id,
        targetGrammars: _currentItem.targetGrammars,
        learnerLevel: _currentItem.cefrLevel,
      );
      final record = await widget.model.addSubmission(
        _currentItem.id,
        essay: text,
        evaluation: result,
      );
      if (!_currentItem.isCustomPrompt) {
        await widget.model.saveScore(
          _currentItem.id,
          result.overallScore,
          _currentItemIndex,
        );
        await widget.model.saveEvaluation(_currentItem.id, result);
        await widget.model.finish('writing');
      }
      widget.onEvaluated?.call(result, text);
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() {
          _isSubmitted = true;
          _evaluatedDraft = text;
          _ignoreInitialEvalForRewrite = false;
          _validationError = null;
          _autosaveStatus = 'Tự động lưu nháp';
        });
        await _openResultPage(
          result: result,
          essay: text,
          attemptNumber: record.attemptNumber,
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        previewMessage(
          context,
          'Không thể chấm điểm AI: ${e.toString().replaceAll("Exception: ", "")}',
        );
      }
    }
  }

  Future<void> _viewAiEvaluation() async {
    final latest = widget.model.getSubmissions(
      _currentItem.id,
      _currentItemIndex,
    ).firstOrNull;
    final eval = latest?.evaluation ?? widget.model.getEvaluation(_currentItem.id);
    if (eval == null) return;
    await _openResultPage(
      result: eval,
      essay: latest?.essay ?? '',
      attemptNumber: latest?.attemptNumber,
    );
  }

  void _fillSampleDraft() {
    if (!_currentItem.supportsQuickSampleFill) return;
    final sample = _currentItem.sampleText ??
        (_currentItemIndex < sampleWriting.length
            ? sampleWriting[_currentItemIndex]
            : sampleWriting.first);
    _autoSaveTimer?.cancel();
    controller.text = sample;
    controller.selection = TextSelection.collapsed(offset: sample.length);
    setState(() {
      _validationError = null;
      _autosaveStatus = 'Đã điền bài mẫu';
    });
    unawaited(save());
  }

  void _clearDraft() {
    _autoSaveTimer?.cancel();
    controller.clear();
    setState(() {
      _validationError = null;
      _autosaveStatus = 'Tự động lưu nháp';
    });
    unawaited(save());
  }

  OutlineInputBorder _editorBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.tagRadius,
    borderSide: BorderSide(color: color, width: 1.5),
  );

  ({
    String label,
    Color textColor,
    Color pillBg,
    Color barColor,
    double progress,
  })
  _wordCounterMeta(int wc) {
    final min = _currentItem.minWords;
    final max = _currentItem.maxWords;
    final safeMax = max > 0 ? max : 1;
    if (wc == 0) {
      return (
        label: '0 / $min–$max từ',
        textColor: AppColors.grey800,
        pillBg: AppColors.grey50,
        barColor: AppColors.primary500,
        progress: 0.0,
      );
    }
    final rawProgress = (wc / safeMax).clamp(0.0, 1.0);
    if (wc < 20) {
      return (
        label: '$wc / $min–$max từ (cần ≥ 20)',
        textColor: AppColors.warning300,
        pillBg: AppColors.warning0,
        barColor: AppColors.warning200,
        progress: rawProgress < 0.08 ? 0.08 : rawProgress,
      );
    }
    if (wc >= min && wc <= max) {
      return (
        label: '$wc / $min–$max từ',
        textColor: AppColors.primary700,
        pillBg: AppColors.primary25,
        barColor: AppColors.primary500,
        progress: rawProgress,
      );
    }
    if (wc > max) {
      return (
        label: '$wc / $min–$max từ (hơi dài)',
        textColor: AppColors.warning300,
        pillBg: AppColors.warning0,
        barColor: AppColors.warning200,
        progress: 1.0,
      );
    }
    return (
      label: '$wc / $min–$max từ',
      textColor: AppColors.grey800,
      pillBg: AppColors.grey50,
      barColor: AppColors.primary500,
      progress: rawProgress,
    );
  }

  (String label, VoidCallback? action) _resolveCta(int wc, bool isDirty) {
    if (!_isSubmitted && wc < 20) {
      return ('Gửi bài để AI đánh giá', null);
    }
    if (!_isSubmitted) {
      return ('Gửi bài để AI đánh giá', evaluateWithAi);
    }
    if (!isDirty) {
      return ('Xem đánh giá của AI', _viewAiEvaluation);
    }
    return ('Chấm lại bài viết với AI', wc < 20 ? null : evaluateWithAi);
  }

  @override
  Widget build(BuildContext context) {
    final wc = wordCount(controller.text);
    final isDirty = _isDirty;
    final (ctaLabel, ctaAction) = _resolveCta(wc, isDirty);
    final wcMeta = _wordCounterMeta(wc);
    final ep = _currentItem.expectedPoints;
    final tg = _currentItem.targetGrammars;
    final hasHints = ep.isNotEmpty || tg.isNotEmpty;
    final effectiveTab = hasHints ? _activeTab : 0;
    final hasError = _validationError != null;
    final isNarrow = MediaQuery.sizeOf(context).width < 355;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return LookupScope(
      defaultSource: 'writing',
      cefr: _currentItem.cefrLevel,
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            _autoSaveTimer?.cancel();
            unawaited(save());
          }
        },
        child: ListenableBuilder(
          listenable: widget.model,
          builder: (context, _) {
            final submissions = widget.model.getSubmissions(
              _currentItem.id,
              _currentItemIndex,
            );
            return WritingHeroScaffold(
              scrollController: _scrollController,
              topBarTitle: 'Luyện viết',
              scrolledTitle: _currentItem.displayTitle,
              coverImageUrl: _currentItem.coverImageAsset,
              heroImageKey: const ValueKey('writing-task-hero-image'),
              heroPills: [
                'Trình độ ${_currentItem.cefrLevel}',
                '${_currentItem.taskPillLabel} · ${_currentItem.minWords}–${_currentItem.maxWords} từ',
              ],
              heroTitle: _currentItem.displayTitle,
              onBack: Navigator.of(context).canPop()
                  ? () => Navigator.of(
                      context,
                    ).pop(_currentItem.isCustomPrompt && _isSubmitted)
                  : null,
              historyCount: submissions.length,
              onOpenHistory: _openTopicHistorySheet,
              bottomBar: CustomAppButton(
                key: const Key('writingAiEvaluate'),
                text: ctaLabel,
                onPressed: ctaAction,
              ),
              bodyChildren: [
                if (hasHints) ...[
                  WritingSlidingSegmentedControl(
                    selectedIndex: effectiveTab,
                    onSelected: (index) {
                      if (index == _activeTab) return;
                      setState(() => _activeTab = index);
                    },
                    tabs: [
                      const WritingSegmentTab(
                        key: Key('writingTabCompose'),
                        label: 'Soạn bài',
                        icon: Icons.edit_note_rounded,
                      ),
                      WritingSegmentTab(
                        key: const Key('writingHints'),
                        label: 'Dàn ý',
                        icon: Icons.menu_book_rounded,
                        badgeText: ep.isNotEmpty
                            ? '${_checkedPoints.length}/${ep.length}'
                            : null,
                        badgeKey: const Key('writingGuideTabBadge'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                WritingDirectionalTabSwitcher(
                  index: effectiveTab,
                  child: effectiveTab == 0
                      ? _buildComposePane(
                          wcLabel: wcMeta.label,
                          wcColor: wcMeta.textColor,
                          wcPillBg: wcMeta.pillBg,
                          wcBarColor: wcMeta.barColor,
                          wcProgress: wcMeta.progress,
                          isDirty: isDirty,
                          hasError: hasError,
                          isNarrow: isNarrow,
                          disableAnim: disableAnim,
                        )
                      : _buildGuidePane(
                          ep: ep,
                          tg: tg,
                          isNarrow: isNarrow,
                          disableAnim: disableAnim,
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildWhiteCard({
    required EdgeInsetsGeometry padding,
    required Widget child,
  }) {
    return FigmaCard(
      padding: EdgeInsets.zero,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.grey0,
          borderRadius: BorderRadius.all(Radius.circular(15)),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }

  Widget _buildComposePane({
    required String wcLabel,
    required Color wcColor,
    required Color wcPillBg,
    required Color wcBarColor,
    required double wcProgress,
    required bool isDirty,
    required bool hasError,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    return Column(
      key: const ValueKey('writing-pane-compose'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPromptCard(isNarrow: isNarrow, disableAnim: disableAnim),
        const SizedBox(height: 14),
        _buildComposerCard(
          wcLabel: wcLabel,
          wcColor: wcColor,
          wcPillBg: wcPillBg,
          wcBarColor: wcBarColor,
          wcProgress: wcProgress,
          isDirty: isDirty,
          hasError: hasError,
          isNarrow: isNarrow,
          disableAnim: disableAnim,
        ),
      ],
    );
  }

  Widget _buildPromptCard({
    required bool isNarrow,
    required bool disableAnim,
  }) {
    final animDuration = disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final promptBody = SizedBox(
      width: double.infinity,
      child: _promptExpanded
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                ContextualLookupText.plain(
                  _currentItem.prompt,
                  lessonWords: _currentItem.promptVocabulary,
                  style: designText(
                    isNarrow ? 15 : 15.5,
                    color: AppColors.grey900,
                    height: 1.56,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.grey50),
                const SizedBox(height: 10),
                Text(
                  'Chạm hoặc nhấn giữ từ tiếng Anh để tra nghĩa',
                  style: designText(
                    12.5,
                    color: AppColors.grey700,
                    height: 1.35,
                  ),
                ),
              ],
            )
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ContextualLookupText.plain(
                _currentItem.prompt,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: designText(
                  13.5,
                  color: AppColors.grey800,
                  height: 1.4,
                ),
              ),
            ),
    );

    return _buildWhiteCard(
      padding: EdgeInsets.all(isNarrow ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: AppRadius.tagRadius,
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Đề bài yêu cầu',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: designHeading(
                          isNarrow ? 15 : 15.5,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: AppColors.primary25,
                borderRadius: AppRadius.tagRadius,
                child: InkWell(
                  key: const Key('togglePromptExpand'),
                  onTap: () =>
                      setState(() => _promptExpanded = !_promptExpanded),
                  borderRadius: AppRadius.tagRadius,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 34),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _promptExpanded ? 'Thu gọn đề' : 'Xem đề',
                            style: designText(
                              13,
                              color: AppColors.primary700,
                              weight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(width: 2),
                          AnimatedRotation(
                            turns: _promptExpanded ? 0.0 : 0.5,
                            duration: animDuration,
                            curve: _springCurve,
                            child: const Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 18,
                              color: AppColors.primary700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (disableAnim)
            promptBody
          else
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: _springCurve,
              alignment: Alignment.topLeft,
              child: promptBody,
            ),
        ],
      ),
    );
  }

  void _resizeEditor(double height, double maxHeight) {
    setState(() => _editorHeight = height.clamp(_minEditorHeight, maxHeight));
  }

  Widget _buildEditorResizeHandle({
    required double height,
    required double defaultHeight,
    required double maxHeight,
  }) {
    final expanded = height > defaultHeight;
    return TextFieldTapRegion(
      child: Semantics(
        onIncrease: height < maxHeight
            ? () => _resizeEditor(height + 48, maxHeight)
            : null,
        onDecrease: height > _minEditorHeight
            ? () => _resizeEditor(height - 48, maxHeight)
            : null,
        child: GestureDetector(
          key: const Key('writingEditorResizeHandle'),
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onVerticalDragStart: (_) => setState(() {
            _editorHeight = height;
            _resizingEditor = true;
          }),
          onVerticalDragUpdate: (details) => _resizeEditor(
            (_editorHeight ?? height) + details.delta.dy,
            maxHeight,
          ),
          onVerticalDragEnd: (_) => setState(() => _resizingEditor = false),
          onVerticalDragCancel: () => setState(() => _resizingEditor = false),
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpDown,
            child: Center(
              child: Tooltip(
                message: 'Kéo để đổi chiều cao ô soạn',
                child: TextButton.icon(
                  onPressed: () => _resizeEditor(
                    expanded ? defaultHeight : maxHeight,
                    maxHeight,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.grey700,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.drag_handle_rounded, size: 20),
                  label: Text(
                    expanded ? 'Thu gọn ô soạn' : 'Mở rộng ô soạn',
                    style: designText(13, weight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComposerCard({
    required String wcLabel,
    required Color wcColor,
    required Color wcPillBg,
    required Color wcBarColor,
    required double wcProgress,
    required bool isDirty,
    required bool hasError,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    final animDuration = disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 240);

    final defaultHeight = _promptExpanded ? 228.0 : 320.0;
    final maxHeight = (MediaQuery.sizeOf(context).height - 160)
        .clamp(380.0, 800.0);
    final height = (_editorHeight ?? defaultHeight)
        .clamp(_minEditorHeight, maxHeight);

    return _buildWhiteCard(
      padding: EdgeInsets.all(isNarrow ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  'Bài viết của bạn',
                  style: designHeading(isNarrow ? 16.5 : 17, height: 1.25),
                ),
                AnimatedContainer(
                  duration: animDuration,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: wcPillBg,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    wcLabel,
                    key: const Key('writingWordCounter'),
                    style: designText(
                      13,
                      weight: FontWeight.w600,
                      color: wcColor,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: AppRadius.pill,
            child: Container(
              height: 4,
              width: double.infinity,
              color: AppColors.grey100,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: wcProgress),
                duration: animDuration,
                curve: _springCurve,
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    widthFactor: value.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: AnimatedContainer(
                      duration: animDuration,
                      decoration: BoxDecoration(
                        color: wcBarColor,
                        borderRadius: AppRadius.pill,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: _resizingEditor ? Duration.zero : animDuration,
            curve: _springCurve,
            height: height,
            child: TextField(
              key: const Key('writingInput'),
              controller: controller,
              focusNode: _editorFocusNode,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              onChanged: _onDraftChanged,
              style: designText(
                16,
                color: AppColors.grey900,
                height: 1.55,
              ),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText:
                    'Nhập bài viết tiếng Anh của bạn tại đây (tối thiểu 20 từ để AI đánh giá)...',
                hintStyle: designText(
                  15,
                  color: AppColors.grey500,
                  height: 1.5,
                ),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.all(16),
                border: _editorBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                enabledBorder: _editorBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                focusedBorder: _editorBorder(
                  hasError ? AppColors.error100 : AppColors.primary500,
                ),
                errorBorder: _editorBorder(AppColors.error100),
                focusedErrorBorder: _editorBorder(AppColors.error100),
              ),
            ),
          ),
          _buildEditorResizeHandle(
            height: height,
            defaultHeight: defaultHeight,
            maxHeight: maxHeight,
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 8),
            Text(
              _validationError!,
              style: designText(
                13.5,
                weight: FontWeight.w500,
                color: AppColors.error200,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.grey50),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary500,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _autosaveStatus,
                        style: designText(
                          13,
                          color: AppColors.grey700,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isDirty)
                      _buildToolChip(
                        key: const Key('viewPreviousEvaluationButton'),
                        label: 'Xem đánh giá trước',
                        icon: Icons.history_edu_rounded,
                        primary: true,
                        onTap: _viewAiEvaluation,
                      ),
                    if (_currentItem.supportsQuickSampleFill)
                      _buildToolChip(
                        key: const Key('fillSampleWritingButton'),
                        label: 'Điền mẫu',
                        icon: Icons.auto_awesome_rounded,
                        primary: true,
                        onTap: _fillSampleDraft,
                      ),
                    _buildToolChip(
                      key: const Key('clearWritingDraftButton'),
                      label: 'Xóa nháp',
                      icon: Icons.delete_outline_rounded,
                      primary: false,
                      onTap: _clearDraft,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidePane({
    required List<String> ep,
    required List<String> tg,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    return Column(
      key: const ValueKey('writing-pane-guide'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ep.isNotEmpty) ...[
          _buildWhiteCard(
            padding: EdgeInsets.all(isNarrow ? 14 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      child: const Icon(
                        Icons.fact_check_outlined,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ý chính cần có trong bài',
                        style: designHeading(
                          isNarrow ? 16 : 17,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Chạm để đánh dấu các ý bạn đã triển khai trong bài.',
                  style: designText(
                    13.5,
                    color: AppColors.grey800,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < ep.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.grey50),
                  _buildExpectedPointRow(
                    ep[i],
                    i,
                    disableAnim: disableAnim,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (tg.isNotEmpty) ...[
          _buildWhiteCard(
            padding: EdgeInsets.all(isNarrow ? 14 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary25,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      child: const Icon(
                        Icons.auto_fix_high_rounded,
                        size: 18,
                        color: AppColors.primary700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ngữ pháp mục tiêu',
                        style: designHeading(
                          isNarrow ? 16 : 17,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Vận dụng tự nhiên các mẫu câu dưới đây để ghi điểm ngữ pháp (chạm hoặc nhấn giữ từ tiếng Anh để tra nghĩa).',
                  style: designText(
                    13.5,
                    color: AppColors.grey800,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < tg.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  WritingGrammarFormulaCard(
                    key: ValueKey('targetGrammarCard_$i'),
                    rawGrammarPoint: tg[i],
                    indexNumber: i + 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExpectedPointRow(
    String point,
    int index, {
    required bool disableAnim,
  }) {
    final checked = _checkedPoints.contains(point);
    return Semantics(
      toggled: checked,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('expectedPoint_$index'),
          onTap: () {
            setState(() {
              if (checked) {
                _checkedPoints.remove(point);
              } else {
                _checkedPoints.add(point);
              }
            });
          },
          borderRadius: AppRadius.tagRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('ep-check-$index-$checked'),
                      tween: Tween<double>(
                        begin: checked && !disableAnim ? 0.72 : 1.0,
                        end: 1.0,
                      ),
                      duration: disableAnim
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: AnimatedContainer(
                        duration: disableAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: checked
                              ? AppColors.primary600
                              : AppColors.grey0,
                          border: Border.all(
                            color: checked
                                ? AppColors.primary600
                                : AppColors.grey300,
                            width: 1.6,
                          ),
                        ),
                        child: checked
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: AppColors.grey0,
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      point,
                      style: designText(
                        15,
                        weight: checked ? FontWeight.w600 : FontWeight.w500,
                        color: checked
                            ? AppColors.primary800
                            : AppColors.grey900,
                        height: 1.42,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolChip({
    required Key key,
    required String label,
    required IconData icon,
    required bool primary,
    required VoidCallback onTap,
  }) {
    final bg = primary ? AppColors.primary25 : AppColors.grey0;
    final border = primary ? AppColors.primary200 : AppColors.grey200;
    final fg = primary ? AppColors.primary700 : AppColors.grey800;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: BorderSide(color: border),
      ),
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: AppRadius.tagRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: designText(
                    13,
                    weight: FontWeight.w600,
                    color: fg,
                    height: 1.2,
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
