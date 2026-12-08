import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/icu_placeholders.dart';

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

Map<String, dynamic> _arb(String locale) => Map<String, dynamic>.from(
  jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map,
);

Set<String> _normalKeys(Map<String, dynamic> source) => source.keys
    .where((key) => !key.startsWith('@'))
    .where((key) => key != '@@locale')
    .toSet();

void main() {
  group('Patch 7 on bir locale sözleşmesi', () {
    final localized = <String, Map<String, dynamic>>{
      for (final locale in _locales) locale: _arb(locale),
    };
    final english = localized['en']!;
    final keys = _normalKeys(english);

    test('on bir locale aynı normal anahtar kümesini taşır', () {
      expect(keys.length, greaterThan(777));
      for (final locale in _locales) {
        expect(_normalKeys(localized[locale]!), keys, reason: locale);
      }
    });

    test(
      'kullanıcıya gösterilen mesaj metadata ve placeholder şemasına sahip',
      () {
        for (final key in keys) {
          final metadata = english['@$key'];
          expect(metadata, isA<Map>(), reason: 'en:$key metadata');
          final map = Map<String, dynamic>.from(metadata as Map);
          expect(
            map['description'],
            isA<String>(),
            reason: 'en:$key description',
          );
          final schema = map['placeholders'] == null
              ? const <String, dynamic>{}
              : Map<String, dynamic>.from(map['placeholders'] as Map);
          final expected = schema.keys.toSet();
          if (expected.isNotEmpty) {
            for (final name in expected) {
              final field = Map<String, dynamic>.from(schema[name] as Map);
              expect(field['type'], isA<String>());
              expect(field['description'], isA<String>());
              expect(field['example'], isA<String>());
            }
          }

          for (final locale in _locales) {
            final arb = localized[locale]!;
            final value = arb[key];
            expect(value, isA<String>(), reason: '$locale:$key');
            expect(
              (value as String).trim(),
              isNotEmpty,
              reason: '$locale:$key',
            );
            final parsed = icuPlaceholders(value);
            final actual = parsed;
            expect(actual, expected, reason: '$locale:$key placeholders');
          }
        }
      },
    );

    test('plural mesajlar on bir locale içinde ICU plural yapısını korur', () {
      final pluralKeys = keys.where(
        (key) => (english[key] as String).contains(', plural,'),
      );
      expect(pluralKeys, isNotEmpty);
      for (final locale in _locales) {
        final arb = _arb(locale);
        for (final key in pluralKeys) {
          expect(
            (arb[key] as String).contains(', plural,'),
            isTrue,
            reason: '$locale:$key',
          );
        }
      }
    });

    test('plural sayaçları ekranda ham # işareti bırakmaz', () {
      for (final locale in _locales) {
        final arb = _arb(locale);
        for (final key in keys) {
          final message = arb[key] as String;
          if (!message.contains(', plural,')) continue;
          expect(message, isNot(contains('#')), reason: '$locale:$key');
        }
      }
    });
  });
}
