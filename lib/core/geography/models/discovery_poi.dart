/// Immutable input used by legacy-independent POI ranking policies.
class TripPoi {
  final String xid;
  final String name;
  final String kinds;
  final int rate;
  final double lat;
  final double lng;

  const TripPoi({
    required this.xid,
    required this.name,
    required this.kinds,
    required this.rate,
    required this.lat,
    required this.lng,
  });
}
