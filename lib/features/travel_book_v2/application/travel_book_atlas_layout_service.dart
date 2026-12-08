import 'dart:math' as math;
import 'package:flutter/painting.dart';

/// Geographic viewport shared by atlas backgrounds, routes, preview and PDF.
class TravelBookResolvedMapViewport {
  final double west;
  final double east;
  final double south;
  final double north;

  const TravelBookResolvedMapViewport({
    required this.west,
    required this.east,
    required this.south,
    required this.north,
  });

  double get width => math.max(east - west, 0.000001);
  double get height => math.max(north - south, 0.000001);
  double get centerLongitude => (west + east) / 2;
  bool get isFullWorld => width >= 359.999;

  double normalizeLon(double lon) =>
      TravelBookAtlasGeometry.longitudeNearest(lon, centerLongitude);
}

/// Resolves the smallest useful Travel Book atlas viewport.
///
/// The world fallback constants describe genuine near-global coverage and are
/// regression-tested. They intentionally do not classify an ordinary
/// transatlantic journey as a world map.
TravelBookResolvedMapViewport resolveAtlasViewport({
  required Iterable<Offset> points,
  required Size canvasSize,
  double paddingFraction = 0.18,
  double labelSafetyFraction = 0.07,
}) {
  final normalized = <Offset>[];
  for (final point in points) {
    if (!point.dx.isFinite || !point.dy.isFinite) continue;
    normalized.add(
      Offset(
        TravelBookAtlasGeometry.normalizeLongitude(point.dx),
        point.dy.clamp(-85.0, 85.0).toDouble(),
      ),
    );
  }

  if (normalized.isEmpty) {
    return const TravelBookResolvedMapViewport(
      west: -35,
      east: 55,
      south: 24,
      north: 62,
    );
  }

  final longitudes = <double>[for (final point in normalized) point.dx]..sort();
  final arc = _minimalLongitudeArc(longitudes);
  var south = normalized.first.dy;
  var north = normalized.first.dy;
  for (final point in normalized.skip(1)) {
    south = math.min(south, point.dy);
    north = math.max(north, point.dy);
  }

  final routeLonSpan = math.max(arc.east - arc.west, 0.01);
  final routeLatSpan = math.max(north - south, 0.01);
  const nearGlobalLongitudeSpan = 300.0;
  const broadGlobalLongitudeSpan = 240.0;
  const broadGlobalLatitudeSpan = 80.0;
  const nearGlobalLatitudeSpan = 150.0;
  final genuinelyGlobal =
      routeLonSpan >= nearGlobalLongitudeSpan ||
      routeLatSpan >= nearGlobalLatitudeSpan ||
      (routeLonSpan >= broadGlobalLongitudeSpan &&
          routeLatSpan >= broadGlobalLatitudeSpan);
  if (genuinelyGlobal) {
    return resolveFullWorldAtlasViewport(canvasSize: canvasSize);
  }

  final aspect = canvasSize.width > 0 && canvasSize.height > 0
      ? canvasSize.width / canvasSize.height
      : 1.55;
  final centerLon = (arc.west + arc.east) / 2;
  final centerLat = (south + north) / 2;
  final singleStop = normalized.length == 1;
  final visualPadding = (paddingFraction + labelSafetyFraction)
      .clamp(0.20, 0.36)
      .toDouble();

  var lonSpan = math.max(
    routeLonSpan * (1 + visualPadding * 2),
    routeLonSpan + (singleStop ? 0 : 4.0),
  );
  var latSpan = math.max(
    routeLatSpan * (1 + visualPadding * 2),
    routeLatSpan + (singleStop ? 0 : 3.0),
  );
  lonSpan = math.max(lonSpan, singleStop ? 18.0 : 22.0);
  latSpan = math.max(latSpan, singleStop ? 10.0 : 12.0);

  if (lonSpan / latSpan < aspect) {
    lonSpan = latSpan * aspect;
  } else {
    latSpan = lonSpan / aspect;
  }

  lonSpan = lonSpan.clamp(12.0, 330.0).toDouble();
  latSpan = latSpan.clamp(8.0, 170.0).toDouble();
  const minLat = -85.0;
  const maxLat = 85.0;
  final clampedCenterLat = latSpan >= maxLat - minLat
      ? 0.0
      : centerLat.clamp(minLat + latSpan / 2, maxLat - latSpan / 2).toDouble();

  return TravelBookResolvedMapViewport(
    west: centerLon - lonSpan / 2,
    east: centerLon + lonSpan / 2,
    south: clampedCenterLat - latSpan / 2,
    north: clampedCenterLat + latSpan / 2,
  );
}

