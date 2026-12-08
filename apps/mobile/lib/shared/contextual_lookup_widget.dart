part of 'contextual_lookup_text.dart';

class ContextualLookupText extends StatefulWidget {
  const ContextualLookupText.plain(
    String this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.sentenceContext,
    this.surfaceKind,
    this.cefr,
    this.lessonWords,
    this.onLookupWord,
  }) : textSpan = null;

  const ContextualLookupText.rich(
    TextSpan this.textSpan, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.sentenceContext,
    this.surfaceKind,
    this.cefr,
    this.lessonWords,
    this.onLookupWord,
  }) : data = null;

  final String? data;
  final TextSpan? textSpan;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? sentenceContext;
  final String? surfaceKind;
  final String? cefr;
  final List<Json>? lessonWords;
  final ContextualLookupHandler? onLookupWord;

  @override
  State<ContextualLookupText> createState() => _ContextualLookupTextState();
}

class _ContextualLookupTextState extends State<ContextualLookupText> {
  final ContextualSelectionController _selectionController =
      ContextualSelectionController();

  @override
  void dispose() {
    _selectionController.dispose();
    super.dispose();
  }

  String _plainText() {
    if (widget.data != null) return widget.data!;
    final span = widget.textSpan;
    if (span == null) return '';
    final buffer = StringBuffer();
    _flattenSpan(span, buffer);
    return buffer.toString();
  }

  static void _flattenSpan(InlineSpan span, StringBuffer out) {
    if (span is TextSpan) {
      if (span.text != null) {
        out.write(span.text);
      }
      final children = span.children;
      if (children != null) {
        for (final child in children) {
          _flattenSpan(child, out);
        }
      }
      return;
    }
    out.write('\uFFFC');
  }

  TextSpan _buildHighlightedSpan(TextSpan root, TextRange? selection) {
    if (selection == null) return root;
    var cursor = 0;

    InlineSpan visit(InlineSpan node) {
      if (node is! TextSpan) {
        cursor += 1;
        return node;
      }

      final childrenOut = <InlineSpan>[];
      final rawText = node.text;
      if (rawText != null && rawText.isNotEmpty) {
        final start = cursor;
        final end = start + rawText.length;
        cursor = end;
        if (selection.end > start && selection.start < end) {
          final interStart = math.max(0, selection.start - start);
          final interEnd = math.min(rawText.length, selection.end - start);
          if (interStart > 0) {
            childrenOut.add(
              TextSpan(
                text: rawText.substring(0, interStart),
                style: node.style,
                recognizer: node.recognizer,
                semanticsLabel: node.semanticsLabel,
                locale: node.locale,
                spellOut: node.spellOut,
                mouseCursor: node.mouseCursor,
              ),
            );
          }
          childrenOut.add(
            TextSpan(
              text: rawText.substring(interStart, interEnd),
              style: node.style != null
                  ? node.style!.copyWith(backgroundColor: AppColors.primary200)
                  : AppTextStyles.custom(
                      backgroundColor: AppColors.primary200,
                      fontFamilyName: null,
                      fallback: null,
                    ),
              recognizer: node.recognizer,
              semanticsLabel: node.semanticsLabel,
              locale: node.locale,
              spellOut: node.spellOut,
              mouseCursor: node.mouseCursor,
            ),
          );
          if (interEnd < rawText.length) {
            childrenOut.add(
              TextSpan(
                text: rawText.substring(interEnd),
                style: node.style,
                recognizer: node.recognizer,
                semanticsLabel: node.semanticsLabel,
                locale: node.locale,
                spellOut: node.spellOut,
                mouseCursor: node.mouseCursor,
              ),
            );
          }
        } else {
          childrenOut.add(
            TextSpan(
              text: rawText,
              style: node.style,
              recognizer: node.recognizer,
              semanticsLabel: node.semanticsLabel,
              locale: node.locale,
              spellOut: node.spellOut,
              mouseCursor: node.mouseCursor,
            ),
          );
        }
      }

      final nested = node.children;
      if (nested != null) {
        for (final child in nested) {
          childrenOut.add(visit(child));
        }
      }

      if (childrenOut.length == 1 &&
          (rawText == null || rawText.isEmpty) &&
          childrenOut.first is TextSpan &&
          node.style == null &&
          node.recognizer == null) {
        return childrenOut.first;
      }

      return TextSpan(
        style: node.style,
        children: childrenOut,
        recognizer: node.recognizer,
        semanticsLabel: node.semanticsLabel,
        locale: node.locale,
        spellOut: node.spellOut,
        mouseCursor: node.mouseCursor,
      );
    }

    final visited = visit(root);
    return visited is TextSpan ? visited : root;
  }

