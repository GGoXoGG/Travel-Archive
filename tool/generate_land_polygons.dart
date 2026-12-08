// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

void main() async {
  final file = File('assets/ne_110m_land.geojson');
  final jsonString = await file.readAsString();
  final data = json.decode(jsonString);

  final features = data['features'] as List;
  final dartPolygons = <List<Map<String, double>>>[];

  for (final feature in features) {
    if (feature['geometry'] == null) continue;
    final geoType = feature['geometry']['type'];
    final coords = feature['geometry']['coordinates'] as List;

    if (geoType == 'Polygon') {
      _processPolygon(coords, dartPolygons);
    } else if (geoType == 'MultiPolygon') {
      for (final polygonCoords in coords) {
        _processPolygon(polygonCoords, dartPolygons);
      }
    }
  }

  // Generate Dart Code
  final buffer = StringBuffer();
  buffer.writeln("import 'dart:ui';");
  buffer.writeln();
  buffer.writeln("const List<List<Offset>> worldMapPolygons = [");

  for (final poly in dartPolygons) {
    if (poly.isEmpty) continue;
    // Don't generate tiny islands (less than 3 points, not possible, but if area is too small)
    if (poly.length < 5 && _approxArea(poly) < 0.5) continue;

    buffer.writeln("  [");
    for (final point in poly) {
      final lon = point['lon']!.toStringAsFixed(3);
      final lat = point['lat']!.toStringAsFixed(3);
      buffer.writeln("    Offset($lon, $lat),");
    }
    buffer.writeln("  ],");
  }

  buffer.writeln("];");

  final outputFile = File(
    'lib/features/travel_book_v2/application/travel_book_world_map_polygons.dart',
  );
  await outputFile.writeAsString(buffer.toString());
  final pointCount = dartPolygons.fold<int>(
    0,
    (sum, poly) => sum + poly.length,
  );
  print('Generated ${dartPolygons.length} polygons / $pointCount points.');
}

void _processPolygon(List coords, List<List<Map<String, double>>> out) {
  // GeoJSON polygons have outer ring as first array, then holes.
  // We will only use the outer ring for simplicity, or we can just ignore holes and let them fill.
  // Actually, keeping holes might break the simple fill renderer since we don't use 'Path.fillType = evenOdd'.
  // Using just the outer boundary is optimal for our ultra-clean silhouette look!
  if (coords.isEmpty) return;
  final ring = coords.first as List;
  final polyPoints = <Map<String, double>>[];
  for (final pt in ring) {
    if (pt is! List || pt.length < 2) continue;
    polyPoints.add({
      'lon': (pt[0] as num).toDouble(),
      'lat': (pt[1] as num).toDouble(),
    });
  }

  if (polyPoints.length >= 3) {
    out.add(polyPoints);
  }
}

double _approxArea(List<Map<String, double>> poly) {
  if (poly.length < 3) return 0;
  double area = 0;
  for (var i = 0; i < poly.length; i++) {
    final cur = poly[i];
    final next = poly[(i + 1) % poly.length];
    area += cur['lon']! * next['lat']! - next['lon']! * cur['lat']!;
  }
  return (area / 2).abs();
}
