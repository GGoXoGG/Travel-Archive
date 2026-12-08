part of '../travel_book_render_service.dart';

/// Atlas and world-map painter implementation.
class _AtlasStop {
  final double lat;
  final double lon;
  final String city;
  final String country;
  final int sourceIndex;
  final int visitCount;

  const _AtlasStop({
    required this.lat,
    required this.lon,
    required this.city,
    required this.country,
    required this.sourceIndex,
    this.visitCount = 1,
  });

  String get displayCity => visitCount > 1 ? '$city ×$visitCount' : city;

  String get clusterKey =>
      '${city.trim().toLowerCase()}|${country.trim().toLowerCase()}';

  bool isSameMarker(_AtlasStop other) {
    if (clusterKey == other.clusterKey) return true;
    return (lat - other.lat).abs() <= 0.01 &&
        (lon - other.lon).abs() <= 0.01 &&
        city.trim().toLowerCase() == other.city.trim().toLowerCase();
  }

  _AtlasStop mergeMarker(_AtlasStop other) {
    return _AtlasStop(
      lat: lat,
      lon: lon,
      city: city,
      country: country.isNotEmpty ? country : other.country,
      sourceIndex: sourceIndex,
      visitCount: visitCount + other.visitCount,
    );
  }
}

class _AtlasBounds {
  final double west;
  final double east;
  final double south;
  final double north;

  const _AtlasBounds({
    required this.west,
    required this.east,
    required this.south,
    required this.north,
  });

  double get width => east - west;
  double get height => north - south;

  double normalizeLon(double lon) {
    final center = (west + east) / 2;
    var best = lon;
    var bestDistance = double.infinity;
    for (var offset = -720.0; offset <= 720.0; offset += 360.0) {
      final candidate = lon + offset;
      final distance = (candidate - center).abs();
      if (distance < bestDistance) {
        best = candidate;
        bestDistance = distance;
      }
    }
    return best;
  }

  bool contains(double lon, double lat) {
    if (lat < south || lat > north) return false;
    final adjusted = normalizeLon(lon);
    return adjusted >= west && adjusted <= east;
  }

  TravelBookResolvedMapViewport get viewport => TravelBookResolvedMapViewport(
    west: west,
    east: east,
    south: south,
    north: north,
  );
}

class _AtlasOverviewPainter extends CustomPainter {
  final TravelBookResolvedPageData data;
  final TravelBookThemePack theme;
  final bool compact;
  final ui.Image? atlasImage;
  final TravelBookResolvedMapViewport? atlasViewport;
  final bool paintTypography;
  final List<_PdfTextRun>? textRuns;

  const _AtlasOverviewPainter({
    required this.data,
    required this.theme,
    required this.compact,
    this.atlasImage,
    this.atlasViewport,
    this.paintTypography = true,
    this.textRuns,
  });

