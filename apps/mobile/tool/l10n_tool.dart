import 'dart:convert';
import 'dart:io';

/// Checks synchronization between `assets/translations/vi/` and `en/`
/// and generates `lib/core/l10n/l10n_keys.dart` + `lib/core/l10n/l10n_defaults.dart`.
///
/// Usage:
///   dart run tool/l10n_tool.dart                    # validate & regenerate Dart files
///   dart run tool/l10n_tool.dart --check            # validate & fail if generated files are stale
///   dart run tool/l10n_tool.dart --scan-hardcoded   # scan lib/core & lib/shared for hardcoded Vietnamese UI strings
void main(List<String> args) {
  final checkOnly = args.contains('--check');
  final scanHardcoded = args.contains('--scan-hardcoded');
  final root = Directory.current;
  final viDir = Directory('${root.path}/assets/translations/vi');
  final enDir = Directory('${root.path}/assets/translations/en');

  if (!viDir.existsSync() || !enDir.existsSync()) {
    stderr.writeln('Missing assets/translations/vi or assets/translations/en.');
    exit(1);
  }

  final viFiles = _listJsonFiles(viDir);
  final enFiles = _listJsonFiles(enDir);
  final viNames = viFiles.map(_baseName).toList()..sort();
  final enNames = enFiles.map(_baseName).toList()..sort();

  final errors = <String>[];
  if (!_listEquals(viNames, enNames)) {
    errors.add(
      'Module file mismatch between vi ($viNames) and en ($enNames).',
    );
  }

  final viFlat = <String, String>{};
  final enFlat = <String, String>{};

  for (final name in viNames) {
    final viFile = File('${viDir.path}/$name.json');
    _flattenFile(viFile, name, viFlat, errors);
    final enFile = File('${enDir.path}/$name.json');
    if (enFile.existsSync()) {
      _flattenFile(enFile, name, enFlat, errors);
    }
  }

  for (final key in viFlat.keys) {
    if (!enFlat.containsKey(key)) {
      errors.add('Missing key in en: $key');
      continue;
    }
    final viPlaceholders = _extractPlaceholders(viFlat[key]!);
    final enPlaceholders = _extractPlaceholders(enFlat[key]!);
    if (!_setEquals(viPlaceholders, enPlaceholders)) {
      errors.add(
        'Placeholder mismatch for "$key": vi=$viPlaceholders vs en=$enPlaceholders',
      );
    }
  }

  for (final key in enFlat.keys) {
    if (!viFlat.containsKey(key)) {
      errors.add('Extra key in en not present in vi: $key');
    }
  }

  if (errors.isNotEmpty) {
    for (final err in errors) {
      stderr.writeln('ERROR: $err');
    }
    exit(1);
  }

  final List<String> allKeys = <String>[];
  final Set<String> basePluralKeys = <String>{};
  for (final key in viFlat.keys) {
    allKeys.add(key);
    if (key.endsWith('_one')) {
      basePluralKeys.add(key.substring(0, key.length - 4));
    } else if (key.endsWith('_other')) {
      basePluralKeys.add(key.substring(0, key.length - 6));
    }
  }
  for (final base in basePluralKeys) {
    if (!viFlat.containsKey(base)) {
      allKeys.add(base);
    }
  }
  allKeys.sort();

  final keysContent = _generateKeysFile(viNames, allKeys);
  final defaultsContent = _generateDefaultsFile(viFlat);

  final keysFile = File('${root.path}/lib/core/l10n/l10n_keys.dart');
  final defaultsFile = File('${root.path}/lib/core/l10n/l10n_defaults.dart');

  if (checkOnly) {
    final stale = <String>[];
    if (!keysFile.existsSync() ||
        keysFile.readAsStringSync().replaceAll('\r\n', '\n') != keysContent) {
      stale.add(keysFile.path);
    }
    if (!defaultsFile.existsSync() ||
        defaultsFile.readAsStringSync().replaceAll('\r\n', '\n') !=
            defaultsContent) {
      stale.add(defaultsFile.path);
    }
    if (stale.isNotEmpty) {
      stderr.writeln(
        'Generated l10n files are out of date. Run `dart run tool/l10n_tool.dart`:\n${stale.join('\n')}',
      );
      exit(1);
    }
    stdout.writeln(
      'l10n_tool: OK (${viNames.length} modules, ${viFlat.length} keys verified).',
    );
    if (scanHardcoded) {
      _runHardcodedScan(root);
    }
    return;
  }

  keysFile.parent.createSync(recursive: true);
  keysFile.writeAsStringSync(keysContent);
  defaultsFile.writeAsStringSync(defaultsContent);
  stdout.writeln(
    'l10n_tool: Generated ${viFlat.length} keys across ${viNames.length} modules.',
  );
  if (scanHardcoded) {
    _runHardcodedScan(root);
  }
}

