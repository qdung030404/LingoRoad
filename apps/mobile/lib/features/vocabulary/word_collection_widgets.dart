import 'package:flutter/material.dart';

import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import '../../shared/learning_media_image.dart';
import '../../shared/soft_botanical_header.dart' show BotanicalPressScale;

class WordCollectionHeader extends StatelessWidget {
  const WordCollectionHeader({
    super.key,
    required this.addKey,
    required this.onAdd,
    this.onHistory,
  });

  final Key addKey;
  final VoidCallback? onAdd;
  final VoidCallback? onHistory;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 350;
    final ButtonStyle actionStyle = IconButton.styleFrom(
      minimumSize: const Size.square(44),
      fixedSize: const Size.square(44),
      backgroundColor: AppColors.surfaceLight,
      foregroundColor: AppColors.grey900,
      side: AppBorders.outlineSide,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'Từ của tôi',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: designHeading(
                narrow ? 28 : 30,
                color: AppColors.primary900,
                height: 1.14,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        if (onHistory != null)
          BotanicalPressScale(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x0D183A23),
                    offset: Offset(0, 2),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: IconButton.outlined(
                key: const Key('vocabularyHistory'),
                tooltip: 'Lịch sử ôn từ',
                onPressed: onHistory,
                style: actionStyle,
                icon: const Icon(Icons.history_rounded, size: 21),
              ),
            ),
          ),
        BotanicalPressScale(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0D183A23),
                  offset: Offset(0, 2),
                  blurRadius: 6,
                ),
              ],
            ),
            child: IconButton.outlined(
              key: addKey,
              tooltip: 'Tạo bộ từ',
              onPressed: onAdd,
              style: actionStyle,
              icon: const Icon(Icons.add_rounded, size: 22),
            ),
          ),
        ),
      ],
    );
  }
}

class WordCollectionSearch extends StatelessWidget {
  const WordCollectionSearch({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.onChanged,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: AppRadius.pill,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.pill,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x0D183A23),
            offset: Offset(0, 3),
            blurRadius: 12,
          ),
        ],
      ),
      child: TextField(
        key: fieldKey,
        controller: controller,
        textInputAction: TextInputAction.search,
        style: designText(14.5),
        decoration: InputDecoration(
          hintText: 'Tìm bộ từ, từ đã lưu hoặc tra từ điển',
          hintStyle: designText(14, color: AppColors.grey700),
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 6),
            child: Icon(
              Icons.search_rounded,
              color: AppColors.primary600,
              size: 20,
            ),
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    icon: const Icon(Icons.close_rounded, size: 19),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
          ),
          filled: true,
          fillColor: AppColors.surfaceLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
          enabledBorder: border.copyWith(
            borderSide: const BorderSide(color: Color(0x33418A54)),
          ),
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(
              color: AppColors.primary600,
              width: 1.5,
            ),
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class WordCollectionTile extends StatelessWidget {
  const WordCollectionTile({
    super.key,
    required this.name,
    required this.total,
    required this.remembered,
    required this.due,
    required this.onTap,
    this.cover,
    this.inProgress = false,
  });

  final String name;
  final int total;
  final int remembered;
  final int due;
  final VoidCallback onTap;
  final String? cover;
  final bool inProgress;

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? (remembered / total).clamp(0.0, 1.0) : 0.0;
    final hasDue = due > 0;
    return Material(
      color: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: inProgress ? AppBorders.primaryLightSide : AppBorders.outlineSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.all14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 12,
                children: [
                  LearningMediaImage(
                    imageUrl: cover,
                    width: 58,
                    height: 54,
                    cacheWidth: 192,
                    borderRadius: AppRadius.tagRadius,
                    fallbackIcon: Icons.style_outlined,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          name,
                          style: designText(
                            AppTextSizes.title,
                            weight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              total == 0 ? 'Chưa có từ' : '$total từ',
                              style: designText(
                                AppTextSizes.mdSm,
                                color: AppColors.grey700,
                              ),
                            ),
                            if (inProgress)
                              Text(
                                'Tiếp tục học',
                                style: designText(
                                  AppTextSizes.mdSm,
                                  color: AppColors.primary800,
                                  weight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary700,
                    size: 24,
                  ),
                ],
              ),
              if (total > 0) ...[
                AppSpacing.gapH12,
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    borderRadius: AppRadius.pill,
                    backgroundColor: AppColors.grey50,
                    color: AppColors.primary500,
                  ),
                ),
                AppSpacing.gapH8,
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Đã nhớ $remembered/$total',
                      style: designText(
                        AppTextSizes.mdSm,
                        color: AppColors.primary800,
                        weight: FontWeight.w600,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: hasDue
                            ? AppColors.warning0
                            : AppColors.primary25,
                        borderRadius: AppRadius.pill,
                      ),
                      child: Padding(
                        padding: AppSpacing.chipMdPadding,
                        child: Text(
                          hasDue ? '$due cần ôn' : 'Đã ôn xong',
                          style: designText(
                            AppTextSizes.mdSm,
                            color: hasDue
                                ? AppColors.amber920
                                : AppColors.primary800,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class WordCollectionEmpty extends StatelessWidget {
  const WordCollectionEmpty({super.key, required this.searching});

  final bool searching;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.symmetric(
      horizontal: AppSpacing.s20,
      vertical: AppSpacing.xl,
    ),
    child: Column(
      spacing: 6,
      children: [
        Icon(
          searching ? Icons.search_off_rounded : Icons.style_outlined,
          color: AppColors.primary700,
          size: 32,
        ),
        Text(
          searching ? 'Không tìm thấy kết quả' : 'Chưa có bộ từ',
          textAlign: TextAlign.center,
          style: designText(17, weight: FontWeight.w700),
        ),
        Text(
          searching
              ? 'Thử tìm theo tên bộ từ, từ tiếng Anh hoặc nghĩa tiếng Việt.'
              : 'Tạo bộ từ bằng nút + để bắt đầu.',
          textAlign: TextAlign.center,
          style: designText(AppTextSizes.base, color: AppColors.grey700),
        ),
      ],
    ),
  );
}
