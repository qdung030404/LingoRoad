import 'package:flutter/material.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import '../../shared/learning_detail_header.dart';
import 'grammar_repository.dart';

const double _detailHeadingSize = 17;
const double _detailBodySize = 16;
const double _detailAnnotationSize = 14;
const double _detailMetadataSize = 13;
const Color _detailWarningText = Color(0xFF85480D);

/// Splits a raw grammar formula string into readable branches and expands
/// shared complement tails across copula conjugation branches (e.g. `to be`).
List<String> splitGrammarFormulaBranches(String structure) {
  final List<String> branches = structure
      .split(' | ')
      .map((String part) => part.trim())
      .where((String part) => part.isNotEmpty)
      .toList();
  if (branches.length < 2) return branches;

  final RegExp bareCopula = RegExp(
    r'^([A-Za-zÀ-ỹ0-9/]+)\s*\+\s*(am|is|are|was|were)$',
    caseSensitive: false,
  );
  final RegExp tailCopula = RegExp(
    r'^([A-Za-zÀ-ỹ0-9/]+)\s*\+\s*(am|is|are|was|were)\s*\+\s*(.+)$',
    caseSensitive: false,
  );
  final RegExpMatch? lastMatch = tailCopula.firstMatch(branches.last);
  if (lastMatch == null) return branches;

  final String tail = (lastMatch.group(3) ?? '').trim();
  if (tail.isEmpty) return branches;

  final bool earlierBareCopula = branches
      .take(branches.length - 1)
      .every((String b) => bareCopula.hasMatch(b));
  if (!earlierBareCopula) return branches;

  return <String>[
    for (int i = 0; i < branches.length; i++)
      i == branches.length - 1 ? branches[i] : '${branches[i]} + $tail',
  ];
}

/// Extracts concise symbol explanations (`S`, `V_bare`, `V(s/es)`, `N/Adj`, `V2/ed`)
/// for beginner topics (A1–A2) or whenever `V_bare` appears in formulas.
List<({String token, String label})> extractFormulaNotationLegend({
  required String cefrLevel,
  required List<GrammarFormula> formulas,
}) {
  final String joined = formulas
      .expand((GrammarFormula f) => splitGrammarFormulaBranches(f.structure))
      .join(' ');
  final bool isBeginnerLevel = cefrLevel == 'A1' || cefrLevel == 'A2';
  if (!isBeginnerLevel && !joined.contains('V_bare')) {
    return const <({String token, String label})>[];
  }

  final List<({String token, RegExp pattern, String label})>
  catalog = <({String token, RegExp pattern, String label})>[
    (token: 'S', pattern: RegExp(r'\bS\b'), label: 'Chủ ngữ'),
    (
      token: 'V_bare',
      pattern: RegExp(r'\bV_bare\b'),
      label: 'Động từ nguyên mẫu',
    ),
    (
      token: 'V(s/es)',
      pattern: RegExp(r'V\(s/es\)'),
      label: 'Động từ chia số ít',
    ),
    (token: 'N/Adj', pattern: RegExp(r'\bN/Adj\b'), label: 'Danh từ / Tính từ'),
    (token: 'V2/ed', pattern: RegExp(r'\bV2/ed\b'), label: 'Động từ quá khứ'),
  ];

  return <({String token, String label})>[
    for (final entry in catalog)
      if ((isBeginnerLevel || entry.token == 'V_bare') &&
          entry.pattern.hasMatch(joined))
        (token: entry.token, label: entry.label),
  ];
}

