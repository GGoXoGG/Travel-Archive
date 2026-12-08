/// Physical contract for adaptive Travel Book memory surfaces.
///
/// The preview is rendered on the same canonical 297x210 landscape canvas as
/// export and then scaled by the UI. Keeping these values here prevents preview,
/// PDF and pagination from slowly drifting into three subtly different books.
///
/// Compact/lightweight previews may intentionally use their own values; this
/// contract is for the canonical non-compact surface that must match export.
abstract final class TravelBookAdaptiveMemorySurfaceContract {
  /// Canonical physical page size for the 297x210 mm landscape book, expressed
  /// in PDF points. Preview is laid out on the same geometry and scaled by its
  /// host, so composition can reason about finite side-column widths without
  /// importing the PDF package.
  static const double pageWidth = 841.8897637795276;
  static const double pageHeight = 595.2755905511812;

  static const double pagePadding = 32.0;
  static const double chapterSpacing = 18.0;

  /// Non-compact single-photo `heroCaptionCompact` is a 6:4 row separated by
  /// a 12pt gap. The caption card then consumes 16pt padding on both sides.
  /// This is the actual maximum text width available to that metadata card.
  /// Keeping it here closes a subtle composition/render mismatch where the
  /// engine previously measured the wider open-story caption for a narrower
  /// compact side card.
  static const double heroCompactRowGap = 12.0;
  static const int heroCompactPhotoFlex = 6;
  static const int heroCompactCardFlex = 4;
  static const double heroCompactCardPadding = 16.0;

  static double get heroCompactCardColumnWidth {
    final innerPageWidth = pageWidth - (pagePadding * 2);
    final flexWidth = innerPageWidth - heroCompactRowGap;
    return flexWidth *
        (heroCompactCardFlex / (heroCompactPhotoFlex + heroCompactCardFlex));
  }

  static double get heroCompactTextWidth =>
      heroCompactCardColumnWidth - (heroCompactCardPadding * 2);

  /// Caption renderer constrains text against this base width before applying
  /// the presentation's maxTextWidthFactor.
  static const double captionTextBaseWidth = 500.0;
  static const double openStoryTextWidth = 675.0;

  /// Conservative cap used by composition for the open story caption. It
  /// preserves a photo-dominant page even when metadata is verbose.
  // Allows five canonical body lines while preserving approximately half of
  // the usable landscape page for the archival photograph. The former 238pt
  // budget was one line shorter than both active renderers and manufactured a
  // nearly empty continuation for otherwise ordinary paragraph-length notes.
  static const double openStoryMaxCaptionHeight = 262.0;

  /// Effective text width available to the adaptive grid footer after page,
  /// footer and grid insets. This is deliberately slightly conservative.
  static const double gridMeasureWidth = 700.0;
  static const double gridFooterMaxHeight = 225.0;
  static const double denseGridFooterMaxHeight = 205.0;

  static const double scaffoldFooterSpacing = 18.0;
  static const double scaffoldFooterHorizontalPadding = 18.0;
  static const double scaffoldFooterVerticalPadding = 16.0;
  static const double scaffoldLocationSpacing = 8.0;
  static const double scaffoldNarrativeSpacing = 12.0;
  static const double scaffoldMetadataTopSpacing = 10.0;

  static const double adaptiveGridBodySize = 12.5;
  static const double adaptiveGridBodyLineHeight = 1.28;

  /// Canonical body size for adaptive grid footers. Preview and PDF must call
  /// this same function; duplicating the density thresholds caused subtle
  /// WYSIWYG drift for dense footers.
  static double gridBodySizeForFooterDensity(double? footerDensity) {
    if (footerDensity == null) return 15.0;
    if (footerDensity <= 0.2) return 12.0;
    if (footerDensity <= 0.3) return adaptiveGridBodySize;
    if (footerDensity <= 0.4) return 13.0;
    return 14.0;
  }

  static const int countryMaxLines = 2;
  static const int captionMetaMaxLines = 2;
  static const int openStoryTitleMaxLines = 5;
  static const int gridTitleMaxLines = 3;
  static const int gridLocationMaxLines = 2;
  static const int footerChipMaxLines = 2;
  static const double footerChipMaxWidth = 180.0;
}

/// Shared physical geometry for the editorial story opener/continuation.
///
/// The current PDF story path rasterizes at 2100x1485 while the canonical
/// Flutter preview is rendered at the physical 297x210 PDF canvas and scaled by
/// its host. These ratios make both surfaces consume the same insets, photo gap
/// and text-only column width instead of maintaining visually-similar magic
/// numbers in three renderers plus pagination.
abstract final class TravelBookStorySurfaceContract {
  static const double rasterPageWidth = 2100.0;
  static const double rasterPageHeight = 1485.0;

  // Exact content bounds used by the 2100x1485 story raster:
  // left/right = 72 outer + 8 inner, top/bottom = 72 outer + 18 inner.
  static const double rasterHorizontalInset = 80.0;
  static const double rasterVerticalInset = 90.0;
  static const double rasterPhotoGap = 46.0;
  static const double textOnlyWidthFactor = 0.52;

  static double horizontalInsetForWidth(double pageWidth) =>
      pageWidth * (rasterHorizontalInset / rasterPageWidth);

  static double verticalInsetForHeight(double pageHeight) =>
      pageHeight * (rasterVerticalInset / rasterPageHeight);

  static double photoGapForWidth(double pageWidth) =>
      pageWidth * (rasterPhotoGap / rasterPageWidth);

  static double textOnlyWidthForWidth(double pageWidth) =>
      pageWidth * textOnlyWidthFactor;

  static double contentWidthForWidth(double pageWidth) =>
      pageWidth - (horizontalInsetForWidth(pageWidth) * 2);

  static double contentHeightForHeight(double pageHeight) =>
      pageHeight - (verticalInsetForHeight(pageHeight) * 2);
}
