import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_detail_header.dart';
import '../../shared/learning_media_image.dart';
import 'curated_topics_widgets.dart' show getTopicIcon;

/// Shared POS count item rendered in the single-row segmented filter bar.
class CuratedPosFilterTab {
  const CuratedPosFilterTab({
    required this.key,
    required this.label,
    required this.count,
  });

  final String key;
  final String label;
  final int count;
}

/// Topic cover photo (or pure emerald backdrop) masked into canvas background.
class CuratedTopicHeroBackdrop extends StatelessWidget {
  const CuratedTopicHeroBackdrop({
    super.key,
    this.imageUrl,
    this.slug = '',
  });

  final String? imageUrl;
  final String slug;

  static const double _fadeHeight = 100;
  static const Color _midGreen = AppColors.emeraldDeep400;

  @override
  Widget build(BuildContext context) {
    final bool hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned.fill(
          bottom: _fadeHeight,
          child: hasImage
              ? Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    LearningMediaImage(
                      imageUrl: imageUrl,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      fallbackIcon: getTopicIcon(slug),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            AppColors.emeraldGlass72,
                            AppColors.emeraldGlass74,
                            AppColors.emeraldGlass94,
                            _midGreen,
                          ],
                          stops: <double>[0, 0.48, 0.86, 1],
                        ),
                      ),
                    ),
                  ],
                )
              : const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        AppColors.emeraldDeep900,
                        AppColors.emeraldDeep800,
                        AppColors.emeraldDeep450,
                        _midGreen,
                      ],
                      stops: <double>[0, 0.48, 0.86, 1],
                    ),
                  ),
                ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _fadeHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  _midGreen,
                  AppColors.emeraldSage,
                  AppColors.emeraldMint240,
                  AppColors.mint160,
                  AppColors.grey25,
                ],
                stops: <double>[0, 0.24, 0.56, 0.82, 1],
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.62, -0.80),
              radius: 0.78,
              colors: <Color>[
                AppColors.heroGlowMint22,
                AppColors.heroGlowMint00,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Centered topic title, frosted English tag, and concise summary over hero photo.
class CuratedTopicHeroHeader extends StatelessWidget {
  const CuratedTopicHeroHeader({
    super.key,
    required this.slug,
    required this.titleEn,
    required this.titleVi,
    required this.description,
  });

  final String slug;
  final String titleEn;
  final String titleVi;
  final String description;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double hPad = isNarrow ? AppSpacing.s12 : AppSpacing.md;

    return Padding(
      padding: AppSpacing.fromLTRB(hPad, AppSpacing.sm, hPad, 0),
      child: Column(
        children: <Widget>[
          if (titleEn.isNotEmpty) ...<Widget>[
            Container(
              padding: AppSpacing.pillMdPadding,
              decoration: BoxDecoration(
                color: AppColors.white17,
                borderRadius: AppRadius.buttonRadius,
                border: AppBorders.solid(AppColors.white30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(getTopicIcon(slug), size: 14, color: AppColors.white),
                  AppSpacing.gapW6,
                  Flexible(
                    child: Text(
                      titleEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        AppTextSizes.sm,
                        weight: FontWeight.w600,
                        color: AppColors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.gapH10,
          ],
          Text(
            titleVi,
            textAlign: TextAlign.center,
            style: learningDetailTitleStyle(context),
          ),
          if (description.isNotEmpty) ...<Widget>[
            AppSpacing.gapH6,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: designText(
                  AppTextSizes.lg,
                  color: AppColors.white92,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lead card holding the search field and single-row segmented filter bar.
class CuratedTopicControlCard extends StatelessWidget {
  const CuratedTopicControlCard({
    super.key,
    required this.searchController,
    required this.hasSearchText,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.tabs,
    required this.selectedPosKey,
    required this.onSelectPos,
    this.searchFieldKey = const ValueKey<String>('curated-topic-search'),
    this.clearSearchKey = const ValueKey<String>(
      'curated-topic-search-clear',
    ),
    this.tabKeyPrefix = 'topic-pos-',
    this.hintText,
  });

  final TextEditingController searchController;
  final bool hasSearchText;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final List<CuratedPosFilterTab> tabs;
  final String selectedPosKey;
  final ValueChanged<String>? onSelectPos;
  final Key searchFieldKey;
  final Key clearSearchKey;
  final String tabKeyPrefix;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final selectPos = onSelectPos;
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final Duration animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Container(
      padding: isNarrow ? AppSpacing.all10 : AppSpacing.all12,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.lgRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.single(
          color: AppColors.grey900Alpha055,
          blurRadius: 18,
          offset: const Offset(0, 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 42,
            child: TextField(
              key: searchFieldKey,
              controller: searchController,
              onChanged: onSearchChanged,
              textAlignVertical: TextAlignVertical.center,
              style: designText(
                AppTextSizes.md,
                weight: FontWeight.w500,
                color: AppColors.grey900,
              ),
              decoration: InputDecoration(
                hintText:
                    hintText ?? context.tr('vocabulary.curated.searchWordsHint'),
                hintStyle: designText(
                  AppTextSizes.md,
                  color: AppColors.grey500,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.grey500,
                  size: 19,
                ),
                suffixIcon: hasSearchText
                    ? IconButton(
                        key: clearSearchKey,
                        tooltip: context.tr('vocabulary.curated.clearSearch'),
                        onPressed: onClearSearch,
                        icon: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: AppColors.grey50,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: AppColors.grey700,
                          ),
                        ),
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: AppColors.grey25,
                contentPadding: AppSpacing.horizontal12,
                border: const OutlineInputBorder(
                  borderRadius: AppRadius.cardSm,
                  borderSide: AppBorders.subtleSide,
                ),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.cardSm,
                  borderSide: AppBorders.subtleSide,
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.cardSm,
                  borderSide: AppBorders.primarySide,
                ),
              ),
            ),
          ),
          if (tabs.length > 2) ...<Widget>[
            AppSpacing.gapH9,
            Container(
              padding: AppSpacing.all3,
              decoration: const BoxDecoration(
                color: AppColors.grey50,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.subtle,
              ),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < tabs.length; i++) ...<Widget>[
                    if (i > 0) AppSpacing.gapW3,
                    Expanded(
                      flex: tabs[i].label.length + (isNarrow ? 1 : 4),
                      child: _PosSegmentItem(
                        tab: tabs[i],
                        keyPrefix: tabKeyPrefix,
                        selected: selectedPosKey == tabs[i].key,
                        showCount: !isNarrow,
                        duration: animDuration,
                        onTap: selectPos == null
                            ? null
                            : () => selectPos(tabs[i].key),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PosSegmentItem extends StatelessWidget {
  const _PosSegmentItem({
    required this.tab,
    required this.keyPrefix,
    required this.selected,
    required this.showCount,
    required this.duration,
    required this.onTap,
  });

  final CuratedPosFilterTab tab;
  final String keyPrefix;
  final bool selected;
  final bool showCount;
  final Duration duration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: ValueKey<String>('$keyPrefix${tab.key}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        height: showCount ? 34 : 32,
        padding: AppSpacing.symmetric(
          horizontal: showCount ? AppSpacing.s6 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceLight : AppColors.transparent,
          borderRadius: AppRadius.controlSmRadius,
          boxShadow: selected
              ? AppShadows.single(
                  color: AppColors.grey900Alpha08,
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                )
              : const <BoxShadow>[],
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                tab.label,
                style: AppTextStyles.custom(
                  size: showCount ? AppTextSizes.xsLg : AppTextSizes.xs,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: onTap == null
                      ? AppColors.grey500
                      : selected
                      ? AppColors.grey900
                      : AppColors.grey700,
                ),
              ),
              if (showCount) ...<Widget>[
                AppSpacing.gapW4,
                Container(
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.s5,
                    vertical: AppSpacing.s1_5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary25
                        : AppColors.grey900Alpha06,
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  child: Text(
                    '${tab.count}',
                    style: AppTextStyles.tabular(
                      size: AppTextSizes.xsPlus,
                      weight: FontWeight.w700,
                      height: 1.0,
                      color: selected
                          ? AppColors.primary700
                          : AppColors.grey700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Summary bar showing filtered word count, save status, and "Ẩn nghĩa" toggle.
class CuratedTopicMetaBar extends StatelessWidget {
  const CuratedTopicMetaBar({
    super.key,
    required this.totalLoadedCount,
    required this.visibleCount,
    required this.hasActiveFilter,
    required this.isCloned,
    required this.savedIndividualCount,
    required this.hideMeanings,
    required this.onResetFilters,
    required this.onToggleHideMeanings,
  });

  final int totalLoadedCount;
  final int visibleCount;
  final bool hasActiveFilter;
  final bool isCloned;
  final int savedIndividualCount;
  final bool hideMeanings;
  final VoidCallback onResetFilters;
  final VoidCallback onToggleHideMeanings;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: HideMeaningsToggleChip(
        chipKey: const ValueKey<String>('topic-hide-meanings-toggle'),
        hideMeanings: hideMeanings,
        onTap: onToggleHideMeanings,
      ),
    );
  }
}

/// Shared self-test pill toggle for hiding/showing Vietnamese definitions.
class HideMeaningsToggleChip extends StatelessWidget {
  const HideMeaningsToggleChip({
    super.key,
    this.chipKey,
    required this.hideMeanings,
    required this.onTap,
  });

  final Key? chipKey;
  final bool hideMeanings;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = onTap == null
        ? AppColors.grey500
        : hideMeanings ? AppColors.primary800 : AppColors.grey700;
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        key: chipKey,
        borderRadius: AppRadius.buttonRadius,
        onTap: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          height: 34,
          padding: AppSpacing.horizontal10,
          decoration: BoxDecoration(
            color: hideMeanings ? AppColors.primary25 : AppColors.surfaceLight,
            borderRadius: AppRadius.buttonRadius,
            border: AppBorders.solid(
              hideMeanings ? AppColors.primary500 : AppColors.grey200,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                hideMeanings
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 14,
                color: foreground,
              ),
              AppSpacing.gapW5,
              Text(
                context.tr('vocabulary.curated.hideMeanings'),
                style: designText(
                  AppTextSizes.xsLg,
                  weight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sticky bottom dock switching between Save-to-Library and Open-Study actions.
class CuratedTopicBottomDock extends StatelessWidget {
  const CuratedTopicBottomDock({
    super.key,
    required this.isCloned,
    required this.isCloning,
    required this.totalWordsLabel,
    required this.horizontalPadding,
    required this.onClone,
    required this.onOpenClonedDeck,
  });

  final bool isCloned;
  final bool isCloning;
  final String totalWordsLabel;
  final double horizontalPadding;
  final VoidCallback onClone;
  final VoidCallback? onOpenClonedDeck;

  @override
  Widget build(BuildContext context) {
    final String saveText = totalWordsLabel.isNotEmpty
        ? context.tr(
            'vocabulary.curated.saveWordsToLibrary',
            args: <String, Object?>{'count': totalWordsLabel},
          )
        : context.tr('vocabulary.curated.saveToLibrary');

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        border: Border(top: AppBorders.subtleSide),
        boxShadow: AppShadows.stickyFooter,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: AppSpacing.fromLTRB(
            horizontalPadding,
            AppSpacing.s10,
            horizontalPadding,
            AppSpacing.s12,
          ),
          child: CustomAppButton(
            key: ValueKey<String>(
              isCloned ? 'topic-study-now' : 'topic-save-to-library',
            ),
            text: isCloned
                ? context.tr('vocabulary.curated.openSavedDeck')
                : saveText,
            isLoading: isCloning && !isCloned,
            icon: Icon(
              isCloned
                  ? Icons.bookmark_added_outlined
                  : Icons.bookmark_add_outlined,
              color: AppColors.white,
              size: 19,
            ),
            onPressed: isCloned ? onOpenClonedDeck : onClone,
          ),
        ),
      ),
    );
  }
}

/// Smooth fade transition when filter tabs or search text changes on slivers.
class FilterRevealSliver extends StatefulWidget {
  const FilterRevealSliver({
    super.key,
    required this.filterKey,
    required this.sliverBuilder,
  });

  final String filterKey;
  final Widget Function(BuildContext context, Animation<double> reveal)
  sliverBuilder;

  @override
  State<FilterRevealSliver> createState() => _FilterRevealSliverState();
}

class _FilterRevealSliverState extends State<FilterRevealSliver>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.2,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(covariant FilterRevealSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(
      opacity: _opacity,
      sliver: widget.sliverBuilder(context, _curved),
    );
  }
}

/// Smooth fade transition wrapper for box empty states during filtering.
class FilterRevealBox extends StatefulWidget {
  const FilterRevealBox({
    super.key,
    required this.filterKey,
    required this.child,
  });

  final String filterKey;
  final Widget child;

  @override
  State<FilterRevealBox> createState() => _FilterRevealBoxState();
}

class _FilterRevealBoxState extends State<FilterRevealBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(covariant FilterRevealBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterKey != widget.filterKey) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.2, end: 1).animate(_curved),
      child: widget.child,
    );
  }
}
