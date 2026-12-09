import 'package:flutter/material.dart';
import 'package:mobile/core/l10n/app_localizations.dart';
import 'package:mobile/core/theme/app_borders.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_radius.dart';
import 'package:mobile/core/theme/app_spacing.dart';
import 'package:mobile/core/theme/app_typography.dart';
import 'package:mobile/shared/figma_widgets.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/vocabulary/vocabulary_models.dart';

String _ratingLabel(BuildContext context, String rating) {
  switch (rating) {
    case 'EASY':
      return context.tr('vocabulary.review.ratingEasy');
    case 'MEDIUM':
      return context.tr('vocabulary.review.ratingMedium');
    case 'HARD':
      return context.tr('vocabulary.review.ratingHard');
    default:
      return rating;
  }
}

Future<void> showVocabularyReviewDetailsSheet(
  BuildContext context,
  VocabularyReviewAttempt attempt,
) async {
  final items = attempt.items.where((i) => i.state != 'PENDING').toList();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.grey0,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.bottomSheetRadius,
    ),
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: AppSpacing.symmetric(
                horizontal: AppSpacing.horizontal(context),
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        learningHeading(
                          context.tr('vocabulary.review.detailsTitle'),
                          size: 22,
                        ),
                        AppSpacing.gapXs,
                        Text(
                          context.tr(
                            'vocabulary.review.processedCount',
                            args: <String, Object?>{
                              'done': items.length,
                              'total': attempt.items.length,
                            },
                          ),
                          style: designText(
                            AppTextSizes.base,
                            color: AppColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('vocabulary.review.closeDetailsTooltip'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.borderLight),
            Expanded(
              child: items.isEmpty
                  ? Padding(
                      padding: AppSpacing.all(AppSpacing.xl),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.history_outlined,
                              size: 48,
                              color: AppColors.grey400,
                            ),
                            AppSpacing.gapMd,
                            Text(
                              context.tr('vocabulary.review.noCompletedWords'),
                              textAlign: TextAlign.center,
                              style: designText(
                                AppTextSizes.base,
                                color: AppColors.grey600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: AppSpacing.symmetric(
                        horizontal: AppSpacing.horizontal(context),
                        vertical: AppSpacing.md,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Container(
                          margin: AppSpacing.bottom16,
                          padding: AppSpacing.allMd,
                          decoration: const BoxDecoration(
                            color: AppColors.grey0,
                            borderRadius: AppRadius.cardRadius,
                            border: AppBorders.outline,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.word.english,
                                      style: designHeading(AppTextSizes.title),
                                    ),
                                  ),
                                  Container(
                                    padding: AppSpacing.chipSmPadding,
                                    decoration: BoxDecoration(
                                      color: item.state == 'REVIEWED'
                                          ? AppColors.success0
                                          : AppColors.grey50,
                                      borderRadius: AppRadius.cardSm,
                                    ),
                                    child: Text(
                                      item.state == 'REVIEWED'
                                          ? context.tr(
                                              'vocabulary.review.stateReviewed',
                                            )
                                          : context.tr(
                                              'vocabulary.review.stateSkipped',
                                            ),
                                      style: designText(
                                        AppTextSizes.sm,
                                        weight: FontWeight.w600,
                                        color: item.state == 'REVIEWED'
                                            ? AppColors.success200
                                            : AppColors.grey700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              AppSpacing.gapXs,
                              Text(
                                item.word.meaning,
                                style: designText(
                                  AppTextSizes.base,
                                  color: AppColors.grey800,
                                ),
                              ),
                              if (item.rating != null) ...[
                                AppSpacing.gapH8,
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.speed_rounded,
                                      size: 14,
                                      color: AppColors.grey500,
                                    ),
                                    AppSpacing.gapW4,
                                    Text(
                                      context.tr(
                                        'vocabulary.review.ratingLabel',
                                        args: <String, Object?>{
                                          'rating': _ratingLabel(
                                            context,
                                            item.rating!,
                                          ),
                                        },
                                      ),
                                      style: designText(
                                        AppTextSizes.sm,
                                        color: AppColors.grey600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}