  static Rect mapRectFor(Size size, {required bool compact}) {
    final mapTop = size.height * (compact ? 0.182 : 0.176);
    return Rect.fromLTWH(
      size.width * (compact ? 0.012 : 0.018),
      mapTop,
      size.width * (compact ? 0.976 : 0.964),
      size.height - mapTop - size.height * (compact ? 0.020 : 0.026),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final background = travelBookColorFromHex(theme.colors.background);
    final accent = travelBookColorFromHex(theme.colors.accent);
    final ink = travelBookColorFromHex(theme.colors.textPrimary);
    final secondary = travelBookColorFromHex(theme.colors.textSecondary);
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    _paintPaperTexture(canvas, size, ink);

    final allStops = _atlasStops(limitForDisplay: false);
    final stops = _aggregateAtlasMarkers(allStops);
    if (allStops.isEmpty || stops.isEmpty) {
      _paintEmpty(canvas, size, ink, secondary);
      return;
    }

    final marginX = size.width * (compact ? 0.045 : 0.035);
    final top = size.height * (compact ? 0.044 : 0.044);

    final mapRect = mapRectFor(size, compact: compact);

    final bounds = _atlasBounds(allStops, mapRect);
    _paintAtlasMap(canvas, mapRect);
    _paintRoute(canvas, mapRect, bounds, allStops, stops, accent, ink);
    _paintHeader(canvas, size, marginX, top, stops, accent, ink);
  }

  List<_AtlasStop> _atlasStops({required bool limitForDisplay}) {
    final pins = data.map?.pins ?? const <MapPin>[];
    if (pins.isEmpty) return const <_AtlasStop>[];
    final ordered = [...pins]..sort((a, b) => a.order.compareTo(b.order));
    final source = limitForDisplay ? _limitPins(ordered, maxStops: 8) : ordered;
    return [
      for (var i = 0; i < source.length; i++)
        if (source[i].lat.isFinite && source[i].lon.isFinite)
          _AtlasStop(
            lat: source[i].lat.clamp(-85.0, 85.0).toDouble(),
            lon: _normalizeLongitude(source[i].lon),
            city: _atlasCityLabel(source[i].label),
            country: _atlasCountryLabel(source[i].label),
            sourceIndex: i,
            visitCount: source[i].visitCount,
          ),
    ];
  }

  double _normalizeLongitude(double lon) {
    var value = lon;
    while (value < -180) {
      value += 360;
    }
    while (value > 180) {
      value -= 360;
    }
    return value;
  }

  List<MapPin> _limitPins(List<MapPin> pins, {required int maxStops}) {
    if (pins.length <= maxStops) return pins;
    final selected = <MapPin>[];
    for (var i = 0; i < maxStops; i++) {
      final t = maxStops == 1 ? 0.0 : i / (maxStops - 1);
      final index = (t * (pins.length - 1)).round();
      final pin = pins[index];
      if (selected.isEmpty || selected.last.order != pin.order) {
        selected.add(pin);
      }
    }
    selected[0] = pins.first;
    selected[selected.length - 1] = pins.last;
    return selected.take(maxStops).toList(growable: false);
  }

  List<_AtlasStop> _aggregateAtlasMarkers(List<_AtlasStop> stops) {
    final markers = <_AtlasStop>[];
    for (final stop in stops) {
      final existingIndex = markers.indexWhere(
        (marker) => marker.isSameMarker(stop),
      );
      if (existingIndex == -1) {
        markers.add(stop);
      } else {
        markers[existingIndex] = markers[existingIndex].mergeMarker(stop);
      }
    }
    return markers;
  }

  String _atlasCityLabel(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return TravelBookEditorialCopy.stopLabel;
    final split = trimmed.split(RegExp(r'\n|,| - | – | — '));
    return split.first.trim().isEmpty ? trimmed : split.first.trim();
  }

  String _atlasCountryLabel(String label) {
    final parts = label.split(RegExp(r'\n|,| - | – | — '));
    if (parts.length > 1 && parts[1].trim().isNotEmpty) {
      return parts[1].trim();
    }
    return '';
  }

  _AtlasBounds _atlasBounds(List<_AtlasStop> stops, Rect rect) {
    final viewport =
        atlasViewport ??
        (data.map?.viewportMode == TravelBookMapViewportMode.fullWorld
            ? resolveFullWorldAtlasViewport(canvasSize: rect.size)
            : resolveAtlasViewport(
                points: [
                  for (final stop in stops)
                    if (stop.lon.isFinite && stop.lat.isFinite)
                      Offset(stop.lon, stop.lat),
                ],
                canvasSize: rect.size,
              ));
    return _AtlasBounds(
      west: viewport.west,
      east: viewport.east,
      south: viewport.south,
      north: viewport.north,
    );
  }

  Offset _project(Rect rect, _AtlasBounds bounds, double lon, double lat) {
    final adjustedLon = bounds.normalizeLon(_normalizeLongitude(lon));
    final x =
        rect.left + ((adjustedLon - bounds.west) / bounds.width) * rect.width;
    final y = rect.top + ((bounds.north - lat) / bounds.height) * rect.height;
    return Offset(x, y);
  }

  void _paintHeader(
    Canvas canvas,
    Size size,
    double x,
    double y,
    List<_AtlasStop> stops,
    Color accent,
    Color ink,
  ) {
    _paintText(
      canvas,
      text: data.titleOr(TravelBookEditorialCopy.summaryAtlasTitle),
      rect: Rect.fromLTWH(
        x,
        y,
        size.width * 0.84,
        size.height * (compact ? 0.072 : 0.078),
      ),
      style: TextStyle(
        color: ink,
        fontSize: compact ? 40.0 : 112.0,
        fontWeight: FontWeight.w300,
        letterSpacing: compact ? 1.0 : 2.2,
        height: 0.94,
        fontFamily: _summaryRasterDisplayFontFamily,
      ),
      maxLines: 1,
      centerVertically: false,
    );

    _paintText(
      canvas,
      text: _subtitle(stops),
      rect: Rect.fromLTWH(
        x,
        y + size.height * (compact ? 0.078 : 0.083),
        size.width * 0.46,
        size.height * 0.042,
      ),
      style: TextStyle(
        color: accent,
        fontSize: compact ? 13.0 : 34.0,
        fontWeight: FontWeight.w400,
        letterSpacing: compact ? 0.1 : 0.2,
        fontFamily: _summaryRasterDisplayFontFamily,
      ),
      maxLines: 1,
      centerVertically: false,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        x + size.width * 0.002,
        y + size.height * (compact ? 0.132 : 0.137),
        size.width * (compact ? 0.046 : 0.048),
        size.height * (compact ? 0.0013 : 0.0020),
      ),
      Paint()..color = accent.withValues(alpha: 0.92),
    );
  }

