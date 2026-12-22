import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'speaking_controller.dart';
import 'speaking_assessment.dart';
import 'speaking_repository.dart';
import '../../shared/figma_widgets.dart';
import 'assessment_annotation.dart';
import 'conversation_score_details.dart';
import 'conversation_score_summary.dart';
import 'conversation_review_audio.dart';
import 'conversation_recording_store.dart';
import 'assessment_details.dart';
import 'speaking_review_widgets.dart';
part 'conversation_answer_assessment.dart';

class ConversationAssessment extends StatefulWidget {
  const ConversationAssessment({
    super.key,
    required this.controller,
    required this.conversation,
    this.audioPath,
    this.audioSegments = const [],
    this.onAudioConsumed,
    this.reviewRecording,
    this.autoStart = false,
    this.fullPage = false,
    this.resultHeader,
    this.resultFooter,
    this.onAssessmentUpdated,
  });
  final SpeakingController controller;
  final Json conversation;
  final String? audioPath;
  final List<Json> audioSegments;
  final Future<void> Function()? onAudioConsumed;
  final Future<ConversationRecording?>? reviewRecording;
  final bool autoStart;
  final bool fullPage;
  final Widget? resultHeader, resultFooter;
  final ValueChanged<Json>? onAssessmentUpdated;
  @override
  State<ConversationAssessment> createState() => _ConversationAssessmentState();
}

