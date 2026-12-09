import 'dart:async';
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
import '../placement/audio_controls.dart';
import 'level_up_controller.dart';
import 'level_up_models.dart';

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
        context.tr('level_up.mcq.timeoutSubmitted'),
      );
    } else {
      setState(() => _timeoutTriggered = false);
      showAppFeedback(
        context,
        widget.controller.error ??
            context.tr('level_up.mcq.timeoutFallback'),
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
        context.tr('level_up.mcq.timedOutRecorded'),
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
        title: Text(
          dialogContext.tr('level_up.mcq.leaveTitle'),
          style: AppTextStyles.heading2,
        ),
        content: Text(
          dialogContext.tr('level_up.mcq.leaveBody'),
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('level_up.mcq.leaveContinue')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.tr('level_up.mcq.leaveConfirm')),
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
    final isUrgent =
        _remaining.inSeconds <= 60 && stage?.status == 'IN_PROGRESS';

    return AiTutorScreenPolicy(
      visible: false,
      child: LookupScope.disabled(
        child: PopScope(
          canPop: stage?.status != 'IN_PROGRESS',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmBack());
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          backgroundColor: AppColors.surfaceLight,
          surfaceTintColor: AppColors.surfaceLight,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _confirmBack,
          ),
          title: Text(
            skillDisplayTitle(widget.skill),
            style: AppTextStyles.heading2,
          ),
          actions: [
            if (stage?.status == 'IN_PROGRESS' && stage?.expiresAt != null)
              Padding(
                padding: AppSpacing.only(right: AppSpacing.md),
                child: Container(
                  key: const Key('levelUpMcqTimer'),
                  padding: AppSpacing.chipSmPadding,
                  decoration: BoxDecoration(
                    color: isUrgent ? AppColors.error0 : AppColors.primary25,
                    borderRadius: AppRadius.tagRadius,
                    border: AppBorders.solid(
                      isUrgent ? AppColors.error100 : AppColors.primary300,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: isUrgent
                            ? AppColors.error200
                            : AppColors.primary700,
                      ),
                      AppSpacing.gapXs,
                      Text(
                        _formatClock(_remaining),
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: isUrgent
                              ? AppColors.error200
                              : AppColors.primary700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: stage == null
              ? const Center(child: CircularProgressIndicator())
              : stage.isCompleted
              ? _CompletedMcqView(
                  stage: stage,
                  onDone: () => Navigator.of(context).pop(true),
                )
              : _buildQuestionView(context, stage),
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

    final total = question.totalItems > 0 ? question.totalItems : 10;
    final progressValue = ((question.index + 1) / total).clamp(0.0, 1.0);
    final mediaUrl = question.mediaUrl;

    return ListView(
      padding: AppSpacing.screenHorizontal(context).add(AppSpacing.vertical16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(
                  'level_up.mcq.questionProgress',
                  args: <String, Object?>{
                    'current': question.index + 1,
                    'total': total,
                  },
                ),
                key: const Key('levelUpMcqProgressText'),
                style: AppTextStyles.bodyStrong,
              ),
            ),
            Text(
              context.tr(
                'level_up.mcq.passThreshold',
                args: <String, Object?>{'pass': stage.passThreshold},
              ),
              style: AppTextStyles.caption.copyWith(color: AppColors.grey700),
            ),
          ],
        ),
        AppSpacing.gapSm,
        ClipRRect(
          borderRadius: AppRadius.pill,
          child: LinearProgressIndicator(
            value: progressValue,
            minHeight: 8,
            color: AppColors.primary600,
            backgroundColor: AppColors.grey100,
          ),
        ),
        AppSpacing.gapMd,
        if (question.skill == 'LISTENING' &&
            mediaUrl != null &&
            mediaUrl.isNotEmpty) ...[
          AudioControls(
            key: ValueKey('audio-${question.id}'),
            url: widget.controller.repository.resolveMediaUrl(mediaUrl),
          ),
          AppSpacing.gapMd,
        ],
        if (question.passage != null && question.passage!.trim().isNotEmpty) ...[
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.hairline(),
              boxShadow: AppShadows.level1,
            ),
            child: Text(
              question.passage!,
              style: AppTextStyles.body.copyWith(height: 1.6),
            ),
          ),
          AppSpacing.gapMd,
        ],
        Text(
          question.prompt,
          style: AppTextStyles.heading2.copyWith(color: AppColors.grey900),
        ),
        AppSpacing.gapMd,
        for (final option in question.options) ...[
          _OptionTile(
            label: option,
            selected: _selectedOption == option,
            onTap: widget.controller.busy
                ? null
                : () => setState(() => _selectedOption = option),
          ),
          AppSpacing.gapSm,
        ],
        AppSpacing.gapMd,
        CustomAppButton(
          key: const Key('levelUpMcqSubmitBtn'),
          text: context.tr(
            question.index + 1 >= total
                ? 'level_up.mcq.completeStage'
                : 'level_up.mcq.nextQuestion',
          ),
          isLoading: widget.controller.busy,
          onPressed:
              _selectedOption == null ? null : () => _submitAnswer(question),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary25 : AppColors.surfaceLight,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardSm,
        child: Container(
          padding: AppSpacing.allMd,
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardSm,
            border: AppBorders.solid(
              selected ? AppColors.primary600 : AppColors.grey200,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.primary700 : AppColors.grey500,
                size: 20,
              ),
              AppSpacing.gapSm,
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.grey900,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletedMcqView extends StatelessWidget {
  const _CompletedMcqView({
    required this.stage,
    required this.onDone,
  });

  final LevelUpStage stage;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final passed = stage.passed == true;
    final summary = stage.resultSummary ?? const <String, dynamic>{};
    final correctCount = (summary['correctCount'] as num?)?.toInt() ?? 0;
    final totalQuestions =
        (summary['totalQuestions'] as num?)?.toInt() ?? stage.totalQuestions ?? 10;
    final timedOut = summary['timedOut'] == true;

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
                      ? 'level_up.mcq.passedTitle'
                      : 'level_up.mcq.failedTitle',
                ),
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapSm,
              Text(
                context.tr(
                  'level_up.mcq.scoreSummary',
                  args: <String, Object?>{
                    'score': formatStageScore(stage.score),
                    'correct': correctCount,
                    'total': totalQuestions,
                  },
                ),
                style: AppTextStyles.bodyStrong,
              ),
              if (timedOut) ...[
                AppSpacing.gapXs,
                Text(
                  context.tr('level_up.mcq.timedOutNote'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.error200,
                  ),
                ),
              ],
            ],
          ),
        ),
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
