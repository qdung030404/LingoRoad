import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../speaking/speaking_repository.dart';
import 'level_up_controller.dart';
import 'level_up_mcq_stage_page.dart';
import 'level_up_models.dart';
import 'level_up_result_page.dart';
import 'level_up_speaking_stage_page.dart';
import 'level_up_writing_stage_page.dart';

class LevelUpHubPage extends StatefulWidget {
  const LevelUpHubPage({
    super.key,
    required this.controller,
    required this.speakingRepository,
    this.apiClient,
    this.accountId = 'learner',
    this.onTargetCefrRaised,
  });

  final LevelUpController controller;
  final SpeakingRepository speakingRepository;
  final ApiClient? apiClient;
  final String accountId;
  final ValueChanged<String>? onTargetCefrRaised;

  @override
  State<LevelUpHubPage> createState() => _LevelUpHubPageState();
}

class _LevelUpHubPageState extends State<LevelUpHubPage> {
  bool _openedFinalResult = false;
  bool _initialLoadPending = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initialLoadPending = false;
      widget.controller.loadOverview();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    final session = widget.controller.session;
    if (session != null &&
        !_openedFinalResult &&
        (session.status == 'PASSED' || session.status == 'FAILED')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _openedFinalResult) return;
        final latestSession = widget.controller.session;
        if (latestSession == null ||
            (latestSession.status != 'PASSED' &&
                latestSession.status != 'FAILED')) {
          return;
        }
        final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
        if (!isCurrentRoute) return;
        _openedFinalResult = true;
        _openResultPage(latestSession);
      });
    }
  }

  Future<void> _openResultPage(LevelUpSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LevelUpResultPage(
          session: session,
          targetCefr: widget.controller.overview?.targetCefr,
          onRaiseTargetCefr: widget.controller.raiseTargetCefr,
          onTargetCefrRaised: widget.onTargetCefrRaised,
        ),
      ),
    );
    if (mounted) {
      await widget.controller.loadOverview();
    }
  }

  Future<void> _startSession() async {
    _openedFinalResult = false;
    final created = await widget.controller.startOrResumeSession();
    if (!mounted) return;
    if (created == null && widget.controller.error != null) {
      showAppFeedback(context, widget.controller.error!);
    }
  }

  Future<void> _openStage(LevelUpStage stage, {bool retry = false}) async {
    final session = widget.controller.session;
    if (session == null) return;
    final updated = await widget.controller.startStage(
      session.id,
      stage.skill,
      retry: retry,
    );
    if (!mounted) return;
    if (updated == null) {
      showAppFeedback(
        context,
        widget.controller.error ??
            context.tr('level_up.errors.startStage'),
      );
      return;
    }

    final Widget page = switch (stage.skill) {
      'READING' || 'LISTENING' => LevelUpMcqStagePage(
        controller: widget.controller,
        sessionId: updated.id,
        skill: stage.skill,
      ),
      'SPEAKING' => LevelUpSpeakingStagePage(
        controller: widget.controller,
        sessionId: updated.id,
        speakingRepository: widget.speakingRepository,
        accountId: widget.accountId,
      ),
      _ => LevelUpWritingStagePage(
        controller: widget.controller,
        sessionId: updated.id,
      ),
    };

    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      await widget.controller.refreshSession(updated.id);
    }
  }

  Future<void> _confirmAbandon(LevelUpSession session) async {
    final triggersCooldown = session.stages.any(
      (s) =>
          s.status == 'FAILED' ||
          (s.attemptsUsed > 0 && s.status == 'IN_PROGRESS'),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.dialogRadius,
        ),
        title: Text(
          dialogContext.tr('level_up.hub.abandonTitle'),
          style: AppTextStyles.heading2,
        ),
        content: Text(
          dialogContext.tr(
            triggersCooldown
                ? 'level_up.hub.abandonCooldownBody'
                : 'level_up.hub.abandonFreeBody',
          ),
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('level_up.hub.abandonKeep')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              dialogContext.tr('level_up.hub.abandonConfirm'),
              style: AppTextStyles.bodyStrong.copyWith(
                color: AppColors.error200,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final abandoned = await widget.controller.abandonSession(session.id);
      if (!mounted) return;
      if (abandoned == null && widget.controller.error != null) {
        showAppFeedback(context, widget.controller.error!);
      }
      await widget.controller.loadOverview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final overview = widget.controller.overview;
    final activeSession = widget.controller.session;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceLight,
        surfaceTintColor: AppColors.surfaceLight,
        elevation: 0,
        title: Text(
          context.tr('level_up.hub.title'),
          style: AppTextStyles.heading2,
        ),
      ),
      body: SafeArea(
        child:
            (_initialLoadPending || widget.controller.loading) &&
                overview == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: widget.controller.loadOverview,
                child: ListView(
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.horizontal(context),
                    vertical: AppSpacing.md,
                  ),
                  children: [
                    if (activeSession != null && activeSession.isActive)
                      _buildActiveSessionBody(context, activeSession)
                    else
                      _buildOverviewBody(context, overview),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildOverviewBody(BuildContext context, LevelUpOverview? overview) {
    if (overview == null) {
      return Container(
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: AppRadius.cardRadius,
          border: AppBorders.hairline(),
        ),
        child: Column(
          children: [
            Text(
              widget.controller.error ??
                  context.tr('level_up.hub.overviewLoadFallback'),
              style: AppTextStyles.body,
            ),
            AppSpacing.gapMd,
            CustomAppButton(
              text: context.tr('common.actions.retry'),
              onPressed: widget.controller.loadOverview,
            ),
          ],
        ),
      );
    }

    final next = overview.nextCefr;
    final milestone = overview.milestoneProgress;
    final cooldown = overview.cooldownUntil;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
              Text(
                next != null
                    ? context.tr(
                        'level_up.hub.roadmapTitle',
                        args: <String, Object?>{
                          'from': overview.currentCefr,
                          'to': next,
                        },
                      )
                    : context.tr(
                        'level_up.hub.highestLevelTitle',
                        args: <String, Object?>{'cefr': overview.currentCefr},
                      ),
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapSm,
              Text(
                context.tr('level_up.hub.rulesDescription'),
                style: AppTextStyles.body.copyWith(color: AppColors.grey700),
              ),
              if (milestone != null) ...[
                AppSpacing.gapMd,
                Text(
                  context.tr(
                    'level_up.hub.milestoneProgress',
                    args: <String, Object?>{
                      'cefr': milestone.cefrLevel,
                      'completed': milestone.completedLessons,
                      'total': milestone.totalLessons,
                      'percent': milestone.percent,
                    },
                  ),
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapSm,
                ClipRRect(
                  borderRadius: AppRadius.pill,
                  child: LinearProgressIndicator(
                    value: milestone.ratio.clamp(0.0, 1.0),
                    minHeight: 8,
                    color: AppColors.primary600,
                    backgroundColor: AppColors.grey100,
                  ),
                ),
              ],
            ],
          ),
        ),
        AppSpacing.gapMd,
        if (overview.reasonCode == 'COOLDOWN_ACTIVE' && cooldown != null)
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.error0,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.solid(AppColors.error50),
            ),
            child: Text(
              context.tr(
                'level_up.hub.cooldownNotice',
                args: <String, Object?>{
                  'until': formatVietnamDateTime(cooldown),
                },
              ),
              style: AppTextStyles.body.copyWith(color: AppColors.error300),
            ),
          )
        else if (next != null)
          CustomAppButton(
            key: const Key('levelUpStartSessionBtn'),
            text: context.tr(
              overview.recommendedTriggerType == 'MILESTONE_PROGRESS'
                  ? 'level_up.hub.startMilestoneExam'
                  : 'level_up.hub.startChallengeExam',
              args: <String, Object?>{'next': next},
            ),
            isLoading: widget.controller.busy,
            onPressed: overview.eligible ? _startSession : null,
          ),
        if (overview.latestCompletedSession != null) ...[
          AppSpacing.gapLg,
          Text(
            context.tr('level_up.hub.latestCompletedTitle'),
            style: AppTextStyles.heading2,
          ),
          AppSpacing.gapSm,
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.hairline(),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${overview.latestCompletedSession!.fromCefr} → ${overview.latestCompletedSession!.toCefr}',
                        style: AppTextStyles.bodyStrong,
                      ),
                      AppSpacing.gapXs,
                      Text(
                        '${context.tr('level_up.hub.latestCompletedStatus', args: <String, Object?>{'status': sessionStatusDisplayLabel(overview.latestCompletedSession!.status)})}'
                        '${overview.latestCompletedSession!.overallScore != null ? context.tr('level_up.hub.latestCompletedScoreSuffix', args: <String, Object?>{'score': overview.latestCompletedSession!.overallScore!.toStringAsFixed(1)}) : ''}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      _openResultPage(overview.latestCompletedSession!),
                  child: Text(context.tr('level_up.hub.review')),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActiveSessionBody(
    BuildContext context,
    LevelUpSession session,
  ) {
    final awaitingRetry = session.status == 'AWAITING_RETRY';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.primary25,
            borderRadius: AppRadius.cardRadius,
            border: AppBorders.solid(AppColors.primary300),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                  'level_up.hub.activeSessionTitle',
                  args: <String, Object?>{
                    'from': session.fromCefr,
                    'to': session.toCefr,
                  },
                ),
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapXs,
              Text(
                context.tr(
                  'level_up.hub.activeSessionSubtitle',
                  args: <String, Object?>{
                    'done': session.completedStagesCount,
                    'deadline': formatVietnamDateTime(session.expiresAt),
                  },
                ),
                style: AppTextStyles.caption.copyWith(color: AppColors.grey800),
              ),
              if (awaitingRetry) ...[
                AppSpacing.gapSm,
                Text(
                  context.tr(
                    'level_up.hub.awaitingRetryNotice',
                    args: <String, Object?>{
                      'score':
                          session.overallScore?.toStringAsFixed(1) ?? '—',
                    },
                  ),
                  style: AppTextStyles.body.copyWith(color: AppColors.error300),
                ),
              ],
            ],
          ),
        ),
        AppSpacing.gapMd,
        for (final stage in session.stages) ...[
          _HubStageCard(
            stage: stage,
            busy: widget.controller.busy,
            onEnter: () => _openStage(stage),
            onRetry: () => _openStage(stage, retry: true),
          ),
          AppSpacing.gapSm,
        ],
        if (awaitingRetry) ...[
          AppSpacing.gapSm,
          CustomAppButton(
            key: const Key('levelUpFinalizeBtn'),
            text: context.tr('level_up.hub.finalizeNow'),
            isLoading: widget.controller.busy,
            onPressed: widget.controller.busy
                ? null
                : () async {
                    final finalized =
                        await widget.controller.finalizeSession(session.id);
                    if (!context.mounted) return;
                    if (finalized == null && widget.controller.error != null) {
                      showAppFeedback(context, widget.controller.error!);
                    }
                  },
          ),
        ],
        AppSpacing.gapMd,
        CustomAppButton(
          key: const Key('levelUpAbandonBtn'),
          text: context.tr('level_up.hub.abandonSession'),
          isSecondary: true,
          onPressed:
              widget.controller.busy ? null : () => _confirmAbandon(session),
        ),
      ],
    );
  }
}

