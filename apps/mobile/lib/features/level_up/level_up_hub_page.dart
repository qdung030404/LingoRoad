import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_button.dart';
import '../../shared/app_feedback.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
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
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;
  bool _openedFinalResult = false;
  bool _initialLoadPending = true;
  bool _showRetryNote = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    widget.controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initialLoadPending = false;
      widget.controller.loadOverview();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onScroll() {
    final bool next =
        _scrollController.hasClients && _scrollController.offset > 12;
    if (next != _scrolled && mounted) {
      setState(() => _scrolled = next);
    }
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

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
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
    final bool hasActive = activeSession != null && activeSession.isActive;
    final String? badgeLabel = hasActive
        ? '${activeSession.fromCefr} → ${activeSession.toCefr}'
        : (overview != null && overview.nextCefr != null
              ? '${overview.currentCefr} → ${overview.nextCefr}'
              : overview?.currentCefr);

    return Scaffold(
      backgroundColor: AppColors.grey25,
      body: Stack(
        children: [
          AssessmentHeroBackdrop(scroll: _scrollController, height: 440),
          Column(
            children: [
              AssessmentHeroTopBar(
                title: 'Đánh giá nâng bậc CEFR',
                scrolled: _scrolled,
                onBack: () => Navigator.of(context).maybePop(),
                trailing: badgeLabel == null
                    ? null
                    : Container(
                        padding: AppSpacing.symmetric(
                          horizontal: 10,
                          vertical: 4.5,
                        ),
                        decoration: BoxDecoration(
                          color: _scrolled
                              ? AppColors.primary25
                              : AppColors.white18,
                          borderRadius: AppRadius.pill,
                          border: AppBorders.solid(
                            _scrolled
                                ? AppColors.primary200
                                : AppColors.white28,
                          ),
                        ),
                        child: Text(
                          badgeLabel,
                          maxLines: 1,
                          softWrap: false,
                          style: designText(
                            12,
                            weight: FontWeight.w700,
                            color: _scrolled
                                ? AppColors.primary700
                                : AppColors.white,
                            height: 1.15,
                          ),
                        ),
                      ),
              ),
              Expanded(
                child:
                    (_initialLoadPending || widget.controller.loading) &&
                        overview == null
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary700,
                        onRefresh: widget.controller.loadOverview,
                        child: ListView(
                          controller: _scrollController,
                          padding: AppSpacing.fromLTRB(
                            AppSpacing.horizontal(context),
                            AppSpacing.sm,
                            AppSpacing.horizontal(context),
                            MediaQuery.paddingOf(context).bottom + 28,
                          ),
                          children: [
                            if (hasActive)
                              _buildActiveSessionBody(context, activeSession)
                            else
                              _buildOverviewBody(context, overview),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewBody(BuildContext context, LevelUpOverview? overview) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    if (overview == null) {
      return Padding(
        padding: AppSpacing.top16,
        child: AssessmentSurfaceCard(
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.error0,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.error200,
                ),
              ),
              AppSpacing.gapSm,
              Text(
                widget.controller.error ?? 'Chưa tải được thông tin đánh giá.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: AppColors.grey700),
              ),
              AppSpacing.gapMd,
              CustomAppButton(
                text: 'Thử lại',
                onPressed: widget.controller.loadOverview,
              ),
            ],
          ),
        ),
      );
    }

    final next = overview.nextCefr;
    final milestone = overview.milestoneProgress;
    final cooldown = overview.cooldownUntil;
    final bool isCooldown =
        overview.reasonCode == 'COOLDOWN_ACTIVE' && cooldown != null;

    const skillPreview = <(String, String)>[
      ('READING', '10 câu · 10 phút'),
      ('LISTENING', '10 câu · 10 phút'),
      ('SPEAKING', 'Nói tự do · 60 giây'),
      ('WRITING', 'Bài ngắn · ≥ 30 từ'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: AppSpacing.symmetric(horizontal: 2, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AssessmentHeroGlassChip(
                    icon: Icons.workspace_premium_rounded,
                    label: next != null
                        ? 'Mục tiêu ${overview.currentCefr} → $next'
                        : 'Đỉnh cao ${overview.currentCefr}',
                  ),
                  const AssessmentHeroGlassChip(
                    icon: Icons.event_available_rounded,
                    label: '4 kỹ năng · 7 ngày',
                  ),
                ],
              ),
              AppSpacing.gapH12,
              Text(
                next != null
                    ? 'Lộ trình nâng bậc ${overview.currentCefr} → $next'
                    : 'Bạn đã đạt trình độ cao nhất ${overview.currentCefr}',
                style: designHeading(
                  narrow ? 22 : 25,
                  color: AppColors.white,
                  height: 1.2,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
              AppSpacing.gapH6,
              Text(
                'Hoàn thành 4 chặng độc lập trong vòng 7 ngày. Trung bình 4 kỹ năng đạt ≥ 70/100 và không kỹ năng nào dưới điểm sàn.',
                style: designText(
                  13.5,
                  color: AppColors.heroTextMuted,
                  height: 1.45,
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
              const AssessmentSectionHeader(
                icon: Icons.grid_view_rounded,
                title: 'Cấu trúc 4 kỹ năng',
              ),
              AppSpacing.gapH12,
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: narrow ? 1.85 : 2.15,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final item in skillPreview)
                    _OverviewSkillTile(skill: item.$1, caption: item.$2),
                ],
              ),
              if (milestone != null) ...[
                AppSpacing.gapH14,
                Container(
                  padding: AppSpacing.all12,
                  decoration: BoxDecoration(
                    color: AppColors.grey25,
                    borderRadius: AppRadius.cardSm,
                    border: AppBorders.subtle,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tiến độ mốc ${milestone.cefrLevel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          AppSpacing.gapW8,
                          Text(
                            '${milestone.completedLessons}/${milestone.totalLessons} bài (${milestone.percent}%)',
                            style: designText(
                              12.5,
                              weight: FontWeight.w700,
                              color: AppColors.primary700,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.gapH8,
                      AssessmentThresholdBar(
                        value: milestone.ratio,
                        fillColor: assessmentTierColor(milestone.ratio),
                        trackColor: AppColors.mint150,
                        thresholdMarker: milestone.isReady ? null : 0.8,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        AppSpacing.gapMd,
        if (isCooldown)
          AssessmentSurfaceCard(
            backgroundColor: AppColors.error0,
            borderColor: AppColors.error35,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: AppRadius.cardSm,
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    color: AppColors.error200,
                    size: 20,
                  ),
                ),
                AppSpacing.gapW12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đang trong thời gian chờ 7 ngày',
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: AppColors.error300,
                        ),
                      ),
                      AppSpacing.gapH4,
                      Text(
                        'Mở khóa lại vào ${formatVietnamDateTime(cooldown)} (GMT+7).',
                        style: AppTextStyles.body.copyWith(
                          fontSize: 13.5,
                          color: AppColors.error300,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else if (next != null)
          SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('levelUpStartSessionBtn'),
              onPressed: overview.eligible && !widget.controller.busy
                  ? _startSession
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
                      overview.recommendedTriggerType == 'MILESTONE_PROGRESS'
                          ? 'Bắt đầu đánh giá nâng bậc $next'
                          : 'Thi vượt cấp lên $next ngay',
                      style: AppTextStyles.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: overview.eligible
                            ? AppColors.white
                            : AppColors.grey500,
                      ),
                    ),
            ),
          ),
        if (overview.latestCompletedSession != null) ...[
          AppSpacing.gapLg,
          _buildLatestSessionCard(overview.latestCompletedSession!),
        ],
      ],
    );
  }

  Widget _buildLatestSessionCard(LevelUpSession latest) {
    final bool passed = latest.status == 'PASSED';
    return AssessmentSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AssessmentSectionHeader(
            icon: Icons.history_rounded,
            title: 'Lần đánh giá gần nhất',
            trailing: AssessmentPillBadge(
              label: sessionStatusDisplayLabel(latest.status),
              background: passed ? AppColors.success0 : AppColors.error0,
              foreground: passed ? AppColors.success300 : AppColors.error300,
              borderColor: passed ? AppColors.primary200 : AppColors.error25,
            ),
          ),
          AppSpacing.gapH12,
          Container(
            padding: AppSpacing.all12,
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm,
              border: AppBorders.subtle,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chặng ${latest.fromCefr} → ${latest.toCefr}',
                        style: AppTextStyles.bodyStrong,
                      ),
                      AppSpacing.gapH4,
                      Text(
                        latest.overallScore != null
                            ? 'Điểm TB: ${latest.overallScore!.toStringAsFixed(1)}/100'
                            : 'Đã hoàn thành phiên đánh giá',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapW8,
                OutlinedButton(
                  onPressed: () => _openResultPage(latest),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary700,
                    backgroundColor: AppColors.white,
                    side: AppBorders.side(AppColors.primary200),
                    shape: const StadiumBorder(),
                    padding: AppSpacing.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Xem lại',
                    style: designText(
                      13,
                      weight: FontWeight.w700,
                      color: AppColors.primary700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSessionBody(
    BuildContext context,
    LevelUpSession session,
  ) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool awaitingRetry = session.status == 'AWAITING_RETRY';
    final int doneCount = session.completedStagesCount;

    // Highlight only the active in-progress stage (or first pending stage)
    // with the filled primary CTA so the screen stays calm and scannable.
    String? primarySkill;
    for (final s in session.stages) {
      if (s.status == 'IN_PROGRESS') {
        primarySkill = s.skill;
        break;
      }
    }
    if (primarySkill == null) {
      for (final s in session.stages) {
        if (!s.isCompleted) {
          primarySkill = s.skill;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Frosted emerald hero overview — blends with the botanical backdrop
        Padding(
          padding: AppSpacing.symmetric(horizontal: 2, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AssessmentHeroGlassChip(
                icon: Icons.schedule_rounded,
                label: 'Hạn chót: ${formatVietnamDateTime(session.expiresAt)} (GMT+7)',
              ),
              AppSpacing.gapH10,
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      'Đã hoàn thành $doneCount/4 kỹ năng',
                      style: designHeading(
                        narrow ? 20 : 23,
                        color: AppColors.white,
                        height: 1.2,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  AppSpacing.gapW8,
                  Text(
                    '${((doneCount / 4) * 100).round()}%',
                    style: designText(
                      15,
                      weight: FontWeight.w800,
                      color: AppColors.emeraldMint280,
                    ).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              AppSpacing.gapH10,
              // 4-segment visual stage stepper
              Row(
                children: [
                  for (var i = 0; i < session.stages.length; i++) ...[
                    if (i > 0) AppSpacing.gapW6,
                    Expanded(
                      child: _HeroStageSegment(stage: session.stages[i]),
                    ),
                  ],
                ],
              ),
              if (awaitingRetry) ...[
                AppSpacing.gapH10,
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: _showRetryNote
                        ? AppColors.petrolBg
                        : AppColors.warning0,
                    shape: StadiumBorder(
                      side: AppBorders.side(
                        _showRetryNote
                            ? AppColors.petrolBorder
                            : AppColors.amber120,
                      ),
                    ),
                    child: InkWell(
                      key: const Key('levelUpRetryNoteToggleBtn'),
                      customBorder: const StadiumBorder(),
                      onTap: () =>
                          setState(() => _showRetryNote = !_showRetryNote),
                      child: Padding(
                        padding: AppSpacing.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Chưa đạt ngưỡng (${session.overallScore?.toStringAsFixed(1) ?? '—'}/100)',
                              style: designText(
                                12.5,
                                weight: FontWeight.w700,
                                color: _showRetryNote
                                    ? AppColors.petrolInk
                                    : AppColors.amber850,
                                height: 1.2,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: _showRetryNote
                                  ? AppColors.petrolInk
                                  : AppColors.amber850,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _showRetryNote
                      ? Padding(
                          padding: AppSpacing.top10,
                          child: Container(
                            key: const Key('levelUpRetryNoteBox'),
                            width: double.infinity,
                            padding: AppSpacing.fromLTRB(12, 10, 6, 10),
                            decoration: BoxDecoration(
                              color: AppColors.petrolBg,
                              borderRadius: AppRadius.cardSm,
                              border: AppBorders.solid(AppColors.petrolBorder),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Một hoặc nhiều kỹ năng chưa đạt ngưỡng (${session.overallScore?.toStringAsFixed(1) ?? '—'}/100). Bạn có thể làm lại kỹ năng còn lượt hoặc tổng kết ngay.',
                                    style: designText(
                                      12.5,
                                      weight: FontWeight.w500,
                                      color: AppColors.petrolInk,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Đóng ghi chú',
                                  onPressed: () =>
                                      setState(() => _showRetryNote = false),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.petrolInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
        AppSpacing.gapH14,
        for (final stage in session.stages) ...[
          _HubStageCard(
            stage: stage,
            busy: widget.controller.busy,
            isHighlighted: stage.skill == primarySkill,
            onEnter: () => _openStage(stage),
            onRetry: () => _openStage(stage, retry: true),
          ),
          AppSpacing.gapH12,
        ],
        if (awaitingRetry) ...[
          AppSpacing.gapH4,
          SizedBox(
            height: 48,
            child: ElevatedButton(
              key: const Key('levelUpFinalizeBtn'),
              onPressed: widget.controller.busy
                  ? null
                  : () async {
                      final finalized =
                          await widget.controller.finalizeSession(session.id);
                      if (!context.mounted) return;
                      if (finalized == null &&
                          widget.controller.error != null) {
                        showAppFeedback(context, widget.controller.error!);
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.grey900,
                foregroundColor: AppColors.white,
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
                      'Tổng kết kết quả ngay',
                      style: AppTextStyles.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
            ),
          ),
          AppSpacing.gapH10,
        ],
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            key: const Key('levelUpAbandonBtn'),
            onPressed:
                widget.controller.busy ? null : () => _confirmAbandon(session),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error200,
              backgroundColor: AppColors.grey0,
              side: AppBorders.side(AppColors.error25),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.close_rounded, size: 17),
            label: Text(
              'Hủy phiên đánh giá',
              style: designText(
                14,
                weight: FontWeight.w600,
                color: AppColors.error200,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroStageSegment extends StatelessWidget {
  const _HeroStageSegment({required this.stage});

  final LevelUpStage stage;

  @override
  Widget build(BuildContext context) {
    final Color barColor = switch (stage.status) {
      'PASSED' => AppColors.emeraldMint280,
      'FAILED' => AppColors.error50,
      'IN_PROGRESS' => AppColors.warning50,
      _ => AppColors.white24,
    };
    final String shortName = switch (stage.skill) {
      'READING' => 'Đọc',
      'LISTENING' => 'Nghe',
      'SPEAKING' => 'Nói',
      'WRITING' => 'Viết',
      _ => stage.skill,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: AppRadius.pill,
          ),
        ),
        AppSpacing.gapH4,
        Text(
          shortName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: designText(
            11.5,
            weight: FontWeight.w600,
            color: stage.isCompleted || stage.status == 'IN_PROGRESS'
                ? AppColors.white
                : AppColors.white78,
          ),
        ),
      ],
    );
  }
}

class _OverviewSkillTile extends StatelessWidget {
  const _OverviewSkillTile({required this.skill, required this.caption});

  final String skill;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      child: Row(
        children: [
          AssessmentSkillIconBadge(
            skill: skill,
            size: 34,
            iconSize: 18,
          ),
          AppSpacing.gapW8,
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  skillDisplayTitle(skill),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    13.5,
                    weight: FontWeight.w700,
                    color: AppColors.grey900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    11,
                    color: AppColors.grey600,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HubStageCard extends StatelessWidget {
  const _HubStageCard({
    required this.stage,
    required this.busy,
    required this.isHighlighted,
    required this.onEnter,
    required this.onRetry,
  });

  final LevelUpStage stage;
  final bool busy;
  final bool isHighlighted;
  final VoidCallback onEnter;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final bool isPassed = stage.status == 'PASSED';
    final bool isFailed = stage.status == 'FAILED';
    final bool isInProgress = stage.status == 'IN_PROGRESS';
    final AssessmentSkillTone iconTone = isPassed
        ? AssessmentSkillTone.emerald
        : isFailed
        ? AssessmentSkillTone.error
        : isInProgress
        ? AssessmentSkillTone.amber
        : isHighlighted
        ? AssessmentSkillTone.emerald
        : AssessmentSkillTone.petrol;
    final Color metaIconColor = assessmentToneColors(iconTone).accent;

    final String statusLabel = isPassed
        ? 'Đạt · ${formatStageScore(stage.score)}/100'
        : isFailed
        ? 'Chưa đạt · ${formatStageScore(stage.score)}/100'
        : isInProgress
        ? 'Đang làm dở'
        : 'Chưa bắt đầu';

    final Color badgeBg = isPassed
        ? AppColors.success0
        : isFailed
        ? AppColors.error0
        : isInProgress
        ? AppColors.warning0
        : AppColors.grey50;

    final Color badgeBorder = isPassed
        ? AppColors.primary200
        : isFailed
        ? AppColors.error25
        : isInProgress
        ? AppColors.amber120
        : AppColors.grey200;

    final Color badgeFg = isPassed
        ? AppColors.success300
        : isFailed
        ? AppColors.error300
        : isInProgress
        ? AppColors.amber850
        : AppColors.grey700;

    final IconData? statusIcon = isPassed
        ? Icons.check_circle_rounded
        : isFailed
        ? Icons.error_outline_rounded
        : isInProgress
        ? Icons.timelapse_rounded
        : null;

    return AssessmentSurfaceCard(
      key: Key('levelUpStageCard_${stage.skill}'),
      borderColor: isInProgress
          ? AppColors.primary300
          : isPassed
          ? AppColors.primary200
          : isFailed
          ? AppColors.error35
          : AppColors.grey100,
      borderWidth: isInProgress ? 1.4 : 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AssessmentSkillIconBadge(
                skill: stage.skill,
                size: narrow ? 38 : 42,
                iconSize: narrow ? 19 : 21,
                tone: iconTone,
              ),
              AppSpacing.gapW12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            skillDisplayTitle(stage.skill),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              narrow ? 15.5 : 16.5,
                              color: AppColors.grey900,
                              height: 1.2,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        AppSpacing.gapW8,
                        AssessmentPillBadge(
                          label: statusLabel,
                          background: badgeBg,
                          foreground: badgeFg,
                          borderColor: badgeBorder,
                          icon: statusIcon,
                          fontSize: narrow ? 11 : 11.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      skillFormatSummary(stage.skill),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        12.5,
                        color: AppColors.grey600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapH10,
          Container(
            padding: AppSpacing.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.smRadius,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.flag_outlined,
                  size: 14,
                  color: metaIconColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Đạt ≥ ${stage.passThreshold} · Sàn ≥ ${stage.floorThreshold} · Đã dùng ${stage.attemptsUsed}/${stage.maxAttempts} lượt',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      12,
                      weight: FontWeight.w500,
                      color: AppColors.grey700,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (stage.score != null) ...[
            AppSpacing.gapH10,
            AssessmentThresholdBar(
              value: (stage.score! / 100).clamp(0.0, 1.0),
              fillColor: isPassed
                  ? AppColors.primary600
                  : stage.isBelowFloor
                  ? AppColors.error100
                  : AppColors.amber500,
              trackColor: AppColors.grey100,
              thresholdMarker: stage.passThreshold / 100,
            ),
          ],
          if (!isPassed) ...[
            AppSpacing.gapH12,
            if (isFailed && stage.canRetry)
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  key: Key('levelUpRetryBtn_${stage.skill}'),
                  onPressed: busy ? null : onRetry,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary700,
                    backgroundColor: AppColors.primary25,
                    side: AppBorders.side(AppColors.primary200),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Làm lại chặng (còn ${(stage.maxAttempts - stage.attemptsUsed).clamp(1, stage.maxAttempts)} lượt)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: designText(
                      13.5,
                      weight: FontWeight.w700,
                      color: AppColors.primary700,
                    ),
                  ),
                ),
              )
            else if (!isFailed)
              SizedBox(
                height: 44,
                child: isHighlighted
                    ? ElevatedButton(
                        key: Key('levelUpStartBtn_${stage.skill}'),
                        onPressed: busy ? null : onEnter,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.grey900,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          isInProgress ? 'Tiếp tục làm bài' : 'Bắt đầu chặng',
                          style: designText(
                            14,
                            weight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      )
                    : OutlinedButton(
                        key: Key('levelUpStartBtn_${stage.skill}'),
                        onPressed: busy ? null : onEnter,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.grey900,
                          backgroundColor: AppColors.grey5,
                          side: AppBorders.side(AppColors.grey200),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          'Bắt đầu chặng',
                          style: designText(
                            14,
                            weight: FontWeight.w600,
                            color: AppColors.grey900,
                          ),
                        ),
                      ),
              ),
          ],
        ],
      ),
    );
  }
}
