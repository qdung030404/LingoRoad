part of 'profile_page.dart';

class _ProfileHeroBackdrop extends StatelessWidget {
  const _ProfileHeroBackdrop();

  @override
  Widget build(BuildContext context) => const Stack(
    fit: StackFit.expand,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.emeraldDeep700,
              AppColors.emeraldDeep500,
              AppColors.emeraldDeep300,
              AppColors.emeraldSoft520,
              AppColors.emeraldMint340,
              AppColors.mint195,
              AppColors.mint100,
              ProfilePalette.background,
            ],
            stops: [0.0, 0.24, 0.43, 0.57, 0.71, 0.84, 0.93, 1.0],
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.72, -0.82),
            radius: 0.72,
            colors: [AppColors.heroGlowMint21, AppColors.heroGlowMint00],
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.78, -0.88),
            radius: 0.68,
            colors: [
              AppColors.emeraldDeepShadow16,
              AppColors.emeraldDeepShadow00,
            ],
          ),
        ),
      ),
    ],
  );
}

class _HeroTopBar extends StatelessWidget {
  const _HeroTopBar({
    required this.canPop,
    required this.onBack,
  });

  final bool canPop;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpacing.fromLTRB(
      AppSpacing.sm,
      AppSpacing.s6,
      AppSpacing.sm,
      AppSpacing.xs,
    ),
    child: SizedBox(
      height: 48,
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: canPop
                ? IconButton(
                    tooltip: context.tr('profile.hero.backTooltip'),
                    padding: AppSpacing.zero,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: onBack,
                    icon: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ProfilePalette.heroGlassBg,
                        shape: BoxShape.circle,
                        border: AppBorders.solid(
                          ProfilePalette.heroGlassBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const ConceptSvgIcon(
                        ConceptGlyph.back,
                        size: 21,
                        color: ProfilePalette.heroTextPrimary,
                      ),
                    ),
                  )
                : null,
          ),
          Expanded(
            child: Text(
              context.tr('profile.hero.title'),
              textAlign: TextAlign.center,
              style: designText(
                20,
                weight: FontWeight.w700,
                color: ProfilePalette.heroTextPrimary,
              ).copyWith(letterSpacing: -0.4),
            ),
          ),
          AppSpacing.gapXxl,
        ],
      ),
    ),
  );
}

class _CenteredIdentityHero extends StatelessWidget {
  const _CenteredIdentityHero({
    required this.displayName,
    required this.email,
    required this.avatarUrl,
    required this.isGoogle,
    required this.isNarrow,
    required this.savingAvatar,
    required this.onChangeAvatar,
    required this.onStartEdit,
  });

  final String displayName;
  final String email;
  final String? avatarUrl;
  final bool isGoogle;
  final bool isNarrow;
  final bool savingAvatar;
  final VoidCallback onChangeAvatar;
  final VoidCallback onStartEdit;

