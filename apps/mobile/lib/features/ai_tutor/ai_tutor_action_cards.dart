import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'ai_tutor_cards.dart';
import 'ai_tutor_models.dart';

class TutorDeckDraftCardView extends StatefulWidget {
  const TutorDeckDraftCardView({
    super.key,
    required this.card,
    this.excludedIndices = const <int>{},
    this.savedDeckName,
    this.isSaving = false,
    this.onToggleWord,
    this.onSaveDeck,
  });
  final TutorDeckDraftCard card;
  final Set<int> excludedIndices;
  final String? savedDeckName;
  final bool isSaving;
  final ValueChanged<int>? onToggleWord;
  final Future<void> Function(String, List<TutorVocabCard>)? onSaveDeck;
  @override
  State<TutorDeckDraftCardView> createState() => _TutorDeckDraftCardViewState();
}

class _TutorDeckDraftCardViewState extends State<TutorDeckDraftCardView> {
  late final _nameCtrl = TextEditingController(text: widget.card.deckName);
  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSaved =
        widget.savedDeckName != null && widget.savedDeckName!.isNotEmpty;
    final selectedWords = <TutorVocabCard>[
      for (int i = 0; i < widget.card.words.length; i++)
        if (!widget.excludedIndices.contains(i)) widget.card.words[i],
    ];

    return Container(
      key: const Key('tutorDeckDraftCard'),
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _badge(context.tr('ai_tutor.deck.suggestedBadge'), AppColors.primary25, AppColors.primary700),
              AppSpacing.gapW6,
              _badge(
                context.tr('ai_tutor.deck.cefrBadge', args: {'cefr': widget.card.cefr}),
                AppColors.grey25,
                AppColors.grey800,
                AppColors.grey200,
              ),
              const Spacer(),
              Text(
                context.tr(
                  'ai_tutor.deck.selectedCount',
                  args: {'selected': selectedWords.length, 'total': widget.card.words.length},
                ),
                style: designText(12, weight: FontWeight.w600, color: AppColors.grey700),
              ),
            ],
          ),
          AppSpacing.gapSm,
          TextField(
            key: const Key('tutorDeckDraftNameInput'),
            controller: _nameCtrl,
            enabled: !isSaved && !widget.isSaving,
            maxLength: 60,
            style: designHeading(15, color: AppColors.grey900),
            decoration: InputDecoration(
              labelText: context.tr('ai_tutor.deck.nameLabel'),
              labelStyle: designText(12, color: AppColors.grey600),
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: AppColors.grey25,
              contentPadding: AppSpacing.tilePadding,
              border: OutlineInputBorder(
                borderRadius: AppRadius.cardSm,
                borderSide: AppBorders.outlineSide,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.cardSm,
                borderSide: AppBorders.outlineSide,
              ),
            ),
          ),
          AppSpacing.gapSm,
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount: widget.card.words.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.grey100),
              itemBuilder: (context, index) {
                final w = widget.card.words[index];
                final checked = !widget.excludedIndices.contains(index);
                return InkWell(
                  onTap: isSaved || widget.isSaving
                      ? null
                      : () => widget.onToggleWord?.call(index),
                  child: Padding(
                    padding: AppSpacing.symmetric(vertical: AppSpacing.s7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: AppSpacing.s22,
                          height: AppSpacing.s22,
                          child: Checkbox(
                            value: checked,
                            activeColor: AppColors.primary600,
                            onChanged: isSaved || widget.isSaving
                                ? null
                                : (_) => widget.onToggleWord?.call(index),
                          ),
                        ),
                        AppSpacing.gapW8,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: ContextualLookupText.plain(
                                      w.word,
                                      style: designText(
                                        14,
                                        weight: FontWeight.w700,
                                        color: checked
                                            ? AppColors.grey900
                                            : AppColors.grey500,
                                      ),
                                    ),
                                  ),
                                  if (w.partOfSpeech.isNotEmpty) ...[
                                    AppSpacing.gapW6,
                                    Text(
                                      '(${w.partOfSpeech})',
                                      style: designText(
                                        12,
                                        color: AppColors.grey600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                w.meaningVi,
                                style: designText(
                                  13,
                                  color: checked
                                      ? AppColors.grey700
                                      : AppColors.grey400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          AppSpacing.gapMd,
          CustomAppButton(
            key: const Key('tutorDeckDraftSaveButton'),
            text: isSaved
                ? context.tr('ai_tutor.deck.savedToDeck', args: {'deckName': widget.savedDeckName ?? ''})
                : (widget.isSaving
                      ? context.tr('ai_tutor.deck.creating')
                      : context.tr('ai_tutor.deck.saveWords', args: {'count': selectedWords.length})),
            isSecondary: isSaved,
            borderRadius: AppRadius.pill,
            fontSize: 14,
            onPressed: isSaved || widget.isSaving || selectedWords.isEmpty || widget.onSaveDeck == null
                ? null
                : () {
                    final targetName = _nameCtrl.text.trim().isEmpty
                        ? widget.card.deckName
                        : _nameCtrl.text.trim();
                    widget.onSaveDeck!(targetName, selectedWords);
                  },
          ),
        ],
      ),
    );
  }
}

class TutorScheduleActionCardView extends StatelessWidget {
  const TutorScheduleActionCardView({
    super.key,
    required this.card,
    this.isApplied = false,
    this.isApplying = false,
    this.onApply,
  });

  final TutorScheduleActionCard card;
  final bool isApplied;
  final bool isApplying;
  final VoidCallback? onApply;

  static String _skillLabel(BuildContext context, String kind) =>
      switch (kind.toUpperCase()) {
        'GRAMMAR' => context.tr('ai_tutor.lessonCard.kindGrammar'),
        'VOCABULARY' => context.tr('ai_tutor.lessonCard.kindVocabulary'),
        'READING' => context.tr('ai_tutor.lessonCard.kindReading'),
        'LISTENING' => context.tr('ai_tutor.lessonCard.kindListening'),
        'SPEAKING' => context.tr('ai_tutor.lessonCard.kindSpeaking'),
        'WRITING' => context.tr('ai_tutor.lessonCard.kindWriting'),
        _ => kind,
      };

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      if (card.todayGoalMinutes != null)
        context.tr('ai_tutor.schedule.todayGoal', args: {'minutes': card.todayGoalMinutes!}),
      if (card.dailyGoalMinutes != null)
        context.tr('ai_tutor.schedule.dailyGoal', args: {'minutes': card.dailyGoalMinutes!}),
      if (card.preferredKinds.isNotEmpty)
        context.tr(
          'ai_tutor.schedule.preferredKinds',
          args: {'kinds': card.preferredKinds.map((k) => _skillLabel(context, k)).join(', ')},
        ),
      if (card.reminderEnabled == false)
        context.tr('ai_tutor.schedule.reminderOff')
      else if (card.reminderTime != null)
        context.tr('ai_tutor.schedule.reminderTime', args: {'time': card.reminderTime!})
      else if (card.reminderEnabled == true)
        context.tr('ai_tutor.schedule.reminderOn'),
    ];

    return Container(
      key: const Key('tutorScheduleActionCard'),
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.primaryLight,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.tune_rounded,
                size: 18,
                color: AppColors.primary700,
              ),
              AppSpacing.gapW6,
              Expanded(
                child: Text(
                  context.tr('ai_tutor.schedule.title'),
                  style: designHeading(15, color: AppColors.grey900),
                ),
              ),
            ],
          ),
          AppSpacing.gapXs,
          Text(
            card.summaryVi,
            style: designText(13.5, color: AppColors.grey800, height: 1.45),
          ),
          if (chips.isNotEmpty) ...[
            AppSpacing.gapSm,
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in chips)
                  _badge(
                    item,
                    AppColors.primary25,
                    AppColors.primary800,
                    AppColors.primary100,
                  ),
              ],
            ),
          ],
          AppSpacing.gapMd,
          CustomAppButton(
            key: const Key('tutorScheduleApplyButton'),
            text: isApplied
                ? context.tr('ai_tutor.schedule.applied')
                : (isApplying
                      ? context.tr('ai_tutor.schedule.updating')
                      : context.tr('ai_tutor.schedule.applyNow')),
            isSecondary: isApplied,
            borderRadius: AppRadius.pill,
            fontSize: 14,
            onPressed: isApplied || isApplying ? null : onApply,
          ),
        ],
      ),
    );
  }
}

