import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/poi/poi_category_catalog.dart';
import 'package:travel_archive/l10n/app_localizations.dart';

void main() {
  test('all 18 final POI categories have labels in all 11 locales', () async {
    const artsCulture = <String, String>{
      'de': 'Kunst und Kultur',
      'en': 'Arts & Culture',
      'es': 'Arte y cultura',
      'fr': 'Arts et culture',
      'it': 'Arte e cultura',
      'ja': '芸術・文化',
      'ko': '예술 및 문화',
      'pt': 'Arte e cultura',
      'ru': 'Искусство и культура',
      'tr': 'Sanat ve kültür',
      'zh': '艺术与文化',
    };

    expect(MemoryMapLocalizations.supportedLocales, hasLength(11));
    for (final locale in MemoryMapLocalizations.supportedLocales) {
      final l10n = await MemoryMapLocalizations.delegate.load(locale);
      final labels = PoiCategoryCatalog.orderedKeys
          .map(l10n.poiTypeLabel)
          .toList(growable: false);
      expect(labels, hasLength(18), reason: locale.languageCode);
      expect(labels.every((label) => label.trim().isNotEmpty), isTrue);
      expect(labels.toSet(), hasLength(18), reason: locale.languageCode);
      expect(
        l10n.poiTypeLabel(PoiCategoryCatalog.artsCulture),
        artsCulture[locale.languageCode],
      );
    }
  });

  test('country search hint is localized for every supported locale', () async {
    const expected = <String, String>{
      'tr': 'Gezi yeri veya mekân ara',
      'en': 'Search destinations or places',
      'de': 'Reiseziele oder Orte durchsuchen',
      'es': 'Buscar destinos o lugares',
      'fr': 'Rechercher des destinations ou des lieux',
      'it': 'Cerca destinazioni o luoghi',
      'ja': '旅行先またはスポットを検索',
      'ko': '여행지 또는 장소 검색',
      'pt': 'Pesquisar destinos ou locais',
      'ru': 'Поиск направлений или мест',
      'zh': '搜索目的地或地点',
    };

    for (final entry in expected.entries) {
      final l10n = await MemoryMapLocalizations.delegate.load(
        Locale(entry.key),
      );
      expect(l10n.countryDestinationAndPlaceSearchHint, entry.value);
    }
  });

  test(
    'POI visit status title is localized for every supported locale',
    () async {
      const expected = <String, String>{
        'tr': 'Ziyaret durumu',
        'en': 'Visit status',
        'de': 'Besuchsstatus',
        'es': 'Estado de la visita',
        'fr': 'Statut de visite',
        'ja': '訪問状況',
        'ko': '방문 상태',
        'pt': 'Estado da visita',
        'zh': '游览状态',
      };

      for (final entry in expected.entries) {
        final l10n = await MemoryMapLocalizations.delegate.load(
          Locale(entry.key),
        );
        expect(l10n.poiVisitStatusTitle, entry.value);
      }
    },
  );
}
