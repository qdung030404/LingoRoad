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
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
        return (AppColors.warning0, const Color(0xFF9A5500));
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
              border: Border(bottom: BorderSide(color: AppColors.grey100)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFCBD6DF),
                    borderRadius: AppRadius.pill,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 10, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bài đã viết · Chủ đề này',
                              style: designHeading(
                                18,
                                height: 1.25,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.displayTitle} · ${submissions.length} lần viết',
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
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          tooltip: 'Đóng',
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.grey50,
                              borderRadius: BorderRadius.circular(10),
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
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: submissions.isEmpty
                    ? _buildEmptyState()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < submissions.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Chưa có bài viết nào cho chủ đề này',
            textAlign: TextAlign.center,
            style: designText(
              15,
              weight: FontWeight.w600,
              color: AppColors.grey900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sau khi gửi bài để AI đánh giá, tất cả các lần viết của chủ đề này sẽ được lưu tại đây để bạn theo dõi tiến bộ.',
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A142A1C),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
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
                      'Lần ${sub.attemptNumber}',
                      style: designHeading(
                        14.5,
                        height: 1.25,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (isLatest) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.xsRadius,
                        ),
                        child: Text(
                          'Mới nhất',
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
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
          const SizedBox(height: 4),
          Text(
            trimmedEssay.isEmpty ? timeLabel : '$timeLabel · $words từ',
            style: designText(12.5, color: AppColors.grey700, height: 1.35),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE9EEF4)),
            ),
            child: Text(
              trimmedEssay.isNotEmpty
                  ? trimmedEssay
                  : 'Không còn nội dung bài nộp này.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: designText(13.5, color: AppColors.grey900, height: 1.48),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SheetActionChip(
                key: ValueKey('topicHistoryView_${sub.id}'),
                icon: Icons.auto_awesome_rounded,
                label: 'Xem đánh giá AI',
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
                  label: 'Đưa vào khung viết',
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
        side: BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: AppRadius.tagRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
