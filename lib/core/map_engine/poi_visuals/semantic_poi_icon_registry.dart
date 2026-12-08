import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../adapter/maplibre_adapter.dart';
import '../core/map_engine_diff.dart';
import '../style/map_visual_tokens.dart';
import '../../poi/poi_category_catalog.dart';

const String _semanticPoiIconPrefix = 'memorymap-poi-icon-';
const String semanticPoiMicrodotImageId = 'memorymap-city-microdot';
const String semanticPoiMicrodotHistoryImageId =
    'memorymap-city-microdot-history';
const String semanticPoiMicrodotCultureImageId =
    'memorymap-city-microdot-culture';
const String semanticPoiMicrodotReligiousImageId =
    'memorymap-city-microdot-religious';
const String semanticPoiMicrodotNatureImageId =
    'memorymap-city-microdot-nature';
const String semanticPoiMicrodotActivityImageId =
    'memorymap-city-microdot-activity';
const String countryDestinationDotImageId = 'memorymap-country-destination-dot';
const String _countryDestinationIconPrefix =
    'memorymap-country-destination-icon-';
const String _contextualCountryIconPrefix =
    'memorymap-contextual-country-icon-';
const String _countryDestinationCapsulePrefix =
    'memorymap-country-destination-capsule-';

enum CountryMapCapsuleKind { city, country }

class CountryDestinationCapsuleSpec {
  final String imageId;
  final String title;
  final String status;
  final CountryMapCapsuleKind kind;

  const CountryDestinationCapsuleSpec({
    required this.imageId,
    required this.title,
    required this.status,
    this.kind = CountryMapCapsuleKind.city,
  });

  factory CountryDestinationCapsuleSpec.forDestination({
    required String domainId,
    required String title,
    required String status,
  }) {
    return CountryDestinationCapsuleSpec(
      imageId: countryDestinationCapsuleImageId(
        domainId: domainId,
        title: title,
        status: status,
      ),
      title: title,
      status: status,
    );
  }

  factory CountryDestinationCapsuleSpec.forCountry({
    required String domainId,
    required String title,
    required String status,
  }) {
    return CountryDestinationCapsuleSpec(
      imageId: countryDestinationCapsuleImageId(
        domainId: domainId,
        title: title,
        status: status,
        kind: CountryMapCapsuleKind.country,
      ),
      title: title,
      status: status,
      kind: CountryMapCapsuleKind.country,
    );
  }
}

String countryDestinationCapsuleImageId({
  required String domainId,
  required String title,
  required String status,
  CountryMapCapsuleKind kind = CountryMapCapsuleKind.city,
}) {
  final hash = MapEngineStableHash.hashString(
    '${domainId.trim()}\u{1f}${title.trim()}\u{1f}${_spriteStatus(status)}'
    '\u{1f}${kind.name}',
  );
  return '$_countryDestinationCapsulePrefix$hash';
}

String countryDestinationIconImageId(String status) =>
    '$_countryDestinationIconPrefix${_spriteStatus(status)}';

String contextualCountryIconImageId(String status) =>
    '$_contextualCountryIconPrefix${_spriteStatus(status)}';

String semanticPoiIconImageId(
  String category, {
  String status = 'default',
  bool userCreated = false,
}) {
  final state = userCreated ? 'userCreated' : _spriteStatus(status);
  return '$_semanticPoiIconPrefix${PoiCategoryCatalog.canonicalize(category)}-$state';
}

String cityPoiIconImageId(
  String category, {
  String status = 'default',
  bool userCreated = false,
}) =>
    'city-${semanticPoiIconImageId(category, status: status, userCreated: userCreated)}';

