import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/figma_widgets.dart';
import 'assessment_details.dart';

class AssessmentCircleHeading extends StatelessWidget {
  const AssessmentCircleHeading({
    super.key,
    required this.title,
    required this.value,
    required this.circleKey,
  });
  final String title;
  final dynamic value;
  final String circleKey;

  @override
  Widget build(BuildContext context) {
    final score = assessmentScore(value);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: designHeading(22)),
        AppSpacing.gapH6,
        Text(
          context.tr('speaking.assessment.circleScoreSubtitle'),
          style: designText(12, color: AppColors.grey800, height: 1.5),
        ),
      ],
    );
    final circle = Semantics(
      label: context.tr(
        'speaking.assessment.circleSemantic',
        args: <String, Object?>{
          'title': title,
          'score':
              score?.toStringAsFixed(1) ??
              context.tr('speaking.assessment.noScoreYet'),
        },
      ),
      child: SizedBox(
        key: ValueKey(circleKey),
        width: 104,
        height: 104,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: score == null ? 0 : score / 100,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                color: scoreColor(score),
                backgroundColor: AppColors.grey50,
              ),
            ),
            Padding(
              padding: AppSpacing.all14,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      score?.toStringAsFixed(1) ?? '—',
                      style: designHeading(30, color: scoreColor(score)),
                    ),
                    AppSpacing.gapH2,
                    Text(
                      '/ 100',
                      style: designText(12, color: AppColors.grey800),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return MediaQuery.textScalerOf(context).scale(14) > 21
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, AppSpacing.gapH16, circle],
          )
        : Row(
            children: [
              Expanded(child: heading),
              AppSpacing.gapW16,
              circle,
            ],
          );
  }
}
