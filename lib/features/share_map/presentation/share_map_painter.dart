import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/share_map_data.dart';
import '../data/share_map_theme.dart';

// ════════════════════════════════════════════════════════════════
//  MAP DATA — Natural Earth 50m with ISO_A2
// ════════════════════════════════════════════════════════════════

/// Parsed Natural Earth GeoJSON data.
class GeoJsonData {
  /// ISO-A2 → list of polygon rings (in lon/lat Offsets).
  final Map<String, List<List<Offset>>> countryPolygons;

  /// ISO-A2 → point (lon, lat) for tiny countries.
  final Map<String, Offset> tinyCountryPoints;

  GeoJsonData._(this.countryPolygons, this.tinyCountryPoints);

  static GeoJsonData? _cached;

  /// Force reload on next load() call.
  static void clearCache() => _cached = null;

  static Future<GeoJsonData> load() async {
    if (_cached != null) return _cached!;

    debugPrint('[ShareMap] Loading Natural Earth 50m data...');

    // ── Countries ──────────────────────────────
    final countriesRaw = await rootBundle.loadString(
      'assets/ne_50m_countries.geojson',
    );
    final countriesJson = jsonDecode(countriesRaw) as Map<String, dynamic>;
    final features = countriesJson['features'] as List<dynamic>;
    final polygons = <String, List<List<Offset>>>{};

    for (final feature in features) {
      final props = feature['properties'] as Map<String, dynamic>? ?? {};
      final code = props['ISO_A2'] as String?;
      if (code == null || code == '-99' || code.isEmpty) continue;

      final geometry = feature['geometry'] as Map<String, dynamic>;
      final type = geometry['type'] as String;
      final coords = geometry['coordinates'];
      final polys = <List<Offset>>[];

      if (type == 'Polygon') {
        final rings = coords as List;
        if (rings.isNotEmpty) polys.add(_toOffsets(rings[0] as List));
      } else if (type == 'MultiPolygon') {
        for (final p in (coords as List)) {
          final rings = p as List;
          if (rings.isNotEmpty) polys.add(_toOffsets(rings[0] as List));
        }
      }
      if (polys.isNotEmpty) {
        polygons.putIfAbsent(code, () => []).addAll(polys);
      }
    }

    debugPrint(
      '[ShareMap] Loaded ${polygons.length} countries with '
      '${polygons.values.fold<int>(0, (s, v) => s + v.length)} total polygons',
    );

    // ── Tiny countries ─────────────────────────
    final tinyRaw = await rootBundle.loadString(
      'assets/ne_50m_tiny_countries.geojson',
    );
    final tinyJson = jsonDecode(tinyRaw) as Map<String, dynamic>;
    final tinyFeatures = tinyJson['features'] as List<dynamic>;
    final tinyPoints = <String, Offset>{};

    for (final feature in tinyFeatures) {
      final props = feature['properties'] as Map<String, dynamic>? ?? {};
      final code = props['ISO_A2'] as String?;
      if (code == null || code == '-99') continue;

      final geometry = feature['geometry'] as Map<String, dynamic>;
      if (geometry['type'] == 'Point') {
        final c = geometry['coordinates'] as List;
        tinyPoints[code] = Offset(
          (c[0] as num).toDouble(),
          (c[1] as num).toDouble(),
        );
      }
    }

    debugPrint('[ShareMap] Loaded ${tinyPoints.length} tiny country points');

    _cached = GeoJsonData._(polygons, tinyPoints);
    return _cached!;
  }

