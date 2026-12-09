import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../learning/learning_widgets.dart';
import 'roleplay_pages.dart';
import 'speaking_controller.dart';
import 'speaking_pages.dart';
import 'voice_conversations_page.dart';

Map<String, (String, String, IconData)> get speakingModes => {
  'READ_ALOUD': (
    AppLocalizations.current.tr('speaking.modes.readAloudTitle'),
    AppLocalizations.current.tr('speaking.modes.readAloudDesc'),
    Icons.menu_book_rounded,
  ),
  'TOPIC': (
    AppLocalizations.current.tr('speaking.modes.topicTitle'),
    AppLocalizations.current.tr('speaking.modes.topicDesc'),
    Icons.chat_bubble_outline_rounded,
  ),
  'PICTURE_DESCRIPTION': (
    AppLocalizations.current.tr('speaking.modes.pictureTitle'),
    AppLocalizations.current.tr('speaking.modes.pictureDesc'),
    Icons.collections_outlined,
  ),
  'TONGUE_TWISTER': (
    AppLocalizations.current.tr('speaking.modes.tongueTwisterTitle'),
    AppLocalizations.current.tr('speaking.modes.tongueTwisterDesc'),
    Icons.emoji_events_outlined,
  ),
};

class SpeakingModesPage extends StatefulWidget {
  const SpeakingModesPage({
    super.key,
    required this.controller,
    required this.practicePage,
    this.initialMode,
  });
  final SpeakingController controller;
  final Widget Function() practicePage;
  final String? initialMode;
  @override
  State<SpeakingModesPage> createState() => _SpeakingModesPageState();
}

