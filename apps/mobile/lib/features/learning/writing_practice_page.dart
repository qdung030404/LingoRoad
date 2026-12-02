import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'writing_evaluation_result_page.dart';
import 'writing_evaluation_service.dart';
import 'writing_task_page.dart';

export 'writing_preview_page.dart';
export 'writing_review_page.dart';
export 'writing_task_page.dart';

const _cefrOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

const _writingFilterOptions = <(String id, String label)>[
  ('ALL', 'Tất cả'),
  (WritingPracticeItem.categoryMessageNote, 'Tin nhắn & Ghi chú'),
  (WritingPracticeItem.categoryLetterEmail, 'Thư & Email'),
  (WritingPracticeItem.categoryStoryDiary, 'Nhật ký & Kể chuyện'),
  (WritingPracticeItem.categoryReviewArticle, 'Đánh giá & Blog'),
  (WritingPracticeItem.categoryReportProposal, 'Báo cáo & Đề xuất'),
  (WritingPracticeItem.categoryEssay, 'Bài luận'),
];

const _customCategoryOptions =
    <(String category, String skillCode, String label)>[
      (
        WritingPracticeItem.categoryMessageNote,
        'writing.message_postcard',
        'Tin nhắn & Ghi chú',
      ),
      (
        WritingPracticeItem.categoryLetterEmail,
        'writing.transactional_letter',
        'Thư & Email',
      ),
      (
        WritingPracticeItem.categoryStoryDiary,
        'writing.story_experience',
        'Nhật ký & Kể chuyện',
      ),
      (
        WritingPracticeItem.categoryReviewArticle,
        'writing.review_article',
        'Đánh giá & Blog',
      ),
      (
        WritingPracticeItem.categoryReportProposal,
        'writing.report_proposal',
        'Báo cáo & Đề xuất',
      ),
      (WritingPracticeItem.categoryEssay, 'writing.opinion_essay', 'Bài luận'),
    ];

int _compareCefr(String a, String b) {
  final ia = _cefrOrder.indexOf(a.trim().toUpperCase());
  final ib = _cefrOrder.indexOf(b.trim().toUpperCase());
  if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
  if (ia >= 0) return -1;
  if (ib >= 0) return 1;
  return a.compareTo(b);
}

/// Hợp nhất danh sách đề tải từ server với 22 đề chuẩn A1–C2 (tránh trùng theo
/// `externalId`, `id`, và `displayTitle`), sau đó sắp xếp ổn định theo A1 -> C2.
@visibleForTesting
List<WritingPracticeItem> mergeWithCuratedWritingItems(
  List<WritingPracticeItem> fetched,
) {
  final merged = <WritingPracticeItem>[];
  final seenIds = <String>{};
  final seenTitles = <String>{};

  void register(WritingPracticeItem item) {
    final normalizedId = item.id.trim().toLowerCase();
    if (normalizedId.isNotEmpty) seenIds.add(normalizedId);
    final normalizedExt = item.externalId?.trim().toLowerCase();
    if (normalizedExt != null && normalizedExt.isNotEmpty) {
      seenIds.add(normalizedExt);
    }
    final normalizedTitle = item.displayTitle.trim().toLowerCase();
    if (normalizedTitle.isNotEmpty) seenTitles.add(normalizedTitle);
  }

  for (final item in fetched) {
    merged.add(item);
    register(item);
  }

  for (final curated in WritingPracticeItem.defaultItems) {
    final curatedId = curated.id.trim().toLowerCase();
    final curatedExt = curated.externalId?.trim().toLowerCase();
    final curatedTitle = curated.displayTitle.trim().toLowerCase();
    final duplicate =
        seenIds.contains(curatedId) ||
        (curatedExt != null && seenIds.contains(curatedExt)) ||
        seenTitles.contains(curatedTitle);
    if (!duplicate) {
      merged.add(curated);
      register(curated);
    }
  }

  final indexed = merged.indexed.toList();
  indexed.sort((a, b) {
    final cmp = _compareCefr(a.$2.cefrLevel, b.$2.cefrLevel);
    return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
  });
  return [for (final entry in indexed) entry.$2];
}

typedef _WritingItemProgress = ({
  String draft,
  int words,
  WritingEvaluationResult? eval,
  double effectiveScore,
  bool complete,
  bool inProgress,
});

