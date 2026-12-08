import 'dart:async';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import 'geo_package_locator.dart';

/// Read-only, locale-scoped geography labels for surfaces whose content locale
/// can differ from the currently active app locale (for example a saved Travel
/// Book project). This deliberately does not activate or replace the app's
/// [GeoPackageManager] worker.
class GeoLocaleNameCatalog {
  final String locale;
  final Map<String, String> countriesByIso2;
  final Map<String, String> destinationsByStableId;

  const GeoLocaleNameCatalog({
    required this.locale,
    required this.countriesByIso2,
    required this.destinationsByStableId,
  });
}

class GeoLocaleNameResolver {
  final GeoPackageLocator _locator;
  final Map<String, Future<GeoLocaleNameCatalog>> _catalogs =
      <String, Future<GeoLocaleNameCatalog>>{};

  GeoLocaleNameResolver(this._locator);

  Future<GeoLocaleNameCatalog> catalogFor(String localeTag) {
    final languageCode = _normalizeLocale(localeTag);
    return _catalogs.putIfAbsent(languageCode, () async {
      try {
        final location = await _locator.locate(languageCode);
        final payload = await Isolate.run(
          () => _readCatalog(
            corePath: location.corePath,
            englishLocalePath: location.englishLocalePath,
            currentLocalePath: location.currentLocalePath,
            locale: location.locale,
          ),
        );
        return GeoLocaleNameCatalog(
          locale: payload.locale,
          countriesByIso2: Map<String, String>.unmodifiable(payload.countries),
          destinationsByStableId: Map<String, String>.unmodifiable(
            payload.destinations,
          ),
        );
      } catch (_) {
        _catalogs.remove(languageCode);
        rethrow;
      }
    });
  }

  static String _normalizeLocale(String localeTag) {
    final languageCode = localeTag
        .trim()
        .toLowerCase()
        .replaceAll('_', '-')
        .split('-')
        .first;
    return PlatformGeoPackageLocator.supportedLocales.contains(languageCode)
        ? languageCode
        : 'en';
  }
}

typedef _CatalogPayload = ({
  String locale,
  Map<String, String> countries,
  Map<String, String> destinations,
});

_CatalogPayload _readCatalog({
  required String corePath,
  required String englishLocalePath,
  required String currentLocalePath,
  required String locale,
}) {
  final core = sqlite3.open(corePath, mode: OpenMode.readOnly);
  final english = sqlite3.open(englishLocalePath, mode: OpenMode.readOnly);
  final current = currentLocalePath == englishLocalePath
      ? null
      : sqlite3.open(currentLocalePath, mode: OpenMode.readOnly);
  try {
    Map<int, String> localizedNames(
      Database db,
      String table,
      String idColumn,
    ) {
      return <int, String>{
        for (final row in db.select('SELECT $idColumn, name FROM $table'))
          if ((row['name'] as String?)?.trim().isNotEmpty == true)
            (row[idColumn] as num).toInt(): (row['name'] as String).trim(),
      };
    }

    final englishCountries = localizedNames(
      english,
      'country_names',
      'country_id',
    );
    final englishDestinations = localizedNames(
      english,
      'destination_names',
      'destination_id',
    );
    final localizedCountries = current == null
        ? englishCountries
        : localizedNames(current, 'country_names', 'country_id');
    final localizedDestinations = current == null
        ? englishDestinations
        : localizedNames(current, 'destination_names', 'destination_id');

    final countries = <String, String>{};
    for (final row in core.select('SELECT id, iso2 FROM countries')) {
      final id = (row['id'] as num).toInt();
      final iso2 = (row['iso2'] as String).trim().toUpperCase();
      final name = localizedCountries[id] ?? englishCountries[id];
      if (iso2.isNotEmpty && name != null && name.isNotEmpty) {
        countries[iso2] = name;
      }
    }

    final destinations = <String, String>{};
    for (final row in core.select('SELECT id, stable_id FROM destinations')) {
      final id = (row['id'] as num).toInt();
      final stableId = (row['stable_id'] as String).trim();
      final name = localizedDestinations[id] ?? englishDestinations[id];
      if (stableId.isNotEmpty && name != null && name.isNotEmpty) {
        destinations[stableId] = name;
      }
    }

    return (locale: locale, countries: countries, destinations: destinations);
  } finally {
    current?.close();
    english.close();
    core.close();
  }
}
