part of 'grammar_detail_widgets.dart';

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
      title: context.tr('grammar.detail.usageTitle'),
      icon: Icons.lightbulb_outline_rounded,
      iconBackground: AppColors.warning0,
      iconColor: AppColors.warning300,
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < notes.length; i++) ...<Widget>[
          if (i > 0) AppSpacing.gapH10,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
                margin: AppSpacing.top1,
                decoration: const BoxDecoration(
                  color: AppColors.primary25,
                  borderRadius: AppRadius.chipSmRadius,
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
              AppSpacing.gapW9,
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
            AppSpacing.gapH9,
            Container(
              width: double.infinity,
              padding: AppSpacing.tileSmPadding,
              decoration: const BoxDecoration(
                color: AppColors.grey25,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.subtle,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.tr('grammar.detail.signalWords'),
                    style: designText(
                      _detailAnnotationSize,
                      weight: FontWeight.w700,
                      color: AppColors.grey800,
                      height: 1.3,
                    ),
                  ),
                  AppSpacing.gapH7,
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final String word in notes[i].signalWords)
                        Container(
                          padding: AppSpacing.chipMdPadding,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight,
                            borderRadius: AppRadius.tagRadius,
                            border: AppBorders.solid(AppColors.mint210),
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
            AppSpacing.gapH9,
            Container(
              width: double.infinity,
              padding: AppSpacing.symmetric(
                horizontal: AppSpacing.s11,
                vertical: AppSpacing.s10,
              ),
              decoration: const BoxDecoration(
                color: AppColors.warning0,
                borderRadius: AppRadius.cardSm,
                border: AppBorders.warningSoft,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    margin: AppSpacing.top1,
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
                  AppSpacing.gapW9,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.tr('grammar.detail.commonMistake'),
                          style: designText(
                            _detailAnnotationSize,
                            weight: FontWeight.w700,
                            color: _detailWarningText,
                            height: 1.35,
                          ),
                        ),
                        AppSpacing.gapH2,
                        ContextualLookupText.plain(
                          notes[i].commonMistakeVi!,
                          style: designText(
                            _detailBodySize,
                            color: AppColors.amber980,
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
      title: context.tr('grammar.detail.examplesTitle'),
      icon: Icons.format_quote_rounded,
      elevated: elevated,
      children: <Widget>[
        for (int i = 0; i < examples.length; i++) ...<Widget>[
          if (i > 0) AppSpacing.gapH9,
          Container(
            width: double.infinity,
            padding: AppSpacing.tileTallPadding,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[AppColors.mint25, AppColors.mint5],
              ),
              borderRadius: AppRadius.cardCompactRadius,
              border: AppBorders.solid(AppColors.mint180),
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
                AppSpacing.gapH6,
                Container(
                  height: 1,
                  color: AppColors.primary700.withValues(alpha: 0.12),
                ),
                AppSpacing.gapH6,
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
      title: context.tr('grammar.detail.roadmapTitle'),
      icon: Icons.alt_route_rounded,
      iconBackground: AppColors.grey50,
      iconColor: AppColors.grey800,
      trailingBadge: context.tr(
        'grammar.detail.roadmapCount',
        args: <String, Object?>{'count': total},
      ),
      elevated: elevated,
      children: <Widget>[
        if (prerequisites.isNotEmpty) ...<Widget>[
          _buildSubsectionHeader(
            context.tr('grammar.detail.prerequisitesHeader'),
          ),
          AppSpacing.gapH8,
          _buildGroupedRows(prerequisites),
        ],
        if (prerequisites.isNotEmpty && dependents.isNotEmpty) ...<Widget>[
          AppSpacing.gapH14,
          Container(height: 1, color: AppColors.grey100),
          AppSpacing.gapH12,
        ],
        if (dependents.isNotEmpty) ...<Widget>[
          _buildSubsectionHeader(
            context.tr('grammar.detail.dependentsHeader'),
            countLabel: context.tr(
              'grammar.detail.dependentsCount',
              args: <String, Object?>{'count': dependents.length},
            ),
          ),
          AppSpacing.gapH8,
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
      borderRadius: AppRadius.cardCompactRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.grey5,
          borderRadius: AppRadius.cardCompactRadius,
          border: AppBorders.hairline(),
        ),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0) Container(height: 1, color: AppColors.grey100),
              Material(
                color: AppColors.transparent,
                child: InkWell(
                  key: ValueKey<String>('grammar-related-${items[i].code}'),
                  onTap: () => onTapTopic(items[i]),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 50),
                    child: Padding(
                      padding: AppSpacing.symmetric(
                        horizontal: AppSpacing.s11,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: <Widget>[
                          badgeBuilder(items[i].cefrLevel),
                          AppSpacing.gapW9,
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
                                  AppSpacing.gapH1,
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
                          AppSpacing.gapW6,
                          if (items[i].learnerStatus == 'COMPLETED')
                            Semantics(
                              label: AppLocalizations.current.tr(
                                'grammar.detail.statusCompleted',
                              ),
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
                          AppSpacing.gapW2,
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
    final String label = context.tr(
      isDone
          ? 'grammar.detail.practiceRetry'
          : isProgress
          ? 'grammar.detail.practiceResume'
          : 'grammar.detail.practiceStart',
      args: <String, Object?>{'minutes': mins},
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLight.withValues(alpha: 0.96),
        border: const Border(top: AppBorders.subtleSide),
        boxShadow: AppShadows.bottomBar,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: AppSpacing.fromLTRB(
            horizontalPadding,
            AppSpacing.sm,
            horizontalPadding,
            AppSpacing.s10,
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const ValueKey<String>('grammar-start-practice-button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDone
                    ? AppColors.primary700
                    : AppColors.grey900,
                foregroundColor: AppColors.white,
                elevation: 0,
                minimumSize: Size.fromHeight(isNarrow ? 44 : 46),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: AppSpacing.symmetric(
                  horizontal: AppSpacing.s14,
                  vertical: AppSpacing.sm,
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
                  AppSpacing.gapW7,
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.button.copyWith(
                        fontSize: _detailBodySize,
                        color: AppColors.white,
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
