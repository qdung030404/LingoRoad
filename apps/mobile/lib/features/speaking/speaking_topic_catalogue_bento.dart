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
        title: 'Bộ câu đọc mở rộng',
        detail: 'Luyện câu và đoạn ngắn',
        icon: Icons.menu_book_rounded,
        accentBg: AppColors.primary25,
        accentBorder: AppColors.primary100,
        iconColor: AppColors.primary700,
        compact: compact,
        onTap: onOpenReadAloud,
      );
      final tongueTwisterTile = _SpeakingBentoTileCard(
        key: const ValueKey('speaking-extra-TONGUE_TWISTER'),
        title: 'Thử thách phát âm',
        detail: 'Câu líu lưỡi theo từng màn',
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
          const SizedBox(height: 10),
          _SpeakingPictureBentoCard(
            key: const ValueKey('speaking-extra-PICTURE_DESCRIPTION'),
            compact: compact,
            onTap: onOpenPicture,
          ),
          const SizedBox(height: 10),
          if (singleColumn) ...[
            readAloudTile,
            const SizedBox(height: 10),
            tongueTwisterTile,
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: readAloudTile),
                  const SizedBox(width: 10),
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

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        gradient: enabled
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF102C1B),
                  Color(0xFF184329),
                  Color(0xFF215836),
                ],
                stops: [0.0, 0.52, 1.0],
              )
            : null,
        color: enabled ? null : AppColors.grey100,
        border: Border.all(
          color: enabled ? const Color(0x2EA6F0C0) : AppColors.grey200,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.primary900.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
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
                        center: Alignment(0.84, -0.78),
                        radius: 0.95,
                        colors: [Color(0x36A6F0C0), Color(0x00A6F0C0)],
                      ),
                    ),
                  ),
                ),
              ),
            Material(
              color: Colors.transparent,
              child: Semantics(
                button: true,
                enabled: enabled,
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 13 : 16,
                        vertical: compact ? 13 : 15,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: emblemSize,
                            height: emblemSize,
                            decoration: BoxDecoration(
                              color: enabled
                                  ? const Color(0x1CFFFFFF)
                                  : AppColors.grey50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: enabled
                                    ? const Color(0x33A6F0C0)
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
                                      ? AppColors.primary100
                                      : AppColors.grey700,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: compact ? 10 : 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Nhập vai tình huống',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: designHeading(
                                    compact ? 16.5 : 18,
                                    color: enabled
                                        ? Colors.white
                                        : AppColors.grey800,
                                    height: 1.22,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Hóa thân đời thực & tự tạo kịch bản riêng',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: designText(
                                    compact ? 12 : 12.5,
                                    color: enabled
                                        ? const Color(0xE6DCF1E0)
                                        : AppColors.grey700,
                                    height: 1.34,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: compact ? 8 : 10),
                          if (compact)
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: enabled
                                    ? Colors.white
                                    : AppColors.grey200,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: enabled
                                    ? AppColors.primary800
                                    : AppColors.grey700,
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: enabled
                                    ? Colors.white
                                    : AppColors.grey200,
                                borderRadius: AppRadius.pill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Mở',
                                    style: designText(
                                      12.5,
                                      weight: FontWeight.w700,
                                      color: enabled
                                          ? AppColors.primary800
                                          : AppColors.grey700,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: enabled
                                        ? AppColors.primary800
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
        boxShadow: [
          BoxShadow(
            color: AppColors.grey900.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.grey0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: const BorderSide(color: AppColors.grey100),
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
                padding: EdgeInsets.all(compact ? 11 : 13),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Miêu tả bức tranh',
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
                          const SizedBox(height: 4),
                          Text(
                            'Quan sát bối cảnh và diễn đạt chi tiết',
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
                    SizedBox(width: compact ? 10 : 12),
                    Opacity(
                      opacity: enabled ? 1.0 : 0.6,
                      child: SizedBox(
                        width: thumbWidth,
                        height: thumbHeight,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              LearningMediaImage(
                                imageUrl:
                                    'assets/illustrations/picture-campus-cafe.jpg',
                                width: thumbWidth,
                                height: thumbHeight,
                                fit: BoxFit.cover,
                                semanticLabel: 'Miêu tả bức tranh',
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x000D2115),
                                      Color(0x660D2115),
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
                                    color: Color(0xEBFFFFFF),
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
        boxShadow: [
          BoxShadow(
            color: AppColors.grey900.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.grey0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: const BorderSide(color: AppColors.grey100),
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
                padding: EdgeInsets.all(compact ? 11 : 13),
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
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: enabled ? accentBorder : AppColors.grey200,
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
                    const SizedBox(height: 10),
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
                        const SizedBox(height: 3),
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
