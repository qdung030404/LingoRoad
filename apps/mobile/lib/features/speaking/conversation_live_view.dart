import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import 'recording_waveform.dart';

class ConversationLiveIcon extends StatelessWidget {
  const ConversationLiveIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.color,
  });

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/figma/conversation-live-$name.svg',
    width: size,
    height: size,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color!, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}

/// The topic, call status and timer stay visible as new turns arrive.
class ConversationCallHeader extends StatelessWidget {
  const ConversationCallHeader({
    super.key,
    required this.topic,
    required this.status,
    required this.seconds,
    required this.active,
    this.topicImageUrl,
    this.voiceName = 'standard',
  });

  final String topic;
  final String status;
  final int seconds;
  final bool active;
  final String? topicImageUrl;
  final String voiceName;

  @override
  Widget build(BuildContext context) {
    final elapsed =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final hasTopicImage =
        topicImageUrl != null && topicImageUrl!.trim().isNotEmpty;
    return Container(
      margin: AppSpacing.allMd,
      padding: AppSpacing.all11,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (hasTopicImage)
                LearningMediaImage(
                  imageUrl: topicImageUrl,
                  width: 44,
                  height: 44,
                  fit: topicImageUrl!.toLowerCase().endsWith('.png')
                      ? BoxFit.contain
                      : BoxFit.cover,
                  backgroundColor: topicImageUrl!.toLowerCase().endsWith('.png')
                      ? AppColors.grey50
                      : AppColors.primary25,
                  borderRadius: AppRadius.tagRadius,
                  semanticLabel: topic,
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary25,
                    borderRadius: AppRadius.tagRadius,
                  ),
                  child: const ConversationLiveIcon('topic', size: 20),
                ),
              AppSpacing.gapW8,
              Expanded(
                child: Text(
                  topic,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: designText(18, weight: FontWeight.w500, height: 1.25),
                ),
              ),
              AppSpacing.gapW8,
              Text('$elapsed / 3:00', style: _bodyStyle(14, AppColors.grey700)),
            ],
          ),
          AppSpacing.gapH12,
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (seconds / 180).clamp(0, 1).toDouble(),
              minHeight: 6,
              borderRadius: AppRadius.tagRadius,
              color: AppColors.primary500,
              backgroundColor: AppColors.grey100,
            ),
          ),
          AppSpacing.gapH12,
          Row(
            children: [
              LearningMediaImage(
                imageUrl: personaAvatarAsset(voiceName),
                width: 22,
                height: 22,
                borderRadius: AppRadius.controlRadius,
              ),
              AppSpacing.gapW6,
              DecoratedBox(
                decoration: BoxDecoration(
                  color: active ? AppColors.primary600 : AppColors.grey600,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 8),
              ),
              AppSpacing.gapW8,
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(status, style: _bodyStyle(16, AppColors.grey700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ConversationWelcome extends StatelessWidget {
  const ConversationWelcome({
    super.key,
    this.voiceName = 'standard',
    this.isRoleplay = false,
    this.goalText,
  });

  final String voiceName;
  final bool isRoleplay;
  final String? goalText;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.s12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: AppSpacing.allXs,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: AppBorders.solid(AppColors.primary200, width: 2),
            ),
            child: LearningMediaImage(
              imageUrl: personaAvatarAsset(voiceName),
              width: 68,
              height: 68,
              borderRadius: AppRadius.heroRadius,
              semanticLabel: isRoleplay
                  ? context.tr('speaking.voice.roleplayAvatarSemantic')
                  : context.tr('speaking.voice.tutorAvatarSemantic'),
            ),
          ),
          AppSpacing.gapH16,
          Text(
            isRoleplay
                ? context.tr('speaking.voice.roleplayWelcomeTitle')
                : context.tr('speaking.voice.welcomeTitle'),
            textAlign: TextAlign.center,
            style: designText(24, weight: FontWeight.w500, height: 1.25),
          ),
          AppSpacing.gapH8,
          Text(
            isRoleplay
                ? (goalText != null && goalText!.trim().isNotEmpty
                      ? context.tr(
                          'speaking.voice.roleplayWelcomeGoal',
                          args: <String, Object?>{'goal': goalText!.trim()},
                        )
                      : context.tr('speaking.voice.roleplayWelcomeDefault'))
                : context.tr('speaking.voice.welcomeDefault'),
            textAlign: TextAlign.center,
            style: _bodyStyle(16, AppColors.grey700),
          ),
        ],
      ),
    ),
  );
}

class RoleplayLiveToolbar extends StatelessWidget {
  const RoleplayLiveToolbar({
    super.key,
    this.completedCount = 0,
    this.totalCount = 0,
    this.onOpenTasks,
    required this.onOpenSupport,
  });

  final int completedCount;
  final int totalCount;
  final VoidCallback? onOpenTasks;
  final VoidCallback onOpenSupport;

