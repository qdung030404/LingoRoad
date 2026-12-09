import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/api/api_client.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/l10n/app_localizations.dart';
import 'package:mobile/core/l10n/l10n_keys.dart';
import 'package:mobile/core/l10n/locale_controller.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_brand_avatar.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_models.dart';
import 'package:mobile/features/ai_tutor/ai_tutor_sheet_widgets.dart';
import 'package:mobile/features/auth/session_controller.dart';
import 'package:mobile/features/auth/welcome_page.dart';
import 'package:mobile/features/common.dart';
import 'package:mobile/features/profile/profile_settings_page.dart';
import 'package:mobile/features/profile/reminder_coordinator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryTokenStore implements TokenStore {
  String? _token;
  @override
  Future<void> clear() async => _token = null;
  @override
  Future<String?> read() async => _token;
  @override
  Future<void> write(String token) async => _token = token;
}

class _NoopReminderPlatform implements ReminderNotificationPlatform {
  @override
  Future<void> cancelForAccount(String accountId) async {}
  @override
  Future<NotificationPermissionState> checkPermission() async =>
      NotificationPermissionState.granted;
  @override
  Future<String?> consumeLaunchTarget() async => null;
  @override
  Future<NotificationPermissionState> requestPermission() async =>
      NotificationPermissionState.granted;
  @override
  Future<void> syncSchedule({
    required String accountId,
    required bool enabled,
    required String localTime,
    String? completedDate,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(AppLocalizations.resetForTest);

  group('LocaleController', () {
    test('defaults to vi when empty or unsupported', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocaleController.storageKey: 'fr',
      });
      String? notified;
      final controller = LocaleController(
        onLocaleChanged: (String code) => notified = code,
      );
      await controller.load();
      expect(controller.languageCode, 'vi');
      expect(notified, 'vi');
      controller.dispose();
    });

    test('loads saved locale and persists updates', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocaleController.storageKey: 'en',
      });
      final controller = LocaleController();
      await controller.load();
      expect(controller.languageCode, 'en');
      expect(controller.isEnglish, isTrue);

      int notifyCount = 0;
      controller.addListener(() => notifyCount++);
      await controller.setLocale(const Locale('en'));
      expect(notifyCount, 0);