class _ConversationAssessmentState extends State<ConversationAssessment> {
  late Json row = widget.conversation;
  late final reviewAudio = ConversationReviewAudio(
    () => mounted && widget.controller.active,
    fetchSample: (text) => widget.controller.repository.conversationSample(
      widget.conversation['id'] as String,
      text,
    ),
  );
  List<Json> segments = const [];
  late final Future<void> recording;
  ConversationRecording? retryRecording;
  bool busy = false;
  bool refreshing = false;
  String? error;
  Timer? poll;
  Timer? identityWatch;
  int nextPollSeconds = 2;
  bool get processing => row['assessmentStatus'] == 'PROCESSING';
  bool get unassessed =>
      row['assessmentStatus'] == null ||
      row['assessmentStatus'] == 'UNASSESSED';
  @override
  void initState() {
    super.initState();
    recording =
        widget.reviewRecording?.then((capture) {
          if (capture == null || !mounted || !widget.controller.active) return;
          setState(() {
            retryRecording = capture;
            segments = capture.segments;
            reviewAudio.setRecording(capture.wav);
          });
        }) ??
        Future.value();
    identityWatch = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!widget.controller.active) {
        poll?.cancel();
        identityWatch?.cancel();
        reviewAudio.dispose();
        if (mounted) setState(() => row = {});
      }
    });
    if (processing) schedulePoll();
    if (widget.autoStart && unassessed) unawaited(assess());
  }

  void schedulePoll() {
    poll?.cancel();
    poll = Timer(
      Duration(seconds: nextPollSeconds),
      () => unawaited(refresh()),
    );
  }

  Future<void> refresh() async {
    if (!mounted || !widget.controller.active || refreshing) return;
    poll?.cancel();
    var shouldPoll = false;
    setState(() => refreshing = true);
    try {
      final updated = await widget.controller.repository.conversationSummary(
        row['id'] as String,
      );
      if (!mounted || !widget.controller.active) return;
      setState(() {
        row = updated;
        error = null;
      });
      widget.onAssessmentUpdated?.call(updated);
      nextPollSeconds = 2;
      shouldPoll = processing;
      if (!processing && row['assessment'] != null) {
        await recording;
        await widget.onAudioConsumed?.call();
      }
    } catch (failure) {
      if (mounted && widget.controller.active) {
        setState(
          () => error = AppLocalizations.current.tr(
            'speaking.conversation.loadResultError',
          ),
        );
        final status = failure is ApiFailure ? failure.status : null;
        shouldPoll =
            processing &&
            (status == null || status == 408 || status == 429 || status >= 500);
        nextPollSeconds = (nextPollSeconds * 2).clamp(2, 30);
      }
    } finally {
      if (mounted) {
        setState(() => refreshing = false);
        if (shouldPoll && widget.controller.active) schedulePoll();
      }
    }
  }

  Future<void> assess() async {
    if (busy || !widget.controller.active) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      // Recover a lost upload ACK before attempting another request.
      final current = await widget.controller.repository.conversationSummary(
        row['id'] as String,
      );
      if (!mounted || !widget.controller.active) return;
      final updated =
          current['assessmentStatus'] == 'UNASSESSED' ||
              current['assessmentStatus'] == null
          ? widget.audioPath != null && widget.audioSegments.isNotEmpty
                ? await widget.controller.repository.assessConversationSegments(
                    row['id'] as String,
                    widget.audioPath!,
                    widget.audioSegments,
                  )
                : await widget.controller.repository.assessConversation(
                    row['id'] as String,
                    audioPath: widget.audioPath,
                  )
          : current;
      if (!mounted || !widget.controller.active) return;
      setState(() => row = updated);
      widget.onAssessmentUpdated?.call(updated);
      if (processing) {
        schedulePoll();
      } else if (row['assessment'] != null) {
        await recording;
        await widget.onAudioConsumed?.call();
      }
    } catch (failure) {
      if (mounted && widget.controller.active) {
        setState(
          () => error = failure is ApiFailure
              ? failure.message
              : AppLocalizations.current.tr(
                  'speaking.conversation.submitAssessError',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> retryContent() async {
    if (busy || !widget.controller.active) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final updated = await widget.controller.repository
          .retryConversationContent(row['id'] as String);
      if (!mounted || !widget.controller.active) return;
      setState(() => row = updated);
      widget.onAssessmentUpdated?.call(updated);
      if (processing) schedulePoll();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = AppLocalizations.current.tr(
            'speaking.conversation.retryContentError',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> retryPronunciation() async {
    final capture = retryRecording;
    if (busy || refreshing || capture == null || !widget.controller.active) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final updated = await widget.controller.repository
          .retryConversationPronunciation(
            row['id'] as String,
            capture.wav,
            capture.segments,
          );
      if (!mounted || !widget.controller.active) return;
      setState(() => row = updated);
      widget.onAssessmentUpdated?.call(updated);
      if (processing) {
        nextPollSeconds = 2;
        schedulePoll();
      }
    } catch (failure) {
      if (mounted && widget.controller.active) {
        setState(
          () => error = failure is ApiFailure
              ? failure.message
              : AppLocalizations.current.tr(
                  'speaking.conversation.retryPronunciationError',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    poll?.cancel();
    identityWatch?.cancel();
    reviewAudio.dispose();
    super.dispose();
  }

  Widget waitingView() {
    final failed = error != null && !refreshing;
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primary25,
            shape: BoxShape.circle,
          ),
          child: failed
              ? const Icon(
                  Icons.cloud_off_outlined,
                  color: AppColors.primary700,
                )
              : SizedBox.square(
                  dimension: 32,
                  child: CircularProgressIndicator(
                    color: AppColors.primary700,
                    strokeWidth: 3,
                    semanticsLabel: context.tr(
                      'speaking.conversation.gradingSemantic',
                    ),
                  ),
                ),
        ),
        AppSpacing.gapH24,
        Text(
          failed
              ? context.tr('speaking.conversation.loadResultFailedTitle')
              : context.tr('speaking.conversation.gradingTitle'),
          style: designHeading(24),
          textAlign: TextAlign.center,
        ),
        AppSpacing.gapH8,
        Text(
          failed
              ? context.tr('speaking.conversation.failedSubtitle')
              : row['historyStatus'] == 'PENDING'
              ? context.tr('speaking.conversation.pendingHistorySubtitle')
              : context.tr('speaking.conversation.completedSubtitle'),
          textAlign: TextAlign.center,
          style: designText(15, color: AppColors.grey800, height: 1.45),
        ),
        if (failed) ...[
          AppSpacing.gapH16,
          OutlinedButton(
            onPressed: refresh,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(context.tr('speaking.conversation.checkResult')),
          ),
        ],
      ],
    );
    if (!widget.fullPage) {
      return Padding(padding: AppSpacing.allLg, child: child);
    }
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: AppSpacing.allLg,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.active) {
      return Text(context.tr('errors.api.sessionChanged'));
    }
    if (busy || processing) return waitingView();
    final assessment = row['assessment'] is Map
        ? Map<String, dynamic>.from(row['assessment'] as Map)
        : null;
    final pronunciationData = assessment?['pronunciation'];
    final pronunciation = pronunciationData is Map
        ? Map<String, dynamic>.from(pronunciationData)
        : null;
    final replies = speakingItems(assessment?['turns']);
    if (replies.isEmpty && assessment != null) {
      String question = '';
      for (final turn in speakingItems(row['turns'])) {
        if (turn['role'] == 'ASSISTANT') {
          question = turn['transcript']?.toString() ?? '';
        } else if (turn['role'] == 'USER') {
          replies.add({
            'itemId': turn['providerItemId'],
            'question': question,
            'answer': turn['transcript'],
          });
        }
      }
    }
    final content = assessment?['content'] is Map
        ? Map<String, dynamic>.from(assessment!['content'] as Map)
        : <String, dynamic>{};
    final snapshot = row['topicSnapshot'] is Map
        ? Map<String, dynamic>.from(row['topicSnapshot'] as Map)
        : const <String, dynamic>{};
    var taskResults = normalizeRoleplayTaskResults(
      speakingItems(content['taskResults']),
    );
    if (taskResults.isEmpty &&
        snapshot['conversationKind'] == 'ROLEPLAY' &&
        snapshot['roleplay'] is Map) {
      final rpTasks = speakingItems((snapshot['roleplay'] as Map)['tasks']);
      final liveDone = <String>{
        for (final id in (snapshot['completedTaskIds'] as List? ?? const []))
          id.toString(),
      };
      taskResults = [
        for (final t in rpTasks)
          {
            'id': t['id'],
            'titleVi': t['titleVi'],
            'titleEn': t['titleEn'],
            'completed': liveDone.contains(t['id']?.toString()),
            'quote': null,
            'feedbackVi': liveDone.contains(t['id']?.toString())
                ? context.tr('speaking.conversation.taskCompletedFallback')
                : context.tr('speaking.conversation.taskIncompleteFallback'),
          },
      ];
    }
    final recordedTurns = segments.map((segment) => segment['itemId']).toSet();
    final canRetryPronunciation =
        retryRecording != null &&
        row['supportsPronunciationRetry'] == true &&
        !unassessed &&
        assessment?['pronunciationScope'] != 'whole_audio' &&
        (replies.isEmpty ||
            replies.any(
              (turn) =>
                  turn['pronunciation'] == null &&
                  recordedTurns.contains(turn['itemId']),
            ));
    // Older reviews can contain improvements only at conversation level.
    final quotedSuggestions = <int, List<String>>{};
    if (content['status'] == 'succeeded') {
      for (final item in speakingItems(content['improvements'])) {
        final quote = item['quote']?.toString().trim().toLowerCase() ?? '';
        final suggestion = item['suggestion']?.toString().trim() ?? '';
        if (quote.isEmpty || suggestion.isEmpty) continue;
        final matches = replies.indexed.where(
          (entry) => (entry.$2['answer']?.toString().toLowerCase() ?? '')
              .contains(quote),
        );
        if (matches.length == 1) {
          quotedSuggestions
              .putIfAbsent(matches.single.$1, () => [])
              .add(suggestion);
        }
      }
    }
    final results = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (unassessed) ...[
          Text(
            widget.audioPath == null
                ? context.tr('speaking.conversation.audioCleanedPrompt')
                : context.tr('speaking.conversation.audioAvailablePrompt'),
            style: AppTextStyles.custom(color: AppColors.grey800, height: 1.5),
          ),
          AppSpacing.gapH12,
          FilledButton.icon(
            onPressed: busy || !widget.controller.active ? null : assess,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.grey900,
              foregroundColor: AppColors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(
              busy
                  ? context.tr('speaking.conversation.sending')
                  : widget.audioPath == null
                  ? context.tr('speaking.conversation.gradeContent')
                  : context.tr('speaking.conversation.gradeConversation'),
            ),
          ),
        ],
        if (assessment != null) ...[
          ConversationScoreSummary(
            content: content,
            pronunciation: pronunciation,
          ),
          if (taskResults.isNotEmpty) ...[
            AppSpacing.gapH12,
            FigmaCard(
              key: const ValueKey('roleplay-task-results-card'),
              padding: AppSpacing.allMd,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr(
                      'speaking.conversation.tasksSummary',
                      args: <String, Object?>{
                        'done': taskResults
                            .where((t) => t['completed'] == true)
                            .length,
                        'total': taskResults.length,
                      },
                    ),
                    style: designHeading(18),
                  ),
                  AppSpacing.gapH14,
                  for (var i = 0; i < taskResults.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 20, color: AppColors.grey100),
                    _RoleplayTaskResultRow(item: taskResults[i]),
                  ],
                ],
              ),
            ),
          ],
          AppSpacing.gapH12,
          ConversationScoreDetails(
            pronunciation: pronunciation,
            content: content,
          ),
          if (!processing && content['status'] != 'succeeded') ...[
            AppSpacing.gapH8,
            OutlinedButton.icon(
              onPressed: busy ? null : retryContent,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                busy
                    ? context.tr('speaking.conversation.sending')
                    : context.tr('speaking.conversation.retryContent'),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
          AppSpacing.gapH16,
          if (pronunciation == null)
            Text(context.tr('speaking.conversation.noPronunciationScore'))
          else if (row['assessmentStatus'] == 'PARTIAL' &&
              replies.isNotEmpty &&
              replies.any((turn) => turn['pronunciation'] == null))
            Text(context.tr('speaking.conversation.partialPronunciation')),
          if (assessment['schemaVersion'] != 2 && pronunciation != null)
            Text(
              context.tr('speaking.conversation.legacyTurnNote'),
            ),
          if (replies.isNotEmpty)
            SpeakingReviewCard(
              title: context.tr('speaking.conversation.detailsTitle'),
              annotation: AssessmentAnnotation(
                compact: true,
                showMonotone: replies.any((reply) {
                  final result = reply['pronunciation'];
                  return result is Map &&
                      speakingItems(
                        result['words'],
                      ).any((w) => speakingWordIssues(w).contains('Monotone'));
                }),
              ),
              children: [
                for (var index = 0; index < replies.length; index++) ...[
                  if (index > 0)
                    const Divider(height: 24, color: AppColors.grey100),
                  ConversationAnswerAssessment(
                    answer: replies[index],
                    quotedSuggestions: quotedSuggestions[index] ?? const [],
                    audio: reviewAudio,
                    segments: segments,
                    index: index,
                  ),
                ],
              ],
            ),
        ] else if (!unassessed && !processing)
          Text(context.tr('speaking.conversation.interrupted')),
        if (canRetryPronunciation) ...[
          AppSpacing.gapH12,
          OutlinedButton.icon(
            onPressed: refreshing ? null : retryPronunciation,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(
              context.tr('speaking.conversation.retryPronunciation'),
            ),
          ),
        ],
        if (error != null) ...[
          AppSpacing.gapH12,
          Text(error!, style: AppTextStyles.custom(color: AppColors.terracotta600)),
          if (!unassessed)
            TextButton(
              onPressed: refresh,
              child: Text(context.tr('speaking.conversation.checkResult')),
            ),
        ],
      ],
    );
    if (!widget.fullPage) return results;
    return ListView(
      padding: AppSpacing.allMd,
      children: [
        if (widget.resultHeader != null) widget.resultHeader!,
        results,
        if (widget.resultFooter != null) widget.resultFooter!,
      ],
    );
  }
}
