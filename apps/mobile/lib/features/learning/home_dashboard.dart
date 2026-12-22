import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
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
import 'daily_learning.dart';
import 'daily_pages.dart';
import 'learning_controller.dart';
import 'learning_pages.dart' show LearningError;
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'vocabulary_summary.dart';
import 'word_collection_pages.dart' show WordDeckCard;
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
    this.onRefresh,
    this.unreadNotificationCount = 0,
    this.displayName = 'Anna',
    this.avatarUrl,
    this.level = 'A1',
    this.learning,
    this.isActive = true,
    this.activeListenable,
    this.vocabularyWordsCount,
    this.dueVocabularyWordsCount,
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
  final Future<void> Function()? onRefresh;
  final int unreadNotificationCount;
  final ValueChanged<String> onDeck;
  final String displayName;
  final String? avatarUrl;
  final String? level;
  final LearningController? learning;
  final bool isActive;
  final ValueListenable<bool>? activeListenable;
  final int? vocabularyWordsCount;
  final int? dueVocabularyWordsCount;
  final Widget? vocabularySection;
  final Future<void> Function(Json item)? onOpenSpeakingTopic;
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
    final next = scroll.hasClients && scroll.offset > 260;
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

  int? _dueVocabularyCount() {
    if (widget.dueVocabularyWordsCount != null) {
      return widget.dueVocabularyWordsCount;
    }
    final totals = widget.learning?.vocabulary?.summary?['totals'];
    if (totals is Map) {
      final total = (totals['totalWords'] as num?)?.toInt();
      final remembered = (totals['rememberedWords'] as num?)?.toInt();
      if (total != null && remembered != null) {
        return (total - remembered).clamp(0, 999999);
      }
    }
    if (widget.learning == null) {
      return (library.totalWords - library.rememberedWords).clamp(0, 999999);
    }
    return null;
  }

  ({String primary, String? denominator}) _todayLessonsMetric() {
    if (widget.learning == null) {
      return (primary: '${model.completed.length}', denominator: '/3');
    }
    final daily = widget.learning!.daily;
    final plan = daily?.plan;
    final today = daily?.today ?? const <String, dynamic>{};
    final planTotal = (plan?['totalCount'] as num?)?.toInt() ?? 0;
    final planDone = (plan?['completedCount'] as num?)?.toInt() ?? 0;
    int? todayDone = (today['completedLessonCount'] as num?)?.toInt();
    if (todayDone == null) {
      final todayDate = today['date']?.toString();
      final days = daily?.progress?['days'];
      if (todayDate != null && days is List) {
        for (final entry in days) {
          if (entry is Map && entry['date']?.toString() == todayDate) {
            todayDone = (entry['completedLessonCount'] as num?)?.toInt();
            break;
          }
        }
      }
    }
    if (planTotal > 0) {
      final done = math.max(planDone, todayDone ?? 0);
      return (primary: '$done', denominator: '/$planTotal');
    }
    if (todayDone != null) {
      return (primary: '$todayDone', denominator: null);
    }
    return (primary: '—', denominator: null);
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
        child: RefreshIndicator(
          key: const Key('homeRefreshIndicator'),
          color: AppColors.primary700,
          onRefresh: widget.onRefresh ??
              () async {
                await widget.learning?.refresh();
              },
          child: child!,
        ),
      ),
      child: Stack(
        children: [
          LearningGradientBackdrop(
            scroll: scroll,
            scrollKey: const Key('homeBackgroundScroll'),
            extendedHero: true,
          ),
          ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            key: const PageStorageKey('preview-content-0'),
            controller: scroll,
            primary: false,
            padding: AppSpacing.fromLTRB(
              16,
              (MediaQuery.paddingOf(context).top).clamp(60, double.infinity) +
                  12,
              16,
              120,
            ),
            children: [
              Row(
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
              AppSpacing.gapH18,
              Builder(
                key: const Key('homeWeeklyCard'),
                builder: (context) {
                  final dueCount = _dueVocabularyCount();
                  final lessonsMetric = _todayLessonsMetric();
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 47,
                          child: _HomeHeroStudyRingCard(
                            key: const Key('dailyHomeMinutesStrip'),
                            daily: widget.learning?.daily,
                            fallbackGoalMinutes: model.dailyMinutes,
                            isActive: widget.isActive,
                            activeListenable: widget.activeListenable,
                          ),
                        ),
                        AppSpacing.gapW10,
                        Expanded(
                          flex: 53,
                          child: Column(
                            children: [
                              Expanded(
                                child: _HomeHeroStatTile(
                                  tileKey: const Key('homeDueVocabStatCard'),
                                  icon: Icons.style_rounded,
                                  iconBg: AppColors.emeraldMint300.withValues(
                                    alpha: 0.22,
                                  ),
                                  iconColor: AppColors.emeraldMint280,
                                  primaryValue: dueCount != null
                                      ? '$dueCount'
                                      : '—',
                                  label: 'Từ cần ôn hôm nay',
                                  onTap: (dueCount ?? 0) > 0
                                      ? onReview
                                      : onWords,
                                ),
                              ),
                              AppSpacing.gapH10,
                              Expanded(
                                child: _HomeHeroStatTile(
                                  tileKey: const Key(
                                    'homeTodayLessonsStatCard',
                                  ),
                                  icon: Icons.menu_book_rounded,
                                  iconBg: AppColors.warning50.withValues(
                                    alpha: 0.20,
                                  ),
                                  iconColor: AppColors.warning25,
                                  primaryValue: lessonsMetric.primary,
                                  denominator: lessonsMetric.denominator,
                                  label: 'Bài học hôm nay',
                                  onTap: onLesson,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              AppSpacing.gapH18,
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
              AppSpacing.gapH20,
              widget.vocabularySection ??
                  VocabularySummary(
                      library: library,
                      onReview: onReview,
                      onWords: onWords,
                      decks: SizedBox(
                        key: const Key('homeWordDecks'),
                        width: double.infinity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: AppSpacing.fromLTRB(15, 12, 15, 10),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      context.tr(
                                        'learning.home.recentDecksTitle',
                                      ),
                                      style: designHeading(14.5),
                                    ),
                                  ),
                                  InkWell(
                                    key: const Key('homeAllWordDecks'),
                                    borderRadius: AppRadius.tagRadius,
                                    onTap: onWords,
                                    child: Padding(
                                      padding: AppSpacing.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      child: Text(
                                        context.tr('learning.home.viewAll'),
                                        style: designText(
                                          12.5,
                                          weight: FontWeight.w700,
                                          color: AppColors.primary700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (library.decks.isEmpty)
                              Padding(
                                padding: AppSpacing.fromLTRB(15, 0, 15, 14),
                                child: learningBody(
                                  context.tr('learning.home.noDecksYet'),
                                ),
                              )
                            else
                              Padding(
                                padding: AppSpacing.fromLTRB(15, 0, 15, 14),
                                child: ClipRRect(
                                  borderRadius: AppRadius.mdRadius,
                                  child: SizedBox(
                                    height: 72,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      padding: EdgeInsets.zero,
                                      itemCount: library.decks.take(2).length,
                                      separatorBuilder: (_, _) =>
                                          AppSpacing.gapW10,
                                      itemBuilder: (context, idx) {
                                        final deck = library.decks
                                            .take(2)
                                            .elementAt(idx);
                                        return WordDeckCard(
                                          key: ValueKey('home-deck-${deck.id}'),
                                          deck: deck,
                                          library: library,
                                          compact: true,
                                          onTap: () => widget.onDeck(deck.id),
                                        );
                                      },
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

class _HomeHeroStudyRingCard extends StatefulWidget {
  const _HomeHeroStudyRingCard({
    super.key,
    required this.daily,
    required this.fallbackGoalMinutes,
    this.isActive = true,
    this.activeListenable,
  });

  final DailyLearningController? daily;
  final int fallbackGoalMinutes;
  final bool isActive;
  final ValueListenable<bool>? activeListenable;

  @override
  State<_HomeHeroStudyRingCard> createState() => _HomeHeroStudyRingCardState();
}

class _HomeHeroStudyRingCardState extends State<_HomeHeroStudyRingCard>
    with SingleTickerProviderStateMixin {
  static const Cubic _springCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  late final AnimationController _ctrl;
  bool _started = false;
  bool _wasActive = true;
  bool _wasRouteCurrent = true;
  double _fromFraction = 0.0;
  double _toFraction = 0.0;
  int _lastSeconds = -1;
  int _lastGoal = -1;

  bool get _isActive => widget.activeListenable?.value ?? widget.isActive;

  void _onActiveChanged() {
    final next = _isActive;
    final becameActive = !_wasActive && next;
    _wasActive = next;
    if (becameActive && mounted && _started) {
      final m = _metrics();
      final target = _visualFraction(m.seconds, m.ratio);
      _lastSeconds = m.seconds;
      _lastGoal = m.goal;
      _replay(from: 0.0, to: target);
    }
  }

  ({int seconds, int goal, double ratio, int pct, bool goalMet}) _metrics() {
    final today = widget.daily?.today ?? const <String, dynamic>{};
    final seconds = (today['activeSeconds'] as num? ?? 0).toInt();
    final goal =
        (today['dailyGoalMinutes'] as num? ??
                widget.daily?.preferences?['dailyGoalMinutes'] as num? ??
                widget.fallbackGoalMinutes)
            .toInt()
            .clamp(1, 999);
    final ratio = (seconds / (goal * 60)).clamp(0.0, 1.0);
    final pct = (ratio * 100).round();
    final goalMet = today['goalMet'] == true;
    return (
      seconds: seconds,
      goal: goal,
      ratio: ratio,
      pct: pct,
      goalMet: goalMet,
    );
  }

  double _visualFraction(int seconds, double ratio) =>
      seconds > 0 ? ratio.clamp(0.06, 1.0) : 0.0;

  void _replay({required double from, required double to}) {
    _fromFraction = from;
    _toFraction = to;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _ctrl.value = 1.0;
    } else {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    );
    _wasActive = _isActive;
    widget.activeListenable?.addListener(_onActiveChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = _metrics();
    final target = _visualFraction(m.seconds, m.ratio);
    final bool isRouteCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (!_started) {
      _started = true;
      _wasRouteCurrent = isRouteCurrent;
      _lastSeconds = m.seconds;
      _lastGoal = m.goal;
      _replay(from: 0.0, to: target);
      return;
    }
    if (!_wasRouteCurrent && isRouteCurrent && _isActive) {
      _lastSeconds = m.seconds;
      _lastGoal = m.goal;
      _replay(from: 0.0, to: target);
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _fromFraction = target;
      _toFraction = target;
      _ctrl.value = 1.0;
    }
    _wasRouteCurrent = isRouteCurrent;
  }

  @override
  void didUpdateWidget(covariant _HomeHeroStudyRingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeListenable != widget.activeListenable) {
      oldWidget.activeListenable?.removeListener(_onActiveChanged);
      widget.activeListenable?.addListener(_onActiveChanged);
    }
    final m = _metrics();
    final target = _visualFraction(m.seconds, m.ratio);
    final bool nextActive = _isActive;
    final bool becameActive = !_wasActive && nextActive;
    _wasActive = nextActive;
    final bool dataChanged = m.seconds != _lastSeconds || m.goal != _lastGoal;
    if (becameActive) {
      _lastSeconds = m.seconds;
      _lastGoal = m.goal;
      _replay(from: 0.0, to: target);
    } else if (dataChanged) {
      final double current =
          lerpDouble(
            _fromFraction,
            _toFraction,
            _springCurve.transform(_ctrl.value.clamp(0.0, 1.0)),
          ) ??
          0.0;
      _lastSeconds = m.seconds;
      _lastGoal = m.goal;
      _replay(from: current, to: target);
    }
  }

  @override
  void dispose() {
    widget.activeListenable?.removeListener(_onActiveChanged);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _metrics();
    final seconds = m.seconds;
    final goal = m.goal;
    final pct = m.pct;
    final goalMet = m.goalMet;
    final String mainTimeLabel = seconds > 0 && seconds < 60
        ? '${seconds}s'
        : '${seconds ~/ 60}';

    final double ringSize = MediaQuery.sizeOf(context).width < 350
        ? 96.0
        : 116.0;

    return Semantics(
      label: 'Thời gian học hôm nay $mainTimeLabel trên $goal phút, đạt $pct%',
      child: Padding(
        padding: AppSpacing.symmetric(horizontal: 2, vertical: 2),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            final double t = _springCurve.transform(
              _ctrl.value.clamp(0.0, 1.0),
            );
            final double animatedFraction =
                lerpDouble(_fromFraction, _toFraction, t) ?? _toFraction;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _HomeHeroStudyRingPainter(
                                animatedFraction,
                                progressRatio: goalMet ? 1.0 : m.ratio,
                              ),
                            ),
                          ),
                        ),
                      ),
                      child!,
                    ],
                  ),
                ),
                AppSpacing.gapH8,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    goalMet ? 'Đạt mục tiêu hôm nay ✓' : 'Thời gian học hôm nay',
                    key: goalMet ? const Key('dailyGoalMet') : null,
                    maxLines: 1,
                    softWrap: false,
                    style: designText(
                      12.5,
                      weight: FontWeight.w600,
                      color: goalMet
                          ? AppColors.emeraldMint300
                          : AppColors.white.withValues(alpha: 0.92),
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            );
          },
          child: Padding(
            padding: AppSpacing.all(18),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                key: const Key('dailyHomeStudyTime'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mainTimeLabel,
                    style:
                        designHeading(
                          28,
                          color: AppColors.white,
                          height: 1.0,
                        ).copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  AppSpacing.gapH3,
                  Text(
                    '/${goal}p',
                    style:
                        designText(
                          13,
                          weight: FontWeight.w600,
                          color: AppColors.white.withValues(alpha: 0.78),
                          height: 1.0,
                        ).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeroStudyRingPainter extends CustomPainter {
  const _HomeHeroStudyRingPainter(
    this.fraction, {
    required this.progressRatio,
  });
  final double fraction;
  final double progressRatio;

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 11.5;
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final Offset center = Offset(size.width / 2, size.height / 2);
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle translucent inner disk so center numerals stay crisp on the hero gradient
    canvas.drawCircle(
      center,
      radius - strokeWidth / 2,
      Paint()..color = AppColors.emeraldDeep900.withValues(alpha: 0.12),
    );

    // Bright frosted track ring that stands out cleanly against the emerald backdrop
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = AppColors.white.withValues(alpha: 0.22);
    canvas.drawCircle(center, radius, trackPaint);

    // Crisp luminous outer & inner ring borders
    final outerEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = AppColors.white.withValues(alpha: 0.36);
    canvas.drawCircle(center, radius + strokeWidth / 2 - 0.5, outerEdgePaint);

    final innerEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = AppColors.white.withValues(alpha: 0.18);
    canvas.drawCircle(center, radius - strokeWidth / 2 + 0.5, innerEdgePaint);

    final clamped = fraction.clamp(0.0, 1.0);
    if (clamped > 0.002) {
      const double startAngle = -math.pi / 2;
      final double sweepAngle = 2 * math.pi * clamped;

      // Semantic tier palette: <50% orange, 50..79% blue, >=80% green
      final (List<Color> arcColors, Color glowColor) = progressRatio >= 0.8
          ? (
              const [
                AppColors.emeraldMid,
                AppColors.emeraldMint300,
                AppColors.emeraldMint280,
                AppColors.emeraldMid,
              ],
              AppColors.emeraldMint300.withValues(alpha: 0.38),
            )
          : progressRatio >= 0.5
          ? (
              const [
                AppColors.blue500,
                AppColors.blue300,
                AppColors.blue125,
                AppColors.blue500,
              ],
              AppColors.blue500.withValues(alpha: 0.44),
            )
          : (
              const [
                AppColors.amber500,
                AppColors.warning200,
                AppColors.amber140,
                AppColors.amber500,
              ],
              AppColors.amber500.withValues(alpha: 0.42),
            );

      // Soft luminous glow behind the progress arc
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth + 4.0
        ..color = glowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5);
      canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

      // Rich sweep-gradient active arc
      final Shader shader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 2,
        colors: arcColors,
        stops: const [0.0, 0.45, 0.85, 1.0],
        transform: const GradientRotation(startAngle),
      ).createShader(rect);

      final activePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth
        ..shader = shader;
      canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);

      // Crisp luminous cap dot at the leading tip of the arc
      final double tipAngle = startAngle + sweepAngle;
      final Offset tipCenter = Offset(
        center.dx + radius * math.cos(tipAngle),
        center.dy + radius * math.sin(tipAngle),
      );
      canvas.drawCircle(
        tipCenter,
        strokeWidth * 0.24,
        Paint()..color = AppColors.white.withValues(alpha: 0.90),
      );
    }
  }

  @override
  bool shouldRebuildSemantics(_HomeHeroStudyRingPainter oldDelegate) => false;

  @override
  bool shouldRepaint(_HomeHeroStudyRingPainter old) =>
      old.fraction != fraction || old.progressRatio != progressRatio;
}

class _HomeHeroStatTile extends StatelessWidget {
  const _HomeHeroStatTile({
    required this.tileKey,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.primaryValue,
    this.denominator,
    required this.label,
    this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String primaryValue;
  final String? denominator;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.cardLgRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.white.withValues(alpha: 0.17),
                AppColors.white.withValues(alpha: 0.11),
              ],
            ),
            borderRadius: AppRadius.cardLgRadius,
            border: AppBorders.solid(AppColors.white.withValues(alpha: 0.24)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: tileKey,
              borderRadius: AppRadius.cardLgRadius,
              onTap: onTap,
              child: Padding(
                padding: AppSpacing.fromLTRB(12, 11, 10, 11),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: iconBg,
                            borderRadius: AppRadius.smRadius,
                          ),
                          alignment: Alignment.center,
                          child: Icon(icon, size: 17, color: iconColor),
                        ),
                        AppSpacing.gapW9,
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: primaryValue,
                                    style:
                                        designHeading(
                                          22,
                                          color: AppColors.white,
                                          height: 1.0,
                                        ).copyWith(
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  if (denominator != null)
                                    TextSpan(
                                      text: denominator,
                                      style:
                                          designText(
                                            13,
                                            weight: FontWeight.w600,
                                            color: AppColors.white.withValues(
                                              alpha: 0.72,
                                            ),
                                            height: 1.0,
                                          ).copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                ],
                              ),
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.white.withValues(alpha: 0.52),
                        ),
                      ],
                    ),
                    AppSpacing.gapH7,
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: designText(
                          12,
                          weight: FontWeight.w600,
                          color: AppColors.white.withValues(alpha: 0.90),
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