TravelBookResolvedMapViewport resolveFullWorldAtlasViewport({
  required Size canvasSize,
}) {
  final aspect = canvasSize.width > 0 && canvasSize.height > 0
      ? canvasSize.width / canvasSize.height
      : 2.0;
  final latHalfSpan = (180.0 / aspect).clamp(90.0, 104.0).toDouble();
  return TravelBookResolvedMapViewport(
    west: -180,
    east: 180,
    south: -latHalfSpan,
    north: latHalfSpan,
  );
}

TravelBookResolvedMapViewport _minimalLongitudeArc(List<double> sorted) {
  if (sorted.length == 1) {
    return TravelBookResolvedMapViewport(
      west: sorted.first,
      east: sorted.first,
      south: 0,
      north: 0,
    );
  }
  var largestGap = -1.0;
  var gapStart = 0;
  for (var index = 0; index < sorted.length; index++) {
    final next = index == sorted.length - 1
        ? sorted.first + 360
        : sorted[index + 1];
    final gap = next - sorted[index];
    if (gap > largestGap) {
      largestGap = gap;
      gapStart = index;
    }
  }
  final start = (gapStart + 1) % sorted.length;
  final west = sorted[start];
  var east = sorted[gapStart];
  if (east < west) east += 360;
  return TravelBookResolvedMapViewport(
    west: west,
    east: east,
    south: 0,
    north: 0,
  );
}

/// Dateline-safe preprocessing for polygon rings and coastlines.
class TravelBookAtlasGeometry {
  const TravelBookAtlasGeometry._();

  static double normalizeLongitude(double lon) {
    var value = lon;
    while (value < -180) {
      value += 360;
    }
    while (value > 180) {
      value -= 360;
    }
    return value;
  }

  static double longitudeNearest(double lon, double reference) {
    final normalized = normalizeLongitude(lon);
    final turns = ((reference - normalized) / 360).round();
    return normalized + turns * 360;
  }

  static List<Offset> unwrapLine(
    List<Offset> points,
    TravelBookResolvedMapViewport viewport,
  ) {
    if (points.isEmpty) return const <Offset>[];
    final result = <Offset>[];
    var previous = longitudeNearest(points.first.dx, viewport.centerLongitude);
    result.add(Offset(previous, points.first.dy));
    for (final point in points.skip(1)) {
      previous = longitudeNearest(point.dx, previous);
      result.add(Offset(previous, point.dy));
    }
    return result;
  }

  static List<List<Offset>> visibleLineCopies(
    List<Offset> points,
    TravelBookResolvedMapViewport viewport,
  ) {
    final unwrapped = unwrapLine(points, viewport);
    if (unwrapped.length < 2) return const <List<Offset>>[];
    return _visibleShiftedCopies(unwrapped, viewport);
  }

