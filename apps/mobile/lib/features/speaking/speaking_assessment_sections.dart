part of 'speaking_assessment.dart';

extension _SpeakingAssessmentWordSheet on _SpeakingAssessmentState {
  void showWord(Json word, int index, {bool allowMissingBreak = true}) {
    final issues = speakingWordIssues(
      word,
      allowMissingBreak: allowMissingBreak,
    );
    final config = result['assessmentConfig'];
    final isIpa = config is Map && config['phonemeAlphabet'] == 'IPA';
    final offset = word['offsetMs'], duration = word['durationMs'];
    final maxMs = ((result['durationSeconds'] as num? ?? 30) * 1000) + 100;
    final canPlay =
        widget.audioPath != null &&
        offset is num &&
        duration is num &&
        offset.isFinite &&
        duration.isFinite &&
        offset >= 0 &&
        duration > 0 &&
        offset + duration <= maxMs;
    final localAudio = audioKey.currentState;
    showCompactWordSheet(
      context,
      word: word,
      issues: issues,
      isIpa: isIpa,
      inlineDetails: widget.inlineDetails,
      useSharedScoreLayout: widget.useSharedScoreLayout,
      canPlayLocal: canPlay,
      onSample: widget.onSample,
      onWordAudio: widget.onWordAudio,
      onSheetClosed: widget.onSheetClosed,
      onPlayLocalSegment: localAudio == null
          ? null
          : (num start, num length) =>
                localAudio.playSegment(start.toDouble(), length.toDouble()),
      onStopLocalSegment: localAudio?.stopSegment,
    );
  }
}

class SpeakingContentAssessment extends StatelessWidget {
  const SpeakingContentAssessment({
    super.key,
    required this.data,
    this.showOverall = true,
    this.circularHeading = false,
  });
  final Json data;
  final bool showOverall;
  final bool circularHeading;
  @override
  Widget build(BuildContext context) {
    final status = data['status'];
    return LearningCard(
      gap: showOverall ? 16 : 8,
      children: [
        if (circularHeading)
          AssessmentCircleHeading(
            title: context.tr('speaking.assessment.contentTitle'),
            value: data['overall'],
            circleKey: 'content-score-circle',
          )
        else
          learningHeading(
            context.tr('speaking.assessment.contentSpeakingTitle'),
            size: 20,
          ),
        if (status != 'succeeded')
          learningBody(
            status == 'insufficient_data'
                ? context.tr('speaking.assessment.insufficientContentHint')
                : status == 'processing'
                ? context.tr('speaking.assessment.evaluatingContent')
                : context.tr('speaking.assessment.contentUnavailable'),
          )
        else ...[
          if (showOverall && !circularHeading)
            Text(
              context.tr(
                'speaking.assessment.contentScoreLine',
                args: <String, Object?>{
                  'score': assessmentScoreText(data['overall']),
                },
              ),
              style: designHeading(20),
            ),
          for (final entry in {
            'vocabulary': context.tr('speaking.assessment.vocabulary'),
            'grammar': context.tr('speaking.assessment.grammar'),
            'topic': context.tr('speaking.assessment.topicRelevance'),
          }.entries)
            Padding(
              padding: AppSpacing.symmetric(
                vertical: showOverall ? AppSpacing.sm : AppSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(entry.value)),
                      Text(assessmentScoreText(data[entry.key])),
                    ],
                  ),
                  AppSpacing.gapH8,
                  LinearProgressIndicator(
                    value: (assessmentScore(data[entry.key]) ?? 0) / 100,
                    minHeight: 6,
                    color: scoreColor(assessmentScore(data[entry.key])),
                    backgroundColor: AppColors.grey50,
                  ),
                ],
              ),
            ),
          if ((data['strengths'] as List? ?? []).isNotEmpty ||
              (data['improvements'] as List? ?? []).isNotEmpty)
            SpeakingContentFeedback(
              strengths: (data['strengths'] as List? ?? [])
                  .map((item) => item.toString())
                  .toList(),
              improvements: speakingItems(data['improvements']),
            ),
        ],
      ],
    );
  }
}

