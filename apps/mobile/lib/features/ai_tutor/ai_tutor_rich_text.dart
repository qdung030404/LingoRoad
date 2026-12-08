import 'package:flutter/material.dart';

import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';

enum _RichBlockKind { paragraph, unorderedBullet, orderedBullet, formula }

class _RichBlock {
  const _RichBlock({
    required this.kind,
    required this.content,
    this.marker,
  });

  final _RichBlockKind kind;
  final String content;
  final String? marker;
}

/// Bộ phân tích & hiển thị văn bản có cấu trúc cho tin nhắn Trợ lý AI:
/// - Đoạn văn thường (hỗ trợ `**in đậm**` và `` `nhấn mã` ``)
/// - Danh sách gạch đầu dòng (`- `, `* `, `• `) & đánh số (`1. `)
/// - Hộp Công thức Ngữ pháp (`AiTutorFormulaBox`) tô nổi toán tử `+` / `→`
/// Mọi khối văn bản đều render qua `ContextualLookupText.rich` để giữ nguyên
/// tính năng chạm/nhấn giữ tra từ điển tiếng Anh theo ngữ cảnh.
class AiTutorRichMessageBody extends StatelessWidget {
  const AiTutorRichMessageBody({
    super.key,
    required this.text,
    this.baseStyle,
  });

  final String text;
  final TextStyle? baseStyle;

  static final RegExp _unorderedBulletRegex = RegExp(r'^\s*[-*•]\s+(.+)$');
  static final RegExp _orderedBulletRegex = RegExp(r'^\s*(\d+[.)])\s+(.+)$');
  static final RegExp _inlineTokenRegex = RegExp(
    r'\*\*(.+?)\*\*|`([^`\n]+)`',
    dotAll: true,
  );
  static final RegExp _formulaPrefixRegex = RegExp(
    r'^(?:(?:\(\+\)|1?\[[-+?]\]|\(-\)|\(\?\))\s*)?'
    r'(?:công\s*thức|cấu\s*trúc|formula|form)\s*:',
    caseSensitive: false,
  );
  static final RegExp _grammarSubjectPrefixRegex = RegExp(
    r'^(?:(?:\(\+\)|1?\[[-+?]\]|\(-\)|\(\?\))\s*)?'
    r'(?:s|subject|wh-?(?:\s*word)?|how|there|to\s+be|do\s*/\s*does|did|have\s*/\s*has|had|will|modal)\s*\+\s*\S',
    caseSensitive: false,
  );
  static final RegExp _grammarTokenRegex = RegExp(
    r'\b(?:V-?ing|V[123]|V-?ed|V\(s/es\)|V_?p2|to\s+V|be\s*\+|S\s*\+|Object| Complement)\b',
    caseSensitive: false,
  );
  static final RegExp _formulaOperatorRegex = RegExp(r'(\s*\+\s*|\s*→\s*|\s*->\s*|\s*=\s*)');

  static bool containsFormula(String rawText) {
    final blocks = _parseBlocks(rawText);
    return blocks.any((b) => b.kind == _RichBlockKind.formula);
  }

