import 'dart:convert';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n_defaults.dart';
import 'l10n_keys.dart';
import 'locale_controller.dart';

class AppLocalizations {
  AppLocalizations(
    this.locale,
    this._strings, [
    this._fallbackStrings = kDefaultViTranslations,
  ]);

  final Locale locale;
  final Map<String, String> _strings;
  final Map<String, String> _fallbackStrings;

  static final Map<String, AppLocalizations> _cache = <String, AppLocalizations>{
    'vi': AppLocalizations(
      LocaleController.defaultLocale,
      kDefaultViTranslations,
      kDefaultViTranslations,
    ),
  };

  static AppLocalizations current = _cache['vi']!;

  static bool isCached(String languageCode) =>
      _cache.containsKey(languageCode);

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ?? current;

  static Future<AppLocalizations> load(
    Locale locale, {
    AssetBundle? bundle,
  }) async {
    final AssetBundle assetBundle = bundle ?? rootBundle;
    final String code = LocaleController.isSupported(locale)
        ? locale.languageCode
        : LocaleController.defaultLocale.languageCode;

    final Map<String, String> primary = await _loadLocaleStrings(
      assetBundle,
      code,
    );
    final Map<String, String> fallback = code == 'vi'
        ? primary
        : await _loadLocaleStrings(assetBundle, 'vi');

    final AppLocalizations instance = AppLocalizations(
      Locale(code),
      primary.isEmpty && code == 'vi' ? kDefaultViTranslations : primary,
      fallback.isEmpty ? kDefaultViTranslations : fallback,
    );
    _cache[code] = instance;
    current = instance;
    return instance;
  }

  @visibleForTesting
  static void resetForTest() {
    _cache
      ..clear()
      ..['vi'] = AppLocalizations(
        LocaleController.defaultLocale,
        kDefaultViTranslations,
        kDefaultViTranslations,
      );
    current = _cache['vi']!;
  }

  String tr(
    String key, {
    Map<String, Object?> args = const <String, Object?>{},
    int? count,
  }) {
    String? template;
    if (count != null) {
      final String pluralSuffix = count == 1 ? '_one' : '_other';
      template = _lookup('$key$pluralSuffix') ?? _lookup(key);
    } else {
      template = _lookup(key);
    }

    if (template == null) {
      assert(() {
        debugPrint('[AppLocalizations] Missing translation key: $key');
        return true;
      }());
      return key;
    }

    if (args.isEmpty && count == null) return template;
    final Map<String, Object?> resolvedArgs = count != null && !args.containsKey('count')
        ? <String, Object?>{...args, 'count': count}
        : args;

    return template.replaceAllMapped(
      RegExp(r'\{([a-zA-Z0-9_]+)\}'),
      (Match match) {
        final String name = match.group(1)!;
        if (!resolvedArgs.containsKey(name) || resolvedArgs[name] == null) {
          return match.group(0)!;
        }
        return resolvedArgs[name].toString();
      },
    );
  }

  String? _lookup(String key) =>
      _strings[key] ?? _fallbackStrings[key] ?? kDefaultViTranslations[key];

  static Future<Map<String, String>> _loadLocaleStrings(
    AssetBundle bundle,
    String code,
  ) async {
    final List<Map<String, String>> loadedModules = await Future.wait(
      L10nKeys.modules.map(
        (String module) => _loadModule(bundle, code, module),
      ),
    );
    final Map<String, String> merged = <String, String>{};
    for (final Map<String, String> map in loadedModules) {
      merged.addAll(map);
    }
    return merged;
  }

  static Future<Map<String, String>> _loadModule(
    AssetBundle bundle,
    String code,
    String module,
  ) async {
    try {
      final String raw = await bundle.loadString(
        'assets/translations/$code/$module.json',
      );
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const <String, String>{};
      final Map<String, String> out = <String, String>{};
      _flatten(decoded, module, out);
      return out;
    } catch (_) {
      return const <String, String>{};
    }
  }

  static void _flatten(
    Map<String, dynamic> map,
    String prefix,
    Map<String, String> out,
  ) {
    for (final MapEntry<String, dynamic> entry in map.entries) {
      final String nextKey = '$prefix.${entry.key}';
      final Object? value = entry.value;
      if (value is String) {
        out[nextKey] = value;
      } else if (value is Map<String, dynamic>) {
        _flatten(value, nextKey, out);
      }
    }
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => LocaleController.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) {
    final AppLocalizations? cached = AppLocalizations._cache[locale.languageCode];
    if (cached != null) {
      AppLocalizations.current = cached;
      return SynchronousFuture<AppLocalizations>(cached);
    }
    return AppLocalizations.load(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  String tr(
    String key, {
    Map<String, Object?> args = const <String, Object?>{},
    int? count,
  }) => l10n.tr(key, args: args, count: count);
}