  static List<Offset> _toOffsets(List ring) => ring
      .map<Offset>(
        (p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      )
      .toList();
}

// ════════════════════════════════════════════════════════════════
//  PROJECTIONS — Robinson & Winkel Tripel
// ════════════════════════════════════════════════════════════════

enum MapProjection { robinson, winkelTripel }

MapProjection projectionForFormat(ShareMapFormat format) {
  switch (format) {
    case ShareMapFormat.story:
      return MapProjection.winkelTripel;
    case ShareMapFormat.post:
      return MapProjection.robinson;
  }
}

Offset project(double lonDeg, double latDeg, MapProjection proj) {
  switch (proj) {
    case MapProjection.robinson:
      return _robinsonProject(lonDeg, latDeg);
    case MapProjection.winkelTripel:
      return _winkelTripelProject(lonDeg, latDeg);
  }
}

// ── Robinson ────────────────────────────────────────────────
const _robinsonTable = <List<double>>[
  [1.0000, 0.0000], // 0°
  [0.9986, 0.0620], // 5°
  [0.9954, 0.1240], // 10°
  [0.9900, 0.1860], // 15°
  [0.9822, 0.2480], // 20°
  [0.9730, 0.3100], // 25°
  [0.9600, 0.3720], // 30°
  [0.9427, 0.4340], // 35°
  [0.9216, 0.4958], // 40°
  [0.8962, 0.5571], // 45°
  [0.8679, 0.6176], // 50°
  [0.8350, 0.6769], // 55°
  [0.7986, 0.7346], // 60°
  [0.7597, 0.7903], // 65°
  [0.7186, 0.8435], // 70°
  [0.6732, 0.8936], // 75°
  [0.6213, 0.9394], // 80°
  [0.5722, 0.9761], // 85°
  [0.5322, 1.0000], // 90°
];

Offset _robinsonProject(double lonDeg, double latDeg) {
  final absLat = latDeg.abs().clamp(0.0, 90.0);
  final idx = absLat / 5.0;
  final i = idx.floor().clamp(0, 17);
  final t = idx - i;

  final plen = _robinsonTable[i][0] * (1 - t) + _robinsonTable[i + 1][0] * t;
  final pdfe = _robinsonTable[i][1] * (1 - t) + _robinsonTable[i + 1][1] * t;

  final x = 0.8487 * plen * (lonDeg * math.pi / 180.0);
  final y = 1.3523 * pdfe * (latDeg < 0 ? -1 : 1);

  return Offset(x, -y);
}

// ── Winkel Tripel ───────────────────────────────────────────
Offset _winkelTripelProject(double lonDeg, double latDeg) {
  final lon = lonDeg * math.pi / 180.0;
  final lat = latDeg * math.pi / 180.0;
  final phi1 = math.acos(2.0 / math.pi);

  final alpha = math.acos(math.cos(lat) * math.cos(lon / 2.0));
  final sinc = alpha == 0 ? 1.0 : math.sin(alpha) / alpha;

  final x =
      0.5 *
      (lon * math.cos(phi1) +
          (2.0 * math.cos(lat) * math.sin(lon / 2.0)) / sinc);
  final y = 0.5 * (lat + math.sin(lat) / sinc);

  return Offset(x, -y);
}

// ════════════════════════════════════════════════════════════════
//  PAINTER — Quality-optimized
// ════════════════════════════════════════════════════════════════

class ShareMapPainter extends CustomPainter {
  final GeoJsonData geoData;
  final Map<String, String> countryStatuses;
  final ShareMapTheme theme;
  final ShareMapLayers layers;
  final MapProjection projection;

  ShareMapPainter({
    required this.geoData,
    required this.countryStatuses,
    required this.theme,
    required this.layers,
    required this.projection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Scale factor: how many logical pixels wide is this canvas.
    // At preview size (~360px) scaleFactor ≈ 1.0
    // At export size (~3240px) scaleFactor ≈ 9.0
    // All stroke widths and sizes are multiplied by this to stay
    // visually consistent and pixel-sharp at any resolution.
    final scaleFactor = size.width / 360.0;

    // ── 1. Ocean fills entire canvas ───────────
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.ocean);

    // ── 2. Compute projection bounds (fine grid) ─
    final bounds = _computeProjectionBounds();

    // ── 3. Fit projected bounds into canvas ─────
    // No artificial margin — projection curves define the natural boundary.
    final availW = size.width;
    final availH = size.height;

    final scale = math.min(availW / bounds.width, availH / bounds.height);

    final mapW = bounds.width * scale;
    final mapH = bounds.height * scale;
    final offsetX = (size.width - mapW) / 2;
    final offsetY = (size.height - mapH) * 0.28;

    Offset toCanvas(Offset projected) {
      return Offset(
        offsetX + (projected.dx - bounds.left) * scale,
        offsetY + (projected.dy - bounds.top) * scale,
      );
    }

    // ── 4. Graticule ────────────────────────────
    _drawGraticule(canvas, toCanvas, scaleFactor);

    // ── 5. Countries ────────────────────────────
    _drawCountries(canvas, toCanvas, scale, scaleFactor);
  }

