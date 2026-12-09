import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'learning_widgets.dart';
import 'preview_model.dart';
import 'writing_evaluation_service.dart';
import 'writing_evaluation_result_page.dart';
import 'writing_practice_page.dart';

Widget _writingFlag(BuildContext context) => IconButton(
  tooltip: context.tr('learning.writing.preview.flag_tooltip'),
  onPressed: () => previewMessage(
    context,
    context.tr('learning.writing.preview.flag_message'),
  ),
  icon: const FigmaAsset('speaking/imgVuesaxLinearFlag'),
);

/// Lớp tương thích ngược phục vụ Widget Test suite cũ
class WritingPreviewPage extends StatefulWidget {
  const WritingPreviewPage({
    super.key,
    required this.model,
    this.evaluationService,
  });

  final PreviewModel model;
  final WritingEvaluationService? evaluationService;

  @override
  State<WritingPreviewPage> createState() => _WritingPreviewPageState();
}

class _WritingPreviewPageState extends State<WritingPreviewPage> {
  int index = 0;
  bool hints = false, saving = false;
  List<WritingPracticeItem> items = WritingPracticeItem.defaultItems;
  late final service = widget.evaluationService ?? WritingEvaluationService();
  late final controller = TextEditingController(
    text: widget.model.drafts[index],
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save({bool announce = false}) async {
    if (saving) return;
    saving = true;
    try {
      await widget.model.saveDraft(index, controller.text);
      if (announce && mounted) {
        previewMessage(
          context,
          context.tr('learning.writing.preview.draft_saved'),
        );
      }
    } finally {
      saving = false;
    }
  }

  Future<void> move(int next) async {
    FocusScope.of(context).unfocus();
    await save();
    if (!mounted) return;
    setState(() {
      index = next;
      controller.text = widget.model.drafts[index];
      hints = false;
    });
  }

  Future<void> next() async {
    if (controller.text.trim().isEmpty) {
      previewMessage(
        context,
        context.tr('learning.writing.preview.empty_answer_warning'),
      );
      return;
    }
    await save();
    if (!mounted) return;
    if (index == 0) {
      await move(1);
      return;
    }
    await widget.model.finish('writing');
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => WritingResultPage(
            model: widget.model,
            items: items,
          ),
        ),
      );
    }
  }

  Future<void> evaluateWithAi() async {
    final text = controller.text.trim();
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
        child: Padding(
          padding: AppSpacing.dialogPadding,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
    try {
      final currentItem = items[index % items.length];
      final result = await service.evaluateWriting(
        taskType: currentItem.taskType,
        taskPrompt: currentItem.prompt,
        essay: text,
        targetCefr: currentItem.cefrLevel,
      );
      if (mounted) {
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
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        previewMessage(
          context,
          context.tr(
            'learning.writing.preview.ai_error',
            args: {'error': '$e'},
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => PreviewSurface(
    showSampleLabel: false,
    child: FigmaPage(
      titleStyle: designHeading(18),
      title: context.tr('learning.writing.preview.page_title'),
      trailing: _writingFlag(context),
      bottom: PreviewToolbar(
        index: index,
        total: 2,
        onBack: index == 0 ? null : () => move(0),
        onNext: controller.text.trim().isEmpty ? null : next,
        nextLabel: index == 1
            ? context.tr('learning.writing.preview.next_submit')
            : context.tr('learning.writing.preview.next_continue'),
      ),
      child: ListView(
        padding: AppSpacing.symmetric(horizontal: AppSpacing.horizontal(context), vertical: AppSpacing.md),
        children: [
          PreviewProgress(
            index: index,
            total: 2,
            label: context.tr(
              'learning.writing.preview.progress_label',
              args: {'current': index + 1, 'total': 2},
            ),
          ),
          FigmaCard(
            padding: AppSpacing.cardPadding,
            child: learningHeading(items[index % items.length].prompt, size: 20),
          ),
          AppSpacing.gapH12,
          LearningCard(
            children: [
              InkWell(
                key: const Key('writingHints'),
                onTap: () => setState(() => hints = !hints),
                child: Row(
                  children: [
                    Expanded(
                      child: learningHeading(
                        context.tr('learning.writing.preview.rubric_criteria'),
                        size: 16,
                      ),
                    ),
                    const FigmaAsset(
                      'writing/imgVuesaxLinearArrowDown',
                      size: 20,
                    ),
                  ],
                ),
              ),
              if (hints) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    for (final p in items[index % items.length].expectedPoints)
                      LearningPill(p),
                  ],
                ),
              ],
            ],
          ),
          AppSpacing.gapH12,
          SizedBox(
            height: 160,
            child: TextField(
              key: const Key('writingInput'),
              controller: controller,
              maxLines: null,
              expands: true,
              onChanged: (_) => setState(() {}),
            ),
          ),
          AppSpacing.gapH8,
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: () {
                  setState(() => controller.text = sampleWriting[index]);
                },
                child: Text(context.tr('learning.writing.preview.fill_sample')),
              ),
              ElevatedButton.icon(
                key: const Key('writingAiEvaluate'),
                onPressed: evaluateWithAi,
                icon: const Icon(Icons.auto_awesome, size: 16),
                label: Text(context.tr('learning.writing.preview.ai_evaluate')),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