void _runHardcodedScan(Directory root) {
  final viPattern = RegExp(
    r'[àáảãạăắằẳẵặâấầẩẫậèéẻẽẹêếềểễệìíỉĩịòóỏõọôốồổỗộơớờởỡợùúủũụưứừửữựỳýỷỹỵđ'
    r'ÀÁẢÃẠĂẮẰẲẴẶÂẤẦẨẪẬÈÉẺẼẸÊẾỀỂỄỆÌÍỈĨỊÒÓỎÕỌÔỐỒỔỖỘƠỚỜỞỠỢÙÚỦŨỤƯỨỪỬỮỰỲÝỶỸỴĐ]',
  );
  final scanDirs = <Directory>[
    Directory('${root.path}/lib/core'),
    Directory('${root.path}/lib/shared'),
  ];
  final findings = <String>[];
  for (final dir in scanDirs) {
    if (!dir.existsSync()) continue;
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final fileName = entity.uri.pathSegments.isEmpty
          ? ''
          : entity.uri.pathSegments.last;
      if (fileName.startsWith('l10n_defaults')) continue;
      final lines = entity.readAsLinesSync();
      var parenBalance = 0;
      var inIgnoredCall = false;
      for (var i = 0; i < lines.length; i++) {
        final trimmed = lines[i].trim();
        if (trimmed.startsWith('//') ||
            trimmed.startsWith('/*') ||
            trimmed.startsWith('*')) {
          continue;
        }
        if (!inIgnoredCall &&
            (trimmed.contains('debugPrint(') ||
                trimmed.contains('ArgumentError'))) {
          inIgnoredCall = true;
          parenBalance = 0;
        }
        if (inIgnoredCall) {
          for (final code in trimmed.codeUnits) {
            if (code == 40) parenBalance++;
            if (code == 41) parenBalance--;
          }
          if (parenBalance <= 0 && trimmed.endsWith(';')) {
            inIgnoredCall = false;
          }
          continue;
        }
        if (viPattern.hasMatch(trimmed)) {
          findings.add('${entity.path}:${i + 1}: $trimmed');
        }
      }
    }
  }
  if (findings.isNotEmpty) {
    stderr.writeln('Hardcoded Vietnamese UI strings found:');
    for (final f in findings) {
      stderr.writeln('  $f');
    }
    exit(1);
  }
  stdout.writeln('l10n_tool: Hardcoded scan OK (0 findings in core/shared).');
}

List<File> _listJsonFiles(Directory dir) =>
    dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList();

String _baseName(File f) {
  final sep = f.path.lastIndexOf(Platform.pathSeparator);
  final slash = f.path.lastIndexOf('/');
  final idx = sep > slash ? sep : slash;
  final name = idx >= 0 ? f.path.substring(idx + 1) : f.path;
  return name.substring(0, name.length - 5);
}

void _flattenFile(
  File file,
  String module,
  Map<String, String> out,
  List<String> errors,
) {
  final Object? decoded;
  try {
    decoded = jsonDecode(file.readAsStringSync());
  } catch (e) {
    errors.add('Invalid JSON in ${file.path}: $e');
    return;
  }
  if (decoded is! Map<String, dynamic>) {
    errors.add('Root of ${file.path} must be a JSON object.');
    return;
  }
  _flattenMap(decoded, module, out, errors, file.path);
}

void _flattenMap(
  Map<String, dynamic> map,
  String prefix,
  Map<String, String> out,
  List<String> errors,
  String filePath,
) {
  for (final entry in map.entries) {
    final key = entry.key.trim();
    if (key.isEmpty) {
      errors.add('Empty key under "$prefix" in $filePath');
      continue;
    }
    final nextKey = '$prefix.$key';
    final value = entry.value;
    if (value is String) {
      out[nextKey] = value;
    } else if (value is Map<String, dynamic>) {
      _flattenMap(value, nextKey, out, errors, filePath);
    } else {
      errors.add(
        'Unsupported value type (${value.runtimeType}) at "$nextKey" in $filePath',
      );
    }
  }
}

Set<String> _extractPlaceholders(String text) {
  final reg = RegExp(r'\{([a-zA-Z0-9_]+)\}');
  return reg.allMatches(text).map((m) => m.group(1)!).toSet();
}

String _generateKeysFile(List<String> modules, List<String> keys) {
  final buf = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// Run `dart run tool/l10n_tool.dart` to regenerate.')
    ..writeln()
    ..writeln('class L10nKeys {')
    ..writeln('  L10nKeys._();')
    ..writeln()
    ..writeln('  static const List<String> modules = <String>[');
  for (final m in modules) {
    buf.writeln("    '$m',");
  }
  buf
    ..writeln('  ];')
    ..writeln();

  final usedIdentifiers = <String>{};
  for (final key in keys) {
    final ident = _toIdentifier(key);
    if (!usedIdentifiers.add(ident)) {
      throw StateError('Duplicate Dart identifier "$ident" for key "$key".');
    }
    buf.writeln("  static const String $ident = '$key';");
  }
  buf.writeln('}');
  return buf.toString();
}

String _generateDefaultsFile(Map<String, String> viFlat) {
  final buf = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// Run `dart run tool/l10n_tool.dart` to regenerate.')
    ..writeln()
    ..writeln('const Map<String, String> kDefaultViTranslations = <String, String>{');
  final sortedKeys = viFlat.keys.toList()..sort();
  for (final key in sortedKeys) {
    final escaped = _escapeDartString(viFlat[key]!);
    buf.writeln("  '$key': '$escaped',");
  }
  buf.writeln('};');
  return buf.toString();
}

String _toIdentifier(String flatKey) {
  final parts = flatKey.split(RegExp(r'[._-]+')).where((p) => p.isNotEmpty);
  final list = parts.toList();
  if (list.isEmpty) return 'unknownKey';
  final first = list.first.toLowerCase();
  final rest = list.skip(1).map((p) {
    if (p.isEmpty) return '';
    final normalized = p == p.toUpperCase() ? p.toLowerCase() : p;
    return normalized[0].toUpperCase() + normalized.substring(1);
  });
  return '$first${rest.join()}';
}

String _escapeDartString(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll('\n', r'\n')
    .replaceAll('\r', r'\r')
    .replaceAll(r'$', r'\$');

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _setEquals(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
