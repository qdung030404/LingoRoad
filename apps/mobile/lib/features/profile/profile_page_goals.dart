part of 'profile_page.dart';

class _GoalsSummaryCard extends StatelessWidget {
  const _GoalsSummaryCard({
    required this.purpose,
    required this.dailyMinutes,
    required this.preferredKinds,
    required this.isNarrow,
    required this.onEditGoals,
  });

  final String? purpose;
  final int dailyMinutes;
  final List<String> preferredKinds;
  final bool isNarrow;
  final VoidCallback onEditGoals;

  Widget _bentoTile({
    required ConceptGlyph glyph,
    required String label,
    required String value,
    Key? valueKey,
  }) => Container(
    padding: AppSpacing.all13,
    decoration: const BoxDecoration(
      color: ProfilePalette.bentoSurface,
      borderRadius: AppRadius.cardSm,
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: ProfilePalette.paper,
            borderRadius: AppRadius.cardSm,
            border: AppBorders.solid(ProfilePalette.line),
          ),
          alignment: Alignment.center,
          child: ConceptSvgIcon(glyph, size: 19, color: ProfilePalette.accent),
        ),
        AppSpacing.gapW11,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: designText(
                  AppTextSizes.mdSm,
                  weight: FontWeight.w500,
                  color: ProfilePalette.muted,
                  height: 1.2,
                ),
              ),
              AppSpacing.gapH3,
              Text(
                value,
                key: valueKey,
                softWrap: true,
                style:
                    designText(
                      15.5,
                      weight: FontWeight.w700,
                      color: ProfilePalette.ink,
                      height: 1.25,
                    ).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _skillPillarBadge(BuildContext context, String kind, int rank) {
    final isPrimary = rank == 1;
    return Container(
      key: ValueKey('goalSkillBadge-$kind'),
      padding: AppSpacing.tileTallPadding,
      decoration: BoxDecoration(
        color: isPrimary ? AppColors.primary25 : AppColors.grey5,
        borderRadius: AppRadius.cardSm,
        border: AppBorders.solid(
          isPrimary ? AppColors.primary100 : ProfilePalette.line,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isPrimary ? AppColors.primary : AppColors.primary50,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '#$rank',
              style: designText(
                AppTextSizes.xs,
                weight: FontWeight.w800,
                color: isPrimary ? AppColors.white : ProfilePalette.accent,
                height: 1.1,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          AppSpacing.gapW8,
          ConceptSvgIcon(
            learningKindGlyph(kind),
            size: 17,
            color: ProfilePalette.accent,
          ),
          AppSpacing.gapW7,
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                learningKindLabelVi(kind, context.l10n),
                maxLines: 1,
                style: designText(
                  14.5,
                  weight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                  color: ProfilePalette.ink,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKindsGrid(BuildContext context, List<String> orderedKinds) {
    if (orderedKinds.length == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: IntrinsicWidth(
          child: _skillPillarBadge(context, orderedKinds.first, 1),
        ),
      );
    }
    final rows = <Widget>[];
    for (var i = 0; i < orderedKinds.length; i += 2) {
      final left = orderedKinds[i];
      final right = i + 1 < orderedKinds.length ? orderedKinds[i + 1] : null;
      if (rows.isNotEmpty) rows.add(AppSpacing.gapH10);
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _skillPillarBadge(context, left, i + 1)),
              AppSpacing.gapW10,
              Expanded(
                child: right != null
                    ? _skillPillarBadge(context, right, i + 2)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    final seenKinds = <String>{};
    final orderedKinds = [
      for (final kind in preferredKinds)
        if (allPreferredLearningKinds.contains(kind) && seenKinds.add(kind))
          kind,
    ];
    final horizontalPad = isNarrow ? 14.0 : 16.0;
    final purposeTile = _bentoTile(
      glyph: learningPurposeGlyph(purpose ?? 'WORK'),
      label: context.tr('profile.goals.purposeLabel'),
      value: learningPurposeLabelVi(purpose, context.l10n),
      valueKey: const Key('summaryPurposeValue'),
    );
    final durationTile = _bentoTile(
      glyph: ConceptGlyph.clock,
      label: context.tr('profile.goals.durationLabel'),
      value: context.tr(
        'profile.goals.durationPerDay',
        args: {'minutes': dailyMinutes},
      ),
      valueKey: const Key('summaryDurationValue'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionHeader(
          title: context.tr('profile.goals.sectionTitle'),
          trailing: InkWell(
            onTap: onEditGoals,
            borderRadius: AppRadius.tagRadius,
            child: Padding(
              padding: AppSpacing.allXs,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.tr('profile.goals.editAction'),
                    style: designText(
                      AppTextSizes.lg,
                      weight: FontWeight.w700,
                      color: ProfilePalette.accent,
                    ),
                  ),
                  AppSpacing.gapW4,
                  const ConceptSvgIcon(
                    ConceptGlyph.arrow,
                    size: 18,
                    color: ProfilePalette.accent,
                  ),
                ],
              ),
            ),
          ),
        ),
        AppSpacing.gapH12,
        Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardRadius,
            boxShadow: AppShadows.single(
              color: ProfilePalette.heroShadow,
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ),
          child: Material(
            color: ProfilePalette.paper,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.cardRadius,
              side: AppBorders.side(ProfilePalette.heroBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('editLearningGoalsButton'),
              hoverColor: ProfilePalette.hoverTint,
              onTap: onEditGoals,
              child: Padding(
                padding: AppSpacing.all(horizontalPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isNarrow) ...[
                      purposeTile,
                      AppSpacing.gapH10,
                      durationTile,
                    ] else
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: purposeTile),
                            AppSpacing.gapW10,
                            Expanded(child: durationTile),
                          ],
                        ),
                      ),
                    AppSpacing.gapH14,
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: ProfilePalette.line,
                    ),
                    AppSpacing.gapH12,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('profile.goals.preferredSkillsLabel'),
                            style: designText(
                              AppTextSizes.base,
                              weight: FontWeight.w600,
                              color: ProfilePalette.muted,
                            ),
                          ),
                        ),
                        AppSpacing.gapW8,
                        Text(
                          context.tr(
                            'profile.goals.selectedCount',
                            args: {
                              'count': orderedKinds.length,
                              'total': allPreferredLearningKinds.length,
                            },
                          ),
                          style:
                              designText(
                                AppTextSizes.md,
                                weight: FontWeight.w600,
                                color: ProfilePalette.muted,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                    AppSpacing.gapH10,
                    if (orderedKinds.isEmpty)
                      Text(
                        context.tr('profile.goals.noPriority'),
                        style: designText(14.5, color: ProfilePalette.muted),
                      )
                    else
                      _buildKindsGrid(context, orderedKinds),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
