import 'dart:math' as math;
import 'package:flutter/painting.dart';

import '../domain/travel_book_text_localization.dart';
import 'travel_book_adaptive_memory_surface_contract.dart';
import 'travel_book_narrative_typography.dart';
import 'travel_book_story_layout_geometry_service.dart';

/// Text-bearing layout slots supported by the current Travel Book renderers.
enum TravelBookNarrativeSlot {
  storyWithPhoto,
  storyTextOnly,
  heroCaptionStory,
  heroCaptionCompactMetadata,
  duoCaption,
  trioCaption,
  quadCaption,
  denseGridMetadata,
  continuation,
}

enum TravelBookNarrativeDensity { none, short, medium, long }

/// Metadata that consumes vertical room on a story surface.
///
/// The adaptive composer supplies this so pagination is based on the same title
/// and location content that the renderer will paint, rather than on a fixed
/// character/line guess. Keeping this object renderer-agnostic also makes it
/// reusable by preview/PDF parity tests.
class TravelBookNarrativeContext {
  final String title;
  final String? locationLabel;
  final String? dateLabel;

  /// Actual localized/display country label rendered above the memory title.
  /// Keeping the string (not only a boolean) lets composition prove that the
  /// label fits instead of reserving a guessed one-line height and letting the
  /// renderer ellipsize long locales.
  final String? countryLabel;

  /// Legacy presence hint for callers/tests that do not yet carry the label.
  /// Production adaptive composition supplies [countryLabel].
  final bool hasCountryLabel;

  /// Whether the renderer can append badges such as weather, rating or trip
  /// day below the main narrative metadata. These badges consume real vertical
  /// room and therefore belong in composition feasibility, not only rendering.
  final bool hasSupplementalMetadata;

  /// Exact renderable supplemental values. These let composition validate the
  /// physical footer instead of reserving a guessed generic row. The boolean
  /// above remains as a backward-compatible conservative hint for old callers.
  final String? tripDayLabel;
  final String? temperatureLabel;
  final String? weatherIconKey;
  final int? rating;
  final double? photoAspectRatio;

  const TravelBookNarrativeContext({
    required this.title,
    this.locationLabel,
    this.dateLabel,
    this.countryLabel,
    this.hasCountryLabel = false,
    this.hasSupplementalMetadata = false,
    this.tripDayLabel,
    this.temperatureLabel,
    this.weatherIconKey,
    this.rating,
    this.photoAspectRatio,
  });

  static const empty = TravelBookNarrativeContext(title: '');

  bool get showsCountryLabel =>
      (countryLabel?.trim().isNotEmpty ?? false) || hasCountryLabel;

  TravelBookNarrativeContext withPhotoAspectRatio(double? value) =>
      TravelBookNarrativeContext(
        title: title,
        locationLabel: locationLabel,
        dateLabel: dateLabel,
        countryLabel: countryLabel,
        hasCountryLabel: hasCountryLabel,
        hasSupplementalMetadata: hasSupplementalMetadata,
        tripDayLabel: tripDayLabel,
        temperatureLabel: temperatureLabel,
        weatherIconKey: weatherIconKey,
        rating: rating,
        photoAspectRatio: value,
      );
}

class TravelBookNarrativePlan {
  final String firstChunk;
  final List<String> continuationChunks;

  const TravelBookNarrativePlan({
    required this.firstChunk,
    required this.continuationChunks,
  });

  bool get hasText => firstChunk.isNotEmpty || continuationChunks.isNotEmpty;
}

/// Conservative text measurement shared by adaptive composition decisions.
///
/// Story budgets mirror the 2100×1485 editorial raster geometry used by the
/// current export path. Title/location height is measured for each memory, so a
/// long heading cannot silently steal note space and cause the renderer's clip
/// rect to discard prose. Caption budgets use the narrower Flutter preview
/// width, making them safe for both preview and PDF.
///
/// Natural paragraph/sentence/word boundaries are preferred. No raw character
/// count participates in the decision.
class TravelBookNarrativeLayoutService {
  /// Readability bounds for the only engine-authorized semantic metadata
  /// scaling path. Renderers must consume the persisted value and must never
  /// invent a smaller emergency font size.
  static const double minimumStoryMetadataScale = 0.66;
  static const double maximumStoryMetadataScale = 1.0;

  const TravelBookNarrativeLayoutService();

  TravelBookNarrativeDensity classify(
    String? rawText, {
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
  }) {
    final text = _normalize(rawText);
    if (text.isEmpty) return TravelBookNarrativeDensity.none;
    final lines = _lineCount(
      text,
      slot: TravelBookNarrativeSlot.storyWithPhoto,
      localeTag: localeTag,
      context: context,
    );
    if (lines <= 4) return TravelBookNarrativeDensity.short;
    if (lines <= 10) return TravelBookNarrativeDensity.medium;
    return TravelBookNarrativeDensity.long;
  }

