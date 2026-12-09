import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../learning/learning_widgets.dart';
import 'speaking_repository.dart';
import 'assessment_details.dart';
import 'speaking_result_audio.dart';
import 'assessment_annotation.dart';
import 'assessment_circle_heading.dart';
import 'conversation_score_details.dart';
import 'conversation_score_summary.dart';
import 'speaking_content_feedback.dart';
import 'speaking_review_widgets.dart';
import 'speaking_word_sound_sheet.dart';

part 'speaking_assessment_sections.dart';

class SpeakingAssessment extends StatefulWidget {
  const SpeakingAssessment({
    super.key,
    required this.result,
    this.referenceText,
    this.audioPath,
    this.isCurrent,
    this.detailsOnly = false,
    this.showDetails = true,
    this.showContent = true,
    this.inlineDetails = false,
    this.useSharedScoreLayout = false,
    this.contentAction,
    this.onSample,
    this.onWordAudio,
    this.onSheetClosed,
  });
  final Json result;
  final String? referenceText;
  final String? audioPath;
  final bool Function()? isCurrent;
  final bool detailsOnly;
  final bool showDetails;
  final bool showContent;
  final bool inlineDetails;
  final bool useSharedScoreLayout;
  final Widget? contentAction;
  final Future<void> Function(String)? onSample;
  final Future<void> Function(num, num)? onWordAudio;
  final Future<void> Function()? onSheetClosed;
  @override
  State<SpeakingAssessment> createState() => _SpeakingAssessmentState();
}

class _SpeakingAssessmentState extends State<SpeakingAssessment> {
  Json get result => widget.result;
  bool get isTopic =>
      result['mode'] == 'TOPIC' || result['mode'] == 'PICTURE_DESCRIPTION';
  bool get compactAnnotations =>
      widget.inlineDetails || widget.useSharedScoreLayout;
  final audioKey = GlobalKey<SpeakingResultAudioState>();

  double? score(String key) {
    final value = result[key];
    return assessmentScore(value);
  }

