import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile/core/learning_sounds.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import '../ai_tutor/ai_tutor_overlay_host.dart';
import '../placement/audio_controls.dart';
import 'level_up_controller.dart';
import 'level_up_models.dart';
import '../learning/learning_home_navigation.dart';

class LevelUpMcqStagePage extends StatefulWidget {
  const LevelUpMcqStagePage({
    super.key,
    required this.controller,
    required this.sessionId,
    required this.skill,
  });

  final LevelUpController controller;
  final String sessionId;
  final String skill;

  @override
  State<LevelUpMcqStagePage> createState() => _LevelUpMcqStagePageState();
}

class _LevelUpMcqStagePageState extends State<LevelUpMcqStagePage> {
  String? _selectedOption;
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _timeoutTriggered = false;
  DateTime? _trackedExpiresAt;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdated);
    _syncTimerFromController();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    widget.controller.removeListener(_onControllerUpdated);
    super.dispose();
  }

  void _onControllerUpdated() {
    if (!mounted) return;
    _syncTimerFromController();
    setState(() {});
  }

  LevelUpStage? get _stage => widget.controller.session?.stageFor(widget.skill);

  void _syncTimerFromController() {
    final stage = _stage;
    if (stage == null || stage.status != 'IN_PROGRESS') {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      return;
    }
    final expiresAt = stage.expiresAt;
    if (expiresAt == null) return;
    if (_trackedExpiresAt != expiresAt) {
      _trackedExpiresAt = expiresAt;
      _timeoutTriggered = false;
    }
    _updateRemaining(expiresAt);
    _countdownTimer ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tickTimer(),
    );
  }

  void _updateRemaining(DateTime expiresAt) {
    final diff = expiresAt.toUtc().difference(DateTime.now().toUtc());
    _remaining = diff.isNegative ? Duration.zero : diff;
  }

  void _tickTimer() {
    if (!mounted) return;
    final stage = _stage;
    final expiresAt = stage?.expiresAt;
    if (stage == null || stage.status != 'IN_PROGRESS' || expiresAt == null) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      return;
    }
    setState(() => _updateRemaining(expiresAt));
    if (_remaining == Duration.zero && !_timeoutTriggered) {
      _timeoutTriggered = true;
      unawaited(_handleTimeout());
    }
  }

  Future<void> _handleTimeout() async {
    final updated = await widget.controller.timeoutStage(
      widget.sessionId,
      widget.skill,
    );
    if (!mounted) return;
    if (updated != null) {
      showAppFeedback(
        context,
        'Đã hết 10 phút làm bài. Hệ thống tự động nộp kết quả hiện tại.',
      );
    } else {
      setState(() => _timeoutTriggered = false);
      showAppFeedback(
        context,
        widget.controller.error ?? 'Hết giờ làm bài. Vui lòng thử lại.',
      );
    }
  }

  Future<void> _submitAnswer(LevelUpPublicMcqQuestion question) async {
    final selected = _selectedOption;
    if (selected == null || widget.controller.busy) return;
    final res = await widget.controller.answerMcq(
      widget.sessionId,
      widget.skill,
      itemId: question.id,
      selectedOption: selected,
    );
    if (!mounted) return;
    if (res == null) {
      final err = widget.controller.error;
      if (err != null) showAppFeedback(context, err);
      return;
    }
    setState(() => _selectedOption = null);
    if (res.timedOut) {
      showAppFeedback(
        context,
        'Hết thời gian làm bài. Kết quả đã được ghi nhận.',
      );
    }
  }

  Future<void> _confirmBack() async {
    final stage = _stage;
    if (stage == null || stage.status != 'IN_PROGRESS') {
      Navigator.of(context).pop();
      return;
    }
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: const Text(
          'Rời khỏi chặng đang làm?',
          style: AppTextStyles.heading2,
        ),
        content: const Text(
          'Đồng hồ đếm ngược 10 phút vẫn tiếp tục chạy trên máy chủ nếu bạn thoát ra. Bạn có thể quay lại ngay trước khi hết giờ.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tiếp tục làm'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Quay lại Hub'),
          ),
        ],
      ),
    );
    if (shouldLeave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatClock(Duration d) {
    final mins = d.inMinutes.toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    final bool isUrgent =
        _remaining.inSeconds <= 60 && stage?.status == 'IN_PROGRESS';
    final bool showTimer =
        stage?.status == 'IN_PROGRESS' && stage?.expiresAt != null;

    return AiTutorScreenPolicy(
      visible: false,
      child: LookupScope.disabled(
        child: PopScope(
          canPop: stage?.status != 'IN_PROGRESS',
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_confirmBack());
          },
          child: Scaffold(
            backgroundColor: AppColors.grey25,
            body: Column(
              children: [
                AssessmentExamTopBar(
                  title: skillDisplayTitle(widget.skill),
                  skill: widget.skill,
                  onBack: _confirmBack,
                  trailing: showTimer
                      ? Container(
                          key: const Key('levelUpMcqTimer'),
                          padding: AppSpacing.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isUrgent
                                ? AppColors.error0
                                : AppColors.primary25,
                            borderRadius: AppRadius.pill,
                            border: AppBorders.solid(
                              isUrgent
                                  ? AppColors.error100
                                  : AppColors.primary200,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                size: 15,
                                color: isUrgent
                                    ? AppColors.error200
                                    : AppColors.primary700,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _formatClock(_remaining),
                                style: designText(
                                  13.5,
                                  weight: FontWeight.w700,
                                  color: isUrgent
                                      ? AppColors.error200
                                      : AppColors.primary700,
                                  height: 1.1,
                                ).copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      : null,
                ),
                Expanded(
                  child: stage == null
                      ? const Center(child: CircularProgressIndicator())
                      : stage.isCompleted
                      ? _CompletedMcqView(
                          stage: stage,
                          onDone: () => Navigator.of(context).pop(true),
                        )
                      : _buildQuestionView(context, stage),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionView(BuildContext context, LevelUpStage stage) {
    final question = stage.currentQuestion;
    if (question == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final int total = question.totalItems > 0 ? question.totalItems : 10;
    final double progressValue = ((question.index + 1) / total).clamp(0.0, 1.0);
    final String? mediaUrl = question.mediaUrl;
    final palette = assessmentToneColors(AssessmentSkillTone.emerald);
    final bool canSubmit = _selectedOption != null && !widget.controller.busy;

    return Column(
      children: [
        // Integrated progress strip
        Container(
          color: AppColors.grey0,
          padding: AppSpacing.fromLTRB(
            AppSpacing.horizontal(context),
            10,
            AppSpacing.horizontal(context),
            12,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'Câu ${question.index + 1}/$total',
                    key: const Key('levelUpMcqProgressText'),
                    style: designText(
                      13.5,
                      weight: FontWeight.w700,
                      color: AppColors.grey900,
                    ).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  AssessmentPillBadge(
                    label: 'Đạt ≥ ${stage.passThreshold}/100',
                    background: palette.badgeBg,
                    foreground: palette.accent,
                    borderColor: palette.badgeBorder,
                    fontSize: 11.5,
                  ),
                ],
              ),
              AppSpacing.gapH8,
              AssessmentThresholdBar(
                value: progressValue,
                fillColor: palette.accent,
                trackColor: AppColors.grey100,
                height: 6,
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.grey100),
        Expanded(
          child: ListView(
            padding: AppSpacing.fromLTRB(
              AppSpacing.horizontal(context),
              16,
              AppSpacing.horizontal(context),
              20,
            ),
            children: [
              if (question.skill == 'LISTENING' &&
                  mediaUrl != null &&
                  mediaUrl.isNotEmpty) ...[
                AudioControls(
                  key: ValueKey('audio-${question.id}'),
                  url: widget.controller.repository.resolveMediaUrl(mediaUrl),
                ),
                AppSpacing.gapH14,
              ],
              if (question.passage != null &&
                  question.passage!.trim().isNotEmpty) ...[
                AssessmentSurfaceCard(
                  padding: AppSpacing.allMd,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: AppSpacing.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.badgeBg,
                              borderRadius: AppRadius.pill,
                              border: AppBorders.solid(palette.badgeBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.menu_book_rounded,
                                  size: 13,
                                  color: palette.accent,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Đoạn văn',
                                  style: designText(
                                    11.5,
                                    weight: FontWeight.w700,
                                    color: palette.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.gapH10,
                      Text(
                        question.passage!,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 15.5,
                          height: 1.65,
                          color: AppColors.grey900,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapH16,
              ],
              Text(
                question.prompt,
                style: designHeading(
                  18,
                  color: AppColors.grey900,
                  height: 1.38,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              AppSpacing.gapH14,
              for (var i = 0; i < question.options.length; i++) ...[
                AssessmentOptionCard(
                  index: i,
                  label: question.options[i],
                  selected: _selectedOption == question.options[i],
                  accentColor: AppColors.primary700,
                  onTap: widget.controller.busy
                      ? null
                      : () {
                          if (_selectedOption == question.options[i]) return;
                          if (question.skill != 'LISTENING') {
                            LearningCue.select.play();
                          }
                          setState(() => _selectedOption = question.options[i]);
                        },
                ),
                AppSpacing.gapH10,
              ],
            ],
          ),
        ),
        // Sticky modern footer action bar
        Container(
          decoration: BoxDecoration(
            color: AppColors.grey0,
            border: const Border(top: AppBorders.subtleSide),
            boxShadow: AppShadows.bottomBar,
          ),
          padding: AppSpacing.fromLTRB(
            AppSpacing.horizontal(context),
            12,
            AppSpacing.horizontal(context),
            MediaQuery.paddingOf(context).bottom + 14,
          ),
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('levelUpMcqSubmitBtn'),
              onPressed: canSubmit ? () => _submitAnswer(question) : null,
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
                      question.index + 1 >= total
                          ? 'Hoàn thành chặng'
                          : 'Câu tiếp theo',
                      style: AppTextStyles.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: canSubmit ? AppColors.white : AppColors.grey500,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CompletedMcqView extends StatelessWidget {
  const _CompletedMcqView({required this.stage, required this.onDone});

  final LevelUpStage stage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final bool passed = stage.passed == true;
    final summary = stage.resultSummary ?? const <String, dynamic>{};
    final int correctCount = (summary['correctCount'] as num?)?.toInt() ?? 0;
    final int totalQuestions =
        (summary['totalQuestions'] as num?)?.toInt() ??
        stage.totalQuestions ??
        10;
    final bool timedOut = summary['timedOut'] == true;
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
              AssessmentPillBadge(
                label: passed
                    ? 'Hoàn thành đạt chuẩn'
                    : 'Chưa đạt điểm chuẩn',
                background: passed ? AppColors.success0 : AppColors.warning0,
                foreground: passed
                    ? AppColors.success300
                    : AppColors.amber850,
                borderColor: passed ? AppColors.primary200 : AppColors.amber120,
                icon: passed
                    ? Icons.check_circle_rounded
                    : Icons.info_outline_rounded,
              ),
              AppSpacing.gapH10,
              Text(
                passed ? 'Hoàn thành đạt chuẩn!' : 'Chặng chưa đạt điểm chuẩn',
                textAlign: TextAlign.center,
                style: designHeading(20, color: AppColors.grey900),
              ),
              AppSpacing.gapH6,
              Text(
                'Điểm: ${formatStageScore(stage.score)}/100 ($correctCount/$totalQuestions câu đúng)',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyStrong.copyWith(
                  color: AppColors.grey700,
                ),
              ),
              if (timedOut) ...[
                AppSpacing.gapH12,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all12,
                  decoration: BoxDecoration(
                    color: AppColors.error0,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.solid(AppColors.error25),
                  ),
                  child: Text(
                    'Hết thời gian 10 phút — các câu chưa trả lời tính 0 điểm.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.error200,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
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
