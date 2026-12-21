import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/app_button.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'writing_evaluation_service.dart';
import 'writing_evaluation_result_page.dart';
import 'learning_home_navigation.dart';

/// Màn hình Kết quả luyện tập nộp bài (Legacy flow wrapper)
class WritingResultPage extends StatelessWidget {
  const WritingResultPage({super.key, required this.model, this.items});
  final PreviewModel model;
  final List<WritingPracticeItem>? items;

  List<WritingPracticeItem> get _items =>
      (items != null && items!.isNotEmpty)
          ? items!
          : WritingPracticeItem.defaultItems;

  int _resolveTargetIndex() {
    for (var i = 0; i < _items.length; i++) {
      if (i < model.drafts.length && wordCount(model.drafts[i]) >= 20) {
        return i;
      }
    }
    return 0;
  }

  Future<void> _evaluateAi(BuildContext context, int taskIndex) async {
    final text = model.drafts[taskIndex].trim();
    final words = wordCount(text);
    if (words < 20) {
      previewMessage(
        context,
        context.tr(
          'learning.writing.review.min_words_warning',
          args: {'index': taskIndex + 1, 'words': words},
        ),
      );
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        child: Padding(
          padding: AppSpacing.dialogPadding,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
    try {
      final service = WritingEvaluationService();
      final item = _items[taskIndex % _items.length];
      final result = await service.evaluateWriting(
        taskType: item.taskType,
        taskPrompt: item.prompt,
        essay: text,
        targetCefr: item.cefrLevel,
          itemId: item.id,
      );
      await model.saveScore(item.id, result.overallScore, taskIndex);
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        previewPush(
          context,
          WritingEvaluationResultPage(
            result: result,
            prompt: item.prompt,
            essay: text,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        previewMessage(
          context,
          context.tr(
            'learning.writing.review.ai_error',
            args: {'error': e.toString().replaceAll("Exception: ", "")},
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => LookupScope(
    defaultSource: 'writing',
    child: PreviewSurface(
    showSampleLabel: false,
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.writing.review.result_title'),
      headerHeight: 42,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ResultHomeButton(),
          AppSpacing.gapH8,
          CustomAppButton(
            text: context.tr('learning.writing.review.evaluate_ai_button'),
            onPressed: () => _evaluateAi(context, _resolveTargetIndex()),
          ),
          AppSpacing.gapH12,
          CustomAppButton(
            text: context.tr('learning.writing.review.view_details_button'),
            isSecondary: true,
            onPressed: () => previewPush(
              context,
              WritingReviewPage(model: model, items: _items),
            ),
          ),
          AppSpacing.gapH12,
          CustomAppButton(
            text: context.tr('learning.writing.review.finish_button'),
            isSecondary: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      child: ListView(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.horizontal(context), vertical: AppSpacing.md),
        children: [
          learningHeading(
            context.tr('learning.writing.review.completed_heading'),
            size: 28,
          ),
          AppSpacing.gapH12,
          learningBody(
            context.tr('learning.writing.review.completed_body'),
          ),
          AppSpacing.gapH24,
          for (var i = 0; i < _items.length; i++) ...[
            LearningCard(
              children: [
                Row(
                  children: [
                    Container(
                      padding: AppSpacing.chipSmPadding,
                      decoration: BoxDecoration(
                        color: AppColors.primary50,
                        borderRadius: AppRadius.tagRadius,
                        border: AppBorders.primaryLight,
                      ),
                      child: Text(
                        context.tr(
                          'learning.writing.review.level_badge',
                          args: {'cefr': _items[i].cefrLevel},
                        ),
                        style: designText(
                          12,
                          color: AppColors.primary700,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    AppSpacing.gapW8,
                    Expanded(
                      child: Text(
                        _items[i].skillTitle,
                        style: designText(
                          12,
                          color: AppColors.grey600,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapH8,
                ContextualLookupText.plain(
                  _items[i].prompt,
                  style: designHeading(16, height: 1.4),
                ),
                AppSpacing.gapH12,
                ContextualLookupText.plain(
                  i < model.drafts.length && model.drafts[i].isNotEmpty
                      ? model.drafts[i]
                      : context.tr(
                          'learning.writing.review.no_essay_for_question',
                        ),
                  style: designText(14, color: AppColors.grey800, height: 1.5),
                ),
                AppSpacing.gapH8,
                Row(
                  children: [
                    Text(
                      context.tr(
                        'learning.writing.review.word_count',
                        args: {
                          'count':
                              i < model.drafts.length ? wordCount(model.drafts[i]) : 0,
                        },
                      ),
                      style: designText(12, color: AppColors.grey600),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _evaluateAi(context, i),
                      icon: const Icon(Icons.auto_awesome, size: 16),
                      label: Text(
                        context.tr('learning.writing.review.grade_this_button'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            AppSpacing.gapH16,
          ],
        ],
      ),
    ),
    ),
  );
}

/// Màn hình Xem lại bài viết (Review Page) - Được người dùng yêu cầu giữ lại
class WritingReviewPage extends StatefulWidget {
  const WritingReviewPage({
    super.key,
    required this.model,
    this.items,
    this.item,
    this.itemIndex = 0,
    this.evaluationService,
  });

  final PreviewModel model;
  final List<WritingPracticeItem>? items;
  final WritingPracticeItem? item;
  final int itemIndex;
  final WritingEvaluationService? evaluationService;

  @override
  State<WritingReviewPage> createState() => _WritingReviewPageState();
}

class _WritingReviewPageState extends State<WritingReviewPage> {
  late int index = widget.itemIndex;

  List<WritingPracticeItem> get _items {
    if (widget.item != null) return [widget.item!];
    if (widget.items != null && widget.items!.isNotEmpty) return widget.items!;
    return WritingPracticeItem.defaultItems;
  }

  WritingPracticeItem get currentItem => _items[index % _items.length];

  String get currentDraft =>
      widget.model.getDraft(currentItem.id, index);

  @override
  Widget build(BuildContext context) => LookupScope(
    defaultSource: 'writing',
    child: PreviewSurface(
    showSampleLabel: false,
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: _items.length > 1
          ? context.tr(
              'learning.writing.review.review_title_indexed',
              args: {'current': index + 1, 'total': _items.length},
            )
          : context.tr('learning.writing.review.review_title'),
      headerHeight: 42,
      bottom: PreviewToolbar(
        index: index,
        total: _items.length,
        onBack: index == 0 ? null : () => setState(() => index--),
        onNext: () {
          if (index < _items.length - 1) {
            setState(() => index++);
          } else {
            Navigator.pop(context);
          }
        },
        nextLabel: index == _items.length - 1
            ? context.tr('learning.writing.review.next_done')
            : context.tr('learning.writing.review.next_continue'),
      ),
      child: ListView(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.horizontal(context), vertical: AppSpacing.md),
        children: [
          Row(
            children: [
              Container(
                padding: AppSpacing.chipSmPadding,
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: AppRadius.tagRadius,
                  border: AppBorders.primaryLight,
                ),
                child: Text(
                  context.tr(
                    'learning.writing.review.level_badge',
                    args: {'cefr': currentItem.cefrLevel},
                  ),
                  style: designText(
                    12,
                    color: AppColors.primary700,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              AppSpacing.gapW8,
              Expanded(
                child: Text(
                  currentItem.skillTitle,
                  style: designText(
                    12,
                    color: AppColors.grey600,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapH12,
          learningBody(
            context.tr('learning.writing.review.prompt_bank_label'),
            size: 16,
          ),
          AppSpacing.gapH8,
          ContextualLookupText.plain(
            currentItem.prompt,
            style: designHeading(20, height: 1.35),
          ),
          AppSpacing.gapH20,
          Row(
            children: [
              learningBody(
                context.tr('learning.writing.review.your_writing_label'),
                size: 16,
              ),
              const Spacer(),
              Text(
                context.tr(
                  'learning.writing.review.word_count',
                  args: {'count': wordCount(currentDraft)},
                ),
                style: designText(14, color: AppColors.grey600),
              ),
            ],
          ),
          AppSpacing.gapH8,
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.grey50,
              border: AppBorders.subtle,
              borderRadius: AppRadius.tagRadius,
            ),
            child: ContextualLookupText.plain(
              currentDraft.isEmpty
                  ? context.tr('learning.writing.review.no_draft_for_prompt')
                  : currentDraft,
              style: designText(16, height: 1.5),
            ),
          ),
          AppSpacing.gapH16,
          CustomAppButton(
            text: context.tr('learning.writing.review.grade_this_ai_button'),
            onPressed: () async {
              final text = currentDraft.trim();
              final words = wordCount(text);
              if (words < 20) {
                previewMessage(
                  context,
                  context.tr(
                    'learning.writing.preview.min_words_warning',
                    args: {'words': words},
                  ),
                );
                return;
              }
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (dialogContext) => Dialog(
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.dialogRadius,
                  ),
                  child: Padding(
                    padding: AppSpacing.dialogPadding,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: AppColors.primary500,
                        ),
                        AppSpacing.gapH16,
                        Text(
                          context.tr(
                            'learning.writing.review.ai_evaluating_cefr',
                          ),
                          textAlign: TextAlign.center,
                          style: designHeading(16),
                        ),
                      ],
                    ),
                  ),
                ),
              );
              try {
                final service = widget.evaluationService ?? WritingEvaluationService();
                final result = await service.evaluateWriting(
                  taskType: currentItem.taskType,
                  taskPrompt: currentItem.prompt,
                  essay: text,
                  targetCefr: currentItem.cefrLevel,
                  itemId: currentItem.id,
                );
                await widget.model.saveScore(currentItem.id, result.overallScore, index);
                if (context.mounted) {
                  Navigator.of(context, rootNavigator: true).pop();
                  previewPush(
                    context,
                    WritingEvaluationResultPage(
                      result: result,
                      prompt: currentItem.prompt,
                      essay: text,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.of(context, rootNavigator: true).pop();
                  previewMessage(
                    context,
                    context.tr(
                      'learning.writing.review.ai_error',
                      args: {'error': e.toString().replaceAll("Exception: ", "")},
                    ),
                  );
                }
              }
            },
          ),
          AppSpacing.gapH16,
          LearningCard(
            children: [
              learningHeading(
                context.tr('learning.writing.review.rubric_heading'),
                size: 16,
              ),
              learningBody(
                context.tr('learning.writing.review.rubric_body'),
                size: 13,
              ),
            ],
          ),
        ],
      ),
    ),
    ),
  );
}

