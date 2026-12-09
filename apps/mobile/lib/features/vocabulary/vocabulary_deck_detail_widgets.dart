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
import 'curated_topic_detail_widgets.dart';
import 'curated_topics_widgets.dart' show getTopicIcon;
import 'curated_vocabulary_photos.dart';
import 'vocabulary_models.dart';

/// Matched curated topic metadata for a saved personal vocabulary deck.
class CuratedDeckMatch {
  const CuratedDeckMatch({
    required this.slug,
    required this.titleEn,
    required this.imageUrl,
  });

  final String slug;
  final String titleEn;
  final String imageUrl;
}

const Map<String, ({String slug, String titleEn})> _canonicalTopicTitles =
    <String, ({String slug, String titleEn})>{
      'du lịch & lữ hành': (slug: 'travel', titleEn: 'Travel & Tourism'),
      'công nghệ & máy tính': (
        slug: 'technology',
        titleEn: 'Technology & Computing',
      ),
      'kinh doanh & tài chính': (
        slug: 'business',
        titleEn: 'Business & Finance',
      ),
      'ẩm thực & ăn uống': (slug: 'food', titleEn: 'Food & Dining'),
      'sức khỏe & y tế': (slug: 'health', titleEn: 'Health & Medicine'),
      'giáo dục & học tập': (slug: 'education', titleEn: 'Education & Learning'),
      'môi trường & tự nhiên': (
        slug: 'environment',
        titleEn: 'Environment & Nature',
      ),
      'thể thao & thể hình': (slug: 'sports', titleEn: 'Sports & Fitness'),
      'nghệ thuật & giải trí': (
        slug: 'entertainment',
        titleEn: 'Arts & Entertainment',
      ),
      'mua sắm & thời trang': (slug: 'shopping', titleEn: 'Shopping & Fashion'),
      'giao thông & phương tiện': (
        slug: 'transportation',
        titleEn: 'Transportation & Transit',
      ),
      'công việc & sự nghiệp': (slug: 'work', titleEn: 'Work & Career'),
    };

/// Resolves bundled curated topic info when a personal deck shares its name.
CuratedDeckMatch? resolveCuratedDeckMatch(
  String deckName,
  List<Map<String, dynamic>> curatedTopics,
) {
  final String normalized = deckName.trim().toLowerCase();
  if (normalized.isEmpty) return null;

  for (final Map<String, dynamic> topic in curatedTopics) {
    final String titleVi =
        (topic['titleVi']?.toString() ?? '').trim().toLowerCase();
    final String titleEnRaw = (topic['titleEn']?.toString() ?? '').trim();
    if (titleVi == normalized || titleEnRaw.toLowerCase() == normalized) {
      final String slug = (topic['slug']?.toString() ?? '').trim();
      if (slug.isEmpty) continue;
      return CuratedDeckMatch(
        slug: slug,
        titleEn: titleEnRaw,
        imageUrl: curatedTopicImageUrl(topic),
      );
    }
  }

  final ({String slug, String titleEn})? canonical =
      _canonicalTopicTitles[normalized];
  if (canonical == null) return null;
  return CuratedDeckMatch(
    slug: canonical.slug,
    titleEn: canonical.titleEn,
    imageUrl: curatedTopicImageUrl(<String, dynamic>{'slug': canonical.slug}),
  );
}

/// Resolves an offline bundled photo for cloned curated or lesson words.
String? resolveDeckWordImageUrl(
  VocabularyWord word,
  CuratedDeckMatch? match,
) {
  final String? direct = word.imageUrl?.trim();
  if (direct != null &&
      (direct.startsWith('assets/') || direct.startsWith('asset:'))) {
    return direct;
  }
  if (match != null) {
    final String? bundled = curatedWordImageUrl(match.slug, <String, dynamic>{
      'word': word.english,
    });
    if (bundled != null && bundled.isNotEmpty) {
      return bundled;
    }
  }
  if (direct != null && direct.isNotEmpty) {
    return direct;
  }
  final String normalizedWord = word.english
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), '-');
  if (normalizedWord.isNotEmpty) {
    return resolveBundledIllustrationAsset(
      'assets/illustrations/vocab-$normalizedWord.jpg',
    );
  }
  return null;
}

