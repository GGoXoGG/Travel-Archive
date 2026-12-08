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

const _robinsonX = <double>[
  0.9986,
  1.0,
  0.9986,
  0.9954,
  0.99,
  0.9822,
  0.973,
  0.96,
  0.9427,
  0.9216,
  0.8962,
  0.8679,
  0.835,
  0.7986,
  0.7597,
  0.7186,
  0.6732,
  0.6213,
  0.5722,
  0.5322,
];

const _robinsonY = <double>[
  -0.0987918,
  0.0,
  0.0987918,
  0.1975836,
  0.2963753,
  0.3951671,
  0.4939589,
  0.5927507,
  0.6915425,
  0.7900156,
  0.8876919,
  0.9840936,
  1.0785832,
  1.1705232,
  1.2592765,
  1.3440462,
  1.4238764,
  1.4968548,
  1.5553332,
  1.5934158,
];

void main() {
  final geoJsonFile = File('assets/countries.geo.json');
  if (!geoJsonFile.existsSync()) {
    stderr.writeln('countries.geo.json not found');
    exit(1);
  }

  final outDir = Directory('.tmpbuild/share_map_posters');
  outDir.createSync(recursive: true);
  for (final entity in outDir.listSync()) {
    if (entity is File) {
      entity.deleteSync();
    }
  }

  final data =
      jsonDecode(geoJsonFile.readAsStringSync()) as Map<String, dynamic>;
  final features = (data['features'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .where((feature) => feature['id'] != 'ATA')
      .toList(growable: false);

  final blankBase = File('${outDir.path}\\world_robinson_blank.svg');
  blankBase.writeAsStringSync(_buildBlankBaseSvg(features));

  const formats = [
    _FormatSpec(
      key: 'post',
      title: 'Instagram Post',
      width: 1080,
      height: 1080,
      previewWidth: 300,
      previewHeight: 300,
    ),
    _FormatSpec(
      key: 'story',
      title: 'Instagram Story',
      width: 1080,
      height: 1920,
      previewWidth: 228,
      previewHeight: 405,
    ),
    _FormatSpec(
      key: 'mobile',
      title: 'Mobile Fullscreen',
      width: 1170,
      height: 2532,
      previewWidth: 228,
      previewHeight: 492,
    ),
  ];

  const concepts = [
    _ConceptSpec(
      key: 'poster_monument',
      title: 'Poster Layout / Monument',
      description:
          'Centered poster composition. Huge map, restrained title, clean stats line.',
      style: _ConceptStyle.posterMonument,
      palette: _PaletteSpec.night,
      titleText: 'My Travel Map',
      post: _Metrics(
        mapX: 12,
        mapY: 114,
        mapWidth: 1056,
        mapHeight: 726,
        titleY: 66,
        legendY: 874,
        statsY: 920,
        captionY: 1008,
        overlayY: 0,
        overlayHeight: 0,
        overlayWidth: 0,
      ),
      story: _Metrics(
        mapX: 0,
        mapY: 136,
        mapWidth: 1080,
        mapHeight: 560,
        titleY: 0,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 0,
        overlayWidth: 0,
      ),
      mobile: _Metrics(
        mapX: 0,
        mapY: 184,
        mapWidth: 1170,
        mapHeight: 1706,
        titleY: 82,
        legendY: 0,
        statsY: 2244,
        captionY: 0,
        overlayY: 2190,
        overlayHeight: 120,
        overlayWidth: 936,
      ),
    ),
    _ConceptSpec(
      key: 'poster_quiet',
      title: 'Poster Layout / Quiet',
      description:
          'Second poster direction. Even lighter typography and more open breathing room.',
      style: _ConceptStyle.posterQuiet,
      palette: _PaletteSpec.obsidian,
      titleText: '23 Countries Visited',
      post: _Metrics(
        mapX: 4,
        mapY: 94,
        mapWidth: 1072,
        mapHeight: 780,
        titleY: 60,
        legendY: 906,
        statsY: 952,
        captionY: 1028,
        overlayY: 0,
        overlayHeight: 0,
        overlayWidth: 0,
      ),
      story: _Metrics(
        mapX: 0,
        mapY: 148,
        mapWidth: 1080,
        mapHeight: 540,
        titleY: 0,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 0,
        overlayWidth: 0,
      ),
      mobile: _Metrics(
        mapX: 0,
        mapY: 140,
        mapWidth: 1170,
        mapHeight: 1828,
        titleY: 82,
        legendY: 0,
        statsY: 2270,
        captionY: 0,
        overlayY: 2218,
        overlayHeight: 108,
        overlayWidth: 900,
      ),
    ),
    _ConceptSpec(
      key: 'floating_dock',
      title: 'Floating Dock Layout',
      description:
          'Map stays dominant while a soft floating dock carries the numbers.',
      style: _ConceptStyle.floatingDock,
      palette: _PaletteSpec.night,
      titleText: 'My Travel Map',
      post: _Metrics(
        mapX: 8,
        mapY: 84,
        mapWidth: 1064,
        mapHeight: 792,
        titleY: 62,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 882,
        overlayHeight: 126,
        overlayWidth: 836,
      ),
      story: _Metrics(
        mapX: 0,
        mapY: 142,
        mapWidth: 1080,
        mapHeight: 560,
        titleY: 0,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 128,
        overlayWidth: 852,
      ),
      mobile: _Metrics(
        mapX: 0,
        mapY: 118,
        mapWidth: 1170,
        mapHeight: 1882,
        titleY: 78,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 2204,
        overlayHeight: 128,
        overlayWidth: 940,
      ),
    ),
    _ConceptSpec(
      key: 'bottom_sheet',
      title: 'Bottom Sheet Layout',
      description:
          'Map as the backdrop with a subtle lower plate, not a standard app card.',
      style: _ConceptStyle.bottomSheet,
      palette: _PaletteSpec.obsidian,
      titleText: 'Exploring the world',
      post: _Metrics(
        mapX: 0,
        mapY: 52,
        mapWidth: 1080,
        mapHeight: 840,
        titleY: 62,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 804,
        overlayHeight: 250,
        overlayWidth: 1080,
      ),
      story: _Metrics(
        mapX: 0,
        mapY: 126,
        mapWidth: 1080,
        mapHeight: 610,
        titleY: 0,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 252,
        overlayWidth: 1080,
      ),
      mobile: _Metrics(
        mapX: 0,
        mapY: 92,
        mapWidth: 1170,
        mapHeight: 1980,
        titleY: 80,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 2118,
        overlayHeight: 286,
        overlayWidth: 1170,
      ),
    ),
    _ConceptSpec(
      key: 'editorial_minimal',
      title: 'Editorial Minimal Layout',
      description:
          'Sparse, calm, and disciplined. The map dominates and the copy nearly disappears.',
      style: _ConceptStyle.editorialMinimal,
      palette: _PaletteSpec.obsidian,
      titleText: 'My world',
      post: _Metrics(
        mapX: 0,
        mapY: 94,
        mapWidth: 1080,
        mapHeight: 786,
        titleY: 48,
        legendY: 950,
        statsY: 982,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 0,
        overlayWidth: 0,
      ),
      story: _Metrics(
        mapX: 0,
        mapY: 154,
        mapWidth: 1080,
        mapHeight: 520,
        titleY: 0,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 0,
        overlayWidth: 0,
      ),
      mobile: _Metrics(
        mapX: 0,
        mapY: 152,
        mapWidth: 1170,
        mapHeight: 1882,
        titleY: 78,
        legendY: 0,
        statsY: 2260,
        captionY: 0,
        overlayY: 2208,
        overlayHeight: 98,
        overlayWidth: 860,
      ),
    ),
    _ConceptSpec(
      key: 'atlas_keepsake',
      title: 'Atlas-style Layout',
      description:
          'Softer, more personal keepsake direction with restrained atlas warmth.',
      style: _ConceptStyle.atlasKeepsake,
      palette: _PaletteSpec.paper,
      titleText: 'My Travel Map',
      post: _Metrics(
        mapX: 22,
        mapY: 128,
        mapWidth: 1036,
        mapHeight: 704,
        titleY: 72,
        legendY: 886,
        statsY: 930,
        captionY: 1010,
        overlayY: 860,
        overlayHeight: 136,
        overlayWidth: 856,
      ),
      story: _Metrics(
        mapX: 0,
        mapY: 144,
        mapWidth: 1080,
        mapHeight: 548,
        titleY: 0,
        legendY: 0,
        statsY: 0,
        captionY: 0,
        overlayY: 0,
        overlayHeight: 136,
        overlayWidth: 880,
      ),
      mobile: _Metrics(
        mapX: 0,
        mapY: 166,
        mapWidth: 1170,
        mapHeight: 1750,
        titleY: 88,
        legendY: 0,
        statsY: 2248,
        captionY: 0,
        overlayY: 2196,
        overlayHeight: 126,
        overlayWidth: 938,
      ),
    ),
  ];

  final generated = <_GeneratedMock>[];
  for (final concept in concepts) {
    for (final format in formats) {
      final file = File('${outDir.path}\\${concept.key}_${format.key}.svg');
      file.writeAsStringSync(_buildConceptSvg(features, concept, format));
      generated.add(
        _GeneratedMock(concept: concept, format: format, path: file.path),
      );
    }
  }

  final indexFile = File('${outDir.path}\\index.html');
  indexFile.writeAsStringSync(_buildIndexHtml(generated, concepts));

  stdout.writeln(blankBase.path);
  for (final mock in generated) {
    stdout.writeln(mock.path);
  }
  stdout.writeln(indexFile.path);
}

String _buildConceptSvg(
  List<Map<String, dynamic>> features,
  _ConceptSpec concept,
  _FormatSpec format,
) {
  final metrics = concept.metricsFor(format.key);
  final projection = _buildProjection(
    features,
    metrics.mapX.toDouble(),
    metrics.mapY.toDouble(),
    metrics.mapWidth.toDouble(),
    metrics.mapHeight.toDouble(),
    cover: false,
    overscan: _fitScaleFor(format.key),
  );

  final paths = <String>[];
  for (final feature in features) {
    final id = feature['id'] as String? ?? '';
    final geometry = feature['geometry'] as Map<String, dynamic>? ?? const {};
    final d = _geometryToPath(geometry, projection);
    if (d.isEmpty) continue;
    paths.add(
      '<path d="$d" fill="${_fillFor(id, concept.palette)}" fill-opacity="${_opacityFor(id, concept.palette)}" '
      'stroke="${concept.palette.stroke}" stroke-width="${concept.palette.strokeWidth}" stroke-linejoin="round" />',
    );
  }

  final content = switch (concept.style) {
    _ConceptStyle.posterMonument => _renderPosterMonument(
      concept,
      format,
      metrics,
      projection,
    ),
    _ConceptStyle.posterQuiet => _renderPosterQuiet(
      concept,
      format,
      metrics,
      projection,
    ),
    _ConceptStyle.floatingDock => _renderFloatingDock(
      concept,
      format,
      metrics,
      projection,
    ),
    _ConceptStyle.bottomSheet => _renderBottomSheet(
      concept,
      format,
      metrics,
      projection,
    ),
    _ConceptStyle.editorialMinimal => _renderEditorialMinimal(
      concept,
      format,
      metrics,
      projection,
    ),
    _ConceptStyle.atlasKeepsake => _renderAtlasKeepsake(
      concept,
      format,
      metrics,
      projection,
    ),
  };

  return '''
<svg xmlns="http://www.w3.org/2000/svg" width="${format.width}" height="${format.height}" viewBox="0 0 ${format.width} ${format.height}">
  ${_buildDefs(concept, format)}
  <rect width="100%" height="100%" fill="url(#bg_${concept.key}_${format.key})" />
  ${_backgroundAtmosphere(concept, format)}
  <g filter="url(#shadow_${concept.key}_${format.key})">
  ${paths.join('\n  ')}
  </g>
  $content
</svg>
''';
}

String _buildDefs(_ConceptSpec concept, _FormatSpec format) {
  return '''
<defs>
  <linearGradient id="bg_${concept.key}_${format.key}" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0%" stop-color="${concept.palette.backgroundA}" />
    <stop offset="100%" stop-color="${concept.palette.backgroundB}" />
  </linearGradient>
  <radialGradient id="glow_${concept.key}_${format.key}" cx="50%" cy="42%" r="62%">
    <stop offset="0%" stop-color="${concept.palette.glow}" stop-opacity="${concept.palette.glowOpacity}" />
    <stop offset="100%" stop-color="${concept.palette.glow}" stop-opacity="0" />
  </radialGradient>
  <filter id="shadow_${concept.key}_${format.key}" x="-20%" y="-20%" width="140%" height="140%">
    <feDropShadow dx="0" dy="${concept.palette.shadowDy}" stdDeviation="${concept.palette.shadowBlur}" flood-color="${concept.palette.shadowColor}" flood-opacity="${concept.palette.shadowOpacity}" />
  </filter>
</defs>
''';
}

String _backgroundAtmosphere(_ConceptSpec concept, _FormatSpec format) {
  return '<rect width="${format.width}" height="${format.height}" fill="url(#glow_${concept.key}_${format.key})" />';
}

String _renderPosterMonument(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m,
  _Projection projection,
) {
  if (format.key == 'mobile') {
    return _renderMobilePosterOverlay(concept, format, m);
  }
  if (format.key == 'story') {
    final statsY = projection.contentBottom.round() + 44;
    return _statsLine(concept, format.width / 2, statsY, 26);
  }
  return '''
<text x="${format.width / 2}" y="${m.titleY}" text-anchor="middle" fill="${concept.palette.textPrimary}" font-family="Georgia, Times New Roman, serif" font-size="${format.key == 'story' ? 24 : 34}" font-weight="700">${concept.titleText}</text>
${_legendLine(concept, format.width / 2, m.legendY)}
${_statsLine(concept, format.width / 2, m.statsY, format.key == 'post' ? 26 : 28)}
${_captionLine(concept, format.width / 2, m.captionY)}
''';
}

String _renderPosterQuiet(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m,
  _Projection projection,
) {
  if (format.key == 'mobile') {
    return _renderMobilePosterOverlay(concept, format, m, compact: true);
  }
  if (format.key == 'story') {
    final statsY = projection.contentBottom.round() + 42;
    return _statsLine(concept, format.width / 2, statsY, 25, weight: 600);
  }
  return '''
<text x="${format.width / 2}" y="${m.titleY}" text-anchor="middle" fill="${concept.palette.textSecondary}" font-family="Georgia, Times New Roman, serif" font-size="${format.key == 'post' ? 28 : 22}" font-weight="600">${concept.titleText}</text>
<line x1="${format.width * 0.23}" y1="${m.legendY - 18}" x2="${format.width * 0.77}" y2="${m.legendY - 18}" stroke="${concept.palette.rule}" stroke-opacity="0.42" />
${_legendLine(concept, format.width / 2, m.legendY, subtle: true)}
${_statsLine(concept, format.width / 2, m.statsY, format.key == 'post' ? 25 : 27, weight: 600)}
''';
}

String _renderFloatingDock(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m,
  _Projection projection,
) {
  final left = (format.width - m.overlayWidth) / 2;
  final radius = format.key == 'mobile' ? 42 : 36;
  final rectY = format.key == 'story'
      ? projection.contentBottom.round() + 22
      : m.overlayY;
  final legendY = rectY + 34;
  final statsY =
      rectY +
      (format.key == 'post'
          ? 82
          : format.key == 'story'
          ? 76
          : 84);
  final title = format.key == 'mobile'
      ? _mobileTopPill(concept, format, 'My Travel Map')
      : format.key == 'story'
      ? ''
      : '<text x="${format.width / 2}" y="${m.titleY}" text-anchor="middle" fill="${concept.palette.textPrimary}" font-family="Georgia, Times New Roman, serif" font-size="${format.key == 'post' ? 32 : 24}" font-weight="700">${concept.titleText}</text>';
  return '''
$title
<g>
  <rect x="$left" y="$rectY" width="${m.overlayWidth}" height="${m.overlayHeight}" rx="$radius" fill="${concept.palette.overlayFill}" fill-opacity="0.72" stroke="${concept.palette.overlayStroke}" stroke-opacity="0.26" />
  ${format.key == 'story' ? _statsLine(concept, format.width / 2, statsY, 24) : _legendLine(concept, format.width / 2, legendY, subtle: true)}
  ${format.key == 'story' ? '' : _statsLine(concept, format.width / 2, statsY, format.key == 'post' ? 24 : 28)}
</g>
''';
}

String _renderBottomSheet(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m,
  _Projection projection,
) {
  final overlayY = format.key == 'story'
      ? projection.contentBottom.round() + 18
      : m.overlayY;
  final sheetPath = format.key == 'mobile'
      ? 'M 0 ${m.overlayY + 28} Q ${format.width / 2} ${m.overlayY - 18} ${format.width} ${m.overlayY + 28} L ${format.width} ${format.height} L 0 ${format.height} Z'
      : format.key == 'story'
      ? 'M 0 ${overlayY + 18} Q ${format.width / 2} ${overlayY - 24} ${format.width} ${overlayY + 18} L ${format.width} ${format.height} L 0 ${format.height} Z'
      : 'M 0 ${m.overlayY + 26} Q ${format.width / 2} ${m.overlayY - 22} ${format.width} ${m.overlayY + 26} L ${format.width} ${format.height} L 0 ${format.height} Z';
  final title = format.key == 'mobile'
      ? _mobileTopPill(concept, format, concept.titleText)
      : format.key == 'story'
      ? ''
      : '<text x="${format.width / 2}" y="${m.titleY}" text-anchor="middle" fill="${concept.palette.textPrimary}" font-family="Georgia, Times New Roman, serif" font-size="${format.key == 'post' ? 32 : 24}" font-weight="700">${concept.titleText}</text>';
  final legendY =
      (format.key == 'story' ? overlayY : m.overlayY) +
      (format.key == 'post'
          ? 94
          : format.key == 'story'
          ? 78
          : 106);
  final statsY =
      legendY +
      (format.key == 'post'
          ? 46
          : format.key == 'story'
          ? 54
          : 56);
  final captionY = statsY + (format.key == 'post' ? 82 : 96);
  return '''
$title
<path d="$sheetPath" fill="${concept.palette.overlayFill}" fill-opacity="0.84" />
${format.key == 'story' ? '' : _legendLine(concept, format.width / 2, legendY, subtle: true)}
${_statsLine(concept, format.width / 2, statsY, format.key == 'post'
      ? 25
      : format.key == 'story'
      ? 24
      : 30)}
${format.key == 'mobile' || format.key == 'story' ? '' : _captionLine(concept, format.width / 2, captionY)}
''';
}

String _renderEditorialMinimal(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m,
  _Projection projection,
) {
  if (format.key == 'mobile') {
    return '''
${_mobileTopBare(concept, format)}
<line x1="${(format.width - m.overlayWidth) / 2}" y1="${m.overlayY - 18}" x2="${(format.width + m.overlayWidth) / 2}" y2="${m.overlayY - 18}" stroke="${concept.palette.rule}" stroke-opacity="0.34" />
${_statsLine(concept, format.width / 2, m.statsY, 28, weight: 600)}
''';
  }
  if (format.key == 'story') {
    final statsY = projection.contentBottom.round() + 40;
    return _statsLine(concept, format.width / 2, statsY, 24, weight: 600);
  }
  return '''
<text x="${format.width / 2}" y="${m.titleY}" text-anchor="middle" fill="${concept.palette.textSecondary}" font-family="Georgia, Times New Roman, serif" font-size="${format.key == 'post' ? 24 : 18}" font-weight="600">${concept.titleText}</text>
<line x1="${format.width * 0.21}" y1="${m.legendY - 18}" x2="${format.width * 0.79}" y2="${m.legendY - 18}" stroke="${concept.palette.rule}" stroke-opacity="0.34" />
${_legendLine(concept, format.width / 2, m.legendY, subtle: true)}
${_statsLine(concept, format.width / 2, m.statsY, format.key == 'post' ? 24 : 27, weight: 600)}
''';
}

String _renderAtlasKeepsake(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m,
  _Projection projection,
) {
  if (format.key == 'mobile') {
    return '''
${_mobileTopBare(concept, format, serif: true)}
<g>
  <rect x="${(format.width - m.overlayWidth) / 2}" y="${m.overlayY}" width="${m.overlayWidth}" height="${m.overlayHeight}" rx="38" fill="${concept.palette.overlayFill}" fill-opacity="0.72" />
  <line x1="${(format.width - m.overlayWidth) / 2 + 44}" y1="${m.overlayY + 30}" x2="${(format.width + m.overlayWidth) / 2 - 44}" y2="${m.overlayY + 30}" stroke="${concept.palette.rule}" stroke-opacity="0.34" />
  ${_legendLine(concept, format.width / 2, m.overlayY + 50, subtle: true)}
  ${_statsLine(concept, format.width / 2, m.overlayY + 92, 28, weight: 600)}
</g>
''';
  }
  if (format.key == 'story') {
    final statsY = projection.contentBottom.round() + 42;
    return _statsLine(concept, format.width / 2, statsY, 24, weight: 600);
  }
  final left = (format.width - m.overlayWidth) / 2;
  return '''
<text x="${format.width / 2}" y="${m.titleY}" text-anchor="middle" fill="${concept.palette.textPrimary}" font-family="Georgia, Times New Roman, serif" font-size="${format.key == 'post' ? 34 : 26}" font-weight="700">${concept.titleText}</text>
<g>
  <line x1="$left" y1="${m.overlayY + 10}" x2="${left + m.overlayWidth}" y2="${m.overlayY + 10}" stroke="${concept.palette.rule}" stroke-opacity="0.42" />
  ${_legendLine(concept, format.width / 2, m.legendY, subtle: true)}
  ${_statsLine(concept, format.width / 2, m.statsY, format.key == 'post' ? 25 : 28, weight: 600)}
  ${_captionLine(concept, format.width / 2, m.captionY)}
</g>
''';
}

String _renderMobilePosterOverlay(
  _ConceptSpec concept,
  _FormatSpec format,
  _Metrics m, {
  bool compact = false,
}) {
  final font = compact ? 27 : 29;
  final topLabel = compact ? concept.titleText : 'My Travel Map';
  return '''
${_mobileTopPill(concept, format, topLabel, compact: compact)}
<g>
  <rect x="${(format.width - m.overlayWidth) / 2}" y="${m.overlayY}" width="${m.overlayWidth}" height="${m.overlayHeight}" rx="36" fill="${concept.palette.overlayFill}" fill-opacity="0.64" />
  ${_legendLine(concept, format.width / 2, m.overlayY + 34, subtle: true)}
  ${_statsLine(concept, format.width / 2, m.overlayY + 84, font)}
</g>
''';
}

String _mobileTopPill(
  _ConceptSpec concept,
  _FormatSpec format,
  String title, {
  bool compact = false,
}) {
  final width = compact ? format.width - 144 : format.width - 96;
  final x = (format.width - width) / 2;
  return '''
<g>
  <rect x="$x" y="52" width="$width" height="78" rx="28" fill="${concept.palette.overlayFill}" fill-opacity="0.54" />
  <text x="${format.width / 2}" y="101" text-anchor="middle" fill="${concept.palette.textPrimary}" font-family="Georgia, Times New Roman, serif" font-size="${compact ? 28 : 30}" font-weight="700">$title</text>
</g>
''';
}

String _mobileTopBare(
  _ConceptSpec concept,
  _FormatSpec format, {
  bool serif = false,
}) {
  return '<text x="${format.width / 2}" y="88" text-anchor="middle" fill="${concept.palette.textSecondary}" font-family="${serif ? 'Georgia, Times New Roman, serif' : 'Arial, Helvetica, sans-serif'}" font-size="24" font-weight="600">My Travel Map</text>';
}

String _legendLine(
  _ConceptSpec concept,
  double x,
  int y, {
  bool subtle = false,
}) {
  final opacity = subtle ? '0.84' : '1';
  return '<text x="$x" y="$y" text-anchor="middle" fill="${concept.palette.textSecondary}" fill-opacity="$opacity" font-family="Arial, Helvetica, sans-serif" font-size="14" font-weight="700">Visited <tspan fill="${concept.palette.visited}">&#9632;</tspan>   Planned <tspan fill="${concept.palette.planned}">&#9632;</tspan>   Wishlist <tspan fill="${concept.palette.wishlist}">&#9632;</tspan></text>';
}

String _statsLine(
  _ConceptSpec concept,
  double x,
  int y,
  int fontSize, {
  int weight = 700,
}) {
  return '<text x="$x" y="$y" text-anchor="middle" fill="${concept.palette.textPrimary}" font-family="Arial, Helvetica, sans-serif" font-size="$fontSize" font-weight="$weight">23 Countries &#8226; 67 Cities &#8226; 142 Places &#8226; 12% World</text>';
}

String _captionLine(_ConceptSpec concept, double x, int y) {
  return '<text x="$x" y="$y" text-anchor="middle" fill="${concept.palette.textSecondary}" font-family="Arial, Helvetica, sans-serif" font-size="18">Optional caption</text>';
}

String _fillFor(String id, _PaletteSpec palette) {
  if (_visited.contains(id)) return palette.visited;
  if (_planned.contains(id)) return palette.planned;
  if (_wishlist.contains(id)) return palette.wishlist;
  return palette.muted;
}

String _opacityFor(String id, _PaletteSpec palette) {
  if (_visited.contains(id)) return '1';
  if (_planned.contains(id)) return '0.92';
  if (_wishlist.contains(id)) return '0.86';
  return palette.mutedOpacity;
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
  required bool cover,
  double overscan = 1.0,
}) {
  final bounds = _measureRawBounds(features);
  final sourceWidth = bounds.maxX - bounds.minX;
  final sourceHeight = bounds.maxY - bounds.minY;
  final scaleBase = cover
      ? math.max(mapWidth / sourceWidth, mapHeight / sourceHeight)
      : math.min(mapWidth / sourceWidth, mapHeight / sourceHeight);
  final scale = scaleBase * overscan;
  final projectedWidth = sourceWidth * scale;
  final projectedHeight = sourceHeight * scale;
  final contentLeft = mapX + ((mapWidth - projectedWidth) / 2);
  final contentTop = mapY + ((mapHeight - projectedHeight) / 2);
  final offsetX = contentLeft - (bounds.minX * scale);
  final offsetY = contentTop + (bounds.maxY * scale);

  return _Projection(
    scale: scale,
    offsetX: offsetX,
    offsetY: offsetY,
    contentLeft: contentLeft,
    contentTop: contentTop,
    contentRight: contentLeft + projectedWidth,
    contentBottom: contentTop + projectedHeight,
  );
}

(double, double) _project(double lon, double lat, _Projection projection) {
  final raw = _robinsonRaw(lon, lat);
  return (
    projection.offsetX + raw.$1 * projection.scale,
    projection.offsetY - raw.$2 * projection.scale,
  );
}

double _degToRad(double deg) => deg * math.pi / 180.0;

(double, double) _robinsonRaw(double lon, double lat) {
  final lambda = _degToRad(lon);
  final phi = _degToRad(lat.clamp(-89.999, 89.999));
  final phiAbs = phi.abs();
  final i = math.min(18.0, phiAbs * 36.0 / math.pi);
  final i0 = i.floor();
  final di = i - i0;

  final ax = _robinsonX[i0];
  final ay = _robinsonY[i0];
  final bx = _robinsonX[i0 + 1];
  final by = _robinsonY[i0 + 1];
  final cx = _robinsonX[math.min(19, i0 + 2)];
  final cy = _robinsonY[math.min(19, i0 + 2)];

  final x =
      lambda *
      (bx + (di * (cx - ax) / 2) + (di * di * (cx - (2 * bx) + ax) / 2));
  final y =
      (phi.isNegative ? -1 : 1) *
      (by + (di * (cy - ay) / 2) + (di * di * (cy - (2 * by) + ay) / 2));
  return (x, y);
}

String _buildBlankBaseSvg(List<Map<String, dynamic>> features) {
  final bounds = _measureRawBounds(features);
  const width = 2400.0;
  final sourceWidth = bounds.maxX - bounds.minX;
  final sourceHeight = bounds.maxY - bounds.minY;
  final scale = width / sourceWidth;
  final height = (sourceHeight * scale).roundToDouble();
  final projection = _Projection(
    scale: scale,
    offsetX: -(bounds.minX * scale),
    offsetY: bounds.maxY * scale,
    contentLeft: 0,
    contentTop: 0,
    contentRight: width,
    contentBottom: height,
  );
  final paths = <String>[];
  for (final feature in features) {
    final geometry = feature['geometry'] as Map<String, dynamic>? ?? const {};
    final d = _geometryToPath(geometry, projection);
    if (d.isEmpty) continue;
    paths.add(
      '<path d="$d" fill="#D8E1EA" stroke="#FFFFFF" stroke-width="0.8" stroke-linejoin="round" />',
    );
  }

  return '''
<svg xmlns="http://www.w3.org/2000/svg" width="${width.toInt()}" height="${height.toInt()}" viewBox="0 0 ${width.toInt()} ${height.toInt()}">
  <g>
  ${paths.join('\n  ')}
  </g>
</svg>
''';
}

_RawBounds _measureRawBounds(List<Map<String, dynamic>> features) {
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;

  void collectPoint(double lon, double lat) {
    final raw = _robinsonRaw(lon, lat);
    minX = math.min(minX, raw.$1);
    minY = math.min(minY, raw.$2);
    maxX = math.max(maxX, raw.$1);
    maxY = math.max(maxY, raw.$2);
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
      return;
    }
    if (type == 'MultiPolygon') {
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

  return _RawBounds(minX: minX, minY: minY, maxX: maxX, maxY: maxY);
}

double _fitScaleFor(String formatKey) {
  return switch (formatKey) {
    'post' => 0.996,
    'story' => 0.995,
    'mobile' => 0.995,
    _ => 0.996,
  };
}

String _buildIndexHtml(
  List<_GeneratedMock> generated,
  List<_ConceptSpec> concepts,
) {
  final sections = concepts.map((concept) {
    final conceptMocks = generated
        .where((mock) => mock.concept.key == concept.key)
        .toList(growable: false);
    final cards = conceptMocks.map((mock) {
      return '''
        <article class="format-card">
          <div class="format-title">${mock.format.title}</div>
          <a class="preview" href="${mock.path.split('\\').last}" target="_blank">
            <img src="${mock.path.split('\\').last}" alt="${concept.title} ${mock.format.title}" />
          </a>
        </article>
      ''';
    }).join();

    return '''
      <section class="concept">
        <div class="concept-head">
          <div>
            <div class="concept-type">${concept.typeLabel}</div>
            <h2>${concept.title}</h2>
          </div>
          <p>${concept.description}</p>
        </div>
        <div class="format-grid">
          $cards
        </div>
      </section>
    ''';
  }).join();

  return '''
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Share Map Poster Directions</title>
  <style>
    body { margin: 0; font-family: Arial, Helvetica, sans-serif; background: #0b0d12; color: #f5f7fa; }
    .wrap { max-width: 1760px; margin: 0 auto; padding: 28px; }
    h1 { margin: 0 0 8px; font-size: 34px; }
    .sub { margin: 0 0 14px; color: #9aa4b2; font-size: 16px; max-width: 980px; line-height: 1.55; }
    .base { margin: 0 0 28px; color: #c8d0db; font-size: 14px; }
    .base a { color: #7bc8ff; }
    .concept { padding: 22px 0 28px; border-top: 1px solid #202834; }
    .concept-head { display: grid; grid-template-columns: 1.1fr 1fr; gap: 24px; align-items: start; margin-bottom: 18px; }
    .concept-type { color: #8ed6ff; font-size: 13px; font-weight: 700; letter-spacing: 0.08em; text-transform: uppercase; margin-bottom: 8px; }
    h2 { margin: 0; font-size: 26px; }
    .concept p { margin: 0; color: #9aa4b2; font-size: 15px; line-height: 1.55; }
    .format-grid { display: grid; grid-template-columns: repeat(3, minmax(260px, 1fr)); gap: 20px; }
    .format-card { background: #121822; border: 1px solid #293241; border-radius: 20px; padding: 16px; }
    .format-title { color: #f5f7fa; font-size: 16px; font-weight: 700; margin-bottom: 12px; }
    .preview { display: flex; justify-content: center; align-items: center; background: #0f141d; border-radius: 18px; padding: 14px; }
    img { display: block; object-fit: contain; background: #fff; border-radius: 16px; }
    .format-card:nth-child(1) img { width: 300px; height: 300px; }
    .format-card:nth-child(2) img, .format-card:nth-child(3) img { width: 228px; height: 405px; }
    @media (max-width: 1100px) {
      .concept-head { grid-template-columns: 1fr; }
      .format-grid { grid-template-columns: 1fr; }
    }
  </style>
</head>
<body>
  <div class="wrap">
    <h1>Shareable Map Layout Exploration</h1>
    <p class="sub">Controlled exploration only: 5 layout types, 6 strong directions, all built on the same trimmed Robinson blank map. The world stays fully visible, fills the frame tightly, and each format is recomposed instead of stretched.</p>
    <p class="base">Base asset: <a href="world_robinson_blank.svg" target="_blank">world_robinson_blank.svg</a></p>
    $sections
  </div>
</body>
</html>
''';
}

enum _ConceptStyle {
  posterMonument,
  posterQuiet,
  floatingDock,
  bottomSheet,
  editorialMinimal,
  atlasKeepsake,
}

class _PaletteSpec {
  final String backgroundA;
  final String backgroundB;
  final String glow;
  final String glowOpacity;
  final String textPrimary;
  final String textSecondary;
  final String visited;
  final String planned;
  final String wishlist;
  final String muted;
  final String mutedOpacity;
  final String stroke;
  final String strokeWidth;
  final String shadowColor;
  final String shadowOpacity;
  final String shadowDy;
  final String shadowBlur;
  final String overlayFill;
  final String overlayStroke;
  final String rule;

  const _PaletteSpec({
    required this.backgroundA,
    required this.backgroundB,
    required this.glow,
    required this.glowOpacity,
    required this.textPrimary,
    required this.textSecondary,
    required this.visited,
    required this.planned,
    required this.wishlist,
    required this.muted,
    required this.mutedOpacity,
    required this.stroke,
    required this.strokeWidth,
    required this.shadowColor,
    required this.shadowOpacity,
    required this.shadowDy,
    required this.shadowBlur,
    required this.overlayFill,
    required this.overlayStroke,
    required this.rule,
  });

  static const night = _PaletteSpec(
    backgroundA: '#06111B',
    backgroundB: '#111C29',
    glow: '#1F3C57',
    glowOpacity: '0.36',
    textPrimary: '#F4F7FB',
    textSecondary: '#9EB0C2',
    visited: '#58E294',
    planned: '#6DBFFF',
    wishlist: '#F0B44B',
    muted: '#233243',
    mutedOpacity: '0.72',
    stroke: '#172534',
    strokeWidth: '0.55',
    shadowColor: '#000000',
    shadowOpacity: '0.16',
    shadowDy: '10',
    shadowBlur: '16',
    overlayFill: '#08131F',
    overlayStroke: '#DDE7F0',
    rule: '#8FA4B8',
  );

  static const obsidian = _PaletteSpec(
    backgroundA: '#090D14',
    backgroundB: '#161E29',
    glow: '#2E4463',
    glowOpacity: '0.28',
    textPrimary: '#F5F7FA',
    textSecondary: '#A5B2C1',
    visited: '#6FE0A1',
    planned: '#7CB8FF',
    wishlist: '#F5BC62',
    muted: '#202C3A',
    mutedOpacity: '0.68',
    stroke: '#131D27',
    strokeWidth: '0.5',
    shadowColor: '#000000',
    shadowOpacity: '0.14',
    shadowDy: '8',
    shadowBlur: '14',
    overlayFill: '#0B121A',
    overlayStroke: '#E6EEF6',
    rule: '#93A8BC',
  );

  static const paper = _PaletteSpec(
    backgroundA: '#F2ECDF',
    backgroundB: '#FBF8F1',
    glow: '#FFFFFF',
    glowOpacity: '0.44',
    textPrimary: '#1B2631',
    textSecondary: '#687583',
    visited: '#1D6A5B',
    planned: '#728FC6',
    wishlist: '#C98A35',
    muted: '#D8D0C3',
    mutedOpacity: '0.92',
    stroke: '#FFFDF8',
    strokeWidth: '0.6',
    shadowColor: '#6C5F50',
    shadowOpacity: '0.08',
    shadowDy: '6',
    shadowBlur: '10',
    overlayFill: '#F4EEDE',
    overlayStroke: '#AD9D84',
    rule: '#A69478',
  );
}

class _ConceptSpec {
  final String key;
  final String title;
  final String description;
  final _ConceptStyle style;
  final _PaletteSpec palette;
  final String titleText;
  final _Metrics post;
  final _Metrics story;
  final _Metrics mobile;

  const _ConceptSpec({
    required this.key,
    required this.title,
    required this.description,
    required this.style,
    required this.palette,
    required this.titleText,
    required this.post,
    required this.story,
    required this.mobile,
  });

  String get typeLabel => _typeLabelForStyle(style);

  _Metrics metricsFor(String formatKey) {
    return switch (formatKey) {
      'post' => post,
      'story' => story,
      'mobile' => mobile,
      _ => post,
    };
  }

  static String _typeLabelForStyle(_ConceptStyle style) {
    return switch (style) {
      _ConceptStyle.posterMonument ||
      _ConceptStyle.posterQuiet => 'Poster Layout',
      _ConceptStyle.floatingDock => 'Floating Dock Layout',
      _ConceptStyle.bottomSheet => 'Bottom Sheet Layout',
      _ConceptStyle.editorialMinimal => 'Editorial Minimal Layout',
      _ConceptStyle.atlasKeepsake => 'Atlas-style Layout',
    };
  }
}

class _FormatSpec {
  final String key;
  final String title;
  final int width;
  final int height;
  final int previewWidth;
  final int previewHeight;

  const _FormatSpec({
    required this.key,
    required this.title,
    required this.width,
    required this.height,
    required this.previewWidth,
    required this.previewHeight,
  });
}

class _Metrics {
  final int mapX;
  final int mapY;
  final int mapWidth;
  final int mapHeight;
  final int titleY;
  final int legendY;
  final int statsY;
  final int captionY;
  final int overlayY;
  final int overlayHeight;
  final int overlayWidth;

  const _Metrics({
    required this.mapX,
    required this.mapY,
    required this.mapWidth,
    required this.mapHeight,
    required this.titleY,
    required this.legendY,
    required this.statsY,
    required this.captionY,
    required this.overlayY,
    required this.overlayHeight,
    required this.overlayWidth,
  });
}

class _GeneratedMock {
  final _ConceptSpec concept;
  final _FormatSpec format;
  final String path;

  const _GeneratedMock({
    required this.concept,
    required this.format,
    required this.path,
  });
}

class _Projection {
  final double scale;
  final double offsetX;
  final double offsetY;
  final double contentLeft;
  final double contentTop;
  final double contentRight;
  final double contentBottom;

  const _Projection({
    required this.scale,
    required this.offsetX,
    required this.offsetY,
    required this.contentLeft,
    required this.contentTop,
    required this.contentRight,
    required this.contentBottom,
  });
}

class _RawBounds {
  final double minX;
  final double minY;
  final double maxX;
  final double maxY;

  const _RawBounds({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });
}
