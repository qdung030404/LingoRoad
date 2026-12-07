import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/contextual_lookup_text.dart';
import '../ai_tutor/ai_tutor_overlay_host.dart';
import 'level_up_controller.dart';
import 'level_up_models.dart';

class LevelUpWritingStagePage extends StatefulWidget {
  const LevelUpWritingStagePage({
    super.key,
    required this.controller,
    required this.sessionId,
  });

  final LevelUpController controller;
  final String sessionId;

  @override
  State<LevelUpWritingStagePage> createState() =>
      _LevelUpWritingStagePageState();
}

class _LevelUpWritingStagePageState extends State<LevelUpWritingStagePage> {
  static const int _minWords = 30;
  static const int _maxWords = 1500;
  final TextEditingController _essayController = TextEditingController();
  String? _errorMessage;

  LevelUpStage? get _stage => widget.controller.session?.stageFor('WRITING');

  int get _wordCount {
    final text = _essayController.text.trim();
    if (text.isEmpty) return 0;
    final hasWordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);
    return text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && hasWordChar.hasMatch(w))
        .length;
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _essayController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _submitEssay() async {
    if (_wordCount < _minWords ||
        _wordCount > _maxWords ||
        widget.controller.busy) {
      return;
    }
    setState(() => _errorMessage = null);
    final updated = await widget.controller.submitWriting(
      widget.sessionId,
      essay: _essayController.text.trim(),
    );
    if (!mounted) return;
    if (updated == null) {
      final msg =
          widget.controller.error ??
          'Không chấm được bài viết lúc này. Lượt thi của bạn vẫn được giữ nguyên.';
      setState(() => _errorMessage = msg);
      showAppFeedback(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    return AiTutorScreenPolicy(
      visible: false,
      child: LookupScope.disabled(
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceLight,
        surfaceTintColor: AppColors.surfaceLight,
        elevation: 0,
        title: const Text('Đánh giá Writing', style: AppTextStyles.heading2),
      ),
      body: SafeArea(
        child: stage == null
            ? const Center(child: CircularProgressIndicator())
            : stage.isCompleted
            ? _CompletedWritingView(
                stage: stage,
                onDone: () => Navigator.of(context).pop(true),
              )
            : _buildEditorView(context, stage),
      ),
      ),
      ),
    );
  }

  Widget _buildEditorView(BuildContext context, LevelUpStage stage) {
    final prompt = stage.writingPrompt;
    if (prompt == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final words = _wordCount;
    final tooLong = words > _maxWords;
    final validWordCount = words >= _minWords && !tooLong;

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.horizontal(context),
        vertical: AppSpacing.md,
      ),
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.hairline(),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(prompt.title, style: AppTextStyles.heading2),
              AppSpacing.gapSm,
              Text(
                prompt.prompt,
                style: AppTextStyles.body.copyWith(height: 1.55),
              ),
              if (prompt.targetGrammars.isNotEmpty) ...[
                AppSpacing.gapMd,
                Text(
                  'Ngữ pháp khuyến nghị:',
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapXs,
                for (final g in prompt.targetGrammars)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      '• $g',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.grey700,
                      ),
                    ),
                  ),
              ],
              AppSpacing.gapSm,
              Text(
                'Độ dài gợi ý: ${prompt.wordCountMin}-${prompt.wordCountMax} từ (bắt buộc ≥ $_minWords từ) · Ngưỡng đạt ≥ ${stage.passThreshold}/100',
                style: AppTextStyles.caption.copyWith(color: AppColors.grey700),
              ),
            ],
          ),
        ),
        AppSpacing.gapMd,
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.hairline(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Bài làm của bạn', style: AppTextStyles.bodyStrong),
                  ),
                  AppSpacing.gapSm,
                  Container(
                    key: const Key('levelUpWritingWordCounter'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: tooLong
                          ? AppColors.error0
                          : validWordCount
                          ? AppColors.success0
                          : AppColors.grey50,
                      borderRadius: AppRadius.tagRadius,
                    ),
                    child: Text(
                      tooLong
                          ? '$words / tối đa $_maxWords từ'
                          : '$words / $_minWords+ từ',
                      style: AppTextStyles.caption.copyWith(
                        color: tooLong
                            ? AppColors.error300
                            : validWordCount
                            ? AppColors.success300
                            : AppColors.grey700,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapSm,
              TextField(
                key: const Key('levelUpWritingInput'),
                controller: _essayController,
                minLines: 8,
                maxLines: 16,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Nhập bài viết tiếng Anh của bạn tại đây...',
                  filled: true,
                  fillColor: AppColors.grey25,
                  contentPadding: AppSpacing.allMd,
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: AppBorders.hairlineSide(),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: AppBorders.hairlineSide(),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: BorderSide(
                      color: AppColors.primary600,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: BorderSide(color: AppColors.error200),
                  ),
                  focusedErrorBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: BorderSide(
                      color: AppColors.error200,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                AppSpacing.gapMd,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.allMd,
                  decoration: BoxDecoration(
                    color: AppColors.error0,
                    borderRadius: AppRadius.cardSm,
                    border: Border.all(color: AppColors.error50),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.error300,
                    ),
                  ),
                ),
              ],
              AppSpacing.gapMd,
              CustomAppButton(
                key: const Key('levelUpWritingSubmitBtn'),
                text: 'Nộp bài viết cho AI chấm điểm',
                isLoading: widget.controller.busy,
                onPressed: validWordCount ? _submitEssay : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompletedWritingView extends StatelessWidget {
  const _CompletedWritingView({
    required this.stage,
    required this.onDone,
  });

  final LevelUpStage stage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final passed = stage.passed == true;
    final summary = stage.resultSummary ?? const <String, dynamic>{};
    final levelEval = summary['levelEvaluation'] is Map
        ? Map<String, dynamic>.from(summary['levelEvaluation'] as Map)
        : const <String, dynamic>{};
    final commentVi = summary['overallCommentVi']?.toString() ?? '';
    final summaryVi = levelEval['summaryVi']?.toString() ?? '';

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.horizontal(context),
        vertical: AppSpacing.md,
      ),
      children: [
        Container(
          padding: AppSpacing.allLg,
          decoration: BoxDecoration(
            color: passed ? AppColors.success0 : AppColors.warning0,
            borderRadius: AppRadius.cardRadius,
            border: Border.all(
              color: passed ? AppColors.primary300 : AppColors.warning200,
            ),
          ),
          child: Column(
            children: [
              Text(
                passed ? 'Writing đạt chuẩn!' : 'Writing chưa đạt chuẩn',
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapSm,
              Text(
                'Điểm: ${formatStageScore(stage.score)}/100',
                style: AppTextStyles.bodyStrong,
              ),
              if (summaryVi.isNotEmpty) ...[
                AppSpacing.gapXs,
                Text(
                  summaryVi,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
              ],
            ],
          ),
        ),
        if (commentVi.isNotEmpty) ...[
          AppSpacing.gapMd,
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.hairline(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nhận xét tổng quan:', style: AppTextStyles.bodyStrong),
                AppSpacing.gapXs,
                Text(commentVi, style: AppTextStyles.body),
              ],
            ),
          ),
        ],
        AppSpacing.gapLg,
        CustomAppButton(
          key: const Key('levelUpStageBackToHubBtn'),
          text: 'Quay về bảng 4 chặng',
          onPressed: onDone,
        ),
      ],
    );
  }
}
