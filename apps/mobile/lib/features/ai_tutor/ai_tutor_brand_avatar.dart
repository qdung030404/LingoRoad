import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_models.dart';

/// Avatar chính thức của Trợ lý Học tập AI sử dụng biểu trưng gốc của ứng dụng
/// LingoRoad (`brand/logo` -> `assets/figma/logo.svg`), đồng bộ hoàn toàn với
/// màn hình khởi động ứng dụng và không sử dụng ảnh chân dung giọng người.
class AiTutorBrandAvatar extends StatelessWidget {
  const AiTutorBrandAvatar({
    super.key,
    this.size = 36,
    this.showOnlineDot = false,
    this.showHeroRing = false,
  });

  static const String brandLogoAssetKey = 'brand/logo';

  final double size;
  final bool showOnlineDot;
  final bool showHeroRing;

  @override
  Widget build(BuildContext context) {
    final Widget avatarBody;
    if (showHeroRing) {
      final innerDiameter = (size - 12).clamp(20.0, size);
      avatarBody = Container(
        width: size,
        height: size,
        padding: AppSpacing.allXs,
        decoration: BoxDecoration(
          color: AppColors.grey0,
          shape: BoxShape.circle,
          border: AppBorders.solid(AppColors.primary200, width: 2),
          boxShadow: AppShadows.level1,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.grey0,
            shape: BoxShape.circle,
            border: AppBorders.primarySoft,
          ),
          child: ClipOval(
            child: ColoredBox(
              color: AppColors.grey0,
              child: Center(
                child: FigmaAsset(brandLogoAssetKey, size: innerDiameter * 0.78),
              ),
            ),
          ),
        ),
      );
    } else {
      avatarBody = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.grey0,
          shape: BoxShape.circle,
          border: AppBorders.solid(AppColors.primary200, width: 1.2),
        ),
        child: ClipOval(
          child: ColoredBox(
            color: AppColors.grey0,
            child: Center(
              child: FigmaAsset(brandLogoAssetKey, size: size * 0.76),
            ),
          ),
        ),
      );
    }

    if (!showOnlineDot) return avatarBody;

    final dotSize = size >= 36 ? 10.0 : 8.5;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatarBody,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              key: const Key('aiTutorBrandOnlineDot'),
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: AppColors.primary600,
                shape: BoxShape.circle,
                border: AppBorders.solid(AppColors.grey0, width: 1.75),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData iconForTutorSuggestion(TutorSuggestion s) {
  if (s.id == 'recent_lookup_drill') return Icons.history_edu_rounded;
  return switch (s.quickAction) {
    'REVIEW_YESTERDAY' => Icons.quiz_outlined,
    'LESSON_RECOMMEND' => Icons.compass_calibration_outlined,
    'VOCAB_EXPLAIN' => Icons.translate_rounded,
    'PRACTICE_PROMPT' => Icons.rate_review_outlined,
    'FSRS_STORY_DRILL' => Icons.auto_stories_outlined,
    'DECK_GENERATE' => Icons.library_add_outlined,
    'TRANSLATE_DRILL' => Icons.g_translate_rounded,
    'TEXT_ROLEPLAY' => Icons.forum_outlined,
    'SCHEDULE_ACTION' => Icons.schedule_rounded,
    'ERROR_REVIEW' => Icons.troubleshoot_rounded,
    _ => switch (s.id) {
      'word_grammar' => Icons.account_tree_outlined,
      'word_synonyms' => Icons.swap_horiz_rounded,
      'word_pronunciation' => Icons.graphic_eq_rounded,
      'word_more_examples' => Icons.format_quote_rounded,
      _ => Icons.lightbulb_outline_rounded,
    },
  };
}

