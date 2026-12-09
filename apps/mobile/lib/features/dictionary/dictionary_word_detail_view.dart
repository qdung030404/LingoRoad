part of 'dictionary_word_widgets.dart';

class DictionaryWordDetailView extends StatelessWidget {
  const DictionaryWordDetailView({
    super.key,
    required this.detail,
    required this.selectedPos,
    required this.onSelectPos,
    required this.returnToTranslate,
    required this.onBack,
    required this.speakingWord,
    required this.onSpeak,
    required this.canSave,
    required this.saving,
    required this.savedDeckName,
    required this.saveFeedback,
    required this.onSave,
    this.onAskAiWord,
  });

  final DictionaryWordDetail detail;
  final String? selectedPos;
  final ValueChanged<String> onSelectPos;
  final bool returnToTranslate;
  final VoidCallback onBack;
  final String? speakingWord;
  final Future<void> Function(String word) onSpeak;
  final bool canSave;
  final bool saving;
  final String? savedDeckName;
  final String? saveFeedback;
  final VoidCallback onSave;
  final VoidCallback? onAskAiWord;

  @override
  Widget build(BuildContext context) {
    final senses = detail.sensesForPos(selectedPos);

    return ListView(
      padding: AppSpacing.fromLTRB(
        AppSpacing.md,
        AppSpacing.s10,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.petrolInk,
              padding: AppSpacing.symmetric(horizontal: AppSpacing.s6),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(
              returnToTranslate
                  ? context.tr('dictionary.detail.backToTranslate')
                  : context.tr('dictionary.detail.backToList'),
              style: designText(
                AppTextSizes.mdSm,
                weight: FontWeight.w600,
                color: AppColors.petrolInk,
              ),
            ),
          ),
        ),
        AppSpacing.gapH6,
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.grey0,
            borderRadius: AppRadius.cardLgRadius,
            border: AppBorders.solid(AppColors.petrolBorder),
            boxShadow: AppShadows.level1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.word,
                          style: designHeading(
                            AppTextSizes.display,
                            color: AppColors.grey900,
                          ),
                        ),
                        if (detail.phonetic.isNotEmpty ||
                            (detail.lemma != null && detail.lemma!.isNotEmpty))
                          Padding(
                            padding: AppSpacing.top4,
                            child: Wrap(
                              spacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (detail.phonetic.isNotEmpty)
                                  Text(
                                    detail.phonetic,
                                    style: AppTextStyles.ipa(
                                      fontSize: AppTextSizes.lg,
                                    ),
                                  ),
                                if (detail.lemma != null &&
                                    detail.lemma!.isNotEmpty)
                                  Text(
                                    context.tr(
                                      'dictionary.word.rootWord',
                                      args: {'lemma': detail.lemma},
                                    ),
                                    style: designText(
                                      AppTextSizes.mdSm,
                                      weight: FontWeight.w600,
                                      color: AppColors.petrolInk,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('dictionary.word.listenPronunciation'),
                    onPressed: speakingWord != null
                        ? null
                        : () => unawaited(onSpeak(detail.word)),
                    icon: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppColors.petrolIconBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        speakingWord == detail.word
                            ? Icons.volume_up_rounded
                            : Icons.volume_up_outlined,
                        color: AppColors.petrolInk,
                      ),
                    ),
                  ),
                ],
              ),
              if (detail.availablePos.length >= 2) ...[
                AppSpacing.gapH12,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final pos in detail.availablePos)
                      ChoiceChip(
                        label: Text(
                          pos,
                          style: designText(
                            AppTextSizes.smPlus,
                            weight: FontWeight.w600,
                            color: pos == selectedPos
                                ? AppColors.grey0
                                : AppColors.grey800,
                          ),
                        ),
                        selected: pos == selectedPos,
                        showCheckmark: false,
                        backgroundColor: AppColors.grey25,
                        selectedColor: AppColors.petrol,
                        side: AppBorders.side(
                          pos == selectedPos
                              ? AppColors.petrol
                              : AppColors.grey200,
                        ),
                        shape: const StadiumBorder(),
                        onSelected: (_) => onSelectPos(pos),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        AppSpacing.gapH12,
        for (var i = 0; i < senses.length; i++)
          Container(
            margin: AppSpacing.bottom10,
            padding: AppSpacing.all14,
            decoration: BoxDecoration(
              color: AppColors.grey0,
              borderRadius: AppRadius.cardRadius,
              border: AppBorders.subtle,
              boxShadow: AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (senses[i].pos.isNotEmpty)
                  Container(
                    padding: AppSpacing.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2.5,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.petrolIconBg,
                      borderRadius: AppRadius.xsRadius,
                    ),
                    child: Text(
                      senses[i].pos,
                      style: designText(
                        AppTextSizes.xsLg,
                        weight: FontWeight.w700,
                        color: AppColors.petrolInk,
                      ),
                    ),
                  ),
                if (senses[i].pos.isNotEmpty) AppSpacing.gapH8,
                Text(
                  '${i + 1}. ${senses[i].definition}',
                  style: designText(
                    AppTextSizes.lg,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.45,
                  ),
                ),
                if (senses[i].exampleEn.isNotEmpty) ...[
                  AppSpacing.gapH8,
                  Container(
                    padding: AppSpacing.symmetric(
                      horizontal: AppSpacing.s10,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.petrolBg,
                      borderRadius: AppRadius.smRadius,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          senses[i].exampleEn,
                          style: designText(
                            AppTextSizes.md,
                            color: AppColors.grey900,
                            height: 1.4,
                          ),
                        ),
                        if (senses[i].exampleVi.isNotEmpty) ...[
                          AppSpacing.gapH3,
                          Text(
                            senses[i].exampleVi,
                            style: designText(
                              AppTextSizes.smPlus,
                              color: AppColors.grey700,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (detail.isWiktionaryAttribution)
          Padding(
            padding: AppSpacing.only(
              top: AppSpacing.xxs,
              bottom: AppSpacing.s12,
            ),
            child: Text(
              context.tr('dictionary.detail.wiktionaryAttribution'),
              style: designText(AppTextSizes.xsLg, color: AppColors.grey600),
            ),
          ),
        if (saveFeedback != null)
          Padding(
            padding: AppSpacing.bottom8,
            child: Text(
              saveFeedback!,
              style: designText(
                AppTextSizes.mdSm,
                weight: FontWeight.w600,
                color: AppColors.petrolInk,
              ),
            ),
          ),
        if (onAskAiWord != null) ...[
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              key: const Key('dictionaryAskAiWordButton'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary800,
                backgroundColor: AppColors.primary25,
                side: AppBorders.side(AppColors.primary300),
                shape: const StadiumBorder(),
              ),
              onPressed: onAskAiWord,
              icon: const Icon(
                Icons.auto_awesome_rounded,
                size: 17,
                color: AppColors.primary700,
              ),
              label: Text(
                context.tr('dictionary.detail.askAiWord'),
                style: designText(
                  AppTextSizes.md,
                  weight: FontWeight.w700,
                  color: AppColors.primary800,
                ),
              ),
            ),
          ),
          if (canSave) AppSpacing.gapH10,
        ],
        if (canSave)
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              key: const Key('offlineDictionarySaveWordButton'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.petrol,
                foregroundColor: AppColors.grey0,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              onPressed: saving ? null : onSave,
              icon: Icon(
                savedDeckName != null
                    ? Icons.check_rounded
                    : Icons.bookmark_add_outlined,
                size: 18,
              ),
              label: Text(
                saving
                    ? context.tr('dictionary.detail.saving')
                    : (savedDeckName != null
                          ? context.tr(
                              'dictionary.detail.savedInDeck',
                              args: {'deck': savedDeckName},
                            )
                          : context.tr('dictionary.detail.saveToDeck')),
                style: designText(
                  14.5,
                  weight: FontWeight.w700,
                  color: AppColors.grey0,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