class _HubStageCard extends StatelessWidget {
  const _HubStageCard({
    required this.stage,
    required this.busy,
    required this.onEnter,
    required this.onRetry,
  });

  final LevelUpStage stage;
  final bool busy;
  final VoidCallback onEnter;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isPassed = stage.status == 'PASSED';
    final isFailed = stage.status == 'FAILED';
    final isInProgress = stage.status == 'IN_PROGRESS';

    final statusLabel = isPassed
        ? context.tr(
            'level_up.hub.stagePassed',
            args: <String, Object?>{'score': formatStageScore(stage.score)},
          )
        : isFailed
        ? context.tr(
            'level_up.hub.stageFailed',
            args: <String, Object?>{'score': formatStageScore(stage.score)},
          )
        : isInProgress
        ? context.tr('level_up.hub.stageInProgress')
        : context.tr('level_up.hub.stageNotStarted');

    final badgeBg = isPassed
        ? AppColors.success0
        : isFailed
        ? AppColors.error0
        : isInProgress
        ? AppColors.warning0
        : AppColors.grey50;

    final badgeFg = isPassed
        ? AppColors.success300
        : isFailed
        ? AppColors.error300
        : isInProgress
        ? AppColors.warning300
        : AppColors.grey700;

    return Container(
      key: Key('levelUpStageCard_${stage.skill}'),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  skillDisplayTitle(stage.skill),
                  style: AppTextStyles.heading2,
                ),
              ),
              AppSpacing.gapSm,
              Container(
                padding: AppSpacing.chipSmPadding,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: AppRadius.tagRadius,
                ),
                child: Text(
                  statusLabel,
                  style: AppTextStyles.caption.copyWith(
                    color: badgeFg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapXs,
          Text(
            skillFormatSummary(stage.skill),
            style: AppTextStyles.body.copyWith(color: AppColors.grey700),
          ),
          AppSpacing.gapXs,
          Text(
            context.tr(
              'level_up.hub.stageThresholds',
              args: <String, Object?>{
                'pass': stage.passThreshold,
                'floor': stage.floorThreshold,
                'used': stage.attemptsUsed,
                'max': stage.maxAttempts,
              },
            ),
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
          ),
          if (!isPassed) ...[
            AppSpacing.gapMd,
            if (isFailed && stage.canRetry)
              CustomAppButton(
                key: Key('levelUpRetryBtn_${stage.skill}'),
                text: context.tr(
                  'level_up.hub.retryStage',
                  args: <String, Object?>{
                    'remaining': (stage.maxAttempts - stage.attemptsUsed)
                        .clamp(1, stage.maxAttempts),
                  },
                ),
                isSecondary: true,
                onPressed: busy ? null : onRetry,
              )
            else if (!isFailed)
              CustomAppButton(
                key: Key('levelUpStartBtn_${stage.skill}'),
                text: context.tr(
                  isInProgress
                      ? 'level_up.hub.resumeStage'
                      : 'level_up.hub.startStage',
                ),
                onPressed: busy ? null : onEnter,
              ),
          ],
        ],
      ),
    );
  }
}
