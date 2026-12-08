import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_surface_contract.dart';

/// Source-contract tests for the canonical adaptive memory surface.
///
/// These assertions deliberately guard against a class of regressions that is
/// hard to catch with ordinary widget snapshots: composition may correctly
/// prove that semantic metadata fits, while a later preview/PDF renderer adds
/// an independent maxLines/ellipsis clamp and silently discards it. The final
/// book must render the exact composition contract in both backends.
void main() {
  const applicationPath = 'lib/features/travel_book_v2/application';
  const previewPath =
      'lib/features/travel_book_v2/application/rendering/travel_book_preview_renderer.dart';
  const pdfPath =
      'lib/features/travel_book_v2/application/rendering/travel_book_pdf_renderer.dart';

  late String preview;
  late String pdf;

  setUpAll(() {
    preview = File(previewPath).readAsStringSync();
    pdf = File(pdfPath).readAsStringSync();
  });

  test('preview and PDF use the same canonical chapter/footer spacing', () {
    expect(
      preview,
      contains('TravelBookAdaptiveMemorySurfaceContract.chapterSpacing'),
    );
    expect(
      pdf,
      contains('TravelBookAdaptiveMemorySurfaceContract.chapterSpacing'),
    );
    expect(preview, contains('runSpacing: compact ? 5 : 6'));
    expect(pdf, contains('runSpacing: 6'));
  });

  test(
    'story surface geometry scales identically across raster and preview',
    () {
      expect(
        TravelBookStorySurfaceContract.horizontalInsetForWidth(
          TravelBookStorySurfaceContract.rasterPageWidth,
        ),
        closeTo(TravelBookStorySurfaceContract.rasterHorizontalInset, 1e-9),
      );
      expect(
        TravelBookStorySurfaceContract.verticalInsetForHeight(
          TravelBookStorySurfaceContract.rasterPageHeight,
        ),
        closeTo(TravelBookStorySurfaceContract.rasterVerticalInset, 1e-9),
      );
      expect(
        TravelBookStorySurfaceContract.photoGapForWidth(
          TravelBookStorySurfaceContract.rasterPageWidth,
        ),
        closeTo(TravelBookStorySurfaceContract.rasterPhotoGap, 1e-9),
      );
      expect(
        TravelBookStorySurfaceContract.contentWidthForWidth(
          TravelBookStorySurfaceContract.rasterPageWidth,
        ),
        1940.0,
      );
      expect(
        TravelBookStorySurfaceContract.contentHeightForHeight(
          TravelBookStorySurfaceContract.rasterPageHeight,
        ),
        1305.0,
      );
    },
  );

  test(
    'compact preview and canonical story painter share geometry while PDF forbids an approximate fallback',
    () {
      final previewOpener = _between(
        preview,
        'class _PreviewMemoryStoryOpenerTemplate',
        'class _PreviewMemoryStoryContinuationTemplate',
      );
      final pdfOpener = _between(
        pdf,
        'Future<pw.Widget> _buildPdfMemoryStoryOpenerTemplate',
        'Future<pw.Widget> _buildPdfMemoryStoryContinuationTemplate',
      );
      final storyPainter = _between(
        preview,
        'class _StoryEditorialPainter',
        'class _GalleryEditorialPainter',
      );

      for (final source in <String>[previewOpener, storyPainter]) {
        expect(
          source,
          contains('TravelBookStorySurfaceContract.horizontalInsetForWidth'),
        );
        expect(
          source,
          contains('TravelBookStorySurfaceContract.verticalInsetForHeight'),
        );
        expect(
          source,
          contains('TravelBookStorySurfaceContract.photoGapForWidth'),
        );
      }
      expect(pdfOpener, contains('_renderStoryEditorialPageImage('));
      expect(pdfOpener, isNot(contains('_pdfStoryTextColumn(')));
      expect(pdfOpener, isNot(contains('_pdfPhotoFrame(')));
    },
  );

  test(
    'non-compact preview and PDF render the exact same story painter surface',
    () {
      final opener = _between(
        preview,
        'class _PreviewMemoryStoryOpenerTemplate',
        'class _PreviewMemoryStoryContinuationTemplate',
      );
      final continuation = _between(
        preview,
        'class _PreviewMemoryStoryContinuationTemplate',
        'class _PreviewStoryEditorialCanvas',
      );
      final canvas = _between(
        preview,
        'class _PreviewStoryEditorialCanvas',
        'class _PreviewMemoryGalleryTemplate',
      );
      final raster = _between(
        pdf,
        'Future<_PdfRasterTextLayer> _renderStoryEditorialPageImage',
        'Future<pw.MemoryImage?> _renderGalleryEditorialPageImage',
      );

      expect(opener, contains('if (!compact)'));
      expect(opener, contains('_PreviewStoryEditorialCanvas('));
      expect(continuation, contains('if (!compact)'));
      expect(continuation, contains('_PreviewStoryEditorialCanvas('));
      expect(canvas, contains('_StoryEditorialPainter('));
      expect(
        canvas,
        contains('TravelBookStorySurfaceContract.rasterPageWidth'),
      );
      expect(
        canvas,
        contains('TravelBookStorySurfaceContract.rasterPageHeight'),
      );
      expect(raster, contains('_StoryEditorialPainter('));
      expect(raster, contains('paintTypography: false'));
      expect(raster, contains('textRuns: textRuns'));
      expect(
        raster,
        contains('TravelBookStorySurfaceContract.rasterPageWidth'),
      );
      expect(
        raster,
        contains('TravelBookStorySurfaceContract.rasterPageHeight'),
      );
    },
  );

  test('story preview owns and disposes decoded raster resources', () {
    final canvas = _between(
      preview,
      'class _PreviewStoryEditorialCanvas',
      'class _PreviewMemoryGalleryTemplate',
    );
    expect(canvas, contains('_loadGeneration'));
    expect(canvas, contains('nextImage?.dispose()'));
    expect(canvas, contains('previous.dispose()'));
    expect(canvas, contains('_photoImage?.dispose()'));
  });

  test('story painter never uses semantic ellipsis for approved metadata', () {
    final storyPainter = _between(
      preview,
      'class _StoryEditorialPainter',
      'class _GalleryEditorialPainter',
    );
    expect(storyPainter, isNot(contains("ellipsis: '…'")));
    expect(
      storyPainter,
      contains(
        'Adaptive story metadata exceeded its composition-approved rectangle:',
      ),
    );
  });

  test(
    'story raster gives title and location measured height instead of legacy fixed strips',
    () {
      final storyPainter = _between(
        preview,
        'class _StoryEditorialPainter',
        'class _GalleryEditorialPainter',
      );

      expect(storyPainter, isNot(contains('continuation ? 180 : 150')));
      expect(storyPainter, isNot(contains('textRect.width, 54')));
      expect(
        storyPainter,
        contains('math.max(0.0, textRect.bottom - cursorY)'),
      );
      expect(
        storyPainter,
        contains(
          'Adaptive story metadata consumed the composition-approved narrative area',
        ),
      );
      expect(
        storyPainter,
        contains(
          'Adaptive story text exceeded its composition-approved rectangle',
        ),
      );
    },
  );

  test(
    'preview and canonical PDF raster painter consume persisted metadata scale',
    () {
      final previewStory = _between(
        preview,
        'class _PreviewStoryTextColumn',
        'class _PreviewMemoryFullBleedTemplate',
      );
      final storyPainter = _between(
        preview,
        'class _StoryEditorialPainter',
        'class _GalleryEditorialPainter',
      );

      for (final source in <String>[previewStory, storyPainter]) {
        expect(source, contains('memoryMetadataScale'));
        expect(source, contains('metadataScale'));
      }
      expect(previewStory, contains('* metadataScale'));
      expect(storyPainter, contains('scale: metadataScale'));
    },
  );

  test(
    'preview and canonical PDF raster renderer honor metadata visibility policy',
    () {
      final previewStory = _between(
        preview,
        'class _PreviewStoryTextColumn',
        'class _PreviewMemoryFullBleedTemplate',
      );
      final storyPainter = _between(
        preview,
        'class _StoryEditorialPainter',
        'class _GalleryEditorialPainter',
      );

      for (final source in <String>[previewStory, storyPainter]) {
        expect(source, contains('showMemoryMetadata'));
        expect(source, contains('showMetadata'));
      }
    },
  );

  test(
    'canonical trip-day chip is width-bounded but not one-line truncated',
    () {
      final previewFooter = _between(
        preview,
        'class _PreviewAdaptiveMemoryMetaFooter',
        'class _PreviewCaptionCard',
      );
      final pdfFooter = _between(
        pdf,
        'pw.Widget _pdfAdaptiveMemoryMetaFooter',
        'Future<pw.MemoryImage?> _loadPdfImage',
      );

      expect(previewFooter, contains('footerChipMaxWidth'));
      expect(previewFooter, contains('footerChipMaxLines'));
      expect(previewFooter, contains('softWrap: !compact'));
      expect(pdfFooter, contains('footerChipMaxWidth'));
      expect(pdfFooter, isNot(contains('maxLines: 1')));
    },
  );

  test('canonical adaptive memory metadata has no semantic ellipsis clamp', () {
    final previewScaffold = _between(
      preview,
      'class _PreviewMemoryScaffold',
      'class _PreviewAdaptiveMemoryMetaFooter',
    );
    final previewCaption = _between(
      preview,
      'class _PreviewCaptionCard',
      'class _PreviewChapterHeader',
    );
    final pdfScaffold = _between(
      pdf,
      'Future<pw.Widget> _buildPdfMemoryScaffold',
      'pw.Widget _pdfAdaptiveMemoryMetaFooter',
    );
    final pdfCaption = _between(
      pdf,
      'pw.Widget _pdfCaptionCard',
      'pw.Widget _pdfAccentRule',
    );

    expect(previewScaffold, isNot(contains('TextOverflow.ellipsis')));
    expect(previewScaffold, isNot(contains('TextOverflow.fade')));
    expect(previewCaption, isNot(contains('TextOverflow.ellipsis')));
    expect(previewCaption, isNot(contains('TextOverflow.fade')));

    // PDF canonical fields are not independently max-line clamped. The
    // composition/narrative contract is the only authority on fit.
    expect(pdfScaffold, isNot(contains('gridTitleMaxLines')));
    expect(pdfScaffold, isNot(contains('gridLocationMaxLines')));
    expect(pdfCaption, isNot(contains('openStoryTitleMaxLines')));
    expect(pdfCaption, isNot(contains('captionMetaMaxLines')));
  });

  test('shared grid body size covers every density band deterministically', () {
    expect(
      TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(
        null,
      ),
      15.0,
    );
    expect(
      TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(0.2),
      12.0,
    );
    expect(
      TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(0.3),
      12.5,
    );
    expect(
      TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(0.4),
      13.0,
    );
    expect(
      TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity(0.8),
      14.0,
    );
  });

  test('canonical grid typography is resolved by one shared contract', () {
    final previewScaffold = _between(
      preview,
      'class _PreviewMemoryScaffold',
      'class _PreviewAdaptiveMemoryMetaFooter',
    );
    final pdfScaffold = _between(
      pdf,
      'Future<pw.Widget> _buildPdfMemoryScaffold',
      'pw.Widget _pdfAdaptiveMemoryMetaFooter',
    );

    expect(
      previewScaffold,
      contains(
        'TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity',
      ),
    );
    expect(
      pdfScaffold,
      contains(
        'TravelBookAdaptiveMemorySurfaceContract.gridBodySizeForFooterDensity',
      ),
    );
    expect(pdf, isNot(contains('double _gridBodySize(')));
  });

  test('canonical caption metrics match between preview and PDF', () {
    final previewCaption = _between(
      preview,
      'class _PreviewCaptionCard',
      'class _PreviewChapterHeader',
    );
    final pdfCaption = _between(
      pdf,
      'pw.Widget _pdfCaptionCard',
      'pw.Widget _pdfAccentRule',
    );

    expect(previewCaption, contains('width: 14'));
    expect(previewCaption, contains('height: compact ? 9 : 8'));
    expect(previewCaption, contains('letterSpacing: 0.4'));
    expect(pdfCaption, contains('width: 14'));
    expect(pdfCaption, contains('height: 8'));
    expect(pdfCaption, contains('letterSpacing: 0.4'));
    expect(pdfCaption, contains('? 1.22'));
  });

  test('single-photo compact side-card geometry has one canonical owner', () {
    final previewHero = _between(
      preview,
      'class _PreviewMemoryHeroCaptionTemplate',
      'class _PreviewMemoryDuoTemplate',
    );
    final pdfHero = _between(
      pdf,
      'Future<pw.Widget> _buildPdfMemoryHeroCaptionTemplate',
      'Future<pw.Widget> _buildPdfMemoryDuoTemplate',
    );

    for (final source in <String>[previewHero, pdfHero]) {
      expect(source, contains('heroCompactPhotoFlex'));
      expect(source, contains('heroCompactCardFlex'));
      expect(source, contains('heroCompactRowGap'));
    }

    expect(
      TravelBookAdaptiveMemorySurfaceContract.heroCompactTextWidth,
      closeTo(274.35590551181106, 0.000001),
    );
  });

  test('finished PDF has no exporter page-number overlay', () {
    final buildMethod = _between(
      pdf,
      'Future<Uint8List> buildPdfBytes',
      'Future<pw.Widget> _buildPdfPage',
    );
    expect(buildMethod, isNot(contains('context.pageNumber')));
    expect(buildMethod, isNot(contains('context.pagesCount')));
    expect(buildMethod, isNot(contains("' / '")));
  });

  test(
    'adaptive rendering fails closed when the persisted book locale is missing',
    () {
      final invariant = File(
        '$applicationPath/rendering/travel_book_render_invariant_validator.dart',
      ).readAsStringSync();

      expect(invariant, contains('adaptive_memory_locale_missing'));
      expect(
        invariant,
        isNot(
          contains(
            "localeTag: normalizedLocale == null || normalizedLocale.isEmpty",
          ),
        ),
      );
    },
  );

  test(
    'solver/editor and renderer quality gates share the same physical stage fit',
    () {
      final solver = File(
        '$applicationPath/travel_book_memory_layout_solver.dart',
      ).readAsStringSync();
      final decision = File(
        '$applicationPath/travel_book_memory_layout_decision_service.dart',
      ).readAsStringSync();

      expect(solver, contains('TravelBookPhotoStageGeometryService().fit('));
      expect(decision, contains('TravelBookPhotoStageGeometryService().fit('));
      expect(solver, isNot(contains('stageAspectRatio >= frameAspectRatio')));
      expect(
        decision,
        isNot(contains('targetStageHeightPx > targetFrameHeightPx')),
      );
    },
  );

  test(
    'preview and PDF share the canonical photo-stage aspect-fit service',
    () {
      expect(preview, contains('TravelBookPhotoStageGeometryService().fit('));
      expect(pdf, contains('TravelBookPhotoStageGeometryService().fit('));
      expect(preview, isNot(contains('Size _fitStageSize(')));
      expect(pdf, isNot(contains('_fitPdfPhotoStage(')));
    },
  );

  test(
    'PDF export appends pages as they are built instead of retaining all widgets',
    () {
      final buildMethod = _between(
        pdf,
        'Future<Uint8List> buildPdfBytes',
        'Future<pw.Widget> _buildPdfPage',
      );
      expect(
        buildMethod,
        contains('for (var index = 0; index < pages.length; index++)'),
      );
      expect(buildMethod, contains('pdf.addPage('));
      expect(buildMethod, isNot(contains('final widgets = <pw.Widget>[]')));
    },
  );
  test(
    'canonical story preview stays thumbnail-first and fails closed on media races',
    () {
      final canvas = _between(
        preview,
        'class _PreviewStoryEditorialCanvas',
        'class _PreviewMemoryGalleryTemplate',
      );

      expect(canvas, contains('_resolvePreviewPhotoPath(photo)'));
      expect(canvas, isNot(contains('_resolveExportPhotoPath(photo)')));
      expect(canvas, contains('_assetLoadFailed'));
      expect(
        canvas,
        contains(
          'Adaptive memory media became unavailable before canonical preview render',
        ),
      );
    },
  );

  test(
    'canonical adaptive photo stage stays preview-first and never paints a ghost placeholder',
    () {
      final adaptiveStage = _between(
        preview,
        'class _PreviewAdaptivePhotoStage',
        'class _PreviewMemoryScaffold',
      );
      final photoBlock = _between(
        preview,
        'class _PreviewPhotoBlock',
        'class _PreviewIntroWelcomeTemplate',
      );

      expect(adaptiveStage, isNot(contains('useExportSource: true')));
      expect(adaptiveStage, contains('requireResolvedMedia: true'));
      expect(photoBlock, contains('_resolvePreviewPhotoPath(photo!)'));
      expect(photoBlock, isNot(contains('_resolveExportPhotoPath(photo!)')));
      expect(photoBlock, contains('!File(path).existsSync()'));
      expect(
        photoBlock,
        contains(
          'Adaptive memory media became unavailable before canonical preview photo-stage render',
        ),
      );
      expect(
        photoBlock,
        contains(
          'Adaptive memory media became unreadable during canonical preview photo-stage render',
        ),
      );
    },
  );

  test(
    'PDF adaptive memory render fails closed if preflighted media disappears',
    () {
      final storyRaster = _between(
        pdf,
        'Future<_PdfRasterTextLayer> _renderStoryEditorialPageImage',
        'Future<pw.MemoryImage?> _renderGalleryEditorialPageImage',
      );
      final adaptiveStage = _between(
        pdf,
        'pw.Widget _buildPdfAdaptivePhotoStage',
        'Future<pw.Widget> _buildPdfMemoryScaffold',
      );

      expect(
        storyRaster,
        contains(
          'Adaptive memory media became unavailable before PDF story render',
        ),
      );
      expect(adaptiveStage, contains('images.length != photos.length'));
      expect(adaptiveStage, contains('images.any((image) => image == null)'));
      expect(
        adaptiveStage,
        contains(
          'Adaptive memory media became unavailable before PDF photo-stage render',
        ),
      );
    },
  );
}

String _between(String source, String start, String end) {
  final startIndex = source.indexOf(start);
  expect(startIndex, isNonNegative, reason: 'Missing start marker: $start');
  final searchStart = startIndex + start.length;
  final endIndex = source.indexOf(end, searchStart);
  expect(endIndex, isNonNegative, reason: 'Missing end marker: $end');
  return source.substring(startIndex, endIndex);
}
