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
import 'level_up_models.dart';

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
  bool _updatingTarget = false;
  late String? _effectiveTarget = widget.targetCefr;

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
        context.tr(
          'level_up.result.targetUpdated',
          args: <String, Object?>{'cefr': nextGoal},
        ),
        icon: Icons.check_circle_outline_rounded,
        success: true,
      );
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiFailure
          ? e.message
          : context.tr('level_up.result.targetUpdateFailed');
      showAppFeedback(context, message);
    } finally {
      if (mounted) setState(() => _updatingTarget = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final passed = widget.session.status == 'PASSED';
    final avg = widget.session.overallScore;
    final nextGoal = nextCefrTier(widget.session.toCefr);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceLight,
        surfaceTintColor: AppColors.surfaceLight,
        elevation: 0,
        title: Text(
          context.tr('level_up.result.title'),
          style: AppTextStyles.heading2,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenHorizontal(context).add(AppSpacing.vertical16),
          children: [
            Container(
              key: const Key('levelUpResultBanner'),
              width: double.infinity,
              padding: AppSpacing.allLg,
              decoration: BoxDecoration(
                color: passed ? AppColors.primary25 : AppColors.error0,
                borderRadius: AppRadius.cardRadius,
                border: AppBorders.solid(
                  passed ? AppColors.primary300 : AppColors.error50,
                ),
                boxShadow: AppShadows.level1,
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: passed ? AppColors.primary700 : AppColors.error200,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      passed
                          ? Icons.workspace_premium_rounded
                          : Icons.refresh_rounded,
                      color: AppColors.grey0,
                      size: 32,
                    ),
                  ),
                  AppSpacing.gapMd,
                  Text(
                    passed
                        ? context.tr(
                            'level_up.result.passedHeadline',
                            args: <String, Object?>{'cefr': widget.session.toCefr},
                          )
                        : context.tr(
                            'level_up.result.failedHeadline',
                            args: <String, Object?>{'cefr': widget.session.toCefr},
                          ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.heading1.copyWith(
                      color: AppColors.grey900,
                    ),
                  ),
                  AppSpacing.gapSm,
                  Text(
                    avg != null
                        ? context.tr(
                            'level_up.result.averageScore',
                            args: <String, Object?>{
                              'score': avg.toStringAsFixed(1),
                              'pass': widget.session.passThreshold,
                            },
                          )
                        : context.tr(
                            'level_up.result.completedSummary',
                            args: <String, Object?>{
                              'from': widget.session.fromCefr,
                              'to': widget.session.toCefr,
                            },
                          ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.grey800,
                    ),
                  ),
                  if (!passed && widget.session.cooldownUntil != null) ...[
                    AppSpacing.gapSm,
                    Container(
                      padding: AppSpacing.allSm,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: AppRadius.cardSm,
                        border: AppBorders.hairline(),
                      ),
                      child: Text(
                        context.tr(
                          'level_up.result.retryFrom',
                          args: <String, Object?>{
                            'until': formatVietnamDateTime(
                              widget.session.cooldownUntil,
                            ),
                          },
                        ),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.error300,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AppSpacing.gapMd,
            Text(
              context.tr('level_up.result.skillBreakdownTitle'),
              style: AppTextStyles.heading2,
            ),
            AppSpacing.gapSm,
            for (final stage in widget.session.stages) ...[
              _StageScoreRow(stage: stage),
              AppSpacing.gapSm,
            ],
            if (_canRaiseTarget && nextGoal != null) ...[
              AppSpacing.gapSm,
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
                      context.tr('level_up.result.raiseTargetTitle'),
                      style: AppTextStyles.bodyStrong,
                    ),
                    AppSpacing.gapXs,
                    Text(
                      context.tr(
                        'level_up.result.raiseTargetBody',
                        args: <String, Object?>{
                          'current': widget.session.toCefr,
                          'next': nextGoal,
                        },
                      ),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.grey700,
                      ),
                    ),
                    AppSpacing.gapMd,
                    CustomAppButton(
                      key: const Key('levelUpRaiseTargetBtn'),
                      text: context.tr(
                        'level_up.result.raiseTargetButton',
                        args: <String, Object?>{'next': nextGoal},
                      ),
                      isSecondary: true,
                      isLoading: _updatingTarget,
                      onPressed: _raiseTargetCefr,
                    ),
                  ],
                ),
              ),
            ],
            AppSpacing.gapMd,
            CustomAppButton(
              key: const Key('levelUpResultDoneBtn'),
              text: context.tr('level_up.result.backHome'),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageScoreRow extends StatelessWidget {
  const _StageScoreRow({required this.stage});

  final LevelUpStage stage;

  @override
  Widget build(BuildContext context) {
    final score = stage.score;
    final passed = stage.passed == true;
    final belowFloor = stage.isBelowFloor;

    return Container(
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
                  skillDisplayTitle(stage.skill),
                  style: AppTextStyles.bodyStrong,
                ),
                AppSpacing.gapXs,
                Text(
                  context.tr(
                    'level_up.result.stageThresholds',
                    args: <String, Object?>{
                      'pass': stage.passThreshold,
                      'floor': stage.floorThreshold,
                    },
                  ),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.grey700,
                  ),
                ),
                if (belowFloor) ...[
                  AppSpacing.gapXs,
                  Text(
                    context.tr(
                      'level_up.result.belowFloor',
                      args: <String, Object?>{'floor': stage.floorThreshold},
                    ),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.error200,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          AppSpacing.gapSm,
          Container(
            padding: AppSpacing.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: passed
                  ? AppColors.success0
                  : belowFloor
                  ? AppColors.error0
                  : AppColors.warning0,
              borderRadius: AppRadius.tagRadius,
            ),
            child: Text(
              score != null ? '${formatStageScore(score)}/100' : '—',
              style: AppTextStyles.bodyStrong.copyWith(
                color: passed
                    ? AppColors.success300
                    : belowFloor
                    ? AppColors.error300
                    : AppColors.warning300,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