/// Registers product-owned, semantic POI sprites in the active map style.
///
/// These are rasterized from the same Material symbols used by cards and
/// filters, keeping the map and Flutter surfaces visually consistent. The
/// transparent white sprites sit inside the native marker circle; category
/// meaning therefore comes from a real pictogram rather than a geometric
/// placeholder character.
Future<void> registerSemanticPoiIcons(MapLibreAdapter adapter) async {
  for (final entry in const <(String, String)>[
    (semanticPoiMicrodotImageId, MapVisualTokens.categoryNature),
    (semanticPoiMicrodotHistoryImageId, MapVisualTokens.categoryHistory),
    (semanticPoiMicrodotCultureImageId, MapVisualTokens.categoryCulture),
    (semanticPoiMicrodotReligiousImageId, MapVisualTokens.categoryReligious),
    (semanticPoiMicrodotNatureImageId, MapVisualTokens.categoryNature),
    (semanticPoiMicrodotActivityImageId, MapVisualTokens.categoryActivity),
  ]) {
    try {
      await adapter.addImage(
        entry.$1,
        await _microdotBytes(_mapVisualColor(entry.$2)),
      );
    } catch (error) {
      if (!error.toString().toLowerCase().contains('already exists')) rethrow;
    }
  }
  for (final category in PoiCategoryCatalog.orderedKeys) {
    for (final state in const <String>[
      'default',
      'visited',
      'planned',
      'wishlist',
      'userCreated',
    ]) {
      final imageId = semanticPoiIconImageId(
        category,
        status: state,
        userCreated: state == 'userCreated',
      );
      final bytes = await _semanticPoiIconBytes(category, state);
      try {
        await adapter.addImage(imageId, bytes);
      } catch (error) {
        final message = error.toString().toLowerCase();
        if (!message.contains('already exists')) rethrow;
      }
    }
  }
}

/// Baked artwork uses 4x density. Compensate only native sprite drawing size;
/// logical collision/disclosure dimensions remain unchanged.
double get cityPoiAssetScale {
  final views = ui.PlatformDispatcher.instance.views;
  final density = views.isEmpty ? 1.0 : views.first.devicePixelRatio;
  return (kIsWeb ? 1.0 : density) / 4.0;
}

class _CitySpriteInstallation {
  final installed = <String>{};
  Future<void>? pending;
}

final _citySpriteInstallations = Expando<_CitySpriteInstallation>();
final _cityAssetBytes = <String, Future<Uint8List>>{};

/// Called at the actual style-loaded boundary, never at scene changes.
void resetCityPoiIconInstallation(MapLibreAdapter adapter) {
  _citySpriteInstallations[adapter.controller] = null;
}

/// Coalesces warm-up and City entry, and installs once per controller/style.
Future<void> registerCityPoiIcons(MapLibreAdapter adapter) {
  if (!adapter.isAvailable) return Future<void>.value();
  final controller = adapter.controller;
  final entry = _citySpriteInstallations[controller] ??=
      _CitySpriteInstallation();
  return entry.pending ??= _installCityPoiAssets(adapter, entry).catchError((
    Object error,
    StackTrace stack,
  ) {
    entry.pending = null; // Retry only missing images after a partial failure.
    Error.throwWithStackTrace(error, stack);
  });
}

Future<void> _installCityPoiAssets(
  MapLibreAdapter caller,
  _CitySpriteInstallation entry,
) async {
  // Images belong to the style, not the Country/City scene lease. A handoff
  // may continue this work, but a new style or disposed controller cannot.
  final adapter = MapLibreAdapter(
    caller.controller,
    commandIsCurrent: () =>
        identical(_citySpriteInstallations[caller.controller], entry),
  );
  final elapsed = Stopwatch()..start();
  for (final category in PoiCategoryCatalog.orderedKeys) {
    for (final state in const [
      'default',
      'visited',
      'planned',
      'wishlist',
      'userCreated',
    ]) {
      final id = cityPoiIconImageId(
        category,
        status: state,
        userCreated: state == 'userCreated',
      );
      if (entry.installed.contains(id)) continue;
      final path = 'assets/map_poi/city/$category-$state.png';
      final bytes = await (_cityAssetBytes[path] ??= rootBundle
          .load(path)
          .then(
            (data) =>
                data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          )
          .catchError((Object error, StackTrace stack) {
            _cityAssetBytes.remove(path);
            Error.throwWithStackTrace(error, stack);
          }));
      if (!adapter.isAvailable) return;
      await adapter.addImage(id, bytes);
      if (!adapter.isAvailable) return;
      entry.installed.add(id);
      // Let Country input/frame work run between individual native uploads.
      await Future<void>.delayed(Duration.zero);
    }
  }
  if (kDebugMode) {
    debugPrint(
      '[CitySprites] installed=${entry.installed.length} '
      'elapsedMs=${elapsed.elapsedMilliseconds} source=bundled-assets',
    );
  }
}

