import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/map_engine/native_annotations/app_map_feature.dart';
import 'package:travel_archive/core/map_engine/style/map_visual_tokens.dart';
import 'package:travel_archive/features/country/application/contextual_country_catalog.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('maps the seven independent countries to approved host maps', () {
    expect(
      ContextualCountryCatalog.links.map((link) => link.countryIso2).toSet(),
      <String>{'AD', 'BH', 'LI', 'MC', 'SM', 'SG', 'VA'},
    );
    expect(_targetsFor('FR'), <String>{'AD', 'MC'});
    expect(_targetsFor('ES'), <String>{'AD'});
    expect(_targetsFor('SA'), <String>{'BH'});
    expect(_targetsFor('QA'), <String>{'BH'});
    expect(_targetsFor('CH'), <String>{'LI'});
    expect(_targetsFor('AT'), <String>{'LI'});
    expect(_targetsFor('IT'), <String>{'SM', 'VA'});
    expect(_targetsFor('MY'), <String>{'SG'});
    expect(_targetsFor('ID'), <String>{'SG'});
  });

  test('links are presentation-only, unique, and backed by countries', () {
    final pairs = <String>{};
    for (final link in ContextualCountryCatalog.links) {
      expect(link.hostCountryIso2, isNot(link.countryIso2));
      expect(pairs.add('${link.hostCountryIso2}:${link.countryIso2}'), isTrue);
    }

    final database = sqlite3.open(
      'android/geo_seed/src/main/assets/geo_core.db',
      mode: OpenMode.readOnly,
    );
    try {
      for (final target
          in ContextualCountryCatalog.links
              .map((link) => link.countryIso2)
              .toSet()) {
        final rows = database.select(
          '''SELECT c.iso2, COUNT(d.id) destination_count
             FROM countries c
             LEFT JOIN destinations d ON d.country_id=c.id
             WHERE c.iso2=?
             GROUP BY c.id''',
          <Object?>[target],
        );
        expect(rows, hasLength(1), reason: '$target must remain a country');
        expect(
          rows.single['destination_count'] as int,
          greaterThan(0),
          reason: '$target destinations must stay owned by $target',
        );
      }
    } finally {
      database.close();
    }
  });

  test('host matching is normalized and unrelated maps stay unchanged', () {
    expect(_targetsFor(' fr '), <String>{'AD', 'MC'});
    expect(ContextualCountryCatalog.forHost('TR'), isEmpty);
  });

  test('only territorial enclaves use the regular green relationship', () {
    final enclosed = ContextualCountryCatalog.links
        .where(
          (link) => link.relationship == ContextualCountryRelationship.enclosed,
        )
        .map((link) => '${link.hostCountryIso2}:${link.countryIso2}')
        .toSet();

    expect(enclosed, <String>{'IT:SM', 'IT:VA'});
    expect(MapVisualTokens.contextualEnclaveCountry, MapVisualTokens.visited);
    expect(
      MapVisualTokens.contextualNeighborCountry,
      isNot(MapVisualTokens.contextualEnclaveCountry),
    );
    expect(
      AppMapFeatureCategory.contextualNeighborCountry,
      isNot(AppMapFeatureCategory.contextualEnclaveCountry),
    );
  });

  test('one destination opens city map and other counts open country map', () {
    final city = ContextualCountryNavigation.resolve(
      countryIso2: ' va ',
      destinationIds: const <String>['destination:VA:vatican-city'],
    );
    expect(city.kind, ContextualCountryOpenKind.cityMap);
    expect(city.countryIso2, 'VA');
    expect(city.destinationId, 'destination:VA:vatican-city');

    for (final destinations in const <List<String>>[
      <String>[],
      <String>['destination:BH:manama', 'destination:BH:muharraq'],
    ]) {
      final country = ContextualCountryNavigation.resolve(
        countryIso2: 'BH',
        destinationIds: destinations,
      );
      expect(country.kind, ContextualCountryOpenKind.countryMap);
      expect(country.destinationId, isNull);
    }
  });

  test(
    'country screen preserves contextual city and country return owners',
    () {
      final source = File(
        'lib/features/country/presentation/country_map_screen.dart',
      ).readAsStringSync();

      expect(source, contains('hostCountryId: widget.countryId'));
      expect(source, contains("'returnTo': widget.countryId"));
      expect(source, contains('cityOverlay.hostCountryId == widget.countryId'));
      expect(
        source,
        contains("'persistent-country-city-map:\${widget.countryId}'"),
      );
    },
  );
}

Set<String> _targetsFor(String host) => ContextualCountryCatalog.forHost(
  host,
).map((link) => link.countryIso2).toSet();
