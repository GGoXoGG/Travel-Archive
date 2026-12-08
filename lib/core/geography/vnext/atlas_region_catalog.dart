import '../../data/country_display_names.dart';
import 'geo_models.dart';

/// Selectable geographic surfaces that may be absent from an older or partial
/// core country catalog.
///
/// Current full packages include these rows in core. Keeping this fallback
/// lets an Atlas surface still open against an incomplete package without
/// duplicating any country already provided by that package.
abstract final class AtlasRegionCatalog {
  static const _regions = <_AtlasRegion>[
    _AtlasRegion('AQ', -82.0000, 0.0000),
    _AtlasRegion('BM', 32.3132, -64.7701),
    _AtlasRegion('EH', 24.7586, -12.0320),
    _AtlasRegion('FK', -51.7350, -59.5850),
    _AtlasRegion('GF', 3.4609, -53.4185),
    _AtlasRegion('GL', 74.1476, -41.0315),
    _AtlasRegion('NC', -21.1777, 165.5117),
    _AtlasRegion('PR', 18.2760, -66.4335),
    _AtlasRegion('TF', -49.1186, 69.4608),
    _AtlasRegion('XK', 42.6026, 20.9030),
  ];

  static List<GeoCountry> missingFrom(
    Iterable<GeoCountry> coreCountries, {
    required String locale,
  }) {
    final existing = <String>{
      for (final country in coreCountries) country.iso2.toUpperCase(),
    };
    return <GeoCountry>[
      for (var index = 0; index < _regions.length; index++)
        if (!existing.contains(_regions[index].iso2))
          _regions[index].toGeoCountry(locale, 10000 + index),
    ];
  }

  static GeoCountry? resolve(String id, {required String locale}) {
    final normalized = id.trim().toUpperCase();
    for (var index = 0; index < _regions.length; index++) {
      final region = _regions[index];
      if (normalized == region.iso2 || normalized == 'COUNTRY:${region.iso2}') {
        return region.toGeoCountry(locale, 10000 + index);
      }
    }
    return null;
  }
}

class _AtlasRegion {
  final String iso2;
  final double lat;
  final double lon;

  const _AtlasRegion(this.iso2, this.lat, this.lon);

  GeoCountry toGeoCountry(String locale, int displayRank) {
    final normalizedLocale = locale.trim().toLowerCase();
    final name =
        localizedCountryDisplayNames[normalizedLocale]?[iso2] ??
        localizedCountryDisplayNames['en']?[iso2] ??
        iso2;
    return GeoCountry('country:$iso2', iso2, name, lat, lon, displayRank);
  }
}