  @override
  Widget build(BuildContext context) {
    final hasTasks = totalCount > 0 && onOpenTasks != null;
    final allDone = hasTasks && completedCount >= totalCount;
    return Padding(
      padding: AppSpacing.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
      child: hasTasks
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('roleplay-live-tasks-button'),
                    onPressed: onOpenTasks,
                    icon: Icon(
                      Icons.task_alt_rounded,
                      size: 18,
                      color: allDone ? AppColors.primary700 : AppColors.grey800,
                    ),
                    label: Text(
                      context.tr(
                        'speaking.voice.tasksBtn',
                        args: <String, Object?>{
                          'done': completedCount,
                          'total': totalCount,
                        },
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: AppSpacing.horizontal12,
                      backgroundColor: allDone
                          ? AppColors.primary25
                          : AppColors.grey0,
                      foregroundColor: allDone
                          ? AppColors.primary700
                          : AppColors.grey900,
                      side: AppBorders.side(
                        allDone
                            ? AppColors.primary200
                            : AppColors.grey200,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.cardSm,
                      ),
                      textStyle: designText(14, weight: FontWeight.w600),
                    ),
                  ),
                ),
                AppSpacing.gapW8,
                OutlinedButton.icon(
                  key: const ValueKey('roleplay-live-support-button'),
                  onPressed: onOpenSupport,
                  icon: const Icon(
                    Icons.headset_mic_outlined,
                    size: 18,
                    color: AppColors.primary700,
                  ),
                  label: Text(context.tr('speaking.voice.supportBtn')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: AppSpacing.horizontal14,
                    backgroundColor: AppColors.grey0,
                    foregroundColor: AppColors.grey900,
                    side: AppBorders.outlineSide,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.cardSm,
                    ),
                    textStyle: designText(14, weight: FontWeight.w600),
                  ),
                ),
              ],
            )
          : OutlinedButton(
              key: const ValueKey('roleplay-live-support-button'),
              onPressed: onOpenSupport,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                padding: AppSpacing.horizontal14,
                backgroundColor: AppColors.grey0,
                foregroundColor: AppColors.grey900,
                side: AppBorders.outlineSide,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.cardSm,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.headset_mic_outlined,
                    size: 18,
                    color: AppColors.primary700,
                  ),
                  AppSpacing.gapW8,
                  Text(
                    context.tr('speaking.voice.supportBtn'),
                    style: designText(
                      14,
                      weight: FontWeight.w600,
                      color: AppColors.grey900,
                    ),
                  ),
                  AppSpacing.gapW8,
                  Expanded(
                    child: Text(
                      context.tr('speaking.voice.supportSubtitle'),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(12.5, color: AppColors.grey700),
                    ),
                  ),
                  AppSpacing.gapW4,
                  const Icon(
                    Icons.keyboard_arrow_up_rounded,
                    size: 18,
                    color: AppColors.grey700,
                  ),
                ],
              ),
            ),
    );
  }
}

class ConversationCallActions extends StatelessWidget {
  const ConversationCallActions({
    super.key,
    required this.connected,
    required this.recording,
    required this.engaged,
    required this.actionLabel,
    required this.onAction,
    this.onToggleMic,
    this.amplitudes,
    this.draft = '',
  });

  final bool connected;
  final bool recording;
  final bool engaged;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onToggleMic;
  final Stream<double>? amplitudes;
  final String draft;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.all12,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (connected) ...[
          Center(
            child: Material(
              color: AppColors.grey0,
              shadowColor: AppColors.grey900.withValues(alpha: 0.25),
              elevation: 2,
              shape: const CircleBorder(
                side: AppBorders.subtleSide,
              ),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                onPressed: onToggleMic,
                tooltip: recording
                    ? context.tr('speaking.voice.stopMicTooltip')
                    : context.tr('speaking.voice.startMicTooltip'),
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                icon: ConversationLiveIcon(
                  recording ? 'stop' : 'mic',
                  color: onToggleMic == null ? AppColors.grey500 : null,
                ),
              ),
            ),
          ),
          AppSpacing.gapH12,
          Text(
            recording
                ? (draft.isEmpty
                      ? context.tr('speaking.voice.recordingDraft')
                      : draft)
                : context.tr('speaking.voice.tapToRecord'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: _bodyStyle(16),
          ),
          if (recording && amplitudes != null)
            Padding(
              padding: AppSpacing.symmetric(horizontal: AppSpacing.lg),
              child: RecordingWaveform(amplitudes: amplitudes!),
            ),
          AppSpacing.gapH20,
        ],
        if (engaged)
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const ConversationLiveIcon(
              'end',
              size: 20,
              color: AppColors.grey900,
            ),
            label: Text(actionLabel),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: AppColors.grey0,
              foregroundColor: AppColors.grey900,
              side: AppBorders.subtleSide,
              shape: const StadiumBorder(),
              textStyle: designText(18, weight: FontWeight.w500),
            ),
          )
        else
          FilledButton.icon(
            onPressed: onAction,
            icon: const ConversationLiveIcon(
              'mic',
              size: 20,
              color: AppColors.white,
            ),
            label: Text(actionLabel),
            style: conversationPrimaryAction(18),
          ),
      ],
    ),
  );
}

ButtonStyle conversationPrimaryAction(double fontSize) =>
    FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: AppColors.grey900,
      foregroundColor: AppColors.grey0,
      shape: const StadiumBorder(),
      textStyle: designText(fontSize, weight: FontWeight.w500),
    );

TextStyle _bodyStyle(double size, [Color color = AppColors.grey900]) =>
    designText(size, color: color, height: 1.5);
