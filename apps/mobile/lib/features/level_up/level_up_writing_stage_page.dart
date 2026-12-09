import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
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
          context.tr('level_up.writing.submitFailed');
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
        title: Text(
          context.tr('level_up.writing.title'),
          style: AppTextStyles.heading2,
        ),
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
      padding: AppSpacing.screenHorizontal(context).add(AppSpacing.vertical16),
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
                  context.tr('level_up.writing.targetGrammars'),
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapXs,
                for (final g in prompt.targetGrammars)
                  Padding(
                    padding: AppSpacing.bottom4,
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
                context.tr(
                  'level_up.writing.lengthHint',
                  args: <String, Object?>{
                    'min': prompt.wordCountMin,
                    'max': prompt.wordCountMax,
                    'requiredMin': _minWords,
                    'pass': stage.passThreshold,
                  },
                ),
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
                  Expanded(
                    child: Text(
                      context.tr('level_up.writing.yourEssay'),
                      style: AppTextStyles.bodyStrong,
                    ),
                  ),
                  AppSpacing.gapSm,
                  Container(
                    key: const Key('levelUpWritingWordCounter'),
                    padding: AppSpacing.chipSmPadding,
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
                          ? context.tr(
                              'level_up.writing.wordCountMax',
                              args: <String, Object?>{
                                'words': words,
                                'max': _maxWords,
                              },
                            )
                          : context.tr(
                              'level_up.writing.wordCountMin',
                              args: <String, Object?>{
                                'words': words,
                                'min': _minWords,
                              },
                            ),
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
                  hintText: context.tr('level_up.writing.essayHint'),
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
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: AppBorders.side(
                      AppColors.primary600,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: AppBorders.errorSide,
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: AppRadius.cardSm,
                    borderSide: AppBorders.side(
                      AppColors.error200,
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
                    border: AppBorders.solid(AppColors.error50),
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
                text: context.tr('level_up.writing.submitWriting'),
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
      padding: AppSpacing.screenHorizontal(context).add(AppSpacing.vertical16),
      children: [
        Container(
          padding: AppSpacing.allLg,
          decoration: BoxDecoration(
            color: passed ? AppColors.success0 : AppColors.warning0,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.solid(
              passed ? AppColors.primary300 : AppColors.warning200,
            ),
          ),
          child: Column(
            children: [
              Text(
                context.tr(
                  passed
                      ? 'level_up.writing.passedTitle'
                      : 'level_up.writing.failedTitle',
                ),
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapSm,
              Text(
                context.tr(
                  'level_up.writing.score',
                  args: <String, Object?>{'score': formatStageScore(stage.score)},
                ),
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
                Text(
                  context.tr('level_up.writing.overallComment'),
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapXs,
                Text(commentVi, style: AppTextStyles.body),
              ],
            ),
          ),
        ],
        AppSpacing.gapLg,
        CustomAppButton(
          key: const Key('levelUpStageBackToHubBtn'),
          text: context.tr('level_up.mcq.backToHub'),
          onPressed: onDone,
        ),
      ],
    );
  }
}
