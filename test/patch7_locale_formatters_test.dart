import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/utils/locale_formatters.dart';
import 'package:travel_archive/l10n/app_localizations.dart';

const _locales = <Locale>[
  Locale('tr'),
  Locale('en'),
  Locale('de'),
  Locale('es'),
  Locale('fr'),
  Locale('ja'),
  Locale('ko'),
  Locale('pt'),
  Locale('zh'),
];

void main() {
  testWidgets(
    'on bir locale sayı, tarih, koordinat ve ICU miktarlarını biçimler',
    (tester) async {
      for (final locale in _locales) {
        String? decimal;
        String? percent;
        String? coordinates;
        String? date;
        String? zero;
        String? one;
        String? two;
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            supportedLocales: MemoryMapLocalizations.supportedLocales,
            localizationsDelegates: const [
              MemoryMapLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) {
                decimal = LocaleFormatters.decimal(
                  context,
                  1234.5,
                  decimalDigits: 1,
                );
                percent = LocaleFormatters.percentage(context, .125);
                coordinates = LocaleFormatters.coordinates(
                  context,
                  41.1234,
                  29.9876,
                );
                date = LocaleFormatters.longDate(
                  context,
                  DateTime(2026, 7, 18),
                );
                zero = context.l10n.a11yCountryListSummary(0);
                one = context.l10n.a11yCountryListSummary(1);
                two = context.l10n.a11yCountryListSummary(2);
                return const SizedBox();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(decimal, isNotEmpty, reason: locale.toLanguageTag());
        expect(percent, isNotEmpty, reason: locale.toLanguageTag());
        expect(coordinates, contains('41'), reason: locale.toLanguageTag());
        expect(date, contains('2026'), reason: locale.toLanguageTag());
        expect(zero, isNot(equals(one)), reason: locale.toLanguageTag());
        expect(one, isNot(equals(two)), reason: locale.toLanguageTag());
      }
    },
  );

  testWidgets('virgüllü yereller koordinatları noktalı virgülle ayırır', (
    tester,
  ) async {
    String? coordinates;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) {
            coordinates = LocaleFormatters.coordinates(context, 41.5, 29.5);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(coordinates, contains(';'));
    expect(coordinates, contains('41,5'));
  });
}