  Widget _buildPlainOrRichText({Key? key, TextRange? selection}) {
    if (widget.textSpan != null) {
      return Text.rich(
        _buildHighlightedSpan(widget.textSpan!, selection),
        key: key,
        style: widget.style,
        textAlign: widget.textAlign,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        softWrap: widget.softWrap,
      );
    }
    final text = widget.data ?? '';
    if (selection == null) {
      return Text(
        text,
        key: key,
        style: widget.style,
        textAlign: widget.textAlign,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        softWrap: widget.softWrap,
      );
    }
    return Text.rich(
      _buildHighlightedSpan(TextSpan(text: text), selection),
      key: key,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      softWrap: widget.softWrap,
    );
  }

  Future<void> _handleConfirm(
    BuildContext context,
    LookupScopeData? scope,
    String plainText,
    TextRange range,
  ) async {
    final selectedText = plainText.substring(range.start, range.end).trim();
    if (selectedText.isEmpty) return;
    final sentence =
        widget.sentenceContext != null && widget.sentenceContext!.trim().isNotEmpty
            ? widget.sentenceContext!.trim()
            : extractSentenceAround(plainText, range);

    final custom = widget.onLookupWord ?? scope?.onOpenLookup;
    if (custom != null) {
      await custom(context, selectedText, sentence, range);
      return;
    }
    if (scope == null) return;
    await showContextualWordLookup(
      context: context,
      word: selectedText,
      sentence: sentence,
      source: widget.surfaceKind ?? scope.defaultSource,
      cefr: widget.cefr ?? scope.cefr,
      lessonWords: widget.lessonWords ?? scope.lessonWords,
      vocabulary: scope.vocabulary,
      tutor: scope.tutor,
      apiClient: scope.apiClient,
      offlineDictionary: scope.offlineDictionary,
      onInteraction: scope.onInteraction,
      onLookupOpenChanged: scope.onLookupOpenChanged,
      onTutorChanged: scope.onTutorOpenChanged,
      isInsideAiTutorSheet: scope.isInsideAiTutorSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = LookupScope.maybeOf(context);
    final enabled =
        widget.onLookupWord != null || (scope != null && scope.canLookup);
    final plainText = _plainText();
    if (!enabled || plainText.trim().isEmpty) {
      return _buildPlainOrRichText();
    }

    return Listener(
      onPointerCancel: (_) {
        if (_selectionController.cancelSelection() && mounted) {
          setState(() {});
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: (widget.surfaceKind ?? scope?.defaultSource) == 'writing'
            ? (details) => _selectionController.tapWord(
                  context,
                  plainText,
                  details.globalPosition,
                  (range) => _handleConfirm(context, scope, plainText, range),
                )
            : null,
        onLongPressStart: (details) {
          if (_selectionController.startSelection(context, plainText, details) &&
              mounted) {
            setState(() {});
          }
        },
        onLongPressMoveUpdate: (details) {
          if (_selectionController.updateSelection(context, plainText, details) &&
              mounted) {
            setState(() {});
          }
        },
        onLongPressCancel: () {
          if (_selectionController.cancelSelection() && mounted) {
            setState(() {});
          }
        },
        onLongPressEnd: (_) async {
          await _selectionController.finishSelection(
            context,
            plainText,
            (range) => _handleConfirm(context, scope, plainText, range),
          );
          if (mounted) {
            setState(() {});
          }
        },
        child: _buildPlainOrRichText(
          key: _selectionController.textKey,
          selection: _selectionController.selection,
        ),
      ),
    );
  }
}
