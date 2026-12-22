import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../../shared/soft_botanical_header.dart' show BotanicalPressScale;
import '../learning/learning_widgets.dart';
import 'conversation_preparation.dart';
import 'roleplay_pages.dart';
import 'speaking_controller.dart';
import 'speaking_modes_page.dart';
import 'speaking_pages.dart';
import 'speaking_repository.dart';
import 'voice_conversation_page.dart';
import 'voice_conversations_page.dart';

part 'speaking_topic_catalogue_bento.dart';


Map<String, (IconData, String)> get _topicPresentation => {
  'introduce yourself': (
    Icons.person_outline_rounded,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.introduceYourself'),
  ),
  'my day': (
    Icons.schedule_rounded,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.myDay'),
  ),
  'my family': (
    Icons.people_outline_rounded,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.myFamily'),
  ),
  'my hobbies': (
    Icons.interests_outlined,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.myHobbies'),
  ),
  'my favourite food': (
    Icons.restaurant_outlined,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.myFavouriteFood'),
  ),
  'where i live': (
    Icons.home_outlined,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.whereILive'),
  ),
  'travel and holidays': (
    Icons.flight_takeoff_rounded,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.travelAndHolidays'),
  ),
  'shopping and clothes': (
    Icons.shopping_bag_outlined,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.shoppingAndClothes'),
  ),
  'health and sports': (
    Icons.fitness_center_rounded,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.healthAndSports'),
  ),
  'study and future plans': (
    Icons.school_outlined,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.studyAndFuturePlans'),
  ),
  'weather and seasons': (
    Icons.wb_sunny_outlined,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.weatherAndSeasons'),
  ),
  'technology in daily life': (
    Icons.devices_rounded,
    AppLocalizations.current.tr('speaking.topicCatalogue.topics.technologyInDailyLife'),
  ),
};

Future<void> openSpeakingTopicFromPlan(
  BuildContext context, {
  required SpeakingController controller,
  required String topicId,
  required Widget Function() practicePage,
  Json? planItem,
}) {
  if (planItem != null && planItem['conversationKind'] == 'ROLEPLAY') {
    return previewPush<void>(
      context,
      RoleplayBriefingPage(
        controller: controller,
        scenarioSummary: {...planItem, 'id': topicId},
      ),
    );
  }
  return previewPush<void>(
    context,
    ConversationPreparation(
      controller: controller,
      topicId: topicId,
      activities: (topic) => _TopicActivities(
        controller: controller,
        topic: topic,
        practicePage: practicePage,
      ),
    ),
  );
}

class SpeakingTopicCatalogue extends StatefulWidget {
  const SpeakingTopicCatalogue({
    super.key,
    required this.controller,
    required this.practicePage,
  });

  final SpeakingController controller;
  final Widget Function() practicePage;

  @override
  State<SpeakingTopicCatalogue> createState() => _SpeakingTopicCatalogueState();
}

class _SpeakingTopicCatalogueState extends State<SpeakingTopicCatalogue> {
  static const int _initialVisibleTopics = 4;

  SpeakingController get controller => widget.controller;
  late Future<Json> topics;
  bool _showAllTopics = false;

  Future<Json> loadTopics() async {
    try {
      return await controller.repository.conversationTopics();
    } catch (_) {
      return {'loadError': true};
    }
  }