  static bool shouldShowCopyAction(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.length >= 110) return true;
    if ('\n'.allMatches(trimmed).length >= 2) return true;
    return containsFormula(trimmed);
  }

  static bool _isFormulaLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.length > 190) return false;

    if (trimmed.startsWith('`') && trimmed.endsWith('`') && trimmed.length > 3) {
      final inner = trimmed.substring(1, trimmed.length - 1).trim();
      if (inner.contains(' + ') ||
          inner.contains('->') ||
          inner.contains('→') ||
          _grammarSubjectPrefixRegex.hasMatch(inner)) {
        return true;
      }
    }

    final clean = trimmed.replaceAll('**', '').replaceAll('`', '').trim();
    if (_formulaPrefixRegex.hasMatch(clean)) return true;
    if (_grammarSubjectPrefixRegex.hasMatch(clean)) return true;

    final hasPlus = clean.contains(' + ');
    final hasArrow = clean.contains(' -> ') || clean.contains(' → ');
    if (hasPlus && hasArrow) return true;
    if (hasPlus && _grammarTokenRegex.hasMatch(clean)) return true;

    return false;
  }

  static String _cleanFormulaContent(String raw) {
    var out = raw.trim();
    if (out.startsWith('`') && out.endsWith('`') && out.length >= 2) {
      out = out.substring(1, out.length - 1).trim();
    }
    return out.replaceAll('**', '');
  }

  static List<_RichBlock> _parseBlocks(String rawText) {
    final normalized = rawText.replaceAll('\r\n', '\n');
    if (normalized.trim().isEmpty) {
      return [_RichBlock(kind: _RichBlockKind.paragraph, content: normalized)];
    }

    final lines = normalized.split('\n');
    final blocks = <_RichBlock>[];
    final paragraphBuffer = <String>[];
    var inCodeFence = false;
    final fenceBuffer = <String>[];

    void flushParagraph() {
      if (paragraphBuffer.isEmpty) return;
      blocks.add(
        _RichBlock(
          kind: _RichBlockKind.paragraph,
          content: paragraphBuffer.join('\n'),
        ),
      );
      paragraphBuffer.clear();
    }

    void flushFence() {
      if (fenceBuffer.isEmpty) return;
      blocks.add(
        _RichBlock(
          kind: _RichBlockKind.formula,
          content: fenceBuffer.join('\n').trim(),
        ),
      );
      fenceBuffer.clear();
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) {
        if (inCodeFence) {
          flushFence();
          inCodeFence = false;
        } else {
          flushParagraph();
          inCodeFence = true;
        }
        continue;
      }

      if (inCodeFence) {
        fenceBuffer.add(rawLine);
        continue;
      }

      if (trimmed.isEmpty) {
        flushParagraph();
        continue;
      }

      final unordered = _unorderedBulletRegex.firstMatch(rawLine);
      if (unordered != null) {
        flushParagraph();
        final itemText = unordered.group(1)!.trim();
        blocks.add(
          _RichBlock(
            kind: _RichBlockKind.unorderedBullet,
            content: itemText,
          ),
        );
        continue;
      }

      final ordered = _orderedBulletRegex.firstMatch(rawLine);
      if (ordered != null) {
        flushParagraph();
        blocks.add(
          _RichBlock(
            kind: _RichBlockKind.orderedBullet,
            marker: ordered.group(1)!,
            content: ordered.group(2)!.trim(),
          ),
        );
        continue;
      }

      if (_isFormulaLine(trimmed)) {
        flushParagraph();
        blocks.add(
          _RichBlock(
            kind: _RichBlockKind.formula,
            content: _cleanFormulaContent(trimmed),
          ),
        );
        continue;
      }

      paragraphBuffer.add(rawLine.trimRight());
    }

    if (inCodeFence) {
      flushFence();
    }
    flushParagraph();

    if (blocks.isEmpty) {
      return [_RichBlock(kind: _RichBlockKind.paragraph, content: normalized)];
    }
    return blocks;
  }

  static TextSpan buildInlineFormattedSpan(String content, TextStyle style) {
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in _inlineTokenRegex.allMatches(content)) {
      if (match.start > cursor) {
        children.add(TextSpan(text: content.substring(cursor, match.start)));
      }
      final boldText = match.group(1);
      final codeText = match.group(2);
      if (boldText != null && boldText.isNotEmpty) {
        children.add(
          TextSpan(
            text: boldText,
            style: style.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.grey900,
            ),
          ),
        );
      } else if (codeText != null && codeText.isNotEmpty) {
        children.add(
          TextSpan(
            text: codeText,
            style: style.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.primary800,
              backgroundColor: AppColors.primary25,
            ),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < content.length) {
      children.add(TextSpan(text: content.substring(cursor)));
    }
    if (children.isEmpty) {
      return TextSpan(text: content, style: style);
    }
    return TextSpan(style: style, children: children);
  }

  static TextSpan buildFormulaSpan(String content, TextStyle style) {
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in _formulaOperatorRegex.allMatches(content)) {
      if (match.start > cursor) {
        children.add(TextSpan(text: content.substring(cursor, match.start)));
      }
      children.add(
        TextSpan(
          text: match.group(0),
          style: style.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primary700,
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < content.length) {
      children.add(TextSpan(text: content.substring(cursor)));
    }
    if (children.isEmpty) {
      return TextSpan(text: content, style: style);
    }
    return TextSpan(style: style, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle =
        baseStyle ?? designText(14, color: AppColors.grey900, height: 1.5);
    final blocks = _parseBlocks(text);

    if (blocks.length == 1 && blocks.first.kind == _RichBlockKind.paragraph) {
      return ContextualLookupText.rich(
        buildInlineFormattedSpan(blocks.first.content, effectiveStyle),
        style: effectiveStyle,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < blocks.length; i++) ...[
          if (i > 0)
            SizedBox(
              height: blocks[i].kind == _RichBlockKind.formula ||
                      blocks[i - 1].kind == _RichBlockKind.formula
                  ? 8
                  : 6,
            ),
          switch (blocks[i].kind) {
            _RichBlockKind.paragraph => ContextualLookupText.rich(
                buildInlineFormattedSpan(blocks[i].content, effectiveStyle),
                style: effectiveStyle,
              ),
            _RichBlockKind.unorderedBullet => AiTutorBulletRow(
                content: blocks[i].content,
                style: effectiveStyle,
              ),
            _RichBlockKind.orderedBullet => AiTutorBulletRow(
                content: blocks[i].content,
                orderedMarker: blocks[i].marker,
                style: effectiveStyle,
              ),
            _RichBlockKind.formula => AiTutorFormulaBox(
                formula: blocks[i].content,
                baseStyle: effectiveStyle,
              ),
          },
        ],
      ],
    );
  }
}