  // Pole-spanning rings explicitly close across -180/+180 at the pole.
  // That edge spans the map; treating its endpoints as the same longitude
  // collapses the polar cap and leaves a 360-degree gap at the ring seam.
  static List<Offset> _unwrapRing(
    List<Offset> points,
    TravelBookResolvedMapViewport viewport,
  ) {
    if (points.isEmpty) return const [];
    final result = <Offset>[
      Offset(
        longitudeNearest(points.first.dx, viewport.centerLongitude),
        points.first.dy,
      ),
    ];
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final point = points[i];
      final polarEdge =
          (previous.dy.abs() - 90).abs() < 1e-6 &&
          (point.dy - previous.dy).abs() < 1e-6 &&
          (point.dx - previous.dx).abs() > 359.999;
      final lon = polarEdge
          ? result.last.dx + point.dx - previous.dx
          : longitudeNearest(point.dx, result.last.dx);
      result.add(Offset(lon, point.dy));
    }
    return result;
  }

  /// Returns polygon copies with every hole shifted with its outer ring.
  static List<List<List<Offset>>> visiblePolygonCopies(
    List<List<Offset>> rings,
    TravelBookResolvedMapViewport viewport,
  ) {
    if (rings.isEmpty || rings.first.length < 3) {
      return const <List<List<Offset>>>[];
    }
    final outer = _unwrapRing(rings.first, viewport);
    final outerCenter = _longitudeCenter(outer);
    final unwrappedRings = <List<Offset>>[outer];
    for (final ring in rings.skip(1)) {
      var unwrapped = _unwrapRing(ring, viewport);
      if (unwrapped.isEmpty) continue;
      final ringCenter = _longitudeCenter(unwrapped);
      final alignment = ((outerCenter - ringCenter) / 360).round() * 360.0;
      if (alignment != 0) {
        unwrapped = [
          for (final point in unwrapped) Offset(point.dx + alignment, point.dy),
        ];
      }
      unwrappedRings.add(unwrapped);
    }

    final copies = <List<List<Offset>>>[];
    for (final shift in _visibleShifts(outer, viewport)) {
      final shifted = <List<Offset>>[
        for (final ring in unwrappedRings)
          [for (final point in ring) Offset(point.dx + shift, point.dy)],
      ];
      if (_boundsFor(shifted.first).overlaps(_viewportRect(viewport))) {
        copies.add(shifted);
      }
    }
    return copies;
  }

  static List<List<Offset>> _visibleShiftedCopies(
    List<Offset> points,
    TravelBookResolvedMapViewport viewport,
  ) {
    return [
      for (final shift in _visibleShifts(points, viewport))
        [for (final point in points) Offset(point.dx + shift, point.dy)],
    ];
  }

  static Iterable<double> _visibleShifts(
    List<Offset> points,
    TravelBookResolvedMapViewport viewport,
  ) sync* {
    final bounds = _boundsFor(points);
    final minTurn = ((viewport.west - bounds.right) / 360).floor() - 1;
    final maxTurn = ((viewport.east - bounds.left) / 360).ceil() + 1;
    final viewportBounds = _viewportRect(viewport);
    for (var turn = minTurn; turn <= maxTurn; turn++) {
      final shift = turn * 360.0;
      if (bounds.shift(Offset(shift, 0)).overlaps(viewportBounds)) yield shift;
    }
  }

  static Rect _viewportRect(TravelBookResolvedMapViewport viewport) =>
      Rect.fromLTRB(
        viewport.west,
        viewport.south,
        viewport.east,
        viewport.north,
      );

  static Rect _boundsFor(List<Offset> points) {
    var west = points.first.dx;
    var east = west;
    var south = points.first.dy;
    var north = south;
    for (final point in points.skip(1)) {
      west = math.min(west, point.dx);
      east = math.max(east, point.dx);
      south = math.min(south, point.dy);
      north = math.max(north, point.dy);
    }
    return Rect.fromLTRB(west, south, east, north);
  }

  static double _longitudeCenter(List<Offset> points) {
    var west = points.first.dx;
    var east = west;
    for (final point in points.skip(1)) {
      west = math.min(west, point.dx);
      east = math.max(east, point.dx);
    }
    return (west + east) / 2;
  }
}

enum TravelBookAtlasLabelAnchor {
  north,
  northEast,
  east,
  southEast,
  south,
  southWest,
  west,
  northWest,
}

class TravelBookAtlasLabelRequest {
  final String id;
  final String text;
  final Offset marker;
  final int priority;
  final int sourceOrder;

  const TravelBookAtlasLabelRequest({
    required this.id,
    required this.text,
    required this.marker,
    required this.priority,
    required this.sourceOrder,
  });
}

class TravelBookAtlasLabelPlacement {
  final TravelBookAtlasLabelRequest request;
  final Rect? rect;
  final TravelBookAtlasLabelAnchor? anchor;
  final Offset? leaderEnd;

  const TravelBookAtlasLabelPlacement({
    required this.request,
    required this.rect,
    required this.anchor,
    required this.leaderEnd,
  });

  bool get suppressed => rect == null;
  bool get hasLeaderLine => leaderEnd != null;
}

