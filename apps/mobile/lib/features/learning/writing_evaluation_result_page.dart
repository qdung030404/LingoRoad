import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_overlay_host.dart';
import 'preview_model.dart';
import 'writing_chrome_widgets.dart';
import 'writing_evaluation_service.dart';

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
  static final RegExp _promptWordRange = RegExp(
    r'\(\s*\d+\s*[-–]\s*\d+\s*words?\s*\)',
    caseSensitive: false,
  );

  static const String _fallbackCoverAsset =
      'assets/illustrations/scene-reading-hybrid-office.jpg';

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
    if (cleaned.isEmpty) return 'Bài luyện viết tiếng Anh';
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
        screenLabel: 'Kết quả bài viết',
        promptSuggestion:
            'Hướng dẫn mình cách sửa các lỗi chính trong bài viết vừa nộp',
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
        ? '$essayWords / ${resolvedItem.minWords}–${resolvedItem.maxWords} từ'
        : '$essayWords từ';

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
      topBarTitle: 'Kết quả đánh giá',
      scrolledTitle: resolvedTitle,
      coverImageUrl: resolvedItem?.coverImageAsset ?? _fallbackCoverAsset,
      heroImageKey: const ValueKey('writing-result-hero-image'),
      compactHero: true,
      heroPills: [
        'Đánh giá chuẩn $resolvedCefr',
        if (effectiveAttemptNo != null) 'Lần $effectiveAttemptNo',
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
        const SizedBox(height: 14),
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
              label: 'Sửa câu',
              badgeText: '$fbCount',
            ),
            WritingSegmentTab(
              key: const Key('resultGrammarAccordion'),
              label: 'Ngữ pháp',
              badgeText: '$masteredCount/$totalGrammar',
            ),
            const WritingSegmentTab(
              key: Key('resultEssaySampleAccordion'),
              label: 'Bài mẫu',
            ),
          ],
        ),
        const SizedBox(height: 14),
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
      padding: EdgeInsets.all(isNarrow ? 15 : 18),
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
            padding: EdgeInsets.symmetric(vertical: 12),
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
                  label: '$masteredCount/$totalGrammar ngữ pháp đạt',
                  isOk: masteredCount == totalGrammar,
                ),
              _buildQuickChip(
                label: fbCount == 0 ? '0 lỗi câu' : '$fbCount câu gợi ý sửa',
                isOk: fbCount == 0,
              ),
            ],
          ),
          if (mergedSummary.isNotEmpty) ...[
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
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
          'Trình độ mục tiêu · $cefr',
          style: designText(
            13.5,
            weight: FontWeight.w600,
            color: AppColors.grey800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          labelVi,
          style: designHeading(
            isNarrow ? 19 : 22,
            color: statusInk,
            height: 1.22,
          ),
        ),
        if (attemptNumber != null) ...[
          const SizedBox(height: 4),
          Text(
            'Lần nộp thứ $attemptNumber',
            style: designText(
              13,
              color: AppColors.grey700,
            ),
          ),
        ],
      ],
    );

    final circleGauge = Semantics(
      label: 'Điểm quy đổi ${score.toStringAsFixed(1)} trên 10',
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
                  padding: const EdgeInsets.all(10),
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
                        const SizedBox(height: 2),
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
              const SizedBox(height: 14),
              circleGauge,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: headingCopy),
            const SizedBox(width: 14),
            circleGauge,
          ],
        );
      },
    );
  }

  Widget _buildQuickChip({required String label, required bool isOk}) {
    final bg = isOk ? AppColors.primary25 : AppColors.warning0;
    final border = isOk ? AppColors.primary200 : const Color(0xFFF5DEC0);
    final ink = isOk ? AppColors.primary800 : AppColors.warning300;
    final icon =
        isOk ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.tagRadius,
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: ink),
          const SizedBox(width: 5),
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
                  setState(() => _showSampleTab = next);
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