/// Builds inline [InlineSpan] segments highlighting grammar operators (`+`, `→`)
/// while preserving exact plain-text characters for accessibility and testing.
List<InlineSpan> buildFormulaBranchSpans(
  String branch, {
  required TextStyle baseStyle,
}) {
  final RegExp opRegex = RegExp(r' (?:→|\+) ');
  final List<InlineSpan> spans = <InlineSpan>[];
  int cursor = 0;

  for (final RegExpMatch match in opRegex.allMatches(branch)) {
    if (match.start > cursor) {
      spans.add(
        TextSpan(text: branch.substring(cursor, match.start), style: baseStyle),
      );
    }
    spans.add(
      TextSpan(
        text: match.group(0),
        style: baseStyle.copyWith(
          color: AppColors.primary700,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    cursor = match.end;
  }

  if (cursor == 0) {
    return <InlineSpan>[TextSpan(text: branch, style: baseStyle)];
  }
  if (cursor < branch.length) {
    spans.add(TextSpan(text: branch.substring(cursor), style: baseStyle));
  }
  return spans;
}

/// Builds [InlineSpan] segments for an example sentence, tinting tokens listed
/// in [rawHighlight] (supporting `...`-separated multi-part highlights) while
/// keeping exact plain text intact.
List<InlineSpan> buildExampleHighlightSpans(
  String sentence,
  String? rawHighlight, {
  required TextStyle baseStyle,
}) {
  final String trimmed = rawHighlight?.trim() ?? '';
  if (trimmed.isEmpty) {
    return <InlineSpan>[TextSpan(text: sentence, style: baseStyle)];
  }

  final List<String> parts = trimmed
      .split('...')
      .map((String p) => p.trim())
      .where((String p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return <InlineSpan>[TextSpan(text: sentence, style: baseStyle)];
  }

  final String lower = sentence.toLowerCase();
  final List<InlineSpan> spans = <InlineSpan>[];
  int cursor = 0;

  for (final String part in parts) {
    final int idx = lower.indexOf(part.toLowerCase(), cursor);
    if (idx == -1) continue;
    if (idx > cursor) {
      spans.add(
        TextSpan(text: sentence.substring(cursor, idx), style: baseStyle),
      );
    }
    spans.add(
      TextSpan(
        text: sentence.substring(idx, idx + part.length),
        style: baseStyle.copyWith(
          backgroundColor: AppColors.primary100,
          color: AppColors.primary900,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    cursor = idx + part.length;
  }

  if (cursor == 0) {
    return <InlineSpan>[TextSpan(text: sentence, style: baseStyle)];
  }
  if (cursor < sentence.length) {
    spans.add(TextSpan(text: sentence.substring(cursor), style: baseStyle));
  }
  return spans;
}

/// Emerald top-to-canvas hero gradient matching LingoRoad home and lesson prep.
class GrammarHeroGradientBackdrop extends StatelessWidget {
  const GrammarHeroGradientBackdrop({super.key, this.fadeHeight = 122});

  final double fadeHeight;

  static const Color _topGreen = Color(0xFF163821);
  static const Color _midGreen = Color(0xFF2B6040);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: <Widget>[
      Positioned.fill(
        bottom: fadeHeight,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[_topGreen, _midGreen],
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: fadeHeight,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                _midGreen,
                Color(0xFF4B8260),
                Color(0xFF9AC9AA),
                Color(0xFFD9EDE0),
                AppColors.grey25,
              ],
              stops: <double>[0, 0.24, 0.56, 0.82, 1],
            ),
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.68, -0.78),
            radius: 0.78,
            colors: <Color>[Color(0x40A6F0C0), Color(0x00A6F0C0)],
          ),
        ),
      ),
    ],
  );
}

/// Centered grammar hero block displaying parent topic pill, bilingual titles,
/// and concise Vietnamese summary over the emerald gradient.
class GrammarHeroHeader extends StatelessWidget {
  const GrammarHeroHeader({super.key, required this.detail});

  final GrammarTopicDetail detail;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double hPad = isNarrow ? 12 : 16;

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (detail.parent != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x29FFFFFF),
                    borderRadius: AppRadius.pill,
                    border: Border.all(color: const Color(0x47FFFFFF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.menu_book_outlined,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          detail.parent!.titleVi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            12,
                            weight: FontWeight.w600,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                detail.titleVi,
                textAlign: TextAlign.center,
                style: learningDetailTitleStyle(context),
              ),
              if (detail.titleEn.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 3),
                Text(
                  detail.titleEn,
                  textAlign: TextAlign.center,
                  style: designText(
                    15,
                    weight: FontWeight.w600,
                    color: const Color(0xFFD2F4DD),
                    height: 1.3,
                  ),
                ),
              ],
              if (detail.summaryVi.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  detail.summaryVi,
                  textAlign: TextAlign.center,
                  style:
                      designText(
                        15,
                        weight: FontWeight.w500,
                        color: const Color(0xEBFFFFFF),
                        height: 1.4,
                      ).copyWith(
                        shadows: const <Shadow>[
                          Shadow(
                            color: Color(0x2E091A10),
                            blurRadius: 6,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable white section card with tinted circular/rounded header icon badge
/// and optional right count pill.
class GrammarDetailSectionCard extends StatelessWidget {
  const GrammarDetailSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.iconBackground = AppColors.primary25,
    this.iconColor = AppColors.primary700,
    this.trailingBadge,
    this.elevated = false,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Color iconBackground;
  final Color iconColor;
  final String? trailingBadge;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final EdgeInsets pad = isNarrow
        ? const EdgeInsets.all(12)
        : const EdgeInsets.all(14);

    return Container(
      padding: pad,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.grey100),
        boxShadow: elevated
            ? <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF132C1C).withValues(alpha: 0.09),
                  offset: const Offset(0, 5),
                  blurRadius: 15,
                ),
              ]
            : AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: AppRadius.cardSm.copyWith(
                    topLeft: const Radius.circular(10),
                    topRight: const Radius.circular(10),
                    bottomLeft: const Radius.circular(10),
                    bottomRight: const Radius.circular(10),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: designHeading(
                    _detailHeadingSize,
                    color: AppColors.grey900,
                    height: 1.25,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (trailingBadge != null) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.grey50,
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    trailingBadge!,
                    style: designText(
                      _detailMetadataSize,
                      weight: FontWeight.w600,
                      color: AppColors.grey700,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// Renders color-coded grammar formula items, separated branches, optional notes,
/// and the beginner symbol legend.
class GrammarFormulasSection extends StatelessWidget {
  const GrammarFormulasSection({
    super.key,
    required this.cefrLevel,
    required this.formulas,
    required this.labelBuilder,
    this.elevated = true,
  });

  final String cefrLevel;
  final List<GrammarFormula> formulas;
  final String Function(GrammarFormula) labelBuilder;
  final bool elevated;

  static const Color _blueBg = Color(0xFFEFF6FF);
  static const Color _blueFg = Color(0xFF1D4ED8);

  ({String sign, Color bg, Color border, Color signBg, Color labelColor})
  _paletteForForm(String form) => switch (form) {
    'NEGATIVE' => (
      sign: '−',
      bg: const Color(0xFFFFFBFB),
      border: const Color(0xFFF4D5D7),
      signBg: AppColors.error0,
      labelColor: AppColors.error200,
    ),
    'QUESTION' => (
      sign: '?',
      bg: const Color(0xFFFAFBFD),
      border: const Color(0xFFD5E4FA),
      signBg: _blueBg,
      labelColor: _blueFg,
    ),
    'NOTE' => (
      sign: 'i',
      bg: const Color(0xFFFFFDF8),
      border: const Color(0xFFF5DEC0),
      signBg: AppColors.warning0,
      labelColor: _detailWarningText,
    ),
    _ => (
      sign: '+',
      bg: const Color(0xFFFAFDFB),
      border: const Color(0xFFCFE9D8),
      signBg: AppColors.primary50,
      labelColor: AppColors.primary800,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final TextStyle formulaStyle = designText(
      _detailHeadingSize,
      weight: FontWeight.w600,
      color: AppColors.grey900,
      height: 1.46,
    );
    final List<({String token, String label})> legend =
        extractFormulaNotationLegend(cefrLevel: cefrLevel, formulas: formulas);

    return GrammarDetailSectionCard(
      title: 'Công thức cấu trúc',
      icon: Icons.functions_rounded,
      trailingBadge: '${formulas.length} mẫu',
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < formulas.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          _buildFormulaItem(formulas[i], formulaStyle),
        ],
        if (legend.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.cardSm.copyWith(
                topLeft: const Radius.circular(10),
                topRight: const Radius.circular(10),
                bottomLeft: const Radius.circular(10),
                bottomRight: const Radius.circular(10),
              ),
              border: Border.all(color: AppColors.grey100),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  'Ký hiệu:',
                  style: designText(
                    _detailMetadataSize,
                    weight: FontWeight.w700,
                    color: AppColors.grey800,
                    height: 1.4,
                  ),
                ),
                for (final entry in legend)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          entry.token,
                          style: designText(
                            _detailMetadataSize,
                            weight: FontWeight.w700,
                            color: AppColors.primary800,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          entry.label,
                          style: designText(
                            _detailMetadataSize,
                            color: AppColors.grey800,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFormulaItem(GrammarFormula item, TextStyle formulaStyle) {
    final palette = _paletteForForm(item.form);
    final List<String> branches = splitGrammarFormulaBranches(item.structure);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.signBg,
                  borderRadius: AppRadius.xsRadius,
                ),
                alignment: Alignment.center,
                child: Text(
                  palette.sign,
                  style: designText(
                    _detailMetadataSize,
                    weight: FontWeight.w800,
                    color: palette.labelColor,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  labelBuilder(item),
                  style: designText(
                    _detailAnnotationSize,
                    weight: FontWeight.w700,
                    color: palette.labelColor,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (int b = 0; b < branches.length; b++) ...<Widget>[
            if (b > 0) ...<Widget>[
              const SizedBox(height: 4),
              const _DashedRuleDivider(),
              const SizedBox(height: 4),
            ],
            ContextualLookupText.rich(
              TextSpan(
                children: buildFormulaBranchSpans(
                  branches[b],
                  baseStyle: formulaStyle,
                ),
              ),
            ),
          ],
          if (item.noteVi != null) ...<Widget>[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.grey25,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppColors.grey100),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 14,
                      color: AppColors.primary700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.noteVi!,
                      style: designText(
                        _detailAnnotationSize,
                        color: AppColors.grey800,
                        height: 1.5,
                      ),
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

class _DashedRuleDivider extends StatelessWidget {
  const _DashedRuleDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.grey100
      ..strokeWidth = 1;
    const double dashWidth = 3;
    const double dashSpace = 3;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0.5),
        Offset((x + dashWidth).clamp(0, size.width), 0.5),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Renders usage rules, signal-word chips, and common-mistake warnings.
class GrammarUsageSection extends StatelessWidget {
  const GrammarUsageSection({
    super.key,
    required this.notes,
    this.elevated = false,
  });

  final List<GrammarUsageNote> notes;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return GrammarDetailSectionCard(
      title: 'Cách dùng & Lưu ý',
      icon: Icons.lightbulb_outline_rounded,
      iconBackground: AppColors.warning0,
      iconColor: AppColors.warning300,
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < notes.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${i + 1}',
                  style: designText(
                    _detailMetadataSize,
                    weight: FontWeight.w700,
                    color: AppColors.primary700,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  notes[i].useCaseVi,
                  style: designText(
                    _detailBodySize,
                    color: AppColors.grey900,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
          if (notes[i].signalWords.isNotEmpty) ...<Widget>[
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.grey25,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Dấu hiệu nhận biết',
                    style: designText(
                      _detailAnnotationSize,
                      weight: FontWeight.w700,
                      color: AppColors.grey800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final String word in notes[i].signalWords)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight,
                            borderRadius: AppRadius.tagRadius,
                            border: Border.all(color: const Color(0xFFC6E8D1)),
                          ),
                          child: ContextualLookupText.plain(
                            word,
                            style: designText(
                              _detailAnnotationSize,
                              weight: FontWeight.w600,
                              color: AppColors.primary800,
                              height: 1.35,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (notes[i].commonMistakeVi != null) ...<Widget>[
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning0,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning25),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      color: AppColors.warning200.withValues(alpha: 0.14),
                      borderRadius: AppRadius.tagRadius,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: AppColors.warning300,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Lỗi thường gặp',
                          style: designText(
                            _detailAnnotationSize,
                            weight: FontWeight.w700,
                            color: _detailWarningText,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 2),
                        ContextualLookupText.plain(
                          notes[i].commonMistakeVi!,
                          style: designText(
                            _detailBodySize,
                            color: const Color(0xFF5E3A03),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// Renders bilingual examples with target grammar segments tinted via
/// [GrammarExample.highlight].
class GrammarExamplesSection extends StatelessWidget {
  const GrammarExamplesSection({
    super.key,
    required this.examples,
    this.elevated = false,
  });

  final List<GrammarExample> examples;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final TextStyle sentenceStyle = designText(
      _detailHeadingSize,
      weight: FontWeight.w600,
      color: AppColors.grey900,
      height: 1.52,
    );

    return GrammarDetailSectionCard(
      title: 'Ví dụ minh họa',
      icon: Icons.format_quote_rounded,
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < examples.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFFF6FCF8), Color(0xFFFBFEFC)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFD3EEDC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ContextualLookupText.rich(
                  TextSpan(
                    children: buildExampleHighlightSpans(
                      examples[i].sentenceEn,
                      examples[i].highlight,
                      baseStyle: sentenceStyle,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 1,
                  color: AppColors.primary700.withValues(alpha: 0.12),
                ),
                const SizedBox(height: 6),
                Text(
                  examples[i].translationVi,
                  style: designText(
                    _detailBodySize,
                    color: AppColors.grey800,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Unified roadmap card grouping prerequisite topics and next dependent topics
/// with icon-only completion marks and compact row density.
class GrammarRelatedRoadmapSection extends StatelessWidget {
  const GrammarRelatedRoadmapSection({
    super.key,
    required this.prerequisites,
    required this.dependents,
    required this.badgeBuilder,
    required this.onTapTopic,
    this.elevated = false,
  });

  final List<GrammarRelatedTopic> prerequisites;
  final List<GrammarRelatedTopic> dependents;
  final Widget Function(String level) badgeBuilder;
  final ValueChanged<GrammarRelatedTopic> onTapTopic;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final int total = prerequisites.length + dependents.length;
    return GrammarDetailSectionCard(
      title: 'Mạch kiến thức liên quan',
      icon: Icons.alt_route_rounded,
      iconBackground: AppColors.grey50,
      iconColor: AppColors.grey800,
      trailingBadge: '$total bài',
      elevated: elevated,
      children: <Widget>[
        if (prerequisites.isNotEmpty) ...<Widget>[
          _buildSubsectionHeader('Kiến thức cần nắm trước'),
          const SizedBox(height: 8),
          _buildGroupedRows(prerequisites),
        ],
        if (prerequisites.isNotEmpty && dependents.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          Container(height: 1, color: AppColors.grey100),
          const SizedBox(height: 12),
        ],
        if (dependents.isNotEmpty) ...<Widget>[
          _buildSubsectionHeader(
            'Cấu trúc mở rộng tiếp theo',
            countLabel: '${dependents.length} cấu trúc',
          ),
          const SizedBox(height: 8),
          _buildGroupedRows(dependents),
        ],
      ],
    );
  }

  Widget _buildSubsectionHeader(String title, {String? countLabel}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: designText(
              _detailAnnotationSize,
              weight: FontWeight.w700,
              color: AppColors.grey700,
              height: 1.3,
            ),
          ),
        ),
        if (countLabel != null)
          Text(
            countLabel,
            style: designText(
              _detailMetadataSize,
              weight: FontWeight.w700,
              color: AppColors.grey700,
              height: 1.3,
            ),
          ),
      ],
    );
  }

  Widget _buildGroupedRows(List<GrammarRelatedTopic> items) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.grey5,
          borderRadius: BorderRadius.circular(13),
          border: AppBorders.hairline(),
        ),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0) Container(height: 1, color: AppColors.grey100),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey<String>('grammar-related-${items[i].code}'),
                  onTap: () => onTapTopic(items[i]),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 50),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      child: Row(
                        children: <Widget>[
                          badgeBuilder(items[i].cefrLevel),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  items[i].titleVi,
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontSize: _detailAnnotationSize,
                                    height: 1.32,
                                  ),
                                ),
                                if (items[i].titleEn
                                    .trim()
                                    .isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 1),
                                  Text(
                                    items[i].titleEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: _detailMetadataSize,
                                      color: AppColors.grey700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (items[i].learnerStatus == 'COMPLETED')
                            Semantics(
                              label: 'Đã hoàn thành',
                              child: const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.success200,
                              ),
                            )
                          else if (items[i].learnerStatus == 'LOCKED')
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 15,
                              color: AppColors.grey500,
                            ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.grey500,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact pinned bottom practice dock showing a single clear action button.
class GrammarPracticeDock extends StatelessWidget {
  const GrammarPracticeDock({
    super.key,
    required this.lesson,
    required this.horizontalPadding,
    required this.onStart,
  });

  final GrammarLinkedLesson lesson;
  final double horizontalPadding;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final bool isDone = lesson.state == 'COMPLETED';
    final bool isProgress = lesson.state == 'IN_PROGRESS';
    final int mins = lesson.estimatedMinutes;
    final String label = isDone
        ? 'Làm lại bài tập · $mins phút'
        : isProgress
        ? 'Tiếp tục làm bài · $mins phút'
        : 'Làm bài kiểm tra · $mins phút';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLight.withValues(alpha: 0.96),
        border: const Border(top: BorderSide(color: AppColors.grey100)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.grey900.withValues(alpha: 0.06),
            offset: const Offset(0, -4),
            blurRadius: 18,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            10,
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const ValueKey<String>('grammar-start-practice-button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDone
                    ? AppColors.primary700
                    : AppColors.grey900,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: Size.fromHeight(isNarrow ? 44 : 46),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.pill,
                ),
              ),
              onPressed: onStart,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isDone ? Icons.check_rounded : Icons.play_arrow_rounded,
                    size: 18,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.button.copyWith(
                        fontSize: _detailBodySize,
                        color: Colors.white,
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
  }
}
