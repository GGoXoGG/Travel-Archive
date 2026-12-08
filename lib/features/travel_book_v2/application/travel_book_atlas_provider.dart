import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_map_snapshot_service.dart';
import 'travel_book_world_map_polygons.dart';

enum TravelBookAtlasScale { naturalEarth50m, naturalEarth110m, minimalFallback }

enum TravelBookAtlasProviderKind { naturalEarth, minimalLandmass }

class TravelBookAtlasStyle {
  final Color paper;
  final Color water;
  final Color land;
  final Color coastline;

  const TravelBookAtlasStyle({
    required this.paper,
    required this.water,
    required this.land,
    required this.coastline,
  });

  factory TravelBookAtlasStyle.premium() {
    return TravelBookAtlasStyle(
      paper: travelBookColorFromHex('#F8F4EE'),
      water: travelBookColorFromHex('#D7E6EB'),
      land: travelBookColorFromHex('#EFE5D6'),
      coastline: travelBookColorFromHex('#98A9A8'),
    );
  }

  /// Builds atlas paper, water, land and coast tones from the authored book
  /// palette. This keeps the map legible in both light and dark books while
  /// making Rota Atlası feel like part of the same physical volume.
  factory TravelBookAtlasStyle.fromTheme(TravelBookThemePack theme) {
    final background = travelBookColorFromHex(theme.colors.background);
    final surface = travelBookColorFromHex(theme.colors.surface);
    final accent = travelBookColorFromHex(theme.colors.accent);
    final ink = travelBookColorFromHex(theme.colors.textPrimary);
    final isDark = background.computeLuminance() < 0.179;
    return TravelBookAtlasStyle(
      paper: background,
      // Water stays in the quiet paper/surface family; land receives the
      // authored accent tint. Keeping those roles opposite makes continents
      // immediately readable instead of letting them dissolve into the page.
      water: Color.lerp(background, surface, isDark ? 0.72 : 0.82)!,
      land: Color.lerp(background, accent, isDark ? 0.30 : 0.18)!,
      coastline: Color.lerp(background, ink, isDark ? 0.42 : 0.30)!,
    );
  }
}

class TravelBookAtlasResult {
  final Uint8List bytes;
  final TravelBookResolvedMapViewport viewport;
  final TravelBookAtlasScale scale;
  final TravelBookAtlasProviderKind provider;

  const TravelBookAtlasResult({
    required this.bytes,
    required this.viewport,
    required this.scale,
    required this.provider,
  });
}

abstract class TravelBookAtlasProvider {
  Future<TravelBookAtlasResult?> renderAtlasBackground({
    required List<MapPin> pins,
    required Size pixelSize,
    required TravelBookAtlasStyle style,
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
  });
}

class TravelBookAtlasService implements TravelBookAtlasProvider {
  final List<TravelBookAtlasProvider> providers;

  const TravelBookAtlasService({
    this.providers = const <TravelBookAtlasProvider>[
      NaturalEarthAtlasProvider(),
      MinimalLandmassAtlasProvider(),
    ],
  });

  @override
  Future<TravelBookAtlasResult?> renderAtlasBackground({
    required List<MapPin> pins,
    required Size pixelSize,
    required TravelBookAtlasStyle style,
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
  }) async {
    for (final provider in providers) {
      final result = await provider.renderAtlasBackground(
        pins: pins,
        pixelSize: pixelSize,
        style: style,
        viewportMode: viewportMode,
      );
      if (result != null && result.bytes.isNotEmpty) {
        return result;
      }
    }
    return null;
  }
}

class NaturalEarthAtlasProvider implements TravelBookAtlasProvider {
  final String land50mAsset;
  final String coastline50mAsset;
  final String land110mAsset;
  final String coastline110mAsset;

  const NaturalEarthAtlasProvider({
    this.land50mAsset = 'assets/natural_earth/ne_50m_land.geojson',
    this.coastline50mAsset = 'assets/natural_earth/ne_50m_coastline.geojson',
    this.land110mAsset = 'assets/natural_earth/ne_110m_land.geojson',
    this.coastline110mAsset = 'assets/natural_earth/ne_110m_coastline.geojson',
  });