  @override
  void initState() {
    super.initState();
    topics = loadTopics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && controller.active) unawaited(controller.initialize());
    });
  }

  void openTopic(Json item) {
    previewPush(
      context,
      ConversationPreparation(
        controller: controller,
        topicId: item['id'] as String,
        activities: (topic) => _TopicActivities(
          controller: controller,
          topic: topic,
          practicePage: widget.practicePage,
        ),
      ),
    );
  }

  void openExtra(String mode) {
    previewPush(
      context,
      SpeakingModesPage(
        controller: controller,
        practicePage: widget.practicePage,
        initialMode: mode,
      ),
    );
  }

  Widget topicGridCard(Json topic, {required bool compact}) {
    final title = topic['title']?.toString() ?? topic['text'].toString();
    final (icon, description) =
        _topicPresentation[title.toLowerCase()] ??
        (Icons.chat_bubble_outline_rounded, null);
    final imageUrl = topicIllustrationAsset(
      title,
      imageUrl: topic['imageUrl'] as String?,
    );
    return _SpeakingTopicGridCard(
      key: ValueKey('speaking-topic-${topic['id'] ?? title}'),
      title: title,
      detail: description,
      icon: icon,
      imageUrl: imageUrl,
      compact: compact,
      onTap: () => openTopic(topic),
    );
  }

  Widget buildTopicGrid(List<Json> items) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 330;
      if (constraints.maxWidth < 250) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) AppSpacing.gapH10,
              topicGridCard(items[i], compact: true),
            ],
          ],
        );
      }
      final rows = <Widget>[];
      for (var i = 0; i < items.length; i += 2) {
        final left = items[i];
        final right = i + 1 < items.length ? items[i + 1] : null;
        if (rows.isNotEmpty) rows.add(AppSpacing.gapH12);
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: topicGridCard(left, compact: compact)),
                AppSpacing.gapW12,
                Expanded(
                  child: right != null
                      ? topicGridCard(right, compact: compact)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      );
    },
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final active = controller.active;
      final ready = active && !controller.busy && !controller.processing;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (active && controller.processing) ...[
            OutlinedButton(
              onPressed: () => previewPush(context, widget.practicePage()),
              child: Text(context.tr('speaking.modes.resumeGrading')),
            ),
            AppSpacing.gapH10,
          ],
          LayoutBuilder(
            builder: (context, constraints) => _SpeakingRoleplayHeroCard(
              key: const ValueKey('speaking-primary-ROLEPLAY'),
              compact: constraints.maxWidth < 330,
              onTap: ready
                  ? () => previewPush(
                      context,
                      RoleplayCataloguePage(controller: controller),
                    )
                  : null,
            ),
          ),
          AppSpacing.gapH24,
          FutureBuilder<Json>(
            future: topics,
            builder: (context, snapshot) {
              if (!active) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    learningHeading(
                      context.tr('speaking.topicCatalogue.heading'),
                      size: 20,
                    ),
                    AppSpacing.gapH8,
                    Text(context.tr('errors.api.sessionChanged')),
                  ],
                );
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    learningHeading(
                      context.tr('speaking.topicCatalogue.heading'),
                      size: 20,
                    ),
                    AppSpacing.gapH16,
                    const Center(child: CircularProgressIndicator()),
                  ],
                );
              }
              final data = snapshot.data;
              if (data == null || data['loadError'] == true) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    learningHeading(
                      context.tr('speaking.topicCatalogue.heading'),
                      size: 20,
                    ),
                    AppSpacing.gapH8,
                    Text(context.tr('speaking.topicCatalogue.loadError')),
                    TextButton(
                      onPressed: () => setState(() => topics = loadTopics()),
                      child: Text(context.tr('common.actions.retry')),
                    ),
                  ],
                );
              }
              final items = speakingItems(data['items']);
              if (items.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    learningHeading(
                      context.tr('speaking.topicCatalogue.heading'),
                      size: 20,
                    ),
                    AppSpacing.gapH8,
                    Text(context.tr('speaking.topicCatalogue.empty')),
                  ],
                );
              }
              final hasMore = items.length > _initialVisibleTopics;
              final visibleItems = (!_showAllTopics && hasMore)
                  ? items.take(_initialVisibleTopics).toList()
                  : items;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  learningHeading(
                    context.tr('speaking.topicCatalogue.heading'),
                    size: 20,
                  ),
                  AppSpacing.gapH12,
                  AnimatedSize(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: buildTopicGrid(visibleItems),
                  ),
                  if (hasMore) ...[
                    AppSpacing.gapH12,
                    Material(
                      color: AppColors.grey0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.mdRadius,
                        side: AppBorders.outlineSide,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const Key('toggleSpeakingTopicsButton'),
                        onTap: () =>
                            setState(() => _showAllTopics = !_showAllTopics),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: AppSpacing.listTileSmPadding,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    _showAllTopics
                                        ? context.tr(
                                            'speaking.topicCatalogue.collapse',
                                          )
                                        : context.tr(
                                            'speaking.topicCatalogue.showMore',
                                          ),
                                    textAlign: TextAlign.center,
                                    style: designText(
                                      14,
                                      weight: FontWeight.w700,
                                      color: AppColors.primary700,
                                    ),
                                  ),
                                ),
                                AppSpacing.gapW4,
                                Icon(
                                  _showAllTopics
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: AppColors.primary700,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          AppSpacing.gapH24,
          learningHeading(
            context.tr('speaking.topicCatalogue.morePractice'),
            size: 20,
          ),
          AppSpacing.gapH12,
          _SpeakingExtraBentoSection(
            onOpenPicture: ready
                ? () => openExtra('PICTURE_DESCRIPTION')
                : null,
            onOpenReadAloud: ready ? () => openExtra('READ_ALOUD') : null,
            onOpenTongueTwister: ready
                ? () => openExtra('TONGUE_TWISTER')
                : null,
          ),
        ],
      );
    },
  );
}

