import 'package:flutter/material.dart';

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
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _badge('Bộ từ gợi ý', AppColors.primary25, AppColors.primary700),
              const SizedBox(width: 6),
              _badge(
                'CEFR ${widget.card.cefr}',
                AppColors.grey25,
                AppColors.grey800,
                AppColors.grey200,
              ),
              const Spacer(),
              Text(
                '${selectedWords.length}/${widget.card.words.length} từ',
                style: designText(
                  12,
                  weight: FontWeight.w600,
                  color: AppColors.grey700,
                ),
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
              labelText: 'Tên bộ từ vựng',
              labelStyle: designText(12, color: AppColors.grey600),
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: AppColors.grey25,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.cardSm,
                borderSide: const BorderSide(color: AppColors.grey200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.cardSm,
                borderSide: const BorderSide(color: AppColors.grey200),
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
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: Checkbox(
                            value: checked,
                            activeColor: AppColors.primary600,
                            onChanged: isSaved || widget.isSaving
                                ? null
                                : (_) => widget.onToggleWord?.call(index),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                                    const SizedBox(width: 6),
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
                ? 'Đã lưu vào bộ: ${widget.savedDeckName}'
                : (widget.isSaving
                      ? 'Đang tạo bộ từ…'
                      : 'Lưu ${selectedWords.length} từ vào Từ của tôi'),
            isSecondary: isSaved,
            borderRadius: AppRadius.pill,
            fontSize: 14,
            onPressed:
                isSaved ||
                    widget.isSaving ||
                    selectedWords.isEmpty ||
                    widget.onSaveDeck == null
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

  static String _skillLabelVi(String kind) => switch (kind.toUpperCase()) {
    'GRAMMAR' => 'Ngữ pháp',
    'VOCABULARY' => 'Từ vựng',
    'READING' => 'Đọc hiểu',
    'LISTENING' => 'Nghe hiểu',
    'SPEAKING' => 'Luyện nói',
    'WRITING' => 'Luyện viết',
    _ => kind,
  };

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      if (card.todayGoalMinutes != null)
        'Hôm nay: ${card.todayGoalMinutes} phút',
      if (card.dailyGoalMinutes != null)
        'Mặc định: ${card.dailyGoalMinutes} phút/ngày',
      if (card.preferredKinds.isNotEmpty)
        'Ưu tiên: ${card.preferredKinds.map(_skillLabelVi).join(', ')}',
      if (card.reminderEnabled == false)
        'Nhắc học: Tắt'
      else if (card.reminderTime != null)
        'Nhắc học: ${card.reminderTime}'
      else if (card.reminderEnabled == true)
        'Nhắc học: Bật',
    ];

    return Container(
      key: const Key('tutorScheduleActionCard'),
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary200),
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
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Đề xuất điều chỉnh lịch học',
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
                ? 'Đã áp dụng thay đổi'
                : (isApplying ? 'Đang cập nhật…' : 'Áp dụng ngay'),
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
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: AppColors.grey100),
      ),
      child: Column(
        children: [
          Text(value, style: designHeading(16, color: AppColors.primary700)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: designText(11.5, color: AppColors.grey700)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tutorWeeklyDigestCard'),
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.grey0,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary200),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _badge('Báo cáo tuần ${card.weekKey}', AppColors.primary25, AppColors.primary700),
              const SizedBox(width: 6),
              _badge('Miễn phí quota', AppColors.grey25, AppColors.grey700, AppColors.grey200),
            ],
          ),
          AppSpacing.gapSm,
          Row(
            children: [
              _statBox('${card.totalMinutes}p', '7 ngày qua'),
              const SizedBox(width: 8),
              _statBox('${card.completedLessons}', 'Bài học'),
              const SizedBox(width: 8),
              _statBox('${card.rememberedWords}', 'Từ đã nhớ'),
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
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary25,
                borderRadius: AppRadius.cardSm,
              ),
              child: Text(
                'Gợi ý tuần tới: ${card.focusNextWeekVi}',
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: AppColors.primary900,
                  height: 1.4,
                ),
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
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration: BoxDecoration(
    color: bg,
    borderRadius: AppRadius.pill,
    border: border == null ? null : Border.all(color: border),
  ),
  child: Text(text, style: designText(12, weight: FontWeight.w600, color: fg)),
);