/// Top navigation bar transitioning from transparent emerald hero to opaque white.
class VocabularyDeckTopBar extends StatelessWidget {
  const VocabularyDeckTopBar({
    super.key,
    required this.scrolled,
    required this.deckName,
    required this.canPop,
    required this.showMenu,
    required this.canEditCover,
    required this.onBack,
    required this.onMenuSelected,
  });

  final ValueNotifier<bool> scrolled;
  final String deckName;
  final bool canPop;
  final bool showMenu;
  final bool canEditCover;
  final VoidCallback onBack;
  final ValueChanged<String> onMenuSelected;

  @override
  Widget build(BuildContext context) {
    final double statusTop = MediaQuery.paddingOf(context).top;
    final double barHeight = LearningDetailTopBar.toolbarHeightOf(context);
    final double totalHeight = statusTop + barHeight;

    return ValueListenableBuilder<bool>(
      valueListenable: scrolled,
      builder: (BuildContext context, bool isScrolled, _) {
        final double t = isScrolled ? 1.0 : 0.0;
        final Color bgColor = AppColors.surfaceLight.withValues(alpha: t);
        final Color borderColor = AppColors.grey100.withValues(alpha: t);
        final Color circleBg = isScrolled
            ? AppColors.grey50
            : AppColors.white18;
        final Color circleBorder = isScrolled
            ? AppColors.grey200
            : AppColors.white30;
        final Color iconColor = isScrolled ? AppColors.grey900 : AppColors.white;
        final Color titleColor = Color.lerp(
          AppColors.white,
          AppColors.grey900,
          t,
        )!;
        final String displayTitle = isScrolled && deckName.trim().isNotEmpty
            ? deckName.trim()
            : context.tr('vocabulary.deckDetail.title');

        return SizedBox(
          height: totalHeight,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: AppSpacing.only(
              top: statusTop,
              left: AppSpacing.s10,
              right: AppSpacing.s10,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              border: Border(bottom: AppBorders.side(borderColor)),
            ),
            child: NavigationToolbar(
              middleSpacing: 8,
              leading: canPop
                  ? _TopBarCircleButton(
                      tooltip: context.tr('common.actions.back'),
                      backgroundColor: circleBg,
                      borderColor: circleBorder,
                      onPressed: onBack,
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 17,
                        color: iconColor,
                      ),
                    )
                  : AppSpacing.gapW44,
              middle: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                child: Text(
                  displayTitle,
                  key: ValueKey<String>(displayTitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LearningDetailTopBar.titleStyleOf(
                    context,
                    titleColor,
                  ),
                ),
              ),
              trailing: showMenu
                  ? PopupMenuButton<String>(
                      key: const Key('vocabularyDeckMenu'),
                      tooltip: context.tr(
                        'vocabulary.deckDetail.manageDeckTooltip',
                      ),
                      padding: AppSpacing.zero,
                      onSelected: onMenuSelected,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.cardRadius,
                        side: AppBorders.subtleSide,
                      ),
                      color: AppColors.surfaceLight,
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(
                              value: 'rename',
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppColors.grey700,
                                  ),
                                  AppSpacing.gapW10,
                                  Text(
                                    context.tr(
                                      'vocabulary.deckForm.renameTitle',
                                    ),
                                    style: designText(
                                      AppTextSizes.base,
                                      weight: FontWeight.w500,
                                      color: AppColors.grey900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (canEditCover)
                              PopupMenuItem<String>(
                                value: 'cover',
                                child: Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.image_outlined,
                                      size: 18,
                                      color: AppColors.grey700,
                                    ),
                                    AppSpacing.gapW10,
                                    Text(
                                      context.tr(
                                        'vocabulary.deckForm.changeCoverTitle',
                                      ),
                                      style: designText(
                                        AppTextSizes.base,
                                        weight: FontWeight.w500,
                                        color: AppColors.grey900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            PopupMenuItem<String>(
                              value: 'history',
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.history_rounded,
                                    size: 18,
                                    color: AppColors.grey700,
                                  ),
                                  AppSpacing.gapW10,
                                  Text(
                                    context.tr('vocabulary.history.title'),
                                    style: designText(
                                      AppTextSizes.base,
                                      weight: FontWeight.w500,
                                      color: AppColors.grey900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(height: 8),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: AppColors.error200,
                                  ),
                                  AppSpacing.gapW10,
                                  Text(
                                    context.tr(
                                      'vocabulary.deckDetail.deleteDeck',
                                    ),
                                    style: designText(
                                      AppTextSizes.base,
                                      weight: FontWeight.w600,
                                      color: AppColors.error200,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: circleBg,
                            shape: BoxShape.circle,
                            border: AppBorders.solid(circleBorder),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.more_horiz_rounded,
                            size: 20,
                            color: iconColor,
                          ),
                        ),
                      ),
                    )
                  : AppSpacing.gapW44,
            ),
          ),
        );
      },
    );
  }
}

class _TopBarCircleButton extends StatelessWidget {
  const _TopBarCircleButton({
    required this.tooltip,
    required this.backgroundColor,
    required this.borderColor,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadius.sheetMdRadius,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: backgroundColor,
                shape: BoxShape.circle,
                border: AppBorders.solid(borderColor),
              ),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Hero title, category tag, and inline mastery progress bar over the backdrop.
class VocabularyDeckHeroHeader extends StatelessWidget {
  const VocabularyDeckHeroHeader({
    super.key,
    required this.deckName,
    required this.matchedTopic,
    required this.totalWords,
    required this.rememberedWords,
  });

  final String deckName;
  final CuratedDeckMatch? matchedTopic;
  final int totalWords;
  final int rememberedWords;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double hPad = isNarrow ? AppSpacing.s12 : AppSpacing.md;
    final double progress = totalWords > 0
        ? (rememberedWords / totalWords).clamp(0.0, 1.0)
        : 0.0;
    final int percent = (progress * 100).round();
    final String pillText = matchedTopic != null && matchedTopic!.titleEn.isNotEmpty
        ? matchedTopic!.titleEn
        : context.tr('vocabulary.deckDetail.personalDeckTag');

    return Padding(
      padding: AppSpacing.fromLTRB(hPad, AppSpacing.sm, hPad, 0),
      child: Column(
        children: <Widget>[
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
                Icon(
                  matchedTopic != null
                      ? getTopicIcon(matchedTopic!.slug)
                      : Icons.collections_bookmark_rounded,
                  size: 14,
                  color: AppColors.white,
                ),
                AppSpacing.gapW6,
                Flexible(
                  child: Text(
                    pillText,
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
          Text(
            deckName.isEmpty
                ? context.tr('vocabulary.deckDetail.title')
                : deckName,
            textAlign: TextAlign.center,
            style: learningDetailTitleStyle(context),
          ),
          AppSpacing.gapH12,
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Container(
              padding: AppSpacing.tileCompactPadding,
              decoration: BoxDecoration(
                color: AppColors.white14,
                borderRadius: AppRadius.mdRadius,
                border: AppBorders.solid(AppColors.white25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          context.tr('vocabulary.deckDetail.memoryProgress'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            AppTextSizes.sm,
                            weight: FontWeight.w600,
                            color: AppColors.white92,
                          ),
                        ),
                      ),
                      AppSpacing.gapW8,
                      Text(
                        context.tr(
                          'vocabulary.deckDetail.rememberedPercent',
                          args: <String, Object?>{
                            'remembered': rememberedWords,
                            'total': totalWords,
                            'percent': percent,
                          },
                        ),
                        style: designText(
                          AppTextSizes.sm,
                          weight: FontWeight.w700,
                          color: AppColors.white,
                        ).copyWith(
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.gapH7,
                  ClipRRect(
                    borderRadius: AppRadius.buttonRadius,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.white21,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.emeraldMint300,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Summary bar with deck stats, filter reset, "Ẩn nghĩa" toggle, and "+ Thêm từ" action.
class VocabularyDeckMetaBar extends StatelessWidget {
  const VocabularyDeckMetaBar({
    super.key,
    required this.totalWords,
    required this.rememberedWords,
    required this.visibleCount,
    required this.totalLoadedCount,
    required this.hasActiveFilter,
    required this.hideMeanings,
    required this.onResetFilters,
    required this.onToggleHideMeanings,
    required this.onAddWord,
  });

  final int totalWords;
  final int rememberedWords;
  final int visibleCount;
  final int totalLoadedCount;
  final bool hasActiveFilter;
  final bool hideMeanings;
  final VoidCallback onResetFilters;
  final VoidCallback onToggleHideMeanings;
  final VoidCallback? onAddWord;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final bool addEnabled = onAddWord != null;

    final Widget addButton = Tooltip(
      message: context.tr('vocabulary.deckDetail.addWord'),
      child: Material(
        color: addEnabled ? AppColors.primary600 : AppColors.grey200,
        borderRadius: AppRadius.buttonRadius,
        child: InkWell(
          key: const Key('vocabularyAddWord'),
          borderRadius: AppRadius.buttonRadius,
          onTap: onAddWord,
          child: SizedBox(
            height: 34,
            child: Padding(
              padding: AppSpacing.symmetric(
                horizontal: isNarrow ? AppSpacing.s10 : AppSpacing.s12,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: addEnabled ? AppColors.white : AppColors.grey500,
                  ),
                  AppSpacing.gapW4,
                  Text(
                    isNarrow
                        ? context.tr('vocabulary.deckDetail.addShort')
                        : context.tr('vocabulary.deckDetail.addWord'),
                    style: designText(
                      AppTextSizes.sm,
                      weight: FontWeight.w700,
                      color: addEnabled ? AppColors.white : AppColors.grey500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          HideMeaningsToggleChip(
            chipKey: const ValueKey<String>('deck-hide-meanings-toggle'),
            hideMeanings: totalWords > 0 && hideMeanings,
            onTap: totalWords == 0 ? null : onToggleHideMeanings,
          ),
          addButton,
        ],
      ),
    );
  }
}

/// Empty state card shown when a deck has no words or matches no filters.
class VocabularyDeckEmptyCard extends StatelessWidget {
  const VocabularyDeckEmptyCard({
    super.key,
    required this.hasFilter,
    required this.onResetFilters,
    required this.onAddWord,
  });

  final bool hasFilter;
  final VoidCallback onResetFilters;
  final VoidCallback? onAddWord;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.s20,
        vertical: AppSpacing.s28,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.lgRadius,
        border: AppBorders.subtle,
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.primary25,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              hasFilter
                  ? Icons.search_off_rounded
                  : Icons.menu_book_outlined,
              color: AppColors.primary700,
              size: 24,
            ),
          ),
          AppSpacing.gapH12,
          Text(
            hasFilter
                ? context.tr('vocabulary.curated.noMatchingWords')
                : context.tr('vocabulary.deckDetail.emptyTitle'),
            style: designHeading(15.5),
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapH6,
          Text(
            hasFilter
                ? context.tr('vocabulary.curated.tryAnotherKeyword')
                : context.tr('vocabulary.deckDetail.emptySubtitle'),
            style: designText(
              AppTextSizes.mdSm,
              color: AppColors.grey600,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapH14,
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: CustomAppButton(
              text: hasFilter
                  ? context.tr('vocabulary.deckDetail.resetFilter')
                  : context.tr('vocabulary.deckDetail.addFirstWord'),
              fontSize: 14.5,
              icon: Icon(
                hasFilter ? Icons.refresh_rounded : Icons.add_rounded,
                color: AppColors.white,
                size: 18,
              ),
              onPressed: hasFilter ? onResetFilters : onAddWord,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky bottom dock hosting the primary deck review CTA.
class VocabularyDeckBottomDock extends StatelessWidget {
  const VocabularyDeckBottomDock({
    super.key,
    required this.hasActiveAttempt,
    required this.horizontalPadding,
    required this.onStartReview,
  });

  final bool hasActiveAttempt;
  final double horizontalPadding;
  final VoidCallback? onStartReview;

  @override
  Widget build(BuildContext context) {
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
            key: const Key('vocabularyStartReview'),
            text: hasActiveAttempt
                ? context.tr('vocabulary.collection.continueLearning')
                : context.tr('vocabulary.deckDetail.practice'),
            icon: Icon(
              hasActiveAttempt
                  ? Icons.play_circle_outline_rounded
                  : Icons.bolt_rounded,
              color: AppColors.white,
              size: 19,
            ),
            onPressed: onStartReview,
          ),
        ),
      ),
    );
  }
}