Future<void> registerCountryDestinationDot(MapLibreAdapter adapter) async {
  try {
    await adapter.addImage(
      countryDestinationDotImageId,
      await _countryDestinationDotBytes(),
    );
  } catch (error) {
    if (!error.toString().toLowerCase().contains('already exists')) rethrow;
  }
  for (final status in const <String>[
    'default',
    'visited',
    'planned',
    'wishlist',
  ]) {
    for (final kind in CountryMapCapsuleKind.values) {
      try {
        await adapter.addImage(
          kind == CountryMapCapsuleKind.country
              ? contextualCountryIconImageId(status)
              : countryDestinationIconImageId(status),
          await _countryDestinationIconBytes(status, kind: kind),
        );
      } catch (error) {
        if (!error.toString().toLowerCase().contains('already exists')) rethrow;
      }
    }
  }
}

Future<void> registerCountryDestinationCapsules(
  MapLibreAdapter adapter,
  Iterable<CountryDestinationCapsuleSpec> specs,
) async {
  final uniqueSpecs = <String, CountryDestinationCapsuleSpec>{
    for (final spec in specs) spec.imageId: spec,
  }.values.toList(growable: false);
  final bytes = await Future.wait([
    for (final spec in uniqueSpecs)
      countryDestinationCapsuleBytes(
        title: spec.title,
        status: spec.status,
        kind: spec.kind,
      ),
  ]);
  for (var index = 0; index < uniqueSpecs.length; index++) {
    final spec = uniqueSpecs[index];
    try {
      await adapter.addImage(spec.imageId, bytes[index]);
    } catch (error) {
      if (!error.toString().toLowerCase().contains('already exists')) rethrow;
    }
  }
}

final Map<String, Future<Uint8List>> _countryDestinationCapsuleByteCache =
    <String, Future<Uint8List>>{};

Future<Uint8List> countryDestinationCapsuleBytes({
  required String title,
  required String status,
  CountryMapCapsuleKind kind = CountryMapCapsuleKind.city,
}) {
  // Names arrive already localized from the geographic repository. Rendering
  // an English fallback here would leak the implementation language into all
  // other locales; an unavailable name therefore fails closed to an icon-only
  // capsule.
  final normalizedTitle = title.trim();
  final normalizedStatus = _spriteStatus(status);
  return _countryDestinationCapsuleByteCache.putIfAbsent(
    '$normalizedTitle\u{1f}$normalizedStatus\u{1f}${kind.name}',
    () => _renderCountryDestinationCapsule(
      title: normalizedTitle,
      status: normalizedStatus,
      kind: kind,
    ),
  );
}

