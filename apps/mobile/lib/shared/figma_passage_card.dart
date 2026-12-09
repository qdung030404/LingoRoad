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
      evidencePreview ? AppColors.primary100 : AppColors.amber50;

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
                ? AppTextStyles.custom(
                    backgroundColor: selected
                        ? AppColors.primary200
                        : _highlightColor,
                    weight: evidence ? FontWeight.w600 : null,
                    fontFamilyName: null,
                    fallback: null,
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
    final style = designText(
      AppTextSizes.base,
      color: AppColors.grey800,
      height: 1.45,
    );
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
      padding: AppSpacing.tilePadding,
      decoration: const BoxDecoration(
        color: AppColors.primary25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.primarySoft,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: const BoxDecoration(
                color: AppColors.primary500,
                borderRadius: AppRadius.microRadius,
              ),
            ),
            AppSpacing.gapW10,
            Expanded(
              child: ContextualLookupText.plain(
                passage.substring(start, end),
                sentenceContext: extractSentenceAround(
                  passage,
                  TextRange(start: start, end: end),
                ),
                style: designText(
                  AppTextSizes.base,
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
      padding: AppSpacing.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(L10nKeys.commonSharedPassage),
                  style: designHeading(AppTextSizes.headline),
                ),
              ),
              IconButton(
                tooltip: context.tr(L10nKeys.commonSharedClosePassage),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Expanded(
            child: Scrollbar(
              child: SingleChildScrollView(
                primary: true,
                padding: AppSpacing.fromLTRB(0, AppSpacing.s6, AppSpacing.sm, AppSpacing.md),
                child: _buildPassageText(
                  context,
                  designText(AppTextSizes.xl, height: 1.6),
                ),
              ),
            ),
          ),
          CustomAppButton(
            text: context.tr(L10nKeys.commonSharedBackToQuestion),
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
                        padding: AppSpacing.allLg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sheetContext.tr(L10nKeys.commonSharedPassage),
                              style: designHeading(AppTextSizes.headline),
                            ),
                            AppSpacing.gapH24,
                            _buildPassageText(
                              sheetContext,
                              designText(AppTextSizes.xl, height: 1.6),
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
      padding: practice ? AppSpacing.all12 : AppSpacing.allLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(L10nKeys.commonSharedPassage),
                  style: practice
                      ? designHeading(AppTextSizes.title, height: 1.2)
                      : designText(AppTextSizes.title, weight: FontWeight.w500),
                ),
              ),
              AppSpacing.gapW8,
              if (practice)
                PracticeCountBadge(
                  context.tr(
                    L10nKeys.commonSharedWordCount,
                    args: <String, Object?>{'count': wordsCount},
                  ),
                  accent: false,
                )
              else
                Text(
                  context.tr(
                    L10nKeys.commonSharedWordCount,
                    args: <String, Object?>{'count': wordsCount},
                  ),
                  style: designText(AppTextSizes.sm, color: AppColors.grey600),
                ),
            ],
          ),
          practice ? AppSpacing.gapH8 : AppSpacing.gapH24,
          _buildPreview(context),
          if (hasLookup && passage.trim().isNotEmpty) ...[
            practice ? AppSpacing.gapH4 : AppSpacing.gapH8,
            Text(
              context.tr(L10nKeys.commonSharedLookupHint),
              style: designText(AppTextSizes.sm, color: AppColors.grey700),
            ),
          ],
          if (evidencePreview && _evidenceStart >= 0) ...[
            AppSpacing.gapH8,
            Text(
              context.tr(L10nKeys.commonSharedEvidenceInPassage),
              style: designText(
                AppTextSizes.sm,
                weight: FontWeight.w500,
                color: AppColors.primary700,
              ),
            ),
          ],
          if (practice) ...[
            AppSpacing.gapH2,
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _expand(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary800,
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const FigmaAsset(
                  'reading/imgVuesaxLinearMaximize4',
                  size: 16,
                ),
                label: Text(context.tr(L10nKeys.commonActionsViewAll)),
              ),
            ),
          ] else ...[
            AppSpacing.gapH16,
            InkWell(
              onTap: () => _expand(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FigmaAsset(
                    'reading/imgVuesaxLinearMaximize4',
                    size: 16,
                  ),
                  AppSpacing.gapW8,
                  Text(
                    context.tr(L10nKeys.commonActionsViewAll),
                    style: designText(
                      AppTextSizes.base,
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