String localizedTutorSuggestionLabel(
  BuildContext context,
  TutorSuggestion s,
) {
  if (s.quickAction == 'REVIEW_YESTERDAY') {
    const String yesterdayPrefix = 'Ôn bài hôm qua:';
    if (s.label.startsWith(yesterdayPrefix)) {
      final String title = s.label.substring(yesterdayPrefix.length).trim();
      final String base = context.tr('ai_tutor.suggestions.reviewYesterdayLabel');
      return title.isEmpty ? base : '$base: $title';
    }
    if (s.label.trim() == 'Kiểm tra bài gần đây') {
      return context.tr('ai_tutor.suggestions.reviewRecentLabel');
    }
    return context.tr('ai_tutor.suggestions.reviewYesterdayLabel');
  }
  return switch (s.quickAction) {
    'FSRS_STORY_DRILL' => context.tr('ai_tutor.suggestions.fsrsStoryLabel'),
    'DECK_GENERATE' => context.tr('ai_tutor.suggestions.deckGenerateLabel'),
    'TRANSLATE_DRILL' => context.tr('ai_tutor.suggestions.translateDrillLabel'),
    'TEXT_ROLEPLAY' => context.tr('ai_tutor.suggestions.textRoleplayLabel'),
    'LESSON_RECOMMEND' => context.tr('ai_tutor.suggestions.lessonRecommendLabel'),
    'VOCAB_EXPLAIN' => context.tr('ai_tutor.suggestions.vocabExplainLabel'),
    'PRACTICE_PROMPT' => context.tr('ai_tutor.suggestions.practicePromptLabel'),
    _ => s.label,
  };
}

String _subtitleForBentoSuggestion(BuildContext context, TutorSuggestion s) {
  if (s.id == 'recent_lookup_drill') {
    return context.tr('ai_tutor.welcome.bentoRecentLookup');
  }
  return switch (s.quickAction) {
    'REVIEW_YESTERDAY' => context.tr('ai_tutor.welcome.bentoReviewYesterday'),
    'LESSON_RECOMMEND' => context.tr('ai_tutor.welcome.bentoLessonRecommend'),
    'VOCAB_EXPLAIN' => context.tr('ai_tutor.welcome.bentoVocabExplain'),
    'PRACTICE_PROMPT' => context.tr('ai_tutor.welcome.bentoPracticePrompt'),
    'FSRS_STORY_DRILL' => context.tr('ai_tutor.welcome.bentoFsrsStory'),
    'DECK_GENERATE' => context.tr('ai_tutor.welcome.bentoDeckGenerate'),
    'TRANSLATE_DRILL' => context.tr('ai_tutor.welcome.bentoTranslateDrill'),
    'TEXT_ROLEPLAY' => context.tr('ai_tutor.welcome.bentoTextRoleplay'),
    _ => s.prompt,
  };
}

class AiTutorWelcomeHeroBento extends StatelessWidget {
  const AiTutorWelcomeHeroBento({
    super.key,
    required this.cefr,
    required this.suggestions,
    required this.onSelectSuggestion,
  });