Future<Uint8List> _renderCountryDestinationCapsule({
  required String title,
  required String status,
  required CountryMapCapsuleKind kind,
}) async {
  const canvasHeight = 52.0;
  const center = Offset(24, 24);
  const bodyRadius = 17.0;
  const textStart = 49.0;
  const rightPadding = 14.0;
  final textPainter = TextPainter(
    maxLines: 1,
    ellipsis: '\u2026',
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: title,
      style: const TextStyle(
        inherit: false,
        color: Color(0xff292d30),
        fontSize: 15,
        fontWeight: FontWeight.w700,
        fontFamily: 'Inter',
        letterSpacing: 0.15,
        height: 1,
      ),
    ),
  )..layout(maxWidth: 116);
  final canvasWidth = (textStart + textPainter.width + rightPadding)
      .ceilToDouble()
      .clamp(82.0, 180.0);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final capsule = RRect.fromRectAndRadius(
    Rect.fromLTRB(10, 7, canvasWidth - 4, 41),
    const Radius.circular(17),
  );
  canvas.drawShadow(
    Path()..addRRect(capsule),
    const Color(0x42000000),
    2.8,
    true,
  );
  canvas.drawRRect(capsule, Paint()..color = const Color(0xfffffdf9));
  canvas.drawRRect(
    capsule,
    Paint()
      ..color = const Color(0xffd4ccc0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15,
  );

  final statusColor = _statusRingColor(status);
  final active = status != 'default';
  canvas.drawShadow(
    Path()..addOval(Rect.fromCircle(center: center, radius: bodyRadius)),
    const Color(0x44000000),
    2.2,
    true,
  );
  canvas.drawCircle(
    center,
    bodyRadius,
    Paint()..color = active ? statusColor : const Color(0xffeee4d3),
  );
  canvas.drawCircle(
    center,
    bodyRadius,
    Paint()
      ..color = active ? const Color(0xfffffdf9) : const Color(0xffc9bfaf)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25,
  );
  _paintMaterialIcon(
    canvas,
    kind == CountryMapCapsuleKind.country
        ? Icons.public_rounded
        : Icons.location_city_rounded,
    center: center,
    size: 20.5,
    color: active ? const Color(0xfffffdf9) : const Color(0xff4b4740),
  );

  if (active) {
    const statusCenter = Offset(36.5, 36.5);
    canvas.drawCircle(
      statusCenter,
      7.4,
      Paint()..color = const Color(0xfffffdf9),
    );
    canvas.drawCircle(
      statusCenter,
      7.4,
      Paint()
        ..color = statusColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35,
    );
    final statusIcon = switch (status) {
      'visited' => Icons.check_rounded,
      'planned' => Icons.calendar_month_rounded,
      'wishlist' => Icons.bookmark_rounded,
      _ => Icons.circle,
    };
    _paintMaterialIcon(
      canvas,
      statusIcon,
      center: statusCenter,
      size: 10.5,
      color: statusColor,
    );
  }

  textPainter.paint(
    canvas,
    Offset(textStart, center.dy - textPainter.height / 2 + 0.4),
  );
  final image = await recorder.endRecording().toImage(
    canvasWidth.toInt(),
    canvasHeight.toInt(),
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('Could not encode Country destination capsule.');
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

Future<Uint8List>? _countryDestinationDotFuture;

Future<Uint8List> _countryDestinationDotBytes() =>
    _countryDestinationDotFuture ??= _renderCountryDestinationDot();

Future<Uint8List> _renderCountryDestinationDot() async {
  const size = 18.0;
  const center = Offset(size / 2, size / 2);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawCircle(center, 5.6, Paint()..color = const Color(0xff335f70));
  canvas.drawCircle(
    center,
    5.6,
    Paint()
      ..color = const Color(0xfffffaf1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6,
  );
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Could not encode Country marker.');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

final Map<String, Future<Uint8List>> _countryDestinationIconByteCache =
    <String, Future<Uint8List>>{};

Future<Uint8List> _countryDestinationIconBytes(
  String status, {
  CountryMapCapsuleKind kind = CountryMapCapsuleKind.city,
}) => _countryDestinationIconByteCache.putIfAbsent(
  '${_spriteStatus(status)}:${kind.name}',
  () => _renderCountryDestinationIcon(_spriteStatus(status), kind),
);

Future<Uint8List> _renderCountryDestinationIcon(
  String status,
  CountryMapCapsuleKind kind,
) async {
  const canvasSize = 48.0;
  const center = Offset(24, 24);
  const bodyRadius = 16.0;
  final statusColor = _statusRingColor(status);
  final active = status != 'default';
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final shadowPath = Path()
    ..addOval(Rect.fromCircle(center: center, radius: bodyRadius));
  canvas.drawShadow(shadowPath, const Color(0x52000000), 2.4, true);
  canvas.drawCircle(
    center,
    bodyRadius,
    Paint()..color = active ? statusColor : const Color(0xfffffdf8),
  );
  canvas.drawCircle(
    center,
    bodyRadius,
    Paint()
      ..color = active ? const Color(0xfffffdf8) : const Color(0xffc9c1b4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2,
  );
  _paintMaterialIcon(
    canvas,
    kind == CountryMapCapsuleKind.country
        ? Icons.public_rounded
        : Icons.location_city_rounded,
    center: center,
    size: 20,
    color: active ? const Color(0xfffffdf8) : const Color(0xff403d37),
  );

  if (active) {
    const statusCenter = Offset(36, 36);
    canvas.drawCircle(
      statusCenter,
      7.6,
      Paint()..color = const Color(0xfffffdf8),
    );
    canvas.drawCircle(
      statusCenter,
      7.6,
      Paint()
        ..color = statusColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final statusIcon = switch (status) {
      'visited' => Icons.check_rounded,
      'planned' => Icons.calendar_month_rounded,
      // Wishlist follows the product-wide saved/bookmark language.
      'wishlist' => Icons.bookmark_rounded,
      _ => Icons.circle,
    };
    _paintMaterialIcon(
      canvas,
      statusIcon,
      center: statusCenter,
      size: 10.5,
      color: statusColor,
    );
  }

  final image = await recorder.endRecording().toImage(
    canvasSize.toInt(),
    canvasSize.toInt(),
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('Could not encode Country destination icon.');
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

void _paintMaterialIcon(
  Canvas canvas,
  IconData icon, {
  required Offset center,
  required double size,
  required Color color,
}) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        inherit: false,
        color: color,
        fontSize: size,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
      ),
    ),
  )..layout();
  painter.paint(
    canvas,
    Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
  );
}

final Map<int, Future<Uint8List>> _microdotByteCache =
    <int, Future<Uint8List>>{};

Future<Uint8List> _microdotBytes(Color color) => _microdotByteCache.putIfAbsent(
  color.toARGB32(),
  () => _renderMicrodot(color),
);

Future<Uint8List> _renderMicrodot(Color color) async {
  const size = 22.0;
  const radius = 7.2;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawCircle(
    const Offset(size / 2, size / 2),
    radius,
    Paint()..color = color,
  );
  canvas.drawCircle(
    const Offset(size / 2, size / 2),
    radius,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8,
  );
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Could not encode City microdot.');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

final Map<String, Future<Uint8List>> _semanticPoiIconByteCache =
    <String, Future<Uint8List>>{};

/// maplibre_gl decodes mobile runtime images at display density. Rasterize
/// a dedicated 24-point City badge at that density; PNG pixels are not points.
/// Existing Nearby/Country sprites retain their established sizing.
Future<Uint8List> cityPoiIconBytes(
  String category,
  String state, {
  required double devicePixelRatio,
}) {
  final density = devicePixelRatio.isFinite && devicePixelRatio > 0
      ? devicePixelRatio
      : 1.0;
  final scale = 0.6 * (kIsWeb ? 1.0 : density);
  return _semanticPoiIconByteCache.putIfAbsent(
    'city:${PoiCategoryCatalog.canonicalize(category)}:$state:$scale',
    () => _renderSemanticPoiIcon(
      PoiCategoryCatalog.iconFor(category),
      category: category,
      state: state,
      rasterScale: scale,
    ),
  );
}

Future<Uint8List> _semanticPoiIconBytes(String category, String state) =>
    _semanticPoiIconByteCache.putIfAbsent(
      '${PoiCategoryCatalog.canonicalize(category)}:$state',
      () => _renderSemanticPoiIcon(
        PoiCategoryCatalog.iconFor(category),
        category: category,
        state: state,
      ),
    );

Future<Uint8List> _renderSemanticPoiIcon(
  IconData icon, {
  required String category,
  required String state,
  double rasterScale = 1,
}) async {
  const canvasSize = 52.0;
  // Keep the category silhouette dominant inside the 40 px badge. Material
  // glyphs use only part of their nominal font box, so 30 px produces an
  // effective, glanceable mark without touching the status ring.
  const iconSize = 30.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(rasterScale);
  final center = const Offset(canvasSize / 2, canvasSize / 2);
  canvas.drawCircle(center, 20, Paint()..color = _categoryBadgeColor(category));
  if (state == 'default') {
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..color = const Color(0xfffffdf8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  } else {
    // A neutral separator keeps status readable even when its semantic colour
    // matches the category family (planned culture, visited nature, etc.).
    canvas.drawCircle(
      center,
      21,
      Paint()
        ..color = const Color(0xfffffdf8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      center,
      23.5,
      Paint()
        ..color = _statusRingColor(state)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        inherit: false,
        color: Colors.white,
        fontSize: iconSize,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
      ),
    ),
  )..layout();
  painter.paint(
    canvas,
    Offset((canvasSize - painter.width) / 2, (canvasSize - painter.height) / 2),
  );
  final image = await recorder.endRecording().toImage(
    (canvasSize * rasterScale).ceil(),
    (canvasSize * rasterScale).ceil(),
  );
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('Could not encode semantic POI icon.');
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

String _spriteStatus(String value) => switch (value.trim().toLowerCase()) {
  'visited' => 'visited',
  'planned' => 'planned',
  'wishlist' => 'wishlist',
  _ => 'default',
};

Color _statusRingColor(String state) => switch (state) {
  'visited' => _mapVisualColor(MapVisualTokens.statusVisitedRing),
  'planned' => _mapVisualColor(MapVisualTokens.statusPlannedRing),
  'wishlist' => _mapVisualColor(MapVisualTokens.statusWishlistRing),
  'userCreated' => _mapVisualColor(MapVisualTokens.statusUserCreatedRing),
  _ => const Color(0xfffffaf1),
};

Color _categoryBadgeColor(String category) {
  return _mapVisualColor(MapVisualTokens.categoryColorFor(category));
}

Color _mapVisualColor(String hex) =>
    Color(int.parse(hex.substring(1), radix: 16) | 0xff000000);
