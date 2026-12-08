import 'dart:collection';
import 'dart:math' as math;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/travel_book_country_localization.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_text_localization.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_adaptive_memory_surface_contract.dart';
import 'travel_book_atlas_provider.dart';
import 'travel_book_color_utils.dart';
import 'travel_book_cover_layout_service.dart';
import 'travel_book_map_snapshot_service.dart';
import 'travel_book_narrative_typography.dart';
import 'travel_book_render_image_treatment_service.dart';
import 'travel_book_render_presentation_service.dart';
import 'travel_book_photo_stage_geometry_service.dart';
import 'travel_book_resolved_photo_layout_service.dart';
import 'travel_book_story_layout_geometry_service.dart';
import 'travel_book_weather_icon_painter.dart';
import 'travel_book_world_map_polygons.dart';
import 'rendering/travel_book_render_coordinator.dart';
import 'rendering/travel_book_render_contract.dart';
import 'rendering/travel_book_render_invariant_validator.dart';
import 'rendering/travel_book_page_resolver.dart';
import 'rendering/travel_book_pdf_asset_resolver.dart';
import 'rendering/travel_book_photo_resolver.dart';
import 'rendering/travel_book_template_registry.dart';

export 'rendering/travel_book_render_contract.dart'
    show TravelBookPdfFontBundle;
part 'rendering/travel_book_render_shared.dart';
part 'rendering/travel_book_pdf_renderer.dart';
part 'rendering/travel_book_atlas_renderer.dart';
part 'rendering/travel_book_preview_renderer.dart';
part 'rendering/travel_book_preview_cover.dart';
part 'rendering/travel_book_preview_summary_editorial.dart';
part 'travel_book_render_summary_painters.dart';

class TravelBookRenderService {
  static const closingEditorialDecorationAsset = _closingDecorationAsset;
  final TravelBookMapSnapshotService _mapSnapshotService;
  final TravelBookAtlasService _atlasService;
  static const _invariants = TravelBookRenderInvariantValidator();
  static const _templates = TravelBookTemplateRegistry.current;
  const TravelBookRenderService({
    TravelBookMapSnapshotService mapSnapshotService =
        const TravelBookMapSnapshotService(),
    TravelBookAtlasService atlasService = const TravelBookAtlasService(),
  }) : _mapSnapshotService = mapSnapshotService,
       _atlasService = atlasService;
  Future<void> prepareTypography() => _ensureSummaryRasterFontsLoaded();

  /// Warms the canonical story-page media cache before a composition change.
  /// The returned clone is disposed immediately; the bounded master remains
  /// available to the next preview surface.
  Future<void> warmPreviewPhoto(
    String path, {
    int photoDecodeWidth = 1440,
  }) async {
    final image = await _loadPreviewPhotoUiImage(
      path,
      targetWidth: photoDecodeWidth,
    );
    image?.dispose();
  }

  _TravelBookPreviewRenderer get _previewRenderer =>
      _TravelBookPreviewRenderer(atlasService: _atlasService);
  _TravelBookPdfRenderer get _pdfRenderer => _TravelBookPdfRenderer(
    mapSnapshotService: _mapSnapshotService,
    atlasService: _atlasService,
  );

  TravelBookRenderCoordinator get _coordinator {
    final previewRenderer = _previewRenderer;
    final pdfRenderer = _pdfRenderer;
    return TravelBookRenderCoordinator(
      preview:
          ({
            required spec,
            required theme,
            required compact,
            required localeTag,
          }) => previewRenderer.buildPreviewBody(
            spec: spec,
            theme: theme,
            compact: compact,
            localeTag: localeTag,
          ),
      pdf:
          ({
            required pages,
            required theme,
            required localeTag,
            required fonts,
            required pageFormat,
            required mapSnapshotBytesByPageIndex,
            required cancellationCheckpoint,
            required onPageProgress,
          }) => pdfRenderer.buildPdfBytes(
            pages: pages,
            theme: theme,
            localeTag: localeTag,
            fonts: fonts,
            pageFormat: pageFormat,
            mapSnapshotBytesByPageIndex: mapSnapshotBytesByPageIndex,
            cancellationCheckpoint: cancellationCheckpoint,
            onPageProgress: onPageProgress,
          ),
    );
  }

  Widget buildPreviewBody({
    required TravelBookPageSpec spec,
    required TravelBookThemePack theme,
    bool compact = false,
    String? localeTag,
    int photoDecodeWidth = 1440,
  }) {
    _templates.validate(spec.templateId);
    _invariants.validate(spec, localeTag: localeTag, surface: 'preview');
    return _TravelBookPreviewMediaScope(
      photoDecodeWidth: photoDecodeWidth.clamp(1, 4096),
      child: _coordinator.buildPreview(
        spec: spec,
        theme: theme,
        compact: compact,
        localeTag: localeTag,
      ),
    );
  }

  Future<Uint8List> buildPdfBytes({
    required List<TravelBookPageSpec> pages,
    required TravelBookThemePack theme,
    required String localeTag,
    TravelBookPdfFontBundle? fonts,
    PdfPageFormat? pageFormat,
    List<Uint8List?>? mapSnapshotBytesByPageIndex,
    void Function()? cancellationCheckpoint,
    void Function(int completed, int total)? onPageProgress,
  }) {
    cancellationCheckpoint?.call();
    for (var index = 0; index < pages.length; index++) {
      final page = pages[index];
      _templates.validate(page.templateId);
      _invariants.validate(
        page,
        localeTag: localeTag,
        surface: 'pdf_page_$index',
      );
    }
    return _coordinator.buildPdf(
      pages: pages,
      theme: theme,
      localeTag: localeTag,
      fonts: fonts,
      pageFormat: pageFormat,
      mapSnapshotBytesByPageIndex: mapSnapshotBytesByPageIndex,
      cancellationCheckpoint: cancellationCheckpoint,
      onPageProgress: onPageProgress,
    );
  }
}
