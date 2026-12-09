part of 'vocabulary_pages.dart';

Future<bool> vocabularyConfirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('common.actions.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('vocabulary.confirm.agree')),
          ),
        ],
      ),
    ) ??
    false;



class VocabularyHistoryPage extends StatefulWidget {
  const VocabularyHistoryPage({
    super.key,
    required this.controller,
    this.deckId,
  });
  final VocabularyController controller;
  final String? deckId;
  @override
  State<VocabularyHistoryPage> createState() => _VocabularyHistoryPageState();
}

class _VocabularyHistoryPageState extends State<VocabularyHistoryPage> {
  List<Json> items = [];
  String? cursor, error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool more = false}) async {
    setState(() => loading = true);
    try {
      final result = await widget.controller.history(
        deckId: widget.deckId,
        cursor: more ? cursor : null,
      );
      if (!mounted || !widget.controller.active) return;
      setState(() {
        final next = vocabularyItems(result['items']);
        items = more ? [...items, ...next] : next;
        cursor = result['nextCursor'] as String?;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = widget.controller.message(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AiTutorScreenPolicy(
    bottomClearance: 24,
    child: FigmaPage(
      title: context.tr('vocabulary.history.title'),
    child: ListView(
      padding: AppSpacing.cardPadding,
      children: [
        if (widget.controller.stale)
          Text(context.tr('vocabulary.home.staleOffline')),
        if (error != null) LearningError(error!, retry: () => load()),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (!loading && items.isEmpty)
          Text(context.tr('vocabulary.history.empty')),
        for (final row in items) ...[
          LearningCard(
            children: [
              learningHeading(
                (row['deckSnapshot'] as Map?)?['name'] as String? ??
                    context.tr('vocabulary.history.defaultDeck'),
                size: 22,
              ),
              Text(
                row['status'] == 'IN_PROGRESS'
                    ? context.tr('vocabulary.history.statusInProgress')
                    : row['status'] == 'ABANDONED'
                    ? context.tr('vocabulary.history.statusAbandoned')
                    : context.tr('vocabulary.history.statusCompleted'),
              ),
              Text(
                context.tr(
                  'vocabulary.history.reviewedSkipped',
                  args: <String, Object?>{
                    'reviewed': (row['counts'] as Map?)?['reviewedCount'] ?? 0,
                    'skipped': (row['counts'] as Map?)?['skippedCount'] ?? 0,
                  },
                ),
              ),
              CustomAppButton(
                key: ValueKey('vocabulary-history-${row['id']}'),
                text: row['status'] == 'IN_PROGRESS'
                    ? context.tr('vocabulary.history.continueBtn')
                    : context.tr('vocabulary.history.viewResultBtn'),
                onPressed: () async {
                  await previewPush(
                    context,
                    VocabularyReviewPage(
                      controller: widget.controller,
                      attemptId: row['id'] as String,
                    ),
                  );
                  if (mounted) load();
                },
              ),
            ],
          ),
          AppSpacing.gapH12,
        ],
        if (cursor != null)
          TextButton(
            onPressed: loading ? null : () => load(more: true),
            child: Text(context.tr('vocabulary.history.loadMore')),
          ),
      ],
    ),
    ),
  );
}
