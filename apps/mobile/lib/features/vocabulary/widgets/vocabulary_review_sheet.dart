import 'package:flutter/material.dart';
import 'package:mobile/core/theme/app_borders.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_radius.dart';
import 'package:mobile/core/theme/app_spacing.dart';
import 'package:mobile/core/theme/app_typography.dart';
import 'package:mobile/shared/figma_widgets.dart';
import 'package:mobile/features/learning/learning_widgets.dart';
import 'package:mobile/features/vocabulary/vocabulary_models.dart';

String _ratingLabel(String rating) {
  switch (rating) {
    case 'EASY':
      return 'Dễ';
    case 'MEDIUM':
      return 'Trung bình';
    case 'HARD':
      return 'Khó';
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
                        learningHeading('Chi tiết lượt ôn', size: 22),
                        AppSpacing.gapXs,
                        Text(
                          'Đã xử lý ${items.length}/${attempt.items.length} từ trong bộ',
                          style: designText(
                            AppTextSizes.base,
                            color: AppColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng chi tiết lượt ôn',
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
                              'Chưa có từ nào được hoàn thành trong lượt này.',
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
                                          ? 'Đã ôn'
                                          : 'Bỏ qua',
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
                                      'Đánh giá: ${_ratingLabel(item.rating!)}',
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
