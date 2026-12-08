part of 'vocabulary_word_edit_dialog.dart';

extension _VocabularyWordEditSections on _VocabularyWordEditDialogState {
  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: AppSpacing.bottom6,
      child: Text(
        label,
        style: AppTextStyles.custom(
          fontFamilyName: null,
          fallback: null,
          size: AppTextSizes.mdSm,
          weight: FontWeight.w500,
          color: AppColors.grey800,
        ),
      ),
    );
  }

  Widget _buildSuggestionsList() {
    return Container(
      margin: AppSpacing.top4,
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.outline,
        boxShadow: AppShadows.modalSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in _suggestions)
            InkWell(
              onTap: () => _selectSuggestion(item['word'] ?? ''),
              child: Padding(
                padding: AppSpacing.tileCompactPadding,
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 16, color: AppColors.grey500),
                    AppSpacing.gapW8,
                    Expanded(
                      child: Text(
                        item['word'] ?? '',
                        style: AppTextStyles.custom(
                          fontFamilyName: null,
                          fallback: null,
                          size: AppTextSizes.base,
                          weight: FontWeight.w500,
                          color: AppColors.grey900,
                        ),
                      ),
                    ),
                    if (item['pos'] != null && item['pos']!.isNotEmpty)
                      Container(
                        padding: AppSpacing.pillXsPadding,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.xsRadius,
                          border: AppBorders.primarySoft,
                        ),
                        child: Text(
                          item['pos']!,
                          style: AppTextStyles.custom(
                            fontFamilyName: null,
                            fallback: null,
                            size: AppTextSizes.sm,
                            weight: FontWeight.w500,
                            color: AppColors.primary700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
