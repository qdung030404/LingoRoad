part of 'curated_topic_detail_page.dart';

class _SaveWordToDeckSheet extends StatefulWidget {
  const _SaveWordToDeckSheet({
    required this.controller,
    required this.word,
    required this.onSaved,
  });

  final VocabularyController controller;
  final Map<String, dynamic> word;
  final void Function(String deckId, String deckName) onSaved;

  @override
  State<_SaveWordToDeckSheet> createState() => _SaveWordToDeckSheetState();
}

class _SaveWordToDeckSheetState extends State<_SaveWordToDeckSheet> {
  String? _savingDeckId;
  String? _error;

  Future<void> _saveToDeck(String deckId, String deckName) async {
    if (_savingDeckId != null) return;
    setState(() {
      _savingDeckId = deckId;
      _error = null;
    });

    final Map<String, dynamic> w = widget.word;
    final String eng = w['word']?.toString() ?? '';
    final String meaning = w['meaningVi']?.toString() ?? '';
    final String? phonetic = w['phonetic']?.toString();
    final String? pos = w['partOfSpeech']?.toString();
    final String? example = w['exampleEn']?.toString();
    final String? translation = w['exampleVi']?.toString();
    final String? imageUrl = w['imageUrl']?.toString();

    try {
      await widget.controller.createWord(deckId, <String, dynamic>{
        'english': eng,
        'meaning': meaning,
        if (phonetic != null && phonetic.isNotEmpty) 'phonetic': phonetic,
        if (pos != null && pos.isNotEmpty) 'partOfSpeech': pos,
        if (example != null && example.isNotEmpty) 'example': example,
        if (translation != null && translation.isNotEmpty)
          'translation': translation,
        if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        'acceptedAnswers': <String>[eng.toLowerCase()],
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved(deckId, deckName);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = widget.controller.message(e);
          _savingDeckId = null;
        });
      }
    }
  }

  Future<void> _createNewDeck() async {
    final TextEditingController nameCtrl = TextEditingController();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(ctx.tr('vocabulary.saveSheet.createDeckTitle')),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: ctx.tr('vocabulary.saveSheet.deckNameHint'),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('common.actions.cancel')),
          ),
          TextButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: Text(ctx.tr('vocabulary.saveSheet.createAndSave')),
          ),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty && mounted) {
      final String name = nameCtrl.text.trim();
      try {
        final Map<String, dynamic> res = await widget.controller.createDeck(
          name,
        );
        final String? deckId =
            res['deck']?['id']?.toString() ??
            res['receipt']?['commandId']?.toString();
        await widget.controller.loadDecks();
        final found = widget.controller.decks
            .where((d) => d.name == name)
            .firstOrNull;
        final String? targetId = found?.id ?? deckId;
        if (targetId != null) {
          await _saveToDeck(targetId, name);
        }
      } catch (e) {
        if (mounted) setState(() => _error = widget.controller.message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String eng = widget.word['word']?.toString() ?? '';
    final decks = widget.controller.decks;

    return SafeArea(
      child: Padding(
        padding: AppSpacing.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: AppSpacing.bottom16,
                decoration: const BoxDecoration(
                  color: AppColors.grey200,
                  borderRadius: AppRadius.microRadius,
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.tr('vocabulary.saveSheet.title'),
                        style: designHeading(AppTextSizes.title),
                      ),
                      AppSpacing.gapH2,
                      Text(
                        context.tr(
                          'vocabulary.saveSheet.subtitle',
                          args: <String, Object?>{'word': eng},
                        ),
                        style: designText(
                          AppTextSizes.mdSm,
                          color: AppColors.grey600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            AppSpacing.gapH12,
            if (_error != null)
              Padding(
                padding: AppSpacing.bottom12,
                child: Text(
                  _error!,
                  style: designText(
                    AppTextSizes.mdSm,
                    color: AppColors.error100,
                  ),
                ),
              ),
            if (decks.isEmpty)
              Padding(
                padding: AppSpacing.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: Column(
                    children: <Widget>[
                      Text(
                        context.tr('vocabulary.saveSheet.noDecks'),
                        style: designText(
                          AppTextSizes.base,
                          color: AppColors.grey600,
                        ),
                      ),
                      AppSpacing.gapH12,
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add),
                        label: Text(
                          context.tr('vocabulary.saveSheet.createFirstDeck'),
                        ),
                        onPressed: _createNewDeck,
                      ),
                    ],
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: decks.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.grey100),
                  itemBuilder: (BuildContext context, int i) {
                    final d = decks[i];
                    final bool isSavingThis = _savingDeckId == d.id;
                    return ListTile(
                      contentPadding: AppSpacing.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xxs,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.smRadius,
                        ),
                        child: const Icon(
                          Icons.folder_outlined,
                          color: AppColors.primary700,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        d.name,
                        style: designText(
                          AppTextSizes.lg,
                          weight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        context.tr(
                          'common.shared.wordCount',
                          args: <String, Object?>{'count': d.totalWords},
                        ),
                        style: designText(
                          AppTextSizes.mdSm,
                          color: AppColors.grey600,
                        ),
                      ),
                      trailing: isSavingThis
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary600,
                              ),
                            )
                          : const Icon(
                              Icons.bookmark_add_outlined,
                              color: AppColors.primary600,
                            ),
                      onTap: _savingDeckId != null
                          ? null
                          : () => _saveToDeck(d.id, d.name),
                    );
                  },
                ),
              ),
            AppSpacing.gapH12,
            if (decks.isNotEmpty)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                ),
                icon: const Icon(Icons.add),
                label: Text(context.tr('vocabulary.saveSheet.createDeckTitle')),
                onPressed: _savingDeckId != null ? null : _createNewDeck,
              ),
          ],
        ),
      ),
    );
  }
}
