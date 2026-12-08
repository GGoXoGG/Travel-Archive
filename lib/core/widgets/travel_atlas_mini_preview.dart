import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../app/design/app_design.dart';
import '../database/app_database.dart';
import '../utils/geojson_loader.dart';

enum TravelAtlasPreviewTone { light, dark }

class TravelAtlasMiniPreview extends StatefulWidget {
  final List<Country> countries;
  final TravelAtlasPreviewTone tone;

  /// A compact atlas is often used as an orientation surface, where country
  /// fills already carry the visited-state meaning.  In that context pins in
  /// the centre of countries read as stray controls rather than information.
  final bool showVisitedMarkers;

  const TravelAtlasMiniPreview({
    super.key,
    required this.countries,
    this.tone = TravelAtlasPreviewTone.dark,
    this.showVisitedMarkers = true,
  });

  @override
  State<TravelAtlasMiniPreview> createState() => _TravelAtlasMiniPreviewState();
}

class _TravelAtlasMiniPreviewState extends State<TravelAtlasMiniPreview> {
  late final Future<List<CountryPolygon>> _polygonsFuture =
      GeoJsonLoader.load();

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return RepaintBoundary(
      child: FutureBuilder<List<CountryPolygon>>(
        future: _polygonsFuture,
        builder: (context, snapshot) {
          final polygons = snapshot.data;
          return CustomPaint(
            painter: _TravelAtlasPreviewPainter(
              colors: colors,
              countries: widget.countries,
              polygons: polygons,
              tone: widget.tone,
              showVisitedMarkers: widget.showVisitedMarkers,
              isLoading: snapshot.connectionState != ConnectionState.done,
              hasError: snapshot.hasError,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _TravelAtlasPreviewPainter extends CustomPainter {
  final AppColorTokens colors;
  final List<Country> countries;
  final List<CountryPolygon>? polygons;
  final TravelAtlasPreviewTone tone;
  final bool showVisitedMarkers;
  final bool isLoading;
  final bool hasError;

  const _TravelAtlasPreviewPainter({
    required this.colors,
    required this.countries,
    required this.polygons,
    required this.tone,
    required this.showVisitedMarkers,
    required this.isLoading,
    required this.hasError,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final dark = tone == TravelAtlasPreviewTone.dark;
    final visitedCountries = countries
        .where(
          (country) =>
              country.status.toLowerCase() == 'visited' ||
              country.visitedAt != null,
        )
        .toList(growable: false);
    final visitedIds = visitedCountries
        .map((country) => country.id.trim().toUpperCase())
        .where((id) => id.isNotEmpty)
        .toSet();

    _paintBackdrop(canvas, rect, dark);
    _paintGrid(canvas, size, dark);

    if (polygons != null && !hasError) {
      _paintPolygons(canvas, size, polygons!, visitedIds, dark);
    } else {
      _paintFallbackContinents(canvas, size, dark);
    }

    if (showVisitedMarkers) {
      _paintVisitedDots(canvas, size, visitedCountries, dark);
    }

    if (isLoading && visitedCountries.isEmpty) {
      _paintLoadingShimmer(canvas, size, dark);
    }
  }

  void _paintBackdrop(Canvas canvas, Rect rect, bool dark) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF101B25), Color(0xFF182838), Color(0xFF101821)]
            : [
                colors.surfaceSoft.withValues(alpha: 0.6),
                colors.surfaceRaised.withValues(alpha: 0.08),
              ],
      ).createShader(rect);
    canvas.drawRect(rect, paint);

    final glow = Paint()
      ..color = (dark ? const Color(0xFF53D1B4) : colors.accentWarm).withValues(
        alpha: dark ? 0.14 : 0.12,
      )
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);
    canvas.drawCircle(
      Offset(rect.width * 0.34, rect.height * 0.2),
      math.max(rect.width, rect.height) * 0.22,
      glow,
    );
  }

  void _paintGrid(Canvas canvas, Size size, bool dark) {
    final grid = Paint()
      ..color = (dark ? Colors.white : colors.primaryInk).withValues(
        alpha: dark ? 0.06 : 0.055,
      )
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    for (final lon in [-120.0, -60.0, 0.0, 60.0, 120.0]) {
      final x = _project(lon, 0, size).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (final lat in [-45.0, 0.0, 45.0]) {
      final y = _project(0, lat, size).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  void _paintPolygons(
    Canvas canvas,
    Size size,
    List<CountryPolygon> polygons,
    Set<String> visitedIds,
    bool dark,
  ) {
    final land = Paint()
      ..color = (dark ? const Color(0xFF6F8190) : colors.primaryInk).withValues(
        alpha: dark ? 0.24 : 0.09,
      )
      ..style = PaintingStyle.fill;
    final visited = Paint()
      ..color = (dark ? const Color(0xFF58DDBA) : colors.accentWarm).withValues(
        alpha: dark ? 0.78 : 0.58,
      )
      ..style = PaintingStyle.fill;
    final line = Paint()
      ..color = (dark ? Colors.white : colors.outlineSoft).withValues(
        alpha: dark ? 0.10 : 0.42,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.45;

    for (final country in polygons) {
      final isVisited = visitedIds.contains(country.iso2.toUpperCase());
      for (final ring in country.polygons) {
        if (ring.length < 3) continue;
        final path = _pathForRing(ring, size);
        if (path == null) continue;
        canvas.drawPath(path, isVisited ? visited : land);
        canvas.drawPath(path, line);
      }
    }
  }

  void _paintFallbackContinents(Canvas canvas, Size size, bool dark) {
    final fill = Paint()
      ..color = (dark ? const Color(0xFF6F8190) : colors.primaryInk).withValues(
        alpha: dark ? 0.2 : 0.08,
      )
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = (dark ? Colors.white : colors.outlineSoft).withValues(
        alpha: dark ? 0.08 : 0.36,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (final oval in [
      Rect.fromLTWH(
        size.width * 0.07,
        size.height * 0.22,
        size.width * 0.24,
        size.height * 0.2,
      ),
      Rect.fromLTWH(
        size.width * 0.2,
        size.height * 0.5,
        size.width * 0.16,
        size.height * 0.22,
      ),
      Rect.fromLTWH(
        size.width * 0.44,
        size.height * 0.25,
        size.width * 0.28,
        size.height * 0.22,
      ),
      Rect.fromLTWH(
        size.width * 0.52,
        size.height * 0.47,
        size.width * 0.14,
        size.height * 0.22,
      ),
      Rect.fromLTWH(
        size.width * 0.74,
        size.height * 0.48,
        size.width * 0.14,
        size.height * 0.12,
      ),
    ]) {
      canvas.drawOval(oval, fill);
      canvas.drawOval(oval, stroke);
    }
  }

  void _paintVisitedDots(
    Canvas canvas,
    Size size,
    List<Country> visitedCountries,
    bool dark,
  ) {
    if (visitedCountries.isEmpty) return;

    final dot = Paint()
      ..color = (dark ? const Color(0xFF76F0CF) : colors.accentWarm).withValues(
        alpha: dark ? 0.95 : 0.86,
      )
      ..style = PaintingStyle.fill;
    final halo = Paint()
      ..color =
          (dark ? const Color(0xFF76F0CF) : colors.primaryActionForeground)
              .withValues(alpha: dark ? 0.14 : 0.72)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = (dark ? const Color(0xFF0E1720) : colors.surfaceRaised)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (final country in visitedCountries.take(18)) {
      final point = _project(country.lon, country.lat, size);
      canvas.drawCircle(point, 6.2, halo);
      canvas.drawCircle(point, 3.5, dot);
      canvas.drawCircle(point, 3.5, stroke);
    }
  }

  void _paintLoadingShimmer(Canvas canvas, Size size, bool dark) {
    final paint = Paint()
      ..color = (dark ? Colors.white : colors.primaryInk).withValues(
        alpha: dark ? 0.06 : 0.04,
      );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.12,
          size.height * 0.72,
          size.width * 0.54,
          7,
        ),
        const Radius.circular(8),
      ),
      paint,
    );
  }

  Path? _pathForRing(List<LatLng> ring, Size size) {
    Path? currentPath;
    var hasLargeWrap = false;
    Offset? previous;

    for (final point in ring) {
      final next = _project(point.longitude, point.latitude, size);
      if (previous != null &&
          (next.dx - previous.dx).abs() > size.width * 0.5) {
        hasLargeWrap = true;
        break;
      }
      if (previous == null) {
        currentPath ??= Path();
        currentPath.moveTo(next.dx, next.dy);
      } else {
        currentPath!.lineTo(next.dx, next.dy);
      }
      previous = next;
    }

    if (currentPath == null || hasLargeWrap) return null;
    currentPath.close();
    return currentPath;
  }

  Offset _project(double lon, double lat, Size size) {
    final x = ((lon + 180) / 360).clamp(0.0, 1.0) * size.width;
    final y = ((90 - lat) / 180).clamp(0.0, 1.0) * size.height;
    return Offset(x, y);
  }

  @override
  bool shouldRepaint(covariant _TravelAtlasPreviewPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.countries != countries ||
        oldDelegate.polygons != polygons ||
        oldDelegate.tone != tone ||
        oldDelegate.showVisitedMarkers != showVisitedMarkers ||
        oldDelegate.isLoading != isLoading ||
        oldDelegate.hasError != hasError;
  }
}
