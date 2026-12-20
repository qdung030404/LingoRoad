import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:mobile/core/learning_sounds.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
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

part 'writing_task_compose.dart';
part 'writing_task_guide.dart';

const Cubic _springCurve = Cubic(0.22, 1.0, 0.36, 1.0);
const double _minEditorHeight = 132;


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

  void _setState(VoidCallback fn) => setState(fn);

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
  String _autosaveStatus = AppLocalizations.current.tr(
    'learning.writing.task.autosave_default',
  );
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
      _autosaveStatus = context.tr('learning.writing.task.autosave_default');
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
      _autosaveStatus = context.tr('learning.writing.task.autosave_saving');
    });
    _autoSaveTimer = Timer(const Duration(milliseconds: 450), () async {
      await save();
      if (mounted) {
        setState(() {
          _autosaveStatus = context.tr('learning.writing.task.autosave_saved');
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
        LearningCue.save.play();
        previewMessage(
          context,
          context.tr('learning.writing.task.draft_saved'),
        );
      }
    } catch (_) {
      if (mounted) {
        previewMessage(
          context,
          context.tr('learning.writing.task.draft_save_failed'),
        );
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
      _autosaveStatus = context.tr('learning.writing.task.autosave_default');
      _syncEvaluationStateFromModel(nextDraft);
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    previewMessage(
      context,
      context.tr(
        'learning.writing.task.switched_next',
        args: {'title': nextItem.displayTitle},
      ),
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
        _autosaveStatus = context.tr(
          'learning.writing.task.reloaded_attempt_status',
          args: {'number': record.attemptNumber},
        );
      });
      previewMessage(
        context,
        context.tr(
          'learning.writing.task.reloaded_attempt_toast',
          args: {'number': record.attemptNumber},
        ),
      );
    }
    unawaited(save());
  }

  Future<void> evaluateWithAi() async {
    final text = controller.text.trim();
    final words = wordCount(text);
    if (words < 20) {
      final errMsg = context.tr(
        'learning.writing.task.min_words_error',
        args: {'words': words},
      );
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
                AppSpacing.gapH16,
                Text(
                  context.tr('learning.writing.task.ai_evaluating_title'),
                  textAlign: TextAlign.center,
                  style: designHeading(17),
                ),
                AppSpacing.gapH4,
                Text(
                  context.tr(
                    'learning.writing.task.ai_evaluating_body',
                    args: {'cefr': _currentItem.cefrLevel},
                  ),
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
      await widget.model.unhideWritingHistory([
        _currentItem.id,
        if (_currentItem.externalId != null) _currentItem.externalId!,
      ]);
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
          _autosaveStatus = context.tr('learning.writing.task.autosave_default');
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
          context.tr(
            'learning.writing.task.ai_error',
            args: {'error': e.toString().replaceAll("Exception: ", "")},
          ),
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
      _autosaveStatus = context.tr('learning.writing.task.sample_filled_status');
    });
    unawaited(save());
  }

  void _clearDraft() {
    _autoSaveTimer?.cancel();
    controller.clear();
    setState(() {
      _validationError = null;
      _autosaveStatus = context.tr('learning.writing.task.autosave_default');
    });
    unawaited(save());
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
              topBarTitle: context.tr('learning.writing.task.top_bar_title'),
              scrolledTitle: _currentItem.displayTitle,
              coverImageUrl: _currentItem.coverImageAsset,
              heroImageKey: const ValueKey('writing-task-hero-image'),
              heroPills: [
                context.tr(
                  'learning.writing.task.hero_level_pill',
                  args: {'cefr': _currentItem.cefrLevel},
                ),
                context.tr(
                  'learning.writing.task.hero_meta_pill',
                  args: {
                    'type': _currentItem.taskPillLabel,
                    'min': _currentItem.minWords,
                    'max': _currentItem.maxWords,
                  },
                ),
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
                      LearningCue.select.play();
                      setState(() => _activeTab = index);
                    },
                    tabs: [
                      WritingSegmentTab(
                        key: const Key('writingTabCompose'),
                        label: context.tr('learning.writing.task.tab_compose'),
                        icon: Icons.edit_note_rounded,
                      ),
                      WritingSegmentTab(
                        key: const Key('writingHints'),
                        label: context.tr('learning.writing.task.tab_guide'),
                        icon: Icons.menu_book_rounded,
                        badgeText: ep.isNotEmpty
                            ? '${_checkedPoints.length}/${ep.length}'
                            : null,
                        badgeKey: const Key('writingGuideTabBadge'),
                      ),
                    ],
                  ),
                  AppSpacing.gapH14,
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
      padding: AppSpacing.zero,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.grey0,
          borderRadius: AppRadius.sheetSmRadius,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }

}
