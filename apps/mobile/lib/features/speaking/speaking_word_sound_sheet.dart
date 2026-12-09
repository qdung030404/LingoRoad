import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'assessment_details.dart';
import 'speaking_repository.dart';
part 'speaking_word_sound_widgets.dart';

void showSpeakingScoringPolicyDialog(
  BuildContext context, {
  required bool isTopic,
  required Map policy,
}) {
  final weights = policy['weights'] as Map? ?? {};
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr('speaking.scoringPolicy.title')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isTopic
                  ? context.tr('speaking.scoringPolicy.topicDescription')
                  : context.tr('speaking.scoringPolicy.sentenceDescription'),
            ),
            AppSpacing.gapH16,
            for (final entry
                in {
                  'accuracy': context.tr('speaking.assessment.accuracy'),
                  'fluency': context.tr('speaking.assessment.fluency'),
                  'prosody': context.tr('speaking.assessment.prosody'),
                  'completeness': context.tr(
                    'speaking.assessment.completeness',
                  ),
                }.entries.where(
                  (entry) => !isTopic || entry.key != 'completeness',
                ))
              Padding(
                padding: AppSpacing.symmetric(vertical: AppSpacing.s6),
                child: Row(
                  children: [
                    Expanded(child: Text(entry.value)),
                    AppSpacing.gapW12,
                    Text(
                      '${isTopic ? ((weights[entry.key] as num? ?? 0) / 90 * 100).toStringAsFixed(1) : weights[entry.key]}%',
                    ),
                  ],
                ),
              ),
            AppSpacing.gapH12,
            Text(
              isTopic
                  ? context.tr('speaking.scoringPolicy.topicReady')
                  : context.tr('speaking.scoringPolicy.sentenceReady'),
            ),
          ],
        ),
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

