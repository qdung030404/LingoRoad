import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart';
import 'offline_dictionary_models.dart';
import 'offline_sentence_translator.dart';
part 'dictionary_word_detail_view.dart';

class DictionaryEmptyWelcomeView extends StatelessWidget {
  const DictionaryEmptyWelcomeView({
    super.key,
    required this.history,
    required this.onOpenTranslateMode,
    required this.onTapHistory,
    required this.onDeleteHistory,
    required this.onClearHistory,
  });

  final List<String> history;
  final VoidCallback onOpenTranslateMode;
  final ValueChanged<String> onTapHistory;
  final ValueChanged<String> onDeleteHistory;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.s14,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.grey0,
            borderRadius: AppRadius.cardLgRadius,
            border: AppBorders.solid(AppColors.petrolBorder),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.petrolIconBg,
                      borderRadius: AppRadius.smRadius,
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 18,
                      color: AppColors.petrolInk,
                    ),
                  ),
                  AppSpacing.gapW10,
                  Expanded(
                    child: Text(
                      context.tr('dictionary.welcome.title'),
                      style: designText(
                        AppTextSizes.base,
                        weight: FontWeight.w700,
                        color: AppColors.grey900,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH8,
              Text(
                context.tr('dictionary.welcome.subtitle'),
                style: designText(
                  AppTextSizes.smPlus,
                  color: AppColors.grey700,
                  height: 1.45,
                ),
              ),
              AppSpacing.gapH12,
              InkWell(
                borderRadius: AppRadius.cardSm,
                onTap: onOpenTranslateMode,
                child: Container(
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.petrolBg,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.petrolBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.translate_rounded,
                        size: 17,
                        color: AppColors.petrolInk,
                      ),
                      AppSpacing.gapW8,
                      Expanded(
                        child: Text(
                          context.tr('dictionary.welcome.openTranslateBanner'),
                          style: designText(
                            AppTextSizes.smPlus,
                            weight: FontWeight.w600,
                            color: AppColors.petrolInk,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.petrolInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (history.isNotEmpty) ...[
          AppSpacing.gapH18,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('dictionary.welcome.recentTitle'),
                style: designText(
                  AppTextSizes.mdSm,
                  weight: FontWeight.w700,
                  color: AppColors.grey700,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.petrolInk,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onClearHistory,
                child: Text(context.tr('dictionary.welcome.clearAll')),
              ),
            ],
          ),
          AppSpacing.gapH6,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in history)
                InputChip(
                  label: Text(
                    w,
                    style: designText(
                      AppTextSizes.mdSm,
                      weight: FontWeight.w500,
                      color: AppColors.grey900,
                    ),
                  ),
                  backgroundColor: AppColors.grey0,
                  side: AppBorders.outlineSide,
                  shape: const StadiumBorder(),
                  onPressed: () => onTapHistory(w),
                  onDeleted: () => onDeleteHistory(w),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class DictionaryInlineSentenceBanner extends StatelessWidget {
  const DictionaryInlineSentenceBanner({
    super.key,
    required this.inlineResult,
    required this.onOpenTranslateTab,
  });

  final SentenceTranslationResult? inlineResult;
  final VoidCallback onOpenTranslateTab;

  @override
  Widget build(BuildContext context) {
    final inline = inlineResult;
    return Container(
      padding: AppSpacing.all14,
      decoration: BoxDecoration(
        color: AppColors.petrolBg,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.solid(AppColors.petrolBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.translate_rounded,
                size: 16,
                color: AppColors.petrolInk,
              ),
              AppSpacing.gapW6,
              Text(
                context.tr('dictionary.inlineSentence.title'),
                style: designText(
                  AppTextSizes.sm,
                  weight: FontWeight.w700,
                  color: AppColors.petrolInk,
                ),
              ),
            ],
          ),
          AppSpacing.gapH6,
          if (inline != null && inline.translatedText.isNotEmpty) ...[
            Text(
              inline.translatedText,
              style: designText(
                AppTextSizes.lg,
                weight: FontWeight.w600,
                color: AppColors.grey900,
                height: 1.45,
              ),
            ),
            AppSpacing.gapH8,
          ],
          InkWell(
            borderRadius: AppRadius.pill,
            onTap: onOpenTranslateTab,
            child: Padding(
              padding: AppSpacing.symmetric(vertical: AppSpacing.xxs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    inline != null
                        ? context.tr('dictionary.inlineSentence.openFull')
                        : context.tr(
                            'dictionary.inlineSentence.translateOffline',
                          ),
                    style: designText(
                      AppTextSizes.smPlus,
                      weight: FontWeight.w700,
                      color: AppColors.petrol,
                    ),
                  ),
                  AppSpacing.gapW4,
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: AppColors.petrol,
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

class DictionaryWordHitCard extends StatelessWidget {
  const DictionaryWordHitCard({
    super.key,
    required this.hit,
    required this.speakingWord,
    required this.onTap,
    required this.onSpeak,
  });

  final DictionarySearchHit hit;
  final String? speakingWord;
  final VoidCallback onTap;
  final Future<void> Function(String word) onSpeak;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.grey0,
      borderRadius: AppRadius.cardRadius,
      child: InkWell(
        borderRadius: AppRadius.cardRadius,
        onTap: onTap,
        child: Container(
          padding: AppSpacing.fromLTRB(
            AppSpacing.s14,
            AppSpacing.s12,
            AppSpacing.sm,
            AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.subtle,
            boxShadow: AppShadows.level1,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          hit.word,
                          style: designText(
                            AppTextSizes.xl,
                            weight: FontWeight.w700,
                            color: AppColors.grey900,
                          ),
                        ),
                        if (hit.phonetic.isNotEmpty)
                          Text(
                            hit.phonetic,
                            style: AppTextStyles.ipa(
                              fontSize: AppTextSizes.smPlus,
                            ),
                          ),
                        if (hit.partOfSpeech.isNotEmpty)
                          Container(
                            padding: AppSpacing.pillXsPadding,
                            decoration: const BoxDecoration(
                              color: AppColors.petrolIconBg,
                              borderRadius: AppRadius.xsRadius,
                            ),
                            child: Text(
                              hit.partOfSpeech,
                              style: designText(
                                AppTextSizes.xs,
                                weight: FontWeight.w600,
                                color: AppColors.petrolInk,
                              ),
                            ),
                          ),
                        if (hit.matchDirection == DictionaryDirection.viToEn)
                          Container(
                            padding: AppSpacing.pillXsPadding,
                            decoration: const BoxDecoration(
                              color: AppColors.petrol,
                              borderRadius: AppRadius.xsRadius,
                            ),
                            child: Text(
                              context.tr('dictionary.direction.viToEn'),
                              style: designText(
                                AppTextSizes.xsPlus,
                                weight: FontWeight.w700,
                                color: AppColors.grey0,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (hit.lemma != null && hit.lemma!.isNotEmpty) ...[
                      AppSpacing.gapH3,
                      Text(
                        context.tr(
                          'dictionary.word.rootWord',
                          args: {'lemma': hit.lemma},
                        ),
                        style: designText(
                          AppTextSizes.sm,
                          weight: FontWeight.w600,
                          color: AppColors.petrolInk,
                        ),
                      ),
                    ],
                    if (hit.shortMeaning.isNotEmpty) ...[
                      AppSpacing.gapH4,
                      Text(
                        hit.shortMeaning,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: designText(
                          AppTextSizes.md,
                          color: AppColors.grey800,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('dictionary.word.listenPronunciation'),
                onPressed: speakingWord != null
                    ? null
                    : () => unawaited(onSpeak(hit.word)),
                icon: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.petrolBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    speakingWord == hit.word
                        ? Icons.volume_up_rounded
                        : Icons.volume_up_outlined,
                    size: 18,
                    color: AppColors.petrolInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DictionarySlidingModeSwitcher extends StatelessWidget {
  const DictionarySlidingModeSwitcher({
    super.key,
    required this.isTranslate,
    required this.duration,
    required this.onSelectLookup,
    required this.onSelectTranslate,
  });

  final bool isTranslate;
  final Duration duration;
  final VoidCallback onSelectLookup;
  final VoidCallback onSelectTranslate;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: AppSpacing.allXs,
      decoration: const BoxDecoration(
        color: AppColors.grey50,
        borderRadius: AppRadius.pill,
        border: AppBorders.subtle,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                left: isTranslate ? halfWidth : 0,
                top: 0,
                bottom: 0,
                width: halfWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.petrol,
                    borderRadius: AppRadius.pill,
                    boxShadow: AppShadows.single(
                      color: AppColors.petrol.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _segmentLabel(
                      key: const Key('dictModeLookupTab'),
                      icon: Icons.search_rounded,
                      label: context.tr('dictionary.mode.lookup'),
                      selected: !isTranslate,
                      onTap: onSelectLookup,
                    ),
                  ),
                  Expanded(
                    child: _segmentLabel(
                      key: const Key('dictModeTranslateTab'),
                      icon: Icons.translate_rounded,
                      label: context.tr('dictionary.mode.translate'),
                      selected: isTranslate,
                      onTap: onSelectTranslate,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _segmentLabel({
    required Key key,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        key: key,
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.grey0 : AppColors.grey700,
              ),
              AppSpacing.gapW6,
              AnimatedDefaultTextStyle(
                duration: duration,
                curve: Curves.easeOutCubic,
                style: designText(
                  AppTextSizes.mdSm,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.grey0 : AppColors.grey700,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DictionaryAnimatedKeepAliveDeck extends StatefulWidget {
  const DictionaryAnimatedKeepAliveDeck({
    super.key,
    required this.activeIndex,
    required this.duration,
    required this.children,
  });

  final int activeIndex;
  final Duration duration;
  final List<Widget> children;

  @override
  State<DictionaryAnimatedKeepAliveDeck> createState() =>
      _DictionaryAnimatedKeepAliveDeckState();
}

class _DictionaryAnimatedKeepAliveDeckState
    extends State<DictionaryAnimatedKeepAliveDeck> {
  final Set<int> _visibleIndices = <int>{};

  @override
  void initState() {
    super.initState();
    _visibleIndices.add(widget.activeIndex);
  }

  @override
  void didUpdateWidget(covariant DictionaryAnimatedKeepAliveDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      _visibleIndices.add(widget.activeIndex);
      if (widget.duration == Duration.zero) {
        _visibleIndices
          ..clear()
          ..add(widget.activeIndex);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _buildPane(i, widget.children[i]),
      ],
    );
  }

  Widget _buildPane(int index, Widget child) {
    final isActive = index == widget.activeIndex;
    final offstage = !isActive && !_visibleIndices.contains(index);
    final Offset hiddenOffset = switch (index) {
      0 => const Offset(-0.04, 0),
      1 => const Offset(0.04, 0),
      _ => const Offset(0, 0.03),
    };
    return Offstage(
      offstage: offstage,
      child: IgnorePointer(
        ignoring: !isActive,
        child: AnimatedOpacity(
          duration: widget.duration,
          curve: Curves.easeOutCubic,
          opacity: isActive ? 1.0 : 0.0,
          onEnd: () {
            if (!isActive && mounted && _visibleIndices.remove(index)) {
              setState(() {});
            }
          },
          child: AnimatedSlide(
            duration: widget.duration,
            curve: Curves.easeOutCubic,
            offset: isActive ? Offset.zero : hiddenOffset,
            child: TickerMode(enabled: isActive, child: child),
          ),
        ),
      ),
    );
  }
}
