import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../learning/learning_widgets.dart';
import '../learning/writing_chrome_widgets.dart';
import '../vocabulary/lesson_vocabulary_section.dart';
import 'speaking_controller.dart';
import 'speaking_repository.dart';

part 'conversation_preparation_widgets.dart';

class ConversationPreparation extends StatefulWidget {
  const ConversationPreparation({
    super.key,
    required this.controller,
    required this.topicId,
    this.onStart,
    this.activities,
    this.loadTopic,
    this.pageTitleOverride,
    this.heroBadgeLabel,
    this.heroCartoonAsset,
    this.onOpenHistory,
    this.historyButtonKey,
    this.historyTooltip,
    this.bottomBarBuilder,
  });

  final SpeakingController controller;
  final String topicId;
  final ValueChanged<Json>? onStart;
  final Widget Function(Json)? activities;
  final Future<Json> Function()? loadTopic;
  final String? pageTitleOverride;
  final String? heroBadgeLabel;
  final String? heroCartoonAsset;
  final VoidCallback? onOpenHistory;
  final Key? historyButtonKey;
  final String? historyTooltip;
  final Widget Function(Json)? bottomBarBuilder;

  @override
  State<ConversationPreparation> createState() =>
      _ConversationPreparationState();
}

class _ConversationPreparationState extends State<ConversationPreparation> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;
  late Future<Json> topic;

  Future<Json> load() async {
    try {
      if (widget.loadTopic != null) {
        return await widget.loadTopic!();
      }
      return await widget.controller.repository.conversationTopic(
        widget.topicId,
      );
    } catch (_) {
      return {'loadError': true};
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    topic = load();
  }

  void _onScroll() {
    final next = _scrollController.hasClients && _scrollController.offset > 68;
    if (mounted && next != _scrolled) {
      setState(() => _scrolled = next);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle =
        widget.pageTitleOverride ??
        (widget.activities == null
            ? context.tr('speaking.prep.title')
            : context.tr('speaking.prep.speakingTitle'));
    final canPop = Navigator.of(context).canPop();

    return FutureBuilder<Json>(
      future: topic,
      builder: (context, snapshot) {
        if (!widget.controller.active ||
            snapshot.connectionState != ConnectionState.done ||
            snapshot.data?['loadError'] == true) {
          return Scaffold(
            backgroundColor: AppColors.grey25,
            appBar: AppBar(
              backgroundColor: AppColors.grey25,
              scrolledUnderElevation: 0,
              titleTextStyle: designHeading(18),
              title: Text(pageTitle),
            ),
            body: !widget.controller.active
                ? Center(child: Text(context.tr('errors.api.sessionChanged')))
                : snapshot.connectionState != ConnectionState.done
                ? const Center(child: CircularProgressIndicator())
                : Center(
                    child: Padding(
                      padding: AppSpacing.allLg,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          learningBody(
                            context.tr('speaking.prep.loadError'),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              topic = load();
                            }),
                            child: Text(context.tr('common.actions.retry')),
                          ),
                        ],
                      ),
                    ),
                  ),
          );
        }

        final data = snapshot.data!;
        final preparation = Map<String, dynamic>.from(
          data['preparation'] as Map? ?? {},
        );
        final roleplay = Map<String, dynamic>.from(
          (data['roleplay'] ?? preparation['roleplay']) as Map? ?? {},
        );
        final questions = widget.heroCartoonAsset != null
            ? const []
            : (data['hints'] as List? ?? []);
        final topicTitle = data['title']?.toString() ?? data['text'].toString();
        final goalText =
            roleplay['goalVi']?.toString() ??
            preparation['goal']?.toString() ??
            context.tr('speaking.prep.defaultGoal');
        final heroImageUrl =
            (data['imageUrl'] ?? preparation['sceneImageUrl'])?.toString() ??
            topicIllustrationAsset(topicTitle);

        return LookupScope(
          defaultSource: 'speaking',
          cefr: data['cefrLevel']?.toString(),
          vocabulary: widget.controller.vocabulary,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                (_scrolled
                        ? SystemUiOverlayStyle.dark
                        : SystemUiOverlayStyle.light)
                    .copyWith(
                      statusBarColor: AppColors.transparent,
                      systemNavigationBarColor:
                          (widget.activities == null ||
                              widget.bottomBarBuilder != null)
                          ? AppColors.white
                          : AppColors.grey25,
                      systemNavigationBarIconBrightness: Brightness.dark,
                    ),
            child: Scaffold(
              backgroundColor: AppColors.grey25,
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isNarrow = constraints.maxWidth < 340;
                              return SingleChildScrollView(
                                controller: _scrollController,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Stage 1: Edge-to-edge Cover Photo + Scrim + Centered Title & Goal
                                    Stack(
                                      children: [
                                        Positioned.fill(
                                          child: widget.heroCartoonAsset != null
                                              ? const DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topCenter,
                                                      end:
                                                          Alignment.bottomCenter,
                                                      colors: [
                                                        AppColors.emeraldDeep950,
                                                        AppColors.emeraldDeep750,
                                                        AppColors.emeraldDeep650,
                                                        AppColors.emeraldDeep550,
                                                      ],
                                                      stops: [
                                                        0.0,
                                                        0.38,
                                                        0.75,
                                                        1.0,
                                                      ],
                                                    ),
                                                  ),
                                                )
                                              : Stack(
                                                  fit: StackFit.expand,
                                                  children: [
                                                    LearningMediaImage(
                                                      key: const ValueKey(
                                                        'conversation-prep-hero-image',
                                                      ),
                                                      imageUrl: heroImageUrl,
                                                      width: double.infinity,
                                                      fit: BoxFit.cover,
                                                      semanticLabel: topicTitle,
                                                    ),
                                                    const DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        gradient: LinearGradient(
                                                          begin:
                                                              Alignment.topCenter,
                                                          end: Alignment
                                                              .bottomCenter,
                                                          colors: [
                                                            AppColors.forestInk48,
                                                            AppColors.forestInk05,
                                                            AppColors.emeraldGlass27,
                                                            AppColors.emeraldGlass76,
                                                            AppColors.emeraldGlass96,
                                                            AppColors.emeraldDeep550,
                                                          ],
                                                          stops: [
                                                            0.0,
                                                            0.22,
                                                            0.46,
                                                            0.68,
                                                            0.88,
                                                            1.0,
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                        SafeArea(
                                          bottom: false,
                                          child: Align(
                                            alignment: Alignment.topCenter,
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 560,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  AppSpacing.gapH52,
                                                  if (widget.heroCartoonAsset !=
                                                      null) ...[
                                                    AppSpacing.gapH12,
                                                    Center(
                                                      child: Container(
                                                        width: isNarrow
                                                            ? 82
                                                            : 92,
                                                        height: isNarrow
                                                            ? 82
                                                            : 92,
                                                        padding: AppSpacing.all10,
                                                        decoration: BoxDecoration(
                                                          color: AppColors.white14,
                                                          shape:
                                                              BoxShape.circle,
                                                          border: AppBorders.solid(
                                                            AppColors.white25,
                                                          ),
                                                        ),
                                                        child: Image.asset(
                                                          widget
                                                              .heroCartoonAsset!,
                                                          fit: BoxFit.contain,
                                                          cacheWidth: 256,
                                                        ),
                                                      ),
                                                    ),
                                                    AppSpacing.gapH12,
                                                  ] else
                                                    AppSpacing.gapH(
                                                      isNarrow ? 96 : 116,
                                                    ),
                                                  Padding(
                                                    padding: AppSpacing.fromLTRB(
                                                      AppSpacing.s20,
                                                      0,
                                                      AppSpacing.s20,
                                                      AppSpacing.xs,
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .center,
                                                      children: [
                                                        Container(
                                                          padding: AppSpacing.badgePadding,
                                                          decoration: BoxDecoration(
                                                            color: AppColors.white17,
                                                            borderRadius:
                                                                AppRadius.pill,
                                                            border: AppBorders.solid(
                                                              AppColors.white28,
                                                            ),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                widget.heroCartoonAsset !=
                                                                        null
                                                                    ? Icons
                                                                          .theater_comedy_outlined
                                                                    : Icons
                                                                          .forum_outlined,
                                                                size: 13.5,
                                                                color: AppColors.white,
                                                              ),
                                                              AppSpacing.gapW5,
                                                              Flexible(
                                                                child: Text(
                                                                  widget.heroBadgeLabel ??
                                                                      (widget.activities ==
                                                                              null
                                                                          ? context.tr(
                                                                              'speaking.prep.heroBeforeStart',
                                                                            )
                                                                          : context.tr(
                                                                              'speaking.prep.heroSpeakingTopic',
                                                                            )),
                                                                  style: designText(
                                                                    11,
                                                                    weight:
                                                                        FontWeight
                                                                            .w700,
                                                                    color: AppColors.white,
                                                                    height: 1.2,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        AppSpacing.gapH10,
                                                        Text(
                                                          topicTitle,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style:
                                                              designHeading(
                                                                isNarrow
                                                                    ? 22
                                                                    : 25,
                                                                color: AppColors.white,
                                                                height: 1.25,
                                                              ).copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                shadows: const [
                                                                  Shadow(
                                                                    color: AppColors.forestCanopy24,
                                                                    blurRadius:
                                                                        10,
                                                                    offset:
                                                                        Offset(
                                                                          0,
                                                                          2,
                                                                        ),
                                                                  ),
                                                                ],
                                                              ),
                                                        ),
                                                        AppSpacing.gapH8,
                                                        Text(
                                                          goalText,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: designText(
                                                            14.5,
                                                            weight:
                                                                FontWeight.w500,
                                                            color: AppColors.white93,
                                                            height: 1.45,
                                                          ),
                                                        ),
                                                        if (widget.activities ==
                                                            null) ...[
                                                          AppSpacing.gapH12,
                                                          Container(
                                                            padding: AppSpacing.pillMdPadding,
                                                            decoration:
                                                                const BoxDecoration(
                                                                  color: AppColors.white14,
                                                                  borderRadius:
                                                                      AppRadius
                                                                          .pill,
                                                                ),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                const Icon(
                                                                  Icons
                                                                      .schedule_rounded,
                                                                  size: 16,
                                                                  color: AppColors.white,
                                                                ),
                                                                AppSpacing.gapW6,
                                                                Flexible(
                                                                  child: Text(
                                                                    context.tr(
                                                                      'speaking.prep.durationHint',
                                                                    ),
                                                                    style: designText(
                                                                      12.5,
                                                                      weight: FontWeight
                                                                          .w600,
                                                                      color: AppColors.white,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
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
                                      ],
                                    ),
                                    // Stage 2: Seamless S-Curve Emerald-to-Light Dissolve + Body Content
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        const Positioned(
                                          top: -1,
                                          left: 0,
                                          right: 0,
                                          height: 190,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  AppColors.emeraldDeep550,
                                                  AppColors.emeraldDeep350,
                                                  AppColors.emeraldSoft500,
                                                  AppColors.emeraldMint350,
                                                  AppColors.mint200,
                                                  AppColors.mint100,
                                                  AppColors.grey25,
                                                ],
                                                stops: [
                                                  0.0,
                                                  0.20,
                                                  0.40,
                                                  0.58,
                                                  0.75,
                                                  0.89,
                                                  1.0,
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Align(
                                          alignment: Alignment.topCenter,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 560,
                                            ),
                                            child: Padding(
                                              padding: AppSpacing.fromLTRB(
                                                AppSpacing.md,
                                                AppSpacing.md,
                                                AppSpacing.md,
                                                AppSpacing.lg,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  if (widget.activities !=
                                                      null) ...[
                                                    widget.activities!(data),
                                                    AppSpacing.gapH20,
                                                    learningHeading(
                                                      context.tr(
                                                        'speaking.prep.studyMaterialsHeading',
                                                      ),
                                                      size: 18,
                                                    ),
                                                    AppSpacing.gapH12,
                                                  ],
                                                  ConversationStudyMaterials(
                                                    controller:
                                                        widget.controller,
                                                    preparation: preparation,
                                                    questions: questions,
                                                    collapsible:
                                                        widget.activities !=
                                                        null,
                                                    tipsTitle:
                                                        widget.activities ==
                                                            null
                                                        ? context.tr(
                                                            'speaking.prep.howToPractice',
                                                          )
                                                        : context.tr(
                                                            'speaking.prep.tipsTitle',
                                                          ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: PracticeOverlayTopBar(
                              scrolled: _scrolled,
                              topBarTitle: pageTitle,
                              scrolledTitle: topicTitle,
                              onBack: canPop
                                  ? () => Navigator.of(context).pop()
                                  : null,
                              onOpenHistory: widget.onOpenHistory,
                              historyCount: 0,
                              disableAnimations: MediaQuery.disableAnimationsOf(
                                context,
                              ),
                              historyButtonKey:
                                  widget.historyButtonKey ??
                                  const Key('writingTopicHistoryButton'),
                              historyTooltip:
                                  widget.historyTooltip ??
                                  context.tr(
                                    'speaking.prep.topicHistoryTooltip',
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.bottomBarBuilder != null)
                      widget.bottomBarBuilder!(data)
                    else if (widget.activities == null)
                      Container(
                        width: double.infinity,
                        padding: AppSpacing.allMd,
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          border: Border(
                            top: AppBorders.subtleSide,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              data['enabled'] == true
                                  ? context.tr('speaking.prep.micControlHint')
                                  : context.tr('speaking.prep.pausedHint'),
                              style: designText(12, color: AppColors.grey800),
                              textAlign: TextAlign.center,
                            ),
                            AppSpacing.gapH10,
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.grey900,
                                  foregroundColor: AppColors.white,
                                  minimumSize: const Size.fromHeight(52),
                                  padding: AppSpacing.inputPadding,
                                ),
                                onPressed:
                                    data['enabled'] == true &&
                                        widget.controller.active
                                    ? () => widget.onStart?.call(data)
                                    : null,
                                icon: const Icon(Icons.mic_rounded),
                                label: Text(
                                  context.tr(
                                    'speaking.prep.startConversation',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
