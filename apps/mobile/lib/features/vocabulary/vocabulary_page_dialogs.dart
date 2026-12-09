part of 'vocabulary_pages.dart';

class _QuickDictionarySearchCard extends StatelessWidget {
  const _QuickDictionarySearchCard({
    super.key,
    required this.query,
    required this.entry,
    required this.speaking,
    required this.onSpeak,
    required this.onOpenLookup,
  });

  final String query;
  final Json entry;
  final bool speaking;
  final ValueChanged<String> onSpeak;
  final VoidCallback onOpenLookup;

  @override
  Widget build(BuildContext context) {
    final word = (entry['word']?.toString().trim().isNotEmpty == true)
        ? entry['word'].toString().trim()
        : query;
    final phonetic = entry['phonetic']?.toString().trim() ?? '';
    final meanings = entry['meanings'] is List
        ? (entry['meanings'] as List).whereType<Map>().toList()
        : const <Map>[];
    final first = meanings.isNotEmpty ? meanings.first : null;
    final pos = first?['pos']?.toString().trim() ?? '';
    final definition =
        first?['definition']?.toString().trim() ??
        entry['meaning']?.toString().trim() ??
        '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('vocabulary.wordsTab.quickLookupTitle'),
          style: designText(
            AppTextSizes.mdSm,
            weight: FontWeight.w700,
            color: AppColors.grey700,
          ),
        ),
        AppSpacing.gapH8,
        Material(
          color: AppColors.surfaceLight,
          borderRadius: AppRadius.cardRadius,
          child: InkWell(
            borderRadius: AppRadius.cardRadius,
            onTap: onOpenLookup,
            child: Container(
              padding: AppSpacing.all14,
              decoration: const BoxDecoration(
                borderRadius: AppRadius.cardRadius,
                border: AppBorders.primaryLight,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              word,
                              style: designText(
                                17,
                                weight: FontWeight.w700,
                                color: AppColors.grey900,
                              ),
                            ),
                            if (phonetic.isNotEmpty || pos.isNotEmpty) ...[
                              AppSpacing.gapH2,
                              Text(
                                [
                                  if (phonetic.isNotEmpty) phonetic,
                                  if (pos.isNotEmpty) pos,
                                ].join(' · '),
                                style: designText(
                                  AppTextSizes.smPlus,
                                  color: AppColors.grey600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr(
                          'vocabulary.wordsTab.listenPronunciation',
                        ),
                        onPressed: speaking ? null : () => onSpeak(word),
                        icon: speaking
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.volume_up_rounded,
                                color: AppColors.primary700,
                              ),
                      ),
                    ],
                  ),
                  if (definition.isNotEmpty) ...[
                    AppSpacing.gapH6,
                    Text(
                      definition,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: designText(
                        AppTextSizes.base,
                        color: AppColors.grey800,
                        height: 1.4,
                      ),
                    ),
                  ],
                  AppSpacing.gapH10,
                  Row(
                    children: [
                      const Icon(
                        Icons.bookmark_add_outlined,
                        size: 16,
                        color: AppColors.primary700,
                      ),
                      AppSpacing.gapW6,
                      Text(
                        context.tr('vocabulary.wordsTab.viewDetailsAndSave'),
                        style: designText(
                          AppTextSizes.mdSm,
                          weight: FontWeight.w600,
                          color: AppColors.primary700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeckCoverDialog extends StatefulWidget {
  const _DeckCoverDialog({required this.controller, required this.deck});

  final VocabularyController controller;
  final VocabularyDeck deck;

  @override
  State<_DeckCoverDialog> createState() => _DeckCoverDialogState();
}

class _DeckCoverDialogState extends State<_DeckCoverDialog> {
  late String? _imageUrl = widget.deck.coverImageUrl;
  bool _uploading = false;
  bool _saving = false;

  bool get _busy => _uploading || _saving;

  Future<void> _choose() async {
    if (_busy) return;
    setState(() => _uploading = true);
    final url = await VocabularyImageHelper.pickImageFromGallery(
      context: context,
      controller: widget.controller,
    );
    if (!mounted) return;
    setState(() {
      if (url != null) _imageUrl = url;
      _uploading = false;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _saving = true);
    try {
      await widget.controller.updateDeckCover(widget.deck, _imageUrl);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        showAppFeedback(
          context,
          widget.controller.message(error),
          icon: Icons.error_outline_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('vocabulary.deckForm.changeCoverTitle')),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: VocabularyImageField(
          imageUrl: _imageUrl,
          semanticLabel: context.tr('vocabulary.deckForm.coverSemantic'),
          isUploading: _uploading,
          onChoose: _busy ? null : _choose,
          onRemove: _busy ? null : () => setState(() => _imageUrl = null),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(context.tr('common.actions.cancel')),
        ),
        FilledButton(
          onPressed:
              _busy || _imageUrl == widget.deck.coverImageUrl ? null : _save,
          child: Text(
            _saving
                ? context.tr('common.actions.saving')
                : context.tr('vocabulary.deckForm.saveCover'),
          ),
        ),
      ],
    );
  }
}

class _DeckForm extends StatefulWidget {
  const _DeckForm({required this.controller, this.deck});
  final VocabularyController controller;
  final VocabularyDeck? deck;
  @override
  State<_DeckForm> createState() => _DeckFormState();
}

class _DeckFormState extends State<_DeckForm> {
  late final name = TextEditingController(text: widget.deck?.name ?? '');
  String? error;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty) {
      setState(() => error = context.tr('vocabulary.deckForm.enterDeckName'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.deck == null) {
        await widget.controller.createDeck(name.text.trim());
      } else {
        await widget.controller.updateDeck(widget.deck!, name.text.trim());
      }
      if (mounted && widget.controller.active) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = widget.controller.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(
        widget.deck == null
            ? context.tr('vocabulary.deckForm.createTitle')
            : context.tr('vocabulary.deckForm.renameTitle'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('vocabularyDeckName'),
              controller: name,
              maxLength: 60,
              enabled: !busy,
              decoration: InputDecoration(
                labelText: context.tr('vocabulary.deckForm.nameLabel'),
              ),
            ),
            if (error != null)
              Text(
                error!,
                style: AppTextStyles.custom(color: AppColors.materialRed),
              ),
            if (widget.controller.conflict)
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        await widget.controller.resolveConflict();
                        if (context.mounted) Navigator.pop(context, true);
                      },
                child: Text(context.tr('vocabulary.pending.discardAndReload')),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(context.tr('common.actions.close')),
        ),
        TextButton(
          key: const Key('vocabularySaveDeck'),
          onPressed: busy ? null : save,
          child: Text(
            busy
                ? context.tr('common.actions.saving')
                : context.tr('common.actions.save'),
          ),
        ),
      ],
    ),
  );
}

