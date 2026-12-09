part of 'ai_tutor_history_view.dart';

class _HistoryTabPill extends StatelessWidget {
  const _HistoryTabPill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.grey0 : AppColors.transparent,
      borderRadius: AppRadius.pill,
      child: InkWell(
        borderRadius: AppRadius.pill,
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.symmetric(
            vertical: AppSpacing.s7,
            horizontal: AppSpacing.s10,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.primary700 : AppColors.grey600,
              ),
              AppSpacing.gapW6,
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12.5,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.grey900 : AppColors.grey700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AiTutorPickOrCreateDeckDialog extends StatefulWidget {
  const AiTutorPickOrCreateDeckDialog({
    super.key,
    required this.vocabulary,
    required this.onError,
  });

  final VocabularyController vocabulary;
  final ValueChanged<String> onError;

  @override
  State<AiTutorPickOrCreateDeckDialog> createState() =>
      _AiTutorPickOrCreateDeckDialogState();
}

class _AiTutorPickOrCreateDeckDialogState
    extends State<AiTutorPickOrCreateDeckDialog> {
  static const OutlineInputBorder _border = OutlineInputBorder(
    borderRadius: AppRadius.mdRadius,
    borderSide: AppBorders.outlineSide,
  );
  static final OutlineInputBorder _focusedBorder = OutlineInputBorder(
    borderRadius: AppRadius.mdRadius,
    borderSide: AppBorders.side(AppColors.primary500, width: 1.5),
  );

  final TextEditingController _nameController = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateDeck() async {
    if (_creating) return;
    final customName = _nameController.text.trim();
    final targetName = customName.isEmpty
        ? context.tr('ai_tutor.deckDialog.defaultName')
        : customName;

    setState(() => _creating = true);
    try {
      final created = await widget.vocabulary.createDeck(targetName);
      await widget.vocabulary.loadDecks();
      if (!mounted) return;
      final decks = widget.vocabulary.decks;
      if (decks.isEmpty) {
        final msg = context.tr('ai_tutor.deckDialog.loadCreatedError');
        Navigator.of(context).pop();
        widget.onError(msg);
        return;
      }
      final createdId = created['id']?.toString();
      final target = decks.firstWhere(
        (d) =>
            (createdId != null && d.id == createdId) ||
            d.name.trim().toLowerCase() == targetName.toLowerCase(),
        orElse: () => decks.first,
      );
      Navigator.of(context).pop(target);
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      widget.onError(widget.vocabulary.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final decks = widget.vocabulary.decks;
    return AlertDialog(
      backgroundColor: AppColors.grey0,
      surfaceTintColor: AppColors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      title: Text(
        context.tr('ai_tutor.deckDialog.title'),
        style: designHeading(18, color: AppColors.grey900),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (decks.isEmpty)
                Padding(
                  padding: AppSpacing.bottom12,
                  child: Text(
                    context.tr('ai_tutor.deckDialog.emptyDecks'),
                    style: designText(
                      13.5,
                      color: AppColors.grey700,
                      height: 1.45,
                    ),
                  ),
                )
              else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: decks.length,
                    separatorBuilder: (_, _) => AppSpacing.gapH8,
                    itemBuilder: (_, index) {
                      final deck = decks[index];
                      return Material(
                        color: AppColors.grey25,
                        borderRadius: AppRadius.cardSm,
                        child: InkWell(
                          borderRadius: AppRadius.cardSm,
                          onTap: _creating
                              ? null
                              : () => Navigator.of(context).pop(deck),
                          child: Container(
                            padding: AppSpacing.tilePadding,
                            decoration: const BoxDecoration(
                              borderRadius: AppRadius.cardSm,
                              border: AppBorders.subtle,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        deck.name,
                                        style: designText(
                                          14.5,
                                          weight: FontWeight.w600,
                                          color: AppColors.grey900,
                                        ),
                                      ),
                                      AppSpacing.gapH2,
                                      Text(
                                        context.tr(
                                          'ai_tutor.deckDialog.wordCount',
                                          args: {'count': deck.totalWords},
                                        ),
                                        style: designText(
                                          12,
                                          color: AppColors.grey600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.grey500,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Padding(
                  padding: AppSpacing.vertical12,
                  child: Divider(height: 1, color: AppColors.grey100),
                ),
              ],
              TextField(
                key: const Key('aiTutorNewDeckInput'),
                controller: _nameController,
                enabled: !_creating,
                maxLength: 60,
                style: designText(13.5, color: AppColors.grey900),
                decoration: InputDecoration(
                  hintText: context.tr(
                    'ai_tutor.deckDialog.inputHint',
                    args: {
                      'defaultName': context.tr(
                        'ai_tutor.deckDialog.defaultName',
                      ),
                    },
                  ),
                  hintStyle: designText(13, color: AppColors.grey500),
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.grey25,
                  contentPadding: AppSpacing.symmetric(
                    horizontal: AppSpacing.s14,
                    vertical: AppSpacing.s11,
                  ),
                  border: _border,
                  enabledBorder: _border,
                  focusedBorder: _focusedBorder,
                ),
              ),
              AppSpacing.gapH10,
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _nameController,
                builder: (context, value, _) {
                  final custom = value.text.trim();
                  final label = custom.isEmpty
                      ? context.tr('ai_tutor.deckDialog.defaultName')
                      : custom;
                  return CustomAppButton(
                    key: const Key('aiTutorCreateNewDeckButton'),
                    text: context.tr(
                      'ai_tutor.deckDialog.createNewButton',
                      args: {'name': label},
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    isLoading: _creating,
                    borderRadius: AppRadius.pill,
                    fontSize: 14,
                    onPressed: _creating ? null : _handleCreateDeck,
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _creating ? null : () => Navigator.of(context).pop(),
          child: Text(
            context.tr('ai_tutor.history.cancel'),
            style: designText(
              14,
              weight: FontWeight.w600,
              color: AppColors.grey700,
            ),
          ),
        ),
      ],
    );
  }
}
