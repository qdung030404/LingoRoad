import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';

import '../core/api/api_client.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_shadows.dart';
import '../core/theme/app_typography.dart';
import '../features/ai_tutor/ai_tutor_controller.dart';
import '../features/dictionary/offline_dictionary_controller.dart';
import '../features/learning/reading_word_lookup_sheet.dart';
import '../features/vocabulary/vocabulary_controller.dart';

typedef ContextualLookupHandler = Future<void> Function(
  BuildContext context,
  String selectedText,
  String sentence,
  TextRange selectionRange,
);

String extractSentenceAround(String text, TextRange range) {
  if (text.isEmpty || range.start < 0 || range.end > text.length) return '';
  final boundaries = RegExp(r'''[.!?…]+["”’')\]]*(?=\s|$)|\n+''');
  var start = 0;
  var end = text.length;
  for (final boundary in boundaries.allMatches(text)) {
    if (boundary.end <= range.start) {
      start = boundary.end;
    } else if (boundary.start >= range.end) {
      end = boundary.end;
      break;
    }
  }
  final before = text.substring(start, range.start).runes.toList();
  final after = text.substring(range.end, end).runes;
  final omittedBefore = before.length > 75 ? before.length - 75 : 0;
  return [
    if (omittedBefore > 0) '…',
    String.fromCharCodes(before.skip(omittedBefore)),
    text.substring(range.start, range.end),
    String.fromCharCodes(after.take(85)),
    if (after.length > 85) '…',
  ].join().replaceAll(RegExp(r'\s+'), ' ').trim();
}

@immutable
class LookupScopeData {
  const LookupScopeData({
    this.enabled = true,
    this.vocabulary,
    this.tutor,
    this.apiClient,
    this.offlineDictionary,
    this.defaultSource = 'general',
    this.cefr,
    this.lessonWords = const <Json>[],
    this.onInteraction,
    this.onLookupOpenChanged,
    this.onTutorOpenChanged,
    this.isInsideAiTutorSheet = false,
    this.onOpenLookup,
  });

  final bool enabled;
  final VocabularyController? vocabulary;
  final AiTutorController? tutor;
  final ApiClient? apiClient;
  final OfflineDictionaryController? offlineDictionary;
  final String defaultSource;
  final String? cefr;
  final List<Json> lessonWords;
  final VoidCallback? onInteraction;
  final ValueChanged<bool>? onLookupOpenChanged;
  final ValueChanged<bool>? onTutorOpenChanged;
  final bool isInsideAiTutorSheet;
  final ContextualLookupHandler? onOpenLookup;

  bool get canLookup =>
      enabled &&
      (vocabulary != null ||
          apiClient != null ||
          tutor != null ||
          offlineDictionary != null ||
          onOpenLookup != null);

