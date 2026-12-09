import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

class LocaleController extends ChangeNotifier {
  LocaleController({
    Locale initialLocale = defaultLocale,
    this.onLocaleChanged,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _locale = isSupported(initialLocale) ? initialLocale : defaultLocale,
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'lingoroad.appLocale';
  static const Locale defaultLocale = Locale('vi');
  static const List<Locale> supportedLocales = <Locale>[
    Locale('vi'),
    Locale('en'),
  ];

  final ValueChanged<String>? onLocaleChanged;
  final Future<SharedPreferences> Function() _preferencesProvider;

  Locale _locale;
  bool _loaded = false;
  bool _disposed = false;

  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;
  bool get isEnglish => _locale.languageCode == 'en';
  bool get loaded => _loaded;

  static bool isSupported(Locale locale) => supportedLocales.any(
    (Locale supported) => supported.languageCode == locale.languageCode,
  );

  static Locale resolveLanguageCode(String? code) {
    if (code == null) return defaultLocale;
    final String normalized = code.trim().toLowerCase();
    for (final Locale supported in supportedLocales) {
      if (supported.languageCode == normalized) return supported;
    }
    return defaultLocale;
  }

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await _preferencesProvider();
      final String? savedCode = prefs.getString(storageKey);
      final Locale resolved = resolveLanguageCode(savedCode);
      final bool changed = resolved.languageCode != _locale.languageCode;
      _locale = resolved;
      _loaded = true;
      if (!AppLocalizations.isCached(_locale.languageCode)) {
        await _preloadLocale(_locale);
      }
      if (_disposed) return;
      onLocaleChanged?.call(_locale.languageCode);
      if (changed) notifyListeners();
    } catch (_) {
      _loaded = true;
      if (!_disposed) onLocaleChanged?.call(_locale.languageCode);
    }
  }

  Future<void> setLocale(Locale next) async {
    if (!isSupported(next) || _disposed) return;
    if (next.languageCode == _locale.languageCode) return;
    if (!AppLocalizations.isCached(next.languageCode)) {
      await _preloadLocale(next);
    }
    if (_disposed) return;
    _locale = Locale(next.languageCode);
    onLocaleChanged?.call(_locale.languageCode);
    notifyListeners();
    try {
      final SharedPreferences prefs = await _preferencesProvider();
      await prefs.setString(storageKey, _locale.languageCode);
    } catch (_) {
      // Preference persistence failure should not revert active UI locale.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _preloadLocale(Locale locale) async {
    try {
      await AppLocalizations.load(locale);
    } catch (_) {
      // Pure unit tests without ServicesBinding fall back to default strings.
    }
  }

  Future<void> toggleLocale() => setLocale(
    isEnglish ? const Locale('vi') : const Locale('en'),
  );
}

class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier;
}
