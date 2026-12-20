import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_startup_timing.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/l10n_keys.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_radius.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../shared/contextual_lookup_text.dart';
import '../shared/figma_widgets.dart';
import 'ai_tutor/ai_tutor_overlay_host.dart';
import 'auth/auth_page.dart';
import 'auth/session_controller.dart';
import 'common.dart';
import 'placement/placement_pages.dart';
import 'profile/profile_page.dart';
import 'learning/learning_preview.dart';
import 'learning/home_cache.dart';
import 'learning/learning_repository.dart';
import 'learning/learning_widgets.dart';

class DemoShell extends StatelessWidget {
  const DemoShell({super.key, required this.session});
  final SessionController session;
  @override
  Widget build(BuildContext context) {
    final cached = session.cachedHome;
    if (cached != null && session.stage == SessionStage.error) {
      AppStartupTiming.afterNextFrame('home-cached');
      final sameDate = cached['date'] == homeLearningDate();
      final totals = cached['totals'] as Map;
      final plan = sameDate ? cached['plan'] as Map? : null;
      return Scaffold(
        body: PageBody(
          children: [
            BrandHeading(
              title: context.tr(L10nKeys.learningCachedTitle),
              description: context.tr(L10nKeys.learningCachedDescription),
            ),
            LearningCard(
              children: [
                learningHeading(
                  context.tr(L10nKeys.learningCachedProgressTitle),
                ),
                learningBody(
                  context.tr(
                    L10nKeys.learningCachedCompletedLessons,
                    count: (totals['completedLessonCount'] as num? ?? 0)
                        .toInt(),
                  ),
                ),
                learningBody(
                  context.tr(
                    L10nKeys.commonTimeRecordedMinutes,
                    args: <String, Object?>{
                      'minutes': (totals['activeSeconds'] as num? ?? 0) ~/ 60,
                    },
                  ),
                ),
              ],
            ),
            if (plan != null)
              LearningCard(
                children: [
                  learningHeading(
                    context.tr(L10nKeys.learningCachedTodayPlanTitle),
                  ),
                  for (final item in learningItems(plan['items']))
                    ListTile(
                      leading: Icon(
                        item['completed'] == true
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                      ),
                      title: Text(item['title'] as String),
                    ),
                ],
              ),
            if ((sameDate ? cached['continueLesson'] : null)
                case final Map lesson)
              LearningCard(
                children: [
                  learningHeading(
                    context.tr(L10nKeys.learningCachedContinueLearningTitle),
                  ),
                  learningBody(lesson['title'] as String),
                ],
              ),
            ErrorNotice(
              session.error ?? context.tr(L10nKeys.errorsApiNetwork),
              onRetry: session.initialize,
            ),
            TextButton(
              onPressed: session.logout,
              child: Text(context.tr(L10nKeys.commonActionsLogout)),
            ),
          ],
        ),
      );
    }
    switch (session.stage) {
      case SessionStage.loading:
        if (session.canRenderStartupSwr) {
          return _SwrStartupShell(
            showProgress: true,
            child: _AccountNavigator(
              key: ValueKey<bool>(session.hasCompletedPlacement),
              session: session,
            ),
          );
        }
        return const _StartupScreen();
      case SessionStage.signedOut:
        return AuthPage(session: session);
      case SessionStage.onboarding:
        return ProfilePage(session: session, onboarding: true);
      case SessionStage.error:
        return Scaffold(
          body: PageBody(
            children: [
              BrandHeading(
                title: context.tr(L10nKeys.learningReconnectTitle),
                description: context.tr(L10nKeys.learningReconnectDescription),
              ),
              ErrorNotice(
                session.error ??
                    context.tr(L10nKeys.learningReconnectLoadFailed),
                onRetry: session.initialize,
              ),
              TextButton(
                onPressed: session.logout,
                child: Text(context.tr(L10nKeys.commonActionsLogout)),
              ),
            ],
          ),
        );
      case SessionStage.ready:
        return _SwrStartupShell(
          showProgress: false,
          child: _AccountNavigator(
            key: ValueKey<bool>(session.hasCompletedPlacement),
            session: session,
          ),
        );
    }
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.grey0,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.grey0,
        body: SizedBox.expand(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.16),
                radius: .65,
                colors: [
                  AppColors.primary200,
                  AppColors.primary25,
                  AppColors.grey0,
                ],
                stops: [0, .64, 1],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: AppSpacing.allLg,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ExcludeSemantics(
                        child: ClipOval(
                          child: SizedBox.square(
                            dimension: 80,
                            child: ColoredBox(
                              color: AppColors.grey0,
                              child: Center(
                                child: FigmaAsset('brand/logo', size: 70),
                              ),
                            ),
                          ),
                        ),
                      ),
                      AppSpacing.gapH18,
                      Text(
                        'LingoRoad',
                        style: designHeading(32, color: AppColors.primary900),
                      ),
                      AppSpacing.gapH24,
                      Semantics(
                        liveRegion: true,
                        label: context.tr(L10nKeys.commonStatusLoadingApp),
                        excludeSemantics: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (reduceMotion)
                              const Icon(
                                Icons.hourglass_empty_rounded,
                                size: 18,
                                color: AppColors.primary700,
                              )
                            else
                              const SizedBox(
                                width: 120,
                                child: LinearProgressIndicator(
                                  minHeight: 4,
                                  borderRadius: AppRadius.xxsRadius,
                                  backgroundColor: AppColors.primary50,
                                  color: AppColors.primary700,
                                ),
                              ),
                            AppSpacing.gapH12,
                            Text(
                              context.tr(L10nKeys.commonStatusLoading),
                              style: designText(
                                AppTextSizes.base,
                                color: AppColors.grey800,
                              ),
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
      ),
    );
  }
}

