part of 'speaking_topic_catalogue.dart';

class _SpeakingExtraBentoSection extends StatelessWidget {
  const _SpeakingExtraBentoSection({
    required this.onOpenRoleplay,
    required this.onOpenPicture,
    required this.onOpenReadAloud,
    required this.onOpenTongueTwister,
  });

  final VoidCallback? onOpenRoleplay;
  final VoidCallback? onOpenPicture;
  final VoidCallback? onOpenReadAloud;
  final VoidCallback? onOpenTongueTwister;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final singleColumn = constraints.maxWidth < 250;
      final compact = constraints.maxWidth < 330;
      final readAloudTile = _SpeakingBentoTileCard(
        key: const ValueKey('speaking-extra-READ_ALOUD'),
        title: context.tr('speaking.topicCatalogue.extra.readAloudTitle'),
        detail: context.tr('speaking.topicCatalogue.extra.readAloudDetail'),
        icon: Icons.menu_book_rounded,
        accentBg: AppColors.primary25,
        accentBorder: AppColors.primary100,
        iconColor: AppColors.primary700,
        compact: compact,
        onTap: onOpenReadAloud,
      );
      final tongueTwisterTile = _SpeakingBentoTileCard(
        key: const ValueKey('speaking-extra-TONGUE_TWISTER'),
        title: context.tr('speaking.topicCatalogue.extra.tongueTwisterTitle'),
        detail: context.tr('speaking.topicCatalogue.extra.tongueTwisterDetail'),
        icon: Icons.emoji_events_rounded,
        accentBg: AppColors.warning0,
        accentBorder: AppColors.warning25,
        iconColor: AppColors.warning200,
        compact: compact,
        onTap: onOpenTongueTwister,
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SpeakingRoleplayHeroCard(
            key: const ValueKey('speaking-extra-ROLEPLAY'),
            compact: compact,
            onTap: onOpenRoleplay,
          ),
          AppSpacing.gapH10,
          _SpeakingPictureBentoCard(
            key: const ValueKey('speaking-extra-PICTURE_DESCRIPTION'),
            compact: compact,
            onTap: onOpenPicture,
          ),
          AppSpacing.gapH10,
          if (singleColumn) ...[
            readAloudTile,
            AppSpacing.gapH10,
            tongueTwisterTile,
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: readAloudTile),
                  AppSpacing.gapW10,
                  Expanded(child: tongueTwisterTile),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _SpeakingRoleplayHeroCard extends StatelessWidget {
  const _SpeakingRoleplayHeroCard({
    super.key,
    required this.compact,
    required this.onTap,
  });

  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final emblemSize = compact ? 48.0 : 52.0;
    final artSize = compact ? 36.0 : 40.0;

    final Widget card = Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        gradient: enabled
            ? const LinearGradient(
                begin: Alignment(-1.0, -0.5),
                end: Alignment(1.0, 0.8),
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF3FAF5),
                  Color(0xFFE3F4EA),
                ],
                stops: [0.0, 0.56, 1.0],
              )
            : null,
        color: enabled ? null : AppColors.grey100,
        border: AppBorders.solid(
          enabled ? const Color(0xFFB5DFC4) : AppColors.grey200,
        ),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0x0F183A23),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.cardRadius,
        child: Stack(
          children: [
            if (enabled)
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.95, -0.80),
                        radius: 0.95,
                        colors: [Color(0x409DE8B8), Color(0x00EFF9F3)],
                      ),
                    ),
                  ),
                ),
              ),
            Material(
              color: AppColors.transparent,
              child: Semantics(
                button: true,
                enabled: enabled,
                child: InkWell(
                  onTap: onTap,
                  splashColor: AppColors.primary100.withValues(alpha: 0.35),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: AppSpacing.symmetric(
                        horizontal: compact ? AppSpacing.s13 : AppSpacing.md,
                        vertical: compact ? AppSpacing.s13 : AppSpacing.s15,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: emblemSize,
                            height: emblemSize,
                            decoration: BoxDecoration(
                              color: enabled
                                  ? AppColors.primary25
                                  : AppColors.grey50,
                              borderRadius: AppRadius.mdRadius,
                              border: AppBorders.solid(
                                enabled
                                    ? const Color(0xFFC2E5CE)
                                    : AppColors.grey200,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: ExcludeSemantics(
                              child: Image.asset(
                                'assets/illustrations/roleplay-custom.png',
                                width: artSize,
                                height: artSize,
                                fit: BoxFit.contain,
                                cacheWidth: 168,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.theater_comedy_outlined,
                                  size: compact ? 22 : 26,
                                  color: enabled
                                      ? AppColors.primary700
                                      : AppColors.grey700,
                                ),
                              ),
                            ),
                          ),
                          AppSpacing.gapW(
                            compact ? AppSpacing.s10 : AppSpacing.s12,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  context.tr(
                                    'speaking.topicCatalogue.extra.roleplayTitle',
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: designHeading(
                                    compact ? 16.5 : 18,
                                    color: enabled
                                        ? AppColors.primary900
                                        : AppColors.grey800,
                                    height: 1.22,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                                AppSpacing.gapH4,
                                Text(
                                  context.tr(
                                    'speaking.topicCatalogue.extra.roleplayDetail',
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: designText(
                                    compact ? 12 : 12.5,
                                    color: enabled
                                        ? const Color(0xFF4E6757)
                                        : AppColors.grey700,
                                    height: 1.34,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppSpacing.gapW(
                            compact ? AppSpacing.sm : AppSpacing.s10,
                          ),
                          if (compact)
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: enabled
                                    ? AppColors.primary600
                                    : AppColors.grey200,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: enabled
                                    ? AppColors.white
                                    : AppColors.grey700,
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: enabled
                                    ? AppColors.primary600
                                    : AppColors.grey200,
                                borderRadius: AppRadius.pill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    context.tr(
                                      'speaking.topicCatalogue.extra.openBtn',
                                    ),
                                    style: designText(
                                      12.5,
                                      weight: FontWeight.w700,
                                      color: enabled
                                          ? AppColors.white
                                          : AppColors.grey700,
                                      height: 1.1,
                                    ),
                                  ),
                                  AppSpacing.gapW4,
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: enabled
                                        ? AppColors.white
                                        : AppColors.grey700,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return enabled
        ? BotanicalPressScale(pressedScale: 0.975, child: card)
        : card;
  }
}

class _SpeakingPictureBentoCard extends StatelessWidget {
  const _SpeakingPictureBentoCard({
    super.key,
    required this.compact,
    required this.onTap,
  });

  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final thumbWidth = compact ? 74.0 : 88.0;
    final thumbHeight = compact ? 54.0 : 60.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        boxShadow: AppShadows.cardMedium,
      ),
      child: Material(
        color: AppColors.grey0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: AppBorders.subtleSide,
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          enabled: enabled,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: AppSpacing.all(
                  compact ? AppSpacing.s11 : AppSpacing.s13,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.tr(
                              'speaking.topicCatalogue.extra.pictureTitle',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: designHeading(
                              compact ? 15 : 16,
                              color: enabled
                                  ? AppColors.grey900
                                  : AppColors.grey800,
                              height: 1.24,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          AppSpacing.gapH4,
                          Text(
                            context.tr(
                              'speaking.topicCatalogue.extra.pictureDetail',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: designText(
                              compact ? 12 : 12.5,
                              color: AppColors.grey700,
                              height: 1.34,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapW(compact ? AppSpacing.s10 : AppSpacing.s12),
                    Opacity(
                      opacity: enabled ? 1.0 : 0.6,
                      child: SizedBox(
                        width: thumbWidth,
                        height: thumbHeight,
                        child: ClipRRect(
                          borderRadius: AppRadius.cardSm,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              LearningMediaImage(
                                imageUrl:
                                    'assets/illustrations/picture-campus-cafe.jpg',
                                width: thumbWidth,
                                height: thumbHeight,
                                fit: BoxFit.cover,
                                semanticLabel: context.tr(
                                  'speaking.topicCatalogue.extra.pictureTitle',
                                ),
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AppColors.forestShadow00,
                                      AppColors.forestShadow40,
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 5,
                                bottom: 5,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                    color: AppColors.white92,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 13,
                                    color: AppColors.grey900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeakingBentoTileCard extends StatelessWidget {
  const _SpeakingBentoTileCard({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.accentBg,
    required this.accentBorder,
    required this.iconColor,
    required this.compact,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final Color accentBg;
  final Color accentBorder;
  final Color iconColor;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final boxSize = compact ? 36.0 : 40.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        boxShadow: AppShadows.cardMedium,
      ),
      child: Material(
        color: AppColors.grey0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: AppBorders.subtleSide,
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          enabled: enabled,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: AppSpacing.all(
                  compact ? AppSpacing.s11 : AppSpacing.s13,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: boxSize,
                          height: boxSize,
                          decoration: BoxDecoration(
                            color: enabled ? accentBg : AppColors.grey50,
                            borderRadius: AppRadius.controlRadius,
                            border: AppBorders.solid(
                              enabled ? accentBorder : AppColors.grey200,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            icon,
                            size: compact ? 18 : 20,
                            color: enabled ? iconColor : AppColors.grey700,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: enabled
                              ? AppColors.grey500
                              : AppColors.grey400,
                        ),
                      ],
                    ),
                    AppSpacing.gapH10,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: designHeading(
                            compact ? 14 : 15,
                            color: enabled
                                ? AppColors.grey900
                                : AppColors.grey800,
                            height: 1.24,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        AppSpacing.gapH3,
                        Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: designText(
                            compact ? 11.5 : 12,
                            color: AppColors.grey700,
                            height: 1.32,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
