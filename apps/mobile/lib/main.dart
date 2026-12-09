import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/api/api_client.dart';
import 'core/app_startup_timing.dart';
import 'core/config/app_config.dart';
import 'core/l10n/app_localizations.dart';
import 'core/l10n/locale_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/session_controller.dart';
import 'features/demo_shell.dart';
import 'features/profile/reminder_coordinator.dart';
import 'core/auth/firebase_identity.dart';
import 'features/speaking/speaking_recorder.dart';

void main() {
  AppStartupTiming.start();
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(prepareSpeakingTemporaryAudio());
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.session, this.localeController});
  final SessionController? session;
  final LocaleController? localeController;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final ApiClient _apiClient = ApiClient(
    config: AppConfig(),
    store: SecureTokenStore(),
    identity: FirebaseIdentity(),
  );
  late final LocaleController _localeController =
      widget.localeController ??
      LocaleController(
        onLocaleChanged: (String code) => _apiClient.localeCode = code,
      );
  late final SessionController session =
      widget.session ?? SessionController(_apiClient);
  @override
  void initState() {
    super.initState();
    _apiClient.localeCode = _localeController.languageCode;
    if (widget.localeController == null) {
      unawaited(_localeController.load());
    }
    final reminderPlatform = MethodChannelReminderPlatform();
    session.onAccountCleared ??= reminderPlatform.cancelForAccount;
    session.onAccountReady ??= (accountId, profile) =>
        syncAccountReminderSchedule(
          platform: reminderPlatform,
          accountId: accountId,
          enabled: profile['reminderEnabled'] as bool? ?? true,
          localTime: profile['reminderTime'] as String? ?? '19:30',
        );
    session.initialize();
  }

  @override
  void dispose() {
    if (widget.session == null) session.dispose();
    if (widget.localeController == null) _localeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LocaleScope(
    controller: _localeController,
    child: ListenableBuilder(
      listenable: _localeController,
      builder: (BuildContext context, _) => MaterialApp(
        title: 'LingoRoad',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: _localeController.locale,
        supportedLocales: LocaleController.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ListenableBuilder(
          listenable: session,
          builder: (context, _) => DemoShell(session: session),
        ),
      ),
    ),
  );
}