  /// Whether the non-body content of a narrative surface can be rendered
  /// without clipping or ellipsis.
  ///
  /// This check intentionally exists separately from [fits]. A memory with no
  /// note still has a title/location/country/date surface, and the old engine
  /// could therefore accept an empty body while silently truncating metadata.
  bool metadataFits({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) {
    return _budget(
      slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    ).metadataFits;
  }

  /// Resolves the largest bounded typography scale that can render every
  /// semantic metadata field on a story surface without clipping or ellipsis.
  ///
  /// This is an engine decision, not a renderer emergency. The chosen value is
  /// persisted in [MemorySurfacePolicyBlock] by composition and consumed by
  /// preview/PDF verbatim. Keeping a readable lower bound avoids the classic
  /// shrink-to-nothing failure mode for pathological user-entered metadata.
  double? resolveStoryMetadataScale({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    bool requireBodyCapacity = false,
  }) {
    if (slot != TravelBookNarrativeSlot.storyTextOnly &&
        slot != TravelBookNarrativeSlot.storyWithPhoto &&
        slot != TravelBookNarrativeSlot.continuation) {
      return metadataFits(slot: slot, localeTag: localeTag, context: context)
          ? 1.0
          : null;
    }
    const candidates = <double>[
      maximumStoryMetadataScale,
      0.94,
      0.88,
      0.82,
      0.76,
      0.70,
      minimumStoryMetadataScale,
    ];
    for (final scale in candidates) {
      final metadataFitsAtScale = metadataFits(
        slot: slot,
        localeTag: localeTag,
        context: context,
        metadataScale: scale,
      );
      if (!metadataFitsAtScale) continue;
      if (requireBodyCapacity &&
          !hasBodyCapacity(
            slot: slot,
            localeTag: localeTag,
            context: context,
            metadataScale: scale,
          )) {
        continue;
      }
      return scale;
    }
    return null;
  }

  /// Whether this surface has room for at least one line of narrative after
  /// all non-body metadata has been laid out.
  bool hasBodyCapacity({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) {
    final budget = _budget(
      slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    return budget.metadataFits && budget.maxLines > 0 && budget.maxHeight > 0;
  }

  /// Returns the actual rendered line count for editorial widow/orphan
  /// decisions. Callers must use this instead of character thresholds because
  /// locale, glyph width and the selected surface all affect line breaking.
  int measuredLineCount(
    String? rawText, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) {
    final text = _normalize(rawText);
    if (text.isEmpty) return 0;
    final budget = _budget(
      slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    return _measureLines(
      text,
      maxWidth: budget.maxWidth,
      style: budget.textStyle,
      localeTag: localeTag,
    );
  }

  int measuredLineCapacity({
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) {
    return _budget(
      slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    ).maxLines;
  }

  TravelBookNarrativePlan paginate(
    String? rawText, {
    required TravelBookNarrativeSlot firstSlot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
    double? continuationMetadataScale,
  }) {
    var remaining = _normalize(rawText);
    if (remaining.isEmpty) {
      return const TravelBookNarrativePlan(
        firstChunk: '',
        continuationChunks: <String>[],
      );
    }

    final first = _takeFittingPrefix(
      remaining,
      slot: firstSlot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    remaining = _removePrefix(remaining, first);
    final continuation = <String>[];
    while (remaining.isNotEmpty) {
      final chunk = _takeFittingPrefix(
        remaining,
        slot: TravelBookNarrativeSlot.continuation,
        localeTag: localeTag,
        context: context,
        metadataScale: continuationMetadataScale ?? metadataScale,
      );
      if (chunk.isEmpty) {
        // Never manufacture an overflowing continuation just to make progress.
        // If even one rune cannot fit the proven continuation surface, the
        // layout/font contract is inconsistent and must fail before a page is
        // persisted or rendered. Silent clipping would lose authored prose.
        throw StateError(
          'Travel Book narrative cannot fit any continuation text without clipping.',
        );
      }
      continuation.add(chunk);
      remaining = _removePrefix(remaining, chunk);
    }

    return TravelBookNarrativePlan(
      firstChunk: first,
      continuationChunks: List<String>.unmodifiable(continuation),
    );
  }

  bool fits(
    String? rawText, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    TravelBookNarrativeContext context = TravelBookNarrativeContext.empty,
    double metadataScale = 1.0,
  }) {
    final budget = _budget(
      slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
    if (!budget.metadataFits) return false;
    final text = _normalize(rawText);
    if (text.isEmpty) return true;
    if (budget.maxLines <= 0 || budget.maxHeight <= 0) return false;
    final painter = _layout(text, budget: budget, localeTag: localeTag);
    return painter.computeLineMetrics().length <= budget.maxLines &&
        painter.height <= budget.maxHeight + 0.5;
  }

  String _takeFittingPrefix(
    String text, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
    double metadataScale = 1.0,
  }) {
    if (fits(
      text,
      slot: slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    )) {
      return text;
    }

    final breaks = _candidateBreaks(text);
    var low = 0;
    var high = breaks.length - 1;
    var bestEnd = 0;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final end = breaks[mid];
      final candidate = text.substring(0, end).trimRight();
      if (candidate.isNotEmpty &&
          fits(
            candidate,
            slot: slot,
            localeTag: localeTag,
            context: context,
            metadataScale: metadataScale,
          )) {
        bestEnd = end;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    if (bestEnd > 0) {
      final naturalEnd = _preferNaturalBreak(text, bestEnd);
      final chosen = naturalEnd > 0 ? naturalEnd : bestEnd;
      final result = text.substring(0, chosen).trim();
      if (result.isNotEmpty) return result;
    }

    // Pathological unbroken tokens (very long URLs, pasted IDs, etc.) can be
    // wider than every narrative slot. Returning the whole token here would
    // violate the core "pagination must fit what the renderer paints"
    // invariant. Fall back to a rune-safe binary search so pagination always
    // makes progress without splitting a UTF-16 surrogate pair.
    final firstWhitespace = text.indexOf(RegExp(r'\s'));
    if (firstWhitespace > 0) {
      final firstToken = text.substring(0, firstWhitespace).trim();
      if (fits(
        firstToken,
        slot: slot,
        localeTag: localeTag,
        context: context,
        metadataScale: metadataScale,
      )) {
        return firstToken;
      }
      return _takeFittingRunePrefix(
        firstToken,
        slot: slot,
        localeTag: localeTag,
        context: context,
        metadataScale: metadataScale,
      );
    }
    return _takeFittingRunePrefix(
      text.trim(),
      slot: slot,
      localeTag: localeTag,
      context: context,
      metadataScale: metadataScale,
    );
  }

  String _takeFittingRunePrefix(
    String token, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
    double metadataScale = 1.0,
  }) {
    final runes = token.runes.toList(growable: false);
    if (runes.isEmpty) return '';
    var low = 1;
    var high = runes.length;
    var best = 0;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final candidate = String.fromCharCodes(runes.take(mid));
      if (fits(
        candidate,
        slot: slot,
        localeTag: localeTag,
        context: context,
        metadataScale: metadataScale,
      )) {
        best = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    // Do not force one glyph into an unproven surface. Returning an overflowing
    // rune here would defeat the paginator's strongest invariant and only move
    // the failure into PDF clipping. The caller fails closed when [best] is 0.
    return best > 0 ? String.fromCharCodes(runes.take(best)) : '';
  }

  int _preferNaturalBreak(String text, int hardEnd) {
    if (hardEnd <= 0) return 0;
    final floor = (hardEnd * 0.68).floor();
    for (var index = hardEnd - 1; index >= floor; index--) {
      final char = text[index];
      if (char == '\n') return index + 1;
      if (char == '.' || char == '!' || char == '?' || char == ';') {
        if (index + 1 == text.length ||
            RegExp(r'\s').hasMatch(text[index + 1])) {
          return index + 1;
        }
      }
    }
    return hardEnd;
  }

  List<int> _candidateBreaks(String text) {
    final breaks = <int>[];
    for (final match in RegExp(r'\s+').allMatches(text)) {
      if (match.end > 0) breaks.add(match.end);
    }
    if (breaks.isEmpty || breaks.last != text.length) breaks.add(text.length);
    return breaks;
  }

  String _removePrefix(String text, String prefix) {
    if (prefix.isEmpty) return text;
    var index = prefix.length;
    // Prefix is trimmed; skip the original whitespace separating chunks.
    while (index < text.length && RegExp(r'\s').hasMatch(text[index])) {
      index++;
    }
    return index >= text.length ? '' : text.substring(index).trim();
  }

  int _lineCount(
    String text, {
    required TravelBookNarrativeSlot slot,
    required String localeTag,
    required TravelBookNarrativeContext context,
  }) {
    final budget = _budget(slot, localeTag: localeTag, context: context);
    return _layout(
      text,
      budget: budget,
      localeTag: localeTag,
    ).computeLineMetrics().length;
  }

  TextPainter _layout(
    String text, {
    required _NarrativeBudget budget,
    required String localeTag,
  }) {
    return TextPainter(
      text: TextSpan(text: text, style: budget.textStyle),
      textDirection: _isRtl(localeTag) ? TextDirection.rtl : TextDirection.ltr,
    )..layout(maxWidth: budget.maxWidth);
  }

  _NarrativeBudget _budget(
    TravelBookNarrativeSlot slot, {
    required String localeTag,
    required TravelBookNarrativeContext context,
    double metadataScale = 1.0,
  }) {
    switch (slot) {
      case TravelBookNarrativeSlot.storyWithPhoto:
        return _storyBudget(
          withPhoto: true,
          continuation: false,
          localeTag: localeTag,
          context: context,
          metadataScale: metadataScale,
        );
      case TravelBookNarrativeSlot.storyTextOnly:
        return _storyBudget(
          withPhoto: false,
          continuation: false,
          localeTag: localeTag,
          context: context,
          metadataScale: metadataScale,
        );
      case TravelBookNarrativeSlot.continuation:
        return _storyBudget(
          withPhoto: false,
          continuation: true,
          localeTag: localeTag,
          context: context,
          metadataScale: metadataScale,
        );
      case TravelBookNarrativeSlot.heroCaptionStory:
        return _heroCaptionBudget(localeTag: localeTag, context: context);
      case TravelBookNarrativeSlot.heroCaptionCompactMetadata:
        return _heroCompactMetadataBudget(
          localeTag: localeTag,
          context: context,
        );
      case TravelBookNarrativeSlot.duoCaption:
        return _gridCaptionBudget(
          maxBodyLines: 3,
          localeTag: localeTag,
          context: context,
        );
      case TravelBookNarrativeSlot.trioCaption:
        return _gridCaptionBudget(
          maxBodyLines: 2,
          localeTag: localeTag,
          context: context,
        );
      case TravelBookNarrativeSlot.quadCaption:
        // Four-photo prose is intentionally terse, but it is a first-class
        // composition rather than a fake metadata-only grid. Exact measured
        // fit decides whether the option is exposed/selected; any remainder
        // continues on a narrative page without clipping.
        return _gridCaptionBudget(
          maxBodyLines: 2,
          localeTag: localeTag,
          context: context,
          maxFooterHeight:
              TravelBookAdaptiveMemorySurfaceContract.denseGridFooterMaxHeight,
          maxTitleLines: 3,
        );
      case TravelBookNarrativeSlot.denseGridMetadata:
        return _gridCaptionBudget(
          maxBodyLines: 0,
          localeTag: localeTag,
          context: context,
          maxFooterHeight:
              TravelBookAdaptiveMemorySurfaceContract.denseGridFooterMaxHeight,
          maxTitleLines: 3,
        );
    }
  }

  _NarrativeBudget _heroCompactMetadataBudget({
    required String localeTag,
    required TravelBookNarrativeContext context,
  }) {
    // Mirrors the non-compact `heroCaptionCompact` side card. This is a narrow
    // column beside the photograph, so prose is allowed only after its actual
    // localized metadata has been measured and only up to the renderer's
    // six-line contract.
    final width = TravelBookAdaptiveMemorySurfaceContract.heroCompactTextWidth;
    const titleStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 15.2,
      fontWeight: FontWeight.w800,
      height: 1.14,
    );
    const metaStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 9.8,
      fontWeight: FontWeight.w400,
      height: 1.35,
      letterSpacing: 0.2,
    );
    const countryStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 10.0,
      fontWeight: FontWeight.w700,
      height: 1.18,
      letterSpacing: 0.65,
    );
    const bodyStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 11.0,
      fontWeight: FontWeight.w400,
      height: 1.48,
    );

    if (!width.isFinite || width <= 0) {
      return _NarrativeBudget.invalid(maxWidth: 1, textStyle: bodyStyle);
    }

    // The side card may use almost the full inner page height. Reserve its
    // physical vertical padding and validate every semantic row against that
    // finite surface rather than trusting unconstrained text widgets.
    final maxContentHeight =
        TravelBookAdaptiveMemorySurfaceContract.pageHeight -
        (TravelBookAdaptiveMemorySurfaceContract.pagePadding * 2) -
        (TravelBookAdaptiveMemorySurfaceContract.heroCompactCardPadding * 2);
    var used = 0.0;

    final country = context.countryLabel?.trim() ?? '';
    if (country.isNotEmpty || context.hasCountryLabel) {
      if (country.isNotEmpty) {
        final countryWidth = math.max(1.0, width - 21.0); // flag + 7pt gap.
        final countryLines = _measureLines(
          country,
          maxWidth: countryWidth,
          style: countryStyle,
          localeTag: localeTag,
        );
        if (countryLines > 2) {
          return _NarrativeBudget.invalid(
            maxWidth: width,
            textStyle: bodyStyle,
          );
        }
        used += math.max(
          8.0,
          _measureHeight(
            country,
            maxWidth: countryWidth,
            style: countryStyle,
            localeTag: localeTag,
          ),
        );
      } else {
        // Legacy callers may only know that a country row exists.
        used += 12.0;
      }
      used += 7.0;
    }

    final titleLines = _measureLines(
      context.title,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );
    // Canonical output has no renderer-side ellipsis. Two lines keeps this
    // narrow side card stricter than the open-story caption; anything longer is deliberately reflowed to
    // a full story metadata surface by the composer.
    if (titleLines > 2) {
      return _NarrativeBudget.invalid(maxWidth: width, textStyle: bodyStyle);
    }
    used += _measureHeight(
      context.title,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );

    final metaLine = _captionMetaLine(context);
    if (metaLine.isNotEmpty) {
      used += 11.0; // compact-card footerTopSpacing.
      final metaLines = _measureLines(
        metaLine,
        maxWidth: width,
        style: metaStyle,
        localeTag: localeTag,
      );
      if (metaLines > 3) {
        return _NarrativeBudget.invalid(maxWidth: width, textStyle: bodyStyle);
      }
      used += _measureHeight(
        metaLine,
        maxWidth: width,
        style: metaStyle,
        localeTag: localeTag,
      );
    }

    final footerHeight = _adaptiveFooterMetadataHeight(
      context,
      localeTag: localeTag,
      includeDate: false,
      maxWrapWidth: width,
    );
    if (footerHeight == null) {
      return _NarrativeBudget.invalid(maxWidth: width, textStyle: bodyStyle);
    }
    if (footerHeight > 0 || context.hasSupplementalMetadata) {
      used += 11.0 + math.max(footerHeight, 14.0);
    }

    if (used > maxContentHeight + 0.5) {
      return _NarrativeBudget.invalid(maxWidth: width, textStyle: bodyStyle);
    }
    const noteTopSpacing = 9.0;
    final bodyHeight = math.max(0.0, maxContentHeight - used - noteTopSpacing);
    final bodyLineHeight = bodyStyle.fontSize! * bodyStyle.height!;
    final bodyLines = math.min(6, (bodyHeight / bodyLineHeight).floor());
    return _NarrativeBudget(
      maxWidth: width,
      textStyle: bodyStyle,
      maxLines: bodyLines,
      maxHeight: bodyLines * bodyLineHeight,
      metadataFits: true,
    );
  }

  _NarrativeBudget _heroCaptionBudget({
    required String localeTag,
    required TravelBookNarrativeContext context,
  }) {
    // Canonical non-compact preview and PDF both use the shared 500-unit
    // caption text base width. Compact editor thumbnails may be narrower, but
    // they are not pagination authorities. Measure the printable surface once
    // so preview/PDF consume the same composition contract.
    const width = TravelBookAdaptiveMemorySurfaceContract.openStoryTextWidth;
    const bodyStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 13.2,
      fontWeight: FontWeight.w400,
      height: 1.66,
    );
    const titleStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 22.2,
      fontWeight: FontWeight.w700,
      height: 1.22,
    );
    const metaStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 10.0,
      fontWeight: FontWeight.w400,
      height: 1.3,
    );