  @override
  Future<TravelBookAtlasResult?> renderAtlasBackground({
    required List<MapPin> pins,
    required Size pixelSize,
    required TravelBookAtlasStyle style,
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
  }) async {
    final viewport = viewportMode == TravelBookMapViewportMode.fullWorld
        ? resolveFullWorldAtlasViewport(canvasSize: pixelSize)
        : resolveAtlasViewport(points: _pinPoints(pins), canvasSize: pixelSize);
    if (!_isDrawable(pixelSize)) return null;

    var scale = _selectScale(viewport);
    var landAsset = scale == TravelBookAtlasScale.naturalEarth110m
        ? land110mAsset
        : land50mAsset;
    var coastlineAsset = scale == TravelBookAtlasScale.naturalEarth110m
        ? coastline110mAsset
        : coastline50mAsset;

    var land = await _loadNaturalEarthPolygons(landAsset);
    var coastline = await _loadNaturalEarthLines(coastlineAsset);

    if (land.isEmpty && scale == TravelBookAtlasScale.naturalEarth50m) {
      scale = TravelBookAtlasScale.naturalEarth110m;
      land = await _loadNaturalEarthPolygons(land110mAsset);
      coastline = await _loadNaturalEarthLines(coastline110mAsset);
    }
    if (land.isEmpty) return null;

    final bytes = await _renderNaturalEarthRaster(
      pixelSize: pixelSize,
      viewport: viewport,
      scale: scale,
      style: style,
      land: land,
      coastline: coastline,
    );
    if (bytes == null) return null;
    return TravelBookAtlasResult(
      bytes: bytes,
      viewport: viewport,
      scale: scale,
      provider: TravelBookAtlasProviderKind.naturalEarth,
    );
  }
}

class MinimalLandmassAtlasProvider implements TravelBookAtlasProvider {
  const MinimalLandmassAtlasProvider();

  @override
  Future<TravelBookAtlasResult?> renderAtlasBackground({
    required List<MapPin> pins,
    required Size pixelSize,
    required TravelBookAtlasStyle style,
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
  }) async {
    final viewport = viewportMode == TravelBookMapViewportMode.fullWorld
        ? resolveFullWorldAtlasViewport(canvasSize: pixelSize)
        : resolveAtlasViewport(points: _pinPoints(pins), canvasSize: pixelSize);
    if (!_isDrawable(pixelSize)) return null;

    final bytes = await _renderMinimalLandmassRaster(
      pixelSize: pixelSize,
      viewport: viewport,
      style: style,
    );
    if (bytes == null) return null;
    return TravelBookAtlasResult(
      bytes: bytes,
      viewport: viewport,
      scale: TravelBookAtlasScale.minimalFallback,
      provider: TravelBookAtlasProviderKind.minimalLandmass,
    );
  }
}

Iterable<Offset> _pinPoints(List<MapPin> pins) sync* {
  for (final pin in pins) {
    if (pin.lon.isFinite && pin.lat.isFinite) {
      yield Offset(pin.lon, pin.lat);
    }
  }
}

bool _isDrawable(Size size) {
  return size.width.isFinite &&
      size.height.isFinite &&
      size.width > 1 &&
      size.height > 1;
}

TravelBookAtlasScale _selectScale(TravelBookResolvedMapViewport viewport) {
  if (viewport.width >= 105 || viewport.height >= 62) {
    return TravelBookAtlasScale.naturalEarth110m;
  }
  return TravelBookAtlasScale.naturalEarth50m;
}

class _NaturalEarthPolygon {
  final List<List<Offset>> rings;

  const _NaturalEarthPolygon(this.rings);
}

class _NaturalEarthLine {
  final List<Offset> points;

  const _NaturalEarthLine(this.points);
}

final Map<String, Future<List<_NaturalEarthPolygon>>> _polygonAssetCache = {};
final Map<String, Future<List<_NaturalEarthLine>>> _lineAssetCache = {};

Future<List<_NaturalEarthPolygon>> _loadNaturalEarthPolygons(String asset) {
  return _polygonAssetCache[asset] ??= _readNaturalEarthPolygons(asset);
}

Future<List<_NaturalEarthLine>> _loadNaturalEarthLines(String asset) {
  return _lineAssetCache[asset] ??= _readNaturalEarthLines(asset);
}