class AiTutorBulletRow extends StatelessWidget {
  const AiTutorBulletRow({
    super.key,
    required this.content,
    required this.style,
    this.orderedMarker,
  });

  final String content;
  final TextStyle style;
  final String? orderedMarker;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (orderedMarker != null)
          Padding(
            padding: AppSpacing.only(right: AppSpacing.sm, top: AppSpacing.s1),
            child: Text(
              orderedMarker!,
              style: style.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary700,
              ),
            ),
          )
        else
          Container(
            width: 6,
            height: 6,
            margin: AppSpacing.only(
              top: AppSpacing.sm,
              right: AppSpacing.s9,
              left: AppSpacing.xxs,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primary600,
              shape: BoxShape.circle,
            ),
          ),
        Expanded(
          child: ContextualLookupText.rich(
            AiTutorRichMessageBody.buildInlineFormattedSpan(content, style),
            style: style,
          ),
        ),
      ],
    );
  }
}

class AiTutorFormulaBox extends StatelessWidget {
  const AiTutorFormulaBox({
    super.key,
    required this.formula,
    this.baseStyle,
  });

  final String formula;
  final TextStyle? baseStyle;

  @override
  Widget build(BuildContext context) {
    final formulaStyle = (baseStyle ??
            designText(13.5, color: AppColors.grey900, height: 1.45))
        .copyWith(fontWeight: FontWeight.w600, color: AppColors.grey900);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.grey25,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.subtle,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              color: AppColors.primary600,
            ),
            Expanded(
              child: Padding(
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s9,
                ),
                child: ContextualLookupText.rich(
                  AiTutorRichMessageBody.buildFormulaSpan(
                    formula,
                    formulaStyle,
                  ),
                  style: formulaStyle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
