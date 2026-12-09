import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/l10n_keys.dart';
import '../../core/l10n/language_toggle_chip.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_borders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/figma_assets.dart';
import '../../shared/contextual_lookup_text.dart';
import '../../shared/figma_widgets.dart';
import '../ai_tutor/ai_tutor_overlay_host.dart';
import '../learning/learning_preview.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.onEmail,
    this.onLogout,
    this.onGoogle,
    this.authBusy = false,
    this.localeController,
  });
  final bool authBusy;
  final VoidCallback onEmail;
  final VoidCallback? onGoogle;
  final Future<void> Function()? onLogout;
  final LocaleController? localeController;
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  int page = 0;
  double dragDistance = 0;
  final pages = PageController();
  int phoneCacheWidth = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scale = math.min(MediaQuery.sizeOf(context).width, 430) / 393;
    final width = (280 * scale * MediaQuery.devicePixelRatioOf(context))
        .ceil()
        .clamp(1, 1419);
    if (phoneCacheWidth == width) return;
    phoneCacheWidth = width;
    // The three exported phone PNGs have identical bytes; decode one at its
    // displayed physical size and reuse it across the carousel.
    unawaited(
      precacheImage(
        ResizeImage(
          AssetImage(FigmaAssets.files['welcome/imgIPhone15Pro']!),
          width: width,
        ),
        context,
      ),
    );
    unawaited(
      precacheImage(
        const AssetImage('assets/figma/welcome_v2_glow_3x.png'),
        context,
      ),
    );
  }

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  static const List<String> _titleKeys = <String>[
    L10nKeys.authWelcomeSlide0Title,
    L10nKeys.authWelcomeSlide1Title,
    L10nKeys.authWelcomeSlide2Title,
  ];
  static const List<String> _subtitleKeys = <String>[
    L10nKeys.authWelcomeSlide0Subtitle,
    L10nKeys.authWelcomeSlide1Subtitle,
    L10nKeys.authWelcomeSlide2Subtitle,
  ];
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: AppColors.transparent,
      systemNavigationBarColor: AppColors.grey25,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      body: LayoutBuilder(
        builder: (context, viewport) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final scale = bounds.maxWidth / 393;
                final height = math.max(bounds.maxHeight, 852 * scale);
                return SingleChildScrollView(
                  child: SizedBox(
                    height: height,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(-.5, -1),
                                end: Alignment(.5, 1),
                                stops: [.14353, .45387, .70454],
                                colors: [
                                  AppColors.heroGradientStart,
                                  AppColors.emeraldFresh,
                                  AppColors.grey5,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: PageView.builder(
                            key: const Key('welcomePages'),
                            itemCount: 3,
                            controller: pages,
                            onPageChanged: (value) =>
                                setState(() => page = value),
                            itemBuilder: (context, index) => RepaintBoundary(
                              child: _WelcomeArt(
                                index: index,
                                scale: scale,
                                phoneCacheWidth: phoneCacheWidth,
                              ),
                            ),
                          ),
                        ),
                        if ((widget.localeController ??
                                LocaleScope.maybeOf(context))
                            case final LocaleController localeCtrl)
                          Positioned(
                            top: MediaQuery.paddingOf(context).top + 12,
                            left: 16,
                            child: LanguageToggleChip(controller: localeCtrl),
                          ),
                        Positioned(
                          top: MediaQuery.paddingOf(context).top + 12,
                          right: 16,
                          child: TextButton(
                            key: const Key('openLearningPreview'),
                            style: TextButton.styleFrom(
                              backgroundColor: AppColors.white,
                              foregroundColor: AppColors.grey900,
                            ),
                            onPressed: () async {
                              final signIn = await Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute<bool>(
                                      settings: const RouteSettings(
                                        name: 'guest-learning-shell',
                                      ),
                                      builder: (guestContext) =>
                                          _GuestLearningShell(
                                            onLogout: widget.onLogout,
                                            onSignIn: () => Navigator.of(
                                              guestContext,
                                            ).pop(true),
                                            onClosePreview: () => Navigator.of(
                                              guestContext,
                                            ).pop(),
                                          ),
                                    ),
                                  );
                              if (signIn == true && mounted) widget.onEmail();
                            },
                            child: Text(
                              context.tr(L10nKeys.authWelcomeExploreUi),
                              style: designText(12, weight: FontWeight.w500),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: math.max(
                            24,
                            MediaQuery.paddingOf(context).bottom,
                          ),
                          child: GestureDetector(
                            onHorizontalDragStart: (_) => dragDistance = 0,
                            onHorizontalDragUpdate: (details) =>
                                dragDistance += details.delta.dx,
                            onHorizontalDragEnd: (_) {
                              if (dragDistance.abs() < 35) return;
                              pages.animateToPage(
                                (page + (dragDistance < 0 ? 1 : -1)).clamp(
                                  0,
                                  2,
                                ),
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOut,
                              );
                            },
                            child: Container(
                              padding: AppSpacing.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.xl,
                                AppSpacing.md,
                                AppSpacing.md,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.grey5,
                                borderRadius: AppRadius.dialogRadius,
                                boxShadow: AppShadows.single(
                                  color: AppColors.navyShadow06,
                                  offset: const Offset(0, 1),
                                  blurRadius: 4,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const FigmaAsset(
                                    'welcome-v2/imgUnion',
                                    width: 72,
                                    height: 52,
                                  ),
                                  AppSpacing.gapH24,
                                  SizedBox(
                                    width: 300,
                                    child: Text(
                                      context.tr(_titleKeys[page]),
                                      textAlign: TextAlign.center,
                                      style: designHeading(32, height: 1),
                                    ),
                                  ),
                                  AppSpacing.gapH12,
                                  SizedBox(
                                    width: 270,
                                    child: Text(
                                      context.tr(_subtitleKeys[page]),
                                      textAlign: TextAlign.center,
                                      style: designText(
                                        AppTextSizes.xl,
                                        color: AppColors.grey800,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                  AppSpacing.gapH20,
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (var i = 0; i < 3; i++)
                                        GestureDetector(
                                          key: Key('welcomeDot$i'),
                                          onTap: () => pages.animateToPage(
                                            i,
                                            duration: const Duration(
                                              milliseconds: 250,
                                            ),
                                            curve: Curves.easeOut,
                                          ),
                                          child: Padding(
                                            padding: AppSpacing.symmetric(
                                              horizontal: AppSpacing.s3,
                                            ),
                                            child: Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: page == i
                                                    ? AppColors.grey900
                                                    : AppColors.grey300,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  AppSpacing.gapH24,
                                  _SocialButton(
                                    label: context.tr(
                                      'auth.welcome.continueWithApple',
                                    ),
                                    icon: 'apple/imgLogos',
                                    dark: true,
                                    onPressed: widget.authBusy
                                        ? null
                                        : () => _emailNotice(context),
                                  ),
                                  AppSpacing.gapH12,
                                  _SocialButton(
                                    label: context.tr(
                                      'auth.welcome.continueWithGoogle',
                                    ),
                                    icon: 'google/imgLogos',
                                    isLoading: widget.authBusy,
                                    onPressed: widget.authBusy
                                        ? null
                                        : widget.onGoogle ??
                                              () => _emailNotice(context),
                                  ),
                                  AppSpacing.gapH12,
                                  _SocialButton(
                                    label: context.tr(
                                      'auth.welcome.continueWithEmail',
                                    ),
                                    muted: true,
                                    onPressed: widget.authBusy
                                        ? null
                                        : widget.onEmail,
                                  ),
                                  AppSpacing.gapH24,
                                  const TermsCaption(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  void _emailNotice(BuildContext context) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('auth.welcome.demoEmailOnly')),
        ),
      );
}

class _GuestLearningShell extends StatefulWidget {
  const _GuestLearningShell({
    this.onLogout,
    required this.onSignIn,
    required this.onClosePreview,
  });

  final Future<void> Function()? onLogout;
  final VoidCallback onSignIn;
  final VoidCallback onClosePreview;

  @override
  State<_GuestLearningShell> createState() => _GuestLearningShellState();
}

class _GuestLearningShellState extends State<_GuestLearningShell> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _routeObserver = AiTutorRouteObserver();

  @override
  Widget build(BuildContext context) {
    return LookupScopeHost(
      child: AiTutorOverlayHost(
        navigatorKey: _navigatorKey,
        routeObserver: _routeObserver,
        child: NavigatorPopHandler<void>(
          onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
          child: Navigator(
            key: _navigatorKey,
            observers: [_routeObserver],
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              settings: const RouteSettings(name: LearningPreview.routeName),
              builder: (_) => LearningPreview(
                onLogout: widget.onLogout,
                onSignIn: widget.onSignIn,
                onClosePreview: widget.onClosePreview,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TermsCaption extends StatelessWidget {
  const TermsCaption({super.key});
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: designText(AppTextSizes.sm, color: AppColors.grey800),
      children: [
        TextSpan(text: context.tr('auth.welcome.termsPrefix')),
        TextSpan(
          text: context.tr('auth.welcome.termsLink'),
          style: AppTextStyles.custom(
            decoration: TextDecoration.underline,
            weight: FontWeight.w600,
            fontFamilyName: null,
            fallback: null,
          ),
        ),
        TextSpan(text: context.tr('auth.welcome.termsSuffix')),
      ],
    ),
    textAlign: TextAlign.center,
  );
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.dark = false,
    this.muted = false,
    this.isLoading = false,
  });
  final String label;
  final String? icon;
  final VoidCallback? onPressed;
  final bool dark, muted, isLoading;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    width: double.infinity,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: dark
            ? AppColors.grey900
            : muted
            ? AppColors.grey25
            : AppColors.white,
        foregroundColor: dark ? AppColors.white : AppColors.grey900,
        side: !dark && !muted ? AppBorders.outlineSide : AppBorders.none,
        shape: const StadiumBorder(),
      ),
      onPressed: isLoading ? null : onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading) ...[
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: dark ? AppColors.white : AppColors.primary,
              ),
            ),
            AppSpacing.gapW8,
          ] else if (icon != null) ...[
            FigmaAsset(icon!, size: 20),
            AppSpacing.gapW8,
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: designText(
                AppTextSizes.base,
                weight: FontWeight.w500,
                color: dark ? AppColors.white : AppColors.grey900,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt({
    required this.index,
    required this.scale,
    required this.phoneCacheWidth,
  });
  final int index;
  final double scale;
  final int phoneCacheWidth;
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.hardEdge,
    children: [
      // Generated once from the original SVG, rotation and sigma=50 blur.
      // This texture is transparent: the live background gradient stays separate.
      Positioned(
        left: 0,
        top: 0,
        width: 393 * scale,
        height: 852 * scale,
        child: Image.asset(
          'assets/figma/welcome_v2_glow_3x.png',
          fit: BoxFit.fill,
        ),
      ),
      Positioned(
        left: 56.5 * scale,
        top: 63.21 * scale,
        child: FigmaAsset(
          'welcome/imgIPhone15Pro',
          width: 280 * scale,
          height: 551.712 * scale,
          cacheWidth: phoneCacheWidth,
        ),
      ),
      if (index == 0) ...[
        _artCard(
          50,
          130.51,
          293,
          context.tr('auth.welcome.artVocabTitle'),
          context.tr('auth.welcome.artVocabSubtitle'),
          'welcome/imgVuesaxLinearBook',
        ),
        _artCard(
          62,
          228.51,
          269,
          'Mindspeak',
          context.tr('auth.welcome.artSpeakingSubtitle'),
          'welcome/imgVuesaxLinearMicrophone',
        ),
      ],
      if (index == 1) ...[
        Positioned(
          left: 13 * scale,
          top: 133 * scale,
          child: Container(
            width: 267 * scale,
            height: 68 * scale,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.grey5,
              borderRadius: AppRadius.buttonRadius,
            ),
            child: Text.rich(
              TextSpan(
                style: designText(AppTextSizes.title, weight: FontWeight.w500),
                children: [
                  const TextSpan(text: 'The weather is '),
                  TextSpan(
                    text: 'good today',
                    style: AppTextStyles.custom(
                      color: AppColors.error80,
                      fontFamilyName: null,
                      fallback: null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 87 * scale,
          top: 235 * scale,
          child: Container(
            width: 294 * scale,
            height: 68 * scale,
            padding: AppSpacing.all12,
            decoration: const BoxDecoration(
              color: AppColors.grey5,
              borderRadius: AppRadius.buttonRadius,
            ),
            child: Row(
              children: [
                Container(
                  width: 44 * scale,
                  height: 44 * scale,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary25,
                    shape: BoxShape.circle,
                  ),
                  child: FigmaAsset(
                    'welcome-audio/imgVuesaxLinearPlay',
                    size: 24 * scale,
                  ),
                ),
                AppSpacing.gapW(AppSpacing.s12 * scale),
                SizedBox(
                  width: 202 * scale,
                  height: 31 * scale,
                  child: Stack(
                    children: [
                      FigmaAsset(
                        'welcome-audio/imgGroup112221',
                        width: 102 * scale,
                        height: 31 * scale,
                      ),
                      Positioned(
                        left: 100 * scale,
                        child: FigmaAsset(
                          'welcome-audio/imgGroup112222',
                          width: 102 * scale,
                          height: 31 * scale,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      if (index == 2)
        Positioned(
          left: 79 * scale,
          top: 146 * scale,
          child: Container(
            width: 236 * scale,
            height: 68 * scale,
            padding: AppSpacing.all12,
            decoration: const BoxDecoration(
              color: AppColors.grey5,
              borderRadius: AppRadius.buttonRadius,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final name in ['Book', 'Microphone', 'VolumeHigh'])
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primary25,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: FigmaAsset('welcome-path/imgVuesaxLinear$name'),
                  ),
                Text(
                  '20+',
                  style: designText(
                    AppTextSizes.title,
                    color: AppColors.primary500,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
  Widget _artCard(
    double x,
    double y,
    double width,
    String title,
    String subtitle,
    String icon,
  ) => Positioned(
    left: x * scale,
    top: y * scale,
    child: Container(
      width: width * scale,
      height: 68 * scale,
      padding: AppSpacing.all(AppSpacing.s12 * scale),
      decoration: const BoxDecoration(
        color: AppColors.grey5,
        borderRadius: AppRadius.buttonRadius,
      ),
      child: Row(
        children: [
          Container(
            width: 44 * scale,
            height: 44 * scale,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary25,
            ),
            child: FigmaAsset(icon, size: 24 * scale),
          ),
          AppSpacing.gapW(AppSpacing.s12 * scale),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    AppTextSizes.base * scale,
                    weight: FontWeight.w600,
                  ),
                ),
                AppSpacing.gapH(AppSpacing.sm * scale),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: designText(
                    AppTextSizes.sm * scale,
                    color: AppColors.grey800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
