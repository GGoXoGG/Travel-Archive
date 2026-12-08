import 'dart:math' as math;

/// Computes the Sun's subsolar point (the lat/lon directly below the Sun)
/// from a UTC [DateTime].
///
/// Algorithm: simplified NOAA solar equations, accurate to ~0.5°.
/// No external API required — runs fully offline.
class SunPositionService {
  SunPositionService._();

  /// Returns the subsolar latitude and longitude for the given [utc] time.
  static ({double lat, double lon}) calculate(DateTime utc) {
    final jd = _julianDay(utc);
    final n = jd - 2451545.0; // Days since J2000.0

    // Mean longitude of the Sun (degrees)
    final L = (280.46 + 0.9856474 * n) % 360;

    // Mean anomaly of the Sun (degrees)
    final g = (357.528 + 0.9856003 * n) % 360;
    final gRad = _d2r(g);

    // Ecliptic longitude of the Sun
    final lambda = L + 1.915 * math.sin(gRad) + 0.020 * math.sin(2 * gRad);
    final lambdaRad = _d2r(lambda);

    // Obliquity of the ecliptic (Earth's axial tilt)
    final epsilon = 23.439 - 0.0000004 * n;
    final epsilonRad = _d2r(epsilon);

    // Solar declination (subsolar latitude)
    final sinDec = math.sin(epsilonRad) * math.sin(lambdaRad);
    final dec = _r2d(math.asin(sinDec));

    // Right ascension
    final ra = _r2d(
      math.atan2(
        math.cos(epsilonRad) * math.sin(lambdaRad),
        math.cos(lambdaRad),
      ),
    );

    // Equation of time (minutes)
    final eot = 4 * (L - ra);

    // Subsolar longitude: noon at the solar meridian
    final utcMinutes = utc.hour * 60.0 + utc.minute + utc.second / 60.0;
    // Correct offset for East/West
    var lon = 180 - (utcMinutes / 4) - eot;

    // Normalise to [-180, 180]
    lon = ((lon + 180) % 360) - 180;

    return (lat: dec, lon: lon);
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  static double _julianDay(DateTime utc) {
    final a = (14 - utc.month) ~/ 12;
    final y = utc.year + 4800 - a;
    final m = utc.month + 12 * a - 3;
    final jdn =
        utc.day +
        (153 * m + 2) ~/ 5 +
        365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 -
        32045;
    final fraction =
        (utc.hour - 12) / 24.0 + utc.minute / 1440.0 + utc.second / 86400.0;
    return jdn + fraction;
  }

  static double _d2r(double deg) => deg * math.pi / 180.0;
  static double _r2d(double rad) => rad * 180.0 / math.pi;
}
