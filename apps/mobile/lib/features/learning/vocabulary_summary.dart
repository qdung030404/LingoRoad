import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'word_library.dart';

class VocabularySummary extends StatelessWidget {
  const VocabularySummary({
    super.key,
    this.library,
    this.totalWords,
    this.rememberedWords,
    this.realData = false,
    required this.onReview,
    required this.onWords,
    this.decks,
  });

  final WordLibrary? library;
  final int? totalWords, rememberedWords;
  final bool realData;
  final VoidCallback onReview, onWords;
  final Widget? decks;

  @override
  Widget build(BuildContext context) {
    final total = totalWords ?? library?.totalWords ?? 0;
    final remembered = (rememberedWords ?? library?.rememberedWords ?? 0).clamp(
      0,
      total,
    );
    final due = math.max(0, total - remembered);
    final totalLabel = realData
        ? context.tr('learning.vocab.totalWords')
        : context.tr('learning.vocab.studied');
    final subtitle = total == 0
        ? context.tr('learning.vocab.saveToReview')
        : (due > 0
              ? context.tr('learning.vocab.dueCount', args: {'count': due})
              : context.tr('learning.vocab.allRemembered'));

    return Container(
      key: const Key('homeVocabularySummary'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: AppBorders.subtle,
        borderRadius: AppRadius.cardRadius,
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.fromLTRB(16, 18, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: AppRadius.tagRadius,
                    onTap: onWords,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('learning.vocab.myWords'),
                          style: designHeading(24),
                        ),
                        AppSpacing.gapH4,
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            14,
                            color: AppColors.grey700,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.gapW12,
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 164),
                  child: _buildReviewAction(context, total: total, due: due),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.fromLTRB(16, 0, 16, decks == null ? 16 : 6),
            child: Semantics(
              label: context.tr(
                'learning.vocab.summarySemantics',
                args: {
                  'totalLabel': totalLabel,
                  'total': total,
                  'remembered': remembered,
                  'due': due,
                },
              ),
              child: Container(
                padding: AppSpacing.fromLTRB(14, 18, 14, 14),
                decoration: BoxDecoration(
                  color: AppColors.slate25,
                  borderRadius: AppRadius.cardLgRadius,
                  border: AppBorders.solid(AppColors.slate85),
                ),
                child: Column(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 256),
                        child: AspectRatio(
                          aspectRatio: 1.98,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Positioned.fill(
                                child: ExcludeSemantics(
                                  child: CustomPaint(
                                    painter: _VocabularySemiCircleGauge(
                                      total == 0 ? 0 : remembered / total,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 32,
                                right: 32,
                                bottom: 4,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        totalLabel,
                                        style: designText(
                                          14,
                                          weight: FontWeight.w600,
                                          color: AppColors.grey700,
                                        ),
                                      ),
                                      AppSpacing.gapH3,
                                      Text(
                                        '$total',
                                        key: const Key('homeTotalWords'),
                                        style: designHeading(34, height: 1.0)
                                            .copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AppSpacing.gapH16,
                    Container(
                      padding: AppSpacing.symmetric(horizontal: 10, vertical: 13),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: AppRadius.sheetSmRadius,
                        border: AppBorders.solid(AppColors.slate100),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildMinimalStatColumn(
                                label: context.tr('learning.vocab.remembered'),
                                count: remembered,
                                countKey: 'homeRememberedWords',
                                dotColor: AppColors.emeraldActive,
                              ),
                            ),
                            Container(
                              width: 1,
                              margin: AppSpacing.symmetric(vertical: 2),
                              color: AppColors.slate90,
                            ),
                            Expanded(
                              child: _buildMinimalStatColumn(
                                label: context.tr('learning.vocab.due'),
                                count: due,
                                countKey: 'homeDueWords',
                                dotColor: AppColors.slate175,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ?decks,
        ],
      ),
    );
  }

  Widget _buildReviewAction(
    BuildContext context, {
    required int total,
    required int due,
  }) {
    if (total == 0) {
      return OutlinedButton(
        key: const Key('homeReviewWords'),
        onPressed: null,
        style: OutlinedButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(0, 42),
          backgroundColor: AppColors.grey50,
          padding: AppSpacing.screenPadding,
          side: AppBorders.outlineSide,
          shape: const StadiumBorder(),
        ),
        child: Text(
          context.tr('learning.vocab.reviewAction'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: designText(
            14,
            weight: FontWeight.w700,
            color: AppColors.grey400,
          ),
        ),
      );
    }

    if (due > 0) {
      return FilledButton(
        key: const Key('homeReviewWords'),
        onPressed: onReview,
        style: FilledButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(0, 42),
          backgroundColor: AppColors.primary700,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: AppSpacing.screenPadding,
          shape: const StadiumBorder(),
        ),
        child: Text(
          context.tr('learning.vocab.reviewActionArrow'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: designText(
            14,
            weight: FontWeight.w700,
            color: AppColors.white,
          ),
        ),
      );
    }

    return OutlinedButton(
      key: const Key('homeReviewWords'),
      onPressed: onReview,
      style: OutlinedButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size(0, 42),
        backgroundColor: AppColors.mint90,
        foregroundColor: AppColors.primary700,
        padding: AppSpacing.screenPadding,
        side: AppBorders.side(AppColors.mint235),
        shape: const StadiumBorder(),
      ),
      child: Text(
        context.tr('learning.vocab.reviewAgainAction'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: designText(
          14,
          weight: FontWeight.w700,
          color: AppColors.primary700,
        ),
      ),
    );
  }

  Widget _buildMinimalStatColumn({
    required String label,
    required int count,
    required String countKey,
    required Color dotColor,
  }) {
    return Padding(
      padding: AppSpacing.horizontalSm,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8.5,
                height: 8.5,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              AppSpacing.gapW7,
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    14,
                    weight: FontWeight.w600,
                    color: AppColors.slate500,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.gapH6,
          Text(
            '$count',
            key: Key(countKey),
            style: designHeading(24, height: 1.05, color: AppColors.grey900)
                .copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}

class _VocabularySemiCircleGauge extends CustomPainter {
  const _VocabularySemiCircleGauge(this.fraction);
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = (size.width * 0.105).clamp(18.0, 25.0);
    final radius = math.min(
      (size.width - strokeWidth) / 2,
      size.height - strokeWidth,
    );
    if (radius <= 0) return;

    final center = Offset(size.width / 2, size.height - strokeWidth / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..color = AppColors.mint150;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    final clamped = fraction.clamp(0.0, 1.0);
    if (clamped > 0) {
      final activePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth
        ..color = AppColors.emeraldActive;
      canvas.drawArc(rect, math.pi, math.pi * clamped, false, activePaint);
    }
  }

  @override
  bool shouldRebuildSemantics(_VocabularySemiCircleGauge oldDelegate) => false;

  @override
  bool shouldRepaint(_VocabularySemiCircleGauge old) =>
      old.fraction != fraction;
}
