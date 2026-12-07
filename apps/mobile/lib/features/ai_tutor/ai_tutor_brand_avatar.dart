import 'package:flutter/material.dart';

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
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.grey0,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary200, width: 2),
          boxShadow: AppShadows.level1,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.grey0,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary100),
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
          border: Border.all(color: AppColors.primary200, width: 1.2),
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
                border: Border.all(color: AppColors.grey0, width: 1.75),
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

String _subtitleForBentoSuggestion(TutorSuggestion s) {
  if (s.id == 'recent_lookup_drill') {
    return 'Ôn ngay các từ bạn vừa tra từ điển';
  }
  return switch (s.quickAction) {
    'REVIEW_YESTERDAY' => 'Làm mini-quiz củng cố bài cũ',
    'LESSON_RECOMMEND' => 'Gợi ý bài học hợp trình độ',
    'VOCAB_EXPLAIN' => 'Tra nghĩa, phiên âm & ví dụ',
    'PRACTICE_PROMPT' => 'Đề luyện theo chuẩn CEFR',
    'FSRS_STORY_DRILL' => 'Ghép từ khó nhớ thành truyện ngắn',
    'DECK_GENERATE' => 'Tạo & lưu nhanh cả bộ từ mới',
    'TRANSLATE_DRILL' => 'Dịch câu Việt → Anh & sửa tự nhiên',
    'TEXT_ROLEPLAY' => 'Nhắn tin đóng vai có gợi ý mẫu',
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          const AiTutorBrandAvatar(size: 68, showHeroRing: true),
          const SizedBox(height: 14),
          Text(
            'Chào bạn! Mình là LingoRoad',
            textAlign: TextAlign.center,
            style: designHeading(18, color: AppColors.grey900),
          ),
          const SizedBox(height: 6),
          Text(
            'Hỏi từ vựng, cấu trúc ngữ pháp hoặc chọn nhanh gợi ý phù hợp trình độ $cefr bên dưới để bắt đầu.',
            textAlign: TextAlign.center,
            style: designText(13.5, color: AppColors.grey700, height: 1.45),
          ),
          const SizedBox(height: 20),
          Column(
            key: const Key('aiTutorWelcomeBentoGrid'),
            children: [
              for (int i = 0; i < suggestions.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 10),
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
                        const SizedBox(width: 10),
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
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardRadius,
            border: Border.all(color: AppColors.grey200),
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
              const SizedBox(height: 10),
              Text(
                suggestion.label,
                style: designText(
                  14,
                  weight: FontWeight.w700,
                  color: AppColors.grey900,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _subtitleForBentoSuggestion(suggestion),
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 8),
      child: Container(
        key: const Key('aiTutorWordFocusQuoteBar'),
        decoration: BoxDecoration(
          color: AppColors.primary25.withValues(alpha: 0.6),
          borderRadius: AppRadius.cardSm,
          border: Border.all(color: AppColors.primary50),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3.5, color: AppColors.primary600),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 8),
      child: Container(
        key: const Key('aiTutorScreenContextBanner'),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.grey0, Color(0xFFF3FBF6)],
          ),
          borderRadius: AppRadius.cardRadius,
          border: Border.all(color: AppColors.primary200),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.cardRadius,
          child: InkWell(
            borderRadius: AppRadius.cardRadius,
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đang xem: $screenLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            13,
                            weight: FontWeight.w700,
                            color: AppColors.grey900,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Chạm để hỏi nhanh chủ điểm này',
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
                  const SizedBox(width: 8),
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
