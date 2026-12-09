import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'practice_pages.dart';
import 'sample_audio.dart';

class GrammarLessonPage extends StatelessWidget {
  const GrammarLessonPage({super.key, required this.model});
  final PreviewModel model;
  @override
  Widget build(BuildContext context) => PreviewSurface(
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.lesson.title'),
      bottom: CustomAppButton(
        text: context.tr('learning.lesson.startLearning'),
        onPressed: () => previewPush(
          context,
          PreviewQuizPage(model: model, kind: 'grammar'),
        ),
      ),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [
          learningHeading('Subject pronouns and\nverb to be', size: 28),
          AppSpacing.gapH8,
          learningBody(context.tr('learning.lesson.grammarSubtitle'), size: 14),
          AppSpacing.gapH24,
          LearningCard(
            gap: 12,
            children: [
              learningHeading(context.tr('learning.lesson.grammarStructure')),
              for (final line in [
                'S + am/is/are + C',
                'S + am/is/are + not + C',
                'Am/Is/Are + S + C ?',
              ])
                Text(
                  '•  $line',
                  style: designText(18, weight: FontWeight.w500),
                ),
            ],
          ),
          AppSpacing.gapH24,
          LearningCard(
            gap: 8,
            children: [
              learningHeading(context.tr('learning.lesson.openingExamples')),
              AppSpacing.gapH4,
              for (final parts in [
                ['Hello! ', 'I am', ' Lan. ', 'I am', ' from Hanoi.'],
                ['Lan ', 'is', ' a student.'],
                ['Lan and Mai ', 'are', ' from Hanoi.'],
              ])
                Text.rich(
                  TextSpan(
                    style: designText(16, weight: FontWeight.w500),
                    children: [
                      const TextSpan(text: '•  '),
                      for (var i = 0; i < parts.length; i++)
                        TextSpan(
                          text: parts[i],
                          style: i.isOdd
                              ? AppTextStyles.custom(
                                  color: AppColors.primary500,
                                  decoration: TextDecoration.underline,
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class VocabularyLessonPage extends StatelessWidget {
  const VocabularyLessonPage({super.key, required this.model});
  final PreviewModel model;
  @override
  Widget build(BuildContext context) => PreviewSurface(
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.lesson.title'),
      bottom: CustomAppButton(
        text: context.tr('learning.lesson.startLearning'),
        onPressed: () => previewPush(context, VocabularyWordPage(model: model)),
      ),
      child: ListView(
        padding: AppSpacing.allMd,
        children: [
          learningHeading('Family and relationships', size: 28),
          AppSpacing.gapH8,
          learningBody(context.tr('learning.lesson.vocabSubtitle'), size: 14),
          AppSpacing.gapH16,
          ClipRRect(
            borderRadius: AppRadius.cardRadius,
            child: const FigmaAsset(
              'vocabulary-lesson/imgImage59',
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
            ),
          ),
          AppSpacing.gapH24,
          LearningCard(
            children: [
              learningHeading(context.tr('learning.lesson.afterLessonTitle')),
              learningBody(
                context.tr('learning.lesson.afterLessonDesc'),
                size: 14,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  LearningPill(
                    context.tr(
                      'learning.lesson.wordsCount',
                      args: {'count': 10},
                    ),
                    small: true,
                    icon: const FigmaAsset(
                      'vocabulary-lesson/imgVuesaxLinearTaskSquare',
                      size: 20,
                    ),
                  ),
                  LearningPill(
                    context.tr(
                      'learning.lesson.minutesCount',
                      args: {'count': 10},
                    ),
                    small: true,
                    icon: const FigmaAsset(
                      'vocabulary-lesson/imgVuesaxLinearTimer',
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

const vocabularyWords = [
  ['mother', '/ˈmʌðə(r)/', 'My mother is a teacher.', 'Mẹ tôi là giáo viên.'],
  ['father', '/ˈfɑːðə(r)/', 'My father is a doctor.', 'Bố tôi là bác sĩ.'],
  ['sister', '/ˈsɪstə(r)/', 'My sister is a student.', 'Chị tôi là sinh viên.'],
  [
    'brother',
    '/ˈbrʌðə(r)/',
    'My brother likes football.',
    'Anh tôi thích bóng đá.',
  ],
  [
    'grandmother',
    '/ˈɡrænmʌðə(r)/',
    'My grandmother is kind.',
    'Bà tôi rất tốt bụng.',
  ],
  [
    'grandfather',
    '/ˈɡrænfɑːðə(r)/',
    'My grandfather likes reading.',
    'Ông tôi thích đọc sách.',
  ],
  [
    'parents',
    '/ˈpeərənts/',
    'My parents live in Hanoi.',
    'Bố mẹ tôi sống ở Hà Nội.',
  ],
  ['family', '/ˈfæməli/', 'I love my family.', 'Tôi yêu gia đình mình.'],
  [
    'daughter',
    '/ˈdɔːtə(r)/',
    'Their daughter is five.',
    'Con gái của họ năm tuổi.',
  ],
  ['son', '/sʌn/', 'Their son is a student.', 'Con trai của họ là sinh viên.'],
];

class VocabularyWordPage extends StatefulWidget {
  const VocabularyWordPage({super.key, required this.model});
  final PreviewModel model;
  @override
  State<VocabularyWordPage> createState() => _VocabularyWordPageState();
}

class _VocabularyWordPageState extends State<VocabularyWordPage> {
  int index = 0;
  void grid() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: AppSpacing.allLg,
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 10; i++)
              LearningPill(
                '${i + 1}',
                selected: index == i,
                onTap: () {
                  setState(() => index = i);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final word = vocabularyWords[index];
    return PreviewSurface(
      child: FigmaPage(
        titleStyle: designHeading(18),
        title: context.tr('learning.lesson.part1StudyVocab'),
        bottom: PreviewToolbar(
          index: index,
          total: 10,
          onBack: index == 0 ? null : () => setState(() => index--),
          onGrid: grid,
          onNext: () {
            if (index < 9) {
              setState(() => index++);
            } else {
              previewPush(
                context,
                PreviewQuizPage(model: widget.model, kind: 'vocabulary'),
              );
            }
          },
        ),
        child: ListView(
          padding: AppSpacing.allMd,
          children: [
            PreviewProgress(
              index: index,
              total: 10,
              label: context.tr(
                'learning.lesson.wordProgress',
                args: {'index': index + 1, 'total': 10},
              ),
              sections: true,
            ),
            FigmaCard(
              padding: AppSpacing.allMd,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.tagRadius,
                    child: SizedBox(
                      height: 180,
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, bounds) => OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: 329,
                          child: FigmaAsset(
                            index == 0
                                ? 'vocabulary-word/imgImage59'
                                : 'vocabulary-lesson/imgImage59',
                            width: bounds.maxWidth,
                            height: index == 0 ? 329 : 180,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                  AppSpacing.gapH16,
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            learningHeading(word[0], size: 36),
                            AppSpacing.gapH8,
                            learningBody(
                              '${word[1]} · ${context.tr('learning.lesson.partOfSpeechNoun')}',
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                      SampleAudio(
                        key: ValueKey(word[0]),
                        asset: word[0],
                        label: context.tr('learning.lesson.listenPronunciation'),
                        dark: true,
                      ),
                    ],
                  ),
                  const Padding(
                    padding: AppSpacing.vertical16,
                    child: Divider(height: 1, color: AppColors.grey100),
                  ),
                  Text.rich(
                    TextSpan(
                      style: designText(18, weight: FontWeight.w500),
                      children: [
                        TextSpan(
                          text: word[2].split(' ').take(2).join(' '),
                          style: AppTextStyles.custom(
                            color: AppColors.primary500,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        TextSpan(
                          text: ' ${word[2].split(' ').skip(2).join(' ')}',
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.gapH8,
                  learningBody(word[3], size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
