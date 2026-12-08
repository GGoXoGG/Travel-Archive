import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';

import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_theme.dart';
import 'travel_book_render_contract.dart';

/// Stateless orchestration boundary shared by the backward-compatible facade.
/// It deliberately owns no image, font, or template state: those remain with
/// their specialized render implementations as they are extracted.
class TravelBookRenderCoordinator {
  final Widget Function({
    required TravelBookPageSpec spec,
    required TravelBookThemePack theme,
    required bool compact,
    required String? localeTag,
  })
  _preview;
  final Future<Uint8List> Function({
    required List<TravelBookPageSpec> pages,
    required TravelBookThemePack theme,
    required String localeTag,
    required TravelBookPdfFontBundle? fonts,
    required PdfPageFormat? pageFormat,
    required List<Uint8List?>? mapSnapshotBytesByPageIndex,
    required void Function()? cancellationCheckpoint,
    required void Function(int completed, int total)? onPageProgress,
  })
  _pdf;

  const TravelBookRenderCoordinator({
    required Widget Function({
      required TravelBookPageSpec spec,
      required TravelBookThemePack theme,
      required bool compact,
      required String? localeTag,
    })
    preview,
    required Future<Uint8List> Function({
      required List<TravelBookPageSpec> pages,
      required TravelBookThemePack theme,
      required String localeTag,
      required TravelBookPdfFontBundle? fonts,
      required PdfPageFormat? pageFormat,
      required List<Uint8List?>? mapSnapshotBytesByPageIndex,
      required void Function()? cancellationCheckpoint,
      required void Function(int completed, int total)? onPageProgress,
    })
    pdf,
  }) : _preview = preview,
       _pdf = pdf;

  Widget buildPreview({
    required TravelBookPageSpec spec,
    required TravelBookThemePack theme,
    required bool compact,
    String? localeTag,
  }) => _preview(
    spec: spec,
    theme: theme,
    compact: compact,
    localeTag: localeTag,
  );

  Future<Uint8List> buildPdf({
    required List<TravelBookPageSpec> pages,
    required TravelBookThemePack theme,
    required String localeTag,
    required TravelBookPdfFontBundle? fonts,
    required PdfPageFormat? pageFormat,
    required List<Uint8List?>? mapSnapshotBytesByPageIndex,
    void Function()? cancellationCheckpoint,
    void Function(int completed, int total)? onPageProgress,
  }) => _pdf(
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