    // Keep the open-story caption below roughly 45% of the usable landscape
    // page. This protects the photograph from collapsing while accounting for
    // every metadata row the renderer may append. The renderer allows five
    // title lines; if a title exceeds that, no note can make the surface valid.
    const maxCaptionHeight =
        TravelBookAdaptiveMemorySurfaceContract.openStoryMaxCaptionHeight;
    var overhead = 6.4; // open-story vertical padding
    final country = context.countryLabel?.trim() ?? '';
    if (country.isNotEmpty || context.hasCountryLabel) {
      if (country.isNotEmpty) {
        const countryStyle = TextStyle(
          fontFamily: TravelBookNarrativeTypography.fontFamily,
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          height: 1.18,
          letterSpacing: 0.65,
        );
        final countryLines = _measureLines(
          country,
          maxWidth: width - 28.0,
          style: countryStyle,
          localeTag: localeTag,
        );
        if (countryLines > 2) {
          return const _NarrativeBudget(
            maxWidth: width,
            textStyle: bodyStyle,
            maxLines: 0,
            maxHeight: 0,
            metadataFits: false,
          );
        }
        overhead += math.max(
          19.0,
          _measureHeight(
                country,
                maxWidth: width - 28.0,
                style: countryStyle,
                localeTag: localeTag,
              ) +
              7.0,
        );
      } else {
        overhead += 19.0;
      }
    }

