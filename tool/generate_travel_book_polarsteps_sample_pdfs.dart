import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;
import 'package:travel_archive/core/database/daos/trip_dao.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_editor_state_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_composition_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_pdf_font_loader.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_render_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_step_enrichment_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_theme.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_types.dart';
import 'package:pdf/widgets.dart' as pw;

String? _sampleCountryIso2(String countryName) {
  return switch (countryName.trim().toLowerCase()) {
    'france' => 'FR',
    'italy' => 'IT',
    'spain' => 'ES',
    'turkey' => 'TR',
    'czech republic' => 'CZ',
    'greece' => 'GR',
    'japan' => 'JP',
    'netherlands' => 'NL',
    'portugal' => 'PT',
    'morocco' => 'MA',
    'germany' => 'DE',
    'austria' => 'AT',
    'hungary' => 'HU',
    'belgium' => 'BE',
    _ => null,
  };
}

Future<void> generatePolarstepsSamplePdfs({
  TravelBookStepEnrichmentService? enrichmentService,
  TravelBookThemeId baseThemeId = TravelBookThemeId.modernMagazine,
  String outputRoot = 'output/pdf/polarsteps_samples_v11',
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final outputDir = Directory(outputRoot);
  await outputDir.create(recursive: true);

  const packRoot = 'sample_data/memory_map_import_pack_city_breaks';
  final pack = await _PolarstepsPack.load(rootPath: packRoot);

  const editorStateService = TravelBookEditorStateService();
  const compositionService = TravelBookCompositionService();
  const renderService = TravelBookRenderService();
  const fontLoader = TravelBookPdfFontLoader();
  await renderService.prepareTypography();

  final samples = <_PolarstepsSampleConfig>[
    const _PolarstepsSampleConfig(
      fileName: 'polarsteps_short_story_ocean.pdf',
      tripTitle: 'Mediterranean Openings',
      subtitle: 'A compact story-led sample with narrative pages enabled.',
      author: 'Memory Map Studio',
      themeColorId: TravelBookThemeColorId.oceanBlue,
      coverBackgroundColorHex: '#FFFFFF',
      coverPhotoId: '02_rome_colosseum_morning-photo-2',
      showStepText: true,
      coverTitlePosition: TravelBookCoverTitlePosition.centerBottom,
      memoryIds: [
        '01_paris_eiffel_evening',
        '02_rome_colosseum_morning',
        '03_barcelona_park_guell',
      ],
      photoCountByMemory: {
        '01_paris_eiffel_evening': 1,
        '02_rome_colosseum_morning': 2,
        '03_barcelona_park_guell': 2,
      },
    ),
    const _PolarstepsSampleConfig(
      fileName: 'polarsteps_photo_heavy_forest.pdf',
      tripTitle: 'Blue Hour Atlas',
      subtitle: 'A more photo-heavy book with step text turned off.',
      author: 'Memory Map Studio',
      themeColorId: TravelBookThemeColorId.forestGreen,
      coverBackgroundColorHex: '#F5F1E8',
      coverPhotoId: '08_amsterdam_canal_blue_hour-photo-2',
      showStepText: false,
      coverTitlePosition: TravelBookCoverTitlePosition.leftBottom,
      memoryIds: [
        '04_istanbul_blue_mosque_dusk',
        '05_prague_charles_bridge_early_walk',
        '06_athens_acropolis_blue_hour',
        '08_amsterdam_canal_blue_hour',
      ],
      photoCountByMemory: {
        '04_istanbul_blue_mosque_dusk': 2,
        '05_prague_charles_bridge_early_walk': 2,
        '06_athens_acropolis_blue_hour': 2,
        '08_amsterdam_canal_blue_hour': 2,
      },
    ),
    const _PolarstepsSampleConfig(
      fileName: 'polarsteps_grand_route_sunrise.pdf',
      tripTitle: 'Eight Stops Across Europe',
      subtitle: 'Longer canonical sample spanning the full route.',
      author: 'Memory Map Studio',
      themeColorId: TravelBookThemeColorId.sunrisePink,
      coverBackgroundColorHex: '#E9EEF5',
      coverPhotoId: '06_athens_acropolis_blue_hour-photo-2',
      showStepText: true,
      coverTitlePosition: TravelBookCoverTitlePosition.centerCenter,
      memoryIds: [
        '01_paris_eiffel_evening',
        '02_rome_colosseum_morning',
        '03_barcelona_park_guell',
        '04_istanbul_blue_mosque_dusk',
        '05_prague_charles_bridge_early_walk',
        '06_athens_acropolis_blue_hour',
        '07_kyoto_fushimi_inari_morning',
        '08_amsterdam_canal_blue_hour',
      ],
      photoCountByMemory: {
        '01_paris_eiffel_evening': 2,
        '02_rome_colosseum_morning': 2,
        '03_barcelona_park_guell': 2,
        '04_istanbul_blue_mosque_dusk': 2,
        '05_prague_charles_bridge_early_walk': 2,
        '06_athens_acropolis_blue_hour': 2,
        '07_kyoto_fushimi_inari_morning': 2,
        '08_amsterdam_canal_blue_hour': 2,
      },
    ),
    const _PolarstepsSampleConfig(
      fileName: 'polarsteps_grand_route_volcanic.pdf',
      tripTitle: 'Midnight Route',
      subtitle: 'Darker cover treatment with the same print contract.',
      author: 'Memory Map Studio',
      themeColorId: TravelBookThemeColorId.volcanicBlack,
      coverBackgroundColorHex: '#1F2937',
      coverPhotoId: '05_prague_charles_bridge_early_walk-photo-1',
      showStepText: true,
      coverTitlePosition: TravelBookCoverTitlePosition.centerTop,
      memoryIds: [
        '01_paris_eiffel_evening',
        '03_barcelona_park_guell',
        '04_istanbul_blue_mosque_dusk',
        '05_prague_charles_bridge_early_walk',
        '07_kyoto_fushimi_inari_morning',
      ],
      photoCountByMemory: {
        '01_paris_eiffel_evening': 2,
        '03_barcelona_park_guell': 2,
        '04_istanbul_blue_mosque_dusk': 2,
        '05_prague_charles_bridge_early_walk': 2,
        '07_kyoto_fushimi_inari_morning': 2,
      },
    ),
  ];

  final manifest = <Map<String, Object?>>[];
  final report = <String>[
    '# Polarsteps Sample PDFs',
    '',
    'Generated on ${DateTime.now().toIso8601String()}',
    '',
  ];

  for (final sample in samples) {
    final scenario = pack.buildScenario(sample);
    final prefs = TravelBookGenerationPrefs(
      themeId: baseThemeId,
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      themeColorId: sample.themeColorId,
      coverPhotoId:
          sample.coverPhotoId ??
          scenario.photosByMemory[scenario.memories.first.id]?.first.id,
      coverBackgroundColorHex: sample.coverBackgroundColorHex,
      subtitle: sample.subtitle,
      showStepText: sample.showStepText,
      bookAuthor: sample.author,
      titlePagePhotoId:
          scenario.photosByMemory[scenario.memories.first.id]?.first.id,
      coverTitlePosition: sample.coverTitlePosition,
      localeTag: 'en',
    );

    var editorState = editorStateService.createInitialState(
      trip: scenario.trip,
      prefs: prefs,
      memories: scenario.memories,
      photosByMemory: scenario.photosByMemory,
      photoMetrics: scenario.photoMetrics,
    );

    editorState = editorState.copyWith(
      cover: editorState.cover.copyWith(
        title: sample.tripTitle,
        subtitle: sample.subtitle,
        backgroundColorHex: sample.coverBackgroundColorHex,
        titlePosition: sample.coverTitlePosition,
      ),
      titlePage: editorState.titlePage.copyWith(
        title: sample.tripTitle,
        author: sample.author,
        subtitle: sample.subtitle,
      ),
      settings: editorState.settings.copyWith(
        formatId: TravelBookFormatId.polarstepsLandscape297x210,
        themeColorId: sample.themeColorId,
        showStepText: sample.showStepText,
      ),
    );

    if (enrichmentService != null) {
      editorState = await enrichmentService.enrichState(
        state: editorState,
        memories: scenario.memories,
        localeTag: prefs.localeTag,
      );
    }

    final theme = resolveTravelBookThemePack(
      baseThemeId: baseThemeId,
      formatId: TravelBookFormatId.polarstepsLandscape297x210,
      themeColorId: sample.themeColorId,
    );
    final composition = compositionService.composeProduction(
      TravelBookCompositionRequest(
        trip: scenario.trip,
        localeTag: prefs.localeTag,
        editorState: editorState,
        theme: theme,
        memories: scenario.memories,
        photosByMemory: scenario.photosByMemory,
        photoMetrics: scenario.photoMetrics,
      ),
    );
    final pages = composition.pages;
    final pageSpecs = pages.map((page) => page.spec).toList(growable: false);
    final fontAssets = await fontLoader.loadForDocument(
      localeTag: prefs.localeTag,
      pages: pageSpecs,
    );
    final pdfBytes = await renderService.buildPdfBytes(
      pages: pageSpecs,
      theme: theme,
      localeTag: prefs.localeTag,
      fonts: TravelBookPdfFontBundle(
        base: pw.Font.ttf(ByteData.sublistView(fontAssets.baseFont)),
        bold: pw.Font.ttf(ByteData.sublistView(fontAssets.boldFont)),
        fallback: [
          for (final bytes in fontAssets.fallbackFonts)
            pw.Font.ttf(ByteData.sublistView(bytes)),
        ],
      ),
    );

    final outputFile = File('${outputDir.path}/${sample.fileName}');
    await outputFile.writeAsBytes(pdfBytes, flush: true);

    final narrativePages = pages
        .where(
          (page) => switch (page.spec.templateId) {
            TravelBookTemplateId.memoryNarrative ||
            TravelBookTemplateId.daySummaryCompact ||
            TravelBookTemplateId.memoryStoryOpener ||
            TravelBookTemplateId.memoryStoryContinuation => true,
            _ => false,
          },
        )
        .length;
    final photoPages = pages
        .where((page) => page.spec.pageKind == TravelBookPageKind.memory)
        .length;
    manifest.add({
      'fileName': sample.fileName,
      'tripTitle': sample.tripTitle,
      'themeColorId': sample.themeColorId.name,
      'coverBackgroundColorHex': sample.coverBackgroundColorHex,
      'coverPhotoId': prefs.coverPhotoId,
      'showStepText': sample.showStepText,
      'pageCount': pages.length,
      'memoryCount': scenario.memories.length,
      'photoCount': scenario.photoMetrics.length,
      'narrativePages': narrativePages,
      'photoPages': photoPages,
    });
    report
      ..add('## ${sample.fileName}')
      ..add('')
      ..add('- Title: ${sample.tripTitle}')
      ..add('- Theme color: ${sample.themeColorId.name}')
      ..add('- Cover background: ${sample.coverBackgroundColorHex}')
      ..add('- Cover photo: ${prefs.coverPhotoId}')
      ..add('- Show step text: ${sample.showStepText}')
      ..add('- Memories: ${scenario.memories.length}')
      ..add('- Photos: ${scenario.photoMetrics.length}')
      ..add('- Pages: ${pages.length}')
      ..add('- Narrative pages: $narrativePages')
      ..add('');
  }

  await File(
    '${outputDir.path}/manifest.json',
  ).writeAsString(const JsonEncoder.withIndent('  ').convert(manifest));
  await File('${outputDir.path}/report.md').writeAsString(report.join('\n'));
}

Future<void> main(List<String> args) {
  final themeId = args.isEmpty
      ? TravelBookThemeId.modernMagazine
      : TravelBookThemeId.values.byName(args.first);
  final outputRoot = args.length < 2
      ? 'output/pdf/polarsteps_samples_v11'
      : args[1];
  return generatePolarstepsSamplePdfs(
    enrichmentService: const TravelBookStepEnrichmentService(),
    baseThemeId: themeId,
    outputRoot: outputRoot,
  );
}

class _PolarstepsSampleConfig {
  final String fileName;
  final String tripTitle;
  final String subtitle;
  final String author;
  final TravelBookThemeColorId themeColorId;
  final String coverBackgroundColorHex;
  final String? coverPhotoId;
  final bool showStepText;
  final TravelBookCoverTitlePosition coverTitlePosition;
  final List<String> memoryIds;
  final Map<String, int> photoCountByMemory;

  const _PolarstepsSampleConfig({
    required this.fileName,
    required this.tripTitle,
    required this.subtitle,
    required this.author,
    required this.themeColorId,
    required this.coverBackgroundColorHex,
    this.coverPhotoId,
    required this.showStepText,
    required this.coverTitlePosition,
    required this.memoryIds,
    required this.photoCountByMemory,
  });
}

class _PolarstepsScenario {
  final TripSummary trip;
  final List<SourceMemory> memories;
  final Map<String, List<SourcePhoto>> photosByMemory;
  final Map<String, PhotoMetrics> photoMetrics;

  const _PolarstepsScenario({
    required this.trip,
    required this.memories,
    required this.photosByMemory,
    required this.photoMetrics,
  });
}

class _PolarstepsPack {
  final List<_PolarstepsMemoryRecord> memories;

  const _PolarstepsPack({required this.memories});

  static Future<_PolarstepsPack> load({required String rootPath}) async {
    final manifestFile = File('$rootPath/memory_manifest.json');
    final manifest =
        jsonDecode(await manifestFile.readAsString()) as List<dynamic>;
    final memories = <_PolarstepsMemoryRecord>[];
    for (final entry in manifest.cast<Map<String, dynamic>>()) {
      final imageFiles = (entry['image_files'] as List<dynamic>).cast<String>();
      final assets = <_PolarstepsPhotoAsset>[];
      for (final imageFile in imageFiles) {
        final imagePath = '$rootPath/images/${entry['memory_id']}/$imageFile';
        final bytes = await File(imagePath).readAsBytes();
        final decoded = img.decodeImage(bytes);
        if (decoded == null) {
          throw StateError('Could not decode sample image: $imagePath');
        }
        assets.add(
          _PolarstepsPhotoAsset(
            path: imagePath,
            width: decoded.width,
            height: decoded.height,
            dominantColorHex: _dominantColorHex(decoded),
          ),
        );
      }

      memories.add(
        _PolarstepsMemoryRecord(
          memoryId: entry['memory_id'] as String,
          country: entry['country'] as String,
          city: entry['city'] as String,
          placeName: entry['place_name'] as String,
          poiName: entry['poi_name'] as String?,
          latitude: (entry['latitude'] as num?)?.toDouble(),
          longitude: (entry['longitude'] as num?)?.toDouble(),
          dateTakenLocal: DateTime.parse(
            (entry['date_taken_local'] as String).replaceFirst(' ', 'T'),
          ),
          title: entry['title'] as String?,
          note: entry['note'] as String?,
          photos: assets,
        ),
      );
    }
    return _PolarstepsPack(memories: memories);
  }

  _PolarstepsScenario buildScenario(_PolarstepsSampleConfig sample) {
    final selected =
        memories
            .where((memory) => sample.memoryIds.contains(memory.memoryId))
            .toList(growable: false)
          ..sort((a, b) => a.dateTakenLocal.compareTo(b.dateTakenLocal));

    final sourceMemories = <SourceMemory>[];
    final photosByMemory = <String, List<SourcePhoto>>{};
    final photoMetrics = <String, PhotoMetrics>{};

    for (final memory in selected) {
      sourceMemories.add(
        SourceMemory(
          id: memory.memoryId,
          title: memory.title,
          note: memory.note,
          date: memory.dateTakenLocal,
          poiName: memory.poiName,
          poiLat: memory.latitude,
          poiLon: memory.longitude,
          placeId: memory.city.toLowerCase().replaceAll(' ', '_'),
          placeName: memory.placeName,
          countryId:
              _sampleCountryIso2(memory.country) ??
              memory.country.toLowerCase().replaceAll(' ', '_'),
          countryName: memory.country,
        ),
      );

      final takeCount = sample.photoCountByMemory[memory.memoryId] ?? 1;
      final photos = <SourcePhoto>[];
      for (
        var index = 0;
        index < takeCount && index < memory.photos.length;
        index++
      ) {
        final asset = memory.photos[index];
        final photoId = '${memory.memoryId}-photo-${index + 1}';
        photos.add(
          SourcePhoto(
            id: photoId,
            memoryId: memory.memoryId,
            localPath: asset.path,
            thumbnailPath: asset.path,
            createdAt: memory.dateTakenLocal.add(Duration(minutes: index * 9)),
          ),
        );
        photoMetrics[photoId] = PhotoMetrics(
          photoId: photoId,
          width: asset.width,
          height: asset.height,
          orientation: PhotoOrientation.fromDimensions(
            asset.width,
            asset.height,
          ),
          dominantColorHex: asset.dominantColorHex,
        );
      }
      photosByMemory[memory.memoryId] = photos;
    }

    final firstDate = sourceMemories.first.date;
    final lastDate = sourceMemories.last.date;
    return _PolarstepsScenario(
      trip: TripSummary(
        id: sample.fileName.replaceAll('.pdf', ''),
        title: sample.tripTitle,
        coverPhotoPath:
            photosByMemory[sourceMemories.first.id]?.first.localPath,
        createdAt: firstDate,
        startDate: firstDate,
        endDate: lastDate,
        memoryCount: sourceMemories.length,
        photoCount: photoMetrics.length,
        placeCount: sourceMemories
            .map((memory) => memory.placeId)
            .toSet()
            .length,
        lastMemoryAt: lastDate,
      ),
      memories: sourceMemories,
      photosByMemory: photosByMemory,
      photoMetrics: photoMetrics,
    );
  }
}

class _PolarstepsMemoryRecord {
  final String memoryId;
  final String country;
  final String city;
  final String placeName;
  final String? poiName;
  final double? latitude;
  final double? longitude;
  final DateTime dateTakenLocal;
  final String? title;
  final String? note;
  final List<_PolarstepsPhotoAsset> photos;

  const _PolarstepsMemoryRecord({
    required this.memoryId,
    required this.country,
    required this.city,
    required this.placeName,
    required this.poiName,
    required this.latitude,
    required this.longitude,
    required this.dateTakenLocal,
    required this.title,
    required this.note,
    required this.photos,
  });
}

class _PolarstepsPhotoAsset {
  final String path;
  final int width;
  final int height;
  final String dominantColorHex;

  const _PolarstepsPhotoAsset({
    required this.path,
    required this.width,
    required this.height,
    required this.dominantColorHex,
  });
}

String _dominantColorHex(img.Image image) {
  var red = 0.0;
  var green = 0.0;
  var blue = 0.0;
  var count = 0;
  final stepX = image.width > 48 ? (image.width / 24).floor() : 1;
  final stepY = image.height > 48 ? (image.height / 24).floor() : 1;
  for (var y = 0; y < image.height; y += stepY) {
    for (var x = 0; x < image.width; x += stepX) {
      final pixel = image.getPixel(x, y);
      red += pixel.r;
      green += pixel.g;
      blue += pixel.b;
      count += 1;
    }
  }
  if (count == 0) {
    return '#D9D4CC';
  }
  final r = (red / count).round().clamp(0, 255);
  final g = (green / count).round().clamp(0, 255);
  final b = (blue / count).round().clamp(0, 255);
  return '#'
          '${r.toRadixString(16).padLeft(2, '0')}'
          '${g.toRadixString(16).padLeft(2, '0')}'
          '${b.toRadixString(16).padLeft(2, '0')}'
      .toUpperCase();
}
