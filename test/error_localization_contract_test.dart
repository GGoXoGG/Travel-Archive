import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('presentation code does not render raw exceptions or English errors', () {
    final violations = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => !file.path.contains('/l10n/'))
        .where((file) => !file.path.contains('/debug/'))
        .where(
          (file) =>
              file.path.contains('/presentation/') ||
              file.path.contains('/core/widgets/'),
        );

    final directEnglishUi = RegExp(
      r'''(?:Text|SelectableText|Tooltip)\s*\(\s*['"]([A-Za-z][^'"\n]{2,})['"]''',
    );
    final rawExceptionField = RegExp(
      r'''(?:title|detail|message|errorText)\s*:\s*'''
      r'''(?:error|err|exception|failure|e)\s*\.\s*'''
      r'''(?:toString\s*\(|message\b|safeMessage\b|errorMessage\b)''',
    );
    final rawExceptionText = RegExp(
      r'''(?:Text|SelectableText)\s*\(\s*'''
      r'''(?:error|err|exception|failure|e)\s*\.\s*'''
      r'''(?:toString\s*\(|message\b|safeMessage\b|errorMessage\b)''',
    );

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in directEnglishUi.allMatches(source)) {
        final text = match.group(1)!;
        if (_looksLikeEnglishFailure(text)) {
          violations.add('${file.path}: hard-coded error text "$text"');
        }
      }
      if (rawExceptionField.hasMatch(source) ||
          rawExceptionText.hasMatch(source)) {
        violations.add('${file.path}: raw exception rendered in UI');
      }
      for (final call in _callsNamed(source, 'AppFeedback.showStatus')) {
        if (call.contains('AppFeedbackKind.error') &&
            (call.contains('.toString()') ||
                call.contains('.safeMessage') ||
                RegExp(r'''(?:title|detail)\s*:\s*['"]''').hasMatch(call))) {
          violations.add('${file.path}: unsafe error feedback payload');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('every non-English locale translates every error-related key', () {
    final english = _arb('en');
    final errorKey = RegExp(
      r'(error|fail|invalid|unavailable|notFound|required|denied|unable|'
      r'tryAgain|somethingWentWrong|couldNot|missing|unsupported)',
      caseSensitive: false,
    );
    final errorKeys = english.keys
        .where((key) => !key.startsWith('@') && errorKey.hasMatch(key))
        .toSet();
    final violations = <String>[];

    for (final locale in const [
      'de',
      'es',
      'fr',
      'ja',
      'ko',
      'pt',
      'tr',
      'zh',
    ]) {
      final localized = _arb(locale);
      for (final key in errorKeys) {
        final value = localized[key];
        if (value is! String || value.trim().isEmpty) {
          violations.add('$locale:$key is missing');
        } else if (value == english[key]) {
          violations.add('$locale:$key still contains the English source');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}

bool _looksLikeEnglishFailure(String value) => RegExp(
  r'\b(error|failed|failure|invalid|unavailable|not found|required|denied|'
  r'unable|try again|something went wrong|could not|cannot|unsupported)\b',
  caseSensitive: false,
).hasMatch(value);

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

Iterable<String> _callsNamed(String source, String name) sync* {
  var cursor = 0;
  while (true) {
    final start = source.indexOf(name, cursor);
    if (start < 0) return;
    final open = source.indexOf('(', start + name.length);
    if (open < 0) return;
    var depth = 0;
    var quote = 0;
    var escaped = false;
    for (var index = open; index < source.length; index++) {
      final unit = source.codeUnitAt(index);
      if (quote != 0) {
        if (escaped) {
          escaped = false;
        } else if (unit == 92) {
          escaped = true;
        } else if (unit == quote) {
          quote = 0;
        }
        continue;
      }
      if (unit == 39 || unit == 34) {
        quote = unit;
      } else if (unit == 40) {
        depth++;
      } else if (unit == 41 && --depth == 0) {
        yield source.substring(start, index + 1);
        cursor = index + 1;
        break;
      }
      if (index == source.length - 1) return;
    }
  }
}
