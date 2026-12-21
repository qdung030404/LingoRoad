import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'conversation_assessment.dart';
import 'conversation_audio.dart';
import 'conversation_recording_store.dart';
import 'speaking_controller.dart';
import '../learning/learning_home_navigation.dart';

class ConversationResultPage extends StatefulWidget {
  const ConversationResultPage({
    super.key,
    required this.controller,
    required this.conversation,
    required this.audio,
  });

  final SpeakingController controller;
  final Json conversation;
  final ConversationAudio audio;

  @override
  State<ConversationResultPage> createState() => _ConversationResultPageState();
}

class _ConversationResultPageState extends State<ConversationResultPage> {
  late bool saved = widget.conversation['historyStatus'] != 'PENDING';
  bool saving = false;
  late final audioPath = widget.audio.path;
  late final audioSegments = List<Json>.of(widget.audio.segments);
  late final recording = widget.audio.readForReview().then((bytes) {
    if (bytes == null || audioSegments.isEmpty) return null;
    return ConversationRecording(bytes, audioSegments);
  });

  Future<void> saveHistory() async {
    if (saved || saving || !widget.controller.active) return;
    setState(() => saving = true);
    try {
      final id = widget.conversation['id'] as String;
      final capture = await recording;
      if (!widget.controller.active) return;
      if (audioSegments.isNotEmpty) {
        try {
          if (capture == null) throw StateError('Missing recording');
          await widget.controller.conversationRecordings.save(
            widget.controller.accountId,
            id,
            capture,
          );
        } catch (_) {
          throw ApiFailure(
            AppLocalizations.current.tr('speaking.resultPage.saveAudioError'),
          );
        }
      }
      if (!widget.controller.active) return;
      await widget.controller.repository.chooseConversationHistory(
        id,
        save: true,
      );
      if (mounted && widget.controller.active) setState(() => saved = true);
    } catch (error) {
      if (!mounted || !widget.controller.active) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure
                ? error.message
                : context.tr('speaking.resultPage.saveConversationError'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.grey25,
    appBar: AppBar(
      centerTitle: true,
      backgroundColor: AppColors.grey25,
      title: Text(
        context.tr('speaking.resultPage.title'),
        style: designHeading(18),
      ),
    ),
    body: SafeArea(
      top: false,
      child: ConversationAssessment(
        controller: widget.controller,
        conversation: widget.conversation,
        audioPath: audioPath,
        audioSegments: audioSegments,
        autoStart: true,
        fullPage: true,
        reviewRecording: recording,
        onAudioConsumed: widget.audio.releaseCapture,
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: AppSpacing.fromLTRB(
          AppSpacing.s12,
          AppSpacing.s6,
          AppSpacing.s12,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ResultHomeButton(enabled: !saving),
            AppSpacing.gapH8,
            Row(
              children: [
                IconButton.outlined(
                  tooltip: context.tr('common.actions.back'),
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.white,
                    minimumSize: const Size(48, 48),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.tagRadius,
                    ),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                AppSpacing.gapW8,
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(48),
                      textStyle: designText(18, weight: FontWeight.w500),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.tagRadius,
                      ),
                    ),
                    onPressed: saving || saved || !widget.controller.active
                        ? null
                        : saveHistory,
                    icon: Icon(
                      saved ? Icons.check_rounded : Icons.bookmark_add_outlined,
                    ),
                    label: Text(
                      saved
                          ? context.tr('speaking.resultPage.savedHistory')
                          : saving
                          ? context.tr('common.actions.saving')
                          : context.tr('speaking.resultPage.saveHistory'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