Future<List<_NaturalEarthPolygon>> _readNaturalEarthPolygons(
  String asset,
) async {
  try {
    final text = await rootBundle.loadString(asset);
    final decoded = jsonDecode(text) as Map<String, dynamic>;
    final features = decoded['features'] as List<dynamic>? ?? const [];
    final polygons = <_NaturalEarthPolygon>[];
    for (final feature in features) {
      final geometry = (feature as Map<String, dynamic>)['geometry'];
      polygons.addAll(_polygonsFromGeometry(geometry));
    }
    return polygons;
  } catch (_) {
    return const <_NaturalEarthPolygon>[];
  }
}

Future<List<_NaturalEarthLine>> _readNaturalEarthLines(String asset) async {
  try {
    final text = await rootBundle.loadString(asset);
    final decoded = jsonDecode(text) as Map<String, dynamic>;
    final features = decoded['features'] as List<dynamic>? ?? const [];
    final lines = <_NaturalEarthLine>[];
    for (final feature in features) {
      final geometry = (feature as Map<String, dynamic>)['geometry'];
      lines.addAll(_linesFromGeometry(geometry));
    }
    return lines;
  } catch (_) {
    return const <_NaturalEarthLine>[];
  }
}

Iterable<_NaturalEarthPolygon> _polygonsFromGeometry(dynamic geometry) sync* {
  if (geometry is! Map<String, dynamic>) return;
  final type = geometry['type'] as String?;
  final coordinates = geometry['coordinates'];
  if (type == 'Polygon') {
    final polygon = _polygonFromCoordinates(coordinates);
    if (polygon != null) yield polygon;
  } else if (type == 'MultiPolygon' && coordinates is List<dynamic>) {
    for (final item in coordinates) {
      final polygon = _polygonFromCoordinates(item);
      if (polygon != null) yield polygon;
    }
  }
}

Iterable<_NaturalEarthLine> _linesFromGeometry(dynamic geometry) sync* {
  if (geometry is! Map<String, dynamic>) return;
  final type = geometry['type'] as String?;
  final coordinates = geometry['coordinates'];
  if (type == 'LineString') {
    final line = _lineFromCoordinates(coordinates);
    if (line != null) yield line;
  } else if (type == 'MultiLineString' && coordinates is List<dynamic>) {
    for (final item in coordinates) {
      final line = _lineFromCoordinates(item);
      if (line != null) yield line;
    }
  }
}

_NaturalEarthPolygon? _polygonFromCoordinates(dynamic coordinates) {
  if (coordinates is! List<dynamic>) return null;
  final rings = <List<Offset>>[];
  for (final ringCoordinates in coordinates) {
    final ring = _lineFromCoordinates(ringCoordinates)?.points;
    if (ring != null && ring.length >= 3) {
      rings.add(ring);
    }
  }
  return rings.isEmpty ? null : _NaturalEarthPolygon(rings);
}

_NaturalEarthLine? _lineFromCoordinates(dynamic coordinates) {
  if (coordinates is! List<dynamic>) return null;
  final points = <Offset>[];
  for (final pair in coordinates) {
    if (pair is! List<dynamic> || pair.length < 2) continue;
    final lon = (pair[0] as num?)?.toDouble();
    final lat = (pair[1] as num?)?.toDouble();
    if (lon == null || lat == null || !lon.isFinite || !lat.isFinite) {
      continue;
    }
    points.add(Offset(lon, lat));
  }
  return points.length < 2 ? null : _NaturalEarthLine(points);
}