    final metaLine = _captionMetaLine(context);
    if (metaLine.isNotEmpty) {
      final metaLines = _measureLines(
        metaLine,
        maxWidth: width,
        style: metaStyle,
        localeTag: localeTag,
      );
      if (metaLines > 2) {
        return const _NarrativeBudget(
          maxWidth: width,
          textStyle: bodyStyle,
          maxLines: 0,
          maxHeight: 0,
          metadataFits: false,
        );
      }
      overhead +=
          _measureHeight(
            metaLine,
            maxWidth: width,
            style: metaStyle,
            localeTag: localeTag,
          ) +
          8.0;
    }

    overhead += 16.6; // accent rule + divider spacing
    final titleLines = _measureLines(
      context.title,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );
    if (titleLines > 5) {
      return const _NarrativeBudget(
        maxWidth: width,
        textStyle: bodyStyle,
        maxLines: 0,
        maxHeight: 0,
        metadataFits: false,
      );
    }
    overhead += _measureHeight(
      context.title,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );
    overhead += 14.0; // title -> note
    final footerHeight = _adaptiveFooterMetadataHeight(
      context,
      localeTag: localeTag,
      includeDate: false,
      maxWrapWidth: width,
    );
    if (footerHeight == null) {
      return _NarrativeBudget.invalid(maxWidth: width, textStyle: bodyStyle);
    }
    if (footerHeight > 0 || context.hasSupplementalMetadata) {
      // heroCaptionStory uses the non-compact presentation's 18pt top gap.
      overhead += 18.0 + math.max(footerHeight, 14.0);
    }

