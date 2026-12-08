import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/providers/entity_providers.dart';
import 'package:travel_archive/app/providers/geographic_providers.dart';
import 'package:travel_archive/core/geography/vnext/geo_entity_repository.dart';
import 'package:travel_archive/app/providers/search_providers.dart';
import 'package:travel_archive/core/data/country_display_names.dart';
import 'package:travel_archive/core/utils/stable_poi_id.dart';
import 'package:travel_archive/core/geography/vnext/geo_models.dart';
import 'package:travel_archive/features/settings/presentation/app_licenses_screen.dart';
import 'package:travel_archive/l10n/memory_map_localizations.dart';

class PopularCatalog extends Fake implements GeoEntityRepository {
  List<String> names = ['東京', 'パリ'];
  List<String> requested = [];
  @override
  Future<List<GeoDestination>> immutableDestinationsByIds(
    Iterable<String> ids,
  ) async {
    requested = ids.toList();
    // Deliberately return worker rows in a different order than the curated list.
    return [
      for (var i = 0; i < names.length; i++)
        GeoDestination(
          stableId: i == 0 ? 'jp:tokyo' : 'fr:paris',
          countryIso2: i == 0 ? 'JP' : 'FR',
          name: names[i],
          lat: 0,
          lon: 0,
          destinationKind: 0,
          displayRank: i,
        ),
    ];
  }
}

void main() {
  test(
    'legacy OTM identity remains compatible without a production OTM client',
    () {
      expect(
        StablePoiId.generate(
          otmXid: 'N12345',
          name: 'Legacy',
          mappedType: 'museum',
          lat: 1,
          lon: 1,
          travelPlaceId: 'old',
        ),
        'otm:N12345',
      );
      for (final file
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart'))) {
        final source = file.readAsStringSync();
        expect(
          source,
          isNot(contains("import 'opentripmap_service.dart'")),
          reason: file.path,
        );
        expect(
          source,
          isNot(contains('api.opentripmap.com')),
          reason: file.path,
        );
        expect(
          source,
          isNot(contains('services/otm_client.dart')),
          reason: file.path,
        );
      }
    },
  );

  test('all UI languages have the complete synchronous country universe', () {
    final expected = MemoryMapLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();
    expect(localizedCountryDisplayNames.keys.toSet(), expected);
    final iso2s = localizedCountryDisplayNames['en']!.keys.toSet();
    for (final names in localizedCountryDisplayNames.values) {
      expect(names.keys.toSet(), iso2s);
      expect(names.values.every((name) => name.trim().isNotEmpty), isTrue);
    }
    expect(localizedCountryDisplayNames['ru']!['TR'], 'Турция');
    expect(localizedCountryDisplayNames['it']!['TR'], 'Turchia');
  });
  test(
    'German free-form Text labels remain consistent, not mistranslated as quotes',
    () {
      final de =
          jsonDecode(File('lib/l10n/app_de.arb').readAsStringSync()) as Map;
      for (final key in [
        'travelBookTextSectionTitle',
        'travelBookTemplateQuote',
        'travelBookFieldQuote',
        'travelBookPageKindQuote',
      ]) {
        expect(de[key], 'Text');
      }
    },
  );
  test(
    'popular suggestions use current catalog names and refresh after locale delivery',
    () async {
      final catalog = PopularCatalog();
      final container = ProviderContainer(
        overrides: [
          allCountriesProvider.overrideWith((ref) async => []),
          searchSuggestionDestinationsProvider.overrideWith((ref) async => []),
          geoEntityRepositoryProvider.overrideWith((ref) async => catalog),
        ],
      );
      addTearDown(container.dispose);
      final args = (rotation: 0, locale: const Locale('ja'));
      final provider = searchQuickSuggestionsProvider(args);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(popularSearchDestinationsProvider.future);
      expect(
        container.read(provider).map((item) => item.query).toSet(),
        catalog.names.toSet(),
      );
      expect(catalog.requested, [
        'fr:paris',
        'jp:tokyo',
        'it:rome',
        'tr:istanbul',
        'es:barcelona',
        'jp:kyoto',
      ]);
      expect(
        container
            .read(popularSearchDestinationsProvider)
            .requireValue
            .map((row) => row.stableId),
        ['fr:paris', 'jp:tokyo'],
      );
      catalog.names = ['Токио', 'Париж'];
      container.invalidate(geoEntityRepositoryProvider);
      await container.read(popularSearchDestinationsProvider.future);
      expect(
        container.read(provider).map((item) => item.query).toSet(),
        catalog.names.toSet(),
      );
    },
  );
  for (final locale in MemoryMapLocalizations.supportedLocales) {
    testWidgets('license attribution is localized in ${locale.languageCode}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
          supportedLocales: MemoryMapLocalizations.supportedLocales,
          home: const AppLicensesScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = MemoryMapLocalizations.of(
        tester.element(find.byType(AppLicensesScreen)),
      );
      expect(find.text(l10n.aboutPoweredByFlutter), findsOneWidget);
      if (locale.languageCode != 'en') {
        expect(find.text('Powered by Flutter'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
