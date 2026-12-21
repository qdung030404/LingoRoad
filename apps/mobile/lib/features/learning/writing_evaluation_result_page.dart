import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_overlay_host.dart';
import 'preview_model.dart';
import 'writing_chrome_widgets.dart';
import 'writing_evaluation_service.dart';
import 'learning_home_navigation.dart';

part 'writing_evaluation_result_tabs.dart';

final RegExp _promptWordRange = RegExp(
    r'\(\s*\d+\s*[-–]\s*\d+\s*words?\s*\)',
    caseSensitive: false,
  );

const String _fallbackCoverAsset =
      'assets/illustrations/scene-reading-hybrid-office.jpg';



class WritingEvaluationResultPage extends StatefulWidget {
  const WritingEvaluationResultPage({
    super.key,
    required this.result,
    required this.prompt,
    required this.essay,
    this.item,
    this.model,
    this.itemIndex = 0,
    this.attemptNumber,
    this.onLoadEssayIntoEditor,
    this.onNextItem,
    this.onDone,
  });

  final WritingEvaluationResult result;
  final String prompt;
  final String essay;
  final WritingPracticeItem? item;
  final PreviewModel? model;
  final int itemIndex;
  final int? attemptNumber;
  final ValueChanged<WritingSubmissionRecord>? onLoadEssayIntoEditor;
  final VoidCallback? onNextItem;
  final VoidCallback? onDone;

  @override
  State<WritingEvaluationResultPage> createState() =>
      _WritingEvaluationResultPageState();
}

