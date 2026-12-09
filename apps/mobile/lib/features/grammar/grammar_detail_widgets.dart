import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart' show designHeading, designText;
import '../../shared/learning_detail_header.dart';
import 'grammar_repository.dart';

part 'grammar_detail_sections.dart';


const double _detailHeadingSize = 17;
const double _detailBodySize = AppTextSizes.xl;
const double _detailAnnotationSize = AppTextSizes.base;
const double _detailMetadataSize = AppTextSizes.mdSm;
const Color _detailWarningText = AppColors.amber920;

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

  final AppLocalizations l10n = AppLocalizations.current;
  final List<({String token, RegExp pattern, String label})>
  catalog = <({String token, RegExp pattern, String label})>[
    (
      token: 'S',
      pattern: RegExp(r'\bS\b'),
      label: l10n.tr('grammar.detail.legendSubject'),
    ),
    (
      token: 'V_bare',
      pattern: RegExp(r'\bV_bare\b'),
      label: l10n.tr('grammar.detail.legendBareVerb'),
    ),
    (
      token: 'V(s/es)',
      pattern: RegExp(r'V\(s/es\)'),
      label: l10n.tr('grammar.detail.legendSingularVerb'),
    ),
    (
      token: 'N/Adj',
      pattern: RegExp(r'\bN/Adj\b'),
      label: l10n.tr('grammar.detail.legendNounAdj'),
    ),
    (
      token: 'V2/ed',
      pattern: RegExp(r'\bV2/ed\b'),
      label: l10n.tr('grammar.detail.legendPastVerb'),
    ),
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

  static const Color _topGreen = AppColors.emeraldDeep800;
  static const Color _midGreen = AppColors.emeraldDeep400;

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
                AppColors.emeraldSage,
                AppColors.emeraldMint240,
                AppColors.mint160,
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
            colors: <Color>[
              AppColors.heroGlowMint25,
              AppColors.heroGlowMint00,
            ],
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
    final double hPad = isNarrow ? AppSpacing.s12 : AppSpacing.md;

    return Padding(
      padding: AppSpacing.fromLTRB(hPad, AppSpacing.s6, hPad, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (detail.parent != null) ...<Widget>[
                Container(
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.s10,
                    vertical: AppSpacing.s3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white16,
                    borderRadius: AppRadius.pill,
                    border: AppBorders.solid(AppColors.white28),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.menu_book_outlined,
                        size: 13,
                        color: AppColors.white,
                      ),
                      AppSpacing.gapW5,
                      Flexible(
                        child: Text(
                          detail.parent!.titleVi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            AppTextSizes.sm,
                            weight: FontWeight.w600,
                            color: AppColors.white,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapH8,
              ],
              Text(
                detail.titleVi,
                textAlign: TextAlign.center,
                style: learningDetailTitleStyle(context),
              ),
              if (detail.titleEn.trim().isNotEmpty) ...<Widget>[
                AppSpacing.gapH3,
                Text(
                  detail.titleEn,
                  textAlign: TextAlign.center,
                  style: designText(
                    AppTextSizes.lg,
                    weight: FontWeight.w600,
                    color: AppColors.mint185,
                    height: 1.3,
                  ),
                ),
              ],
              if (detail.summaryVi.trim().isNotEmpty) ...<Widget>[
                AppSpacing.gapH6,
                Text(
                  detail.summaryVi,
                  textAlign: TextAlign.center,
                  style:
                      designText(
                        AppTextSizes.lg,
                        weight: FontWeight.w500,
                        color: AppColors.white92,
                        height: 1.4,
                      ).copyWith(
                        shadows: const <Shadow>[
                          Shadow(
                            color: AppColors.forestCanopy18,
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
        ? AppSpacing.cardCompactPadding
        : AppSpacing.all14;

    return Container(
      padding: pad,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: AppBorders.subtle,
        boxShadow: elevated
            ? AppShadows.single(
                color: AppColors.emeraldDeep850.withValues(alpha: 0.09),
                offset: const Offset(0, 5),
                blurRadius: 15,
              )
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
                  borderRadius: AppRadius.smRadius,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: iconColor),
              ),
              AppSpacing.gapW9,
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
                AppSpacing.gapW8,
                Container(
                  padding: AppSpacing.pillSmPadding,
                  decoration: const BoxDecoration(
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
          AppSpacing.gapH12,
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

  static const Color _blueBg = AppColors.blue60;
  static const Color _blueFg = AppColors.blue650;

  ({String sign, Color bg, Color border, Color signBg, Color labelColor})
  _paletteForForm(String form) => switch (form) {
    'NEGATIVE' => (
      sign: '−',
      bg: AppColors.error5,
      border: AppColors.error30,
      signBg: AppColors.error0,
      labelColor: AppColors.error200,
    ),
    'QUESTION' => (
      sign: '?',
      bg: AppColors.slate5,
      border: AppColors.blue200,
      signBg: _blueBg,
      labelColor: _blueFg,
    ),
    'NOTE' => (
      sign: 'i',
      bg: AppColors.amber5,
      border: AppColors.amber120,
      signBg: AppColors.warning0,
      labelColor: _detailWarningText,
    ),
    _ => (
      sign: '+',
      bg: AppColors.mint10,
      border: AppColors.mint190,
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
      title: context.tr('grammar.detail.formulasTitle'),
      icon: Icons.functions_rounded,
      trailingBadge: context.tr(
        'grammar.detail.formulasCount',
        args: <String, Object?>{'count': formulas.length},
      ),
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < formulas.length; i++) ...<Widget>[
          if (i > 0) AppSpacing.gapH10,
          _buildFormulaItem(formulas[i], formulaStyle),
        ],
        if (legend.isNotEmpty) ...<Widget>[
          AppSpacing.gapH8,
          Container(
            width: double.infinity,
            padding: AppSpacing.symmetric(
              horizontal: AppSpacing.s11,
              vertical: AppSpacing.s9,
            ),
            decoration: const BoxDecoration(
              color: AppColors.grey25,
              borderRadius: AppRadius.smRadius,
              border: AppBorders.subtle,
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  context.tr('grammar.detail.legendLabel'),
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
                        padding: AppSpacing.symmetric(
                          horizontal: AppSpacing.s5,
                          vertical: AppSpacing.s1,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.primary25,
                          borderRadius: AppRadius.badgeSmRadius,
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
                      AppSpacing.gapW4,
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
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s11,
      ),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: AppRadius.mdRadius,
        border: AppBorders.solid(palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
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
              AppSpacing.gapW7,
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
          AppSpacing.gapH6,
          for (int b = 0; b < branches.length; b++) ...<Widget>[
            if (b > 0) ...<Widget>[
              AppSpacing.gapH4,
              const _DashedRuleDivider(),
              AppSpacing.gapH4,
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
            AppSpacing.gapH8,
            Container(
              width: double.infinity,
              padding: AppSpacing.symmetric(
                horizontal: AppSpacing.s9,
                vertical: AppSpacing.s7,
              ),
              decoration: const BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.controlSmRadius,
                border: AppBorders.subtle,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: AppSpacing.top1,
                    child: Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 14,
                      color: AppColors.primary700,
                    ),
                  ),
                  AppSpacing.gapW6,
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