class _TopicActivities extends StatelessWidget {
  const _TopicActivities({
    required this.controller,
    required this.topic,
    required this.practicePage,
  });

  final SpeakingController controller;
  final Json topic;
  final Widget Function() practicePage;

  Future<void> openPractice(BuildContext context, String mode) async {
    try {
      final opened = await controller.openTopicPractice(topic, mode);
      if (opened && context.mounted && controller.active) {
        await previewPush(context, practicePage());
      }
    } catch (_) {
      if (context.mounted && controller.active) {
        previewMessage(context, context.tr('speaking.topicCatalogue.openError'));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final practice = topic['practice'] as Map?;
      final read = practice?['readAloud'] as Map?;
      final solo = practice?['topic'] as Map?;
      final canRead =
          read?['enabled'] == true &&
          (read?['items'] as List? ?? []).isNotEmpty;
      final canSpeak = solo?['enabled'] == true && solo?['prompt'] is Map;
      final canCall = topic['enabled'] == true;
      final ready =
          controller.active &&
          !controller.busy &&
          !controller.processing &&
          !controller.recording;
      return Container(
        padding: AppSpacing.all14,
        decoration: BoxDecoration(
          color: AppColors.grey0,
          borderRadius: AppRadius.cardRadius,
          border: AppBorders.subtle,
          boxShadow: AppShadows.cardElevated,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SpeakingRow(
              title: context.tr('speaking.topicCatalogue.readAloudRowTitle'),
              history: controller.active
                  ? () => previewPush(
                      context,
                      SpeakingHistoryPage(
                        controller: controller,
                        mode: 'READ_ALOUD',
                      ),
                    )
                  : null,
              detail: canRead
                  ? context.tr('speaking.topicCatalogue.readAloudRowDetail')
                  : context.tr('speaking.topicCatalogue.unavailable'),
              icon: Icons.headphones,
              onTap: ready && canRead
                  ? () => openPractice(context, 'READ_ALOUD')
                  : null,
            ),
            _SpeakingRow(
              title: context.tr('speaking.topicCatalogue.topicRowTitle'),
              history: controller.active
                  ? () => previewPush(
                      context,
                      SpeakingHistoryPage(
                        controller: controller,
                        mode: 'TOPIC',
                      ),
                    )
                  : null,
              detail: canSpeak
                  ? context.tr('speaking.topicCatalogue.topicRowDetail')
                  : context.tr('speaking.topicCatalogue.unavailable'),
              icon: Icons.mic_none,
              onTap: ready && canSpeak
                  ? () => openPractice(context, 'TOPIC')
                  : null,
            ),
            _SpeakingRow(
              title: context.tr('speaking.topicCatalogue.lingoChatTitle'),
              primary: true,
              marginBottom: controller.processing ? 8 : 0,
              historyTooltip: context.tr(
                'speaking.topicCatalogue.lingoChatHistoryTooltip',
              ),
              history: controller.active
                  ? () => previewPush(
                      context,
                      VoiceConversationsPage(
                        controller: controller,
                        historyOnly: true,
                      ),
                    )
                  : null,
              detail: canCall
                  ? context.tr('speaking.topicCatalogue.lingoChatDetail')
                  : context.tr('speaking.topicCatalogue.unavailable'),
              icon: Icons.forum_outlined,
              onTap: ready && canCall
                  ? () => previewPush(
                      context,
                      VoiceConversationPage(
                        controller: controller,
                        topic: topic,
                        skipPreparation: true,
                      ),
                    )
                  : null,
            ),
            if (controller.processing)
              learningBody(
                context.tr('speaking.topicCatalogue.gradingInProgressNote'),
                size: 13,
              ),
          ],
        ),
      );
    },
  );
}

