import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';

class SpeakingContentFeedback extends StatelessWidget {
  const SpeakingContentFeedback({
    super.key,
    required this.strengths,
    required this.improvements,
  });
  final List<String> strengths;
  final List<Json> improvements;

  @override
  Widget build(BuildContext context) => LookupScope(
    defaultSource: 'speaking',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (strengths.isNotEmpty)
          _FeedbackSection(
            id: 'strengths',
            title: context.tr('speaking.contentFeedback.strengths'),
            count: strengths.length,
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.primary700,
            background: AppColors.primary25,
            children: [
              for (var index = 0; index < strengths.length; index++)
                Padding(
                  padding: AppSpacing.only(top: index == 0 ? 0 : AppSpacing.s10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: AppSpacing.top2,
                        child: Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.primary700,
                        ),
                      ),
                      AppSpacing.gapW8,
                      Expanded(
                        child: ContextualLookupText.plain(
                          strengths[index],
                          style: designText(14, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (strengths.isNotEmpty && improvements.isNotEmpty)
          AppSpacing.gapH12,
        if (improvements.isNotEmpty)
          _FeedbackSection(
            id: 'improvements',
            title: context.tr('speaking.contentFeedback.improvements'),
            count: improvements.length,
            icon: Icons.lightbulb_outline_rounded,
            color: AppColors.warning300,
            background: AppColors.grey25,
            children: [
              for (var index = 0; index < improvements.length; index++) ...[
                if (index > 0)
                  const Padding(
                    padding: AppSpacing.vertical16,
                    child: Divider(height: 1, color: AppColors.grey100),
                  ),
                Text(
                  context.tr(
                    'speaking.contentFeedback.suggestionIndex',
                    args: <String, Object?>{
                      'index': (index + 1).toString().padLeft(2, '0'),
                    },
                  ),
                  style: designText(
                    12,
                    color: AppColors.grey800,
                    weight: FontWeight.w600,
                  ),
                ),
                AppSpacing.gapH8,
                Text(
                  context.tr('speaking.contentFeedback.youSaid'),
                  style: designText(12, color: AppColors.grey800),
                ),
                AppSpacing.gapH4,
                ContextualLookupText.plain(
                  improvements[index]['quote']?.toString() ?? '',
                  style: designText(15, weight: FontWeight.w600, height: 1.5),
                ),
                AppSpacing.gapH8,
                ContextualLookupText.plain(
                  improvements[index]['explanationVi']?.toString() ?? '',
                  style: designText(14, color: AppColors.grey800, height: 1.5),
                ),
                AppSpacing.gapH12,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all12,
                  decoration: const BoxDecoration(
                    color: AppColors.primary25,
                    borderRadius: AppRadius.tagRadius,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'speaking.contentFeedback.suggestedExpression',
                        ),
                        style: designText(
                          12,
                          color: AppColors.primary700,
                          weight: FontWeight.w600,
                        ),
                      ),
                      AppSpacing.gapH4,
                      ContextualLookupText.plain(
                        improvements[index]['suggestion']?.toString() ?? '',
                        style: designText(15, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
      ],
    ),
  );
}

class _FeedbackSection extends StatelessWidget {
  const _FeedbackSection({
    required this.id,
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.background,
    required this.children,
  });
  final String id;
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final Color background;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(
      borderRadius: AppRadius.cardSm,
      side: AppBorders.none,
    );
    return Material(
      color: background,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: ValueKey('content-feedback-$id'),
        shape: shape,
        collapsedShape: shape,
        backgroundColor: background,
        collapsedBackgroundColor: background,
        iconColor: color,
        collapsedIconColor: AppColors.grey800,
        tilePadding: AppSpacing.horizontal12,
        childrenPadding: AppSpacing.fromLTRB(
          AppSpacing.s12,
          0,
          AppSpacing.s12,
          AppSpacing.md,
        ),
        minTileHeight: 56,
        leading: Icon(icon, color: color, size: 22),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: designText(15, weight: FontWeight.w600, height: 1.4),
              ),
            ),
            AppSpacing.gapW8,
            Container(
              padding: AppSpacing.symmetric(
                horizontal: AppSpacing.s7,
                vertical: AppSpacing.s3,
              ),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: AppRadius.xsRadius,
              ),
              child: Text(
                '$count',
                style: designText(11, weight: FontWeight.w600, color: color),
              ),
            ),
          ],
        ),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ],
      ),
    );
  }
}
