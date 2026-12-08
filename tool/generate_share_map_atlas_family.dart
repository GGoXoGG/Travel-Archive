import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const _visited = <String>{
  'USA',
  'CAN',
  'MEX',
  'BRA',
  'ARG',
  'GBR',
  'FRA',
  'ESP',
  'ITA',
  'DEU',
  'TUR',
  'EGY',
  'ZAF',
  'JPN',
  'AUS',
};

const _planned = <String>{
  'CHN',
  'IND',
  'THA',
  'IDN',
  'GRC',
  'PRT',
  'MAR',
  'ARE',
};

const _wishlist = <String>{'ISL', 'NOR', 'PER', 'CHL', 'KEN', 'TZA', 'NZL'};

void main() {
  final geoJsonFile = File('assets/countries.geo.json');
  if (!geoJsonFile.existsSync()) {
    stderr.writeln('countries.geo.json not found');
    exit(1);
  }

  final outDir = Directory('.tmpbuild/share_map_mocks_atlas');
  outDir.createSync(recursive: true);
  for (final entity in outDir.listSync()) {
    if (entity is File) {
      final name = entity.uri.pathSegments.isEmpty
          ? ''
          : entity.uri.pathSegments.last;
      if (name.startsWith('atlas_') || name == 'index.html') {
        entity.deleteSync();
      }
    }
  }

  final data =
      jsonDecode(geoJsonFile.readAsStringSync()) as Map<String, dynamic>;
  final features = (data['features'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .where((feature) => feature['id'] != 'ATA')
      .toList(growable: false);

  const formats = [
    _FormatSpec(
      key: 'post',
      label: 'Instagram Post',
      width: 1080,
      height: 1080,
      previewWidth: 300,
      previewHeight: 300,
    ),
    _FormatSpec(
      key: 'story',
      label: 'Instagram Story',
      width: 1080,
      height: 1920,
      previewWidth: 240,
      previewHeight: 426,
    ),
  ];

  const variants = [
    _AtlasVariant(
      key: 'classic',
      title: 'Atlas Plate Classic',
      description:
          'The closest to the earlier atlas-plate direction, but cleaner and more premium.',
      palette: _Palette(
        background: '#F2ECE1',
        panel: '#FBF8F1',
        shell: '#FBF8F1',
        mapWater: '#E8E0D1',
        border: '#D5CCBE',
        textPrimary: '#1E2833',
        textSecondary: '#677280',
        visited: '#1E6758',
        planned: '#7995CC',
        wishlist: '#C6882A',
        defaultFill: '#DCD2C3',
        shadow: '#5A4D3D',
      ),
      postPlateY: 176,
      postPlateHeight: 510,
      storyPlateY: 246,
      storyPlateHeight: 936,
    ),
    _AtlasVariant(
      key: 'monument',
      title: 'Atlas Plate Monument',
      description:
          'Same family, but the map takes a stronger percentage of the composition.',
      palette: _Palette(
        background: '#EFE9DE',
        panel: '#FAF6EF',
        shell: '#FAF6EF',
        mapWater: '#E4DAC8',
        border: '#CEC2B1',
        textPrimary: '#1A2430',
        textSecondary: '#697482',
        visited: '#1E6758',
        planned: '#718BC5',
        wishlist: '#C17E1F',
        defaultFill: '#D8CEBD',
        shadow: '#594A38',
      ),
      postPlateY: 156,
      postPlateHeight: 556,
      storyPlateY: 228,
      storyPlateHeight: 1008,
    ),
    _AtlasVariant(
      key: 'nocturne',
      title: 'Atlas Plate Nocturne',
      description:
          'A darker atlas interpretation for a more dramatic share poster.',
      palette: _Palette(
        background: '#0C1118',
        panel: '#121923',
        shell: '#121923',
        mapWater: '#101924',
        border: '#2C3745',
        textPrimary: '#F5F7FA',
        textSecondary: '#97A4B4',
        visited: '#57DE90',
        planned: '#74BEFF',
        wishlist: '#EBAF41',
        defaultFill: '#1D2937',
        shadow: '#000000',
      ),
      postPlateY: 164,
      postPlateHeight: 534,
      storyPlateY: 236,
      storyPlateHeight: 972,
    ),
    _AtlasVariant(
      key: 'minimal',
      title: 'Atlas Plate Minimal',
      description:
          'More restrained typography and a quieter strip under the map.',
      palette: _Palette(
        background: '#F8FAFC',
        panel: '#FFFFFF',
        shell: '#FFFFFF',
        mapWater: '#EEF3F7',
        border: '#D7E0E8',
        textPrimary: '#102A43',
        textSecondary: '#627D98',
        visited: '#0F9D74',
        planned: '#4B88F8',
        wishlist: '#D97706',
        defaultFill: '#DCE6EE',
        shadow: '#96A5B2',
      ),
      postPlateY: 186,
      postPlateHeight: 492,
      storyPlateY: 258,
      storyPlateHeight: 910,
    ),
  ];

  final generated = <_GeneratedMock>[];
  for (final format in formats) {
    for (final variant in variants) {
      final svg = _buildAtlasSvg(features, format, variant);
      final outFile = File(
        '${outDir.path}\\atlas_${variant.key}_${format.key}.svg',
      );
      outFile.writeAsStringSync(svg);
      generated.add(
        _GeneratedMock(format: format, variant: variant, path: outFile.path),
      );
    }
  }

  final indexFile = File('${outDir.path}\\index.html');
  indexFile.writeAsStringSync(_buildIndexHtml(generated));

  stdout.writeln('Generated:');
  for (final mock in generated) {
    stdout.writeln(mock.path);
  }
  stdout.writeln(indexFile.path);
}

String _buildAtlasSvg(
  List<Map<String, dynamic>> features,
  _FormatSpec format,
  _AtlasVariant variant,
) {
  final frame = _atlasFrameFor(format, variant);
  final projection = _buildProjection(
    features,
    frame.plateX.toDouble(),
    frame.plateY.toDouble(),
    frame.plateWidth.toDouble(),
    frame.plateHeight.toDouble(),
    padding: 34,
  );

  final paths = <String>[];
  for (final feature in features) {
    final id = feature['id'] as String? ?? '';
    final geometry = feature['geometry'] as Map<String, dynamic>? ?? const {};
    final d = _geometryToPath(geometry, projection);
    if (d.isEmpty) continue;
    paths.add(
      '<path d="$d" fill="${_fillFor(variant.palette, id)}" fill-opacity="${_opacityFor(id)}" '
      'stroke="${variant.palette.panel}" stroke-width="0.8" stroke-linejoin="round" />',
    );
  }

  return '''
<svg xmlns="http://www.w3.org/2000/svg" width="${format.width}" height="${format.height}" viewBox="0 0 ${format.width} ${format.height}">
  <defs>
    <linearGradient id="bg_${variant.key}_${format.key}" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="${variant.palette.background}" />
      <stop offset="100%" stop-color="${variant.palette.panel}" />
    </linearGradient>
    <filter id="shadow_${variant.key}_${format.key}" x="-20%" y="-20%" width="140%" height="140%">
      <feDropShadow dx="0" dy="18" stdDeviation="24" flood-color="${variant.palette.shadow}" flood-opacity="0.18" />
    </filter>
    <clipPath id="plate_clip_${variant.key}_${format.key}">
      <rect x="${frame.plateX}" y="${frame.plateY}" width="${frame.plateWidth}" height="${frame.plateHeight}" rx="${frame.plateRadius}" />
    </clipPath>
  </defs>

  <rect width="100%" height="100%" fill="url(#bg_${variant.key}_${format.key})" />
  <rect x="${frame.shellInset}" y="${frame.shellInset}" width="${format.width - frame.shellInset * 2}" height="${format.height - frame.shellInset * 2}" rx="42" fill="${variant.palette.shell}" stroke="${variant.palette.border}" stroke-width="1.3" filter="url(#shadow_${variant.key}_${format.key})" />

  ${_atlasTitle(frame, variant.palette)}

  <rect x="${frame.plateX}" y="${frame.plateY}" width="${frame.plateWidth}" height="${frame.plateHeight}" rx="${frame.plateRadius}" fill="${variant.palette.mapWater}" stroke="${variant.palette.border}" stroke-width="1.1" />
  <g clip-path="url(#plate_clip_${variant.key}_${format.key})">
  ${paths.join('\n  ')}
  </g>

  ${_atlasStats(frame, variant.palette)}
  ${_atlasCaption(frame, variant.palette)}
</svg>
''';
}

_AtlasFrame _atlasFrameFor(_FormatSpec format, _AtlasVariant variant) {
  if (format.key == 'story') {
    return _AtlasFrame(
      shellInset: 28,
      plateX: 58,
      plateY: variant.storyPlateY,
      plateWidth: 964,
      plateHeight: variant.storyPlateHeight,
      plateRadius: 224,
      titleX: 80,
      titleY: 92,
      statsX: 108,
      statsY: variant.storyPlateY + variant.storyPlateHeight + 112,
      statsWidth: 864,
      statsHeight: 176,
      captionX: 400,
      captionY: variant.storyPlateY + variant.storyPlateHeight + 338,
    );
  }

  return _AtlasFrame(
    shellInset: 24,
    plateX: 56,
    plateY: variant.postPlateY,
    plateWidth: 968,
    plateHeight: variant.postPlateHeight,
    plateRadius: 214,
    titleX: 80,
    titleY: 78,
    statsX: 112,
    statsY: variant.postPlateY + variant.postPlateHeight + 76,
    statsWidth: 856,
    statsHeight: 150,
    captionX: 400,
    captionY: variant.postPlateY + variant.postPlateHeight + 258,
  );
}

String _atlasTitle(_AtlasFrame frame, _Palette palette) {
  return '''
<g transform="translate(${frame.titleX} ${frame.titleY})">
  <rect x="194" y="0" width="468" height="76" rx="24" fill="${palette.panel}" stroke="${palette.border}" stroke-width="1.1" />
  <text x="428" y="24" text-anchor="middle" fill="${palette.textSecondary}" font-family="Arial, Helvetica, sans-serif" font-size="13" font-weight="700" letter-spacing="2">OPTIONAL TITLE</text>
  <text x="428" y="55" text-anchor="middle" fill="${palette.textPrimary}" font-family="Georgia, Times New Roman, serif" font-size="36" font-weight="700">My travel map</text>
</g>
''';
}

String _atlasStats(_AtlasFrame frame, _Palette palette) {
  return '''
<g transform="translate(${frame.statsX} ${frame.statsY})">
  <rect y="30" width="${frame.statsWidth}" height="${frame.statsHeight - 30}" rx="28" fill="${palette.background}" stroke="${palette.border}" stroke-width="1.1" />
  ${_statusCards(frame.statsWidth, palette)}
  ${_metric(frame.statsWidth * 0.14, 98, palette, '23', 'Countries visited')}
  ${_metric(frame.statsWidth * 0.38, 98, palette, '81', 'Cities visited')}
  ${_metric(frame.statsWidth * 0.62, 98, palette, '412', 'Places visited')}
  ${_metric(frame.statsWidth * 0.86, 98, palette, '12%', 'World explored')}
</g>
''';
}

String _atlasCaption(_AtlasFrame frame, _Palette palette) {
  return '''
<g transform="translate(${frame.captionX} ${frame.captionY})">
  <rect width="214" height="42" rx="21" fill="${palette.background}" stroke="${palette.border}" stroke-width="1.1" />
  <text x="18" y="27" fill="${palette.textPrimary}" font-family="Arial, Helvetica, sans-serif" font-size="16">Optional caption</text>
</g>
''';
}

String _statusCards(int width, _Palette palette) {
  const cardWidth = 122;
  const gap = 14;
  final totalWidth = cardWidth * 3 + gap * 2;
  final startX = (width / 2 - totalWidth / 2).round();
  return '''
<g transform="translate(0 0)">
  ${_miniStatusCard(startX, 16, palette, 'Visited', palette.visited)}
  ${_miniStatusCard(startX + cardWidth + gap, 16, palette, 'Planned', palette.planned)}
  ${_miniStatusCard(startX + (cardWidth + gap) * 2, 16, palette, 'Wishlist', palette.wishlist)}
</g>
''';
}

String _miniStatusCard(
  int x,
  int y,
  _Palette palette,
  String label,
  String color,
) {
  return '''
<g transform="translate($x $y)">
  <rect width="122" height="44" rx="18" fill="${palette.panel}" stroke="${palette.border}" stroke-width="1.0" />
  <rect x="12" y="14" width="14" height="14" rx="4" fill="$color" />
  <text x="40" y="28" fill="${palette.textPrimary}" font-family="Arial, Helvetica, sans-serif" font-size="13" font-weight="700">$label</text>
</g>
''';
}

String _metric(num x, int top, _Palette palette, String value, String label) {
  return '''
<g transform="translate($x $top)">
  <text x="0" y="0" text-anchor="middle" fill="${palette.textPrimary}" font-family="Arial, Helvetica, sans-serif" font-size="34" font-weight="700">$value</text>
  <text x="0" y="34" text-anchor="middle" fill="${palette.textSecondary}" font-family="Arial, Helvetica, sans-serif" font-size="17">$label</text>
</g>
''';
}

String _fillFor(_Palette palette, String id) {
  if (_visited.contains(id)) return palette.visited;
  if (_planned.contains(id)) return palette.planned;
  if (_wishlist.contains(id)) return palette.wishlist;
  return palette.defaultFill;
}

String _opacityFor(String id) {
  if (_visited.contains(id)) return '0.98';
  if (_planned.contains(id)) return '0.84';
  if (_wishlist.contains(id)) return '0.84';
  return '1';
}

String _geometryToPath(Map<String, dynamic> geometry, _Projection projection) {
  final type = geometry['type'] as String?;
  final coordinates = geometry['coordinates'];
  if (type == null || coordinates == null) return '';

  final segments = <String>[];
  if (type == 'Polygon') {
    _appendPolygonPath(
      segments,
      (coordinates as List).cast<List<dynamic>>(),
      projection,
    );
  } else if (type == 'MultiPolygon') {
    for (final polygon in (coordinates as List).cast<List<dynamic>>()) {
      _appendPolygonPath(segments, polygon.cast<List<dynamic>>(), projection);
    }
  }
  return segments.join(' ');
}

void _appendPolygonPath(
  List<String> segments,
  List<List<dynamic>> rings,
  _Projection projection,
) {
  for (final ring in rings) {
    if (ring.isEmpty) continue;
    var first = true;
    for (final point in ring.cast<List<dynamic>>()) {
      if (point.length < 2) continue;
      final lon = (point[0] as num).toDouble();
      final lat = (point[1] as num).toDouble();
      final projected = _project(lon, lat, projection);
      if (first) {
        segments.add(
          'M ${projected.$1.toStringAsFixed(2)} ${projected.$2.toStringAsFixed(2)}',
        );
        first = false;
      } else {
        segments.add(
          'L ${projected.$1.toStringAsFixed(2)} ${projected.$2.toStringAsFixed(2)}',
        );
      }
    }
    segments.add('Z');
  }
}

_Projection _buildProjection(
  List<Map<String, dynamic>> features,
  double mapX,
  double mapY,
  double mapWidth,
  double mapHeight, {
  required double padding,
}) {
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;

  void collectPoint(double lon, double lat) {
    final x = _mercatorX(lon);
    final y = _mercatorY(lat);
    minX = math.min(minX, x);
    minY = math.min(minY, y);
    maxX = math.max(maxX, x);
    maxY = math.max(maxY, y);
  }

  void collectGeometry(Map<String, dynamic> geometry) {
    final type = geometry['type'] as String?;
    final coordinates = geometry['coordinates'];
    if (type == null || coordinates == null) return;
    if (type == 'Polygon') {
      for (final ring in (coordinates as List).cast<List<dynamic>>()) {
        for (final point in ring.cast<List<dynamic>>()) {
          if (point.length < 2) continue;
          collectPoint(
            (point[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          );
        }
      }
    } else if (type == 'MultiPolygon') {
      for (final polygon in (coordinates as List).cast<List<dynamic>>()) {
        for (final ring in polygon.cast<List<dynamic>>()) {
          for (final point in ring.cast<List<dynamic>>()) {
            if (point.length < 2) continue;
            collectPoint(
              (point[0] as num).toDouble(),
              (point[1] as num).toDouble(),
            );
          }
        }
      }
    }
  }

  for (final feature in features) {
    collectGeometry(feature['geometry'] as Map<String, dynamic>? ?? const {});
  }

  final targetWidth = mapWidth - padding * 2;
  final targetHeight = mapHeight - padding * 2;
  final sourceWidth = maxX - minX;
  final sourceHeight = maxY - minY;
  final scale = math.min(
    targetWidth / sourceWidth,
    targetHeight / sourceHeight,
  );
  final projectedWidth = sourceWidth * scale;
  final projectedHeight = sourceHeight * scale;
  final offsetX = mapX + ((mapWidth - projectedWidth) / 2) - minX * scale;
  final offsetY = mapY + ((mapHeight - projectedHeight) / 2) + maxY * scale;

  return _Projection(scale: scale, offsetX: offsetX, offsetY: offsetY);
}

(double, double) _project(double lon, double lat, _Projection projection) {
  final x = projection.offsetX + _mercatorX(lon) * projection.scale;
  final y = projection.offsetY - _mercatorY(lat) * projection.scale;
  return (x, y);
}

double _degToRad(double deg) => deg * math.pi / 180.0;
double _mercatorX(double lon) => _degToRad(lon);

double _mercatorY(double lat) {
  final clamped = lat.clamp(-85.0, 85.0);
  return math.log(math.tan((math.pi / 4) + (_degToRad(clamped) / 2)));
}

String _buildIndexHtml(List<_GeneratedMock> mocks) {
  final cards = mocks
      .map(
        (mock) =>
            '''
      <article class="card">
        <div class="eyebrow">${mock.variant.title} - ${mock.format.label}</div>
        <p>${mock.variant.description}</p>
        <div class="phone ${mock.format.key}">
          <a class="preview" href="${mock.path.split('\\').last}" target="_blank">
            <img src="${mock.path.split('\\').last}" alt="${mock.variant.title} ${mock.format.label}" />
          </a>
        </div>
      </article>
    ''',
      )
      .join();

  return '''
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Atlas Plate Family</title>
  <style>
    body { margin: 0; font-family: Arial, Helvetica, sans-serif; background: #0b0d12; color: #f5f7fa; }
    .wrap { max-width: 1820px; margin: 0 auto; padding: 28px; }
    h1 { margin: 0 0 8px; font-size: 34px; }
    .sub { margin: 0 0 28px; color: #9aa4b2; font-size: 16px; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(380px, 1fr)); gap: 24px; }
    .card { background: #121822; border: 1px solid #293241; border-radius: 20px; padding: 18px; }
    .eyebrow { color: #f5f7fa; font-size: 18px; font-weight: 700; margin-bottom: 8px; }
    .card p { margin: 0 0 14px; color: #9aa4b2; font-size: 14px; min-height: 36px; }
    .phone { display: flex; justify-content: center; align-items: center; background: #0f141d; border-radius: 22px; padding: 16px; }
    .preview { display: inline-flex; }
    .phone.post img { width: 300px; height: 300px; object-fit: contain; border-radius: 18px; background: #fff; }
    .phone.story img { width: 240px; height: 426px; object-fit: contain; border-radius: 22px; background: #fff; }
  </style>
</head>
<body>
  <div class="wrap">
    <h1>Atlas Plate Family</h1>
    <p class="sub">This gallery isolates the earlier Atlas Plate direction and explores only that family.</p>
    <section class="grid">
      $cards
    </section>
  </div>
</body>
</html>
''';
}

class _FormatSpec {
  final String key;
  final String label;
  final int width;
  final int height;
  final int previewWidth;
  final int previewHeight;

  const _FormatSpec({
    required this.key,
    required this.label,
    required this.width,
    required this.height,
    required this.previewWidth,
    required this.previewHeight,
  });
}

class _GeneratedMock {
  final _FormatSpec format;
  final _AtlasVariant variant;
  final String path;

  const _GeneratedMock({
    required this.format,
    required this.variant,
    required this.path,
  });
}

class _AtlasVariant {
  final String key;
  final String title;
  final String description;
  final _Palette palette;
  final int postPlateY;
  final int postPlateHeight;
  final int storyPlateY;
  final int storyPlateHeight;

  const _AtlasVariant({
    required this.key,
    required this.title,
    required this.description,
    required this.palette,
    required this.postPlateY,
    required this.postPlateHeight,
    required this.storyPlateY,
    required this.storyPlateHeight,
  });
}

class _AtlasFrame {
  final int shellInset;
  final int plateX;
  final int plateY;
  final int plateWidth;
  final int plateHeight;
  final int plateRadius;
  final int titleX;
  final int titleY;
  final int statsX;
  final int statsY;
  final int statsWidth;
  final int statsHeight;
  final int captionX;
  final int captionY;

  const _AtlasFrame({
    required this.shellInset,
    required this.plateX,
    required this.plateY,
    required this.plateWidth,
    required this.plateHeight,
    required this.plateRadius,
    required this.titleX,
    required this.titleY,
    required this.statsX,
    required this.statsY,
    required this.statsWidth,
    required this.statsHeight,
    required this.captionX,
    required this.captionY,
  });
}

class _Palette {
  final String background;
  final String panel;
  final String shell;
  final String mapWater;
  final String border;
  final String textPrimary;
  final String textSecondary;
  final String visited;
  final String planned;
  final String wishlist;
  final String defaultFill;
  final String shadow;

  const _Palette({
    required this.background,
    required this.panel,
    required this.shell,
    required this.mapWater,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.visited,
    required this.planned,
    required this.wishlist,
    required this.defaultFill,
    required this.shadow,
  });
}

class _Projection {
  final double scale;
  final double offsetX;
  final double offsetY;

  const _Projection({
    required this.scale,
    required this.offsetX,
    required this.offsetY,
  });
}
