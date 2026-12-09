import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../../shared/learning_media_image.dart';
import '../learning/learning_widgets.dart';

String _formatPartOfSpeech(BuildContext context, String? pos) {
  if (pos == null || pos.trim().isEmpty) return '';
  final String clean = pos.trim().toLowerCase();
  switch (clean) {
    case 'noun':
    case 'n':
    case 'danh từ':
      return context.tr('vocabulary.pos.noun');
    case 'verb':
    case 'v':
    case 'động từ':
      return context.tr('vocabulary.pos.verb');
    case 'adjective':
    case 'adj':
    case 'tính từ':
      return context.tr('vocabulary.pos.adjective');
    case 'adverb':
    case 'adv':
    case 'trạng từ':
      return context.tr('vocabulary.pos.adverb');
    case 'preposition':
    case 'prep':
    case 'giới từ':
      return context.tr('vocabulary.pos.preposition');
    case 'conjunction':
    case 'conj':
    case 'liên từ':
      return context.tr('vocabulary.pos.conjunction');
    case 'pronoun':
    case 'pron':
    case 'đại từ':
      return context.tr('vocabulary.pos.pronoun');
    case 'interjection':
    case 'thán từ':
      return context.tr('vocabulary.pos.interjection');
    default:
      return pos.trim();
  }
}

({Color bg, Color border, Color fg}) _posColors(String label) {
  final String lower = label.toLowerCase();
  if (lower.contains('danh') || lower.contains('noun')) {
    return const (
      bg: AppColors.primary25,
      border: AppColors.mint215,
      fg: AppColors.primary800,
    );
  }
  if (lower.contains('động') || lower.contains('verb')) {
    return const (
      bg: AppColors.blue60,
      border: AppColors.blue225,
      fg: AppColors.blue700,
    );
  }
  if (lower.contains('tính') || lower.contains('adj')) {
    return const (
      bg: AppColors.warning0,
      border: AppColors.amber100,
      fg: AppColors.amber820,
    );
  }
  return const (
    bg: AppColors.grey50,
    border: AppColors.grey200,
    fg: AppColors.grey800,
  );
}

class VocabularyWordCard extends StatelessWidget {
  const VocabularyWordCard({
    super.key,
    required this.english,
    this.phonetic,
    this.partOfSpeech,
    required this.meaning,
    this.example,
    this.translation,
    this.imageUrl,
    this.isPlaying = false,
    this.onPlayAudio,
    this.topAction,
    this.isBookmarked = false,
    this.isBookmarkLoading = false,
    this.onBookmark,
    this.learningState,
    this.hideMeaning = false,
    this.onRevealMeaning,
  });

  final String english;
  final String? phonetic;
  final String? partOfSpeech;
  final String meaning;
  final String? example;
  final String? translation;
  final String? imageUrl;
  final bool isPlaying;
  final VoidCallback? onPlayAudio;
  final Widget? topAction;
  final bool isBookmarked;
  final bool isBookmarkLoading;
  final VoidCallback? onBookmark;
  final String? learningState;
  final bool hideMeaning;
  final VoidCallback? onRevealMeaning;

