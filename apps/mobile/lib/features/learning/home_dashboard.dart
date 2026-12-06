import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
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

String homeGreeting(DateTime now) {
  final hour = now.hour;
  if (hour >= 5 && hour < 12) return 'Chào buổi sáng';
  if (hour >= 12 && hour < 18) return 'Chào buổi chiều';
  return 'Chào buổi tối';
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
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.grey25,
        systemNavigationBarIconBrightness: Brightness.dark,
      );
  static final SystemUiOverlayStyle _darkStatusOverlay = SystemUiOverlayStyle
      .dark
      .copyWith(
        statusBarColor: Colors.transparent,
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
    return '${seconds ~/ 60} phút';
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
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: Color(0x33081E11),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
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
            padding: EdgeInsets.fromLTRB(
              8,
              (MediaQuery.paddingOf(context).top).clamp(60, double.infinity) +
                  12,
              8,
              120,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Tài khoản',
                      child: InkWell(
                        key: const Key('previewAvatar'),
                        onTap: onProfile,
                        customBorder: const CircleBorder(),
                        child: _buildHeaderAvatar(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        key: const Key('homeGreeting'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${homeGreeting(vietnamNow())},',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              18,
                              weight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.94),
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 3),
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
                                    color: Colors.white,
                                    height: 1.12,
                                  ).copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(width: 8),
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
                    const SizedBox(width: 12),
                    Semantics(
                      button: true,
                      label: widget.unreadNotificationCount > 0
                          ? 'Thông báo, ${widget.unreadNotificationCount} chưa đọc'
                          : 'Thông báo',
                      child: SizedBox.square(
                        dimension: 48,
                        child: Stack(
                          clipBehavior: Clip.none,
                          fit: StackFit.expand,
                          children: [
                            IconButton(
                              key: const Key('homeNotificationButton'),
                              tooltip: 'Thông báo',
                              onPressed: widget.onNotifications,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.grey0.withValues(
                                  alpha: .13,
                                ),
                                foregroundColor: AppColors.grey0,
                                side: BorderSide(
                                  color: AppColors.grey0.withValues(alpha: .3),
                                ),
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
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: AppColors.error200,
                                        borderRadius: AppRadius.pill,
                                        border: Border.all(
                                          color: AppColors.primary900,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Text(
                                        widget.unreadNotificationCount > 9
                                            ? '9+'
                                            : '${widget.unreadNotificationCount}',
                                        style: designText(
                                          10,
                                          weight: FontWeight.w700,
                                          color: Colors.white,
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
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.dialogRadius,
                ),
                child: Column(
                  children: [
                    DashboardCard(
                      key: const Key('homeWeeklyCard'),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.learning?.daily != null) ...[
                            DailyStudyMinutesStrip(
                              daily: widget.learning!.daily!,
                            ),
                            const SizedBox(height: 12),
                          ] else if (widget.learning != null) ...[
                            learningBody(
                              'Kết quả bài học theo tài khoản; thời gian hoạt động được ghi nhận riêng.',
                              size: 12,
                            ),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: WordStatistic(
                                  'Từ vựng',
                                  widget.learning == null
                                      ? '35'
                                      : '${widget.vocabularyWordsCount ?? '—'}',
                                  'imgVuesaxBulkNote2',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: WordStatistic(
                                  'Bài học',
                                  widget.learning == null
                                      ? '12'
                                      : '${widget.learning!.summary['completedLessonCount'] ?? '—'}',
                                  'imgVuesaxBulkBook',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: WordStatistic(
                                  widget.learning == null
                                      ? 'Thời gian'
                                      : 'Tổng 7 ngày',
                                  widget.learning == null
                                      ? '2h 15p'
                                      : _weeklyActiveMinutesLabel(),
                                  'imgVuesaxBulkTimer',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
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
                          const SizedBox(height: 24),
                        LevelUpHomeCard(
                          banner: widget.levelUpBanner!,
                          onOpenHub: widget.onOpenLevelUp!,
                        ),
                      ],
                      // Chỉ dự phòng khi không có lộ trình ngày (daily == null)
                      if (widget.learning!.daily == null) ...[
                        if (widget.levelUpBanner != null &&
                            widget.onOpenLevelUp != null)
                          const SizedBox(height: 24),
                        DashboardCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              learningHeading('Tiếp tục học', size: 24),
                              const SizedBox(height: 16),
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
                                        ? 'Đã hoàn thành kế hoạch hôm nay'
                                        : widget.learning!.loading
                                        ? 'Đang tải bài tiếp theo'
                                        : 'Chưa có bài học tiếp theo'),
                              ),
                              const SizedBox(height: 8),
                              learningBody(
                                widget.learning!.continueLesson?.description ??
                                    'Bạn có thể chọn thêm bài học để luyện tập.',
                              ),
                              const SizedBox(height: 16),
                              CustomAppButton(
                                key: const Key('learningContinue'),
                                text: widget.learning!.continueLesson == null
                                    ? 'Xem bài học'
                                    : 'Tiếp tục học',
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
                            _header('Tiếp tục học'),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  learningHeading(
                                    'Greetings and introductions',
                                    size: 24,
                                  ),
                                  const SizedBox(height: 6),
                                  learningBody('Chào hỏi và giới thiệu'),
                                  const SizedBox(height: 12),
                                  const Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      LearningPill(
                                        '10 từ',
                                        small: true,
                                        icon: FigmaAsset(
                                          'home/imgVuesaxLinearTaskSquare',
                                          size: 20,
                                        ),
                                      ),
                                      LearningPill(
                                        '10 phút',
                                        small: true,
                                        icon: FigmaAsset(
                                          'home/imgVuesaxLinearTimer',
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  _progress(
                                    model.completed.contains('vocabulary')
                                        ? 1
                                        : .32,
                                  ),
                                  const SizedBox(height: 24),
                                  CustomAppButton(
                                    text: 'Tiếp tục học',
                                    onPressed: onLesson,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      DashboardCard(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                24,
                                16,
                                12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  learningHeading('Kế hoạch hôm nay', size: 24),
                                  const SizedBox(height: 10),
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
                              padding: const EdgeInsets.all(16),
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
                                          const SizedBox(width: 8),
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
                                                const SizedBox(height: 4),
                                                learningBody(
                                                  '${i == 0 ? 'Từ vựng' : 'Ngữ pháp'} · 10 phút',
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
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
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
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Bộ từ gần đây',
                                      style: designHeading(18),
                                    ),
                                  ),
                                  InkWell(
                                    key: const Key('homeAllWordDecks'),
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: onWords,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        'Xem tất cả →',
                                        style: designText(
                                          14.5,
                                          weight: FontWeight.w700,
                                          color: const Color(0xFF1E713B),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (library.decks.isEmpty)
                                learningBody('Chưa có bộ từ vựng.'),
                              for (final (idx, deck)
                                  in library.decks.take(2).indexed) ...[
                                if (idx > 0) const SizedBox(height: 10),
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
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.grey100)),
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
      const SizedBox(width: 8),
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
      color: checked ? AppColors.primary500 : Colors.white,
      borderRadius: size == 24 ? AppRadius.xsRadius : AppRadius.xxsRadius,
      border: Border.all(
        color: checked || focused ? AppColors.primary500 : AppColors.grey200,
      ),
    ),
    child: checked
        ? Padding(
            padding: EdgeInsets.all(size * .2),
            child: const FigmaAsset(
              'reading/imgCheck',
              size: 12,
              colorFilter: ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
          )
        : null,
  );
}