class _SwrStartupShell extends StatelessWidget {
  const _SwrStartupShell({required this.showProgress, required this.child});
  final bool showProgress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        child,
        if (showProgress && !reduceMotion)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: SafeArea(
                bottom: false,
                child: Semantics(
                  label: context.tr(L10nKeys.commonStatusSyncing),
                  child: LinearProgressIndicator(
                    key: const Key('startupSwrProgress'),
                    minHeight: 2.5,
                    backgroundColor: AppColors.transparent,
                    color: AppColors.primary400.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AccountNavigator extends StatefulWidget {
  const _AccountNavigator({super.key, required this.session});
  final SessionController session;
  @override
  State<_AccountNavigator> createState() => _AccountNavigatorState();
}

class _AccountNavigatorState extends State<_AccountNavigator> {
  final navigatorKey = GlobalKey<NavigatorState>();
  final aiTutorRouteObserver = AiTutorRouteObserver();

  // The initial placement completion replaces the account navigator.
  // Carry its result into the new stack above Home.
  late final _firstPlacement = widget.session.hasCompletedPlacement
      ? widget.session.takeFirstPlacementResult()
      : null;

  Route<void> _rootRoute(SessionController session) {
    final completed = session.hasCompletedPlacement;
    final previewKey = session.activeAccountId ?? session.user?['id'];
    return MaterialPageRoute<void>(
      settings: RouteSettings(
        name: completed ? LearningPreview.routeName : 'placement-home',
      ),
      builder: (_) => completed
          ? LearningPreview(
              key: ValueKey(previewKey),
              account: session,
              onLogout: session.logout,
            )
          : LookupScope.disabled(child: PlacementHome(session: session)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return LookupScopeHost(
      child: AiTutorOverlayHost(
        navigatorKey: navigatorKey,
        routeObserver: aiTutorRouteObserver,
        child: NavigatorPopHandler<void>(
          onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
          child: Navigator(
            key: navigatorKey,
            observers: [aiTutorRouteObserver],
            onGenerateRoute: (_) => _rootRoute(session),
            onGenerateInitialRoutes: (_, _) {
              final result = _firstPlacement;
              return [
                _rootRoute(session),
                if (result != null)
                  MaterialPageRoute<void>(
                    builder: (_) => ResultPage(
                      session: session,
                      sessionId: result.sessionId,
                      initialResult: result.result,
                      returnToHomeOnStart: true,
                    ),
                  ),
              ];
            },
          ),
        ),
      ),
    );
  }
}
