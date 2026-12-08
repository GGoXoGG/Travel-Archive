import 'dart:convert';
import 'dart:io';

import 'icu_placeholders.dart';

const _locales = <String>[
  'tr',
  'en',
  'de',
  'es',
  'fr',
  'it',
  'ja',
  'ko',
  'pt',
  'ru',
  'zh',
];
const _arbDirectory = 'lib/l10n';
const _unusedKeyReport = 'build/patch7_l10n_unused_keys.txt';
const _hardCodedAllowlist = 'tool/patch7_hard_coded_ui_allowlist.txt';

Never _fail(String message) => throw StateError('PATCH7_L10N: $message');

Map<String, Object?> _readArb(String locale) {
  final file = File('$_arbDirectory/app_$locale.arb');
  if (!file.existsSync()) _fail('Eksik ARB: ${file.path}');
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    _fail('Geçersiz ARB kökü: ${file.path}');
  }
  return Map<String, Object?>.from(decoded);
}

Set<String> _normalKeys(Map<String, Object?> arb) => arb.keys
    .where((key) => !key.startsWith('@'))
    .where((key) => key != '@@locale')
    .toSet();

bool _balancedBraces(String value) {
  var depth = 0;
  for (final codeUnit in value.codeUnits) {
    if (codeUnit == 123) depth++;
    if (codeUnit == 125 && --depth < 0) return false;
  }
  return depth == 0;
}

/// Flutter's generator is the authoritative ICU parser. This check catches
/// malformed brace structure before generation and CI invokes `gen-l10n`
/// before this tool, so both checks stay deterministic and complementary.
void _checkIcuShape(String locale, String key, String value) {
  if (!_balancedBraces(value)) {
    _fail('$locale:$key ICU parantezleri geçersiz.');
  }
  for (final marker in const <String>[', plural,', ', select,']) {
    if (!value.contains(marker)) continue;
    if (!RegExp(
      r'\{\s*[A-Za-z][A-Za-z0-9_]*\s*,\s*(plural|select)\s*,',
    ).hasMatch(value)) {
      _fail('$locale:$key ICU yapısı geçersiz.');
    }
  }
}

Set<String> _sourceDartFiles() {
  final directory = Directory('lib');
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.contains('/l10n/'))
      .map((file) => file.path)
      .toSet();
}

Set<String> _usedKeys(Set<String> keys) {
  final used = <String>{};
  final memberAccess = RegExp(r'\.([A-Za-z][A-Za-z0-9_]*)');
  for (final path in _sourceDartFiles()) {
    final source = File(path).readAsStringSync();
    for (final match in memberAccess.allMatches(source)) {
      final key = match.group(1)!;
      if (keys.contains(key)) {
        used.add(key);
      }
    }
  }
  return used;
}

void _writeUnusedKeyReport(Set<String> keys) {
  final unused = keys.difference(_usedKeys(keys)).toList()..sort();
  final report = File(_unusedKeyReport);
  report.parent.createSync(recursive: true);
  report.writeAsStringSync(
    '# Patch 7 kullanılmayan yerelleştirme anahtarı adayları\n'
    '# Dinamik/reflection çağrıları yanlış pozitif oluşturabilir; liste CI '
    'başarısızlığı değildir ve her sürümde deterministik üretilir.\n'
    'count=${unused.length}\n'
    '${unused.join('\n')}\n',
  );
}

void _checkHardCodedUiText() {
  final allowlist = File(_hardCodedAllowlist);
  if (!allowlist.existsSync()) {
    _fail('Hard-coded UI allowlist bulunamadı: $_hardCodedAllowlist');
  }
  final allowed = allowlist
      .readAsLinesSync()
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty && !line.startsWith('#'))
      .toSet();
  final literal = RegExp(
    r'''(?:Text|Tooltip)\s*\(\s*['"]([A-Za-z][^'"\n]{2,})['"]''',
  );
  final violations = <String>[];
  for (final path in _sourceDartFiles()) {
    if (path.contains('/debug/')) continue;
    final source = File(path).readAsStringSync();
    for (final match in literal.allMatches(source)) {
      final value = match.group(1)!.trim();
      if (!allowed.contains(value)) {
        violations.add('$path:$value');
      }
    }
  }
  if (violations.isNotEmpty) {
    _fail('ARB dışında kullanıcı metni bulundu: ${violations.join(' | ')}');
  }
}