    final available = math.max(0.0, maxCaptionHeight - overhead);
    final lineHeight = bodyStyle.fontSize! * bodyStyle.height!;
    final maxLines = math.min(10, (available / lineHeight).floor());
    return _NarrativeBudget(
      maxWidth: width,
      textStyle: bodyStyle,
      maxLines: maxLines,
      maxHeight: maxLines * lineHeight,
      metadataFits: true,
    );
  }

  _NarrativeBudget _gridCaptionBudget({
    required int maxBodyLines,
    required String localeTag,
    required TravelBookNarrativeContext context,
    double maxFooterHeight =
        TravelBookAdaptiveMemorySurfaceContract.gridFooterMaxHeight,
    int maxTitleLines = 3,
  }) {
    // Both adaptive grid renderers use the same non-compact presentation. The
    // PDF path is the larger typography path; 700 is deliberately narrower
    // than its ~724pt effective text width after page/footer insets.
    const width = TravelBookAdaptiveMemorySurfaceContract.gridMeasureWidth;
    const bodyStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.28,
    );
    const titleStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 16.93,
      fontWeight: FontWeight.w800,
      height: 1.16,
    );
    const locationStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 9.7,
      fontWeight: FontWeight.w400,
      height: 1.25,
    );

    // The full landscape page is ~595pt high with 32pt outer padding. Keep at
    // least ~55% of that inner height available for photographs. A footer that
    // cannot satisfy this is not an editor-compatible photo+text composition.
    var overhead = 32.0; // footer container top/bottom padding
    final country = context.countryLabel?.trim() ?? '';
    if (country.isNotEmpty || context.hasCountryLabel) {
      if (country.isNotEmpty) {
        const countryStyle = TextStyle(
          fontFamily: TravelBookNarrativeTypography.fontFamily,
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          height: 1.18,
          letterSpacing: 0.7,
        );
        final countryLines = _measureLines(
          country,
          maxWidth: width - 30.0,
          style: countryStyle,
          localeTag: localeTag,
        );
        if (countryLines > 2) {
          return _NarrativeBudget.invalid(
            maxWidth: width,
            textStyle: bodyStyle,
          );
        }
        overhead += math.max(
          19.0,
          _measureHeight(
                country,
                maxWidth: width - 30.0,
                style: countryStyle,
                localeTag: localeTag,
              ) +
              7.0,
        );
      } else {
        overhead += 19.0;
      }
    }

    final titleLines = _measureLines(
      context.title,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );
    if (titleLines > maxTitleLines) {
      return const _NarrativeBudget(
        maxWidth: width,
        textStyle: bodyStyle,
        maxLines: 0,
        maxHeight: 0,
        metadataFits: false,
      );
    }
    overhead += _measureHeight(
      context.title,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );

    final location = context.locationLabel?.trim() ?? '';
    if (location.isNotEmpty) {
      final locationLines = _measureLines(
        location,
        maxWidth: width,
        style: locationStyle,
        localeTag: localeTag,
      );
      if (locationLines > 2) {
        return const _NarrativeBudget(
          maxWidth: width,
          textStyle: bodyStyle,
          maxLines: 0,
          maxHeight: 0,
          metadataFits: false,
        );
      }
      overhead +=
          8.0 +
          _measureHeight(
            location,
            maxWidth: width,
            style: locationStyle,
            localeTag: localeTag,
          );
    }

    overhead += 12.0; // title/location -> note
    final footerHeight = _adaptiveFooterMetadataHeight(
      context,
      localeTag: localeTag,
      includeDate: true,
      maxWrapWidth: width,
    );
    if (footerHeight == null) {
      return _NarrativeBudget.invalid(maxWidth: width, textStyle: bodyStyle);
    }
    if (footerHeight > 0 || context.hasSupplementalMetadata) {
      overhead +=
          TravelBookAdaptiveMemorySurfaceContract.scaffoldMetadataTopSpacing +
          math.max(footerHeight, 14.0);
    }

    final available = math.max(0.0, maxFooterHeight - overhead);
    final lineHeight = bodyStyle.fontSize! * bodyStyle.height!;
    final maxLines = math.min(maxBodyLines, (available / lineHeight).floor());
    return _NarrativeBudget(
      maxWidth: width,
      textStyle: bodyStyle,
      maxLines: maxLines,
      maxHeight: maxLines * lineHeight,
      metadataFits: true,
    );
  }

  String _captionMetaLine(TravelBookNarrativeContext context) {
    final parts = <String>[];
    final location = context.locationLabel?.trim();
    final date = context.dateLabel?.trim();
    if (location != null && location.isNotEmpty) parts.add(location);
    if (date != null && date.isNotEmpty) parts.add(date);
    return parts.join(' - ');
  }

  _NarrativeBudget _storyBudget({
    required bool withPhoto,
    required bool continuation,
    required String localeTag,
    required TravelBookNarrativeContext context,
    double metadataScale = 1.0,
  }) {
    // Mirrors _StoryEditorialPainter at 2100×1485. For a photo-bearing
    // opener the exact text width comes from the same no-letterbox story
    // geometry service that positions the rendered image.
    const textBottom =
        TravelBookStorySurfaceContract.rasterPageHeight -
        TravelBookStorySurfaceContract.rasterVerticalInset;
    var cursorY = TravelBookStorySurfaceContract.rasterVerticalInset + 6.0;
    var width = TravelBookStorySurfaceContract.textOnlyWidthForWidth(
      TravelBookStorySurfaceContract.rasterPageWidth,
    );
    if (withPhoto) {
      final ratio = context.photoAspectRatio ?? 0.96;
      width = const TravelBookStoryLayoutGeometryService()
          .resolve(
            availableWidth:
                TravelBookStorySurfaceContract.rasterPageWidth -
                (TravelBookStorySurfaceContract.rasterHorizontalInset * 2),
            availableHeight:
                TravelBookStorySurfaceContract.rasterPageHeight -
                (TravelBookStorySurfaceContract.rasterVerticalInset * 2),
            photoAspectRatio: ratio,
            requestedGap: TravelBookStorySurfaceContract.rasterPhotoGap,
          )
          .textWidth;
    }

    // A continuation has already presented title/location/date on the opener.
    // Its printable surface is therefore prose-only. Keeping the old metadata
    // reservation here made pagination needlessly create extra pages while the
    // renderer was (correctly) hiding that metadata. This budget now mirrors
    // the preview, raster and PDF continuation surfaces exactly.
    if (continuation) {
      final bodyStyle = TravelBookNarrativeTypography.bodyStyle(
        continuation: true,
      );
      final noteTop = TravelBookStorySurfaceContract.rasterVerticalInset + 6.0;
      final availableHeight = math.max(0.0, textBottom - noteTop);
      final lineHeightPx = bodyStyle.fontSize! * bodyStyle.height!;
      return _NarrativeBudget(
        maxWidth: width,
        textStyle: bodyStyle,
        maxLines: math.max(0, (availableHeight / lineHeightPx).floor()),
        maxHeight: availableHeight,
        metadataFits: true,
      );
    }

    final country = context.countryLabel?.trim() ?? '';
    if (country.isNotEmpty || context.hasCountryLabel) {
      if (country.isNotEmpty) {
        final countryStyle = TravelBookNarrativeTypography.countryStyle(
          continuation: continuation,
          scale: metadataScale,
        );
        final countryHeight = _measureHeight(
          country,
          maxWidth: math.max(1.0, width - (continuation ? 42.0 : 38.0)),
          style: countryStyle,
          localeTag: localeTag,
        );
        final countryLimit = continuation ? 76.0 : (withPhoto ? 64.0 : 92.0);
        if (countryHeight > countryLimit + 0.5) {
          return _NarrativeBudget.invalid(
            maxWidth: width,
            textStyle: TravelBookNarrativeTypography.bodyStyle(
              continuation: continuation,
            ),
          );
        }
        cursorY += math.max(continuation ? 40.0 : 34.0, countryHeight + 8.0);
      } else {
        cursorY += continuation ? 40 : 34;
      }
    }

    final titleStyle = TravelBookNarrativeTypography.titleStyle(
      continuation: continuation,
      scale: metadataScale,
    );
    final renderedTitle = TravelBookTextLocalization.displayUppercase(
      context.title,
      localeTag: localeTag,
    );
    final titleHeight = _measureHeight(
      renderedTitle,
      maxWidth: width,
      style: titleStyle,
      localeTag: localeTag,
    );
    // Story metadata is allowed to grow naturally. The old fixed 150/180px
    // title strip and 54px location strip silently turned long but legitimate
    // localized metadata into truncation. The renderer already paints dynamic
    // paragraph heights; composition now budgets those exact heights and gives
    // the remaining physical space to prose.
    cursorY += titleHeight;

    final location = context.locationLabel?.trim() ?? '';
    if (location.isNotEmpty) {
      cursorY += 18;
      cursorY += _measureHeight(
        location,
        maxWidth: width,
        style: TravelBookNarrativeTypography.locationStyle(
          continuation: continuation,
          scale: metadataScale,
        ),
        localeTag: localeTag,
      );
    }

    const noteGap = 28.0;
    if (!continuation &&
        !_storyFooterMetadataFits(
          context,
          textWidth: width,
          localeTag: localeTag,
          metadataScale: metadataScale,
        )) {
      return _NarrativeBudget.invalid(
        maxWidth: width,
        textStyle: TravelBookNarrativeTypography.bodyStyle(
          continuation: continuation,
        ),
      );
    }
    final footerReserve = continuation ? 0.0 : 170.0;
    final metadataBottomLimit = textBottom - footerReserve;
    if (cursorY > metadataBottomLimit + 0.5) {
      return _NarrativeBudget.invalid(
        maxWidth: width,
        textStyle: TravelBookNarrativeTypography.bodyStyle(
          continuation: continuation,
        ),
      );
    }
    final noteTop = cursorY + noteGap;
    final availableHeight = math.max(0.0, metadataBottomLimit - noteTop);
    final bodyStyle = TravelBookNarrativeTypography.bodyStyle(
      continuation: continuation,
    );
    final fontSize = bodyStyle.fontSize!;
    final lineHeight = bodyStyle.height!;
    final lineHeightPx = fontSize * lineHeight;
    final maxLines = (availableHeight / lineHeightPx).floor();
    return _NarrativeBudget(
      maxWidth: width,
      textStyle: bodyStyle,
      maxLines: math.max(0, maxLines),
      maxHeight: availableHeight,
      metadataFits: true,
    );
  }

  /// Returns the physical height of the non-compact adaptive footer Wrap.
  ///
  /// A null result means at least one semantic value cannot be rendered under
  /// the same line limits used by preview/PDF. Earlier revisions only checked
  /// each value independently and then reserved a fixed 38/46pt block; four
  /// individually-valid badges could still wrap to three rows and overflow the
  /// finite print surface. This method measures the actual values and simulates
  /// Flutter/pdf Wrap row packing using the shared spacing contract.
  double? _adaptiveFooterMetadataHeight(
    TravelBookNarrativeContext context, {
    required String localeTag,
    required bool includeDate,
    required double maxWrapWidth,
  }) {
    if (!maxWrapWidth.isFinite || maxWrapWidth <= 0) return null;
    const plainStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: 0.3,
    );
    const chipStyle = TextStyle(
      fontFamily: TravelBookNarrativeTypography.fontFamily,
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: 0.3,
    );
    const wrapSpacing = 12.0;
    const runSpacing = 6.0;

    final items = <_AdaptiveFooterMeasure>[];
    final date = includeDate ? context.dateLabel?.trim() ?? '' : '';
    if (date.isNotEmpty) {
      final renderedDate = TravelBookTextLocalization.displayUppercase(
        date,
        localeTag: localeTag,
      );
      final itemLimit = math.min(220.0, maxWrapWidth);
      final lines = _measureLines(
        renderedDate,
        maxWidth: itemLimit,
        style: plainStyle,
        localeTag: localeTag,
      );
      if (lines > 2) return null;
      items.add(
        _AdaptiveFooterMeasure(
          width: math.min(
            itemLimit,
            _measureWidth(
              renderedDate,
              maxWidth: itemLimit,
              style: plainStyle,
              localeTag: localeTag,
            ),
          ),
          height: _measureHeight(
            renderedDate,
            maxWidth: itemLimit,
            style: plainStyle,
            localeTag: localeTag,
          ),
        ),
      );
    }

    final temperature = context.temperatureLabel?.trim() ?? '';
    if (temperature.isNotEmpty) {
      final renderedTemperature = temperature.toUpperCase();
      final textLimit = math.min(120.0, maxWrapWidth);
      if (_measureLines(
            renderedTemperature,
            maxWidth: textLimit,
            style: plainStyle,
            localeTag: localeTag,
          ) >
          1) {
        return null;
      }
      final iconWidth = context.weatherIconKey?.trim().isNotEmpty == true
          ? 18.5
          : 0.0; // 14.5 icon + 4 gap in non-compact preview.
      final textWidth = _measureWidth(
        renderedTemperature,
        maxWidth: textLimit,
        style: plainStyle,
        localeTag: localeTag,
      );
      final itemWidth = iconWidth + textWidth;
      if (itemWidth > maxWrapWidth + 0.5) return null;
      items.add(
        _AdaptiveFooterMeasure(
          width: itemWidth,
          height: math.max(
            14.5,
            _measureHeight(
              renderedTemperature,
              maxWidth: textLimit,
              style: plainStyle,
              localeTag: localeTag,
            ),
          ),
        ),
      );
    }

    final rating = context.rating;
    if (rating != null) {
      final normalizedRating = math.max(1, math.min(5, rating)).toInt();
      final label = '★ $normalizedRating/5';
      final textWidth = _measureWidth(
        label,
        maxWidth: maxWrapWidth,
        style: plainStyle,
        localeTag: localeTag,
      );
      final itemWidth = textWidth + 18.0; // non-compact horizontal padding.
      if (itemWidth > maxWrapWidth + 0.5) return null;
      items.add(
        _AdaptiveFooterMeasure(
          width: itemWidth,
          height: math.max(
            20.0,
            _measureHeight(
                  label,
                  maxWidth: maxWrapWidth,
                  style: plainStyle,
                  localeTag: localeTag,
                ) +
                8.0,
          ),
        ),
      );
    }

    final tripDay = context.tripDayLabel?.trim() ?? '';
    if (tripDay.isNotEmpty) {
      final chipWidth = math.min(
        TravelBookAdaptiveMemorySurfaceContract.footerChipMaxWidth,
        maxWrapWidth,
      );
      final usableChipWidth = math.max(1.0, chipWidth - 20.0);
      final lines = _measureLines(
        tripDay,
        maxWidth: usableChipWidth,
        style: chipStyle,
        localeTag: localeTag,
      );
      if (lines > TravelBookAdaptiveMemorySurfaceContract.footerChipMaxLines) {
        return null;
      }
      final naturalTextWidth = _measureWidth(
        tripDay,
        maxWidth: usableChipWidth,
        style: chipStyle,
        localeTag: localeTag,
      );
      final itemWidth = math.min(chipWidth, naturalTextWidth + 20.0);
      final itemHeight =
          _measureHeight(
            tripDay,
            maxWidth: usableChipWidth,
            style: chipStyle,
            localeTag: localeTag,
          ) +
          8.0;
      items.add(_AdaptiveFooterMeasure(width: itemWidth, height: itemHeight));
    }

    if (items.isEmpty) return 0.0;
    var rowWidth = 0.0;
    var rowHeight = 0.0;
    var totalHeight = 0.0;
    for (final item in items) {
      if (!item.width.isFinite ||
          !item.height.isFinite ||
          item.width <= 0 ||
          item.height <= 0 ||
          item.width > maxWrapWidth + 0.5) {
        return null;
      }
      final neededWidth = rowWidth <= 0
          ? item.width
          : rowWidth + wrapSpacing + item.width;
      if (rowWidth > 0 && neededWidth > maxWrapWidth + 0.5) {
        totalHeight += rowHeight + runSpacing;
        rowWidth = item.width;
        rowHeight = item.height;
      } else {
        rowWidth = neededWidth;
        rowHeight = math.max(rowHeight, item.height);
      }
    }
    return totalHeight + rowHeight;
  }

  bool _storyFooterMetadataFits(
    TravelBookNarrativeContext context, {
    required double textWidth,
    required String localeTag,
    double metadataScale = 1.0,
  }) {
    final date = context.dateLabel?.trim() ?? '';
    final temperature = context.temperatureLabel?.trim() ?? '';
    final hasRating = context.rating != null;
    final valueCount =
        (date.isNotEmpty ? 1 : 0) +
        (temperature.isNotEmpty ? 1 : 0) +
        (hasRating ? 1 : 0);
    if (valueCount > 0) {
      final columnWidth = math.max(1.0, (textWidth - 24.0) / valueCount);
      final footerStyle = TextStyle(
        fontFamily: TravelBookNarrativeTypography.fontFamily,
        fontSize: 22.0 * metadataScale,
        fontWeight: FontWeight.w600,
        height: 1.22,
      );
      if (date.isNotEmpty) {
        final renderedDate = TravelBookTextLocalization.displayUppercase(
          date,
          localeTag: localeTag,
        );
        if (_measureHeight(
              renderedDate,
              maxWidth: columnWidth,
              style: footerStyle,
              localeTag: localeTag,
            ) >
            64.5) {
          return false;
        }
      }

      if (temperature.isNotEmpty) {
        // _StoryEditorialPainter reserves 30px for a weather icon plus a 10px
        // gap. Reject the page before composition unless the full temperature
        // fits on that one-line surface; renderers never ellipsize semantic
        // weather data.
        final iconReserve = context.weatherIconKey?.trim().isNotEmpty == true
            ? 40.0
            : 0.0;
        final temperatureWidth = math.max(1.0, columnWidth - iconReserve);
        if (_measureLines(
              temperature.toUpperCase(),
              maxWidth: temperatureWidth,
              style: footerStyle,
              localeTag: localeTag,
            ) >
            1) {
          return false;
        }
      }

      if (hasRating &&
          _measureLines(
                '★ 5/5',
                maxWidth: columnWidth,
                style: footerStyle,
                localeTag: localeTag,
              ) >
              1) {
        return false;
      }
    }

    final tripDay = context.tripDayLabel?.trim() ?? '';
    if (tripDay.isNotEmpty) {
      final tripDayStyle = TextStyle(
        fontFamily: TravelBookNarrativeTypography.fontFamily,
        fontSize: 22.0 * metadataScale,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0.4,
      );
      final availableWidth = math.max(1.0, math.min(220.0, textWidth) - 28.0);
      if (_measureLines(
            tripDay,
            maxWidth: availableWidth,
            style: tripDayStyle,
            localeTag: localeTag,
          ) >
          1) {
        return false;
      }
    }
    return true;
  }

  double _measureHeight(
    String text, {
    required double maxWidth,
    required TextStyle style,
    required String localeTag,
  }) {
    if (text.trim().isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _isRtl(localeTag) ? TextDirection.rtl : TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    return painter.height;
  }

  double _measureWidth(
    String text, {
    required double maxWidth,
    required TextStyle style,
    required String localeTag,
  }) {
    if (text.trim().isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _isRtl(localeTag) ? TextDirection.rtl : TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    return painter.width;
  }

  int _measureLines(
    String text, {
    required double maxWidth,
    required TextStyle style,
    required String localeTag,
  }) {
    if (text.trim().isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: _isRtl(localeTag) ? TextDirection.rtl : TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    return painter.computeLineMetrics().length;
  }

  bool _isRtl(String localeTag) {
    final language = localeTag.toLowerCase().split(RegExp('[-_]')).first;
    return const <String>{'ar', 'fa', 'he', 'ur'}.contains(language);
  }

  String _normalize(String? rawText) {
    final value = rawText?.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (value == null) return '';
    return value
        .split('\n')
        .map((line) => line.trim())
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}

class _AdaptiveFooterMeasure {
  final double width;
  final double height;

  const _AdaptiveFooterMeasure({required this.width, required this.height});
}

class _NarrativeBudget {
  final double maxWidth;
  final TextStyle textStyle;
  final int maxLines;
  final double maxHeight;
  final bool metadataFits;

  const _NarrativeBudget({
    required this.maxWidth,
    required this.textStyle,
    required this.maxLines,
    required this.maxHeight,
    this.metadataFits = true,
  });

  factory _NarrativeBudget.invalid({
    required double maxWidth,
    required TextStyle textStyle,
  }) => _NarrativeBudget(
    maxWidth: maxWidth,
    textStyle: textStyle,
    maxLines: 0,
    maxHeight: 0,
    metadataFits: false,
  );

  double get fontSize => textStyle.fontSize!;
  double get lineHeight => textStyle.height!;
}