class TravelBookAtlasLabelSolver {
  const TravelBookAtlasLabelSolver();

  List<TravelBookAtlasLabelPlacement> solve({
    required List<TravelBookAtlasLabelRequest> requests,
    required Rect mapRect,
    required List<Offset> routePoints,
    required double markerRadius,
    required TextStyle textStyle,
    required TextDirection textDirection,
    double horizontalPadding = 5,
    double verticalPadding = 2,
  }) {
    final ordered = [...requests]
      ..sort((a, b) {
        final priority = b.priority.compareTo(a.priority);
        return priority != 0
            ? priority
            : a.sourceOrder.compareTo(b.sourceOrder);
      });
    final markerRects = <Rect>[
      for (final request in requests)
        Rect.fromCircle(center: request.marker, radius: markerRadius + 2),
    ];
    final occupied = <Rect>[];
    final anchorUsage = <TravelBookAtlasLabelAnchor, int>{};
    final placements = <String, TravelBookAtlasLabelPlacement>{};

    for (final request in ordered) {
      final painter = TextPainter(
        text: TextSpan(text: request.text, style: textStyle),
        textDirection: textDirection,
        maxLines: 1,
      )..layout();
      final size = Size(
        painter.width + horizontalPadding * 2,
        painter.height + verticalPadding * 2,
      );
      final candidates = _candidates(
        marker: request.marker,
        labelSize: size,
        markerRadius: markerRadius,
        mapRect: mapRect,
      );
      _LabelCandidate? best;
      for (final candidate in candidates) {
        final outside = _outsideArea(candidate.rect, mapRect);
        final labelOverlap = occupied.fold<double>(
          0,
          (sum, rect) => sum + _intersectionArea(candidate.rect, rect),
        );
        final markerOverlap = markerRects.fold<double>(
          0,
          (sum, rect) => sum + _intersectionArea(candidate.rect, rect),
        );
        final routeCrossings = _routeCrossingCount(candidate.rect, routePoints);
        final edgeDistance = math.min(
          math.min(
            candidate.rect.left - mapRect.left,
            mapRect.right - candidate.rect.right,
          ),
          math.min(
            candidate.rect.top - mapRect.top,
            mapRect.bottom - candidate.rect.bottom,
          ),
        );
        final penalty =
            outside * 1200 +
            labelOverlap * 900 +
            markerOverlap * 700 +
            routeCrossings * 50000 +
            candidate.displacement * 1.8 +
            (edgeDistance < size.height * 0.4 ? 18 : 0) +
            (anchorUsage[candidate.anchor] ?? 0) * 2.5 +
            candidate.ring * 12;
        final resolved = candidate.withPenalty(
          penalty,
          hasHardCollision:
              outside > 0 || labelOverlap > 0 || markerOverlap > 0,
        );
        if (best == null || resolved.penalty < best.penalty) best = resolved;
      }

      if (best == null || best.hasHardCollision) {
        placements[request.id] = TravelBookAtlasLabelPlacement(
          request: request,
          rect: null,
          anchor: null,
          leaderEnd: null,
        );
        continue;
      }
      occupied.add(best.rect.inflate(2));
      anchorUsage[best.anchor] = (anchorUsage[best.anchor] ?? 0) + 1;
      placements[request.id] = TravelBookAtlasLabelPlacement(
        request: request,
        rect: best.rect,
        anchor: best.anchor,
        leaderEnd: best.ring == 0
            ? null
            : _nearestPoint(best.rect, request.marker),
      );
    }

    return [for (final request in requests) placements[request.id]!];
  }

  List<_LabelCandidate> _candidates({
    required Offset marker,
    required Size labelSize,
    required double markerRadius,
    required Rect mapRect,
  }) {
    final baseGap = math.max(markerRadius * 0.58, labelSize.height * 0.22);
    final maxSecondRing = math.min(
      mapRect.shortestSide * 0.11,
      markerRadius + labelSize.height * 1.65,
    );
    final result = <_LabelCandidate>[];
    for (var ring = 0; ring < 2; ring++) {
      final gap = ring == 0 ? baseGap : maxSecondRing;
      for (final anchor in TravelBookAtlasLabelAnchor.values) {
        final rect = _rectFor(
          marker: marker,
          size: labelSize,
          markerRadius: markerRadius,
          gap: gap,
          anchor: anchor,
        );
        result.add(
          _LabelCandidate(
            rect: rect,
            anchor: anchor,
            ring: ring,
            displacement: (rect.center - marker).distance,
          ),
        );
      }
    }
    return result;
  }