  LookupScopeData copyWith({
    bool? enabled,
    VocabularyController? vocabulary,
    AiTutorController? tutor,
    ApiClient? apiClient,
    OfflineDictionaryController? offlineDictionary,
    String? defaultSource,
    String? cefr,
    List<Json>? lessonWords,
    VoidCallback? onInteraction,
    ValueChanged<bool>? onLookupOpenChanged,
    ValueChanged<bool>? onTutorOpenChanged,
    bool? isInsideAiTutorSheet,
    ContextualLookupHandler? onOpenLookup,
  }) => LookupScopeData(
    enabled: enabled ?? this.enabled,
    vocabulary: vocabulary ?? this.vocabulary,
    tutor: tutor ?? this.tutor,
    apiClient: apiClient ?? this.apiClient,
    offlineDictionary: offlineDictionary ?? this.offlineDictionary,
    defaultSource: defaultSource ?? this.defaultSource,
    cefr: cefr ?? this.cefr,
    lessonWords: lessonWords ?? this.lessonWords,
    onInteraction: onInteraction ?? this.onInteraction,
    onLookupOpenChanged: onLookupOpenChanged ?? this.onLookupOpenChanged,
    onTutorOpenChanged: onTutorOpenChanged ?? this.onTutorOpenChanged,
    isInsideAiTutorSheet: isInsideAiTutorSheet ?? this.isInsideAiTutorSheet,
    onOpenLookup: onOpenLookup ?? this.onOpenLookup,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LookupScopeData &&
          enabled == other.enabled &&
          identical(vocabulary, other.vocabulary) &&
          identical(tutor, other.tutor) &&
          identical(apiClient, other.apiClient) &&
          identical(offlineDictionary, other.offlineDictionary) &&
          defaultSource == other.defaultSource &&
          cefr == other.cefr &&
          listEquals(lessonWords, other.lessonWords) &&
          onInteraction == other.onInteraction &&
          onLookupOpenChanged == other.onLookupOpenChanged &&
          onTutorOpenChanged == other.onTutorOpenChanged &&
          isInsideAiTutorSheet == other.isInsideAiTutorSheet &&
          onOpenLookup == other.onOpenLookup;

  @override
  int get hashCode => Object.hash(
    enabled,
    vocabulary,
    tutor,
    apiClient,
    offlineDictionary,
    defaultSource,
    cefr,
    Object.hashAll(lessonWords),
    onInteraction,
    onLookupOpenChanged,
    onTutorOpenChanged,
    isInsideAiTutorSheet,
    onOpenLookup,
  );
}

class LookupScopeNotifier extends ValueNotifier<LookupScopeData> {
  LookupScopeNotifier([super._value = const LookupScopeData(enabled: false)]);

  void update(LookupScopeData next) {
    if (value != next) {
      value = next;
    }
  }
}

class _InheritedLookupScope extends InheritedNotifier<LookupScopeNotifier> {
  const _InheritedLookupScope({
    required super.notifier,
    required super.child,
  });
}

class LookupScopeHost extends StatefulWidget {
  const LookupScopeHost({super.key, required this.child});

  final Widget child;

  static LookupScopeNotifier? maybeNotifierOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<_InheritedLookupScope>()
      ?.notifier;

  @override
  State<LookupScopeHost> createState() => _LookupScopeHostState();
}

class _LookupScopeHostState extends State<LookupScopeHost> {
  final LookupScopeNotifier _notifier = LookupScopeNotifier();

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _InheritedLookupScope(notifier: _notifier, child: widget.child);
}

class LookupScope extends StatefulWidget {
  const LookupScope({
    super.key,
    this.enabled,
    this.vocabulary,
    this.tutor,
    this.apiClient,
    this.offlineDictionary,
    this.defaultSource,
    this.cefr,
    this.lessonWords,
    this.onInteraction,
    this.onLookupOpenChanged,
    this.onTutorOpenChanged,
    this.isInsideAiTutorSheet,
    this.onOpenLookup,
    required this.child,
  }) : _explicitData = null;

  const LookupScope.disabled({
    super.key,
    required this.child,
  }) : enabled = false,
       vocabulary = null,
       tutor = null,
       apiClient = null,
       offlineDictionary = null,
       defaultSource = null,
       cefr = null,
       lessonWords = null,
       onInteraction = null,
       onLookupOpenChanged = null,
       onTutorOpenChanged = null,
       isInsideAiTutorSheet = null,
       onOpenLookup = null,
       _explicitData = null;

  const LookupScope.fromData({
    super.key,
    required LookupScopeData data,
    required this.child,
  }) : _explicitData = data,
       enabled = null,
       vocabulary = null,
       tutor = null,
       apiClient = null,
       offlineDictionary = null,
       defaultSource = null,
       cefr = null,
       lessonWords = null,
       onInteraction = null,
       onLookupOpenChanged = null,
       onTutorOpenChanged = null,
       isInsideAiTutorSheet = null,
       onOpenLookup = null;

  final bool? enabled;
  final VocabularyController? vocabulary;
  final AiTutorController? tutor;
  final ApiClient? apiClient;
  final OfflineDictionaryController? offlineDictionary;
  final String? defaultSource;
  final String? cefr;
  final List<Json>? lessonWords;
  final VoidCallback? onInteraction;
  final ValueChanged<bool>? onLookupOpenChanged;
  final ValueChanged<bool>? onTutorOpenChanged;
  final bool? isInsideAiTutorSheet;
  final ContextualLookupHandler? onOpenLookup;
  final LookupScopeData? _explicitData;
  final Widget child;

