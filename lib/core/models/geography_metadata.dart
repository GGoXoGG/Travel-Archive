abstract final class GeographyHydrationState {
  static const none = 'none';
  static const stub = 'stub';
  static const partial = 'partial';
  static const hydrated = 'hydrated';
}

abstract final class CountryDataSource {
  static const bootstrap = 'seeded_country';
}

abstract final class TravelPlaceSource {
  static const geonames = 'geonames';
  static const geonamesAdmin1 = 'geonames_admin1';
  static const user = 'user';
  static const anchorStub = 'anchor_stub';
  static const unknown = 'unknown';
}

abstract final class PoiSource {
  static const openTripMap = 'opentripmap';
  static const wikipedia = 'wikipedia';
  static const wikidata = 'wikidata';
  static const refDb = 'ref_db';
  static const user = 'user';
  static const anchorStub = 'anchor_stub';
  static const osmTag = 'osm_tag';
  static const unknown = 'unknown';
}
