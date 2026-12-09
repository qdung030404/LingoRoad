part of 'writing_chrome_widgets.dart';

enum WritingHistorySheetActionType { viewEvaluation, loadIntoEditor }

class WritingHistorySheetAction {
  const WritingHistorySheetAction({required this.type, required this.record});

  final WritingHistorySheetActionType type;
  final WritingSubmissionRecord record;
}

/// Mở Bottom Sheet hiển thị toàn bộ các lần viết đã lưu của chủ đề hiện tại.
Future<WritingHistorySheetAction?> showWritingTopicHistorySheet({
  required BuildContext context,
  required WritingPracticeItem item,
  required List<WritingSubmissionRecord> submissions,
}) {
  return showModalBottomSheet<WritingHistorySheetAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.grey25,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.topXl,
    ),
    builder: (sheetContext) =>
        _WritingTopicHistorySheetContent(item: item, submissions: submissions),
  );
}

class _WritingTopicHistorySheetContent extends StatelessWidget {
  const _WritingTopicHistorySheetContent({
    required this.item,
    required this.submissions,
  });

  final WritingPracticeItem item;
  final List<WritingSubmissionRecord> submissions;

  (Color bg, Color ink) _scoreColors(LevelEvaluationStatus status) {
    switch (status) {
      case LevelEvaluationStatus.exceedsExpectations:
        return (AppColors.success0, AppColors.success200);
      case LevelEvaluationStatus.meetsExpectations:
        return (AppColors.primary25, AppColors.primary700);
      case LevelEvaluationStatus.needsImprovement:
        return (AppColors.warning0, AppColors.amber850);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.grey0,
              border: Border(bottom: AppBorders.subtleSide),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: AppSpacing.only(top: 10, bottom: 10),
                  decoration: const BoxDecoration(
                    color: AppColors.slate170,
                    borderRadius: AppRadius.pill,
                  ),
                ),
                Padding(
                  padding: AppSpacing.fromLTRB(16, 0, 10, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('learning.writing.history_sheet.title'),
                              style: designHeading(
                                18,
                                height: 1.25,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                            AppSpacing.gapH2,
                            Text(
                              context.tr(
                                'learning.writing.history_sheet.subtitle',
                                args: {
                                  'title': item.displayTitle,
                                  'count': submissions.length,
                                },
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                13,
                                color: AppColors.grey800,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapW8,
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          tooltip: context.tr(
                            'learning.writing.history_sheet.close_tooltip',
                          ),
                          padding: AppSpacing.zero,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.grey50,
                              borderRadius: AppRadius.smRadius,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.grey800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: AppSpacing.fromLTRB(16, 14, 16, 20),
                child: submissions.isEmpty
                    ? _buildEmptyState(context)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < submissions.length; i++) ...[
                            if (i > 0) AppSpacing.gapH12,
                            _buildSubmissionCard(
                              context,
                              submissions[i],
                              isLatest: i == 0,
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: AppSpacing.sheetPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.tr('learning.writing.history_sheet.empty_title'),
            textAlign: TextAlign.center,
            style: designText(
              15,
              weight: FontWeight.w600,
              color: AppColors.grey900,
            ),
          ),
          AppSpacing.gapH6,
          Text(
            context.tr('learning.writing.history_sheet.empty_body'),
            textAlign: TextAlign.center,
            style: designText(13.5, color: AppColors.grey800, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionCard(
    BuildContext context,
    WritingSubmissionRecord sub, {
    required bool isLatest,
  }) {
    final levelEval = sub.evaluation.levelEvaluation;
    final (pillBg, pillInk) = _scoreColors(levelEval.status);
    final score = sub.evaluation.overallScore;
    final words = wordCount(sub.essay);
    final timeLabel = formatWritingSubmissionTime(sub.submittedAt);
    final trimmedEssay = sub.essay.trim();

    return Container(
      key: ValueKey('topicHistoryCard_${sub.id}'),
      padding: AppSpacing.all14,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.mdRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.single(
          color: AppColors.emeraldMist04,
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ),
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr(
                        'learning.writing.history_sheet.attempt_number',
                        args: {'number': sub.attemptNumber},
                      ),
                      style: designHeading(
                        14.5,
                        height: 1.25,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (isLatest) ...[
                      AppSpacing.gapW6,
                      Container(
                        padding: AppSpacing.pillXsPadding,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.xsRadius,
                        ),
                        child: Text(
                          context.tr(
                            'learning.writing.history_sheet.latest_badge',
                          ),
                          style: designText(
                            11,
                            weight: FontWeight.w700,
                            color: AppColors.primary700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Container(
                  padding: AppSpacing.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    '${score.toStringAsFixed(1)}/10 · ${levelEval.labelVi}',
                    style: designText(
                      12.5,
                      weight: FontWeight.w700,
                      color: pillInk,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.gapH4,
          Text(
            trimmedEssay.isEmpty
                ? timeLabel
                : context.tr(
                    'learning.writing.history_sheet.time_and_words',
                    args: {'time': timeLabel, 'count': words},
                  ),
            style: designText(12.5, color: AppColors.grey700, height: 1.35),
          ),
          AppSpacing.gapH8,
          Container(
            width: double.infinity,
            padding: AppSpacing.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.smRadius,
              border: AppBorders.solid(AppColors.slate80),
            ),
            child: Text(
              trimmedEssay.isNotEmpty
                  ? trimmedEssay
                  : context.tr(
                      'learning.writing.history_sheet.no_essay_content',
                    ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: designText(13.5, color: AppColors.grey900, height: 1.48),
            ),
          ),
          AppSpacing.gapH10,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SheetActionChip(
                key: ValueKey('topicHistoryView_${sub.id}'),
                icon: Icons.auto_awesome_rounded,
                label: context.tr(
                  'learning.writing.history_sheet.view_ai_eval',
                ),
                primary: true,
                onTap: () => Navigator.of(context).pop(
                  WritingHistorySheetAction(
                    type: WritingHistorySheetActionType.viewEvaluation,
                    record: sub,
                  ),
                ),
              ),
              if (trimmedEssay.isNotEmpty)
                _SheetActionChip(
                  key: ValueKey('topicHistoryLoad_${sub.id}'),
                  icon: Icons.replay_rounded,
                  label: context.tr(
                    'learning.writing.history_sheet.load_into_editor',
                  ),
                  primary: false,
                  onTap: () => Navigator.of(context).pop(
                    WritingHistorySheetAction(
                      type: WritingHistorySheetActionType.loadIntoEditor,
                      record: sub,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetActionChip extends StatelessWidget {
  const _SheetActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = primary ? AppColors.primary25 : AppColors.grey0;
    final border = primary ? AppColors.primary200 : AppColors.grey200;
    final fg = primary ? AppColors.primary700 : AppColors.grey800;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: AppBorders.side(border),
      ),
      child: InkWell(
        borderRadius: AppRadius.tagRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Padding(
            padding: AppSpacing.pillLgPadding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                AppSpacing.gapW5,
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