  Widget _initialAvatar(double size) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: ProfilePalette.avatarBg,
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: Text(
      displayName.isNotEmpty ? displayName[0].toUpperCase() : 'L',
      style: designHeading(
        isNarrow ? 24 : 28,
        color: ProfilePalette.heroGradientStart,
      ).copyWith(fontWeight: FontWeight.w800),
    ),
  );

  Widget _avatarButton(BuildContext context) {
    final size = isNarrow ? 72.0 : 82.0;
    final trimmed = avatarUrl?.trim() ?? '';
    return Semantics(
      button: true,
      label: context.tr('profile.hero.changeAvatarLabel'),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          key: const Key('changeAvatarButton'),
          customBorder: const CircleBorder(),
          onTap: savingAvatar ? null : onChangeAvatar,
          child: Tooltip(
            message: context.tr('profile.hero.changeAvatarLabel'),
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: ProfilePalette.avatarBg,
                      shape: BoxShape.circle,
                      border: AppBorders.solid(AppColors.white, width: 3),
                      boxShadow: AppShadows.single(
                        color: AppColors.grey900.withValues(alpha: 0.18),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ClipOval(
                      child: trimmed.isNotEmpty
                          ? Image.network(
                              trimmed,
                              width: size,
                              height: size,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _initialAvatar(size),
                            )
                          : _initialAvatar(size),
                    ),
                  ),
                  if (savingAvatar)
                    Container(
                      width: size,
                      height: size,
                      decoration: const BoxDecoration(
                        color: AppColors.overlayPopup,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: ProfilePalette.ink,
                        shape: BoxShape.circle,
                        border: AppBorders.solid(AppColors.white, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: const ConceptSvgIcon(
                        ConceptGlyph.camera,
                        size: 14,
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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      _avatarButton(context),
      AppSpacing.gapH12,
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              displayName.isEmpty
                  ? context.tr('profile.hero.defaultName')
                  : displayName,
              key: const Key('profileDisplayName'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: designHeading(
                isNarrow ? 22 : 25,
                color: ProfilePalette.heroTextPrimary,
                height: 1.25,
              ).copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
            ),
          ),
          IconButton(
            key: const Key('editIdentityButton'),
            tooltip: context.tr('profile.hero.editNameTooltip'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: AppSpacing.zero,
            onPressed: onStartEdit,
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: ProfilePalette.heroGlassBg,
                shape: BoxShape.circle,
                border: AppBorders.solid(ProfilePalette.heroGlassBorder),
              ),
              alignment: Alignment.center,
              child: const ConceptSvgIcon(
                ConceptGlyph.pen,
                size: 15,
                color: ProfilePalette.heroTextPrimary,
              ),
            ),
          ),
        ],
      ),
      Row(
        key: const Key('profileEmailProviderRow'),
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: isGoogle
                ? context.tr('profile.hero.googleAccountLabel')
                : context.tr('profile.hero.emailAccountLabel'),
            child: KeyedSubtree(
              key: const Key('profileProviderIcon'),
              child: isGoogle
                  ? Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const FigmaAsset('google/imgLogos', size: 13),
                    )
                  : const ConceptSvgIcon(
                      ConceptGlyph.mail,
                      size: 16,
                      color: ProfilePalette.heroTextMuted,
                    ),
            ),
          ),
          AppSpacing.gapW6,
          Flexible(
            child: Text(
              email.isEmpty
                  ? (isGoogle
                        ? context.tr('profile.hero.providerGoogle')
                        : context.tr('profile.hero.providerEmail'))
                  : email,
              textAlign: TextAlign.center,
              softWrap: true,
              style: designText(
                isNarrow ? 13.5 : 15,
                weight: FontWeight.w500,
                color: ProfilePalette.heroTextMuted,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _ProfileStatsStrip extends StatelessWidget {
  const _ProfileStatsStrip({
    required this.rememberedWords,
    required this.completedLessons,
    required this.dailyMinutes,
    required this.isNarrow,
  });

  final int rememberedWords;
  final int completedLessons;
  final int dailyMinutes;
  final bool isNarrow;

  Widget _statCell({
    required String value,
    required String label,
    Color valueColor = ProfilePalette.ink,
  }) => Expanded(
    child: Padding(
      padding: AppSpacing.symmetric(
        horizontal: isNarrow ? AppSpacing.xs : AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style:
                  designHeading(
                    isNarrow ? AppTextSizes.headline : 23,
                    color: valueColor,
                    height: 1.15,
                  ).copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          AppSpacing.gapH4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: designText(
                isNarrow ? AppTextSizes.sm : AppTextSizes.md,
                weight: FontWeight.w600,
                color: ProfilePalette.muted,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('profileStatsStrip'),
    padding: AppSpacing.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.s14,
    ),
    decoration: BoxDecoration(
      color: ProfilePalette.paper,
      borderRadius: AppRadius.cardRadius,
      border: AppBorders.solid(ProfilePalette.heroBorder),
      boxShadow: AppShadows.single(
        color: ProfilePalette.heroShadow,
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ),
    child: IntrinsicHeight(
      child: Row(
        children: [
          _statCell(
            value: '$rememberedWords',
            label: context.tr('profile.hero.statWords'),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: ProfilePalette.line),
          _statCell(
            value: '$completedLessons',
            label: context.tr('profile.hero.statLessons'),
            valueColor: ProfilePalette.accent,
          ),
          const VerticalDivider(width: 1, thickness: 1, color: ProfilePalette.line),
          _statCell(
            value: context.tr(
              'profile.hero.statMinutesValue',
              args: {'minutes': dailyMinutes},
            ),
            label: context.tr('profile.hero.statMinutesLabel'),
          ),
        ],
      ),
    ),
  );
}

class ProfileSectionHeader extends StatelessWidget {
  const ProfileSectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Text(
          title,
          style: designHeading(21, color: ProfilePalette.ink).copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
      ),
      if (trailing != null) ...[
        AppSpacing.gapW8,
        trailing!,
      ],
    ],
  );
}

class _CefrOverviewCard extends StatelessWidget {
  const _CefrOverviewCard({
    required this.hasPlacement,
    required this.placementCefr,
    required this.currentCefr,
    required this.placementSkills,
    required this.readingSnap,
    required this.targetCefr,
    required this.isNarrow,
    required this.onViewPlacement,
    required this.onStartPlacement,
    this.levelUpOverview,
    this.onOpenLevelUp,
  });

  final bool hasPlacement;
  final String? placementCefr;
  final String? currentCefr;
  final Json? placementSkills;
  final Json? readingSnap;
  final String targetCefr;
  final bool isNarrow;
  final VoidCallback? onViewPlacement;
  final VoidCallback onStartPlacement;
  final LevelUpOverview? levelUpOverview;
  final VoidCallback? onOpenLevelUp;

  String _gapPillLabel(BuildContext context) {
    if (!hasPlacement || currentCefr == null) {
      return context.tr(
        'profile.cefr.gapTargetOnly',
        args: {'target': targetCefr},
      );
    }
    final inIdx = allCefrLevels.indexOf(currentCefr!.trim().toUpperCase());
    final tgtIdx = allCefrLevels.indexOf(targetCefr.trim().toUpperCase());
    if (inIdx >= 0 && tgtIdx > inIdx) {
      return context.tr(
        'profile.cefr.gapSteps',
        args: {
          'from': currentCefr!,
          'to': targetCefr,
          'steps': tgtIdx - inIdx,
        },
      );
    }
    return context.tr(
      'profile.cefr.gapReached',
      args: {'target': targetCefr},
    );
  }

  Widget _gapPill(BuildContext context) => Container(
    padding: AppSpacing.symmetric(
      horizontal: AppSpacing.s12,
      vertical: AppSpacing.s6,
    ),
    decoration: BoxDecoration(
      color: hasPlacement
          ? ProfilePalette.cefrGapBg
          : ProfilePalette.cefrChipBg,
      borderRadius: AppRadius.tagRadius,
      border: hasPlacement
          ? AppBorders.solid(ProfilePalette.cefrGapBorder)
          : null,
    ),
    child: Text(
      _gapPillLabel(context),
      style:
          designText(
            AppTextSizes.mdSm,
            weight: FontWeight.w700,
            color: hasPlacement
                ? ProfilePalette.accent
                : ProfilePalette.cefrChipFg,
            height: 1.15,
          ).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ProfileSectionHeader(
        title: context.tr('profile.cefr.overviewTitle'),
        trailing: _gapPill(context),
      ),
      AppSpacing.gapH12,
      Container(
        key: const Key('cefrOverviewCard'),
        padding: isNarrow ? AppSpacing.all14 : AppSpacing.allMd,
        decoration: BoxDecoration(
          color: ProfilePalette.paper,
          borderRadius: AppRadius.cardRadius,
          border: AppBorders.solid(ProfilePalette.heroBorder),
          boxShadow: AppShadows.single(
            color: ProfilePalette.heroShadow,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CefrRoadChart(
              hasPlacement: hasPlacement,
              inputLevel: currentCefr,
              showCurrentLabel: currentCefr != placementCefr,
              targetLevel: targetCefr,
            ),
            if (!hasPlacement) ...[
              AppSpacing.gapH12,
              Text(
                context.tr('profile.cefr.noPlacementSummary'),
                key: const Key('cefrPlacementSummary'),
                style: designText(
                  AppTextSizes.lg,
                  weight: FontWeight.w600,
                  color: ProfilePalette.muted,
                ),
              ),
              AppSpacing.gapH12,
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('startPlacementButton'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ProfilePalette.unassessedCta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    padding: AppSpacing.screenPadding,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.cardSm,
                    ),
                  ),
                  onPressed: onStartPlacement,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          context.tr('profile.cefr.startPlacement'),
                          style: designText(
                            15.5,
                            weight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      AppSpacing.gapW8,
                      const ConceptSvgIcon(
                        ConceptGlyph.arrow,
                        size: 20,
                        color: AppColors.white,
                      ),
                    ],
                  ),
                ),
              ),
              AppSpacing.gapH18,
            ] else ...[
              AppSpacing.gapH12,
              if (onOpenLevelUp == null)
                _buildPlacementResultButton(context, fullWidth: true)
              else if (isNarrow)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPlacementResultButton(context, fullWidth: true),
                    AppSpacing.gapH8,
                    _buildSecondaryRetakeButton(context),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: _buildPlacementResultButton(context)),
                    AppSpacing.gapW10,
                    Expanded(child: _buildSecondaryRetakeButton(context)),
                  ],
                ),
              AppSpacing.gapH14,
            ],
            _SkillsSection(
              hasPlacement: hasPlacement && placementCefr != null,
              placementCefr: placementCefr,
              placementSkills: placementSkills,
              readingSnap: readingSnap,
              targetCefr: targetCefr,
              isNarrow: isNarrow,
              onRetakePlacement: onStartPlacement,
              showRetakeButton: onOpenLevelUp == null,
            ),
            if (hasPlacement &&
                onOpenLevelUp != null &&
                currentCefr != null) ...[
              AppSpacing.gapMd,
              _ProfileLevelUpAction(
                currentCefr: currentCefr!,
                overview: levelUpOverview,
                onOpenLevelUp: onOpenLevelUp!,
              ),
            ],
          ],
        ),
      ),
    ],
  );

  Widget _buildPlacementResultButton(
    BuildContext context, {
    bool fullWidth = false,
  }) => OutlinedButton(
    key: const Key('viewPlacementResultButton'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(double.infinity, 48),
      padding: AppSpacing.symmetric(horizontal: 12, vertical: 10),
      backgroundColor: AppColors.mint95,
      foregroundColor: ProfilePalette.routeGreen,
      side: AppBorders.side(AppColors.mint220),
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.cardSm,
      ),
    ),
    onPressed: onViewPlacement,
    child: Row(
      mainAxisAlignment: fullWidth
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.center,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                size: 17,
                color: ProfilePalette.routeGreen,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.tr('profile.cefr.viewResult'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    13.5,
                    weight: FontWeight.w700,
                    color: ProfilePalette.routeGreen,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (fullWidth)
          const ConceptSvgIcon(
            ConceptGlyph.arrow,
            size: 18,
            color: ProfilePalette.routeGreen,
          ),
      ],
    ),
  );

  Widget _buildSecondaryRetakeButton(BuildContext context) => OutlinedButton(
    key: const Key('retakePlacementButton'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(double.infinity, 48),
      padding: AppSpacing.symmetric(horizontal: 12, vertical: 10),
      backgroundColor: AppColors.grey5,
      foregroundColor: ProfilePalette.ink,
      side: AppBorders.side(AppColors.grey200),
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.cardSm,
      ),
    ),
    onPressed: onStartPlacement,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.refresh_rounded,
          size: 17,
          color: AppColors.grey700,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            context.tr('profile.cefr.retakePlacement'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: designText(
              13.5,
              weight: FontWeight.w600,
              color: AppColors.grey800,
              height: 1.2,
            ),
          ),
        ),
      ],
    ),
  );
}


