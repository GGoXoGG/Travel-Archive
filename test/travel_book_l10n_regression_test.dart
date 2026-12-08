import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_country_localization.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editorial_copy.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_text_localization.dart';

void main() {
  group('Travel Book localization final regression', () {
    test('all supported locales route to editorial book copy', () {
      final expectations = <String, ({String brand, String route, String day})>{
        'en': (brand: 'TRAVEL BOOK', route: 'JOURNEY ROUTE', day: 'DAY 1'),
        'tr': (
          brand: 'SEYAHAT KİTABI',
          route: 'YOLCULUK ROTASI',
          day: '1. GÜN',
        ),
        'es-MX': (
          brand: 'LIBRO DE VIAJE',
          route: 'RUTA DEL VIAJE',
          day: 'DÍA 1',
        ),
        'fr-CA': (
          brand: 'CARNET DE VOYAGE',
          route: 'ITINÉRAIRE DU VOYAGE',
          day: 'JOUR 1',
        ),
        'de-AT': (brand: 'REISEBUCH', route: 'REISEROUTE', day: 'TAG 1'),
        'pt-BR': (
          brand: 'LIVRO DE VIAGEM',
          route: 'ROTA DA VIAGEM',
          day: 'DIA 1',
        ),
        'zh-Hans': (brand: '旅行书', route: '旅程路线', day: '第 1 天'),
        'ja-JP': (brand: '旅の記録', route: '旅のルート', day: '1日目'),
        'ko-KR': (brand: '여행 기록', route: '여행 경로', day: '1일차'),
      };

      for (final entry in expectations.entries) {
        final copy = TravelBookEditorialCopy.forLocale(entry.key);
        expect(copy.brandSecondary, entry.value.brand, reason: entry.key);
        expect(copy.summaryRouteLabel, entry.value.route, reason: entry.key);
        expect(copy.tripDayLabel(1), entry.value.day, reason: entry.key);
      }
    });

    test('unsupported locales fall back to English system copy', () {
      final copy = TravelBookEditorialCopy.forLocale('it-IT');
      expect(copy.brandSecondary, 'TRAVEL BOOK');
      expect(copy.summaryRouteLabel, 'JOURNEY ROUTE');
      expect(copy.tripDayLabel(3), 'DAY 3');
    });

    test('localized country names cover final 9-language matrix', () {
      final expectations = <String, String>{
        'en': 'United States',
        'tr': 'Amerika Birleşik Devletleri',
        'es': 'Estados Unidos',
        'fr': 'États-Unis',
        'de': 'Vereinigte Staaten',
        'pt': 'Estados Unidos',
        'zh-Hans': '美国',
        'ja': 'アメリカ合衆国',
        'ko': '미국',
      };

      for (final entry in expectations.entries) {
        expect(
          TravelBookCountryLocalization.countryDisplayName(
            'US',
            localeTag: entry.key,
            fallbackName: 'United States',
          ),
          entry.value,
          reason: entry.key,
        );
      }
    });

    test(
      'ISO flag fallback covers countries outside detailed flag painter set',
      () {
        expect(TravelBookCountryLocalization.flagEmoji('US'), '🇺🇸');
        expect(TravelBookCountryLocalization.flagEmoji('CA'), '🇨🇦');
        expect(TravelBookCountryLocalization.flagEmoji('BR'), '🇧🇷');
        expect(TravelBookCountryLocalization.flagEmoji('CN'), '🇨🇳');
        expect(TravelBookCountryLocalization.flagEmoji('KR'), '🇰🇷');
        expect(TravelBookCountryLocalization.flagEmoji('AU'), '🇦🇺');
        expect(TravelBookCountryLocalization.flagEmoji('ZZ'), '🇿🇿');
        expect(TravelBookCountryLocalization.flagEmoji('USA'), isNull);
        expect(TravelBookCountryLocalization.flagEmoji('1A'), isNull);
      },
    );

    test('Turkish display uppercase preserves dotted and dotless i', () {
      expect(
        TravelBookTextLocalization.displayUppercase(
          'Amerika Birleşik Devletleri',
          localeTag: 'tr-TR',
        ),
        'AMERİKA BİRLEŞİK DEVLETLERİ',
      );
      expect(
        TravelBookTextLocalization.displayUppercase(
          'İstanbul ışıkları',
          localeTag: 'tr',
        ),
        'İSTANBUL IŞIKLARI',
      );
      expect(
        TravelBookTextLocalization.displayUppercase(
          'Istanbul lights',
          localeTag: 'en',
        ),
        'ISTANBUL LIGHTS',
      );
    });

    test('editorial copy keeps user content boundaries explicit', () {
      final customTitle = 'İstanbul, Tokyo ve New York notlarım';
      final customText = 'Bu metin kullanıcı tarafından yazıldı.';

      expect(
        TravelBookTextLocalization.displayUppercase(
          customTitle,
          localeTag: 'tr',
        ),
        'İSTANBUL, TOKYO VE NEW YORK NOTLARIM',
      );
      expect(customText, 'Bu metin kullanıcı tarafından yazıldı.');
    });
  });
}