void showCompactWordSheet(
  BuildContext context, {
  required Json word,
  required Set<String> issues,
  required bool isIpa,
  required bool inlineDetails,
  required bool useSharedScoreLayout,
  required bool canPlayLocal,
  Future<void> Function(String)? onSample,
  Future<void> Function(num, num)? onWordAudio,
  Future<void> Function()? onSheetClosed,
  Future<void> Function(num, num)? onPlayLocalSegment,
  Future<void> Function()? onStopLocalSegment,
}) {
  final offset = word['offsetMs'], duration = word['durationMs'];
  final wordText = word['word']?.toString() ?? '';
  final phonemes = speakingItems(word['phonemes']);
  final syllables = speakingItems(word['syllables']);
  final issueText = issues
      .where(
        (issue) => !const {
          'UnexpectedBreak',
          'MissingBreak',
          'Monotone',
        }.contains(issue),
      )
      .map((issue) => speakingIssueLabels[issue])
      .join(' · ');
  final wordScore = assessmentScore(word['accuracy']);
  final ipa = isIpa ? phonemes.map((p) => p['phoneme'] ?? '').join() : '';
  final learner = onWordAudio ?? onPlayLocalSegment;
  final wordStart = offset is num && offset.isFinite && offset >= 0
      ? offset
      : null;
  final wordLength = duration is num && duration.isFinite && duration > 0
      ? duration
      : null;
  final canPlayWord =
      learner != null &&
      wordStart != null &&
      wordLength != null &&
      (onWordAudio != null || canPlayLocal);
  final showPlayback = inlineDetails || learner != null || onSample != null;
  final playbackStyle = designText(14, weight: FontWeight.w500);
  final learnerButton = OutlinedButton.icon(
    onPressed: canPlayWord ? () => learner(wordStart, wordLength) : null,
    icon: const FigmaAsset('conversation-review-play.svg', size: 20),
    label: Text(context.tr('speaking.wordSheet.yourVoice')),
    style: OutlinedButton.styleFrom(
      textStyle: playbackStyle,
      minimumSize: const Size(0, 40),
      padding: AppSpacing.horizontalSm,
      side: AppBorders.subtleSide,
    ),
  );
  final sampleButton = FilledButton.icon(
    onPressed: onSample == null ? null : () => onSample(wordText),
    icon: const FigmaAsset('conversation-review-sample.svg', size: 20),
    label: Text(context.tr('speaking.wordSheet.listenSample')),
    style: FilledButton.styleFrom(
      textStyle: playbackStyle,
      backgroundColor: AppColors.grey900,
      foregroundColor: AppColors.white,
      minimumSize: const Size(0, 40),
      padding: AppSpacing.horizontalSm,
    ),
  );
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.transparent,
    barrierColor: AppColors.grey900.withValues(alpha: 0.4),
    builder: (context) => SafeArea(
      top: false,
      child: Container(
        margin: AppSpacing.allSm,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: Material(
          color: AppColors.grey5,
          borderRadius: AppRadius.dialogRadius,
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: AppSpacing.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: context.tr('speaking.wordSheet.closeDetails'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        wordText,
                        style: designText(
                          28,
                          weight: FontWeight.w500,
                          height: 1,
                        ),
                      ),
                    ),
                    AppSpacing.gapW8,
                    Text(
                      wordScore?.toStringAsFixed(1) ?? '—',
                      style: designText(
                        28,
                        weight: FontWeight.w500,
                        height: 1,
                        color: wordScore != null && wordScore >= 80
                            ? AppColors.primary600
                            : scoreColor(wordScore),
                      ),
                    ),
                  ],
                ),
                if (ipa.isNotEmpty)
                  Text(
                    context.tr(
                      'speaking.wordSheet.ipaUs',
                      args: <String, Object?>{'ipa': ipa},
                    ),
                    style: designText(14, color: AppColors.grey800),
                  ),
                if (!isIpa && phonemes.isNotEmpty)
                  Text(
                    context.tr('speaking.wordSheet.legacySapi'),
                    style: designText(12, color: AppColors.grey800),
                  ),
                if (issueText.isNotEmpty)
                  Text(
                    issueText,
                    style: designText(13, color: AppColors.grey800),
                  ),
                if (showPlayback) ...[
                  AppSpacing.gapH18,
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final canFit =
                          constraints.maxWidth >= 280 &&
                          MediaQuery.textScalerOf(context).scale(14) <= 18;
                      if (canFit && onSample != null) {
                        return Row(
                          children: [
                            Expanded(child: sampleButton),
                            AppSpacing.gapW8,
                            Expanded(child: learnerButton),
                          ],
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (onSample != null) sampleButton,
                          learnerButton,
                        ],
                      );
                    },
                  ),
                  if (!canPlayWord)
                    Padding(
                      padding: AppSpacing.top4,
                      child: Text(
                        learner == null
                            ? context.tr('speaking.wordSheet.noAudioInSession')
                            : context.tr('speaking.wordSheet.noWordTimestamp'),
                        style: designText(12, color: AppColors.grey800),
                      ),
                    ),
                ],
                _ConversationWordSounds(
                  word: word,
                  syllables: syllables,
                  phonemes: phonemes,
                  issues: issues,
                  isIpa: isIpa,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ).whenComplete(() async {
    await onSheetClosed?.call();
    await onStopLocalSegment?.call();
  });
}

void showLegacyWordSheet(
  BuildContext context, {
  required Json word,
  required Set<String> issues,
  required bool isIpa,
  required bool canPlay,
  Future<void> Function(double, double)? onPlaySegment,
  Future<void> Function(String)? onSample,
}) => showCompactWordSheet(
  context,
  word: word,
  issues: issues,
  isIpa: isIpa,
  inlineDetails: false,
  useSharedScoreLayout: false,
  canPlayLocal: canPlay,
  onSample: onSample,
  onPlayLocalSegment: onPlaySegment == null
      ? null
      : (start, length) => onPlaySegment(start.toDouble(), length.toDouble()),
);
