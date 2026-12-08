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
