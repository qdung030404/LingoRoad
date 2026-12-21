import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/app_feedback.dart';
import '../../shared/assessment_ui.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import 'level_up_models.dart';
import '../learning/learning_home_navigation.dart';
import '../../core/l10n/app_localizations.dart';

class LevelUpResultPage extends StatefulWidget {
  const LevelUpResultPage({
    super.key,
    required this.session,
    this.targetCefr,
    this.onRaiseTargetCefr,
    this.onTargetCefrRaised,
  });

  final LevelUpSession session;
  final String? targetCefr;
  final Future<void> Function(String nextCefr)? onRaiseTargetCefr;
  final ValueChanged<String>? onTargetCefrRaised;

  @override
  State<LevelUpResultPage> createState() => _LevelUpResultPageState();
}

class _LevelUpResultPageState extends State<LevelUpResultPage> {
  final ScrollController _scrollController = ScrollController();
  bool _scrolled = false;
  bool _updatingTarget = false;
  late String? _effectiveTarget = widget.targetCefr;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final bool next =
        _scrollController.hasClients && _scrollController.offset > 12;
    if (next != _scrolled && mounted) {
      setState(() => _scrolled = next);
    }
  }

  bool get _canRaiseTarget {
    if (widget.session.status != 'PASSED') return false;
    final promotedRank = cefrLevelRank(widget.session.toCefr);
    final currentTargetRank = cefrLevelRank(_effectiveTarget);
    if (promotedRank < 0 || currentTargetRank < 0) return false;
    return promotedRank >= currentTargetRank &&
        nextCefrTier(widget.session.toCefr) != null &&
        widget.onRaiseTargetCefr != null;
  }

  Future<void> _raiseTargetCefr() async {
    final nextGoal = nextCefrTier(widget.session.toCefr);
    final raiseAction = widget.onRaiseTargetCefr;
    if (nextGoal == null || raiseAction == null || _updatingTarget) return;

    setState(() => _updatingTarget = true);
    try {
      await raiseAction(nextGoal);
      if (!mounted) return;
      setState(() => _effectiveTarget = nextGoal);
      widget.onTargetCefrRaised?.call(nextGoal);
      showAppFeedback(
        context,
        'Đã nâng mục tiêu học tập lên $nextGoal.',
        icon: Icons.check_circle_outline_rounded,
        success: true,
      );
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiFailure
          ? e.message
          : 'Không cập nhật được mục tiêu mới.';
      showAppFeedback(context, message);
    } finally {
      if (mounted) setState(() => _updatingTarget = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool passed = widget.session.status == 'PASSED';
    final double? avg = widget.session.overallScore;
    final String? nextGoal = nextCefrTier(widget.session.toCefr);
    final bool narrow = MediaQuery.sizeOf(context).width < 350;

    return Scaffold(
      backgroundColor: AppColors.grey25,
      body: Stack(
        children: [
          AssessmentHeroBackdrop(
            scroll: _scrollController,
            height: 520,
            tone: passed
                ? AssessmentHeroTone.emerald
                : AssessmentHeroTone.warmSlate,
          ),
          Column(
            children: [
              AssessmentHeroTopBar(
                title: 'Kết quả đánh giá nâng bậc',
                scrolled: _scrolled,
                onBack: () => Navigator.of(context).pop(true),
              ),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: AppSpacing.fromLTRB(
                    AppSpacing.horizontal(context),
                    AppSpacing.sm,
                    AppSpacing.horizontal(context),
                    24,
                  ),
                  children: [
                    // Hero summary right on the emerald / warm-slate backdrop
                    Container(
                      key: const Key('levelUpResultBanner'),
                      padding: AppSpacing.symmetric(
                        horizontal: narrow ? 8 : 12,
                        vertical: 10,
                      ),
                      child: Column(
                        children: [
                          AssessmentHeroGlassChip(
                            icon: passed
                                ? Icons.workspace_premium_rounded
                                : Icons.refresh_rounded,
                            label:
                                'Đánh giá ${widget.session.fromCefr} → ${widget.session.toCefr}',
                          ),
                          AppSpacing.gapH14,
                          AssessmentScoreRing(
                            progress: ((avg ?? 0) / 100).clamp(0.0, 1.0),
                            centerPrimary: avg != null
                                ? avg.toStringAsFixed(1)
                                : '—',
                            centerSecondary: '/ 100 điểm',
                            size: narrow ? 106 : 118,
                            strokeWidth: 11,
                            progressColor: passed
                                ? AppColors.emeraldMint280
                                : AppColors.warning50,
                            trackColor: AppColors.white24,
                            primaryColor: AppColors.white,
                            secondaryColor: AppColors.heroTextMuted,
                          ),
                          AppSpacing.gapH14,
                          Text(
                            passed
                                ? 'Chúc mừng đạt trình độ ${widget.session.toCefr}!'
                                : 'Chưa đạt yêu cầu lên ${widget.session.toCefr}',
                            textAlign: TextAlign.center,
                            style: designHeading(
                              narrow ? 21 : 24,
                              color: AppColors.white,
                              height: 1.2,
                            ).copyWith(fontWeight: FontWeight.w800),
                          ),
                          AppSpacing.gapH6,
                          Text(
                            avg != null
                                ? 'Điểm trung bình 4 kỹ năng: ${avg.toStringAsFixed(1)}/100 (yêu cầu ≥ ${widget.session.passThreshold})'
                                : 'Đã hoàn thành phiên đánh giá ${widget.session.fromCefr} → ${widget.session.toCefr}.',
                            textAlign: TextAlign.center,
                            style: designText(
                              13.5,
                              color: AppColors.heroTextMuted,
                              height: 1.4,
                            ),
                          ),
                          if (!passed &&
                              widget.session.cooldownUntil != null) ...[
                            AppSpacing.gapH12,
                            AssessmentHeroGlassChip(
                              icon: Icons.schedule_rounded,
                              label:
                                  'Thi lại từ ${formatVietnamDateTime(widget.session.cooldownUntil)} (GMT+7)',
                            ),
                          ],
                        ],
                      ),
                    ),
                    AppSpacing.gapH16,
                    AssessmentSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AssessmentSectionHeader(
                            icon: Icons.bar_chart_rounded,
                            title: 'Chi tiết từng kỹ năng',
                          ),
                          AppSpacing.gapH14,
                          for (var i = 0;
                              i < widget.session.stages.length;
                              i++) ...[
                            if (i > 0) AppSpacing.gapH10,
                            _StageScoreRow(stage: widget.session.stages[i]),
                          ],
                        ],
                      ),
                    ),
                    if (_canRaiseTarget && nextGoal != null) ...[
                      AppSpacing.gapH14,
                      AssessmentSurfaceCard(
                        borderColor: AppColors.primary200,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AssessmentSectionHeader(
                              icon: Icons.flag_rounded,
                              title: 'Cập nhật mục tiêu CEFR mới?',
                            ),
                            AppSpacing.gapH10,
                            Text(
                              'Bạn đã đạt mức ${widget.session.toCefr}. Nhấn bên dưới nếu muốn nâng mục tiêu lộ trình lên $nextGoal.',
                              style: AppTextStyles.body.copyWith(
                                fontSize: 13.5,
                                color: AppColors.grey700,
                                height: 1.45,
                              ),
                            ),
                            AppSpacing.gapH12,
                            SizedBox(
                              height: 44,
                              width: double.infinity,
                              child: OutlinedButton(
                                key: const Key('levelUpRaiseTargetBtn'),
                                onPressed:
                                    _updatingTarget ? null : _raiseTargetCefr,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary700,
                                  backgroundColor: AppColors.primary25,
                                  side: AppBorders.side(AppColors.primary200),
                                  shape: const StadiumBorder(),
                                ),
                                child: _updatingTarget
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary700,
                                        ),
                                      )
                                    : Text(
                                        'Nâng mục tiêu lên $nextGoal',
                                        style: designText(
                                          14,
                                          weight: FontWeight.w700,
                                          color: AppColors.primary700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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
                    key: const Key('levelUpResultDoneBtn'),
                    onPressed: () {
                      if (LearningHomeNavigation.hasHome(context)) {
                        LearningHomeNavigation.go(context);
                      } else {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      context.tr('learning.practice.backHome'),
                      style: AppTextStyles.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StageScoreRow extends StatelessWidget {
  const _StageScoreRow({required this.stage});

  final LevelUpStage stage;

  @override
  Widget build(BuildContext context) {
    final double? score = stage.score;
    final bool passed = stage.passed == true;
    final bool belowFloor = stage.isBelowFloor;

    final Color pillBg = passed
        ? AppColors.success0
        : belowFloor
        ? AppColors.error0
        : AppColors.warning0;
    final Color pillBorder = passed
        ? AppColors.primary200
        : belowFloor
        ? AppColors.error25
        : AppColors.amber120;
    final Color pillFg = passed
        ? AppColors.success300
        : belowFloor
        ? AppColors.error300
        : AppColors.amber850;
    final Color barColor = passed
        ? AppColors.primary600
        : belowFloor
        ? AppColors.error100
        : AppColors.amber500;

    return Container(
      padding: AppSpacing.all12,
      decoration: BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(
          belowFloor ? AppColors.error25 : AppColors.grey100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AssessmentSkillIconBadge(
                skill: stage.skill,
                size: 36,
                iconSize: 18,
                tone: passed
                    ? AssessmentSkillTone.emerald
                    : belowFloor
                    ? AssessmentSkillTone.error
                    : AssessmentSkillTone.amber,
              ),
              AppSpacing.gapW10,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skillDisplayTitle(stage.skill),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 14.5),
                    ),
                    Text(
                      'Đạt ≥ ${stage.passThreshold} · Sàn ≥ ${stage.floorThreshold}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(11.5, color: AppColors.grey600),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapW8,
              AssessmentPillBadge(
                label: score != null ? '${formatStageScore(score)}/100' : '—',
                background: pillBg,
                foreground: pillFg,
                borderColor: pillBorder,
                fontSize: 12.5,
              ),
            ],
          ),
          if (score != null) ...[
            AppSpacing.gapH8,
            AssessmentThresholdBar(
              value: (score / 100).clamp(0.0, 1.0),
              fillColor: barColor,
              trackColor: AppColors.grey100,
              height: 6,
              thresholdMarker: stage.passThreshold / 100,
            ),
          ],
          if (belowFloor) ...[
            AppSpacing.gapH6,
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: AppColors.error200,
                ),
                const SizedBox(width: 4),
                Text(
                  'Dưới điểm sàn (${stage.floorThreshold})',
                  style: designText(
                    11.5,
                    weight: FontWeight.w600,
                    color: AppColors.error200,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