      await controller.toggleLocale();
      expect(controller.languageCode, 'vi');
      expect(notifyCount, 1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(LocaleController.storageKey), 'vi');
      controller.dispose();
    });
  });

  group('AppLocalizations', () {
    test('loads vi and en bundles, formats placeholders and plurals', () async {
      final vi = await AppLocalizations.load(const Locale('vi'));
      expect(vi.tr(L10nKeys.commonActionsRetry), 'Thử lại');
      expect(
        vi.tr(L10nKeys.learningCachedCompletedLessons, count: 1),
        '1 bài đã hoàn thành',
      );
      expect(
        vi.tr(
          L10nKeys.errorsApiRateLimitedSeconds,
          args: const <String, Object?>{'seconds': 15},
        ),
        'Bạn đang thao tác quá nhanh. Vui lòng đợi 15s rồi thử lại.',
      );

      final en = await AppLocalizations.load(const Locale('en'));
      expect(en.tr(L10nKeys.commonActionsRetry), 'Retry');
      expect(
        en.tr(L10nKeys.learningCachedCompletedLessons, count: 1),
        '1 lesson completed',
      );
      expect(
        en.tr(L10nKeys.learningCachedCompletedLessons, count: 4),
        '4 lessons completed',
      );
      expect(
        en.tr(
          L10nKeys.errorsApiRateLimitedSeconds,
          args: const <String, Object?>{'seconds': 15},
        ),
        'You are acting too fast. Please wait 15s and try again.',
      );
    });

    test('falls back to vi when key is missing in en and handles missing args', () {
      final l10n = AppLocalizations(
        const Locale('en'),
        const <String, String>{
          'custom.greeting': 'Hello {name}',
        },
        const <String, String>{
          'custom.onlyVi': 'Chỉ có tiếng Việt',
        },
      );
      expect(l10n.tr('custom.onlyVi'), 'Chỉ có tiếng Việt');
      expect(l10n.tr('custom.greeting'), 'Hello {name}');
      expect(l10n.tr('custom.missing'), 'custom.missing');
    });

    test('errorMessage localizes standard ApiFailure keys and preserves custom messages', () async {
      final en = await AppLocalizations.load(const Locale('en'));
      expect(
        errorMessage(
          const ApiFailure(
            'raw',
            code: 'NETWORK',
            l10nKey: L10nKeys.errorsApiNetwork,
          ),
          en,
        ),
        'Unable to reach the server. Check your connection and try again.',
      );
      expect(
        errorMessage(
          const ApiFailure(
            'raw',
            code: 'RATE_LIMITED',
            params: <String, Object?>{'seconds': 9},
            l10nKey: L10nKeys.errorsApiRateLimitedSeconds,
          ),
          en,
        ),
        'You are acting too fast. Please wait 9s and try again.',
      );
      expect(
        errorMessage(
          const ApiFailure(
            'Custom server validation error',
            code: 'VALIDATION',
            status: 400,
          ),
          en,
        ),
        'Custom server validation error',
      );
    });
  });

  group('Language switchers UI', () {
    testWidgets('WelcomePage toggles VI <-> EN immediately', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.runAsync(() => AppLocalizations.load(const Locale('en')));
      final controller = LocaleController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        LocaleScope(
          controller: controller,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => MaterialApp(
              locale: controller.locale,
              supportedLocales: LocaleController.supportedLocales,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: WelcomePage(onEmail: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khám phá giao diện'), findsOneWidget);

      await tester.tap(find.byKey(const Key('welcomeLanguageToggle')));
      await tester.pumpAndSettle();

      expect(controller.languageCode, 'en');
      expect(find.text('Explore app UI'), findsOneWidget);
    });

    testWidgets('ProfileSettingsSection opens picker and switches to English', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.runAsync(() => AppLocalizations.load(const Locale('en')));
      final controller = LocaleController();
      final session = SessionController(
        ApiClient(
          config: AppConfig(),
          store: _MemoryTokenStore(),
        ),
      );
      final reminderCoordinator = ReminderCoordinator(
        session: session,
        platform: _NoopReminderPlatform(),
      );
      addTearDown(() {
        reminderCoordinator.dispose();
        session.dispose();
        controller.dispose();
      });

      await tester.pumpWidget(
        LocaleScope(
          controller: controller,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => MaterialApp(
              locale: controller.locale,
              supportedLocales: LocaleController.supportedLocales,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ProfileSettingsSection(
                    session: session,
                    reminderCoordinator: reminderCoordinator,
                    isGoogle: false,
                    hasFirebaseIdentity: false,
                    onPickTime: (_) async {},
                    onOpenChangePassword: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ngôn ngữ giao diện'), findsOneWidget);

      await tester.tap(find.byKey(const Key('profileLanguageSettingRow')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('languageOptionEn')));
      await tester.pumpAndSettle();

      expect(controller.languageCode, 'en');
      expect(find.text('App language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
    });

    testWidgets('Narrow 320px viewport renders EN WelcomePage & ProfileSettingsSection without overflow', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        LocaleController.storageKey: 'en',
      });
      await tester.runAsync(() => AppLocalizations.load(const Locale('en')));
      final controller = LocaleController(initialLocale: const Locale('en'));
      final session = SessionController(
        ApiClient(
          config: AppConfig(),
          store: _MemoryTokenStore(),
        ),
      );
      final reminderCoordinator = ReminderCoordinator(
        session: session,
        platform: _NoopReminderPlatform(),
      );
      addTearDown(() {
        reminderCoordinator.dispose();
        session.dispose();
        controller.dispose();
      });

      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        LocaleScope(
          controller: controller,
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: LocaleController.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: WelcomePage(onEmail: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Explore app UI'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        LocaleScope(
          controller: controller,
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: LocaleController.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProfileSettingsSection(
                  session: session,
                  reminderCoordinator: reminderCoordinator,
                  isGoogle: false,
                  hasFirebaseIdentity: false,
                  onPickTime: (_) async {},
                  onOpenChangePassword: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('App language'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AiTutorWelcomeHeroBento & QuickActionChips localize backend suggestions in EN', (tester) async {
      await tester.runAsync(() => AppLocalizations.load(const Locale('en')));
      const suggestions = <TutorSuggestion>[
        TutorSuggestion(
          id: 'review_yesterday',
          label: 'Ôn bài hôm qua: Present Simple',
          prompt: 'Kiểm tra lại kiến thức bài "Present Simple".',
          quickAction: 'REVIEW_YESTERDAY',
        ),
        TutorSuggestion(
          id: 'fsrs_story_drill',
          label: 'Ôn từ hay quên (Truyện ngắn)',
          prompt: 'Tạo giúp mình 1 đoạn truyện ngắn.',
          quickAction: 'FSRS_STORY_DRILL',
        ),
        TutorSuggestion(
          id: 'deck_generate',
          label: 'Tạo bộ từ chủ đề',
          prompt: 'Tạo giúp mình một bộ từ vựng.',
          quickAction: 'DECK_GENERATE',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: LocaleController.supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Column(
              children: [
                AiTutorQuickActionChips(
                  suggestions: suggestions,
                  enabled: true,
                  onTapChip: (_) {},
                ),
                Expanded(
                  child: AiTutorWelcomeHeroBento(
                    cefr: 'A1',
                    suggestions: suggestions,
                    onSelectSuggestion: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Review yesterday's lesson: Present Simple"), findsNWidgets(2));
      expect(find.text('Review tricky words (Short story)'), findsNWidgets(2));
      expect(find.text('Create topic word deck'), findsNWidgets(2));
      expect(find.text('Tạo bộ từ chủ đề'), findsNothing);
    });
  });
}