  String _subtitle(List<_AtlasStop> stops) {
    final copy = _copyForAtlasTitle();
    final days =
        _statValueFor(const [
          'day',
          'days',
          'gün',
          'día',
          'días',
          'jour',
          'jours',
          'tag',
          'tage',
          'dia',
          'dias',
          '天',
          '日',
          '일',
        ]) ??
        '1';
    final countriesFromStats = _statValueFor(const [
      'country',
      'countries',
      'ülke',
      'país',
      'países',
      'pays',
      'land',
      'länder',
      '国家',
      '国',
      '국가',
    ]);
    final countriesFromStops = stops
        .map((stop) => stop.country.trim())
        .where((country) => country.isNotEmpty)
        .toSet()
        .length;
    final countryValue =
        countriesFromStats ??
        math.max(countriesFromStops, stops.length).clamp(1, 8).toString();

    if (identical(copy, TravelBookEditorialCopy.turkish)) {
      return '$days gün, $countryValue ülke';
    }
    if (identical(copy, TravelBookEditorialCopy.spanish)) {
      return '$days días, $countryValue países';
    }
    if (identical(copy, TravelBookEditorialCopy.french)) {
      return '$days jours, $countryValue pays';
    }
    if (identical(copy, TravelBookEditorialCopy.german)) {
      return '$days Tage, $countryValue Länder';
    }
    if (identical(copy, TravelBookEditorialCopy.portuguese)) {
      return '$days dias, $countryValue países';
    }
    if (identical(copy, TravelBookEditorialCopy.simplifiedChinese)) {
      return '$days 天，$countryValue 个国家';
    }
    if (identical(copy, TravelBookEditorialCopy.japanese)) {
      return '$days日間・$countryValueか国';
    }
    if (identical(copy, TravelBookEditorialCopy.korean)) {
      return '$days일 · $countryValue개 국가';
    }
    return '$days days across $countryValue countries';
  }

  TravelBookEditorialCopySet _copyForAtlasTitle() {
    final title = data
        .titleOr(TravelBookEditorialCopy.summaryAtlasTitle)
        .trim();
    const copies = [
      TravelBookEditorialCopy.english,
      TravelBookEditorialCopy.turkish,
      TravelBookEditorialCopy.spanish,
      TravelBookEditorialCopy.french,
      TravelBookEditorialCopy.german,
      TravelBookEditorialCopy.portuguese,
      TravelBookEditorialCopy.simplifiedChinese,
      TravelBookEditorialCopy.japanese,
      TravelBookEditorialCopy.korean,
    ];
    for (final copy in copies) {
      if (title == copy.summaryAtlasTitle) return copy;
    }
    return TravelBookEditorialCopy.english;
  }

  String? _statValueFor(List<String> labelNeedles) {
    for (final stat in data.stats) {
      final label = stat.label.trim().toLowerCase();
      if (labelNeedles.any((needle) => label.contains(needle))) {
        final cleaned = stat.value.trim().replaceAll(RegExp(r'[^0-9]'), '');
        if (cleaned.isNotEmpty) return cleaned;
      }
    }
    return null;
  }

  void _paintAtlasMap(Canvas canvas, Rect rect) {
    final atlasStyle = TravelBookAtlasStyle.fromTheme(theme);
    final paper = atlasStyle.paper;
    final water = atlasStyle.water;
    final land = atlasStyle.land;
    final coast = atlasStyle.coastline;
    final bounds = _atlasBounds(_atlasStops(limitForDisplay: false), rect);

    canvas.save();
    canvas.clipRect(rect);

    canvas.drawRect(rect, Paint()..color = paper);
    canvas.drawRect(
      rect,
      Paint()..color = water.withValues(alpha: compact ? 0.36 : 0.42),
    );
    if (atlasImage != null) {
      paintImage(
        canvas: canvas,
        rect: rect,
        image: atlasImage!,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.high,
      );
    } else {
      _paintVectorWorldMap(
        canvas,
        rect,
        bounds,
        fill: land.withValues(alpha: 0.92),
        stroke: coast.withValues(alpha: compact ? 0.28 : 0.36),
        strokeWidth: compact ? 0.42 : 0.78,
      );
    }

    canvas.restore();
  }

