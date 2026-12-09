import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_spacing.dart';
import '../vocabulary/curated_topics_widgets.dart';
import '../vocabulary/vocabulary_controller.dart';
import 'learning_widgets.dart';
import 'lesson_pages.dart';
import 'practice_pages.dart';
import 'preview_model.dart';
import 'weekly_plan_pages.dart';

/// Builds the static preview roadmap sections when no live learner account is signed in.
List<Widget> buildSampleRoadSections({
  required BuildContext context,
  required bool vocabulary,
  required PreviewModel model,
  required VocabularyController? vocabularyController,
  required ValueChanged<String> onOpenDeck,
}) {
  final List<String> names = vocabulary
      ? const [
          'Greetings and introductions',
          'Days, months and time',
          'Numbers',
          'Personal information',
          'Family and relationships',
        ]
      : const [
          "Subject pronouns and 'to be'",
          'Basic sentence structure',
          'Possessive adjectives',
        ];
  final List<String> subtitles = vocabulary
      ? [
          context.tr('learning.preview.sampleVocabSub1'),
          context.tr('learning.preview.sampleVocabSub2'),
          context.tr('learning.preview.sampleVocabSub3'),
          context.tr('learning.preview.sampleVocabSub4'),
          context.tr('learning.preview.sampleVocabSub5'),
        ]
      : [
          context.tr('learning.preview.sampleGrammarSub1'),
          context.tr('learning.preview.sampleGrammarSub2'),
          context.tr('learning.preview.sampleGrammarSub3'),
        ];
  return [
    if (vocabulary && vocabularyController != null)
      CuratedTopicsCatalogue(
        controller: vocabularyController,
        onOpenDeck: onOpenDeck,
      )
    else ...[
      Row(
        children: [
          Expanded(
            child: learningHeading(
              context.tr('learning.preview.sampleStageOne'),
            ),
          ),
          learningBody(vocabulary ? '1/4' : '1/3', size: 20),
        ],
      ),
      AppSpacing.gapH12,
      for (var i = 0; i < names.length; i++) ...[
        learningCatalogCard(
          names[i],
          subtitles[i],
          i,
          () => previewPush(
            context,
            vocabulary
                ? VocabularyLessonPage(model: model)
                : GrammarLessonPage(model: model),
          ),
          source: vocabulary ? 'vocabulary-road' : 'grammar-road',
        ),
        AppSpacing.gapH12,
      ],
    ],
  ];
}

/// Builds the static preview practice list when no live learner account is signed in.
List<Widget> buildSamplePracticeSections({
  required BuildContext context,
  required PracticeSkill skill,
  required PreviewModel model,
}) => [
  Row(
    children: [
      Expanded(
        child: learningHeading(
          context.tr('learning.preview.sampleStageOne'),
        ),
      ),
      learningBody('1/3', size: 20),
    ],
  ),
  AppSpacing.gapH12,
  for (var i = 0; i < 3; i++) ...[
    learningCatalogCard(
      i == 0
          ? skill.title
          : i == 1
          ? 'Personal Information'
          : 'Family and Relationships',
      i == 0
          ? skill.description
          : i == 1
          ? context.tr('learning.preview.samplePracticeSub1')
          : context.tr('learning.preview.samplePracticeSub2'),
      i,
      () => previewPush(
        context,
        PracticeIntroPage(skill: skill, model: model),
      ),
    ),
    AppSpacing.gapH12,
  ],
];