class TutorWeeklyDigestCardView extends StatelessWidget {
  const TutorWeeklyDigestCardView({
    super.key,
    required this.card,
    this.onOpenLesson,
  });

  final TutorWeeklyDigestCard card;
  final void Function(TutorLessonCard lesson)? onOpenLesson;

  Widget _statBox(String value, String label) => Expanded(
    child: Container(
      padding: AppSpacing.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.s6,
      ),
      decoration: const BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      child: Column(
        children: [
          Text(value, style: designHeading(16, color: AppColors.primary700)),
          AppSpacing.gapH2,
          Text(label, textAlign: TextAlign.center, style: designText(11.5, color: AppColors.grey700)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tutorWeeklyDigestCard'),
      margin: AppSpacing.top8,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.primaryLight,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _badge(
                context.tr('ai_tutor.digest.weeklyBadge', args: {'weekKey': card.weekKey}),
                AppColors.primary25,
                AppColors.primary700,
              ),
              AppSpacing.gapW6,
              _badge(
                context.tr('ai_tutor.digest.freeQuotaBadge'),
                AppColors.grey25,
                AppColors.grey700,
                AppColors.grey200,
              ),
            ],
          ),
          AppSpacing.gapSm,
          Row(
            children: [
              _statBox(
                context.tr('ai_tutor.digest.minutesShort', args: {'minutes': card.totalMinutes}),
                context.tr('ai_tutor.digest.pastSevenDays'),
              ),
              AppSpacing.gapW8,
              _statBox('${card.completedLessons}', context.tr('ai_tutor.digest.lessonsLabel')),
              AppSpacing.gapW8,
              _statBox('${card.rememberedWords}', context.tr('ai_tutor.digest.rememberedWordsLabel')),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            card.summaryVi,
            style: designText(13.5, color: AppColors.grey900, height: 1.45),
          ),
          if (card.focusNextWeekVi.trim().isNotEmpty) ...[
            AppSpacing.gapSm,
            Container(
              width: double.infinity,
              padding: AppSpacing.all10,
              decoration: BoxDecoration(
                color: AppColors.primary25,
                borderRadius: AppRadius.cardSm,
              ),
              child: Text(
                context.tr('ai_tutor.digest.nextWeekFocus', args: {'focus': card.focusNextWeekVi}),
                style: designText(13, weight: FontWeight.w600, color: AppColors.primary900, height: 1.4),
              ),
            ),
          ],
          if (card.recommendedLesson != null)
            TutorLessonCardView(
              card: card.recommendedLesson!,
              onStartLesson: onOpenLesson == null
                  ? null
                  : () => onOpenLesson!(card.recommendedLesson!),
            ),
        ],
      ),
    );
  }
}

Widget _badge(String text, Color bg, Color fg, [Color? border]) => Container(
  padding: AppSpacing.pillSmPadding,
  decoration: BoxDecoration(
    color: bg,
    borderRadius: AppRadius.pill,
    border: border == null ? null : AppBorders.solid(border),
  ),
  child: Text(text, style: designText(12, weight: FontWeight.w600, color: fg)),
);
