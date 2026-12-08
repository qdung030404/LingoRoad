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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: DictionaryPalette.petrolInk,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(
              returnToTranslate
                  ? 'Quay lại bản dịch câu'
                  : 'Quay lại danh sách',
              style: designText(
                13,
                weight: FontWeight.w600,
                color: DictionaryPalette.petrolInk,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.grey0,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DictionaryPalette.petrolBorder),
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
                          style: designHeading(24, color: AppColors.grey900),
                        ),
                        if (detail.phonetic.isNotEmpty ||
                            (detail.lemma != null && detail.lemma!.isNotEmpty))
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              spacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (detail.phonetic.isNotEmpty)
                                  Text(
                                    detail.phonetic,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 15,
                                      color: AppColors.grey600,
                                    ),
                                  ),
                                if (detail.lemma != null &&
                                    detail.lemma!.isNotEmpty)
                                  Text(
                                    'Từ gốc: ${detail.lemma}',
                                    style: designText(
                                      13,
                                      weight: FontWeight.w600,
                                      color: DictionaryPalette.petrolInk,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Nghe phát âm',
                    onPressed: speakingWord != null
                        ? null
                        : () => unawaited(onSpeak(detail.word)),
                    icon: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: DictionaryPalette.petrolIconBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        speakingWord == detail.word
                            ? Icons.volume_up_rounded
                            : Icons.volume_up_outlined,
                        color: DictionaryPalette.petrolInk,
                      ),
                    ),
                  ),
                ],
              ),
              if (detail.availablePos.length >= 2) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final pos in detail.availablePos)
                      ChoiceChip(
                        label: Text(
                          pos,
                          style: designText(
                            12.5,
                            weight: FontWeight.w600,
                            color: pos == selectedPos
                                ? AppColors.grey0
                                : AppColors.grey800,
                          ),
                        ),
                        selected: pos == selectedPos,
                        showCheckmark: false,
                        backgroundColor: AppColors.grey25,
                        selectedColor: DictionaryPalette.petrol,
                        side: BorderSide(
                          color: pos == selectedPos
                              ? DictionaryPalette.petrol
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
        const SizedBox(height: 12),
        for (var i = 0; i < senses.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.grey0,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey100),
              boxShadow: AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (senses[i].pos.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: DictionaryPalette.petrolIconBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      senses[i].pos,
                      style: designText(
                        11.5,
                        weight: FontWeight.w700,
                        color: DictionaryPalette.petrolInk,
                      ),
                    ),
                  ),
                if (senses[i].pos.isNotEmpty) const SizedBox(height: 8),
                Text(
                  '${i + 1}. ${senses[i].definition}',
                  style: designText(
                    15,
                    weight: FontWeight.w600,
                    color: AppColors.grey900,
                    height: 1.45,
                  ),
                ),
                if (senses[i].exampleEn.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    decoration: BoxDecoration(
                      color: DictionaryPalette.petrolBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          senses[i].exampleEn,
                          style: designText(
                            13.5,
                            color: AppColors.grey900,
                            height: 1.4,
                          ),
                        ),
                        if (senses[i].exampleVi.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            senses[i].exampleVi,
                            style: designText(
                              12.5,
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
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Text(
              'Nguồn: Wiktionary · CC BY-SA 4.0',
              style: designText(11.5, color: AppColors.grey600),
            ),
          ),
        if (saveFeedback != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              saveFeedback!,
              style: designText(
                13,
                weight: FontWeight.w600,
                color: DictionaryPalette.petrolInk,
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
                side: const BorderSide(color: AppColors.primary300),
                shape: const StadiumBorder(),
              ),
              onPressed: onAskAiWord,
              icon: const Icon(
                Icons.auto_awesome_rounded,
                size: 17,
                color: AppColors.primary700,
              ),
              label: Text(
                'Hỏi AI cách dùng & từ đồng nghĩa',
                style: designText(
                  13.5,
                  weight: FontWeight.w700,
                  color: AppColors.primary800,
                ),
              ),
            ),
          ),
          if (canSave) const SizedBox(height: 10),
        ],
        if (canSave)
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              key: const Key('offlineDictionarySaveWordButton'),
              style: ElevatedButton.styleFrom(
                backgroundColor: DictionaryPalette.petrol,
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
                    ? 'Đang lưu…'
                    : (savedDeckName != null
                          ? 'Đã lưu ($savedDeckName)'
                          : 'Lưu vào bộ từ'),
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
