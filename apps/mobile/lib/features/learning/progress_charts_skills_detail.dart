part of 'progress_charts_widgets.dart';

extension _ProgressSkillsCardDetail on _ProgressSkillsCardState {
  Widget _buildVocabSeparatedSection(ProgressSkillStat vocab) {
    final pal = progressSkillThemeFor(vocab.skillKey, metGoal: vocab.metTarget);
    final bool hasData = vocab.hasData;
    final bool practicedNoScore = vocab.isPracticedWithoutScore;
    final bool activeVisual = hasData || practicedNoScore;
    final int score = (vocab.score ?? 0).clamp(0, 100);
    final String countMeta = vocab.countLabel ?? '${vocab.attemptsCount} từ';

    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Column(
      key: const Key('progressVocabSeparatedSection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, thickness: 1, color: ProgressPalette.slate100),
        const SizedBox(height: 14),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const ValueKey('progressSkillRow_VOCABULARY'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => _setState(() => _vocabSelected = !_vocabSelected),
            child: AnimatedContainer(
              duration: animDur,
              curve: Curves.easeOutCubic,
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _vocabSelected ? pal.cardTint : ProgressPalette.slate25,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _vocabSelected
                      ? pal.stripe
                      : activeVisual
                      ? pal.badgeBorder
                      : ProgressPalette.slate200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: activeVisual
                              ? pal.iconBg
                              : ProgressPalette.slate50,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          pal.icon,
                          size: 21,
                          color: activeVisual
                              ? pal.accent
                              : ProgressPalette.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ghi nhớ từ vựng',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designHeading(
                                14.5,
                                color: ProgressPalette.ink,
                                height: 1.2,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              activeVisual
                                  ? 'Tiến độ SRS · $countMeta'
                                  : 'Ôn tập theo hệ thống SRS',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                12,
                                weight: FontWeight.w500,
                                color: ProgressPalette.inkSecondary,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (hasData)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: ProgressTonePill(
                              label: vocab.formattedScore,
                              backgroundColor: ProgressPalette.white,
                              borderColor: pal.badgeBorder,
                              textColor: pal.accent,
                            ),
                          ),
                        )
                      else if (practicedNoScore)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 168),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: ProgressTonePill(
                              label: 'Đã luyện · Chưa có điểm',
                              tone: ProgressPillTone.emerald,
                            ),
                          ),
                        )
                      else
                        const ProgressTonePill(
                          label: 'Chưa luyện',
                          tone: ProgressPillTone.neutral,
                        ),
                    ],
                  ),
                  if (hasData) ...[
                    const SizedBox(height: 11),
                    ProgressAnimatedBar(
                      value: score / 100.0,
                      minHeight: 7,
                      backgroundColor: pal.trackBg,
                      color: pal.stripe,
                    ),
                  ],
                  ProgressAnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    child: AnimatedSwitcher(
                      duration: animDur,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _vocabSelected
                          ? Padding(
                              key: const ValueKey('vocabExpandedStrip'),
                              padding: const EdgeInsets.only(top: 11),
                              child: Column(
                                children: [
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: pal.badgeBorder.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          hasData
                                              ? 'Từ vựng · $score% đã thuộc'
                                              : 'Từ vựng · Chưa ôn tập',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: designText(
                                            12.5,
                                            weight: FontWeight.w600,
                                            color: ProgressPalette.inkSecondary,
                                            height: 1.25,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ProgressActionPillButton(
                                        label: '${vocab.ctaLabel} →',
                                        elevatedOutline: true,
                                        onPressed:
                                            widget.onPracticeSkill == null
                                            ? null
                                            : () => widget.onPracticeSkill!(
                                                'VOCABULARY',
                                              ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(
                              key: ValueKey('vocabCollapsedStrip'),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactRadarDetailCard(ProgressSkillStat sel) {
    final pal = progressSkillThemeFor(
      sel.skillKey,
      metGoal: sel.metTarget,
      score: sel.hasData ? sel.score : null,
    );
    final int score = (sel.score ?? 0).clamp(0, 100);
    final String pillText = sel.isVocabularySrs
        ? 'SRS · Đã thuộc $score%'
        : (sel.skillKey == 'WRITING' || sel.skillKey == 'SPEAKING')
        ? 'Đã chấm ${sel.attemptsCount} bài'
        : 'Gợi ý luyện ${sel.adaptiveLabel ?? (sel.cefr ?? widget.targetCefr)}';
    final String countText =
        sel.countLabel ??
        (sel.isVocabularySrs
            ? '${sel.attemptsCount} từ đã ôn'
            : '${sel.attemptsCount} bài đã làm');
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget headerContent = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AnimatedContainer(
          key: const Key('progressSkillDetailIcon'),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: pal.iconBg,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(pal.icon, size: 24, color: pal.accent),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pal.fullName,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: designHeading(
                  15,
                  color: ProgressPalette.ink,
                  height: 1.2,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ProgressTonePill(
                      key: sel.skillKey == 'READING'
                          ? const Key('progressRecommendedLevel')
                          : null,
                      label: pillText,
                      backgroundColor: ProgressPalette.white,
                      borderColor: pal.badgeBorder,
                      textColor: pal.accent,
                    ),
                  ),
                  if (sel.isLowSample)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ProgressTonePill(
                        label: 'Ít dữ liệu · ${sel.attemptsCount}/3 bài',
                        tone: ProgressPillTone.warn,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              sel.formattedScore,
              maxLines: 1,
              softWrap: false,
              style:
                  designHeading(
                    sel.isVocabularySrs ? 16 : 22,
                    color: pal.accent,
                    height: 1.05,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ),
      ],
    );

    return AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: pal.cardTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.badgeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reduceMotion)
            headerContent
          else
            AnimatedBuilder(
              animation: _detailCtrl,
              builder: (context, child) {
                final double t = Curves.easeOutCubic.transform(
                  _detailCtrl.value,
                );
                return Opacity(
                  opacity: 0.35 + 0.65 * t,
                  child: Transform.translate(
                    offset: Offset(0, 4.0 * (1.0 - t)),
                    child: child,
                  ),
                );
              },
              child: headerContent,
            ),
          const SizedBox(height: 11),
          LayoutBuilder(
            builder: (context, constraints) {
              final double w = constraints.maxWidth;
              final double midX = (w * 0.50 - 2.0).clamp(
                0.0,
                math.max(0.0, w - 4.0),
              );
              final double targetX =
                  (w * (sel.targetScore.clamp(0, 100) / 100.0) - 2.0).clamp(
                    0.0,
                    math.max(0.0, w - 4.0),
                  );
              Widget buildTick(Key tickKey, double left) => Positioned(
                key: tickKey,
                left: left,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 4,
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: ProgressPalette.white.withValues(alpha: 0.92),
                    borderRadius: AppRadius.pill,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ProgressPalette.inkSecondary.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 14,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      clipBehavior: Clip.none,
                      children: [
                        ProgressAnimatedBar(
                          value: score / 100.0,
                          minHeight: 8,
                          backgroundColor: pal.trackBg,
                          color: pal.stripe,
                        ),
                        if (!sel.isVocabularySrs)
                          buildTick(const Key('progressSkillTick50'), midX),
                        buildTick(const Key('progressSkillTick80'), targetX),
                      ],
                    ),
                  ),
                  if (!sel.isVocabularySrs) ...[
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 13,
                      width: w,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: (w * 0.50 - 10).clamp(
                              0.0,
                              math.max(0.0, w - 20),
                            ),
                            child: Text(
                              '50',
                              style:
                                  designText(
                                    10.5,
                                    weight: FontWeight.w700,
                                    color: ProgressPalette.inkTertiary,
                                    height: 1.1,
                                  ).copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          Positioned(
                            left:
                                (w * (sel.targetScore.clamp(0, 100) / 100.0) -
                                        10)
                                    .clamp(0.0, math.max(0.0, w - 20)),
                            child: Text(
                              '${sel.targetScore}',
                              style:
                                  designText(
                                    10.5,
                                    weight: FontWeight.w700,
                                    color: ProgressPalette.inkSecondary,
                                    height: 1.1,
                                  ).copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  countText,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    12.5,
                    weight: FontWeight.w600,
                    color: ProgressPalette.inkSecondary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ProgressActionPillButton(
                key: const Key('progressSkillPracticeBtn'),
                label: '${sel.ctaLabel} →',
                elevatedOutline: true,
                onPressed: widget.onPracticeSkill == null
                    ? null
                    : () => widget.onPracticeSkill!(sel.skillKey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHonestSkillRow(
    ProgressSkillStat item,
    int index,
    bool selected,
  ) {
    final pal = progressSkillThemeFor(
      item.skillKey,
      metGoal: item.metTarget,
      score: item.hasData ? item.score : null,
    );
    final bool hasData = item.hasData;
    final bool practicedNoScore = item.isPracticedWithoutScore;
    final bool activeVisual = hasData || practicedNoScore;
    final int score = (item.score ?? 0).clamp(0, 100);
    final String countMeta = item.countLabel ?? '${item.attemptsCount} bài';
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.cardSm,
      child: InkWell(
        key: ValueKey('progressSkillRow_${item.skillKey}'),
        borderRadius: AppRadius.cardSm,
        onTap: () => _selectSkillIndex(index),
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? pal.cardTint : ProgressPalette.white,
            borderRadius: AppRadius.cardSm,
            border: Border.all(
              color: selected ? pal.stripe : ProgressPalette.slate100,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: activeVisual
                          ? pal.iconBg
                          : ProgressPalette.slate50,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      pal.icon,
                      size: 14,
                      color: activeVisual
                          ? pal.accent
                          : ProgressPalette.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            pal.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              14,
                              color: ProgressPalette.ink,
                              height: 1.2,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (activeVisual) ...[
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '· $countMeta',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: designText(
                                12,
                                color: ProgressPalette.inkTertiary,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasData)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          item.formattedScore,
                          maxLines: 1,
                          softWrap: false,
                          style:
                              designHeading(
                                item.isVocabularySrs ? 13.5 : 16,
                                color: pal.accent,
                                height: 1.15,
                              ).copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    )
                  else if (practicedNoScore)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 168),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: ProgressTonePill(
                          label: 'Đã luyện · Chưa có điểm',
                          tone: ProgressPillTone.emerald,
                        ),
                      ),
                    )
                  else
                    const ProgressTonePill(
                      label: 'Chưa luyện',
                      tone: ProgressPillTone.neutral,
                    ),
                ],
              ),
              if (hasData) ...[
                const SizedBox(height: 6),
                ProgressAnimatedBar(
                  value: score / 100.0,
                  minHeight: 7,
                  backgroundColor: pal.trackBg,
                  color: pal.stripe,
                ),
                if (item.isLowSample) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ProgressTonePill(
                        label: 'Ít dữ liệu · ${item.attemptsCount} bài',
                        tone: ProgressPillTone.warn,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactActionStrip(ProgressSkillStat sel) {
    final pal = progressSkillThemeFor(sel.skillKey);
    final String leftText;
    if (sel.isVocabularySrs) {
      leftText = sel.hasData
          ? 'Từ vựng · ${(sel.score ?? 0).clamp(0, 100)}% đã thuộc'
          : 'Từ vựng · Chưa ôn tập';
    } else if (sel.isPracticedWithoutScore) {
      leftText = '${pal.label} · Đã luyện · Chưa có điểm';
    } else if (!sel.hasData) {
      leftText = '${pal.label} · Chưa luyện';
    } else if (sel.skillKey == 'WRITING' || sel.skillKey == 'SPEAKING') {
      leftText = sel.isLowSample
          ? '${pal.label} · Ít dữ liệu (${sel.attemptsCount}/3 bài)'
          : '${pal.label} · Đã chấm ${sel.attemptsCount} bài';
    } else {
      final String levelLabel =
          sel.adaptiveLabel ?? (sel.cefr ?? widget.targetCefr);
      leftText = sel.isLowSample
          ? '${pal.label} · Gợi ý luyện $levelLabel · Ít dữ liệu'
          : '${pal.label} · Gợi ý luyện $levelLabel';
    }
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget stripRow = Row(
      children: [
        Expanded(
          child: Text(
            leftText,
            key: sel.skillKey == 'READING'
                ? const Key('progressRecommendedLevel')
                : null,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: designHeading(
              13.5,
              color: ProgressPalette.ink,
              height: 1.25,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        ProgressActionPillButton(
          label: '${sel.ctaLabel} →',
          elevatedOutline: true,
          onPressed: widget.onPracticeSkill == null
              ? null
              : () => widget.onPracticeSkill!(sel.skillKey),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: ProgressPalette.slate25,
        borderRadius: AppRadius.cardSm,
        border: Border.all(color: ProgressPalette.slate100),
      ),
      child: reduceMotion
          ? stripRow
          : AnimatedBuilder(
              animation: _detailCtrl,
              builder: (context, child) {
                final double t = Curves.easeOutCubic.transform(
                  _detailCtrl.value,
                );
                return Opacity(
                  opacity: 0.4 + 0.6 * t,
                  child: Transform.translate(
                    offset: Offset(0, 3.0 * (1.0 - t)),
                    child: child,
                  ),
                );
              },
              child: stripRow,
            ),
    );
  }
}