  @override
  Widget build(BuildContext context) {
    final bool isNarrow = MediaQuery.sizeOf(context).width < 360;
    final double mediaHeight = isNarrow ? 126 : 148;
    final String posLabel = _formatPartOfSpeech(context, partOfSpeech);
    final String phoneticText = phonetic?.trim() ?? '';
    final double dpr = (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0)
        .clamp(1.0, 3.0);
    final double viewportWidth = (MediaQuery.maybeSizeOf(context)?.width ?? 400.0)
        .clamp(240.0, 600.0);
    final int imageCacheWidth =
        (((viewportWidth - 48.0) * dpr) / 64.0).ceil() * 64;

    final String ex = example?.trim() ?? '';
    String prefix = '';
    String target = '';
    String suffix = ex;

    if (ex.isNotEmpty) {
      final int split = ex.toLowerCase().indexOf(english.trim().toLowerCase());
      if (split >= 0) {
        prefix = ex.substring(0, split);
        target = ex.substring(split, split + english.trim().length);
        suffix = ex.substring(split + english.trim().length);
      }
    }

    final String trimmedImageUrl = imageUrl?.trim() ?? '';
    final bool hasCustomMedia =
        trimmedImageUrl.isNotEmpty &&
        (resolveBundledIllustrationAsset(trimmedImageUrl) != null ||
            resolveNetworkLearningImageUrl(trimmedImageUrl) != null);
    final Widget? headerTrailingAction = topAction ??
        (onBookmark != null
            ? _WordCardBookmarkButton(
                isBookmarked: isBookmarked,
                isLoading: isBookmarkLoading,
                onTap: onBookmark!,
              )
            : null);

    final Widget card = Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.cardLgRadius,
        border: isPlaying
            ? AppBorders.solid(AppColors.primary500)
            : AppBorders.subtle,
        boxShadow: isPlaying
            ? AppShadows.single(
                color: AppColors.primary700Alpha12,
                blurRadius: 18,
                offset: const Offset(0, 6),
              )
            : AppShadows.level1,
      ),
      padding: AppSpacing.fromLTRB(
        isNarrow ? AppSpacing.s12 : (hasCustomMedia ? AppSpacing.s12 : AppSpacing.s14),
        isNarrow ? AppSpacing.s12 : (hasCustomMedia ? AppSpacing.s12 : AppSpacing.s14),
        isNarrow ? AppSpacing.s12 : (hasCustomMedia ? AppSpacing.s12 : AppSpacing.s14),
        isNarrow ? AppSpacing.s14 : (hasCustomMedia ? AppSpacing.md : AppSpacing.s15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (hasCustomMedia) ...<Widget>[
            // 1. Khung ảnh minh họa với nút hành động nổi ở góc trên bên phải
            Container(
              decoration: BoxDecoration(
                borderRadius: AppRadius.cardSm,
                border: AppBorders.solid(AppColors.slate105),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.controlRadius,
                child: SizedBox(
                  width: double.infinity,
                  height: mediaHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _buildCardImage(imageCacheWidth, mediaHeight),
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 54,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  AppColors.grey900Alpha165,
                                  AppColors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (headerTrailingAction != null)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: headerTrailingAction,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            AppSpacing.gapH(isNarrow ? AppSpacing.s12 : AppSpacing.s14),
          ],

          // 2. Từ vựng, phiên âm/từ loại và cụm thao tác gọn bên phải
          Padding(
            padding: AppSpacing.symmetric(horizontal: AppSpacing.xxs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ContextualLookupText.plain(
                        english,
                        style: designHeading(
                          isNarrow
                              ? AppTextSizes.headline
                              : (hasCustomMedia ? 22 : 20.5),
                          color: AppColors.grey900,
                        ).copyWith(height: 1.2, letterSpacing: -0.4),
                      ),
                      if (phoneticText.isNotEmpty ||
                          posLabel.isNotEmpty ||
                          learningState != null) ...<Widget>[
                        AppSpacing.gapH6,
                        Wrap(
                          spacing: 8,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (phoneticText.isNotEmpty)
                              Text(
                                phoneticText,
                                style: AppTextStyles.ipa(
                                  fontSize: AppTextSizes.md,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.grey700,
                                ),
                              ),
                            if (posLabel.isNotEmpty) _PosChip(label: posLabel),
                            if (learningState != null)
                              LearningPill(
                                learningState == 'REMEMBERED'
                                    ? context.tr(
                                        'vocabulary.deckDetail.statusRemembered',
                                      )
                                    : context.tr(
                                        'vocabulary.deckDetail.statusNeedsReview',
                                      ),
                                small: true,
                                fill: learningState == 'REMEMBERED'
                                    ? AppColors.primary50
                                    : AppColors.warning0,
                                color: learningState == 'REMEMBERED'
                                    ? AppColors.heroGradientStart
                                    : AppColors.amber550,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (onPlayAudio != null ||
                    (!hasCustomMedia && headerTrailingAction != null)) ...<Widget>[
                  AppSpacing.gapW10,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (onPlayAudio != null)
                        _CircleSpeakerButton(
                          size: hasCustomMedia
                              ? (isNarrow ? 42 : 46)
                              : (isNarrow ? 38 : 40),
                          isPlaying: isPlaying,
                          onTap: onPlayAudio!,
                        ),
                      if (!hasCustomMedia &&
                          headerTrailingAction != null) ...<Widget>[
                        if (onPlayAudio != null) AppSpacing.gapW8,
                        headerTrailingAction,
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),

          // 3. Định nghĩa (hỗ trợ ẩn nghĩa để tự kiểm tra trí nhớ)
          Padding(
            padding: AppSpacing.fromLTRB(
              AppSpacing.xxs,
              AppSpacing.s10,
              AppSpacing.xxs,
              0,
            ),
            child: hideMeaning
                ? _RevealMeaningButton(onTap: onRevealMeaning)
                : Text.rich(
                    TextSpan(
                      style: designText(
                        isNarrow ? AppTextSizes.base : AppTextSizes.lg,
                        height: 1.52,
                        color: AppColors.petrolCharcoal,
                      ),
                      children: <InlineSpan>[
                        TextSpan(
                          text: context.tr(
                            'vocabulary.wordCard.definitionLabel',
                          ),
                          style: designText(
                            isNarrow ? AppTextSizes.base : AppTextSizes.lg,
                            height: 1.52,
                            weight: FontWeight.w700,
                            color: AppColors.grey900,
                          ),
                        ),
                        TextSpan(text: meaning),
                      ],
                    ),
                  ),
          ),

          // 4. Đường kẻ mảnh và câu ví dụ gạch chân từ mục tiêu
          if (ex.isNotEmpty) ...<Widget>[
            Container(
              width: double.infinity,
              margin: AppSpacing.fromLTRB(
                AppSpacing.xxs,
                AppSpacing.s12,
                AppSpacing.xxs,
                0,
              ),
              padding: AppSpacing.only(top: AppSpacing.s11),
              decoration: BoxDecoration(
                border: Border(top: AppBorders.side(AppColors.grey50)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ContextualLookupText.rich(
                    TextSpan(
                      style: designText(
                        14.5,
                        height: 1.48,
                        color: AppColors.grey900,
                        weight: FontWeight.w500,
                      ),
                      children: <InlineSpan>[
                        if (prefix.isNotEmpty) TextSpan(text: prefix),
                        if (target.isNotEmpty)
                          TextSpan(
                            text: target,
                            style: AppTextStyles.custom(
                              fontFamilyName: null,
                              fallback: null,
                              color: AppColors.primary700,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primary700,
                              decorationThickness: 1.6,
                              weight: FontWeight.w700,
                            ),
                          ),
                        if (suffix.isNotEmpty) TextSpan(text: suffix),
                      ],
                    ),
                  ),
                  if (translation != null &&
                      translation!.trim().isNotEmpty) ...<Widget>[
                    AppSpacing.gapH4,
                    Text(
                      translation!.trim(),
                      style: designText(
                        12.8,
                        height: 1.42,
                        color: AppColors.grey700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
    return hideMeaning ? LookupScope.disabled(child: card) : card;
  }

  Widget _buildCardImage(int imageCacheWidth, double mediaHeight) {
    Widget fallback() => const _FallbackWordLandscape();

    final String raw = imageUrl?.trim() ?? '';
    if (raw.isEmpty) return fallback();

    final String? bundled = resolveBundledIllustrationAsset(raw);
    if (bundled != null) {
      return Image.asset(
        bundled,
        width: double.infinity,
        height: mediaHeight,
        cacheWidth: imageCacheWidth,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    }

    final String? resolved = resolveNetworkLearningImageUrl(raw);
    if (resolved == null) return fallback();

    return Image.network(
      resolved,
      width: double.infinity,
      height: mediaHeight,
      cacheWidth: imageCacheWidth,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback(),
    );
  }
}

class _PosChip extends StatelessWidget {
  const _PosChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = _posColors(label);
    return Container(
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2.5,
      ),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: AppRadius.chipSmRadius,
        border: AppBorders.solid(palette.border),
      ),
      child: Text(
        label,
        style: AppTextStyles.custom(
          size: AppTextSizes.xs,
          weight: FontWeight.w700,
          height: 1.2,
          color: palette.fg,
        ),
      ),
    );
  }
}

class _CircleSpeakerButton extends StatelessWidget {
  const _CircleSpeakerButton({
    required this.size,
    required this.isPlaying,
    required this.onTap,
  });

  final double size;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isPlaying ? AppColors.primary700 : AppColors.grey900,
        shape: BoxShape.circle,
        boxShadow: AppShadows.single(
          color: isPlaying
              ? AppColors.primary700Alpha28
              : AppColors.grey900Alpha16,
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Tooltip(
            message: context.tr('vocabulary.wordCard.pronounceTooltip'),
            child: Center(
              child: isPlaying
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.white,
                      ),
                    )
                  : const FigmaAsset(
                      'word-list/imgVuesaxLinearVolumeHigh',
                      size: 20,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RevealMeaningButton extends StatelessWidget {
  const _RevealMeaningButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.controlRadius,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 40),
        padding: AppSpacing.tileSmPadding,
        decoration: BoxDecoration(
          color: AppColors.mint35,
          borderRadius: AppRadius.controlRadius,
          border: AppBorders.solid(AppColors.emeraldMint260),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(
              Icons.visibility_outlined,
              size: 15,
              color: AppColors.primary800,
            ),
            AppSpacing.gapW6,
            Flexible(
              child: Text(
                context.tr('vocabulary.wordCard.tapToReveal'),
                style: AppTextStyles.custom(
                  size: AppTextSizes.mdSm,
                  weight: FontWeight.w600,
                  color: AppColors.primary800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackWordLandscape extends StatelessWidget {
  const _FallbackWordLandscape();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[AppColors.slate130, AppColors.mint105],
        ),
      ),
      child: CustomPaint(painter: _FallbackLandscapePainter()),
    );
  }
}

class _FallbackLandscapePainter extends CustomPainter {
  const _FallbackLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint sunPaint = Paint()
      ..color = AppColors.white92
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.28, size.height * 0.36),
      size.height * 0.11,
      sunPaint,
    );

    final Path backHill = Path()
      ..moveTo(0, size.height * 0.73)
      ..cubicTo(
        size.width * 0.08,
        size.height * 0.57,
        size.width * 0.17,
        size.height * 0.60,
        size.width * 0.27,
        size.height * 0.77,
      )
      ..cubicTo(
        size.width * 0.41,
        size.height * 0.97,
        size.width * 0.52,
        size.height * 0.16,
        size.width * 0.71,
        size.height * 0.16,
      )
      ..cubicTo(
        size.width * 0.83,
        size.height * 0.16,
        size.width * 0.92,
        size.height * 0.53,
        size.width,
        size.height * 0.64,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backHill, Paint()..color = AppColors.white78);

    final Path frontHill = Path()
      ..moveTo(0, size.height * 0.84)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.69,
        size.width * 0.30,
        size.height * 0.85,
        size.width * 0.45,
        size.height * 0.89,
      )
      ..cubicTo(
        size.width * 0.64,
        size.height * 0.95,
        size.width * 0.79,
        size.height * 0.69,
        size.width,
        size.height * 0.81,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = AppColors.mintSurface92);
  }

  @override
  bool shouldRepaint(covariant _FallbackLandscapePainter oldDelegate) => false;
}

class _WordCardBookmarkButton extends StatelessWidget {
  const _WordCardBookmarkButton({
    required this.isBookmarked,
    required this.isLoading,
    required this.onTap,
  });

  final bool isBookmarked;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isBookmarked ? AppColors.primary25 : AppColors.white96,
        borderRadius: AppRadius.smRadius,
        border: AppBorders.solid(
          isBookmarked
              ? AppColors.emeraldMint220
              : AppColors.grey100Alpha90,
        ),
        boxShadow: AppShadows.level1,
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: AppRadius.smRadius,
        child: InkWell(
          borderRadius: AppRadius.smRadius,
          onTap: isLoading ? null : onTap,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary700,
                    ),
                  )
                : Icon(
                    isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 20,
                    color: isBookmarked
                        ? AppColors.primary700
                        : AppColors.grey800,
                  ),
          ),
        ),
      ),
    );
  }
}
