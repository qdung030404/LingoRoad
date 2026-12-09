import 'package:flutter/material.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../vocabulary/lesson_vocabulary_section.dart';
import '../vocabulary/vocabulary_controller.dart';

class ListeningPreparation extends StatelessWidget {
  const ListeningPreparation({
    super.key,
    required this.preparation,
    required this.words,
    this.coverImageUrl,
    this.vocabulary,
  });

  final Json? preparation;
  final List<Json> words;
  final String? coverImageUrl;
  final VocabularyController? vocabulary;

  @override
  Widget build(BuildContext context) {
    final situation = preparation?['situation'] as String? ?? '';
    final objective = preparation?['objective'] as String? ?? '';
    final hasHero = coverImageUrl != null && coverImageUrl!.trim().isNotEmpty;
    final hasPrep = situation.isNotEmpty || objective.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasHero) ...[
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.primarySoft,
            ),
            child: ClipRRect(
              borderRadius: AppRadius.cardRadius,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: LearningMediaImage(
                  key: const ValueKey('listening-prep-hero-image'),
                  imageUrl: coverImageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  semanticLabel: context.tr(
                    'learning.listening.prepHeroSemantic',
                  ),
                ),
              ),
            ),
          ),
          if (hasPrep || words.isNotEmpty) AppSpacing.gapH16,
        ],
        if (hasPrep)
          FigmaCard(
            padding: AppSpacing.allMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PracticeSectionHeader(
                  icon: 'practice/imgVuesaxLinearHeadphone',
                  title: context.tr('learning.listening.prepTitle'),
                ),
                AppSpacing.gapH14,
                if (situation.isNotEmpty)
                  _prepBox(
                    label: context.tr('learning.listening.prepSituation'),
                    labelColor: AppColors.primary700,
                    text: situation,
                    weight: FontWeight.w500,
                    textColor: AppColors.grey900,
                  ),
                if (situation.isNotEmpty && objective.isNotEmpty)
                  AppSpacing.gapH10,
                if (objective.isNotEmpty)
                  _prepBox(
                    label: context.tr('learning.listening.prepObjective'),
                    labelColor: AppColors.grey700,
                    text: objective,
                    weight: FontWeight.w400,
                    textColor: AppColors.grey800,
                  ),
              ],
            ),
          ),
        if (words.isNotEmpty) ...[
          if (hasPrep) AppSpacing.gapH16,
          LessonVocabularySection(
            items: words,
            controller: vocabulary,
            source: 'listening',
          ),
        ],
      ],
    );
  }

  Widget _prepBox({
    required String label,
    required Color labelColor,
    required String text,
    required FontWeight weight,
    required Color textColor,
  }) => Container(
    width: double.infinity,
    padding: AppSpacing.all12,
    decoration: BoxDecoration(
      color: AppColors.grey25,
      borderRadius: AppRadius.cardSm,
      border: AppBorders.subtle,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: designText(12, weight: FontWeight.w600, color: labelColor),
        ),
        AppSpacing.gapH4,
        ContextualLookupText.plain(
          text,
          style: designText(14, weight: weight, color: textColor, height: 1.45),
        ),
      ],
    ),
  );
}