  Rect _rectFor({
    required Offset marker,
    required Size size,
    required double markerRadius,
    required double gap,
    required TravelBookAtlasLabelAnchor anchor,
  }) {
    final distance = markerRadius + gap;
    return switch (anchor) {
      TravelBookAtlasLabelAnchor.north => Rect.fromLTWH(
        marker.dx - size.width / 2,
        marker.dy - distance - size.height,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.northEast => Rect.fromLTWH(
        marker.dx + distance,
        marker.dy - distance - size.height,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.east => Rect.fromLTWH(
        marker.dx + distance,
        marker.dy - size.height / 2,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.southEast => Rect.fromLTWH(
        marker.dx + distance,
        marker.dy + distance,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.south => Rect.fromLTWH(
        marker.dx - size.width / 2,
        marker.dy + distance,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.southWest => Rect.fromLTWH(
        marker.dx - distance - size.width,
        marker.dy + distance,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.west => Rect.fromLTWH(
        marker.dx - distance - size.width,
        marker.dy - size.height / 2,
        size.width,
        size.height,
      ),
      TravelBookAtlasLabelAnchor.northWest => Rect.fromLTWH(
        marker.dx - distance - size.width,
        marker.dy - distance - size.height,
        size.width,
        size.height,
      ),
    };
  }

  double _outsideArea(Rect rect, Rect bounds) =>
      rect.width * rect.height - _intersectionArea(rect, bounds);

  double _intersectionArea(Rect a, Rect b) {
    final overlap = a.intersect(b);
    return overlap.width > 0 && overlap.height > 0
        ? overlap.width * overlap.height
        : 0;
  }

  int _routeCrossingCount(Rect rect, List<Offset> points) {
    var count = 0;
    for (var index = 1; index < points.length; index++) {
      if (_segmentIntersectsRect(points[index - 1], points[index], rect)) {
        count++;
      }
    }
    return count;
  }

  bool _segmentIntersectsRect(Offset a, Offset b, Rect rect) {
    if (rect.contains(a) || rect.contains(b)) return true;
    bool intersects(Offset c, Offset d) {
      final denominator =
          (b.dx - a.dx) * (d.dy - c.dy) - (b.dy - a.dy) * (d.dx - c.dx);
      if (denominator.abs() < 0.000001) return false;
      final ua =
          ((d.dx - c.dx) * (a.dy - c.dy) - (d.dy - c.dy) * (a.dx - c.dx)) /
          denominator;
      final ub =
          ((b.dx - a.dx) * (a.dy - c.dy) - (b.dy - a.dy) * (a.dx - c.dx)) /
          denominator;
      return ua >= 0 && ua <= 1 && ub >= 0 && ub <= 1;
    }

    return intersects(rect.topLeft, rect.topRight) ||
        intersects(rect.topRight, rect.bottomRight) ||
        intersects(rect.bottomRight, rect.bottomLeft) ||
        intersects(rect.bottomLeft, rect.topLeft);
  }

  Offset _nearestPoint(Rect rect, Offset point) => Offset(
    point.dx.clamp(rect.left, rect.right).toDouble(),
    point.dy.clamp(rect.top, rect.bottom).toDouble(),
  );
}

class _LabelCandidate {
  final Rect rect;
  final TravelBookAtlasLabelAnchor anchor;
  final int ring;
  final double displacement;
  final double penalty;
  final bool hasHardCollision;

  const _LabelCandidate({
    required this.rect,
    required this.anchor,
    required this.ring,
    required this.displacement,
    this.penalty = double.infinity,
    this.hasHardCollision = true,
  });

  _LabelCandidate withPenalty(double value, {required bool hasHardCollision}) =>
      _LabelCandidate(
        rect: rect,
        anchor: anchor,
        ring: ring,
        displacement: displacement,
        penalty: value,
        hasHardCollision: hasHardCollision,
      );
}