  static LookupScopeData? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_InheritedLookupScope>()
      ?.notifier
      ?.value;

  static LookupScopeData? maybeUnlistenedOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<_InheritedLookupScope>()
      ?.notifier
      ?.value;

  @override
  State<LookupScope> createState() => _LookupScopeState();
}

class _LookupScopeState extends State<LookupScope> {
  final LookupScopeNotifier _notifier = LookupScopeNotifier();

  LookupScopeData _resolveData(BuildContext context) {
    final ancestor = context
        .dependOnInheritedWidgetOfExactType<_InheritedLookupScope>()
        ?.notifier;
    final parent = ancestor?.value;
    final explicit = widget._explicitData;
    if (explicit != null) {
      if (parent != null && !parent.enabled) {
        return explicit.copyWith(enabled: false);
      }
      return explicit;
    }
    final parentEnabled = parent?.enabled ?? true;
    final effectiveEnabled = widget.enabled == false ? false : parentEnabled;
    return LookupScopeData(
      enabled: effectiveEnabled,
      vocabulary: widget.vocabulary ?? parent?.vocabulary,
      tutor: widget.tutor ?? parent?.tutor,
      apiClient: widget.apiClient ?? parent?.apiClient,
      offlineDictionary: widget.offlineDictionary ?? parent?.offlineDictionary,
      defaultSource: widget.defaultSource ?? parent?.defaultSource ?? 'general',
      cefr: widget.cefr ?? parent?.cefr,
      lessonWords: widget.lessonWords ?? parent?.lessonWords ?? const <Json>[],
      onInteraction: widget.onInteraction ?? parent?.onInteraction,
      onLookupOpenChanged:
          widget.onLookupOpenChanged ?? parent?.onLookupOpenChanged,
      onTutorOpenChanged:
          widget.onTutorOpenChanged ?? parent?.onTutorOpenChanged,
      isInsideAiTutorSheet:
          widget.isInsideAiTutorSheet ?? parent?.isInsideAiTutorSheet ?? false,
      onOpenLookup: widget.onOpenLookup ?? parent?.onOpenLookup,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _notifier.update(_resolveData(context));
  }

  @override
  void didUpdateWidget(covariant LookupScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _notifier.update(_resolveData(context));
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _InheritedLookupScope(notifier: _notifier, child: widget.child);
}

class ContextualSelectionController {
  static final RegExp wordRegex = RegExp(
    r"\p{L}[\p{L}\p{M}]*(?:['’ʼ-]\p{L}[\p{L}\p{M}]*)*",
    unicode: true,
  );
  static final RegExp _sentenceBreakRegex = RegExp(r'[\n.!?…]');
  static const int maxPhraseLength = 60;

  final GlobalKey textKey = GlobalKey();
  TextRange? _anchorWord;
  TextRange? selection;
  OverlayEntry? _overlayEntry;
  Offset? _overlayPosition;
  String _overlayLabel = '';
  bool _openingSheet = false;

  TextRange? wordAtGlobalPosition(
    String plainText,
    Offset globalPosition,
  ) {
    final paragraph = textKey.currentContext?.findRenderObject();
    if (paragraph is! RenderParagraph || plainText.isEmpty) return null;
    final local = paragraph.globalToLocal(globalPosition);
    final offset = paragraph.getPositionForOffset(local).offset;
    for (final match in wordRegex.allMatches(plainText)) {
      if (match.start > offset) break;
      if (match.end < offset) continue;
      final range = TextSelection(baseOffset: match.start, extentOffset: match.end);
      final hitsWord = paragraph
          .getBoxesForSelection(range)
          .any((box) => box.toRect().contains(local));
      if (hitsWord) {
        return TextRange(start: match.start, end: match.end);
      }
    }
    return null;
  }

  bool startSelection(
    BuildContext context,
    String plainText,
    LongPressStartDetails details,
  ) {
    if (_openingSheet || selection != null) return false;
    final word = wordAtGlobalPosition(plainText, details.globalPosition);
    if (word == null) return false;
    _anchorWord = word;
    selection = word;
    unawaited(HapticFeedback.selectionClick());
    showOrUpdateOverlay(
      context,
      details.globalPosition,
      plainText.substring(word.start, word.end),
    );
    return true;
  }

  bool updateSelection(
    BuildContext context,
    String plainText,
    LongPressMoveUpdateDetails details,
  ) {
    final anchor = _anchorWord;
    if (anchor == null || _openingSheet) return false;
    final hovered = wordAtGlobalPosition(plainText, details.globalPosition);
    var changed = false;
    if (hovered != null) {
      final start = math.min(anchor.start, hovered.start);
      final end = math.max(anchor.end, hovered.end);
      if (end - start <= maxPhraseLength) {
        final slice = plainText.substring(start, end);
        if (!_sentenceBreakRegex.hasMatch(slice)) {
          final candidate = TextRange(start: start, end: end);
          if (candidate != selection) {
            selection = candidate;
            changed = true;
            unawaited(HapticFeedback.selectionClick());
          }
        }
      }
    }
    final activeRange = selection ?? anchor;
    showOrUpdateOverlay(
      context,
      details.globalPosition,
      plainText.substring(activeRange.start, activeRange.end),
    );
    return changed;
  }

  Future<void> tapWord(
    BuildContext context,
    String plainText,
    Offset globalPosition,
    Future<void> Function(TextRange range) onConfirm,
  ) async {
    if (_openingSheet || selection != null) return;
    selection = wordAtGlobalPosition(plainText, globalPosition);
    await finishSelection(context, plainText, onConfirm);
  }

  Future<void> finishSelection(
    BuildContext context,
    String plainText,
    Future<void> Function(TextRange range) onConfirm,
  ) async {
    removeOverlay();
    _anchorWord = null;
    final current = selection;
    if (current == null || current.start < 0 || current.end > plainText.length) {
      return;
    }
    _openingSheet = true;
    await Future<void>.value();
    if (!context.mounted || selection != current) {
      _openingSheet = false;
      return;
    }
    try {
      await onConfirm(current);
    } finally {
      _openingSheet = false;
      selection = null;
    }
  }

  bool cancelSelection() {
    removeOverlay();
    _anchorWord = null;
    if (_openingSheet || selection == null) return false;
    selection = null;
    return true;
  }

  void showOrUpdateOverlay(
    BuildContext context,
    Offset globalPosition,
    String label,
  ) {
    final clean = label.trim();
    if (clean.isEmpty) return;
    _overlayPosition = globalPosition;
    _overlayLabel = clean;
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: false) ?? Overlay.maybeOf(context);
    if (overlay == null) return;
    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        final media = MediaQuery.maybeOf(overlayContext);
        final screenWidth = media?.size.width ?? 360;
        final screenHeight = media?.size.height ?? 640;
        final topSafe = media?.padding.top ?? 0;
        final pos = _overlayPosition ?? globalPosition;
        final clampedTop = (pos.dy - 62).clamp(topSafe + 8.0, math.max(topSafe + 8.0, screenHeight - 60.0));
        final normalizedX = screenWidth <= 0 ? 0.0 : ((pos.dx / screenWidth) * 2 - 1).clamp(-1.0, 1.0);
        return Positioned(
          left: 12,
          right: 12,
          top: clampedTop.toDouble(),
          child: IgnorePointer(
            child: Align(
              alignment: Alignment(normalizedX, 0),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxWidth: math.max(120, screenWidth - 24)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.grey900,
                    borderRadius: AppRadius.pill,
                    border: Border.all(color: AppColors.primary500, width: 1.2),
                    boxShadow: AppShadows.level2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: AppColors.primary300,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _overlayLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontFamilyFallback: AppTextStyles.fontFallback,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey0,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  void removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void dispose() {
    removeOverlay();
    _anchorWord = null;
    selection = null;
    _openingSheet = false;
  }
}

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
              style: (node.style ?? const TextStyle()).copyWith(
                backgroundColor: AppColors.primary200,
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
