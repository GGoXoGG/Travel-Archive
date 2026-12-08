import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_atlas_layout_service.dart';
import 'travel_book_world_map_polygons.dart';

export 'travel_book_atlas_layout_service.dart';

const _darkWorldBasemapAsset = 'assets/globe/textures/earth_day.jpg';
Future<ui.Image?>? _darkWorldBasemapFuture;

Future<ui.Image?> _loadDarkWorldBasemap() {
  return _darkWorldBasemapFuture ??= () async {
    try {
      final data = await rootBundle.load(_darkWorldBasemapAsset);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }();
}

class TravelBookMapSnapshotService {
  const TravelBookMapSnapshotService();

  Future<Uint8List> renderSnapshot({
    required List<MapPin> pins,
    required TravelBookThemePack theme,
    ui.Size size = const ui.Size(1200, 1600),
    TravelBookMapViewportMode viewportMode = TravelBookMapViewportMode.fitRoute,
    TravelBookMapVisualStyle visualStyle = TravelBookMapVisualStyle.lightAtlas,
    bool showLabels = true,
    String? localeTag,
  }) async {
    final basemapImage =
        visualStyle == TravelBookMapVisualStyle.darkSatellite &&
            viewportMode == TravelBookMapViewportMode.fullWorld
        ? await _loadDarkWorldBasemap()
        : null;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = TravelBookMapSnapshotPainter(
      pins: pins,
      theme: theme,
      viewportMode: viewportMode,
      visualStyle: visualStyle,
      showLabels: showLabels,
      localeTag: localeTag,
      basemapImage: basemapImage,
    );
    painter.paint(canvas, Size(size.width, size.height));
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return bytes?.buffer.asUint8List() ?? Uint8List(0);
  }
}

class TravelBookMapSnapshotPreview extends StatefulWidget {
  final List<MapPin> pins;
  final TravelBookThemePack theme;
  final TravelBookMapViewportMode viewportMode;
  final TravelBookMapVisualStyle visualStyle;
  final bool showLabels;
  final String? localeTag;

  const TravelBookMapSnapshotPreview({
    super.key,
    required this.pins,
    required this.theme,
    this.viewportMode = TravelBookMapViewportMode.fitRoute,
    this.visualStyle = TravelBookMapVisualStyle.lightAtlas,
    this.showLabels = true,
    this.localeTag,
  });

  @override
  State<TravelBookMapSnapshotPreview> createState() =>
      _TravelBookMapSnapshotPreviewState();
}

class _TravelBookMapSnapshotPreviewState
    extends State<TravelBookMapSnapshotPreview> {
  ui.Image? _basemapImage;

  @override
  void initState() {
    super.initState();
    _loadBasemap();
  }

  @override
  void didUpdateWidget(covariant TravelBookMapSnapshotPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visualStyle != widget.visualStyle ||
        oldWidget.viewportMode != widget.viewportMode) {
      _loadBasemap();
    }
  }

  Future<void> _loadBasemap() async {
    if (widget.visualStyle != TravelBookMapVisualStyle.darkSatellite ||
        widget.viewportMode != TravelBookMapViewportMode.fullWorld) {
      if (mounted) {
        setState(() {
          _basemapImage = null;
        });
      }
      return;
    }
    final image = await _loadDarkWorldBasemap();
    if (!mounted) return;
    setState(() {
      _basemapImage = image;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: TravelBookMapSnapshotPainter(
        pins: widget.pins,
        theme: widget.theme,
        viewportMode: widget.viewportMode,
        visualStyle: widget.visualStyle,
        showLabels: widget.showLabels,
        localeTag: widget.localeTag,
        basemapImage: _basemapImage,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class TravelBookMapSnapshotPainter extends CustomPainter {
  final List<MapPin> pins;
  final TravelBookThemePack theme;
  final TravelBookMapViewportMode viewportMode;
  final TravelBookMapVisualStyle visualStyle;
  final bool showLabels;
  final String? localeTag;
  final ui.Image? basemapImage;

  const TravelBookMapSnapshotPainter({
    required this.pins,
    required this.theme,
    this.viewportMode = TravelBookMapViewportMode.fitRoute,
    this.visualStyle = TravelBookMapVisualStyle.lightAtlas,
    this.showLabels = true,
    this.localeTag,
    this.basemapImage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tokens = _MapVisualTokens.resolve(
      theme: theme,
      visualStyle: visualStyle,
    );
    final rect = Offset.zero & size;

    _paintBackground(canvas, rect, tokens);
    _paintAtmosphericBackground(canvas, rect, tokens);

    if (pins.isEmpty) {
      _paintEmptyState(canvas, size, tokens);
      return;
    }

    final projection = _createProjection(size);
    final normalizedPins = [
      for (final pin in pins)
        _SnapshotPin(pin: pin, position: projection.project(pin.lon, pin.lat)),
    ];

    _paintGrid(canvas, size, projection, tokens);
    _paintBasemapImage(canvas, projection, tokens);
    _paintContinents(canvas, projection, tokens);
    _paintRoute(canvas, normalizedPins, tokens);
    _paintMarkers(canvas, normalizedPins, tokens);
    if (showLabels) {
      _paintLabels(canvas, normalizedPins, tokens);
    }
  }

  void _paintBackground(Canvas canvas, Rect rect, _MapVisualTokens tokens) {
    if (tokens.backgroundEnd == null) {
      canvas.drawRect(rect, Paint()..color = tokens.background);
      return;
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          tokens.background,
          tokens.backgroundEnd!,
        ]),
    );
  }

  void _paintAtmosphericBackground(
    Canvas canvas,
    Rect rect,
    _MapVisualTokens tokens,
  ) {
    if (basemapImage == null ||
        visualStyle != TravelBookMapVisualStyle.darkSatellite ||
        viewportMode != TravelBookMapViewportMode.fullWorld) {
      return;
    }

    final imageRect = Rect.fromLTWH(
      0,
      0,
      basemapImage!.width.toDouble(),
      basemapImage!.height.toDouble(),
    );
    final imageAspect = imageRect.width / imageRect.height;
    final rectAspect = rect.width / rect.height;
    Rect sourceRect;
    if (imageAspect > rectAspect) {
      final width = imageRect.height * rectAspect;
      sourceRect = Rect.fromLTWH(
        (imageRect.width - width) / 2,
        0,
        width,
        imageRect.height,
      );
    } else {
      final height = imageRect.width / rectAspect;
      sourceRect = Rect.fromLTWH(
        0,
        (imageRect.height - height) / 2,
        imageRect.width,
        height,
      );
    }

    canvas.drawImageRect(
      basemapImage!,
      sourceRect,
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          const Color(0xFF062131).withValues(alpha: 0.56),
          const Color(0xFF0D2A36).withValues(alpha: 0.46),
        ]),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(rect.width * 0.52, rect.height * 0.42),
          rect.longestSide * 0.62,
          [Colors.white.withValues(alpha: 0.10), Colors.transparent],
        ),
    );
  }

  void _paintGrid(
    Canvas canvas,
    Size size,
    _MapProjection projection,
    _MapVisualTokens tokens,
  ) {
    if (tokens.grid.a <= 0) return;

    if (visualStyle == TravelBookMapVisualStyle.darkSatellite) {
      canvas.drawRect(
        projection.mapRect.inflate(40),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(size.width * 0.48, size.height * 0.44),
            size.longestSide * 0.34,
            [Colors.white.withValues(alpha: 0.025), Colors.transparent],
          ),
      );
      return;
    }

    final paint = Paint()
      ..color = tokens.grid
      ..style = PaintingStyle.stroke
      ..strokeWidth = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? 0.9
          : 0.6;

    for (int lon = -150; lon <= 150; lon += 30) {
      final path = Path();
      bool started = false;
      for (int lat = -60; lat <= 85; lat += 5) {
        final point = projection.project(lon.toDouble(), lat.toDouble());
        if (!started) {
          path.moveTo(point.dx, point.dy);
          started = true;
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path, paint);
    }

    for (int lat = -40; lat <= 80; lat += 20) {
      final path = Path();
      bool started = false;
      for (int lon = -180; lon <= 180; lon += 6) {
        final point = projection.project(lon.toDouble(), lat.toDouble());
        if (!started) {
          path.moveTo(point.dx, point.dy);
          started = true;
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  void _paintBasemapImage(
    Canvas canvas,
    _MapProjection projection,
    _MapVisualTokens tokens,
  ) {
    if (basemapImage == null ||
        visualStyle != TravelBookMapVisualStyle.darkSatellite ||
        viewportMode != TravelBookMapViewportMode.fullWorld) {
      return;
    }

    final imageRect = Rect.fromLTWH(
      0,
      0,
      basemapImage!.width.toDouble(),
      basemapImage!.height.toDouble(),
    );
    final mapRect = projection.mapRect;
    final plate = RRect.fromRectAndRadius(mapRect, const Radius.circular(16));
    canvas.drawRRect(
      plate.shift(const Offset(0, 8)),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
    canvas.save();
    canvas.clipRRect(plate);
    canvas.drawImageRect(
      basemapImage!,
      imageRect,
      mapRect,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.drawRect(
      mapRect,
      Paint()
        ..color = const Color(0xFF082334).withValues(alpha: 0.24)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      mapRect,
      Paint()
        ..shader = ui.Gradient.linear(
          mapRect.topCenter,
          mapRect.bottomCenter,
          [
            Colors.white.withValues(alpha: 0.06),
            Colors.transparent,
            tokens.background.withValues(alpha: 0.18),
          ],
          const [0.0, 0.42, 1.0],
        ),
    );
    canvas.restore();
    canvas.drawRRect(
      plate,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  void _paintContinents(
    Canvas canvas,
    _MapProjection projection,
    _MapVisualTokens tokens,
  ) {
    if (basemapImage != null &&
        visualStyle == TravelBookMapVisualStyle.darkSatellite &&
        viewportMode == TravelBookMapViewportMode.fullWorld) {
      return;
    }

    final fill = Paint()
      ..color = tokens.continentFill
      ..style = PaintingStyle.fill;
    final highlight = Paint()
      ..color = tokens.continentHighlight
      ..style = PaintingStyle.fill;
    final coast = Paint()
      ..color = tokens.coastline
      ..style = PaintingStyle.stroke
      ..strokeWidth = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? 1.1
          : 0.8;

    for (final polygon in worldMapPolygons) {
      final path = Path();
      bool first = true;
      for (final point in polygon) {
        final screenPoint = projection.project(point.dx, point.dy);
        if (first) {
          path.moveTo(screenPoint.dx, screenPoint.dy);
          first = false;
        } else {
          path.lineTo(screenPoint.dx, screenPoint.dy);
        }
      }
      path.close();
      canvas.drawPath(path, fill);
      if (visualStyle == TravelBookMapVisualStyle.darkSatellite) {
        canvas.drawPath(path, highlight);
      }
      canvas.drawPath(path, coast);
    }
  }

  void _paintRoute(
    Canvas canvas,
    List<_SnapshotPin> pins,
    _MapVisualTokens tokens,
  ) {
    if (pins.length < 2) return;

    final path = Path()..moveTo(pins.first.position.dx, pins.first.position.dy);
    for (var i = 1; i < pins.length; i++) {
      final previous = pins[i - 1].position;
      final current = pins[i].position;
      final distance = (current - previous).distance;
      final curveHeight = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? math.max(distance * 0.09, 12.0).clamp(12.0, 34.0)
          : math.max(distance * 0.12, 8.0).clamp(8.0, 48.0);
      final sign = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? (current.dx >= previous.dx ? -1.0 : 1.0)
          : (i.isOdd ? -1.0 : 1.0);
      final midpoint = Offset(
        (previous.dx + current.dx) / 2,
        (previous.dy + current.dy) / 2 + sign * curveHeight,
      );
      path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = tokens.routeGlow
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = visualStyle == TravelBookMapVisualStyle.darkSatellite
            ? 5.5
            : 14,
    );

    final routePaint = Paint()
      ..color = tokens.route
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? 1.9
          : 3.5;

    if (visualStyle == TravelBookMapVisualStyle.darkSatellite) {
      canvas.drawPath(path, routePaint);
      return;
    }

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final segmentLength = draw ? 14.0 : 10.0;
        if (draw) {
          canvas.drawPath(
            metric.extractPath(distance, distance + segmentLength),
            routePaint,
          );
        }
        distance += segmentLength;
        draw = !draw;
      }
    }
  }

  void _paintMarkers(
    Canvas canvas,
    List<_SnapshotPin> pins,
    _MapVisualTokens tokens,
  ) {
    final fill = Paint()
      ..color = tokens.markerFill
      ..style = PaintingStyle.fill;
    final ring = Paint()
      ..color = tokens.markerRing
      ..style = PaintingStyle.stroke
      ..strokeWidth = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? 2.6
          : 3.0;

    for (int i = 0; i < pins.length; i++) {
      final pin = pins[i];
      final isEndpoint = i == 0 || i == pins.length - 1;
      final radius = visualStyle == TravelBookMapVisualStyle.darkSatellite
          ? (isEndpoint ? 8.6 : 7.0)
          : 14.0;

      canvas.drawCircle(pin.position, radius, fill);
      canvas.drawCircle(pin.position, radius, ring);

      if (visualStyle == TravelBookMapVisualStyle.darkSatellite) {
        canvas.drawCircle(
          pin.position,
          isEndpoint ? 2.2 : 1.7,
          Paint()..color = Colors.white.withValues(alpha: 0.92),
        );
        continue;
      }

      final isStart = i == 0;
      final isEnd = i == pins.length - 1;
      final textPainter = TextPainter(
        text: TextSpan(
          text: isStart ? '▶' : (isEnd ? '◼' : '${i + 1}'),
          style: TextStyle(
            color: tokens.markerText,
            fontSize: isStart || isEnd ? 12 : 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: _textDirection,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(
          pin.position.dx - textPainter.width / 2,
          pin.position.dy - textPainter.height / 2,
        ),
      );
    }
  }

  void _paintLabels(
    Canvas canvas,
    List<_SnapshotPin> pins,
    _MapVisualTokens tokens,
  ) {
    final placedRects = <Rect>[];
    final clipBounds = canvas.getLocalClipBounds();

    for (var i = 0; i < pins.length && i < 8; i++) {
      final pin = pins[i];
      final labelPainter = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: pin.pin.label,
              style: TextStyle(
                color: tokens.labelTextPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (pin.pin.date != null)
              TextSpan(
                text: '  ${pin.pin.date}',
                style: TextStyle(
                  color: tokens.labelTextSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        textDirection: _textDirection,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 220);

      final candidates = [
        Offset(pin.position.dx + 20, pin.position.dy - labelPainter.height / 2),
        Offset(
          pin.position.dx - labelPainter.width - 30,
          pin.position.dy - labelPainter.height / 2,
        ),
        Offset(
          pin.position.dx - labelPainter.width / 2,
          pin.position.dy - labelPainter.height - 22,
        ),
        Offset(pin.position.dx - labelPainter.width / 2, pin.position.dy + 22),
      ];

      Offset bestOffset = candidates.first;
      double bestOverlap = double.infinity;

      for (final candidate in candidates) {
        final clamped = Offset(
          candidate.dx.clamp(8, clipBounds.right - labelPainter.width - 16),
          candidate.dy.clamp(8, clipBounds.bottom - labelPainter.height - 16),
        );
        final rect = Rect.fromLTWH(
          clamped.dx - 8,
          clamped.dy - 6,
          labelPainter.width + 16,
          labelPainter.height + 12,
        );
        double overlap = 0;
        for (final placed in placedRects) {
          final intersection = rect.intersect(placed);
          if (!intersection.isEmpty &&
              intersection.width > 0 &&
              intersection.height > 0) {
            overlap += intersection.width * intersection.height;
          }
        }
        if (overlap < bestOverlap) {
          bestOverlap = overlap;
          bestOffset = clamped;
        }
        if (overlap == 0) break;
      }

      final labelRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bestOffset.dx - 8,
          bestOffset.dy - 6,
          labelPainter.width + 16,
          labelPainter.height + 12,
        ),
        const Radius.circular(10),
      );
      placedRects.add(labelRect.outerRect);

      canvas.drawRRect(
        labelRect,
        Paint()
          ..color = tokens.labelBackground
          ..style = PaintingStyle.fill,
      );
      canvas.drawRRect(
        labelRect,
        Paint()
          ..color = tokens.labelBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      canvas.drawLine(
        pin.position,
        Offset(
          bestOffset.dx + labelPainter.width / 2,
          bestOffset.dy + labelPainter.height / 2,
        ),
        Paint()
          ..color = tokens.labelBorder.withValues(alpha: 0.72)
          ..strokeWidth = 1.0,
      );
      labelPainter.paint(canvas, bestOffset);
    }
  }

  void _paintEmptyState(Canvas canvas, Size size, _MapVisualTokens tokens) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: TravelBookEditorialCopy.forLocale(localeTag).mapEmptyStateLabel,
        style: TextStyle(
          color: tokens.emptyText,
          fontSize: math.min(size.width * 0.055, 28),
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: _textDirection,
    )..layout(maxWidth: size.width * 0.8);
    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
      ),
    );
  }

  TextDirection get _textDirection {
    final language = localeTag
        ?.trim()
        .toLowerCase()
        .split(RegExp('[-_]'))
        .first;
    return const {'ar', 'fa', 'he', 'ur'}.contains(language)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  _MapProjection _createProjection(Size size) {
    if (pins.isEmpty) {
      return _MapProjection(
        project: (_, lat) => Offset.zero,
        mapRect: Offset.zero & size,
      );
    }

    if (viewportMode == TravelBookMapViewportMode.fullWorld) {
      const minLon = -180.0;
      const maxLon = 180.0;
      const minLat = -60.0;
      const maxLat = 85.0;
      final mapWidth = size.width * 0.92;
      final mapHeight = math.min(mapWidth / 2, size.height * 0.72);
      final mapRect = Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.47),
        width: mapWidth,
        height: mapHeight,
      );
      return _MapProjection(
        mapRect: mapRect,
        project: (lon, lat) {
          final normalizedX = ((lon - minLon) / (maxLon - minLon)).clamp(
            0.0,
            1.0,
          );
          final normalizedY = ((lat - minLat) / (maxLat - minLat)).clamp(
            0.0,
            1.0,
          );
          return Offset(
            mapRect.left + normalizedX * mapRect.width,
            mapRect.bottom - normalizedY * mapRect.height,
          );
        },
      );
    }

    final horizontalPadding = size.width * 0.16;
    final verticalPadding = size.height * 0.14;
    final usableWidth = size.width - horizontalPadding * 2;
    final usableHeight = size.height - verticalPadding * 2;
    final mapRect = Rect.fromLTWH(
      horizontalPadding,
      verticalPadding,
      usableWidth,
      usableHeight,
    );
    final viewport = resolveAtlasViewport(
      points: [
        for (final pin in pins)
          if (pin.lon.isFinite && pin.lat.isFinite) Offset(pin.lon, pin.lat),
      ],
      canvasSize: Size(usableWidth, usableHeight),
    );

    return _MapProjection(
      mapRect: mapRect,
      project: (lon, lat) {
        final adjustedLon = viewport.normalizeLon(lon);
        final normalizedX = ((adjustedLon - viewport.west) / viewport.width)
            .clamp(0.0, 1.0);
        final normalizedY =
            ((lat.clamp(viewport.south, viewport.north) - viewport.south) /
                    viewport.height)
                .clamp(0.0, 1.0);
        return Offset(
          horizontalPadding + normalizedX * usableWidth,
          size.height - verticalPadding - normalizedY * usableHeight,
        );
      },
    );
  }

  @override
  bool shouldRepaint(covariant TravelBookMapSnapshotPainter oldDelegate) {
    return oldDelegate.pins != pins ||
        oldDelegate.theme != theme ||
        oldDelegate.viewportMode != viewportMode ||
        oldDelegate.visualStyle != visualStyle ||
        oldDelegate.showLabels != showLabels ||
        oldDelegate.basemapImage != basemapImage;
  }
}

class _SnapshotPin {
  final MapPin pin;
  final Offset position;

  const _SnapshotPin({required this.pin, required this.position});
}

class _MapProjection {
  final Offset Function(double lon, double lat) project;
  final Rect mapRect;

  _MapProjection({required this.project, required this.mapRect});
}

class _MapVisualTokens {
  final Color background;
  final Color? backgroundEnd;
  final Color continentFill;
  final Color continentHighlight;
  final Color coastline;
  final Color grid;
  final Color route;
  final Color routeGlow;
  final Color markerFill;
  final Color markerRing;
  final Color markerText;
  final Color labelTextPrimary;
  final Color labelTextSecondary;
  final Color labelBackground;
  final Color labelBorder;
  final Color emptyText;

  const _MapVisualTokens({
    required this.background,
    this.backgroundEnd,
    required this.continentFill,
    required this.continentHighlight,
    required this.coastline,
    required this.grid,
    required this.route,
    required this.routeGlow,
    required this.markerFill,
    required this.markerRing,
    required this.markerText,
    required this.labelTextPrimary,
    required this.labelTextSecondary,
    required this.labelBackground,
    required this.labelBorder,
    required this.emptyText,
  });

  factory _MapVisualTokens.resolve({
    required TravelBookThemePack theme,
    required TravelBookMapVisualStyle visualStyle,
  }) {
    if (visualStyle == TravelBookMapVisualStyle.darkSatellite) {
      return _MapVisualTokens(
        background: const Color(0xFF092230),
        backgroundEnd: const Color(0xFF123341),
        continentFill: const Color(0xFF243A33),
        continentHighlight: const Color(0xFF5B7850).withValues(alpha: 0.18),
        coastline: Colors.white.withValues(alpha: 0.08),
        grid: Colors.transparent,
        route: const Color(0xFFF8FBFF),
        routeGlow: const Color(0xFFDCE7F2).withValues(alpha: 0.18),
        markerFill: const Color(0xFF082131).withValues(alpha: 0.96),
        markerRing: Colors.white.withValues(alpha: 0.96),
        markerText: Colors.white,
        labelTextPrimary: Colors.white,
        labelTextSecondary: Colors.white.withValues(alpha: 0.72),
        labelBackground: const Color(0xFF08131B).withValues(alpha: 0.88),
        labelBorder: Colors.white.withValues(alpha: 0.12),
        emptyText: Colors.white.withValues(alpha: 0.68),
      );
    }

    final surface = travelBookColorFromHex(theme.colors.surface);
    final accent = travelBookColorFromHex(theme.colors.accent);
    final textPrimary = travelBookColorFromHex(theme.colors.textPrimary);
    final textSecondary = travelBookColorFromHex(theme.colors.textSecondary);
    return _MapVisualTokens(
      background: surface,
      continentFill: textSecondary.withValues(alpha: 0.06),
      continentHighlight: accent.withValues(alpha: 0.02),
      coastline: textSecondary.withValues(alpha: 0.08),
      grid: textSecondary.withValues(alpha: 0.04),
      route: accent,
      routeGlow: accent.withValues(alpha: 0.10),
      markerFill: Colors.white,
      markerRing: accent,
      markerText: accent,
      labelTextPrimary: textPrimary,
      labelTextSecondary: textSecondary,
      labelBackground: surface.withValues(alpha: 0.92),
      labelBorder: textSecondary.withValues(alpha: 0.15),
      emptyText: textSecondary,
    );
  }
}