class _SpeakingModesPageState extends State<SpeakingModesPage> {
  SpeakingController get c => widget.controller;
  bool choosing = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(loadInitialMode());
    });
  }

  Future<void> loadInitialMode() async {
    await c.initialize();
    final mode = widget.initialMode;
    if (!mounted || !c.active || mode == null || c.processing) return;
    await c.chooseMode(mode);
    if (mounted && c.active) setState(() => choosing = false);
  }

  Future<void> enter(Json prompt) async {
    await c.select(prompt);
    if (!mounted || !c.active) return;
    await previewPush(context, widget.practicePage());
    if (c.active && c.mode == 'TONGUE_TWISTER') {
      try {
        await c.refreshGameProgress();
      } catch (_) {
        if (mounted) {
          previewMessage(
            context,
            context.tr('speaking.modes.progressLoadError'),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) => FigmaPage(
      title: choosing
          ? context.tr('speaking.modes.title')
          : speakingModes[c.mode]!.$1,
      leading: IconButton(
        tooltip: context.tr('common.actions.back'),
        onPressed: c.busy || c.recording
            ? null
            : () {
                if (choosing || widget.initialMode != null) {
                  Navigator.pop(context);
                } else {
                  setState(() => choosing = true);
                }
              },
        icon: const Icon(Icons.chevron_left),
      ),
      trailing: IconButton(
        tooltip: context.tr('speaking.modes.historyTooltip'),
        icon: const Icon(Icons.history),
        onPressed: c.busy
            ? null
            : () => previewPush(
                context,
                SpeakingHistoryPage(
                  controller: c,
                  mode: widget.initialMode ?? (choosing ? null : c.mode),
                ),
              ),
      ),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [
          if (c.processing)
            LearningCard(
              children: [
                learningHeading(
                  context.tr('speaking.modes.processingTitle'),
                ),
                learningBody(
                  context.tr('speaking.modes.processingSubtitle'),
                ),
                OutlinedButton(
                  onPressed: () => previewPush(context, widget.practicePage()),
                  child: Text(context.tr('speaking.modes.resumeGrading')),
                ),
              ],
            ),
          if (c.error != null) ...[
            learningBody(c.error!),
            TextButton(
              onPressed: c.busy
                  ? null
                  : () async {
                      if (!c.initialized) {
                        await c.initialize();
                      } else {
                        await c.chooseMode(c.mode);
                      }
                    },
              child: Text(context.tr('common.actions.retry')),
            ),
          ],
          if (c.busy) const Center(child: CircularProgressIndicator()),
          if (choosing)
            Padding(
              padding: AppSpacing.bottom16,
              child: LearningCard(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: AppSpacing.all12,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.cardSm,
                        ),
                        child: const Icon(
                          Icons.record_voice_over_rounded,
                          size: 24,
                          color: AppColors.primary700,
                        ),
                      ),
                      AppSpacing.gapW12,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            learningHeading(
                              context.tr('speaking.modes.conversationTitle'),
                              size: 20,
                            ),
                            AppSpacing.gapH8,
                            learningBody(
                              context.tr('speaking.modes.conversationDesc'),
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  FilledButton(
                    key: const ValueKey('speaking-mode-CONVERSATION'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: c.busy || c.processing || !c.active
                        ? null
                        : () => previewPush(
                            context,
                            VoiceConversationsPage(controller: c),
                          ),
                    child: Text(context.tr('speaking.modes.explore')),
                  ),
                ],
              ),
            ),
          if (choosing)
            Padding(
              padding: AppSpacing.bottom16,
              child: LearningCard(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: AppSpacing.all12,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.cardSm,
                        ),
                        child: const Icon(
                          Icons.theater_comedy_outlined,
                          size: 24,
                          color: AppColors.primary700,
                        ),
                      ),
                      AppSpacing.gapW12,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            learningHeading(
                              context.tr('speaking.modes.roleplayTitle'),
                              size: 20,
                            ),
                            AppSpacing.gapH8,
                            learningBody(
                              context.tr('speaking.modes.roleplayDesc'),
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  FilledButton(
                    key: const ValueKey('speaking-mode-ROLEPLAY'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: c.busy || c.processing || !c.active
                        ? null
                        : () => previewPush(
                            context,
                            RoleplayCataloguePage(controller: c),
                          ),
                    child: Text(context.tr('speaking.modes.explore')),
                  ),
                ],
              ),
            ),
          if (choosing)
            for (final entry in speakingModes.entries)
              Padding(
                padding: AppSpacing.bottom16,
                child: LearningCard(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: AppSpacing.all12,
                          decoration: const BoxDecoration(
                            color: AppColors.primary25,
                            borderRadius: AppRadius.cardSm,
                          ),
                          child: Icon(
                            entry.value.$3,
                            size: 24,
                            color: AppColors.primary700,
                          ),
                        ),
                        AppSpacing.gapW12,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              learningHeading(entry.value.$1, size: 20),
                              AppSpacing.gapH8,
                              learningBody(entry.value.$2, size: 14),
                            ],
                          ),
                        ),
                      ],
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.grey900,
                        foregroundColor: AppColors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      key: ValueKey('speaking-mode-${entry.key}'),
                      onPressed: c.busy || c.processing || !c.active
                          ? null
                          : () async {
                              await c.chooseMode(entry.key);
                              if (mounted && c.active) {
                                setState(() => choosing = false);
                              }
                            },
                      child: Text(context.tr('speaking.modes.explore')),
                    ),
                  ],
                ),
              )
          else ...[
            if (!c.enabled)
              learningBody(
                context.tr('speaking.modes.pausedMessage'),
              ),
            if (c.mode == 'TONGUE_TWISTER')
              Padding(
                padding: AppSpacing.bottom16,
                child: learningBody(
                  context.tr('speaking.modes.tongueTwisterRule'),
                ),
              ),
            for (final (index, prompt) in c.prompts.indexed)
              Builder(
                builder: (context) {
                  Json? progress;
                  for (final item in c.gameProgress) {
                    if (item['id'] == prompt['id']) progress = item;
                  }
                  final unlocked =
                      c.mode != 'TONGUE_TWISTER' ||
                      progress?['unlocked'] == true;
                  final promptImage = prompt['imageUrl']?.toString().trim() ?? '';
                  final promptTitle = prompt['title']?.toString().trim() ?? '';
                  return Padding(
                    padding: AppSpacing.bottom12,
                    child: LearningCard(
                      children: [
                        if (promptImage.isNotEmpty)
                          ClipRRect(
                            borderRadius: AppRadius.cardSm,
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: LearningMediaImage(
                                imageUrl: promptImage,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                semanticLabel: promptTitle.isNotEmpty
                                    ? promptTitle
                                    : context.tr(
                                        'speaking.modes.pictureIndex',
                                        args: <String, Object?>{
                                          'index': index + 1,
                                        },
                                      ),
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: learningHeading(
                                c.mode == 'TONGUE_TWISTER'
                                    ? context.tr(
                                        'speaking.modes.stageIndex',
                                        args: <String, Object?>{
                                          'index': index + 1,
                                        },
                                      )
                                    : c.mode == 'PICTURE_DESCRIPTION' &&
                                          promptTitle.isNotEmpty
                                    ? promptTitle
                                    : context.tr(
                                        'speaking.modes.lessonIndex',
                                        args: <String, Object?>{
                                          'index': index + 1,
                                        },
                                      ),
                                size: 18,
                              ),
                            ),
                            Text(
                              [
                                context.tr('speaking.modes.difficultyEasy'),
                                context.tr('speaking.modes.difficultyMedium'),
                                context.tr('speaking.modes.difficultyHard'),
                              ][((prompt['difficulty'] as num? ?? 1).toInt() -
                                      1)
                                  .clamp(0, 2)],
                            ),
                            if (!unlocked)
                              const Padding(
                                padding: AppSpacing.left8,
                                child: Icon(Icons.lock_outline),
                              ),
                          ],
                        ),
                        learningBody(prompt['text']?.toString() ?? ''),
                        if (progress != null)
                          Text(
                            '${'★' * ((progress['stars'] as num?)?.toInt() ?? 0)}  ${context.tr('speaking.modes.bestScore', args: <String, Object?>{'score': progress['bestScore'] == null ? '—' : (progress['bestScore'] as num).toStringAsFixed(1)})}',
                          ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.grey900,
                            foregroundColor: AppColors.white,
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed:
                              !unlocked ||
                                  !c.enabled ||
                                  c.busy ||
                                  c.processing ||
                                  !c.active
                              ? null
                              : () => enter(prompt),
                          child: Text(
                            unlocked
                                ? context.tr('speaking.modes.startPractice')
                                : context.tr(
                                    'speaking.modes.completePreviousStage',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    ),
  );
}
