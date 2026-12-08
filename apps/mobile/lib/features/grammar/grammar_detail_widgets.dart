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

part 'grammar_detail_sections.dart';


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

