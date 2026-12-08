part of 'reading_word_lookup_sheet.dart';

extension _ReadingWordLookupViews on _ReadingWordLookupSheetState {
  Widget _buildMetaLine() {
    final singlePos = _availablePos.length == 1 ? _availablePos.first : null;
    final hasMeta =
        singlePos != null || _phonetic.isNotEmpty || _lemma != null;
    if (!hasMeta) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (singlePos != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _posStyle(singlePos, false).bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                singlePos,
                style: designText(
                  12,
                  weight: FontWeight.w600,
                  color: _posStyle(singlePos, false).text,
                ),
              ),
            ),
          if (_phonetic.isNotEmpty)
            Text(
              _phonetic,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.grey600,
              ),
            ),
          if (_lemma case final String lemma)
            Text(
              'Từ gốc: $lemma',
              style: designText(
                13,
                weight: FontWeight.w500,
                color: AppColors.primary700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPosSwitcher() {
    if (_availablePos.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final pos in _availablePos)
            Builder(
              builder: (_) {
                final selected = pos == _selectedPos;
                final palette = _posStyle(pos, selected);
                return ChoiceChip(
                  label: Text(
                    pos,
                    style: designText(
                      12,
                      weight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  backgroundColor: palette.bg,
                  selectedColor: palette.bg,
                  side: BorderSide(
                    color: selected ? AppColors.primary500 : Colors.transparent,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.pill),
                  onSelected: (_) {
                    _setState(() {
                      _selectedPos = pos;
                      _selectedMeaningIndex = 0;
                      _meaningsExpanded = false;
                    });
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildActions(_ReadingWordEntry? active) {
    final canSave = active != null && widget.vocabulary?.active == true;
    final canAskAi = widget.tutor?.active == true;
    if (!canSave && !canAskAi) return const SizedBox.shrink();

    final savedName = canSave
        ? _savedDeckByScopeAndKey['$_targetScopeKey::${active.key}']
        : null;

    final aiButton = SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary800,
          backgroundColor: AppColors.primary25,
          side: const BorderSide(color: AppColors.primary200),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.buttonRadius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        onPressed: _saving ? null : _openAiChatbot,
        icon: const Icon(
          Icons.auto_awesome_rounded,
          size: 18,
          color: AppColors.primary700,
        ),
        label: Text(
          'Hỏi AI',
          style: designText(
            15,
            weight: FontWeight.w600,
            color: AppColors.primary800,
          ),
        ),
      ),
    );

    final saveButton = canSave
        ? SizedBox(
            height: 48,
            child: savedName != null
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.grey900,
                      backgroundColor: AppColors.grey25,
                      side: const BorderSide(color: AppColors.grey200),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _openSaveDeckDialog(active),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: AppColors.primary700,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            savedName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              14,
                              weight: FontWeight.w600,
                              color: AppColors.grey900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.grey900,
                      foregroundColor: AppColors.grey0,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _saving
                        ? null
                        : () => _openSaveDeckDialog(active),
                    child: Text(
                      _saving ? 'Đang lưu…' : 'Lưu từ',
                      style: designText(
                        15,
                        weight: FontWeight.w600,
                        color: AppColors.grey0,
                      ),
                    ),
                  ),
          )
        : null;

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackVertically =
              canSave && canAskAi && constraints.maxWidth < 290;
          if (stackVertically) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                saveButton!,
                const SizedBox(height: 10),
                aiButton,
              ],
            );
          }
          if (canSave && canAskAi) {
            return Row(
              children: [
                Expanded(child: aiButton),
                const SizedBox(width: 10),
                Expanded(child: saveButton!),
              ],
            );
          }
          return saveButton ?? aiButton;
        },
      ),
    );
  }

}

class _SaveDeckPopupTile extends StatelessWidget {
  const _SaveDeckPopupTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.highlighted,
    required this.saved,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool highlighted;
  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? AppColors.primary25 : AppColors.grey25,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        borderRadius: AppRadius.cardSm,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardSm,
            border: Border.all(
              color: highlighted ? AppColors.primary200 : AppColors.grey100,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: highlighted ? AppColors.primary100 : AppColors.grey0,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  saved ? Icons.check_rounded : icon,
                  size: 18,
                  color: highlighted || saved
                      ? AppColors.primary700
                      : AppColors.grey700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        14,
                        weight: FontWeight.w600,
                        color: AppColors.grey900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        12,
                        color: saved ? AppColors.primary700 : AppColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                saved
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: saved ? AppColors.primary600 : AppColors.grey500,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingWordEntry {
  const _ReadingWordEntry({
    required this.english,
    required this.meaning,
    required this.sourceLabel,
    this.phonetic = '',
    this.partOfSpeech = '',
    this.example = '',
    this.translation = '',
  });

  final String english, meaning, sourceLabel;
  final String phonetic, partOfSpeech, example, translation;
  String get key => readingWordSaveKey(english, meaning);

  Json toJson() => {
    'english': english,
    'meaning': meaning,
    if (phonetic.isNotEmpty) 'phonetic': phonetic,
    if (partOfSpeech.isNotEmpty) 'partOfSpeech': partOfSpeech,
    if (example.isNotEmpty) 'example': example,
    if (translation.isNotEmpty) 'translation': translation,
  };
}
