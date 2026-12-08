/// Immutable administrative anchor used by country surface construction.
class GeoPlace {
  final String geonameId;
  final String name;
  final String asciiName;
  final double lat;
  final double lng;
  final String countryCode;
  final int population;
  final String adminName;
  final String adminCode;
  final String featureCode;
  final int adminLevel;
  final bool isCapital;

  const GeoPlace({
    required this.geonameId,
    required this.name,
    required this.asciiName,
    required this.lat,
    required this.lng,
    required this.countryCode,
    required this.population,
    required this.adminName,
    required this.adminCode,
    required this.featureCode,
    required this.adminLevel,
    required this.isCapital,
  });
}
