import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/learning_media_image.dart';
import '../../shared/soft_botanical_header.dart' show kBotanicalSpringCurve;
import '../learning/learning_pages.dart' show LearningError;
import '../learning/learning_widgets.dart';
import '../learning/preview_navigation_bar.dart';
import 'curated_topic_detail_page.dart';
import 'curated_vocabulary_photos.dart';
import 'vocabulary_controller.dart';

IconData getTopicIcon(String slug) {
  final String s = slug.toLowerCase();
  if (s.contains('greet') || s.contains('intro')) {
    return Icons.waving_hand_outlined;
  }
  if (s.contains('food') || s.contains('din') || s.contains('eat')) {
    return Icons.restaurant_outlined;
  }
  if (s.contains('travel') || s.contains('trip')) {
    return Icons.flight_takeoff_rounded;
  }
  if (s.contains('tech') || s.contains('comput')) {
    return Icons.laptop_mac_rounded;
  }
  if (s.contains('business')) {
    return Icons.business_center_outlined;
  }
  if (s.contains('work') || s.contains('career') || s.contains('job')) {
    return Icons.badge_outlined;
  }
  if (s.contains('educat') || s.contains('study') || s.contains('school')) {
    return Icons.school_outlined;
  }
  if (s.contains('environ') || s.contains('nature')) {
    return Icons.eco_outlined;
  }
  if (s.contains('sport') || s.contains('fit')) {
    return Icons.fitness_center_rounded;
  }
  if (s.contains('entertain') || s.contains('art') || s.contains('film')) {
    return Icons.movie_outlined;
  }
  if (s.contains('transport') || s.contains('traffic')) {
    return Icons.directions_transit_outlined;
  }
  if (s.contains('shop') || s.contains('store')) {
    return Icons.shopping_bag_outlined;
  }
  if (s.contains('family') || s.contains('friend') || s.contains('relat')) {
    return Icons.people_outline_rounded;
  }
  if (s.contains('health') || s.contains('medic')) {
    return Icons.favorite_outline_rounded;
  }
  return Icons.auto_stories_outlined;
}

String _foldSearchText(String input) {
  const String accented =
      'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩ'
      'òóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
  const String plain =
      'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
  final String lower = input.toLowerCase().trim();
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < lower.length; i++) {
    final String ch = lower[i];
    final int idx = accented.indexOf(ch);
    out.write(idx >= 0 ? plain[idx] : ch);
  }
  return out.toString();
}

class CuratedTopicsCatalogue extends StatefulWidget {
  const CuratedTopicsCatalogue({
    super.key,
    required this.controller,
    this.onOpenDeck,
    this.externalSearchOpen,
  });

  final VocabularyController? controller;
  final ValueChanged<String>? onOpenDeck;
  final ValueNotifier<bool>? externalSearchOpen;

  @override
  State<CuratedTopicsCatalogue> createState() => _CuratedTopicsCatalogueState();
}