  final String cefr;
  final List<TutorSuggestion> suggestions;
  final ValueChanged<TutorSuggestion> onSelectSuggestion;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          const AiTutorBrandAvatar(size: 68, showHeroRing: true),
          AppSpacing.gapH14,
          Text(
            context.tr('ai_tutor.welcome.greeting'),
            textAlign: TextAlign.center,
            style: designHeading(18, color: AppColors.grey900),
          ),
          AppSpacing.gapH6,
          Text(
            context.tr(
              'ai_tutor.welcome.intro',
              args: {'cefr': cefr},
            ),
            textAlign: TextAlign.center,
            style: designText(13.5, color: AppColors.grey700, height: 1.45),
          ),
          AppSpacing.gapH20,
          Column(
            key: const Key('aiTutorWelcomeBentoGrid'),
            children: [
              for (int i = 0; i < suggestions.length; i += 2) ...[
                if (i > 0) AppSpacing.gapH10,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _BentoSuggestionTile(
                          suggestion: suggestions[i],
                          onTap: () => onSelectSuggestion(suggestions[i]),
                        ),
                      ),
                      if (i + 1 < suggestions.length) ...[
                        AppSpacing.gapW10,
                        Expanded(
                          child: _BentoSuggestionTile(
                            suggestion: suggestions[i + 1],
                            onTap: () => onSelectSuggestion(suggestions[i + 1]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BentoSuggestionTile extends StatelessWidget {
  const _BentoSuggestionTile({required this.suggestion, required this.onTap});

  final TutorSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.grey0,
      borderRadius: AppRadius.cardRadius,
      child: InkWell(
        borderRadius: AppRadius.cardRadius,
        onTap: onTap,
        child: Container(
          padding: AppSpacing.all13,
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.outline,
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.tagRadius,
                ),
                child: Icon(
                  iconForTutorSuggestion(suggestion),
                  size: 18,
                  color: AppColors.primary700,
                ),
              ),
              AppSpacing.gapH10,
              Text(
                localizedTutorSuggestionLabel(context, suggestion),
                style: designText(
                  14,
                  weight: FontWeight.w700,
                  color: AppColors.grey900,
                  height: 1.25,
                ),
              ),
              AppSpacing.gapH4,
              Text(
                _subtitleForBentoSuggestion(context, suggestion),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: designText(12, color: AppColors.grey600, height: 1.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AiTutorWordFocusQuoteBar extends StatelessWidget {
  const AiTutorWordFocusQuoteBar({
    super.key,
    required this.word,
    required this.sentence,
  });

  final String word;
  final String sentence;

  TextSpan _buildHighlightedSentence(TextStyle baseStyle) {
    final cleanSentence = sentence.trim();
    final needle = word.trim();
    if (needle.isEmpty) return TextSpan(text: cleanSentence, style: baseStyle);
    final matchIndex =
        cleanSentence.toLowerCase().indexOf(needle.toLowerCase());
    if (matchIndex < 0) return TextSpan(text: cleanSentence, style: baseStyle);
    final matchEnd = matchIndex + needle.length;
    return TextSpan(
      style: baseStyle,
      children: [
        if (matchIndex > 0)
          TextSpan(text: cleanSentence.substring(0, matchIndex)),
        TextSpan(
          text: cleanSentence.substring(matchIndex, matchEnd),
          style: baseStyle.copyWith(
            backgroundColor: AppColors.primary100,
            color: AppColors.primary900,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (matchEnd < cleanSentence.length)
          TextSpan(text: cleanSentence.substring(matchEnd)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = designText(13, color: AppColors.grey800, height: 1.45);
    return Padding(
      padding: AppSpacing.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
      child: Container(
        key: const Key('aiTutorWordFocusQuoteBar'),
        decoration: BoxDecoration(
          color: AppColors.primary25.withValues(alpha: 0.6),
          borderRadius: AppRadius.cardSm,
          border: AppBorders.solid(AppColors.primary50),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3.5, color: AppColors.primary600),
              Expanded(
                child: Padding(
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s9,
                  ),
                  child: Text.rich(
                    _buildHighlightedSentence(baseStyle),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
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

class AiTutorScreenContextBanner extends StatelessWidget {
  const AiTutorScreenContextBanner({
    super.key,
    required this.screenLabel,
    required this.enabled,
    required this.onTap,
  });

  final String screenLabel;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
      child: Container(
        key: const Key('aiTutorScreenContextBanner'),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.grey0, AppColors.mint45],
          ),
          borderRadius: AppRadius.cardRadius,
          border: AppBorders.primaryLight,
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: AppRadius.cardRadius,
          child: InkWell(
            borderRadius: AppRadius.cardRadius,
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: AppSpacing.tilePadding,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.primary25,
                      borderRadius: AppRadius.tagRadius,
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      size: 18,
                      color: AppColors.primary700,
                    ),
                  ),
                  AppSpacing.gapW10,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'ai_tutor.banner.viewingScreen',
                            args: {'screenLabel': screenLabel},
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            13,
                            weight: FontWeight.w700,
                            color: AppColors.grey900,
                          ),
                        ),
                        AppSpacing.gapH1,
                        Text(
                          context.tr('ai_tutor.banner.tapToAsk'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            11.5,
                            weight: FontWeight.w500,
                            color: AppColors.primary700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.gapW8,
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: AppColors.primary700,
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