_WritingItemProgress _writingItemProgress(
  PreviewModel model,
  WritingPracticeItem item,
  int realIndex,
) {
  final safeIndex = item.isCustomPrompt
      ? math.max(2, realIndex)
      : (realIndex >= 0 ? realIndex : 0);
  final draft = model.getDraft(item.id, safeIndex);
  final words = wordCount(draft);
  final eval = model.getEvaluation(item.id);
  final rawScore = model.getScore(item.id, safeIndex);
  final effectiveScore = eval?.scaledScore10 ?? rawScore;
  final complete = eval != null || effectiveScore > 0;
  final inProgress = !complete && words > 0;
  return (
    draft: draft,
    words: words,
    eval: eval,
    effectiveScore: effectiveScore,
    complete: complete,
    inProgress: inProgress,
  );
}

Widget _writingFlag(BuildContext context) => IconButton(
  tooltip: 'Báo vấn đề',
  onPressed: () => previewMessage(
    context,
    'Đây là bài mẫu. Báo cáo chưa được gửi lên máy chủ.',
  ),
  icon: const FigmaAsset('speaking/imgVuesaxLinearFlag'),
);

/// Component: Danh sách Đề bài Luyện Viết từ Ngân hàng Đề thi Database (Single-Task Selection)
/// Dùng được cả ở trang độc lập lẫn nhúng trực tiếp trong Tab Luyện tập
class WritingPracticeSection extends StatefulWidget {
  const WritingPracticeSection({
    super.key,
    required this.model,
    this.evaluationService,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;

  @override
  State<WritingPracticeSection> createState() => _WritingPracticeSectionState();
}

class _WritingPracticeSectionState extends State<WritingPracticeSection> {
  bool isLoading = true;
  String? selectedLevel;
  String selectedQuestionType = 'ALL';
  List<WritingPracticeItem> items = WritingPracticeItem.defaultItems;
  final List<WritingPracticeItem> _customItems = [];
  late final WritingEvaluationService service =
      widget.evaluationService ?? WritingEvaluationService();

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  List<WritingPracticeItem> _mergeWithCuratedItems(
    List<WritingPracticeItem> fetched,
  ) => mergeWithCuratedWritingItems(fetched);

  Future<void> _loadItems() async {
    try {
      final results = await Future.wait<Object?>([
        widget.model.ensureRestored(),
        service.fetchWritingItems(),
      ]);
      final fetched = results[1] as List<WritingPracticeItem>;
      if (mounted) {
        setState(() {
          items = _mergeWithCuratedItems(fetched);
          isLoading = false;
        });
      }
    } catch (_) {
      await widget.model.ensureRestored().catchError((Object _) {});
      if (mounted) {
        setState(() {
          items = _mergeWithCuratedItems(const []);
          isLoading = false;
        });
      }
    }
  }

  List<String> get _availableLevels {
    final levels = items
        .map((item) => item.cefrLevel.trim().toUpperCase())
        .where((level) => level.isNotEmpty)
        .toSet()
        .toList();
    levels.sort(_compareCefr);
    return levels;
  }

  int _realIndexOf(WritingPracticeItem item) {
    if (item.isCustomPrompt) {
      final customIdx = _customItems.indexOf(item);
      return math.max(2, items.length + (customIdx >= 0 ? customIdx : 0));
    }
    final idx = items.indexOf(item);
    return idx >= 0 ? idx : 0;
  }

  List<WritingPracticeItem> _filteredItems(String? effectiveLevel) {
    return items.where((item) {
      if (effectiveLevel != null &&
          item.cefrLevel.trim().toUpperCase() != effectiveLevel) {
        return false;
      }
      if (selectedQuestionType != 'ALL' &&
          item.resolvedCategory != selectedQuestionType) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openTask(WritingPracticeItem item, int realIndex) async {
    await widget.model.ensureRestored();
    if (!mounted) return;
    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: widget.model,
        item: item,
        itemIndex: realIndex,
        evaluationService: service,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openHistory() async {
    await widget.model.ensureRestored();
    if (!mounted) return;
    await previewPush<void>(
      context,
      WritingHistoryPage(
        model: widget.model,
        items: [...items, ..._customItems],
        evaluationService: service,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openCustomPromptSheet(String? effectiveLevel) async {
    final initialLevel =
        effectiveLevel != null && _cefrOrder.contains(effectiveLevel)
        ? effectiveLevel
        : 'A1';
    final initialCategory =
        WritingPracticeItem.validCategories.contains(selectedQuestionType)
        ? selectedQuestionType
        : WritingPracticeItem.categoryLetterEmail;
    final created = await showModalBottomSheet<WritingPracticeItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.grey0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _CustomWritingPromptSheet(
        initialCefr: initialLevel,
        initialCategory: initialCategory,
      ),
    );
    if (created == null || !mounted) return;
    setState(() => _customItems.add(created));
    final realIndex = _realIndexOf(created);
    await _openTask(created, realIndex);
  }

  Widget _levelDropdown(List<String> levels, String? effectiveLevel) {
    final foreground = effectiveLevel == null
        ? AppColors.grey900
        : Colors.white;
    return PopupMenuButton<String>(
      key: const ValueKey('writing-level-dropdown'),
      tooltip: 'Chọn cấp độ',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: AppColors.grey0,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardSm),
      borderRadius: AppRadius.tagRadius,
      initialValue: effectiveLevel ?? '',
      onSelected: (value) =>
          setState(() => selectedLevel = value.isEmpty ? null : value),
      itemBuilder: (context) => [
        for (final option in <String?>[null, ...levels])
          CheckedPopupMenuItem<String>(
            value: option ?? '',
            checked: option == effectiveLevel,
            child: Text(option ?? 'Tất cả cấp độ'),
          ),
      ],
      child: Ink(
        decoration: BoxDecoration(
          color: effectiveLevel == null
              ? AppColors.grey0
              : AppColors.primary700,
          borderRadius: AppRadius.tagRadius,
          border: Border.all(
            color: effectiveLevel == null
                ? AppColors.grey200
                : AppColors.primary700,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(Icons.tune_rounded, size: 18, color: foreground),
                Flexible(
                  child: Text(
                    effectiveLevel == null
                        ? 'Tất cả cấp độ'
                        : 'Cấp độ $effectiveLevel',
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      14,
                      weight: FontWeight.w600,
                      color: foreground,
                    ),
                  ),
                ),
                Icon(Icons.expand_more_rounded, size: 18, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final option in _writingFilterOptions)
            _buildFilterChip(option.$1, option.$2),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String id, String label) {
    final selected = selectedQuestionType == id;
    return ChoiceChip(
      key: ValueKey('writing-filter-$id'),
      label: Text(label),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: const StadiumBorder(),
      showCheckmark: false,
      backgroundColor: AppColors.grey0,
      selectedColor: AppColors.primary25,
      side: BorderSide(
        color: selected ? AppColors.primary500 : AppColors.grey200,
      ),
      labelStyle: designText(
        13,
        weight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? AppColors.primary700 : AppColors.grey800,
      ),
      selected: selected,
      onSelected: (isSelected) {
        if (isSelected) {
          setState(() => selectedQuestionType = id);
        }
      },
    );
  }

  Widget _buildTaskCard(WritingPracticeItem item) {
    final realIndex = _realIndexOf(item);
    final progress = _writingItemProgress(widget.model, item, realIndex);
    final complete = progress.complete;
    final inProgress = progress.inProgress;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.grey5,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: const BorderSide(color: AppColors.grey100),
        ),
        child: InkWell(
          key: ValueKey('writing-item-${item.id}'),
          borderRadius: AppRadius.cardRadius,
          onTap: () => _openTask(item, realIndex),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                learningHeading(item.displayTitle, size: 20),
                const SizedBox(height: 8),
                Text(
                  item.prompt,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: designText(15, color: AppColors.grey800, height: 1.4),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          LearningPill(
                            '${item.minWords}–${item.maxWords} từ',
                            small: true,
                            icon: const FigmaAsset(
                              'practice/imgVuesaxOutlineNoteText',
                              size: 18,
                            ),
                          ),
                          LearningPill(
                            item.cefrLevel,
                            small: true,
                            fill: AppColors.primary25,
                            color: AppColors.primary700,
                          ),
                          LearningPill(
                            item.taskPillLabel,
                            small: true,
                            color: AppColors.grey800,
                          ),
                          if (complete)
                            LearningPill(
                              '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm',
                              small: true,
                              color: AppColors.grey800,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (complete)
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary600,
                            width: 2.4,
                          ),
                        ),
                        child: CustomPaint(painter: _WritingBoldCheckPainter()),
                      )
                    else
                      FigmaAsset(
                        'practice/imgFrame${inProgress ? 75 : 76}',
                        size: 28,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String? effectiveLevel) {
    final heading = effectiveLevel != null
        ? 'Chưa có đề viết phù hợp ở cấp độ $effectiveLevel'
        : 'Chưa có đề viết phù hợp với bộ lọc';
    const detail =
        'Thử đặt lại bộ lọc để xem toàn bộ ngân hàng đề hoặc tự tạo đề viết riêng bên dưới.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FigmaCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            learningHeading(heading, size: 16),
            const SizedBox(height: 6),
            learningBody(detail, size: 14),
            const SizedBox(height: 16),
            CustomAppButton(
              key: const ValueKey('writing-reset-filters'),
              text: 'Đặt lại bộ lọc',
              isSecondary: true,
              fontSize: 14,
              onPressed: () => setState(() {
                selectedLevel = null;
                selectedQuestionType = 'ALL';
              }),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final levels = _availableLevels;
        final effectiveLevel = levels.contains(selectedLevel)
            ? selectedLevel
            : null;
        final visibleItems = _filteredItems(effectiveLevel);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _levelDropdown(levels, effectiveLevel),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  key: const ValueKey('writing-history'),
                  tooltip: 'Lịch sử làm bài',
                  onPressed: _openHistory,
                  icon: const Icon(Icons.history_rounded, size: 24),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary25,
                    foregroundColor: AppColors.primary800,
                    minimumSize: const Size.square(48),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.tagRadius,
                      side: const BorderSide(color: AppColors.primary100),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildFilterChips(),
            const SizedBox(height: 12),
            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: CircularProgressIndicator(color: AppColors.primary500),
                ),
              )
            else if (visibleItems.isEmpty)
              _buildEmptyState(effectiveLevel)
            else
              for (final item in visibleItems) _buildTaskCard(item),
            const SizedBox(height: 10),
            learningHeading('Luyện thêm', size: 18),
            const SizedBox(height: 8),
            _WritingExtraRow(
              key: const ValueKey('writing-custom-prompt'),
              title: 'Tự tạo đề viết riêng',
              detail: 'Nhập chủ đề bất kỳ và nhận chấm điểm AI',
              icon: Icons.edit_note_rounded,
              onTap: () => _openCustomPromptSheet(effectiveLevel),
            ),
          ],
        );
      },
    );
  }
}

class _WritingBoldCheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary600
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.35);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WritingExtraRow extends StatelessWidget {
  const _WritingExtraRow({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FigmaCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.cardRadius,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary25,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 22, color: AppColors.primary700),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: designHeading(16)),
                        const SizedBox(height: 4),
                        Text(
                          detail,
                          style: designText(
                            13,
                            color: AppColors.grey800,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.grey800,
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

class _CustomWritingPromptSheet extends StatefulWidget {
  const _CustomWritingPromptSheet({
    required this.initialCefr,
    this.initialCategory = WritingPracticeItem.categoryLetterEmail,
  });

  final String initialCefr;
  final String initialCategory;

  @override
  State<_CustomWritingPromptSheet> createState() =>
      _CustomWritingPromptSheetState();
}

class _CustomWritingPromptSheetState extends State<_CustomWritingPromptSheet> {
  final _titleController = TextEditingController();
  final _promptController = TextEditingController();
  late String _category =
      WritingPracticeItem.validCategories.contains(widget.initialCategory)
      ? widget.initialCategory
      : WritingPracticeItem.categoryLetterEmail;
  late String _cefrLevel = _cefrOrder.contains(widget.initialCefr)
      ? widget.initialCefr
      : 'A1';
  String? _validationError;

  @override
  void dispose() {
    _titleController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  OutlineInputBorder _singleLineBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.inputRadius,
    borderSide: BorderSide(color: color, width: 1.5),
  );

  OutlineInputBorder _multilineBorder(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.tagRadius,
    borderSide: BorderSide(color: color, width: 1.5),
  );

  (int minWords, int maxWords) _wordRangeFor(String level) => switch (level) {
    'A1' => (25, 45),
    'A2' => (45, 80),
    'B1' => (80, 140),
    'B2' => (150, 220),
    'C1' => (220, 270),
    _ => (260, 320),
  };

  String _skillCodeFor(String category) {
    for (final option in _customCategoryOptions) {
      if (option.$1 == category) return option.$2;
    }
    return 'writing.transactional_letter';
  }

  String _categoryLabelFor(String category) {
    for (final option in _customCategoryOptions) {
      if (option.$1 == category) return option.$3;
    }
    return 'Thư & Email';
  }

  void _fillSamplePrompt() {
    final (minW, maxW) = _wordRangeFor(_cefrLevel);
    final (sampleTitle, samplePrompt) = switch (_category) {
      WritingPracticeItem.categoryMessageNote => (
        'Lời nhắn rủ bạn đi chơi cuối tuần',
        'Write a short message ($minW-$maxW words) to your friend about meeting this Saturday: suggest an activity, give the time and place, and ask for a quick reply.',
      ),
      WritingPracticeItem.categoryLetterEmail => (
        'Email kể về cuối tuần của bạn',
        'Write an email ($minW-$maxW words) to your pen pal about your recent weekend: say where you went, who you were with, and what made it memorable.',
      ),
      WritingPracticeItem.categoryStoryDiary => (
        'Nhật ký một ngày đáng nhớ',
        'Write a short story or diary entry ($minW-$maxW words) about an unexpected moment that changed your week: describe the setting, what happened, and what you learned.',
      ),
      WritingPracticeItem.categoryReviewArticle => (
        'Đánh giá cuốn sách hoặc bộ phim yêu thích',
        'Write a review ($minW-$maxW words) of a book, film, or cafe you recently experienced: summarize what stands out, discuss pros and cons, and say who would enjoy it.',
      ),
      WritingPracticeItem.categoryReportProposal => (
        'Đề xuất cải thiện không gian học tập',
        'Write a proposal ($minW-$maxW words) suggesting two practical improvements to your study or work environment, explaining the current issues and expected benefits.',
      ),
      _ => (
        'Học trực tuyến hay học trực tiếp?',
        'Some people prefer studying online at home, while others learn better in a traditional classroom. Write an essay ($minW-$maxW words) discussing both views and giving your own opinion.',
      ),
    };

    setState(() {
      _titleController.text = sampleTitle;
      _promptController.text = samplePrompt;
      _validationError = null;
    });
  }

  void _submit() {
    final promptText = _promptController.text.trim();
    if (promptText.length < 15) {
      setState(() {
        _validationError = 'Vui lòng nhập nội dung đề bài ít nhất 15 ký tự.';
      });
      return;
    }

    final (minWords, maxWords) = _wordRangeFor(_cefrLevel);
    final rawTitle = _titleController.text.trim();
    final skillCode = _skillCodeFor(_category);
    final categoryLabel = _categoryLabelFor(_category).toLowerCase();

    final item = WritingPracticeItem(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      skillCode: skillCode,
      category: _category,
      cefrLevel: _cefrLevel,
      title: rawTitle.isNotEmpty ? rawTitle : null,
      prompt: promptText,
      isCustomPrompt: true,
      rubricCriteria: {
        'minWords': minWords,
        'maxWords': maxWords,
        'expectedPoints': const [
          'Clear opening',
          'Main details',
          'Natural closing',
        ],
        'targetGrammars': [
          'Chia thì động từ chính xác theo ngữ cảnh ($_cefrLevel)',
          'Liên từ kết nối ý mạch lạc (because, although, however)',
          'Giữ văn phong phù hợp thể loại $categoryLabel',
        ],
      },
    );
    Navigator.of(context).pop(item);
  }

  Widget _choiceButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Key? buttonKey,
  }) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.grey0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.tagRadius,
        side: BorderSide(
          color: selected ? AppColors.primary500 : AppColors.grey200,
        ),
      ),
      child: InkWell(
        key: buttonKey,
        borderRadius: AppRadius.tagRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: designText(
                  13,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.primary700 : AppColors.grey800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasError = _validationError != null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Tự tạo đề viết riêng', style: designHeading(20)),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Nhập chủ đề bất kỳ để luyện tập và nhận đánh giá 4 tiêu chí CEFR từ AI.',
              style: designText(13, color: AppColors.grey800, height: 1.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Chủ đề / Thể loại viết',
              style: designText(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Column(
              spacing: 8,
              children: [
                for (var i = 0; i < _customCategoryOptions.length; i += 2)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: _choiceButton(
                          buttonKey: ValueKey(
                            'custom-category-${_customCategoryOptions[i].$1}',
                          ),
                          label: _customCategoryOptions[i].$3,
                          selected: _category == _customCategoryOptions[i].$1,
                          onTap: () => setState(
                            () => _category = _customCategoryOptions[i].$1,
                          ),
                        ),
                      ),
                      Expanded(
                        child: i + 1 < _customCategoryOptions.length
                            ? _choiceButton(
                                buttonKey: ValueKey(
                                  'custom-category-${_customCategoryOptions[i + 1].$1}',
                                ),
                                label: _customCategoryOptions[i + 1].$3,
                                selected:
                                    _category ==
                                    _customCategoryOptions[i + 1].$1,
                                onTap: () => setState(
                                  () => _category =
                                      _customCategoryOptions[i + 1].$1,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Cấp độ mục tiêu (CEFR)',
              style: designText(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Column(
              spacing: 8,
              children: [
                for (var i = 0; i < _cefrOrder.length; i += 3)
                  Row(
                    spacing: 8,
                    children: [
                      for (
                        var j = i;
                        j < math.min(i + 3, _cefrOrder.length);
                        j++
                      )
                        Expanded(
                          child: _choiceButton(
                            buttonKey: ValueKey('custom-cefr-${_cefrOrder[j]}'),
                            label: _cefrOrder[j],
                            selected: _cefrLevel == _cefrOrder[j],
                            onTap: () =>
                                setState(() => _cefrLevel = _cefrOrder[j]),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Tên chủ đề ngắn (tùy chọn)',
              style: designText(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('customWritingTitleInput'),
              controller: _titleController,
              maxLines: 1,
              textCapitalization: TextCapitalization.sentences,
              style: designText(14.5),
              decoration: InputDecoration(
                hintText: 'Ví dụ: Email kể về cuối tuần của bạn',
                hintStyle: designText(14, color: AppColors.grey600),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: _singleLineBorder(AppColors.grey200),
                enabledBorder: _singleLineBorder(AppColors.grey200),
                focusedBorder: _singleLineBorder(AppColors.primary500),
                errorBorder: _singleLineBorder(AppColors.error100),
                focusedErrorBorder: _singleLineBorder(AppColors.error100),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Nội dung đề bài tiếng Anh',
                    style: designText(13, weight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  key: const ValueKey('custom-writing-sample-idea'),
                  onPressed: _fillSamplePrompt,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Điền gợi ý mẫu'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('customWritingPromptInput'),
              controller: _promptController,
              minLines: 4,
              maxLines: 6,
              textAlignVertical: TextAlignVertical.top,
              textCapitalization: TextCapitalization.sentences,
              style: designText(15, height: 1.5),
              onChanged: (_) {
                if (_validationError != null &&
                    _promptController.text.trim().length >= 15) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                hintText:
                    'Nhập yêu cầu đề bài tiếng Anh (tối thiểu 15 ký tự)...',
                hintStyle: designText(14, color: AppColors.grey600),
                filled: true,
                fillColor: AppColors.grey50,
                contentPadding: const EdgeInsets.all(16),
                border: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                enabledBorder: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.grey200,
                ),
                focusedBorder: _multilineBorder(
                  hasError ? AppColors.error100 : AppColors.primary500,
                ),
                errorBorder: _multilineBorder(AppColors.error100),
                focusedErrorBorder: _multilineBorder(AppColors.error100),
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 6),
              Text(
                _validationError!,
                style: designText(
                  13,
                  weight: FontWeight.w500,
                  color: AppColors.error200,
                ),
              ),
            ],
            const SizedBox(height: 16),
            CustomAppButton(
              key: const Key('startCustomWritingPrompt'),
              text: 'Bắt đầu viết đề này',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Màn hình lịch sử luyện viết (đồng bộ bố cục với LearningHistoryPage)
class WritingHistoryPage extends StatefulWidget {
  const WritingHistoryPage({
    super.key,
    required this.model,
    required this.items,
    this.evaluationService,
  });

  final PreviewModel model;
  final List<WritingPracticeItem> items;
  final WritingEvaluationService? evaluationService;

  @override
  State<WritingHistoryPage> createState() => _WritingHistoryPageState();
}

class _WritingHistoryPageState extends State<WritingHistoryPage> {
  late final WritingEvaluationService _service =
      widget.evaluationService ?? WritingEvaluationService();

  @override
  void initState() {
    super.initState();
    if (!widget.model.isRestored) {
      unawaited(widget.model.ensureRestored().catchError((Object _) {}));
    }
  }

  Future<void> _openEntry(
    WritingPracticeItem item,
    int realIndex,
    _WritingItemProgress progress,
  ) async {
    await widget.model.ensureRestored();
    if (!mounted) return;

    if (progress.complete && progress.eval != null) {
      final shouldRewrite = await previewPush<bool>(
        context,
        WritingEvaluationResultPage(
          result: progress.eval!,
          prompt: item.prompt,
          essay: progress.draft,
        ),
      );
      if (shouldRewrite == true && mounted) {
        await widget.model.clearEvaluation(item.id);
        if (!mounted) return;
        await previewPush<Object?>(
          context,
          WritingTaskPage(
            model: widget.model,
            item: item,
            itemIndex: realIndex,
            evaluationService: _service,
          ),
        );
      }
      if (mounted) setState(() {});
      return;
    }

    await previewPush<Object?>(
      context,
      WritingTaskPage(
        model: widget.model,
        item: item,
        itemIndex: realIndex,
        evaluationService: _service,
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final entries =
            <
              (WritingPracticeItem item, int index, _WritingItemProgress progress)
            >[];
        for (var i = 0; i < widget.items.length; i++) {
          final item = widget.items[i];
          final realIndex = item.isCustomPrompt ? math.max(2, i) : i;
          final progress = _writingItemProgress(widget.model, item, realIndex);
          if (progress.complete || progress.words > 0) {
            entries.add((item, realIndex, progress));
          }
        }

        return FigmaPage(
          title: 'Lịch sử luyện viết',
          titleStyle: designHeading(18),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            children: [
              if (entries.isEmpty)
                learningBody('Chưa có lượt luyện viết nào trong lịch sử.')
              else
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildHistoryCard(entry.$1, entry.$2, entry.$3),
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryCard(
    WritingPracticeItem item,
    int realIndex,
    _WritingItemProgress progress,
  ) {
    final meta = progress.complete
        ? (progress.eval != null
              ? '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm  ·  ${progress.eval!.levelEvaluation.labelVi}  ·  ${item.cefrLevel}'
              : '${progress.effectiveScore.toStringAsFixed(1)}/10 điểm  ·  ${item.cefrLevel}')
        : 'Bản nháp  ·  ${progress.words} từ  ·  ${item.cefrLevel}  ·  Tiếp tục';

    return Material(
      color: AppColors.grey5,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: const BorderSide(color: AppColors.grey100),
      ),
      child: InkWell(
        key: ValueKey('writing-history-item-${item.id}'),
        borderRadius: AppRadius.cardRadius,
        onTap: () => _openEntry(item, realIndex, progress),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.displayTitle, style: designHeading(18)),
                      const SizedBox(height: 6),
                      Text(
                        meta,
                        style: designText(12, color: AppColors.grey800),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 24,
                  color: AppColors.grey800,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Màn hình 1: Danh sách Đề bài Luyện Viết từ Ngân hàng Đề thi Database (Single-Task Selection)
class WritingPracticeListPage extends StatelessWidget {
  const WritingPracticeListPage({
    super.key,
    required this.model,
    this.evaluationService,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;

  @override
  Widget build(BuildContext context) => PreviewSurface(
    showSampleLabel: false,
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: 'Đề Luyện Viết (CEFR)',
      trailing: _writingFlag(context),
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.horizontal(context),
          vertical: AppSpacing.md,
        ),
        children: [
          WritingPracticeSection(
            model: model,
            evaluationService: evaluationService,
          ),
        ],
      ),
    ),
  );
}