class _SpeakingTopicGridCard extends StatelessWidget {
  const _SpeakingTopicGridCard({
    super.key,
    required this.title,
    this.detail,
    required this.icon,
    required this.imageUrl,
    required this.compact,
    required this.onTap,
  });

  final String title;
  final String? detail;
  final IconData icon;
  final String imageUrl;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageHeight = compact ? 86.0 : 98.0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        boxShadow: AppShadows.cardMedium,
      ),
      child: Material(
        color: AppColors.grey0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: AppBorders.subtleSide,
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: imageHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      LearningMediaImage(
                        imageUrl: imageUrl,
                        width: double.infinity,
                        height: imageHeight,
                        fit: BoxFit.cover,
                        semanticLabel: title,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.forestShadow22,
                              AppColors.forestShadow00,
                              AppColors.forestShadow18,
                            ],
                            stops: [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.emeraldMist40,
                            borderRadius: AppRadius.controlSmRadius,
                            border: AppBorders.solid(AppColors.white25),
                          ),
                          alignment: Alignment.center,
                          child: Icon(icon, size: 15, color: AppColors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: AppSpacing.fromLTRB(
                    compact ? AppSpacing.s10 : AppSpacing.s12,
                    AppSpacing.s10,
                    compact ? AppSpacing.s10 : AppSpacing.s12,
                    AppSpacing.s12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: designHeading(
                          compact ? 14 : 15,
                          color: AppColors.grey900,
                          height: 1.25,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (detail != null && detail!.isNotEmpty) ...[
                        AppSpacing.gapH4,
                        Text(
                          detail!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            compact ? 11.5 : 12,
                            color: AppColors.grey700,
                            height: 1.32,
                          ),
                        ),
                      ],
                    ],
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

class _SpeakingRow extends StatelessWidget {
  const _SpeakingRow({
    required this.title,
    this.detail,
    required this.icon,
    required this.onTap,
    this.primary = false,
    this.marginBottom = 8,
    this.history,
    this.historyTooltip,
  });

  final String title;
  final String? detail;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;
  final double marginBottom;
  final VoidCallback? history;
  final String? historyTooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final dark = primary && enabled;
    final heading = dark
        ? AppColors.white
        : enabled
        ? AppColors.grey900
        : AppColors.grey800;
    final secondary = dark ? AppColors.grey200 : AppColors.grey800;
    final content = Padding(
      padding: primary
          ? AppSpacing.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.s20,
            )
          : AppSpacing.all12,
      child: Row(
        children: [
          Container(
            width: primary ? 52 : 44,
            height: primary ? 52 : 44,
            decoration: BoxDecoration(
              color: enabled ? AppColors.primary25 : AppColors.grey50,
              borderRadius: AppRadius.cardSm,
            ),
            child: Icon(
              icon,
              size: primary ? 26 : 22,
              color: enabled ? AppColors.primary700 : AppColors.grey800,
            ),
          ),
          AppSpacing.gapW12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: designHeading(primary ? 20 : 16, color: heading),
                ),
                if (detail != null) ...[
                  AppSpacing.gapH4,
                  Text(
                    detail!,
                    style: designText(13, color: secondary, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
          AppSpacing.gapW8,
          Icon(
            Icons.chevron_right_rounded,
            size: primary ? 24 : 20,
            color: dark ? AppColors.primary50 : secondary,
          ),
        ],
      ),
    );
    final target = Material(
      color: dark ? AppColors.grey900 : AppColors.transparent,
      borderRadius: AppRadius.cardRadius,
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: InkWell(onTap: onTap, child: content),
      ),
    );
    final card = SizedBox(
      width: double.infinity,
      child: dark ? target : FigmaCard(padding: AppSpacing.zero, child: target),
    );
    return Padding(
      padding: AppSpacing.only(bottom: marginBottom),
      child: history == null
          ? card
          : Row(
              children: [
                Expanded(child: card),
                AppSpacing.gapW4,
                IconButton(
                  tooltip:
                      historyTooltip ??
                      context.tr(
                        'speaking.topicCatalogue.historyTooltipWithTitle',
                        args: <String, Object?>{'title': title},
                      ),
                  onPressed: history,
                  icon: const Icon(Icons.history),
                ),
              ],
            ),
    );
  }
}

