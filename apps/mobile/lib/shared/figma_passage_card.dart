part of 'figma_widgets.dart';

String readingWordSaveKey(String word, String meaning) =>
    '${word.trim().toLowerCase()}||${meaning.trim().toLowerCase()}';

class PassageCard extends StatelessWidget {
  const PassageCard({
    super.key,
    required this.passage,
    this.highlightText,
    this.onExpandedChanged,
    this.onInteraction,
    this.onLookupWord,
    this.practice = false,
    this.evidencePreview = false,
  });
  final String passage;
  final String? highlightText;
  final ValueChanged<bool>? onExpandedChanged;
  final VoidCallback? onInteraction;
  final Future<void> Function(BuildContext, TextRange)? onLookupWord;
  final bool practice, evidencePreview;

  int get _evidenceStart {
    final needle = highlightText?.trim();
    if (needle == null || needle.isEmpty) return -1;
    return passage.toLowerCase().indexOf(needle.toLowerCase());
  }

  Color get _highlightColor =>
      evidencePreview ? AppColors.primary100 : const Color(0xFFFFF3C4);

  Widget _buildPassageText(
    BuildContext context,
    TextStyle baseStyle, {
    int? maxLines,
    TextOverflow? overflow,
  }) {
    final explicitLookup = onLookupWord;
    final scope = LookupScope.maybeOf(context);
    Future<void> Function(BuildContext, TextRange)? lookup = explicitLookup;
    if (lookup == null && scope != null && scope.canLookup) {
      lookup = (ctx, range) => showContextualWordLookup(
        context: ctx,
        word: passage.substring(range.start, range.end),
        sentence: extractSentenceAround(passage, range),
        source: scope.defaultSource,
        cefr: scope.cefr,
        lessonWords: scope.lessonWords,
        vocabulary: scope.vocabulary,
        tutor: scope.tutor,
        apiClient: scope.apiClient,
        onInteraction: scope.onInteraction,
        onLookupOpenChanged: scope.onLookupOpenChanged,
        onTutorChanged: scope.onTutorOpenChanged,
        isInsideAiTutorSheet: scope.isInsideAiTutorSheet,
      );
    }
    if (lookup != null) {
      return _PassageLookupText(
        passage: passage,
        onLookup: lookup,
        buildText: (key, selection) => _buildPassageTextContent(
          baseStyle,
          key: key,
          selection: selection,
          maxLines: maxLines,
          overflow: overflow,
        ),
      );
    }
    return _buildPassageTextContent(
      baseStyle,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  Widget _buildPassageTextContent(
    TextStyle baseStyle, {
    Key? key,
    TextRange? selection,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    final matchStart = _evidenceStart;
    if (matchStart < 0 && selection == null) {
      return Text(
        passage,
        key: key,
        maxLines: maxLines,
        overflow: overflow,
        style: baseStyle,
      );
    }
    final matchEnd = matchStart < 0
        ? -1
        : (matchStart + highlightText!.trim().length).clamp(
            matchStart,
            passage.length,
          );
    final cuts = {
      0,
      passage.length,
      if (matchStart >= 0) ...[matchStart, matchEnd],
      if (selection != null) ...[selection.start, selection.end],
    }.toList()..sort();
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: List.generate(cuts.length - 1, (i) {
          final start = cuts[i];
          final evidence = start >= matchStart && start < matchEnd;
          final selected =
              selection != null &&
              start >= selection.start &&
              start < selection.end;
          return TextSpan(
            text: passage.substring(start, cuts[i + 1]),
            style: evidence || selected
                ? TextStyle(
                    backgroundColor: selected
                        ? AppColors.primary200
                        : _highlightColor,
                    fontWeight: evidence ? FontWeight.w600 : null,
                  )
                : null,
          );
        }),
      ),
      key: key,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  Widget _buildPreview(BuildContext context) {
    final style = designText(14, color: AppColors.grey800, height: 1.45);
    final start = evidencePreview ? _evidenceStart : -1;
    if (start < 0) {
      return _buildPassageText(
        context,
        style,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      );
    }
    final end = (start + highlightText!.trim().length).clamp(
      start,
      passage.length,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary25,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: AppColors.primary100),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: AppColors.primary500,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ContextualLookupText.plain(
                passage.substring(start, end),
                sentenceContext: extractSentenceAround(
                  passage,
                  TextRange(start: start, end: end),
                ),
                style: designText(
                  14,
                  weight: FontWeight.w500,
                  color: AppColors.grey900,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readingSheet(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Đoạn văn', style: designHeading(20))),
              IconButton(
                tooltip: 'Đóng đoạn văn',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Expanded(
            child: Scrollbar(
              child: SingleChildScrollView(
                primary: true,
                padding: const EdgeInsets.fromLTRB(0, 6, 8, 16),
                child: _buildPassageText(
                  context,
                  designText(16, height: 1.6),
                ),
              ),
            ),
          ),
          CustomAppButton(
            text: 'Quay lại câu hỏi',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Future<void> _expand(BuildContext context) async {
    onExpandedChanged?.call(true);
    final inheritedScope = LookupScope.maybeUnlistenedOf(context);
    final moveWatch = Stopwatch();
    void handleThrottledInteraction() {
      if (!moveWatch.isRunning || moveWatch.elapsedMilliseconds >= 500) {
        moveWatch
          ..reset()
          ..start();
        onInteraction?.call();
      }
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: false,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) {
          final sheetBody = SafeArea(
            child: FractionallySizedBox(
              heightFactor: practice ? .82 : .75,
              child: Listener(
                onPointerDown: (_) {
                  moveWatch
                    ..reset()
                    ..start();
                  onInteraction?.call();
                },
                onPointerMove: (_) => handleThrottledInteraction(),
                onPointerSignal: (_) => handleThrottledInteraction(),
                child: practice
                    ? _readingSheet(sheetContext)
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Đoạn văn', style: designHeading(20)),
                            const SizedBox(height: 24),
                            _buildPassageText(
                              sheetContext,
                              designText(16, height: 1.6),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          );
          return inheritedScope == null
              ? sheetBody
              : LookupScope.fromData(data: inheritedScope, child: sheetBody);
        },
      );
    } finally {
      onExpandedChanged?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wordsCount = passage.trim().isEmpty
        ? 0
        : passage.trim().split(RegExp(r'\s+')).length;
    final scope = LookupScope.maybeOf(context);
    final hasLookup =
        onLookupWord != null || (scope != null && scope.canLookup);
    return FigmaCard(
      padding: EdgeInsets.all(practice ? 12 : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đoạn văn',
                  style: practice
                      ? designHeading(18, height: 1.2)
                      : designText(18, weight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              if (practice)
                PracticeCountBadge('$wordsCount từ', accent: false)
              else
                Text(
                  '$wordsCount từ',
                  style: designText(12, color: AppColors.grey600),
                ),
            ],
          ),
          SizedBox(height: practice ? 8 : 24),
          _buildPreview(context),
          if (hasLookup && passage.trim().isNotEmpty) ...[
            SizedBox(height: practice ? 4 : 8),
            Text(
              'Nhấn giữ từ hoặc kéo chọn cụm để tra nghĩa',
              style: designText(12, color: AppColors.grey700),
            ),
          ],
          if (evidencePreview && _evidenceStart >= 0) ...[
            const SizedBox(height: 8),
            Text(
              'Dẫn chứng trong bài',
              style: designText(
                12,
                weight: FontWeight.w500,
                color: AppColors.primary700,
              ),
            ),
          ],
          if (practice) ...[
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _expand(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary800,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const FigmaAsset(
                  'reading/imgVuesaxLinearMaximize4',
                  size: 16,
                ),
                label: const Text('Xem toàn bộ'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _expand(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FigmaAsset(
                    'reading/imgVuesaxLinearMaximize4',
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Xem toàn bộ',
                    style: designText(
                      14,
                      weight: FontWeight.w500,
                      color: AppColors.primary500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Unified section card header with a circular tinted icon badge and optional trailing widget.
