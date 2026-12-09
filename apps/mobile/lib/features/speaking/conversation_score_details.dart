import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'assessment_details.dart';
import 'speaking_content_feedback.dart';
import 'speaking_repository.dart' show speakingItems;
import 'speaking_review_widgets.dart';

class ConversationScoreDetails extends StatelessWidget {
  const ConversationScoreDetails({
    super.key,
    required this.pronunciation,
    required this.content,
    this.includeCompleteness = false,
    this.insufficientContentMessage,
  });

  final Json? pronunciation;
  final Json? content;
  final bool includeCompleteness;
  final String? insufficientContentMessage;

  @override
  Widget build(BuildContext context) {
    final content = this.content;
    final status = content?['status'];
    final hasContentScore = status == 'succeeded';
    final strengths = (content?['strengths'] as List? ?? [])
        .map((item) => item.toString())
        .toList();
    final improvements = speakingItems(content?['improvements']);

    return SpeakingReviewExpansionTile(
      title: context.tr('speaking.voice.scoreDetailsTitle'),
      icon: Icons.bar_chart_rounded,
      initiallyExpanded: pronunciation == null && !hasContentScore,
      children: [
        if (pronunciation != null)
          _ScoreGroup(
            title: context.tr('speaking.scoreSummary.pronunciation'),
            scores: pronunciation!,
            criteria: {
              'accuracy': context.tr('speaking.assessment.accuracy'),
              'fluency': context.tr('speaking.assessment.fluency'),
              if (includeCompleteness)
                'completeness': context.tr('speaking.assessment.completeness'),
              'prosody': context.tr('speaking.assessment.prosody'),
            },
          ),
        if (content != null) ...[
          if (pronunciation != null) AppSpacing.gapH8,
          _ScoreGroup(
            title: context.tr('speaking.assessment.contentSpeakingTitle'),
            scores: content,
            criteria: {
              'vocabulary': context.tr('speaking.assessment.vocabulary'),
              'grammar': context.tr('speaking.assessment.grammar'),
              'topic': context.tr('speaking.assessment.topicRelevance'),
            },
            message: hasContentScore
                ? null
                : switch (status) {
                    'insufficient_data' =>
                      insufficientContentMessage ??
                      context.tr('speaking.assessment.insufficientContentHint'),
                    'processing' => context.tr(
                      'speaking.assessment.evaluatingContent',
                    ),
                    _ => context.tr('speaking.assessment.contentUnavailable'),
                  },
          ),
        ],
        if (hasContentScore &&
            (strengths.isNotEmpty || improvements.isNotEmpty))
          Padding(
            padding: AppSpacing.top8,
            child: SpeakingContentFeedback(
              strengths: strengths,
              improvements: improvements,
            ),
          ),
      ],
    );
  }
}

class _ScoreGroup extends StatelessWidget {
  const _ScoreGroup({
    required this.title,
    required this.scores,
    required this.criteria,
    this.message,
  });

  final String title;
  final Json scores;
  final Map<String, String> criteria;
  final String? message;

  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.all12,
    decoration: const BoxDecoration(
      color: AppColors.grey25,
      borderRadius: AppRadius.cardSm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(title, style: designHeading(15)),
        if (message case final text?)
          Text(text, style: designText(13, color: AppColors.grey800))
        else
          for (final entry in criteria.entries)
            _CriterionScore(
              label: entry.value,
              value: assessmentScore(scores[entry.key]),
            ),
      ],
    ),
  );
}

class _CriterionScore extends StatelessWidget {
  const _CriterionScore({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final score = value;
    final color = scoreColor(score);
    final scoreLabel = score?.toStringAsFixed(1);
    return Semantics(
      excludeSemantics: true,
      label:
          '$label, ${scoreLabel == null ? context.tr('speaking.assessment.noData') : context.tr('speaking.wordSheet.scoreOutOf100', args: <String, Object?>{'score': scoreLabel})}',
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                Text(label, style: designText(13, weight: FontWeight.w500)),
                LinearProgressIndicator(
                  value: (score ?? 0) / 100,
                  borderRadius: AppRadius.xxsRadius,
                  minHeight: 4,
                  color: color,
                  backgroundColor: AppColors.grey100,
                ),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 52),
            padding: AppSpacing.symmetric(
              horizontal: AppSpacing.s6,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: scoreLabel == null
                  ? AppColors.grey100
                  : color.withValues(alpha: .09),
              borderRadius: AppRadius.tagRadius,
            ),
            child: Text(
              scoreLabel ?? '—',
              textAlign: TextAlign.center,
              style: designText(
                13,
                weight: FontWeight.w600,
                color: score == null
                    ? AppColors.grey800
                    : score >= 60 && score < 80
                    ? AppColors.amber880
                    : color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
