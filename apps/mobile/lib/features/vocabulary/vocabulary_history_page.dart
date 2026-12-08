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
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đồng ý'),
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
      title: 'Lịch sử ôn từ',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.controller.stale)
          const Text('Dữ liệu đã lưu · chưa đồng bộ'),
        if (error != null) LearningError(error!, retry: () => load()),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (!loading && items.isEmpty) const Text('Chưa có lượt ôn từ.'),
        for (final row in items) ...[
          LearningCard(
            children: [
              learningHeading(
                (row['deckSnapshot'] as Map?)?['name'] as String? ?? 'Bộ từ',
                size: 22,
              ),
              Text(
                row['status'] == 'IN_PROGRESS'
                    ? 'Đang ôn'
                    : row['status'] == 'ABANDONED'
                    ? 'Đã dừng sớm'
                    : 'Đã kết thúc lượt',
              ),
              Text(
                '${(row['counts'] as Map?)?['reviewedCount'] ?? 0} từ đã ôn · ${(row['counts'] as Map?)?['skippedCount'] ?? 0} bỏ qua',
              ),
              CustomAppButton(
                key: ValueKey('vocabulary-history-${row['id']}'),
                text: row['status'] == 'IN_PROGRESS'
                    ? 'Tiếp tục'
                    : 'Xem kết quả',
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
          const SizedBox(height: 12),
        ],
        if (cursor != null)
          TextButton(
            onPressed: loading ? null : () => load(more: true),
            child: const Text('Xem thêm lịch sử'),
          ),
      ],
    ),
    ),
  );
}
