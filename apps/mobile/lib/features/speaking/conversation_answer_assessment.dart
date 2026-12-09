part of 'conversation_assessment.dart';

class ConversationAnswerAssessment extends StatelessWidget {
  const ConversationAnswerAssessment({
    super.key,
    required this.answer,
    required this.index,
    this.audio,
    this.segments = const [],
    this.quotedSuggestions = const [],
  });
  final Json answer;
  final int index;
  final ConversationReviewAudio? audio;
  final List<Json> segments;
  final List<String> quotedSuggestions;

  @override
  Widget build(BuildContext context) {
    final pronunciation = answer['pronunciation'] is Map
        ? Map<String, dynamic>.from(answer['pronunciation'] as Map)
        : null;
    final words = speakingItems(pronunciation?['words']);
    final reference =
        (pronunciation?['transcript']?.toString().isNotEmpty == true
                ? pronunciation!['transcript']
                : answer['answer'] ?? '')
            .toString();
    final issues = speakingWordIssuesForReference(reference, words);
    final count =
        issues.fold<int>(
          0,
          (sum, item) => sum + item.difference({'Monotone'}).length,
        ) +
        (issues.any((item) => item.contains('Monotone')) ? 1 : 0);
    final content = answer['content'];
    final turnSuggestions = content is Map && content['status'] == 'succeeded'
        ? speakingItems(
            content['improvements'],
          ).map((e) => e['suggestion']?.toString() ?? '')
        : const <String>[];
    final suggestion = [
      ...turnSuggestions,
      ...quotedSuggestions,
    ].map(conversationSuggestionSentence).nonNulls.firstOrNull;
    final id = answer['itemId'] as String?;
    final canPlay = audio?.hasTurn(segments, id) ?? false;
    final question = answer['question']?.toString().trim() ?? '';
    Future<void> play(Future<void> Function() action) async {
      try {
        await action();
      } catch (_) {
        if (context.mounted) {
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              content: Text(
                context.tr('speaking.conversation.playRecordingError'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.tr('common.actions.close')),
                ),
              ],
            ),
          );
        }
      }
    }

    Future<void> playSample(String text) async {
      try {
        await audio!.playSample(text);
      } catch (_) {
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(context.tr('speaking.conversation.sampleErrorTitle')),
            content: Text(context.tr('speaking.conversation.sampleErrorBody')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.tr('common.actions.close')),
              ),
            ],
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(
                  'speaking.conversation.turnIndex',
                  args: <String, Object?>{'index': index + 1},
                ),
                style: designText(
                  16,
                  weight: FontWeight.w500,
                  color: AppColors.grey800,
                ),
              ),
            ),
            if (words.isNotEmpty)
              Text(
                context.tr(
                  'speaking.conversation.errorCount',
                  args: <String, Object?>{'count': count},
                ),
                style: designText(
                  14,
                  weight: FontWeight.w500,
                  color: count == 0
                      ? AppColors.primary700
                      : AppColors.amber880,
                ),
              ),
          ],
        ),
        if (question.isNotEmpty) ...[
          AppSpacing.gapH12,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.primary25,
                child: Text(
                  'AI',
                  style: designText(
                    14,
                    color: AppColors.primary700,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Expanded(
                child: Text(
                  question,
                  style: designText(16, height: 1.5, color: AppColors.grey800),
                ),
              ),
            ],
          ),
        ],
        AppSpacing.gapH12,
        Container(
          decoration: speakingReviewSpeechDecoration,
          padding: AppSpacing.all12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('speaking.conversation.you'),
                style: designText(
                  16,
                  weight: FontWeight.w500,
                  height: 1.5,
                  color: AppColors.grey800,
                ),
              ),
              AppSpacing.gapH6,
              if (pronunciation != null && words.isNotEmpty)
                SpeakingAssessment(
                  result: pronunciation,
                  referenceText: answer['answer']?.toString(),
                  detailsOnly: true,
                  inlineDetails: true,
                  onSample: audio == null ? null : playSample,
                  onWordAudio: canPlay
                      ? (start, length) => play(
                          () => audio!.playTurn(
                            segments,
                            id!,
                            offset: start,
                            duration: length,
                          ),
                        )
                      : null,
                  onSheetClosed: audio?.stop,
                )
              else
                Text(
                  answer['answer']?.toString() ?? '',
                  style: designHeading(20),
                ),
              if (canPlay)
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => play(() => audio!.playTurn(segments, id!)),
                    icon: const FigmaAsset(
                      'conversation-review-play.svg',
                      width: 16,
                      height: 16,
                    ),
                    label: Text(
                      context.tr('speaking.wordSheet.yourVoice'),
                      style: designText(12, weight: FontWeight.w500),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (suggestion != null) ...[
          AppSpacing.gapH8,
          Container(
            decoration: speakingReviewSpeechDecoration,
            padding: AppSpacing.all12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('speaking.conversation.suggestedSentence'),
                        style: designText(
                          16,
                          weight: FontWeight.w500,
                          height: 1.5,
                          color: AppColors.primary700,
                        ),
                      ),
                    ),
                    if (audio != null)
                      IconButton(
                        tooltip: context.tr(
                          'speaking.conversation.listenSuggestionTooltip',
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.white,
                          side: AppBorders.subtleSide,
                        ),
                        icon: const FigmaAsset(
                          'conversation-review-suggestion.svg',
                          width: 16,
                          height: 16,
                        ),
                        onPressed: () => playSample(suggestion),
                      ),
                  ],
                ),
                Container(
                  padding: AppSpacing.allSm,
                  decoration: const BoxDecoration(
                    color: AppColors.primary25,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  child: Text(
                    suggestion,
                    style: designHeading(20, color: AppColors.primary700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

final RegExp _negativeRoleplayFeedbackPattern = RegExp(
  r'^(bạn\s+chưa|chưa\s+(hoàn\s+thành|thực\s+hiện|đề\s+xuất|đề\s+cập|hỏi|giới\s+thiệu|trả\s+lời)|nhiệm\s+vụ\s+này\s+chưa)\b',
  caseSensitive: false,
  unicode: true,
);

/// Reconciles legacy persisted roleplay task results where an optimistic live
/// completion flag conflicted with a grounded negative post-session evaluation.
List<Json> normalizeRoleplayTaskResults(List<Json> raw) => [
  for (final item in raw)
    if (item['completed'] == true &&
        (item['quote']?.toString().trim().isEmpty ?? true) &&
        _negativeRoleplayFeedbackPattern.hasMatch(
          item['feedbackVi']?.toString().trim() ?? '',
        ))
      <String, dynamic>{...item, 'completed': false}
    else
      item,
];

class _RoleplayTaskResultRow extends StatelessWidget {
  const _RoleplayTaskResultRow({required this.item});

  final Json item;

  @override
  Widget build(BuildContext context) {
    final completed = item['completed'] == true;
    final titleVi = item['titleVi']?.toString() ?? '';
    final titleEn = item['titleEn']?.toString() ?? '';
    final quote = item['quote']?.toString().trim() ?? '';
    final feedbackVi = item['feedbackVi']?.toString().trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          completed
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 22,
          color: completed ? AppColors.primary600 : AppColors.grey500,
        ),
        AppSpacing.gapW10,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (titleVi.isNotEmpty)
                Text(
                  titleVi,
                  style: designText(
                    15,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.35,
                  ),
                ),
              if (titleEn.isNotEmpty) ...[
                AppSpacing.gapH2,
                Text(
                  titleEn,
                  style: designText(
                    13,
                    color: AppColors.grey700,
                    height: 1.35,
                  ),
                ),
              ],
              if (quote.isNotEmpty) ...[
                AppSpacing.gapH6,
                Container(
                  padding: AppSpacing.pillPadding,
                  decoration: const BoxDecoration(
                    color: AppColors.primary25,
                    borderRadius: AppRadius.tagRadius,
                  ),
                  child: Text(
                    '“$quote”',
                    style: designText(
                      13.5,
                      weight: FontWeight.w500,
                      color: AppColors.primary700,
                    ),
                  ),
                ),
              ],
              if (feedbackVi.isNotEmpty) ...[
                AppSpacing.gapH4,
                Text(
                  feedbackVi,
                  style: designText(
                    13.5,
                    color: AppColors.grey800,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