  @override
  Widget build(BuildContext context) {
    final weighted =
        result.containsKey('overall') && result['scoringPolicy'] is Map;
    final overall = score(weighted ? 'overall' : 'pronunciation');
    final feedback = (result['feedbackVi']?.toString() ?? '').replaceAll(
      RegExp(r'\bAzure\b', caseSensitive: false),
      'lingoRoad',
    );
    final words = speakingItems(result['words']);
    if (widget.detailsOnly) return referenceCard(words, feedback);
    final flagged = words
        .where(
          (word) => [
            'Omission',
            'Insertion',
            'Mispronunciation',
          ].contains(word['errorType']),
        )
        .length;
    if (widget.useSharedScoreLayout) {
      return sharedScoreLayout(overall, weighted, flagged, words, feedback);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('speaking-summary'),
          padding: AppSpacing.allMd,
          decoration: const BoxDecoration(
            color: AppColors.primary25,
            borderRadius: AppRadius.cardRadius,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (weighted)
                      InkWell(
                        key: const Key('speakingScorePolicy'),
                        onTap: showScoringPolicy,
                        borderRadius: AppRadius.tagRadius,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr(
                                    'speaking.assessment.overallTitle',
                                  ),
                                  style: designHeading(18),
                                ),
                              ),
                              AppSpacing.gapW4,
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.primary700,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Text(
                        context.tr(
                          'speaking.assessment.pronunciationResultTitle',
                        ),
                        style: designHeading(18),
                      ),
                    AppSpacing.gapH12,
                    Container(
                      padding: AppSpacing.chipSmPadding,
                      decoration: BoxDecoration(
                        color: flagged > 0
                            ? AppColors.warning0
                            : AppColors.primary100,
                        borderRadius: AppRadius.tagRadius,
                      ),
                      child: Text(
                        context.tr(
                          'speaking.assessment.wordsNeedPractice',
                          args: <String, Object?>{'count': flagged},
                        ),
                        style: designText(
                          13,
                          weight: FontWeight.w600,
                          color: flagged > 0
                              ? AppColors.warning300
                              : AppColors.primary700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapW16,
              SizedBox(
                key: const Key('speaking-summary-circle'),
                width: 92,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: (overall ?? 0) / 100,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        color: scoreColor(overall),
                        backgroundColor: AppColors.primary100,
                      ),
                    ),
                    Padding(
                      padding: AppSpacing.all12,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              overall?.toStringAsFixed(1) ?? '—',
                              style: designHeading(
                                28,
                                color: scoreColor(overall),
                              ),
                            ),
                            Text(
                              '/ 100',
                              style: designText(
                                12,
                                color: AppColors.primary700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AppSpacing.gapH16,
        Container(
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.subtle,
          ),
          child: Column(
            children: [
              for (final entry
                  in {
                    'accuracy': context.tr('speaking.assessment.accuracy'),
                    'fluency': context.tr('speaking.assessment.fluency'),
                    'completeness': context.tr(
                      'speaking.assessment.completeness',
                    ),
                    'prosody': context.tr('speaking.assessment.prosody'),
                  }.entries.where(
                    (entry) => !isTopic || entry.key != 'completeness',
                  ))
                Container(
                  key: ValueKey('speaking-score-${entry.key}'),
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: AppSpacing.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 28),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.value,
                                style: designText(14, color: AppColors.grey800),
                              ),
                            ),
                            AppSpacing.gapW12,
                            Expanded(
                              child: Text(
                                assessmentScoreText(result[entry.key]),
                                key: ValueKey(
                                  'speaking-score-value-${entry.key}',
                                ),
                                textAlign: TextAlign.right,
                                style: score(entry.key) == null
                                    ? designText(12, color: AppColors.grey800)
                                    : designHeading(
                                        18,
                                        color: scoreColor(score(entry.key)),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapH8,
                      ClipRRect(
                        borderRadius: AppRadius.xxsRadius,
                        child: LinearProgressIndicator(
                          key: ValueKey('speaking-score-bar-${entry.key}'),
                          value: (score(entry.key) ?? 0) / 100,
                          minHeight: 6,
                          color: scoreColor(score(entry.key)),
                          backgroundColor: AppColors.grey50,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        AppSpacing.gapH12,
        if (result['assessmentCompleteness'] == 'partial') ...[
          Text(
            context.tr('speaking.assessment.partial'),
            style: designText(
              14,
              weight: FontWeight.w600,
              color: AppColors.warning300,
            ),
          ),
          AppSpacing.gapH12,
        ],
        if (result['schemaVersion'] != 2 && result['schemaVersion'] != 3) ...[
          Text(
            context.tr('speaking.assessment.legacyVersion'),
            style: designText(12, color: AppColors.grey800),
          ),
          AppSpacing.gapH12,
        ],
        if (widget.audioPath != null) ...[
          resultAudio(),
          AppSpacing.gapH16,
        ],
        if (isTopic && widget.showContent) ...[
          SpeakingContentAssessment(
            data: result['content'] is Map
                ? Map<String, dynamic>.from(result['content'] as Map)
                : {},
          ),
          if (widget.contentAction != null) widget.contentAction!,
          AppSpacing.gapH16,
        ],
        if (widget.showDetails) referenceCard(words, feedback),
      ],
    );
  }

  Widget sharedScoreLayout(
    double? overall,
    bool weighted,
    int flagged,
    List<Json> words,
    String feedback,
  ) {
    final rawContent = result['content'];
    final content = isTopic && widget.showContent
        ? (rawContent is Map ? Json.from(rawContent) : <String, dynamic>{})
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SpeakingScoreSummary(
          score: overall,
          title: context.tr('speaking.assessment.pronunciationTitle'),
          scoreLabel: weighted
              ? context.tr('speaking.assessment.overallPronunciationLabel')
              : context.tr('speaking.assessment.pronunciationTitle'),
          description: flagged > 0
              ? context.tr(
                  'speaking.assessment.wordsNeedPractice',
                  args: <String, Object?>{'count': flagged},
                )
              : null,
          showDecimal: true,
          metrics: [
            if (content != null)
              (
                title: context.tr('speaking.assessment.contentTitle'),
                value: content['status'] == 'succeeded'
                    ? assessmentScore(content['overall'])
                    : null,
              ),
          ],
          partial: result['assessmentCompleteness'] == 'partial',
          onScoringPolicy: weighted ? showScoringPolicy : null,
        ),
        ConversationScoreDetails(
          pronunciation: result,
          content: content,
          includeCompleteness: !isTopic,
          insufficientContentMessage: context.tr(
            'speaking.assessment.insufficientContentHint',
          ),
        ),
        if (content != null && widget.contentAction != null)
          widget.contentAction!,
        if (result['schemaVersion'] != 2 && result['schemaVersion'] != 3)
          Text(
            context.tr('speaking.assessment.legacyVersion'),
            style: designText(12, color: AppColors.grey800),
          ),
        if (widget.audioPath != null) resultAudio(),
        if (widget.showDetails) referenceCard(words, feedback),
      ],
    );
  }

  Widget resultAudio() => SpeakingResultAudio(
    key: audioKey,
    path: widget.audioPath!,
    isCurrent: widget.isCurrent,
    durationSeconds: (result['durationSeconds'] as num?)?.toDouble(),
  );

  void showScoringPolicy() => showSpeakingScoringPolicyDialog(
    context,
    isTopic: isTopic,
    policy: result['scoringPolicy'] as Map,
  );

  Widget wordChip(Json word, int index) {
    final error = word['errorType']?.toString() ?? 'None';
    final needsPractice = [
      'Omission',
      'Insertion',
      'Mispronunciation',
    ].contains(error);
    final background = needsPractice ? AppColors.warning0 : AppColors.primary25;
    final foreground = needsPractice
        ? AppColors.warning300
        : AppColors.primary700;
    final value = word['accuracy'];
    final detail = switch (error) {
      'Omission' => context.tr('speaking.assessment.omission'),
      'Insertion' => context.tr('speaking.assessment.insertion'),
      _ => assessmentScoreText(value),
    };
    return InkWell(
      key: ValueKey('speaking-word-$index'),
      onTap: () => showWord(word, index),
      borderRadius: AppRadius.cardSm,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: AppSpacing.tilePadding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.cardSm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (needsPractice) ...[
              Icon(Icons.info_outline_rounded, size: 16, color: foreground),
              AppSpacing.gapW6,
            ],
            Flexible(
              child: Text(
                '${word['word']}',
                style: designText(
                  15,
                  weight: FontWeight.w500,
                  color: foreground,
                ),
              ),
            ),
            AppSpacing.gapW8,
            Text(
              detail,
              style: designText(
                13,
                weight: FontWeight.w600,
                color: assessmentScore(value) == null
                    ? foreground
                    : scoreColor(assessmentScore(value)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget referenceCard(List<Json> words, String feedback) {
    final monotone = words.any(
      (word) => speakingWordIssues(word).contains('Monotone'),
    );
    final reference =
        (isTopic
                ? (result['transcript']?.toString().isNotEmpty == true
                      ? result['transcript']
                      : widget.referenceText ?? '')
                : result['referenceText'] ?? widget.referenceText ?? '')
            .toString();
    final transcript = result['transcript']?.toString() ?? '';
    String normalized(String text) => RegExp(
      r"[\p{L}\p{N}]+(?:['’][\p{L}\p{N}]+)*",
      unicode: true,
    ).allMatches(text.toLowerCase()).map((match) => match.group(0)).join(' ');
    final showTranscript =
        transcript.isNotEmpty &&
        normalized(transcript) != normalized(reference);
    final tokens = assessmentReferenceTokens(reference, words);
    final missingBreakEligible = missingBreakEligibleWords(tokens);
    final annotatedText = reference.isEmpty
        ? Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < words.length; i++) wordChip(words[i], i),
            ],
          )
        : LayoutBuilder(
            builder: (context, bounds) => Text.rich(
              TextSpan(
                children: [
                  for (final token in tokens)
                    if (token.wordIndex == null)
                      TextSpan(text: token.text)
                    else
                      WidgetSpan(
                        alignment: compactAnnotations
                            ? PlaceholderAlignment.baseline
                            : PlaceholderAlignment.middle,
                        baseline: TextBaseline.alphabetic,
                        child: referenceWord(
                          token,
                          words[token.wordIndex!],
                          bounds.maxWidth,
                          allowMissingBreak: missingBreakEligible.contains(
                            token.wordIndex!,
                          ),
                        ),
                      ),
                ],
              ),
              style: compactAnnotations
                  ? designHeading(20)
                  : designText(18, height: 1.6),
            ),
          );
    final title = isTopic
        ? context.tr('speaking.assessment.speakingDetailsTitle')
        : context.tr('speaking.assessment.readingDetailsTitle');
    final recognizedText = Text(transcript, style: designText(16, height: 1.5));
    if (widget.useSharedScoreLayout) {
      return SpeakingReviewCard(
        title: title,
        annotation: AssessmentAnnotation(
          reading: !isTopic,
          compact: true,
          showMonotone: monotone,
        ),
        children: [
          Container(
            padding: AppSpacing.all12,
            decoration: speakingReviewSpeechDecoration,
            child: annotatedText,
          ),
          if (showTranscript) ...[
            AppSpacing.gapH8,
            SpeakingReviewExpansionTile(
              key: const Key('speakingTranscript'),
              title: context.tr('speaking.assessment.viewTranscript'),
              icon: Icons.short_text_rounded,
              children: [
                Container(
                  padding: AppSpacing.all12,
                  decoration: speakingReviewSpeechDecoration,
                  child: recognizedText,
                ),
              ],
            ),
          ],
        ],
      );
    }
    final hasProsody = words.any(
      (word) =>
          word['prosody'] is Map &&
          (word['prosody'] as Map).values.any((value) => value != null),
    );
    final children = <Widget>[
      if (!widget.inlineDetails) ...[
        Text(title, style: designHeading(18)),
        AssessmentAnnotation(reading: !isTopic),
      ],
      if (!hasProsody && !widget.inlineDetails)
        Text(
          context.tr('speaking.assessment.prosodyNoData'),
          style: designText(12, color: AppColors.grey800),
        ),
      annotatedText,
      if (!widget.inlineDetails)
        Text(
          context.tr('speaking.assessment.tapWordHint'),
          style: designText(12, color: AppColors.grey800),
        ),
      if (monotone)
        Text(
          compactAnnotations
              ? context.tr('speaking.assessment.monotoneApprox')
              : context.tr('speaking.assessment.monotoneTilde'),
          style: designText(12, color: AppColors.violet500),
        ),
      if (showTranscript)
        ExpansionTile(
          key: const Key('speakingTranscript'),
          tilePadding: AppSpacing.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text(
            context.tr('speaking.assessment.viewTranscript'),
            style: designText(14, color: AppColors.grey800),
          ),
          children: [
            Align(alignment: Alignment.centerLeft, child: recognizedText),
          ],
        ),
      if (feedback.isNotEmpty && !widget.inlineDetails)
        Container(
          padding: AppSpacing.all12,
          decoration: const BoxDecoration(
            color: AppColors.grey25,
            borderRadius: AppRadius.cardSm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lightbulb_outline_rounded,
                color: AppColors.primary700,
                size: 20,
              ),
              AppSpacing.gapW8,
              Expanded(
                child: Text(
                  feedback,
                  style: designText(14, height: 1.5, color: AppColors.grey800),
                ),
              ),
            ],
          ),
        ),
    ];
    if (widget.inlineDetails) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return LearningCard(gap: 12, children: children);
  }

  Widget referenceWord(
    AssessmentToken token,
    Json word,
    double maxWidth, {
    bool allowMissingBreak = true,
  }) {
    final issues = speakingWordIssues(
      word,
      allowMissingBreak: allowMissingBreak,
    ).difference({'Monotone'});
    final omission = issues.contains('Omission');
    final insertion = issues.contains('Insertion');
    final marked = issues.intersection({
      'Mispronunciation',
      'Omission',
      'Insertion',
    }).isNotEmpty;
    final color = insertion
        ? AppColors.error200
        : omission
        ? AppColors.grey800
        : AppColors.warning300;
    final breakIssues = issues.intersection({
      'UnexpectedBreak',
      'MissingBreak',
    });
    return Semantics(
      label:
          '${token.text} ${issues.map((issue) => speakingIssueLabels[issue]).join(', ')}',
      child: InkWell(
        key: ValueKey('speaking-reference-${token.wordIndex}'),
        onTap: () => showWord(
          word,
          token.wordIndex!,
          allowMissingBreak: allowMissingBreak,
        ),
        borderRadius: AppRadius.xxsRadius,
        child: Container(
          constraints: BoxConstraints(minHeight: 48, maxWidth: maxWidth),
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.xxs,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: marked
                ? (insertion
                      ? AppColors.error0
                      : omission
                      ? AppColors.grey50
                      : AppColors.warning0)
                : AppColors.transparent,
            borderRadius: AppRadius.xxsRadius,
          ),
          child: Text.rich(
            TextSpan(
              children: [
                if (breakIssues.contains('UnexpectedBreak'))
                  TextSpan(
                    text: compactAnnotations ? '| ' : '│ ',
                    style: designText(18, color: AppColors.amber700),
                  ),
                if (breakIssues.contains('MissingBreak'))
                  TextSpan(
                    text: compactAnnotations ? '~ ' : '⌁ ',
                    style: designText(
                      18,
                      color: compactAnnotations
                          ? AppColors.primary700
                          : AppColors.violet500,
                    ),
                  ),
                TextSpan(
                  text: token.text,
                  style:
                      (compactAnnotations
                              ? designHeading(
                                  20,
                                  color: marked ? color : AppColors.grey900,
                                )
                              : designText(
                                  18,
                                  color: marked ? color : AppColors.grey900,
                                ))
                          .copyWith(
                            decoration: insertion
                                ? TextDecoration.lineThrough
                                : omission
                                ? TextDecoration.underline
                                : null,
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