  void _paintVectorWorldMap(
    Canvas canvas,
    Rect rect,
    _AtlasBounds bounds, {
    required Color fill,
    required Color stroke,
    required double strokeWidth,
  }) {
    final fillPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = fill;
    final strokePaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = stroke;

    for (final polygon in worldMapPolygons) {
      if (polygon.length < 3) continue;
      final copies = TravelBookAtlasGeometry.visiblePolygonCopies(
        <List<Offset>>[polygon],
        bounds.viewport,
      );
      for (final copy in copies) {
        final path = Path();
        for (var index = 0; index < copy.first.length; index++) {
          final point = copy.first[index];
          final projected = _projectUnwrapped(rect, bounds, point.dx, point.dy);
          if (index == 0) {
            path.moveTo(projected.dx, projected.dy);
          } else {
            path.lineTo(projected.dx, projected.dy);
          }
        }
        path.close();
        if (!path.getBounds().overlaps(rect.inflate(10))) continue;
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  Offset _projectUnwrapped(
    Rect rect,
    _AtlasBounds bounds,
    double lon,
    double lat,
  ) {
    final x = rect.left + ((lon - bounds.west) / bounds.width) * rect.width;
    final y = rect.top + ((bounds.north - lat) / bounds.height) * rect.height;
    return Offset(x, y);
  }

  void _paintRoute(
    Canvas canvas,
    Rect rect,
    _AtlasBounds bounds,
    List<_AtlasStop> routeStops,
    List<_AtlasStop> markerStops,
    Color accent,
    Color ink,
  ) {
    final points = [
      for (final stop in routeStops) _project(rect, bounds, stop.lon, stop.lat),
    ];

    if (points.length >= 2) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final control = _routeControlPoint(
          rect,
          points[i - 1],
          points[i],
          segmentNumber: i,
        );
        path.quadraticBezierTo(
          control.dx,
          control.dy,
          points[i].dx,
          points[i].dy,
        );
      }
      _drawDashedPath(
        canvas,
        path,
        Paint()
          ..color = accent.withValues(alpha: 0.84)
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 0.95 : 2.05
          ..strokeCap = StrokeCap.round,
        dash: compact ? 3.9 : 7.4,
        gap: compact ? 3.2 : 6.3,
      );
    }

    final markerRadius = compact ? 6.2 : 15.6;
    final markerPoints = [
      for (final stop in markerStops)
        _project(rect, bounds, stop.lon, stop.lat),
    ];
    for (var index = 0; index < markerStops.length; index++) {
      _paintStopMarker(canvas, markerPoints[index], index + 1, accent);
    }

    final labelStyle = TextStyle(
      color: ink.withValues(alpha: 0.94),
      fontSize: compact ? 9.4 : 22.5,
      fontWeight: FontWeight.w800,
      height: 1.0,
      shadows: [
        Shadow(
          color: travelBookColorFromHex(
            theme.colors.background,
          ).withValues(alpha: 0.94),
          blurRadius: compact ? 2.0 : 4.5,
        ),
      ],
      fontFamily: _summaryRasterBoldFontFamily,
    );
    final requests = <TravelBookAtlasLabelRequest>[
      for (var index = 0; index < markerStops.length; index++)
        TravelBookAtlasLabelRequest(
          id: 'atlas-stop-${markerStops[index].sourceIndex}-$index',
          text: markerStops[index].displayCity,
          marker: markerPoints[index],
          priority:
              (index == 0 || index == markerStops.length - 1 ? 10000 : 0) +
              markerStops[index].visitCount * 100,
          sourceOrder: markerStops[index].sourceIndex,
        ),
    ];
    final placements = const TravelBookAtlasLabelSolver().solve(
      requests: requests,
      mapRect: rect.deflate(compact ? 3 : 10),
      routePoints: points,
      markerRadius: markerRadius,
      textStyle: labelStyle,
      textDirection: _atlasTextDirection,
      horizontalPadding: compact ? 3 : 7,
      verticalPadding: compact ? 1 : 3,
    );
    for (final placement in placements) {
      if (placement.hasLeaderLine) {
        canvas.drawLine(
          placement.request.marker,
          placement.leaderEnd!,
          Paint()
            ..color = accent.withValues(alpha: 0.34)
            ..strokeWidth = compact ? 0.45 : 1.0
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    for (final placement in placements) {
      final labelRect = placement.rect;
      if (labelRect == null) continue;
      _paintText(
        canvas,
        text: placement.request.text,
        rect: labelRect.deflate(compact ? 1 : 2),
        style: labelStyle,
        maxLines: 1,
        centerVertically: true,
      );
    }
  }

  Offset _routeControlPoint(
    Rect rect,
    Offset prev,
    Offset next, {
    required int segmentNumber,
  }) {
    final mid = Offset((prev.dx + next.dx) / 2, (prev.dy + next.dy) / 2);
    final delta = next - prev;
    final distance = delta.distance;
    if (distance <= 0.01) return mid;

    final normal = Offset(-delta.dy / distance, delta.dx / distance);
    final sign = segmentNumber.isEven ? -1.0 : 1.0;
    final curve = math.min(
      math.max(distance * 0.13, compact ? 8.0 : 18.0),
      rect.height * (compact ? 0.07 : 0.105),
    );
    return mid + normal * curve * sign;
  }

  void _paintStopMarker(Canvas canvas, Offset point, int number, Color accent) {
    final radius = compact ? 6.2 : 15.6;
    canvas.drawCircle(
      point,
      radius + (compact ? 1.2 : 2.8),
      Paint()..color = Colors.white.withValues(alpha: 0.76),
    );
    canvas.drawCircle(
      point + Offset(0, compact ? 0.6 : 1.4),
      radius + (compact ? 0.6 : 1.5),
      Paint()..color = Colors.black.withValues(alpha: compact ? 0.035 : 0.050),
    );
    canvas.drawCircle(point, radius, Paint()..color = accent);

    _paintText(
      canvas,
      text: '$number',
      rect: Rect.fromCenter(
        center: point,
        width: radius * 2,
        height: radius * 2,
      ),
      style: TextStyle(
        color: Colors.white,
        fontSize: compact ? 6.9 : 15.8,
        fontWeight: FontWeight.w800,
        height: 1.0,
        fontFamily: _summaryRasterBoldFontFamily,
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
    );
  }

  void _paintPaperTexture(Canvas canvas, Size size, Color ink) {
    final dot = Paint()..color = ink.withValues(alpha: 0.018);
    final step = compact ? 10.0 : 18.0;
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        final a = math.sin(x * 0.041 + y * 0.017);
        if (a > 0.72) {
          canvas.drawCircle(Offset(x, y), compact ? 0.22 : 0.40, dot);
        }
      }
    }
  }

  void _paintEmpty(Canvas canvas, Size size, Color ink, Color secondary) {
    _paintText(
      canvas,
      text: data.titleOr(TravelBookEditorialCopy.summaryAtlasTitle),
      rect: Offset.zero & size,
      style: TextStyle(
        color: ink,
        fontSize: compact ? 28 : 64,
        fontWeight: FontWeight.w300,
        fontFamily: _summaryRasterDisplayFontFamily,
      ),
      textAlign: TextAlign.center,
    );
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  double _paintText(
    Canvas canvas, {
    required String text,
    required Rect rect,
    required TextStyle style,
    TextAlign textAlign = TextAlign.left,
    int maxLines = 2,
    bool centerVertically = true,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _atlasTextDirection,
      textAlign: textAlign,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: math.max(rect.width, 1));
    textRuns?.add(
      _PdfTextRun(
        text: text,
        rect: rect,
        style: style,
        textAlign: textAlign,
        textDirection: _atlasTextDirection,
        maxLines: maxLines,
        centerVertically: centerVertically,
      ),
    );
    final dx = textAlign == TextAlign.center
        ? rect.left + (rect.width - painter.width) / 2
        : textAlign == TextAlign.right || textAlign == TextAlign.end
        ? rect.right - painter.width
        : rect.left;
    final dy = centerVertically
        ? rect.top + math.max((rect.height - painter.height) / 2, 0)
        : rect.top;
    if (paintTypography) painter.paint(canvas, Offset(dx, dy));
    return painter.height;
  }

  TextDirection get _atlasTextDirection {
    final language = data.localeTag
        ?.toLowerCase()
        .replaceAll('_', '-')
        .split('-')
        .first;
    return const {'ar', 'fa', 'he', 'ur'}.contains(language)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  @override
  bool shouldRepaint(covariant _AtlasOverviewPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.theme != theme ||
        oldDelegate.compact != compact ||
        oldDelegate.atlasImage != atlasImage ||
        oldDelegate.atlasViewport != atlasViewport ||
        oldDelegate.paintTypography != paintTypography;
  }
}
