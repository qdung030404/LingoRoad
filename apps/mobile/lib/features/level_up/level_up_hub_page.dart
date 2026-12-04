import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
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
        widget.controller.error ?? 'Không mở được chặng kiểm tra.',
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
        title: const Text('Hủy phiên đánh giá?', style: AppTextStyles.heading2),
        content: Text(
          triggersCooldown
              ? 'Bạn đã có ít nhất 1 kỹ năng chưa đạt trong phiên này. Nếu hủy bây giờ, hệ thống sẽ áp dụng thời gian chờ 7 ngày trước khi thi lại.'
              : 'Chưa có kỹ năng nào trượt, vì vậy bạn có thể hủy phiên này mà không bị phạt thời gian chờ.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Giữ lại'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Hủy phiên',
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
        title: const Text('Đánh giá nâng bậc CEFR', style: AppTextStyles.heading2),
      ),
      body: SafeArea(
        child:
            (_initialLoadPending || widget.controller.loading) &&
                overview == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: widget.controller.loadOverview,
                child: ListView(
                  padding: EdgeInsets.symmetric(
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
              widget.controller.error ?? 'Chưa tải được thông tin đánh giá.',
              style: AppTextStyles.body,
            ),
            AppSpacing.gapMd,
            CustomAppButton(
              text: 'Thử lại',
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
                    ? 'Lộ trình nâng bậc ${overview.currentCefr} → $next'
                    : 'Bạn đã đạt trình độ cao nhất ${overview.currentCefr}',
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapSm,
              Text(
                'Bài kiểm tra gồm 4 chặng độc lập trong vòng 7 ngày. Trung bình 4 kỹ năng đạt ≥ 70/100 và không kỹ năng nào dưới điểm sàn.',
                style: AppTextStyles.body.copyWith(color: AppColors.grey700),
              ),
              if (milestone != null) ...[
                AppSpacing.gapMd,
                Text(
                  'Tiến độ mốc ${milestone.cefrLevel}: ${milestone.completedLessons}/${milestone.totalLessons} bài học (${milestone.percent}%)',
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
              border: Border.all(color: AppColors.error50),
            ),
            child: Text(
              'Bạn đang trong thời gian chờ 7 ngày. Mở khóa lại vào ${formatVietnamDateTime(cooldown)} (GMT+7).',
              style: AppTextStyles.body.copyWith(color: AppColors.error300),
            ),
          )
        else if (next != null)
          CustomAppButton(
            key: const Key('levelUpStartSessionBtn'),
            text: overview.recommendedTriggerType == 'MILESTONE_PROGRESS'
                ? 'Bắt đầu đánh giá nâng bậc $next'
                : 'Thi vượt cấp lên $next ngay',
            isLoading: widget.controller.busy,
            onPressed: overview.eligible ? _startSession : null,
          ),
        if (overview.latestCompletedSession != null) ...[
          AppSpacing.gapLg,
          Text('Lần đánh giá gần nhất', style: AppTextStyles.heading2),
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
                        'Trạng thái: ${sessionStatusDisplayLabel(overview.latestCompletedSession!.status)}'
                        '${overview.latestCompletedSession!.overallScore != null ? ' · Điểm TB: ${overview.latestCompletedSession!.overallScore!.toStringAsFixed(1)}/100' : ''}',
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
                  child: const Text('Xem lại'),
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
            border: Border.all(color: AppColors.primary300),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Phiên nâng bậc ${session.fromCefr} → ${session.toCefr}',
                style: AppTextStyles.heading2,
              ),
              AppSpacing.gapXs,
              Text(
                'Đã hoàn thành ${session.completedStagesCount}/4 kỹ năng · Hạn chót: ${formatVietnamDateTime(session.expiresAt)} (GMT+7)',
                style: AppTextStyles.caption.copyWith(color: AppColors.grey800),
              ),
              if (awaitingRetry) ...[
                AppSpacing.gapSm,
                Text(
                  'Một hoặc nhiều kỹ năng chưa đạt ngưỡng (${session.overallScore?.toStringAsFixed(1) ?? '—'}/100). Bạn có thể làm lại kỹ năng còn lượt hoặc tổng kết ngay.',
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
            text: 'Tổng kết kết quả ngay',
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
          text: 'Hủy phiên đánh giá',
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
        ? 'Đạt (${formatStageScore(stage.score)}/100)'
        : isFailed
        ? 'Chưa đạt (${formatStageScore(stage.score)}/100)'
        : isInProgress
        ? 'Đang làm dở'
        : 'Chưa bắt đầu';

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
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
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
            'Đạt ≥ ${stage.passThreshold}/100 · Sàn ≥ ${stage.floorThreshold} · Đã dùng ${stage.attemptsUsed}/${stage.maxAttempts} lượt',
            style: AppTextStyles.caption.copyWith(color: AppColors.grey600),
          ),
          if (!isPassed) ...[
            AppSpacing.gapMd,
            if (isFailed && stage.canRetry)
              CustomAppButton(
                key: Key('levelUpRetryBtn_${stage.skill}'),
                text:
                    'Làm lại chặng (còn ${(stage.maxAttempts - stage.attemptsUsed).clamp(1, stage.maxAttempts)} lượt)',
                isSecondary: true,
                onPressed: busy ? null : onRetry,
              )
            else if (!isFailed)
              CustomAppButton(
                key: Key('levelUpStartBtn_${stage.skill}'),
                text: isInProgress ? 'Tiếp tục làm bài' : 'Bắt đầu chặng',
                onPressed: busy ? null : onEnter,
              ),
          ],
        ],
      ),
    );
  }
}