Future<Uint8List?> _renderNaturalEarthRaster({
  required Size pixelSize,
  required TravelBookResolvedMapViewport viewport,
  required TravelBookAtlasScale scale,
  required TravelBookAtlasStyle style,
  required List<_NaturalEarthPolygon> land,
  required List<_NaturalEarthLine> coastline,
}) async {
  final width = pixelSize.width.round().clamp(2, 4096).toInt();
  final height = pixelSize.height.round().clamp(2, 4096).toInt();
  final rect = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  _paintAtlasBase(canvas, rect, style);
  canvas.save();
  canvas.clipRect(rect);

  final landFill = Paint()
    ..isAntiAlias = true
    ..color = style.land
    ..style = PaintingStyle.fill;
  final landEdge = Paint()
    ..isAntiAlias = true
    ..color = style.coastline.withValues(
      alpha: scale == TravelBookAtlasScale.naturalEarth110m ? 0.20 : 0.16,
    )
    ..style = PaintingStyle.stroke
    ..strokeWidth = scale == TravelBookAtlasScale.naturalEarth110m ? 0.42 : 0.34
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  for (final polygon in land) {
    final visibleCopies = TravelBookAtlasGeometry.visiblePolygonCopies(
      polygon.rings,
      viewport,
    );
    for (final copy in visibleCopies) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final ring in copy) {
        if (ring.length >= 3) {
          path.addPolygon([
            for (final point in ring)
              _projectUnwrapped(point.dx, point.dy, viewport, rect),
          ], true);
        }
      }
      if (!path.getBounds().overlaps(rect.inflate(8))) continue;
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, landEdge);
    }
  }

  if (coastline.isNotEmpty) {
    final coastlinePaint = Paint()
      ..isAntiAlias = true
      ..color = style.coastline.withValues(
        alpha: scale == TravelBookAtlasScale.naturalEarth110m ? 0.32 : 0.26,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = scale == TravelBookAtlasScale.naturalEarth110m
          ? 0.56
          : 0.44
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in coastline) {
      final copies = TravelBookAtlasGeometry.visibleLineCopies(
        line.points,
        viewport,
      );
      for (final copy in copies) {
        final path = _projectedUnwrappedLinePath(copy, viewport, rect);
        if (path != null) canvas.drawPath(path, coastlinePaint);
      }
    }
  }

  canvas.restore();
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data?.buffer.asUint8List();
}

Future<Uint8List?> _renderMinimalLandmassRaster({
  required Size pixelSize,
  required TravelBookResolvedMapViewport viewport,
  required TravelBookAtlasStyle style,
}) async {
  final width = pixelSize.width.round().clamp(2, 4096).toInt();
  final height = pixelSize.height.round().clamp(2, 4096).toInt();
  final rect = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  _paintAtlasBase(canvas, rect, style);
  canvas.save();
  canvas.clipRect(rect);

  final landFill = Paint()
    ..isAntiAlias = true
    ..color = style.land.withValues(alpha: 0.95)
    ..style = PaintingStyle.fill;
  final coast = Paint()
    ..isAntiAlias = true
    ..color = style.coastline.withValues(alpha: 0.16)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.42
    ..strokeJoin = StrokeJoin.round;

  for (final polygon in worldMapPolygons) {
    if (polygon.length < 3) continue;
    final copies = TravelBookAtlasGeometry.visiblePolygonCopies(<List<Offset>>[
      polygon,
    ], viewport);
    for (final copy in copies) {
      final projected = [
        for (final point in copy.first)
          _projectUnwrapped(point.dx, point.dy, viewport, rect),
      ];
      if (projected.length < 3) continue;
      final path = Path()..addPolygon(projected, true);
      if (!path.getBounds().overlaps(rect.inflate(8))) continue;
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, coast);
    }
  }

  canvas.restore();
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data?.buffer.asUint8List();
}

void _paintAtlasBase(Canvas canvas, Rect rect, TravelBookAtlasStyle style) {
  canvas.drawRect(rect, Paint()..color = style.paper);
  canvas.drawRect(rect, Paint()..color = style.water);
}

Path? _projectedUnwrappedLinePath(
  List<Offset> points,
  TravelBookResolvedMapViewport viewport,
  Rect rect,
) {
  if (points.length < 2) return null;
  final first = _projectUnwrapped(
    points.first.dx,
    points.first.dy.clamp(-85.0, 85.0).toDouble(),
    viewport,
    rect,
  );
  final path = Path()..moveTo(first.dx, first.dy);
  for (final point in points.skip(1)) {
    final projected = _projectUnwrapped(
      point.dx,
      point.dy.clamp(-85.0, 85.0).toDouble(),
      viewport,
      rect,
    );
    path.lineTo(projected.dx, projected.dy);
  }
  return path;
}

Offset _projectUnwrapped(
  double lon,
  double lat,
  TravelBookResolvedMapViewport viewport,
  Rect rect,
) {
  final x = rect.left + ((lon - viewport.west) / viewport.width) * rect.width;
  final y = rect.top + ((viewport.north - lat) / viewport.height) * rect.height;
  return Offset(x, y);
}
