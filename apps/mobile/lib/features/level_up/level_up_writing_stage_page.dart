import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import '../ai_tutor/ai_tutor_overlay_host.dart';
import 'level_up_controller.dart';
import 'level_up_models.dart';
import '../learning/learning_home_navigation.dart';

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
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);

    return AiTutorScreenPolicy(
      visible: false,
      child: LookupScope.disabled(
        child: Scaffold(
          backgroundColor: AppColors.grey25,
          body: Column(
            children: [
              AssessmentExamTopBar(
                title: 'Đánh giá Writing',
                skill: 'WRITING',
                onBack: () => Navigator.of(context).maybePop(),
                trailing: stage == null
                    ? null
                    : AssessmentPillBadge(
                        label: 'Đạt ≥ ${stage.passThreshold}',
                        background: palette.badgeBg,
                        foreground: palette.accent,
                        borderColor: palette.badgeBorder,
                        fontSize: 11.5,
                      ),
              ),
              Expanded(
                child: stage == null
                    ? const Center(child: CircularProgressIndicator())
                    : stage.isCompleted
                    ? _CompletedWritingView(
                        stage: stage,
                        onDone: () => Navigator.of(context).pop(true),
                      )
                    : _buildEditorView(context, stage),
              ),
            ],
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
    final int words = _wordCount;
    final bool tooLong = words > _maxWords;
    final bool validWordCount = words >= _minWords && !tooLong;
    final double minWordProgress = (words / _minWords).clamp(0.0, 1.0);
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);

    return ListView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.horizontal(context),
        16,
        AppSpacing.horizontal(context),
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        AssessmentSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AssessmentSkillIconBadge(skill: 'WRITING'),
                  AppSpacing.gapW12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đề bài viết',
                          style: designText(
                            12,
                            weight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          prompt.title,
                          style: designHeading(
                            17.5,
                            color: AppColors.grey900,
                            height: 1.25,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH12,
              Text(
                prompt.prompt,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.6,
                  color: AppColors.grey800,
                ),
              ),
              if (prompt.targetGrammars.isNotEmpty) ...[
                AppSpacing.gapH12,
                Text(
                  'Ngữ pháp khuyến nghị',
                  style: designText(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppColors.grey700,
                  ),
                ),
                AppSpacing.gapH6,
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final g in prompt.targetGrammars)
                      AssessmentPillBadge(
                        label: g,
                        background: AppColors.petrolBg,
                        foreground: AppColors.petrolInk,
                        borderColor: AppColors.petrolBorder,
                        fontSize: 11.5,
                      ),
                  ],
                ),
              ],
              AppSpacing.gapH12,
              Container(
                width: double.infinity,
                padding: AppSpacing.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.grey25,
                  borderRadius: AppRadius.smRadius,
                ),
                child: Text(
                  'Độ dài gợi ý: ${prompt.wordCountMin}-${prompt.wordCountMax} từ (bắt buộc ≥ $_minWords từ) · Ngưỡng đạt ≥ ${stage.passThreshold}/100',
                  style: designText(
                    12,
                    color: AppColors.grey700,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        AppSpacing.gapH14,
        AssessmentSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Bài làm của bạn',
                      style: AppTextStyles.bodyStrong,
                    ),
                  ),
                  AppSpacing.gapW8,
                  Container(
                    key: const Key('levelUpWritingWordCounter'),
                    padding: AppSpacing.symmetric(horizontal: 10, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: tooLong
                          ? AppColors.error0
                          : validWordCount
                          ? AppColors.success0
                          : AppColors.grey50,
                      borderRadius: AppRadius.pill,
                      border: AppBorders.solid(
                        tooLong
                            ? AppColors.error25
                            : validWordCount
                            ? AppColors.primary200
                            : AppColors.grey200,
                      ),
                    ),
                    child: Text(
                      tooLong
                          ? '$words / tối đa $_maxWords từ'
                          : '$words / $_minWords+ từ',
                      style: designText(
                        12,
                        weight: FontWeight.w700,
                        color: tooLong
                            ? AppColors.error300
                            : validWordCount
                            ? AppColors.success300
                            : AppColors.grey700,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH8,
              AssessmentThresholdBar(
                value: tooLong ? 1.0 : minWordProgress,
                fillColor: tooLong
                    ? AppColors.error100
                    : validWordCount
                    ? AppColors.primary600
                    : AppColors.amber500,
                trackColor: AppColors.grey100,
                height: 5,
              ),
              AppSpacing.gapH12,
              TextField(
                key: const Key('levelUpWritingInput'),
                controller: _essayController,
                minLines: 8,
                maxLines: 16,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.55,
                  color: AppColors.grey900,
                ),
                decoration: InputDecoration(
                  hintText: 'Nhập bài viết tiếng Anh của bạn tại đây...',
                  hintStyle: AppTextStyles.body.copyWith(
                    color: AppColors.grey500,
                  ),
                  filled: true,
                  fillColor: AppColors.grey25,
                  contentPadding: AppSpacing.all14,
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.subtleSide,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.subtleSide,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.side(
                      AppColors.primary600,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.errorSide,
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: AppRadius.mdRadius,
                    borderSide: AppBorders.side(
                      AppColors.error200,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                AppSpacing.gapH12,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all12,
                  decoration: BoxDecoration(
                    color: AppColors.error0,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.error35),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13.5,
                      color: AppColors.error300,
                    ),
                  ),
                ),
              ],
              AppSpacing.gapH14,
              SizedBox(
                height: 48,
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('levelUpWritingSubmitBtn'),
                  onPressed: validWordCount && !widget.controller.busy
                      ? _submitEssay
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.grey900,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.grey200,
                    disabledForegroundColor: AppColors.grey500,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: widget.controller.busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          'Nộp bài viết cho AI chấm điểm',
                          style: AppTextStyles.button.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: validWordCount
                                ? AppColors.white
                                : AppColors.grey500,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompletedWritingView extends StatelessWidget {
  const _CompletedWritingView({required this.stage, required this.onDone});

  final LevelUpStage stage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final bool passed = stage.passed == true;
    final summary = stage.resultSummary ?? const <String, dynamic>{};
    final levelEval = summary['levelEvaluation'] is Map
        ? Map<String, dynamic>.from(summary['levelEvaluation'] as Map)
        : const <String, dynamic>{};
    final String commentVi = summary['overallCommentVi']?.toString() ?? '';
    final String summaryVi = levelEval['summaryVi']?.toString() ?? '';
    final double score = stage.score ?? 0;

    return ListView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.horizontal(context),
        20,
        AppSpacing.horizontal(context),
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        AssessmentSurfaceCard(
          padding: AppSpacing.all20,
          borderColor: passed ? AppColors.primary200 : AppColors.amber120,
          child: Column(
            children: [
              AssessmentScoreRing(
                progress: score / 100,
                centerPrimary: formatStageScore(stage.score),
                centerSecondary: '/ 100 điểm',
                size: 112,
                strokeWidth: 10,
                progressColor: passed
                    ? AppColors.primary700
                    : AppColors.amber500,
                trackColor: passed ? AppColors.mint150 : AppColors.warning25,
              ),
              AppSpacing.gapH14,
              Text(
                passed ? 'Writing đạt chuẩn!' : 'Writing chưa đạt chuẩn',
                textAlign: TextAlign.center,
                style: designHeading(20, color: AppColors.grey900),
              ),
              AppSpacing.gapH6,
              Text(
                'Điểm: ${formatStageScore(stage.score)}/100',
                style: AppTextStyles.bodyStrong.copyWith(
                  color: AppColors.grey700,
                ),
              ),
              if (summaryVi.isNotEmpty) ...[
                AppSpacing.gapH10,
                Text(
                  summaryVi,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.grey800,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (commentVi.isNotEmpty) ...[
          AppSpacing.gapH14,
          AssessmentSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AssessmentSectionHeader(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Nhận xét tổng quan',
                  iconBg: AppColors.mint95,
                  iconFg: AppColors.primary700,
                ),
                AppSpacing.gapH12,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 3,
                        decoration: const BoxDecoration(
                          color: AppColors.primary600,
                          borderRadius: AppRadius.pill,
                        ),
                      ),
                      AppSpacing.gapW10,
                      Expanded(
                        child: Text(
                          commentVi,
                          style: AppTextStyles.body.copyWith(
                            height: 1.55,
                            color: AppColors.grey800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        AppSpacing.gapH16,
        SizedBox(
          height: 48,
          child: ElevatedButton(
            key: const Key('levelUpStageBackToHubBtn'),
            onPressed: onDone,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.grey900,
              foregroundColor: AppColors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Quay về bảng 4 chặng',
              style: AppTextStyles.button.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
        ),
        AppSpacing.gapH8,
        const ResultHomeButton(isSecondary: true),
      ],
    );
  }
}