void _checkMetadata(
  String locale,
  String key,
  Object? rawMetadata,
  Set<String> placeholders,
) {
  if (rawMetadata is! Map) _fail('$locale:$key için metadata yok.');
  final description = rawMetadata['description'];
  if (description is! String || description.trim().isEmpty) {
    _fail('$locale:$key için açıklama yok.');
  }
  final schema = rawMetadata['placeholders'];
  if (placeholders.isEmpty) return;
  if (schema is! Map) _fail('$locale:$key için placeholder şeması yok.');
  final schemaKeys = schema.keys.map((key) => key.toString()).toSet();
  if (schemaKeys.length != placeholders.length ||
      !schemaKeys.containsAll(placeholders)) {
    _fail('$locale:$key placeholder anahtarları mesajla eşleşmiyor.');
  }
  for (final placeholder in placeholders) {
    final metadata = schema[placeholder];
    if (metadata is! Map ||
        metadata['type'] is! String ||
        (metadata['type'] as String).isEmpty ||
        metadata['description'] is! String ||
        (metadata['description'] as String).isEmpty ||
        metadata['example'] is! String ||
        (metadata['example'] as String).isEmpty) {
      _fail('$locale:$key.$placeholder için type/description/example eksik.');
    }
  }
}

void main() {
  final source = _readArb('en');
  final sourceKeys = _normalKeys(source);
  if (sourceKeys.isEmpty) _fail('İngilizce kaynak anahtar kümesi boş.');

  for (final locale in _locales) {
    final arb = _readArb(locale);
    final keys = _normalKeys(arb);
    final missing = sourceKeys.difference(keys);
    final extra = keys.difference(sourceKeys);
    if (missing.isNotEmpty || extra.isNotEmpty) {
      _fail('$locale anahtar eşitliği bozuk; missing=$missing extra=$extra');
    }
    for (final key in sourceKeys) {
      final sourceValue = source[key];
      final value = arb[key];
      if (sourceValue is! String || value is! String || value.trim().isEmpty) {
        _fail('$locale:$key boş veya metin değil.');
      }
      _checkIcuShape(locale, key, value);
      final sourcePlaceholders = icuPlaceholders(sourceValue);
      final placeholders = icuPlaceholders(value);
      if (sourcePlaceholders.length != placeholders.length ||
          !sourcePlaceholders.containsAll(placeholders)) {
        _fail('$locale:$key placeholder kümesi İngilizce kaynakla eşleşmiyor.');
      }
      if (sourceValue.contains(', plural,') && !value.contains(', plural,')) {
        _fail('$locale:$key plural ICU yapısını kaybetti.');
      }
      if (sourceValue.contains(', select,') && !value.contains(', select,')) {
        _fail('$locale:$key select ICU yapısını kaybetti.');
      }
      _checkMetadata(locale, key, arb['@$key'], placeholders);
    }
  }

  final generated = File('lib/l10n/memory_map_localizations.dart');
  if (!generated.existsSync()) _fail('Üretilen yerelleştirme çıktısı eksik.');
  for (final key in sourceKeys) {
    if (!generated.readAsStringSync().contains(' $key') &&
        !generated.readAsStringSync().contains(' $key(')) {
      _fail('Üretilen çıktı $key için drift gösteriyor.');
    }
  }
  _checkHardCodedUiText();
  _writeUnusedKeyReport(sourceKeys);
  stdout.writeln(
    'PATCH7_L10N_OK locales=${_locales.length} keys=${sourceKeys.length} '
    'metadata=required placeholders=validated icu=balanced',
  );
}