  // ── Projection bounds with fine 2° grid ─────────────────
  Rect _computeProjectionBounds() {
    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;

    // Fine 2°×2° grid → much more accurate bounds than 5°×10°
    for (double lat = -90; lat <= 90; lat += 2) {
      for (double lon = -180; lon <= 180; lon += 2) {
        final p = project(lon, lat, projection);
        if (p.dx < minX) minX = p.dx;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dy > maxY) maxY = p.dy;
      }
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  // ── Graticule — scale-aware stroke ──────────────────────
  void _drawGraticule(
    Canvas canvas,
    Offset Function(Offset) toCanvas,
    double sf,
  ) {
    final paint = Paint()
      ..color = theme.border.withValues(alpha: 0.12)
      ..strokeWidth = 0.4 * sf
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    final strongPaint = Paint()
      ..color = theme.border.withValues(alpha: 0.20)
      ..strokeWidth = 0.6 * sf
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    // Latitude lines every 30°
    for (double lat = -60; lat <= 60; lat += 30) {
      final path = Path();
      bool first = true;
      for (double lon = -180; lon <= 180; lon += 2) {
        final p = toCanvas(project(lon, lat, projection));
        first ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        first = false;
      }
      canvas.drawPath(path, lat == 0 ? strongPaint : paint);
    }

    // Longitude lines every 30°
    for (double lon = -180; lon <= 180; lon += 30) {
      final path = Path();
      bool first = true;
      for (double lat = -90; lat <= 90; lat += 2) {
        final p = toCanvas(project(lon, lat, projection));
        first ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        first = false;
      }
      canvas.drawPath(path, lon == 0 ? strongPaint : paint);
    }
  }

  // ── Countries — scale-aware borders, minimum area guard ──
  void _drawCountries(
    Canvas canvas,
    Offset Function(Offset) toCanvas,
    double mapScale,
    double sf,
  ) {
    // Scale-aware border: stays visually consistent at any resolution.
    // At preview (sf≈1): 0.5px  At export (sf≈9): 4.5px (still thin at 3240px)
    final borderPaint = Paint()
      ..color = theme.border.withValues(alpha: 0.50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5 * sf
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Thinner border for small polygons so they don't get swallowed
    final thinBorderPaint = Paint()
      ..color = theme.border.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.3 * sf
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Minimum polygon area in canvas pixels² below which we still
    // render but with a guaranteed minimum visual size.
    final minAreaThreshold = 4.0 * sf * sf;

    for (final entry in geoData.countryPolygons.entries) {
      final code = entry.key;
      final status = countryStatuses[code];
      final active = _isActive(status);

      final fillColor = _colorForStatus(status, active);
      final fill = Paint()
        ..style = PaintingStyle.fill
        ..color = fillColor
        ..isAntiAlias = true;

      for (final ring in entry.value) {
        if (ring.length < 3) continue;

        final path = Path();
        final points = <Offset>[];
        for (int i = 0; i < ring.length; i++) {
          final p = toCanvas(project(ring[i].dx, ring[i].dy, projection));
          points.add(p);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();

        // Use thinner border for small polygons
        final area = _polygonArea(points);
        final isSmall = area < minAreaThreshold;

        canvas.drawPath(path, fill);
        canvas.drawPath(path, isSmall ? thinBorderPaint : borderPaint);
      }
    }
  }

  // ── Helpers ────────────────────────────────────────────
  Color _colorForStatus(String? status, bool active) {
    if (active && status == 'visited') return theme.visited;
    if (active && status == 'planned') {
      return theme.planned.withValues(alpha: 0.75);
    }
    if (active && status == 'wishlist') {
      return theme.wishlist.withValues(alpha: 0.65);
    }
    return theme.land;
  }

  bool _isActive(String? s) =>
      (s == 'visited' && layers.showVisited) ||
      (s == 'planned' && layers.showPlanned) ||
      (s == 'wishlist' && layers.showWishlist);

  /// Shoelace formula for unsigned polygon area in pixels².
  double _polygonArea(List<Offset> pts) {
    double a = 0;
    for (int i = 0; i < pts.length; i++) {
      final j = (i + 1) % pts.length;
      a += pts[i].dx * pts[j].dy;
      a -= pts[j].dx * pts[i].dy;
    }
    return a.abs() / 2.0;
  }

  @override
  bool shouldRepaint(covariant ShareMapPainter o) =>
      o.theme.id != theme.id ||
      o.layers != layers ||
      o.countryStatuses != countryStatuses ||
      o.projection != projection;
}