class _CuratedTopicsCatalogueState extends State<CuratedTopicsCatalogue> {
  final Map<String, bool> _cloningMap = <String, bool>{};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _showSearch = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (widget.externalSearchOpen case final ValueNotifier<bool> ext) {
      _showSearch = ext.value;
      ext.addListener(_onExternalSearchChanged);
    }
    _load();
  }

  @override
  void didUpdateWidget(covariant CuratedTopicsCatalogue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearchOpen != widget.externalSearchOpen) {
      oldWidget.externalSearchOpen?.removeListener(_onExternalSearchChanged);
      if (widget.externalSearchOpen case final ValueNotifier<bool> ext) {
        ext.addListener(_onExternalSearchChanged);
        if (_showSearch != ext.value) {
          _applySearchOpen(ext.value);
        }
      }
    }
  }

  @override
  void dispose() {
    widget.externalSearchOpen?.removeListener(_onExternalSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onExternalSearchChanged() {
    final bool next = widget.externalSearchOpen?.value ?? false;
    if (!mounted || next == _showSearch) return;
    _applySearchOpen(next);
  }

  void _applySearchOpen(bool open) {
    setState(() {
      _showSearch = open;
      if (!_showSearch) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
    if (_showSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  void _load({bool force = false}) {
    final VocabularyController? ctrl = widget.controller;
    if (ctrl != null && (ctrl.curatedTopics.isEmpty || force)) {
      ctrl.fetchCuratedTopics(force: force);
    }
  }

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
    if (_showSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  Future<void> _cloneTopic(Map<String, dynamic> topic) async {
    final VocabularyController? ctrl = widget.controller;
    if (ctrl == null) return;
    final String slug = topic['slug']?.toString() ?? '';
    if (slug.isEmpty || _cloningMap[slug] == true) return;

    setState(() => _cloningMap[slug] = true);
    try {
      final Map<String, dynamic> res = await ctrl.cloneCuratedTopic(
        slug,
        topicId: topic['id']?.toString() ?? '',
      );
      if (!mounted) return;
      final String? deckId = res['deckId']?.toString();
      final Object? count = res['importedWordsCount'] ?? topic['totalWords'];
      showAppFeedback(
        context,
        res['alreadySaved'] == true
            ? context.tr('vocabulary.curated.alreadySaved')
            : context.tr(
                'vocabulary.curated.savedWordsCount',
                args: <String, Object?>{'count': count},
              ),
        icon: Icons.check_circle_outline_rounded,
        success: true,
        bottomInset: PreviewNavigationBar.feedbackInsetOf(context),
        actionLabel: context.tr('vocabulary.curated.openDeck'),
        onAction: deckId != null && widget.onOpenDeck != null
            ? () => widget.onOpenDeck!(deckId)
            : null,
      );
    } catch (e) {
      if (mounted) {
        showAppFeedback(
          context,
          ctrl.message(e),
          bottomInset: PreviewNavigationBar.feedbackInsetOf(context),
        );
      }
    } finally {
      if (mounted) setState(() => _cloningMap[slug] = false);
    }
  }

  List<Map<String, dynamic>> _filterTopics(List<Map<String, dynamic>> topics) {
    final String needle = _foldSearchText(_searchQuery);
    if (needle.isEmpty) return topics;
    return topics.where((Map<String, dynamic> t) {
      final String haystack = _foldSearchText(
        '${t['titleVi'] ?? ''} ${t['titleEn'] ?? ''} '
        '${t['description'] ?? ''} ${t['slug'] ?? ''}',
      );
      return haystack.contains(needle);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final VocabularyController? ctrl = widget.controller;
    if (ctrl == null) {
      return Padding(
        padding: AppSpacing.allMd,
        child: learningBody(context.tr('vocabulary.curated.loginToBrowse')),
      );
    }

    return AnimatedBuilder(
      animation: ctrl,
      builder: (BuildContext context, _) {
        final bool loading = ctrl.loadingCuratedTopics;
        final String? error = ctrl.curatedTopicsError;
        final List<Map<String, dynamic>> topics = ctrl.curatedTopics;

        if (loading && topics.isEmpty) {
          return Center(
            child: Padding(
              padding: AppSpacing.symmetric(vertical: 36),
              child: const CircularProgressIndicator(
                color: AppColors.primary500,
              ),
            ),
          );
        }

        if (error != null && topics.isEmpty) {
          return LearningError(error, retry: () => _load(force: true));
        }

        if (topics.isEmpty) {
          return Center(
            child: Padding(
              padding: AppSpacing.allLg,
              child: Column(
                children: <Widget>[
                  learningBody(context.tr('vocabulary.curated.emptyTopics')),
                  AppSpacing.gapSm,
                  TextButton(
                    onPressed: () => _load(force: true),
                    child: Text(context.tr('vocabulary.curated.reload')),
                  ),
                ],
              ),
            ),
          );
        }

        final bool compact = MediaQuery.sizeOf(context).width < 360;
        final List<Map<String, dynamic>> filtered = _filterTopics(topics);
        final bool searching = _searchQuery.trim().isNotEmpty;
        final String countNote = searching
            ? context.tr(
                'vocabulary.curated.topicMatchCount',
                args: <String, Object?>{
                  'visible': filtered.length,
                  'total': topics.length,
                },
              )
            : context.tr(
                'vocabulary.curated.topicCount',
                args: <String, Object?>{'count': topics.length},
              );

        final Duration animDuration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220);
        final BorderRadius searchRadius = widget.externalSearchOpen != null
            ? AppRadius.pill
            : BorderRadius.circular(12);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      learningHeading(
                        context.tr('vocabulary.curated.title'),
                        size: 19,
                      ),
                      AppSpacing.gapH2,
                      Text(
                        countNote,
                        style: AppTextStyles.tabular(
                          size: AppTextSizes.smPlus,
                          weight: FontWeight.w400,
                          color: AppColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.externalSearchOpen == null)
                  Tooltip(
                    message: _showSearch
                        ? context.tr('vocabulary.curated.hideSearchTooltip')
                        : context.tr('vocabulary.curated.showSearchTooltip'),
                    child: Semantics(
                      button: true,
                      label: _showSearch
                          ? context.tr('vocabulary.curated.hideSearchTooltip')
                          : context.tr('vocabulary.curated.showSearchTooltip'),
                      child: Material(
                        color: _showSearch
                            ? AppColors.primary700
                            : AppColors.primary25,
                        borderRadius: AppRadius.smRadius,
                        child: InkWell(
                          key: const ValueKey<String>('vocab-search-toggle'),
                          borderRadius: AppRadius.smRadius,
                          onTap: _toggleSearch,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.smRadius,
                              border: AppBorders.solid(
                                _showSearch
                                    ? AppColors.primary700
                                    : AppColors.primary100,
                              ),
                            ),
                            child: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: _showSearch
                                  ? AppColors.grey0
                                  : AppColors.primary800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            AnimatedSize(
              duration: animDuration,
              curve: kBotanicalSpringCurve,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: animDuration,
                switchInCurve: kBotanicalSpringCurve,
                switchOutCurve: Curves.easeOut,
                child: _showSearch
                    ? Padding(
                        key: const ValueKey<String>('vocab-search-box-open'),
                        padding: const EdgeInsets.only(top: 10),
                        child: TextField(
                          key: const ValueKey<String>('vocab-search-input'),
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onChanged: (String value) =>
                              setState(() => _searchQuery = value),
                          style: AppTextStyles.body.copyWith(fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: context.tr(
                              'vocabulary.curated.searchHint',
                            ),
                            hintStyle: AppTextStyles.body.copyWith(
                              color: AppColors.grey500,
                              fontSize: 13.5,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.primary600,
                              size: 19,
                            ),
                            suffixIcon: _searchQuery.trim().isEmpty
                                ? const SizedBox.shrink()
                                : IconButton(
                                    key: const ValueKey<String>(
                                      'vocab-search-clear',
                                    ),
                                    onPressed: _clearSearch,
                                    icon: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: const BoxDecoration(
                                        color: AppColors.grey50,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 15,
                                        color: AppColors.grey700,
                                      ),
                                    ),
                                  ),
                            filled: true,
                            fillColor: AppColors.surfaceLight,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 11,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: searchRadius,
                              borderSide: const BorderSide(
                                color: AppColors.grey200,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: searchRadius,
                              borderSide: const BorderSide(
                                color: AppColors.grey200,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: searchRadius,
                              borderSide: const BorderSide(
                                color: AppColors.primary500,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey<String>('vocab-search-box-closed'),
                      ),
              ),
            ),
            AppSpacing.gapH12,
            if (filtered.isEmpty)
              _buildEmptySearchState()
            else
              _buildTwoColumnGrid(ctrl, filtered, compact: compact),
          ],
        );
      },
    );
  }

  Widget _buildEmptySearchState() {
    return Container(
      width: double.infinity,
      padding: AppSpacing.allLg,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.hairline(),
      ),
      child: Column(
        children: <Widget>[
          Text(
            context.tr('vocabulary.curated.emptySearchTitle'),
            style: AppTextStyles.bodyStrong,
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapXs,
          Text(
            context.tr('vocabulary.curated.emptySearchSubtitle'),
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const ValueKey<String>('vocab-reset-search'),
            text: context.tr('vocabulary.curated.clearSearch'),
            isSecondary: true,
            onPressed: _clearSearch,
          ),
        ],
      ),
    );
  }

  Widget _buildTwoColumnGrid(
    VocabularyController ctrl,
    List<Map<String, dynamic>> topics, {
    required bool compact,
  }) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < topics.length; i += 2) {
      if (i > 0) rows.add(AppSpacing.gapH10);
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _buildTopicGridItem(ctrl, topics[i], compact: compact),
              ),
              AppSpacing.gapW10,
              Expanded(
                child: i + 1 < topics.length
                    ? _buildTopicGridItem(ctrl, topics[i + 1], compact: compact)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildTopicGridItem(
    VocabularyController ctrl,
    Map<String, dynamic> topic, {
    required bool compact,
  }) {
    final String slug = topic['slug']?.toString() ?? '';
    final String? deckId = ctrl.getClonedDeckId(topic['id']?.toString() ?? '');
    return _CuratedTopicGridCard(
      topic: topic,
      compact: compact,
      isCloned: deckId != null,
      isCloning: _cloningMap[slug] == true,
      onClone: () => _cloneTopic(topic),
      onOpenCloned: () {
        if (deckId != null && widget.onOpenDeck != null) {
          widget.onOpenDeck!(deckId);
        }
      },
      onTap: () => previewPush<void>(
        context,
        ScaffoldMessenger(
          child: CuratedTopicDetailPage(
            controller: ctrl,
            topic: topic,
            onOpenDeck: widget.onOpenDeck,
          ),
        ),
      ),
    );
  }
}

class _CuratedTopicGridCard extends StatelessWidget {
  const _CuratedTopicGridCard({
    required this.topic,
    required this.compact,
    required this.isCloned,
    required this.isCloning,
    required this.onClone,
    required this.onOpenCloned,
    required this.onTap,
  });

  final Map<String, dynamic> topic;
  final bool compact;
  final bool isCloned;
  final bool isCloning;
  final VoidCallback onClone;
  final VoidCallback onOpenCloned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String titleVi = topic['titleVi']?.toString() ?? '';
    final String totalWords = topic['totalWords']?.toString() ?? '0';
    final String slug = topic['slug']?.toString() ?? '';
    final String imageUrl = curatedTopicImageUrl(topic);
    final IconData iconData = getTopicIcon(slug);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Material(
              color: AppColors.transparent,
              child: InkWell(
                key: ValueKey<String>('vocab-topic-$slug'),
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: compact ? 76 : 86,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          LearningMediaImage(
                            imageUrl: imageUrl,
                            width: double.infinity,
                            height: compact ? 76 : 86,
                            fit: BoxFit.cover,
                            fallbackIcon: iconData,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  AppColors.forestShadow22,
                                  AppColors.transparent,
                                  AppColors.forestShadow16,
                                ],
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
                                color: AppColors.emeraldMist45,
                                borderRadius: AppRadius.controlSmRadius,
                                border: AppBorders.solid(AppColors.white28),
                              ),
                              child: Icon(
                                iconData,
                                color: AppColors.grey0,
                                size: 15,
                              ),
                            ),
                          ),
                          if (isCloned)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: AppSpacing.pillXsPadding,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary700,
                                  borderRadius: AppRadius.buttonRadius,
                                ),
                                child: Text(
                                  context.tr('vocabulary.curated.savedBadge'),
                                  style: AppTextStyles.custom(
                                    size: AppTextSizes.xsPlus,
                                    weight: FontWeight.w700,
                                    color: AppColors.grey0,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: AppSpacing.symmetric(
                        horizontal: compact ? AppSpacing.s9 : AppSpacing.s11,
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            titleVi,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.custom(
                              size: compact
                                  ? AppTextSizes.md
                                  : AppTextSizes.base,
                              weight: FontWeight.w700,
                              height: 1.25,
                              color: AppColors.grey900,
                            ),
                          ),
                          AppSpacing.gapH3,
                          Text(
                            context.tr(
                              'common.shared.wordCount',
                              args: <String, Object?>{'count': totalWords},
                            ),
                            style: AppTextStyles.tabular(
                              size: AppTextSizes.sm,
                              weight: FontWeight.w400,
                              color: AppColors.grey700,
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
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.mint10,
              border: Border(top: AppBorders.subtleSide),
            ),
            child: Material(
              color: AppColors.transparent,
              child: InkWell(
                key: ValueKey<String>('vocab-action-$slug'),
                onTap: isCloning ? null : (isCloned ? onOpenCloned : onClone),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: AppSpacing.symmetric(
                      horizontal: compact ? AppSpacing.s6 : AppSpacing.s10,
                      vertical: AppSpacing.s6,
                    ),
                    child: isCloning
                        ? const Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary600,
                              ),
                            ),
                          )
                        : Center(
                            child: isCloned
                                ? Tooltip(
                                    message: context.tr(
                                      'vocabulary.curated.openSavedDeck',
                                    ),
                                    child: Semantics(
                                      label: context.tr(
                                        'vocabulary.curated.openDeck',
                                      ),
                                      button: true,
                                      child: const Icon(
                                        Icons.bookmark_added_rounded,
                                        size: 20,
                                        color: AppColors.primary700,
                                      ),
                                    ),
                                  )
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(
                                          Icons.bookmark_add_outlined,
                                          size: 15,
                                          color: AppColors.primary700,
                                        ),
                                        AppSpacing.gapW5,
                                        Text(
                                          context.tr(
                                            'vocabulary.curated.saveDeck',
                                          ),
                                          style: AppTextStyles.custom(
                                            size: AppTextSizes.smPlus,
                                            weight: FontWeight.w700,
                                            color: AppColors.primary700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