class _WritingEvaluationResultPageState
    extends State<WritingEvaluationResultPage> {

  void _setState(VoidCallback fn) => setState(fn);
  late WritingEvaluationResult _activeResult = widget.result;
  late String _activeEssay = widget.essay;
  late int? _activeAttemptNumber = widget.attemptNumber;
  int _selectedTab = 0; // 0: Sửa câu, 1: Ngữ pháp, 2: Bài mẫu
  bool _showSampleTab = false;
  int _ringAnimEpoch = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant WritingEvaluationResultPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result != widget.result ||
        oldWidget.essay != widget.essay ||
        oldWidget.attemptNumber != widget.attemptNumber) {
      _activeResult = widget.result;
      _activeEssay = widget.essay;
      _activeAttemptNumber = widget.attemptNumber;
      _selectedTab = 0;
      _showSampleTab = false;
      _ringAnimEpoch++;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _normalizePrompt(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  WritingPracticeItem? _resolveItem() {
    if (widget.item != null) return widget.item;
    final norm = _normalizePrompt(widget.prompt);
    if (norm.isEmpty) return null;
    for (final candidate in WritingPracticeItem.defaultItems) {
      final candNorm = _normalizePrompt(candidate.prompt);
      if (candNorm == norm) return candidate;
      if (norm.length >= 48 &&
          candNorm.length >= 48 &&
          candNorm.startsWith(norm.substring(0, 48))) {
        return candidate;
      }
    }
    return null;
  }

  String _resolveTitle(WritingPracticeItem? resolvedItem) {
    if (resolvedItem != null) return resolvedItem.displayTitle;
    final cleaned = widget.prompt
        .replaceAll(_promptWordRange, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) {
      return AppLocalizations.current.tr('learning.writing.result.default_title');
    }
    final firstBreak = RegExp(r'[.?!:]').firstMatch(cleaned);
    var candidate = firstBreak != null
        ? cleaned.substring(0, firstBreak.end).trim()
        : cleaned;
    if (candidate.endsWith('.') ||
        candidate.endsWith(':') ||
        candidate.endsWith('!')) {
      candidate = candidate.substring(0, candidate.length - 1).trim();
    }
    if (candidate.isEmpty) candidate = cleaned;
    const maxLen = 48;
    if (candidate.length <= maxLen) return candidate;
    final cut = candidate.lastIndexOf(' ', maxLen - 1);
    final end = cut >= 16 ? cut : maxLen - 1;
    return '${candidate.substring(0, end).trim()}…';
  }

  Color _statusInkColor(LevelEvaluationStatus status) {
    switch (status) {
      case LevelEvaluationStatus.exceedsExpectations:
        return AppColors.success200;
      case LevelEvaluationStatus.meetsExpectations:
        return AppColors.primary700;
      case LevelEvaluationStatus.needsImprovement:
        return AppColors.warning300;
    }
  }

  Color _statusRingColor(LevelEvaluationStatus status) {
    switch (status) {
      case LevelEvaluationStatus.exceedsExpectations:
        return AppColors.success100;
      case LevelEvaluationStatus.meetsExpectations:
        return AppColors.primary500;
      case LevelEvaluationStatus.needsImprovement:
        return AppColors.warning200;
    }
  }

  Future<void> _openTopicHistorySheet(
    WritingPracticeItem resolvedItem,
    List<WritingSubmissionRecord> submissions,
  ) async {
    final action = await showWritingTopicHistorySheet(
      context: context,
      item: resolvedItem,
      submissions: submissions,
    );
    if (!mounted || action == null) return;
    switch (action.type) {
      case WritingHistorySheetActionType.viewEvaluation:
        setState(() {
          _activeResult = action.record.evaluation;
          _activeEssay = action.record.essay;
          _activeAttemptNumber = action.record.attemptNumber;
          _selectedTab = 0;
          _showSampleTab = false;
          _ringAnimEpoch++;
        });
        if (_scrollController.hasClients) {
          final disableAnim = MediaQuery.disableAnimationsOf(context);
          if (disableAnim) {
            _scrollController.jumpTo(0);
          } else {
            await _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            );
          }
        }
      case WritingHistorySheetActionType.loadIntoEditor:
        widget.onLoadEssayIntoEditor?.call(action.record);
        if (mounted) {
          Navigator.of(context).pop(false);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _activeResult;
    final resolvedItem = _resolveItem();
    final rawCefr = (resolvedItem?.cefrLevel ?? result.estimatedCefr).trim();
    final resolvedCefr = rawCefr.isEmpty ? 'B1' : rawCefr;

    Widget buildContent(BuildContext context) {
      return _buildScaffold(
        context: context,
        result: result,
        resolvedItem: resolvedItem,
        resolvedCefr: resolvedCefr,
      );
    }

    return AiTutorScreenPolicy(
      visible: true,
      bottomClearance: 144,
      screenContext: (
        screenLabel: context.tr('learning.writing.result.tutor_screen_label'),
        promptSuggestion: context.tr(
          'learning.writing.result.tutor_prompt_suggestion',
        ),
      ),
      child: LookupScope(
        defaultSource: 'writing',
        cefr: resolvedCefr,
        child: widget.model != null
            ? ListenableBuilder(
                listenable: widget.model!,
                builder: (context, _) => buildContent(context),
              )
            : buildContent(context),
      ),
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required WritingEvaluationResult result,
    required WritingPracticeItem? resolvedItem,
    required String resolvedCefr,
  }) {
    final resolvedTitle = _resolveTitle(resolvedItem);
    final sampleText = resolvedItem?.sampleText?.trim();
    final hasSample = sampleText != null && sampleText.isNotEmpty;

    final hasHistorySupport = widget.model != null && resolvedItem != null;
    final submissions = hasHistorySupport
        ? widget.model!.getSubmissions(resolvedItem.id, widget.itemIndex)
        : const <WritingSubmissionRecord>[];
    final effectiveAttemptNo =
        _activeAttemptNumber ??
        (submissions.isNotEmpty ? submissions.first.attemptNumber : null);

    final levelStatus = result.levelEvaluation.status;
    final statusInk = _statusInkColor(levelStatus);
    final ringColor = _statusRingColor(levelStatus);
    final score = result.overallScore;

    final essayText = _activeEssay.trim();
    final essayWords = wordCount(essayText);
    final wcInRange = resolvedItem != null
        ? essayWords >= resolvedItem.minWords &&
            essayWords <= resolvedItem.maxWords
        : essayWords >= 20;
    final wordChipLabel = essayText.isEmpty
        ? null
        : resolvedItem != null
        ? context.tr(
            'learning.writing.result.word_count_range',
            args: {
              'count': essayWords,
              'min': resolvedItem.minWords,
              'max': resolvedItem.maxWords,
            },
          )
        : context.tr(
            'learning.writing.result.word_count_only',
            args: {'count': essayWords},
          );

    final masteredCount = result.grammarChecklist
        .where((g) => g.status == GrammarStatus.mastered)
        .length;
    final totalGrammar = result.grammarChecklist.length;
    final fbCount = result.feedback.length;

    final mergedSummary = [
      result.levelEvaluation.summaryVi.trim(),
      result.overallCommentVi.trim(),
    ].where((s) => s.isNotEmpty).join(' ');

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isNarrow = screenWidth < 355;
    final circleSize = isNarrow ? 76.0 : 86.0;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return WritingHeroScaffold(
      scrollController: _scrollController,
      topBarTitle: context.tr('learning.writing.result.top_bar_title'),
      scrolledTitle: resolvedTitle,
      coverImageUrl: resolvedItem?.coverImageAsset ?? _fallbackCoverAsset,
      heroImageKey: const ValueKey('writing-result-hero-image'),
      compactHero: true,
      heroPills: [
        context.tr(
          'learning.writing.result.hero_pill_cefr',
          args: {'cefr': resolvedCefr},
        ),
        if (effectiveAttemptNo != null)
          context.tr(
            'learning.writing.result.hero_pill_attempt',
            args: {'number': effectiveAttemptNo},
          ),
      ],
      heroTitle: resolvedTitle,
      onBack: () => Navigator.of(context).pop(false),
      historyCount: hasHistorySupport ? submissions.length : 0,
      onOpenHistory: hasHistorySupport
          ? () => _openTopicHistorySheet(resolvedItem, submissions)
          : null,
      bottomBar: _buildBottomActions(context),
      bodyChildren: [
        _buildHeroSummaryCard(
          context: context,
          resolvedCefr: resolvedCefr,
          effectiveAttemptNo: effectiveAttemptNo,
          result: result,
          statusInk: statusInk,
          ringColor: ringColor,
          score: score,
          circleSize: circleSize,
          isNarrow: isNarrow,
          disableAnim: disableAnim,
          wordChipLabel: wordChipLabel,
          wcInRange: wcInRange,
          masteredCount: masteredCount,
          totalGrammar: totalGrammar,
          fbCount: fbCount,
          mergedSummary: mergedSummary,
        ),
        AppSpacing.gapH14,
        WritingSlidingSegmentedControl(
          selectedIndex: _selectedTab,
          onSelected: (index) {
            if (index != _selectedTab) {
              setState(() => _selectedTab = index);
            }
          },
          tabs: [
            WritingSegmentTab(
              key: const Key('resultFeedbackTab'),
              label: context.tr('learning.writing.result.tab_feedback'),
              badgeText: '$fbCount',
            ),
            WritingSegmentTab(
              key: const Key('resultGrammarAccordion'),
              label: context.tr('learning.writing.result.tab_grammar'),
              badgeText: '$masteredCount/$totalGrammar',
            ),
            WritingSegmentTab(
              key: const Key('resultEssaySampleAccordion'),
              label: context.tr('learning.writing.result.tab_sample'),
            ),
          ],
        ),
        AppSpacing.gapH14,
        WritingDirectionalTabSwitcher(
          index: _selectedTab,
          child: _buildSelectedTabPane(
            result: result,
            resolvedCefr: resolvedCefr,
            sampleText: sampleText,
            hasSample: hasSample,
            essayText: essayText,
            essayWords: essayWords,
            masteredCount: masteredCount,
            totalGrammar: totalGrammar,
            fbCount: fbCount,
            isNarrow: isNarrow,
            disableAnim: disableAnim,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSummaryCard({
    required BuildContext context,
    required String resolvedCefr,
    required int? effectiveAttemptNo,
    required WritingEvaluationResult result,
    required Color statusInk,
    required Color ringColor,
    required double score,
    required double circleSize,
    required bool isNarrow,
    required bool disableAnim,
    required String? wordChipLabel,
    required bool wcInRange,
    required int masteredCount,
    required int totalGrammar,
    required int fbCount,
    required String mergedSummary,
  }) {
    final encouragement = result.levelEvaluation.encouragementVi.trim();
    return FigmaCard(
      padding: AppSpacing.all(isNarrow ? 15 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeroHeadingRow(
            context: context,
            cefr: resolvedCefr,
            labelVi: result.levelEvaluation.labelVi,
            attemptNumber: effectiveAttemptNo,
            statusInk: statusInk,
            ringColor: ringColor,
            score: score,
            circleSize: circleSize,
            isNarrow: isNarrow,
            disableAnim: disableAnim,
          ),
          const Padding(
            padding: AppSpacing.vertical12,
            child: Divider(height: 1, color: AppColors.grey100),
          ),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              if (wordChipLabel != null)
                _buildQuickChip(label: wordChipLabel, isOk: wcInRange),
              if (totalGrammar > 0)
                _buildQuickChip(
                  label: context.tr(
                    'learning.writing.result.grammar_achieved_chip',
                    args: {'mastered': masteredCount, 'total': totalGrammar},
                  ),
                  isOk: masteredCount == totalGrammar,
                ),
              _buildQuickChip(
                label: fbCount == 0
                    ? context.tr('learning.writing.result.zero_sentence_errors')
                    : context.tr(
                        'learning.writing.result.sentence_suggestions_chip',
                        args: {'count': fbCount},
                      ),
                isOk: fbCount == 0,
              ),
            ],
          ),
          if (mergedSummary.isNotEmpty) ...[
            AppSpacing.gapH12,
            Text(
              mergedSummary,
              style: designText(
                15,
                color: AppColors.grey900,
                height: 1.56,
              ),
            ),
          ],
          if (encouragement.isNotEmpty) ...[
            AppSpacing.gapH12,
            _buildAccentCallout(
              child: Text(
                encouragement,
                style: designText(
                  14,
                  color: AppColors.primary800,
                  height: 1.48,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroHeadingRow({
    required BuildContext context,
    required String cefr,
    required String labelVi,
    required int? attemptNumber,
    required Color statusInk,
    required Color ringColor,
    required double score,
    required double circleSize,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    final headingCopy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'learning.writing.result.target_level_label',
            args: {'cefr': cefr},
          ),
          style: designText(
            13.5,
            weight: FontWeight.w600,
            color: AppColors.grey800,
          ),
        ),
        AppSpacing.gapH4,
        Text(
          labelVi,
          style: designHeading(
            isNarrow ? 19 : 22,
            color: statusInk,
            height: 1.22,
          ),
        ),
        if (attemptNumber != null) ...[
          AppSpacing.gapH4,
          Text(
            context.tr(
              'learning.writing.result.submission_attempt_label',
              args: {'number': attemptNumber},
            ),
            style: designText(
              13,
              color: AppColors.grey700,
            ),
          ),
        ],
      ],
    );

    final circleGauge = Semantics(
      label: context.tr(
        'learning.writing.result.score_semantics',
        args: {'score': score.toStringAsFixed(1)},
      ),
      child: SizedBox(
        key: const Key('writingResultScoreCircle'),
        width: circleSize,
        height: circleSize,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_ringAnimEpoch),
          tween: Tween<double>(begin: 0, end: score),
          duration: disableAnim
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, animatedScore, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: (animatedScore / 10.0).clamp(0.0, 1.0),
                    strokeWidth: 6.5,
                    strokeCap: StrokeCap.round,
                    color: ringColor,
                    backgroundColor: AppColors.grey50,
                  ),
                ),
                Padding(
                  padding: AppSpacing.all10,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          animatedScore.toStringAsFixed(1),
                          style: designHeading(
                            isNarrow ? 22 : 25,
                            color: statusInk,
                            height: 1.05,
                          ),
                        ),
                        AppSpacing.gapH2,
                        Text(
                          '/ 10',
                          style: designText(
                            12,
                            weight: FontWeight.w600,
                            color: AppColors.grey700,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 250 ||
            MediaQuery.textScalerOf(context).scale(14) > 21) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              headingCopy,
              AppSpacing.gapH14,
              circleGauge,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: headingCopy),
            AppSpacing.gapW14,
            circleGauge,
          ],
        );
      },
    );
  }

  Widget _buildQuickChip({required String label, required bool isOk}) {
    final bg = isOk ? AppColors.primary25 : AppColors.warning0;
    final border = isOk ? AppColors.primary200 : AppColors.amber120;
    final ink = isOk ? AppColors.primary800 : AppColors.warning300;
    final icon =
        isOk ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded;

    return Container(
      padding: AppSpacing.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.tagRadius,
        border: AppBorders.solid(border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: ink),
          AppSpacing.gapW5,
          Flexible(
            child: Text(
              label,
              style: designText(
                13,
                weight: FontWeight.w600,
                color: ink,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedTabPane({
    required WritingEvaluationResult result,
    required String resolvedCefr,
    required String? sampleText,
    required bool hasSample,
    required String essayText,
    required int essayWords,
    required int masteredCount,
    required int totalGrammar,
    required int fbCount,
    required bool isNarrow,
    required bool disableAnim,
  }) {
    switch (_selectedTab) {
      case 1:
        return _buildGrammarTabPane(
          result: result,
          masteredCount: masteredCount,
          totalGrammar: totalGrammar,
          isNarrow: isNarrow,
        );
      case 2:
        return _buildSampleTabPane(
          resolvedCefr: resolvedCefr,
          sampleText: sampleText,
          hasSample: hasSample,
          essayText: essayText,
          essayWords: essayWords,
          isNarrow: isNarrow,
          disableAnim: disableAnim,
        );
      default:
        return _buildFeedbackTabPane(
          result: result,
          fbCount: fbCount,
          isNarrow: isNarrow,
        );
    }
  }

}
