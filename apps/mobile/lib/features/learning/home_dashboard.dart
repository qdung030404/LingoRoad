import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../level_up/level_up_milestone_banner.dart';
import '../level_up/level_up_models.dart';
import 'daily_pages.dart';
import 'learning_controller.dart';
import 'learning_pages.dart' show LearningError;
import 'learning_repository.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'vocabulary_summary.dart';
import 'word_collection_pages.dart' show WordStatistic, WordDeckCard;
import 'word_library.dart';

String homeGreeting(DateTime now, {BuildContext? context}) {
  final hour = now.hour;
  final String key;
  if (hour >= 5 && hour < 12) {
    key = 'learning.home.greetingMorning';
  } else if (hour >= 12 && hour < 18) {
    key = 'learning.home.greetingAfternoon';
  } else {
    key = 'learning.home.greetingEvening';
  }
  return context != null ? context.tr(key) : AppLocalizations.current.tr(key);
}

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({
    super.key,
    required this.model,
    required this.library,
    required this.onProfile,
    required this.onLesson,
    required this.onGrammar,
    required this.onWords,
    required this.onReview,
    required this.onDeck,
    this.onNotifications,
    this.unreadNotificationCount = 0,
    this.displayName = 'Anna',
    this.avatarUrl,
    this.level = 'A1',
    this.learning,
    this.vocabularyWordsCount,
    this.vocabularySection,
    this.onOpenSpeakingTopic,
    this.onOpenWritingItem,
    this.levelUpBanner,
    this.onOpenLevelUp,
  });
  final PreviewModel model;
  final WordLibrary library;
  final VoidCallback onProfile, onLesson, onGrammar, onWords, onReview;
  final VoidCallback? onNotifications;
  final int unreadNotificationCount;
  final ValueChanged<String> onDeck;
  final String displayName;
  final String? avatarUrl;
  final String? level;
  final LearningController? learning;
  final int? vocabularyWordsCount;
  final Widget? vocabularySection;
  final Future<void> Function(String topicId)? onOpenSpeakingTopic;
  final Future<void> Function(String itemId)? onOpenWritingItem;
  final LevelUpBannerInfo? levelUpBanner;
  final VoidCallback? onOpenLevelUp;

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  static final SystemUiOverlayStyle _lightStatusOverlay = SystemUiOverlayStyle
      .light
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );
  static final SystemUiOverlayStyle _darkStatusOverlay = SystemUiOverlayStyle
      .dark
      .copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

  final scroll = ScrollController();
  final ValueNotifier<bool> _darkStatusBar = ValueNotifier<bool>(false);

  PreviewModel get model => widget.model;
  WordLibrary get library => widget.library;
  VoidCallback get onProfile => widget.onProfile;
  VoidCallback get onLesson => widget.onLesson;
  VoidCallback get onGrammar => widget.onGrammar;
  VoidCallback get onWords => widget.onWords;
  VoidCallback get onReview => widget.onReview;

  @override
  void initState() {
    super.initState();
    scroll.addListener(_onScroll);
  }

  void _onScroll() {
    final next = scroll.hasClients && scroll.offset > 180;
    if (mounted && next != _darkStatusBar.value) {
      _darkStatusBar.value = next;
    }
  }

  @override
  void dispose() {
    scroll.removeListener(_onScroll);
    _darkStatusBar.dispose();
    scroll.dispose();
    super.dispose();
  }

  String _weeklyActiveMinutesLabel() {
    final days = learningItems(widget.learning?.daily?.progress?['days']);
    if (days.isEmpty) return '—';
    final seconds = days.fold<num>(
      0,
      (sum, day) => sum + ((day['activeSeconds'] as num?) ?? 0),
    );
    return context.tr(
      'learning.home.minutesValue',
      args: <String, Object?>{'minutes': seconds ~/ 60},
    );
  }

  Widget _initialAvatarCircle(String initial) => Container(
    width: 63,
    height: 63,
    decoration: const BoxDecoration(
      color: AppColors.primary50,
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: Text(initial, style: designHeading(24, color: AppColors.primary700)),
  );

  Widget _buildHeaderAvatar() {
    final trimmed = widget.avatarUrl?.trim() ?? '';
    if (widget.learning == null && trimmed.isEmpty) {
      return const ClipOval(child: FigmaAsset('home-v2/imgEllipse5', size: 68));
    }
    final name = widget.displayName.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'L';
    final avatarCacheWidth =
        (63 *
                (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0).clamp(
                  1.0,
                  3.0,
                ))
            .round();
    return Container(
      width: 68,
      height: 68,
      padding: AppSpacing.all2_5,
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        shape: BoxShape.circle,
        boxShadow: AppShadows.single(
          color: AppColors.emeraldMist20,
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ),
      child: ClipOval(
        child: trimmed.isNotEmpty
            ? Image.network(
                trimmed,
                width: 63,
                height: 63,
                cacheWidth: avatarCacheWidth,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initialAvatarCircle(initial),
              )
            : _initialAvatarCircle(initial),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _darkStatusBar,
      builder: (context, dark, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? _darkStatusOverlay : _lightStatusOverlay,
        child: child!,
      ),
      child: Stack(
        children: [
          LearningGradientBackdrop(
            scroll: scroll,
            scrollKey: const Key('homeBackgroundScroll'),
          ),
          ListView(
            key: const PageStorageKey('preview-content-0'),
            controller: scroll,
            primary: false,
            padding: AppSpacing.fromLTRB(8, (MediaQuery.paddingOf(context).top).clamp(60, double.infinity) +
                  12, 8, 120),
            children: [
              Padding(
                padding: AppSpacing.horizontalSm,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Semantics(
                      button: true,
                      label: context.tr('learning.home.accountLabel'),
                      child: InkWell(
                        key: const Key('previewAvatar'),
                        onTap: onProfile,
                        customBorder: const CircleBorder(),
                        child: _buildHeaderAvatar(),
                      ),
                    ),
                    AppSpacing.gapW14,
                    Expanded(
                      child: Column(
                        key: const Key('homeGreeting'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${homeGreeting(vietnamNow(), context: context)},',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              18,
                              weight: FontWeight.w600,
                              color: AppColors.white.withValues(alpha: 0.94),
                              height: 1.2,
                            ),
                          ),
                          AppSpacing.gapH3,
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  widget.displayName,
                                  key: const Key('homeGreetingName'),
                                  maxLines: 1,
                                  style: designHeading(
                                    34,
                                    color: AppColors.white,
                                    height: 1.12,
                                  ).copyWith(fontWeight: FontWeight.w800),
                                ),
                                AppSpacing.gapW8,
                                ExcludeSemantics(
                                  child: Image.asset(
                                    'assets/illustrations/roleplay-friend.png',
                                    key: const Key('homeGreetingWaveIcon'),
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.contain,
                                    cacheWidth: 160,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapW12,
                    Semantics(
                      button: true,
                      label: widget.unreadNotificationCount > 0
                          ? context.tr(
                              'learning.home.notificationsUnreadLabel',
                              args: <String, Object?>{
                                'count': widget.unreadNotificationCount,
                              },
                            )
                          : context.tr('learning.home.notificationsLabel'),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Stack(
                          clipBehavior: Clip.none,
                          fit: StackFit.expand,
                          children: [
                            IconButton(
                              key: const Key('homeNotificationButton'),
                              tooltip: context.tr(
                                'learning.home.notificationsLabel',
                              ),
                              onPressed: widget.onNotifications,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.grey0.withValues(
                                  alpha: .13,
                                ),
                                foregroundColor: AppColors.grey0,
                                side: AppBorders.side(AppColors.grey0.withValues(alpha: .3)),
                              ),
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                size: 25,
                              ),
                            ),
                            if (widget.unreadNotificationCount > 0)
                              Positioned(
                                top: -2,
                                right: -2,
                                child: ExcludeSemantics(
                                  child: IgnorePointer(
                                    child: Container(
                                      key: const Key('homeNotificationBadge'),
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      padding: AppSpacing.symmetric(horizontal: 4),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: AppColors.error200,
                                        borderRadius: AppRadius.pill,
                                        border: AppBorders.solid(AppColors.primary900, width: 1.5),
                                      ),
                                      child: Text(
                                        widget.unreadNotificationCount > 9
                                            ? '9+'
                                            : '${widget.unreadNotificationCount}',
                                        style: designText(
                                          10,
                                          weight: FontWeight.w700,
                                          color: AppColors.white,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapH20,
              Container(
                padding: AppSpacing.allSm,
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.dialogRadius,
                ),
                child: Column(
                  children: [
                    DashboardCard(
                      key: const Key('homeWeeklyCard'),
                      padding: AppSpacing.allMd,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.learning?.daily != null) ...[
                            DailyStudyMinutesStrip(
                              daily: widget.learning!.daily!,
                            ),
                            AppSpacing.gapH12,
                          ] else if (widget.learning != null) ...[
                            learningBody(
                              context.tr('learning.home.activityNote'),
                              size: 12,
                            ),
                            AppSpacing.gapH12,
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: WordStatistic(
                                  context.tr('learning.home.statVocabulary'),
                                  widget.learning == null
                                      ? '35'
                                      : '${widget.vocabularyWordsCount ?? '—'}',
                                  'imgVuesaxBulkNote2',
                                ),
                              ),
                              AppSpacing.gapW8,
                              Expanded(
                                child: WordStatistic(
                                  context.tr('learning.home.statLessons'),
                                  widget.learning == null
                                      ? '12'
                                      : '${widget.learning!.summary['completedLessonCount'] ?? '—'}',
                                  'imgVuesaxBulkBook',
                                ),
                              ),
                              AppSpacing.gapW8,
                              Expanded(
                                child: WordStatistic(
                                  widget.learning == null
                                      ? context.tr('learning.home.statTime')
                                      : context.tr(
                                          'learning.home.statSevenDays',
                                        ),
                                  widget.learning == null
                                      ? context.tr(
                                          'learning.home.sampleDuration',
                                        )
                                      : _weeklyActiveMinutesLabel(),
                                  'imgVuesaxBulkTimer',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapH24,
                    if (widget.learning != null) ...[
                      if (widget.learning!.daily != null)
                        DailyPlanCard(
                          learning: widget.learning!,
                          showActivitySummary: false,
                          defaultCefrLevel: widget.level,
                          onReviewVocabulary: onReview,
                          onOpenSpeakingTopic: widget.onOpenSpeakingTopic,
                          onOpenWritingItem: widget.onOpenWritingItem,
                        ),
                      if (widget.levelUpBanner != null &&
                          widget.onOpenLevelUp != null) ...[
                        if (widget.learning!.daily != null)
                          AppSpacing.gapH24,
                        LevelUpHomeCard(
                          banner: widget.levelUpBanner!,
                          onOpenHub: widget.onOpenLevelUp!,
                        ),
                      ],
                      // Chỉ dự phòng khi không có lộ trình ngày (daily == null)
                      if (widget.learning!.daily == null) ...[
                        if (widget.levelUpBanner != null &&
                            widget.onOpenLevelUp != null)
                          AppSpacing.gapH24,
                        DashboardCard(
                          padding: AppSpacing.allMd,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              learningHeading(
                                context.tr(
                                  'learning.home.continueLearningTitle',
                                ),
                                size: 24,
                              ),
                              AppSpacing.gapH16,
                              if (widget.learning!.loading &&
                                  widget.learning!.lessons.isEmpty)
                                const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              if (widget.learning!.error != null)
                                LearningError(
                                  widget.learning!.error!,
                                  retry: widget.learning!.refresh,
                                ),
                              learningHeading(
                                widget.learning!.continueLesson?.title ??
                                    (widget.learning!.daily?.plan != null &&
                                            widget
                                                    .learning!
                                                    .daily!
                                                    .plan!['totalCount'] !=
                                                0
                                        ? context.tr(
                                            'learning.home.todayPlanCompleted',
                                          )
                                        : widget.learning!.loading
                                        ? context.tr(
                                            'learning.home.loadingNextLesson',
                                          )
                                        : context.tr(
                                            'learning.home.noNextLesson',
                                          )),
                              ),
                              AppSpacing.gapH8,
                              learningBody(
                                widget.learning!.continueLesson?.description ??
                                    context.tr(
                                      'learning.home.chooseMoreLessonsHint',
                                    ),
                              ),
                              AppSpacing.gapH16,
                              CustomAppButton(
                                key: const Key('learningContinue'),
                                text: widget.learning!.continueLesson == null
                                    ? context.tr('learning.home.viewLessons')
                                    : context.tr(
                                        'learning.home.continueLearningTitle',
                                      ),
                                onPressed: onLesson,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else ...[
                      DashboardCard(
                        child: Column(
                          children: [
                            _header(
                              context.tr('learning.home.continueLearningTitle'),
                            ),
                            Padding(
                              padding: AppSpacing.allMd,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  learningHeading(
                                    'Greetings and introductions',
                                    size: 24,
                                  ),
                                  AppSpacing.gapH6,
                                  learningBody(
                                    context.tr(
                                      'learning.home.sampleLessonSubtitle',
                                    ),
                                  ),
                                  AppSpacing.gapH12,
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      LearningPill(
                                        context.tr(
                                          'learning.home.sampleWordsCount',
                                        ),
                                        small: true,
                                        icon: const FigmaAsset(
                                          'home/imgVuesaxLinearTaskSquare',
                                          size: 20,
                                        ),
                                      ),
                                      LearningPill(
                                        context.tr(
                                          'learning.home.sampleTenMinutes',
                                        ),
                                        small: true,
                                        icon: const FigmaAsset(
                                          'home/imgVuesaxLinearTimer',
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                  AppSpacing.gapH24,
                                  _progress(
                                    model.completed.contains('vocabulary')
                                        ? 1
                                        : .32,
                                  ),
                                  AppSpacing.gapH24,
                                  CustomAppButton(
                                    text: context.tr(
                                      'learning.home.continueLearningTitle',
                                    ),
                                    onPressed: onLesson,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.gapH24,
                      DashboardCard(
                        child: Column(
                          children: [
                            Padding(
                              padding: AppSpacing.fromLTRB(16, 24, 16, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  learningHeading(
                                    context.tr('learning.home.todayPlanTitle'),
                                    size: 24,
                                  ),
                                  AppSpacing.gapH10,
                                  _progress(
                                    model.completed.isEmpty
                                        ? .32
                                        : (model.completed.length / 3).clamp(
                                            0,
                                            1,
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: AppColors.grey100),
                            Padding(
                              padding: AppSpacing.allMd,
                              child: Column(
                                children: [
                                  for (var i = 0; i < 3; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 24,
                                        color: AppColors.grey100,
                                      ),
                                    InkWell(
                                      onTap: i == 0 ? onLesson : onGrammar,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          PreviewCheck(
                                            checked:
                                                i == 0 ||
                                                model.completed.contains(
                                                  'grammar',
                                                ),
                                            size: 20,
                                          ),
                                          AppSpacing.gapW8,
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                learningHeading(
                                                  [
                                                    'Greetings and introductions',
                                                    'Subject pronouns and verb to be',
                                                    "Pronouns and the Verb 'To Be'",
                                                  ][i],
                                                  size: 18,
                                                ),
                                                AppSpacing.gapH4,
                                                learningBody(
                                                  i == 0
                                                      ? context.tr(
                                                          'learning.home.sampleVocabDuration',
                                                        )
                                                      : context.tr(
                                                          'learning.home.sampleGrammarDuration',
                                                        ),
                                                ),
                                              ],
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
                    ],
                  ],
                ),
              ),
              AppSpacing.gapH24,
              Padding(
                padding: AppSpacing.horizontalSm,
                child:
                    widget.vocabularySection ??
                    VocabularySummary(
                      library: library,
                      onReview: onReview,
                      onWords: onWords,
                      decks: SizedBox(
                        key: const Key('homeWordDecks'),
                        width: double.infinity,
                        child: Padding(
                          padding: AppSpacing.fromLTRB(16, 12, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      context.tr(
                                        'learning.home.recentDecksTitle',
                                      ),
                                      style: designHeading(18),
                                    ),
                                  ),
                                  InkWell(
                                    key: const Key('homeAllWordDecks'),
                                    borderRadius: AppRadius.tagRadius,
                                    onTap: onWords,
                                    child: Padding(
                                      padding: AppSpacing.symmetric(horizontal: 6, vertical: 6),
                                      child: Text(
                                        context.tr('learning.home.viewAll'),
                                        style: designText(
                                          14.5,
                                          weight: FontWeight.w700,
                                          color: AppColors.primary700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              AppSpacing.gapH12,
                              if (library.decks.isEmpty)
                                learningBody(
                                  context.tr('learning.home.noDecksYet'),
                                ),
                              for (final (idx, deck)
                                  in library.decks.take(2).indexed) ...[
                                if (idx > 0) AppSpacing.gapH10,
                                WordDeckCard(
                                  key: ValueKey('home-deck-${deck.id}'),
                                  deck: deck,
                                  library: library,
                                  compact: true,
                                  onTap: () => widget.onDeck(deck.id),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _header(String text) => Container(
    width: double.infinity,
    padding: AppSpacing.fromLTRB(16, 24, 16, 12),
    decoration: const BoxDecoration(
      border: Border(bottom: AppBorders.subtleSide),
    ),
    child: learningHeading(text, size: 24),
  );

  Widget _progress(double value) => Row(
    children: [
      Expanded(
        child: LinearProgressIndicator(
          value: value,
          minHeight: 6,
          borderRadius: AppRadius.pill,
          color: AppColors.primary500,
          backgroundColor: AppColors.grey100,
        ),
      ),
      AppSpacing.gapW8,
      Text(
        '${(value * 100).round()}%',
        style: designText(12, color: AppColors.grey800),
      ),
    ],
  );
}

class PreviewCheck extends StatelessWidget {
  const PreviewCheck({
    super.key,
    required this.checked,
    this.size = 20,
    this.focused = false,
  });
  final bool checked, focused;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: checked ? AppColors.primary500 : AppColors.white,
      borderRadius: size == 24 ? AppRadius.xsRadius : AppRadius.xxsRadius,
      border: AppBorders.solid(checked || focused ? AppColors.primary500 : AppColors.grey200),
    ),
    child: checked
        ? Padding(
            padding: AppSpacing.all(size * .2),
            child: const FigmaAsset(
              'reading/imgCheck',
              size: 12,
              colorFilter: ColorFilter.mode(AppColors.white, BlendMode.srcIn),
            ),
          )
        : null,
  );
}
