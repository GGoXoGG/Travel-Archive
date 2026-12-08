import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/database/daos/trip_dao.dart';
import '../domain/travel_book_editorial_copy.dart';
import '../domain/travel_book_editor_state.dart';
import '../domain/travel_book_page_spec.dart';
import '../domain/travel_book_theme.dart';
import '../domain/travel_book_types.dart';
import 'travel_book_generation_models.dart';
import 'travel_book_memory_selection.dart';
import 'travel_book_photo_relevance_service.dart';
import 'travel_book_source_service.dart';
import 'travel_book_step_text_cleanup_service.dart';

const _textCleanupService = TravelBookStepTextCleanupService();
bool _travelBookIntlDataInitialized = false;

void _ensureTravelBookIntlData() {
  if (_travelBookIntlDataInitialized) return;
  // date_symbol_data_local registers its in-package tables synchronously;
  // the returned completed Future exists for API consistency.
  initializeDateFormatting();
  _travelBookIntlDataInitialized = true;
}

class TravelBookPaginationService {
  static const double _sidebarWidth = 268;
  static const double _textOnlyWidth = 560;
  static const TextStyle _narrativeStyle = TextStyle(
    fontSize: 14,
    height: 1.46,
  );
  static const int _sidebarBudgetLines = 16;
  static const int _textPageBudgetLines = 28;

  final TravelBookPhotoRelevanceService _photoRelevance;

  const TravelBookPaginationService({
    TravelBookPhotoRelevanceService photoRelevance =
        const TravelBookPhotoRelevanceService(),
  }) : _photoRelevance = photoRelevance;

  TravelBookNarrativePaginationResult paginateNarrative(String? rawText) {
    final text = rawText?.trim() ?? '';
    if (text.isEmpty) {
      return const TravelBookNarrativePaginationResult(
        pageTexts: <String>[],
        usesSidebarPhoto: false,
      );
    }

    final lineCount = _measureLineCount(text, maxWidth: _sidebarWidth);
    if (lineCount <= _sidebarBudgetLines) {
      return TravelBookNarrativePaginationResult(
        pageTexts: [text],
        usesSidebarPhoto: true,
      );
    }

    return TravelBookNarrativePaginationResult(
      pageTexts: _splitMeasuredText(text, _textPageBudgetLines),
      usesSidebarPhoto: false,
    );
  }

  List<GeneratedTravelBookPage> buildPages({
    required TripSummary trip,
    String localeTag = 'en',
    required TravelBookEditorState editorState,
    required TravelBookThemePack theme,
    required List<SourceMemory> memories,
    required Map<String, List<SourcePhoto>> photosByMemory,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
    bool includeMemoryPages = true,
    bool useCanonicalPhotoSelection = false,
  }) {
    _ensureTravelBookIntlData();
    final copy = TravelBookEditorialCopy.forLocale(localeTag);
    final memoryById = {for (final memory in memories) memory.id: memory};
    final photoById = {
      for (final entry in photosByMemory.entries)
        for (final photo in entry.value) photo.id: photo,
    };
    final orderedStops = _buildOrderedStops(editorState, memoryById, copy);
    final photoRelevance = _scorePhotoRelevance(
      editorState: editorState,
      memoryById: memoryById,
      photoById: photoById,
      photoMetrics: photoMetrics,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
      useCanonicalPhotoSelection: useCanonicalPhotoSelection,
    );
    final summaryDataset = _buildSummaryDataset(
      editorState: editorState,
      memoryById: memoryById,
      mappedStops: orderedStops,
      copy: copy,
      useCanonicalPhotoSelection: useCanonicalPhotoSelection,
    );

    final pages = <GeneratedTravelBookPage>[
      GeneratedTravelBookPage(
        spec: _buildCoverPage(editorState, theme, photoById, photoMetrics),
      ),
      GeneratedTravelBookPage(
        spec: _buildSummaryPage(
          summaryDataset,
          copy,
          editorState,
          theme,
          orderedStops,
          photoById,
          photoMetrics,
          photoRelevance,
          localeTag: localeTag,
          useCanonicalPhotoSelection: useCanonicalPhotoSelection,
        ),
      ),
    ];

    final mapPins = _buildMapPins(orderedStops);
    if (mapPins.length >= 2) {
      pages.add(
        GeneratedTravelBookPage(
          spec: _buildSummaryWorldMapPage(
            mapPins,
            summaryDataset,
            copy,
            localeTag,
            theme,
          ),
        ),
      );
    }

    final memorySteps = includeMemoryPages
        ? editorState.steps.where((step) => step.included)
        : const <TravelBookEditorStepState>[];
    for (final step in memorySteps) {
      final memory = memoryById[step.memoryId];
      if (memory == null) continue;
      final cleanedNote = _textCleanupService.clean(step.note);
      final generatedNarrative = editorState.settings.showStepText
          ? paginateNarrative(cleanedNote)
          : const TravelBookNarrativePaginationResult(
              pageTexts: <String>[],
              usesSidebarPhoto: false,
            );
      // After the author edits page groups, those groups become the source of
      // truth for photo pages. A short narrative otherwise steals one or two
      // photos for its automatic opener and makes a visible group edit appear
      // to have no effect in the final PDF.
      final narrative = step.photoGroupingIsManual
          ? TravelBookNarrativePaginationResult(
              pageTexts: generatedNarrative.pageTexts,
              usesSidebarPhoto: false,
            )
          : generatedNarrative;
      final selectedPhotoIds = _selectedPhotoIds(
        step,
        useCanonicalPhotoSelection: useCanonicalPhotoSelection,
      );
      final photoSelection = _selectPhotosForStory(
        selectedPhotoIds,
        photoMetrics: photoMetrics,
        photoRelevance: photoRelevance,
      );
      final consumedPhotoIds = <String>{};
      var hasRenderedStepMeta = false;

      if (narrative.pageTexts.isNotEmpty) {
        hasRenderedStepMeta = true;
        if (narrative.usesSidebarPhoto) {
          final openerPhotoId = selectedPhotoIds.length == 1
              ? photoSelection.heroPhotoId
              : photoSelection.supportingPhotoId;
          pages.add(
            GeneratedTravelBookPage(
              memoryId: memory.id,
              spec: _buildStoryOpenerPage(
                step: step,
                theme: theme,
                note: narrative.pageTexts.first,
                photoId: openerPhotoId,
                photoById: photoById,
                photoMetrics: photoMetrics,
                copy: copy,
              ),
            ),
          );
          if (openerPhotoId != null) {
            consumedPhotoIds.add(openerPhotoId);
          }
          if (selectedPhotoIds.length >= 2 &&
              photoSelection.heroPhotoId != null &&
              photoSelection.heroPhotoId != openerPhotoId) {
            pages.add(
              GeneratedTravelBookPage(
                memoryId: memory.id,
                spec: _buildGalleryPage(
                  photoIds: [photoSelection.heroPhotoId!],
                  theme: theme,
                  photoById: photoById,
                  photoMetrics: photoMetrics,
                  photoRelevance: photoRelevance,
                  copy: copy,
                ),
              ),
            );
            consumedPhotoIds.add(photoSelection.heroPhotoId!);
          }
        } else {
          pages.add(
            GeneratedTravelBookPage(
              memoryId: memory.id,
              spec: _buildStoryOpenerPage(
                step: step,
                theme: theme,
                note: narrative.pageTexts.first,
                photoId: null,
                photoById: photoById,
                photoMetrics: photoMetrics,
                copy: copy,
              ),
            ),
          );
          for (final text in narrative.pageTexts.skip(1)) {
            pages.add(
              GeneratedTravelBookPage(
                memoryId: memory.id,
                spec: _buildStoryContinuationPage(
                  step: step,
                  theme: theme,
                  note: text,
                ),
              ),
            );
          }
          if (!step.photoGroupingIsManual &&
              photoSelection.heroPhotoId != null) {
            pages.add(
              GeneratedTravelBookPage(
                memoryId: memory.id,
                spec: _buildGalleryPage(
                  photoIds: [photoSelection.heroPhotoId!],
                  theme: theme,
                  photoById: photoById,
                  photoMetrics: photoMetrics,
                  photoRelevance: photoRelevance,
                  copy: copy,
                ),
              ),
            );
            consumedPhotoIds.add(photoSelection.heroPhotoId!);
          }
        }
      }

      final photoGroups = step.photoGroupingIsManual || consumedPhotoIds.isEmpty
          ? step.pageGroups
          : _removePhotosFromGroups(step.pageGroups, consumedPhotoIds);
      for (final group in _gallerySafeGroups(photoGroups)) {
        if (group.photoIds.isEmpty) continue;
        pages.add(
          GeneratedTravelBookPage(
            memoryId: memory.id,
            spec: _buildGalleryPage(
              photoIds: group.photoIds,
              theme: theme,
              photoById: photoById,
              photoMetrics: photoMetrics,
              photoRelevance: photoRelevance,
              copy: copy,
              stepMetaStep: hasRenderedStepMeta ? null : step,
            ),
          ),
        );
        hasRenderedStepMeta = true;
      }
    }

    if (editorState.settings.showClosingPage) {
      final closingTitle = _localizedClosingTitle(
        editorState.settings.closingPageTitle,
        copy,
      );
      final closingReflection = _localizedClosingReflection(
        editorState.settings.closingReflectionText,
        copy,
      );
      pages.add(
        GeneratedTravelBookPage(
          spec: TravelBookPageSpec(
            pageKind: TravelBookPageKind.back,
            templateId: TravelBookTemplateId.closingReflection,
            blocks: [
              BackgroundBlock(colorHex: theme.colors.coverBackground),
              TextBlock(
                field: 'title',
                generatedValue: editorState.cover.title,
              ),
              TextBlock(field: 'closingTitle', generatedValue: closingTitle),
              TextBlock(
                field: 'closingReflection',
                generatedValue: closingReflection,
              ),
              TextBlock(field: 'branding', generatedValue: copy.brandFooter),
              TextBlock(
                field: 'date',
                generatedValue: editorState.cover.yearLabel,
              ),
            ],
          ),
        ),
      );
    }

    return pages;
  }

  TravelBookPageSpec _buildCoverPage(
    TravelBookEditorState state,
    TravelBookThemePack theme,
    Map<String, SourcePhoto> photoById,
    Map<String, PhotoMetrics> photoMetrics,
  ) {
    final blocks = <TravelBookBlockSpec>[
      BackgroundBlock(
        colorHex: state.cover.backgroundColorHex,
        useSolidColor: state.cover.backgroundColorIsManual,
      ),
      TextBlock(field: 'title', generatedValue: state.cover.title),
      TextBlock(field: 'date', generatedValue: state.cover.yearLabel),
      if (state.cover.subtitle?.trim().isNotEmpty == true)
        TextBlock(
          field: 'subtitle',
          generatedValue: state.cover.subtitle!.trim(),
        ),
    ];
    final coverPhoto = state.cover.coverPhotoId != null
        ? photoById[state.cover.coverPhotoId!]
        : null;
    if (coverPhoto != null) {
      blocks.insert(
        1,
        _photoBlock(
          coverPhoto.id,
          photoById: photoById,
          photoMetrics: photoMetrics,
          slot: 0,
        ),
      );
    }
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.cover,
      templateId: TravelBookTemplateId.coverHero,
      blocks: blocks,
    );
  }

  TravelBookPageSpec _buildSummaryPage(
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
    TravelBookEditorState state,
    TravelBookThemePack theme,
    List<_OrderedStop> orderedStops,
    Map<String, SourcePhoto> photoById,
    Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> photoRelevance, {
    required String localeTag,
    required bool useCanonicalPhotoSelection,
  }) {
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.summary,
      templateId: TravelBookTemplateId.summaryEditorial,
      blocks: [
        _background(theme),
        SummaryEditorialBlock(
          brandPrimary: copy.brandPrimary,
          brandSecondary: copy.brandSecondary,
          hero: _buildSummaryHero(summary, copy, localeTag),
          metrics: _buildSummaryMetrics(summary, copy, localeTag),
          countries: _buildSummaryCountries(summary, copy),
          routePreview: _buildSummaryRoutePreview(
            summary: summary,
            state: state,
            orderedStops: orderedStops,
            photoById: photoById,
            photoMetrics: photoMetrics,
            photoRelevance: photoRelevance,
            copy: copy,
            useCanonicalPhotoSelection: useCanonicalPhotoSelection,
          ),
          bottomStats: _buildSummaryBottomStats(summary, copy, localeTag),
          backgroundHex: theme.colors.background,
          accentHex: theme.colors.accent,
          textPrimaryHex: theme.colors.textPrimary,
          textSecondaryHex: theme.colors.textSecondary,
        ),
      ],
    );
  }

  SummaryEditorialHero _buildSummaryHero(
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
    String localeTag,
  ) {
    if (summary.dayCount > 0 && summary.totalCountryCount > 0) {
      return SummaryEditorialHero(
        headlineLine1:
            '${_formatCount(summary.dayCount, localeTag)} ${copy.summaryDayCountLabel(summary.dayCount)}',
        headlineLine2Prefix: copy.summaryAcrossPrefix,
        headlineLine2Accent:
            '${_formatCount(summary.totalCountryCount, localeTag)} ${copy.summaryCountryCountLabel(summary.totalCountryCount)}',
        subline: _summarySubline(summary, copy, localeTag),
      );
    }
    if (summary.dayCount > 0) {
      return SummaryEditorialHero(
        headlineLine1:
            '${_formatCount(summary.dayCount, localeTag)} ${copy.summaryDayCountLabel(summary.dayCount)}',
        headlineLine2Prefix: copy.summaryOnThePrefix,
        headlineLine2Accent: copy.summaryRoadAccent,
        subline: _summarySubline(summary, copy, localeTag),
      );
    }
    return SummaryEditorialHero(
      headlineLine1:
          '${_formatCount(summary.memoryCount, localeTag)} ${copy.summaryMemoryCountLabel(summary.memoryCount)}',
      headlineLine2Prefix: copy.summaryOnThePrefix,
      headlineLine2Accent: copy.summaryRoadAccent,
      subline: _summarySubline(summary, copy, localeTag),
    );
  }

  String? _summarySubline(
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
    String localeTag,
  ) {
    if (summary.hasReliableRouteLabels) {
      return copy.summaryFromTo(summary.startLabel, summary.endLabel);
    }
    return _formatDateRange(summary.firstDate, summary.lastDate, localeTag);
  }

  List<SummaryEditorialMetric> _buildSummaryMetrics(
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
    String localeTag,
  ) {
    final metrics = <SummaryEditorialMetric>[];
    if (summary.dayCount > 0) {
      metrics.add(
        SummaryEditorialMetric(
          key: 'days',
          icon: 'calendar',
          label: copy.summaryDaysLabel,
          value: _formatCount(summary.dayCount, localeTag),
        ),
      );
    }
    if (summary.totalCountryCount > 0) {
      metrics.add(
        SummaryEditorialMetric(
          key: 'countries',
          icon: 'globe',
          label: copy.summaryCountriesLabel,
          value: _formatCount(summary.totalCountryCount, localeTag),
        ),
      );
    }
    if (summary.placeCount > 0) {
      metrics.add(
        SummaryEditorialMetric(
          key: 'places',
          icon: 'pin',
          label: copy.summaryPlacesLabel,
          value: _formatCount(summary.placeCount, localeTag),
        ),
      );
    }
    if (summary.memoryCount > 0) {
      metrics.add(
        SummaryEditorialMetric(
          key: 'memories',
          icon: 'book',
          label: copy.summaryMemoriesLabel,
          value: _formatCount(summary.memoryCount, localeTag),
        ),
      );
    }
    if (summary.photoCount > 0) {
      metrics.add(
        SummaryEditorialMetric(
          key: 'photos',
          icon: 'camera',
          label: copy.summaryPhotosLabel,
          value: _formatCount(summary.photoCount, localeTag),
        ),
      );
    }
    if (summary.totalKilometers.round() > 0) {
      metrics.add(
        SummaryEditorialMetric(
          key: 'distance',
          icon: 'route',
          label: copy.summaryDistanceLabel,
          value: _formatCount(summary.totalKilometers.round(), localeTag),
          secondaryValue: copy.summaryDistanceUnitKilometers,
        ),
      );
    }
    return metrics;
  }

  SummaryEditorialCountries _buildSummaryCountries(
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
  ) {
    final density = summary.totalCountryCount <= 10
        ? SummaryCountryDensity.full
        : summary.totalCountryCount <= 16
        ? SummaryCountryDensity.compact
        : SummaryCountryDensity.capped;
    return SummaryEditorialCountries(
      label: copy.summaryCountriesVisitedLabel,
      items: [
        for (var i = 0; i < summary.visibleCountries.length; i++)
          SummaryEditorialCountry(
            name: summary.visibleCountries[i],
            countryId: i < summary.visibleCountryIds.length
                ? summary.visibleCountryIds[i]
                : null,
          ),
      ],
      overflowCount: summary.overflowCountryCount,
      density: density,
    );
  }

  SummaryEditorialRoutePreview? _buildSummaryRoutePreview({
    required _SummaryDataset summary,
    required TravelBookEditorState state,
    required List<_OrderedStop> orderedStops,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> photoRelevance,
    required TravelBookEditorialCopySet copy,
    required bool useCanonicalPhotoSelection,
  }) {
    if (orderedStops.length < 2) return null;
    final selectedIndices = _selectSummaryPreviewStopIndices(
      orderedStops,
      state: state,
      photoById: photoById,
      photoMetrics: photoMetrics,
      photoRelevance: photoRelevance,
      useCanonicalPhotoSelection: useCanonicalPhotoSelection,
    );
    final stepByMemoryId = {
      for (final step in state.steps.where((step) => step.included))
        step.memoryId: step,
    };

    return SummaryEditorialRoutePreview(
      label: copy.summaryRouteLabel,
      routePoints: [
        for (var index = 0; index < orderedStops.length; index++)
          SummaryEditorialRoutePoint(
            lat: orderedStops[index].lat,
            lon: orderedStops[index].lon,
            label: orderedStops[index].label,
            order: index,
            dateLabel: orderedStops[index].dateLabel,
            visitCount: orderedStops[index].visitCount,
          ),
      ],
      previewStops: [
        for (final index in selectedIndices)
          SummaryEditorialStopPreview(
            memoryId: orderedStops[index].memoryId,
            label: orderedStops[index].label,
            countryName: orderedStops[index].countryName,
            countryId: orderedStops[index].countryId,
            lat: orderedStops[index].lat,
            lon: orderedStops[index].lon,
            routeOrder: index,
            isStart: index == 0,
            isEnd: index == orderedStops.length - 1,
            visitCount: orderedStops[index].visitCount,
            image: _selectSummaryPreviewImage(
              stepByMemoryId[orderedStops[index].memoryId],
              photoById: photoById,
              photoMetrics: photoMetrics,
              photoRelevance: photoRelevance,
              useCanonicalPhotoSelection: useCanonicalPhotoSelection,
            ),
          ),
      ],
      viewport: _summaryRouteViewport(orderedStops),
    );
  }

  List<int> _selectSummaryPreviewStopIndices(
    List<_OrderedStop> stops, {
    required TravelBookEditorState state,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> photoRelevance,
    required bool useCanonicalPhotoSelection,
  }) {
    if (stops.length <= 5) {
      return [for (var i = 0; i < stops.length; i++) i];
    }
    final stepByMemoryId = {
      for (final step in state.steps.where((step) => step.included))
        step.memoryId: step,
    };
    const maxStops = 5;
    final selected = <int>{0, stops.length - 1};
    final targetMiddleCount = maxStops - selected.length;
    final usedLabels = <String>{
      stops.first.label.toLowerCase(),
      stops.last.label.toLowerCase(),
    };

    for (var slot = 1; slot <= targetMiddleCount; slot++) {
      final ideal = (slot * (stops.length - 1) / (targetMiddleCount + 1))
          .round()
          .clamp(1, stops.length - 2);
      final candidate = _nearestSummaryPreviewIndex(
        ideal,
        stops,
        selected,
        usedLabels,
        stepByMemoryId,
        photoById,
        photoMetrics,
        photoRelevance,
        useCanonicalPhotoSelection,
      );
      if (candidate != null) {
        selected.add(candidate);
        usedLabels.add(stops[candidate].label.toLowerCase());
      }
    }

    return selected.toList()..sort();
  }

  int? _nearestSummaryPreviewIndex(
    int ideal,
    List<_OrderedStop> stops,
    Set<int> selected,
    Set<String> usedLabels,
    Map<String, TravelBookEditorStepState> stepByMemoryId,
    Map<String, SourcePhoto> photoById,
    Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoRelevanceMetrics> photoRelevance,
    bool useCanonicalPhotoSelection,
  ) {
    final candidates = <({int index, double score})>[];
    for (var index = 1; index < stops.length - 1; index++) {
      if (selected.contains(index)) continue;
      final labelUsed = usedLabels.contains(stops[index].label.toLowerCase());
      final previewImageScore = _bestSummaryPreviewImageScore(
        stepByMemoryId[stops[index].memoryId],
        photoById: photoById,
        photoMetrics: photoMetrics,
        photoRelevance: photoRelevance,
        useCanonicalPhotoSelection: useCanonicalPhotoSelection,
      );
      final distancePenalty = (index - ideal).abs().toDouble();
      candidates.add((
        index: index,
        score:
            (previewImageScore == null ? -60.0 : 80.0 + previewImageScore) -
            (labelUsed ? 80.0 : 0.0) -
            distancePenalty,
      ));
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.first.index;
  }

  double? _bestSummaryPreviewImageScore(
    TravelBookEditorStepState? step, {
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> photoRelevance,
    required bool useCanonicalPhotoSelection,
  }) {
    if (step == null) return null;
    final candidateIds = _selectedPhotoIds(
      step,
      useCanonicalPhotoSelection: useCanonicalPhotoSelection,
      legacyFallbackToAllPhotoIds: true,
    );
    double? bestScore;
    for (var index = 0; index < candidateIds.length; index++) {
      final id = candidateIds[index];
      if (photoById[id] == null) continue;
      final metrics = photoMetrics[id];
      final score =
          _supportScore(metrics, index: index, relevance: photoRelevance[id]) +
          (_heroScore(metrics, index: index, relevance: photoRelevance[id]) *
              0.25);
      bestScore = bestScore == null ? score : math.max(bestScore, score);
    }
    return bestScore;
  }

  SummaryEditorialPreviewImage? _selectSummaryPreviewImage(
    TravelBookEditorStepState? step, {
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> photoRelevance,
    required bool useCanonicalPhotoSelection,
  }) {
    if (step == null) return null;
    final candidateIds = _selectedPhotoIds(
      step,
      useCanonicalPhotoSelection: useCanonicalPhotoSelection,
      legacyFallbackToAllPhotoIds: true,
    );
    if (candidateIds.isEmpty) return null;
    final scored = <({String id, double score})>[];
    for (var index = 0; index < candidateIds.length; index++) {
      final id = candidateIds[index];
      final photo = photoById[id];
      if (photo == null) continue;
      final metrics = photoMetrics[id];
      scored.add((
        id: id,
        score:
            _supportScore(
              metrics,
              index: index,
              relevance: photoRelevance[id],
            ) +
            (_heroScore(metrics, index: index, relevance: photoRelevance[id]) *
                0.25),
      ));
    }
    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.score.compareTo(a.score));
    final photo = photoById[scored.first.id]!;
    return SummaryEditorialPreviewImage(
      photoId: photo.id,
      localPath: photo.localPath,
      thumbnailPath: photo.thumbnailPath,
    );
  }

  SummaryEditorialViewport _summaryRouteViewport(List<_OrderedStop> stops) {
    if (stops.length < 2) return SummaryEditorialViewport.regionFit;
    final lats = stops.map((stop) => stop.lat);
    final lons = stops.map((stop) => stop.lon);
    final latSpan = lats.reduce(math.max) - lats.reduce(math.min);
    final lonSpan = lons.reduce(math.max) - lons.reduce(math.min);
    return latSpan > 48 || lonSpan > 95
        ? SummaryEditorialViewport.fullWorld
        : SummaryEditorialViewport.regionFit;
  }

  List<SummaryEditorialBottomStat> _buildSummaryBottomStats(
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
    String localeTag,
  ) {
    final stats = <SummaryEditorialBottomStat>[];
    if (summary.hasReliableRouteLabels) {
      stats.add(
        SummaryEditorialBottomStat(
          key: 'firstStop',
          icon: 'pin',
          label: copy.summaryFirstStopLabel,
          value: summary.startLabel,
        ),
      );
      stats.add(
        SummaryEditorialBottomStat(
          key: 'lastStop',
          icon: 'pin',
          label: copy.summaryLastStopLabel,
          value: summary.endLabel,
        ),
      );
    }
    if (summary.longestStayDays != null && summary.longestStayDays! >= 2) {
      stats.add(
        SummaryEditorialBottomStat(
          key: 'longestStay',
          icon: 'clock',
          label: copy.summaryLongestStayLabel,
          value:
              '${summary.longestStayDays} ${copy.dayCount(summary.longestStayDays!)}',
          detail: summary.longestStayLabel,
        ),
      );
    }
    if (summary.longestSegmentKilometers != null &&
        summary.longestSegmentKilometers!.round() > 0) {
      stats.add(
        SummaryEditorialBottomStat(
          key: 'longestSegment',
          icon: 'route',
          label: copy.summaryLongestLegLabel,
          value: _formatDistance(summary.longestSegmentKilometers!, localeTag),
          detail: summary.longestSegmentLabel,
        ),
      );
    }
    final dateRange = _formatDateRange(
      summary.firstDate,
      summary.lastDate,
      localeTag,
    );
    if (dateRange != null) {
      stats.add(
        SummaryEditorialBottomStat(
          key: 'dateRange',
          icon: 'calendar',
          label: copy.summaryTripDatesLabel,
          value: dateRange,
          compactValue: _formatCompactDateRange(
            summary.firstDate,
            summary.lastDate,
            localeTag,
          ),
        ),
      );
    }
    return stats.length >= 2 ? stats : const <SummaryEditorialBottomStat>[];
  }

  TravelBookPageSpec _buildSummaryWorldMapPage(
    List<MapPin> mapPins,
    _SummaryDataset summary,
    TravelBookEditorialCopySet copy,
    String localeTag,
    TravelBookThemePack theme,
  ) {
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.map,
      templateId: TravelBookTemplateId.summaryWorldMap,
      blocks: [
        BackgroundBlock(colorHex: theme.colors.background),
        TextBlock(field: 'title', generatedValue: copy.summaryAtlasTitle),
        if (summary.dayCount > 0)
          StatRowBlock(
            label: copy.summaryDaysLabel,
            value: _formatCount(summary.dayCount, localeTag),
          ),
        if (summary.totalCountryCount > 0)
          StatRowBlock(
            label: copy.summaryCountriesLabel,
            value: _formatCount(summary.totalCountryCount, localeTag),
          ),
        MapBlock(
          pins: mapPins,
          // The atlas renderer owns the single canonical regional/world
          // decision. A previous pagination threshold forced ordinary
          // transatlantic books such as Regina -> Konya to full-world before
          // page aspect ratio and label safety could be considered.
          viewportMode: TravelBookMapViewportMode.fitRoute,
          visualStyle: TravelBookMapVisualStyle.lightAtlas,
          showLabels: false,
        ),
      ],
    );
  }

  TravelBookPageSpec _buildStoryOpenerPage({
    required TravelBookEditorStepState step,
    required TravelBookThemePack theme,
    required String note,
    required String? photoId,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required TravelBookEditorialCopySet copy,
  }) {
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryOpener,
      blocks: [
        _background(theme),
        if (photoId != null)
          _photoBlock(
            photoId,
            photoById: photoById,
            photoMetrics: photoMetrics,
            slot: 0,
          ),
        TextBlock(field: 'title', generatedValue: step.title),
        if (step.locationLabel != null)
          TextBlock(
            field: 'locationLabel',
            generatedValue: step.locationLabel!,
          ),
        TextBlock(field: 'date', generatedValue: step.dateLabel),
        TextBlock(field: 'note', generatedValue: note),
        StoryHeaderBlock(
          countryId: step.countryId,
          countryName: step.countryName,
          title: step.title,
          locationLabel: _storyLocationLabel(step),
        ),
        _buildStepMetaBlock(step, copy),
      ],
    );
  }

  TravelBookPageSpec _buildStoryContinuationPage({
    required TravelBookEditorStepState step,
    required TravelBookThemePack theme,
    required String note,
  }) {
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: TravelBookTemplateId.memoryStoryContinuation,
      blocks: [
        _background(theme),
        TextBlock(field: 'title', generatedValue: step.title),
        if (step.locationLabel != null)
          TextBlock(
            field: 'locationLabel',
            generatedValue: step.locationLabel!,
          ),
        TextBlock(field: 'date', generatedValue: step.dateLabel),
        TextBlock(field: 'note', generatedValue: note),
        StoryHeaderBlock(
          countryId: step.countryId,
          countryName: step.countryName,
          title: step.title,
          locationLabel: _storyLocationLabel(step),
        ),
      ],
    );
  }

  TravelBookPageSpec _buildGalleryPage({
    required List<String> photoIds,
    required TravelBookThemePack theme,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> photoRelevance,
    required TravelBookEditorialCopySet copy,
    TravelBookEditorStepState? stepMetaStep,
  }) {
    // A page group is an explicit authoring decision. Do not silently rank
    // its photos again: that made manual reordering appear to work in the
    // editor while rendering a different order in preview and PDF.
    final orderedPhotoIds = photoIds;
    final photos = [
      for (var index = 0; index < orderedPhotoIds.length; index++)
        _photoBlock(
          orderedPhotoIds[index],
          photoById: photoById,
          photoMetrics: photoMetrics,
          slot: index,
        ),
    ];
    final templateId = switch (orderedPhotoIds.length) {
      1 => TravelBookTemplateId.memoryGallery1up,
      2 => TravelBookTemplateId.memoryGallery2up,
      3 => TravelBookTemplateId.memoryGallery3up,
      4 => TravelBookTemplateId.memoryGallery4up,
      5 => TravelBookTemplateId.memoryGallery5up,
      _ => TravelBookTemplateId.memoryGallery6up,
    };
    final blocks = <TravelBookBlockSpec>[
      _background(theme),
      if (stepMetaStep != null) _buildStepMetaBlock(stepMetaStep, copy),
      if (orderedPhotoIds.length >= 4)
        PhotoGridBlock(photos: photos)
      else
        ...photos,
    ];
    return TravelBookPageSpec(
      pageKind: TravelBookPageKind.memory,
      templateId: templateId,
      blocks: blocks,
    );
  }

  List<TravelBookPhotoPageGroup> _removePhotosFromGroups(
    List<TravelBookPhotoPageGroup> groups,
    Set<String> photoIds,
  ) {
    return [
      for (final group in groups)
        group.copyWith(
          photoIds: [
            for (final id in group.photoIds)
              if (!photoIds.contains(id)) id,
          ],
        ),
    ];
  }

  List<TravelBookPhotoPageGroup> _gallerySafeGroups(
    List<TravelBookPhotoPageGroup> groups,
  ) {
    final seen = <String>{};
    final normalized = <TravelBookPhotoPageGroup>[];
    for (final group in groups) {
      final uniqueIds = [
        for (final id in group.photoIds)
          if (seen.add(id)) id,
      ];
      for (
        var cursor = 0;
        cursor < uniqueIds.length;
        cursor += TravelBookPhotoPageGroup.maxPhotosPerPage
      ) {
        final end = (cursor + TravelBookPhotoPageGroup.maxPhotosPerPage).clamp(
          cursor,
          uniqueIds.length,
        );
        normalized.add(
          group.copyWith(photoIds: uniqueIds.sublist(cursor, end)),
        );
      }
    }
    return normalized;
  }

  List<MapPin> _buildMapPins(List<_OrderedStop> stops) {
    return [
      for (var index = 0; index < stops.length; index++)
        MapPin(
          lat: stops[index].lat,
          lon: stops[index].lon,
          label: stops[index].label,
          order: index,
          date: stops[index].dateLabel,
          visitCount: stops[index].visitCount,
        ),
    ];
  }

  PhotoBlock _photoBlock(
    String photoId, {
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    required int slot,
  }) {
    final source = photoById[photoId];
    final metrics = photoMetrics[photoId];
    return PhotoBlock(
      slot: slot,
      photoId: photoId,
      localPath: source?.localPath ?? '',
      thumbnailPath: source?.thumbnailPath,
      width: metrics?.width ?? 1200,
      height: metrics?.height ?? 1200,
      aspectRatio: metrics?.aspectRatio ?? 1,
      dominantColorHex: metrics?.dominantColorHex,
    );
  }

  BackgroundBlock _background(TravelBookThemePack theme) {
    return BackgroundBlock(colorHex: theme.colors.background);
  }

  StepMetaBlock _buildStepMetaBlock(
    TravelBookEditorStepState step,
    TravelBookEditorialCopySet copy,
  ) {
    final meta = step.stepMeta;
    final weatherLabel = meta?.weatherLabel?.trim();
    return StepMetaBlock(
      dateLabel: step.dateLabel.trim().isEmpty ? null : step.dateLabel.trim(),
      tripDayLabel: step.tripDayNumber == null
          ? null
          : copy.tripDayLabel(step.tripDayNumber!),
      weatherLabel: weatherLabel == null || weatherLabel.isEmpty
          ? null
          : weatherLabel,
      weatherCode: meta?.weatherCode,
      weatherIconKey: meta?.weatherIconKey,
      temperatureLabel: meta?.temperatureC == null
          ? null
          : '${meta!.temperatureC!.round()}°C',
      rating: step.rating,
      // Altitude is intentionally not surfaced in new specs. Older persisted
      // specs may still contain altitudeLabel and remain readable.
    );
  }

  String? _storyLocationLabel(TravelBookEditorStepState step) {
    final parts = <String>[];
    final place = step.placeName?.trim();
    final poi = step.poiName?.trim();
    final location = step.locationLabel?.trim();
    if (place != null && place.isNotEmpty) {
      parts.add(place);
    } else if (poi != null && poi.isNotEmpty) {
      parts.add(poi);
    } else if (location != null && location.isNotEmpty) {
      parts.add(location);
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Map<String, PhotoRelevanceMetrics> _scorePhotoRelevance({
    required TravelBookEditorState editorState,
    required Map<String, SourceMemory> memoryById,
    required Map<String, SourcePhoto> photoById,
    required Map<String, PhotoMetrics> photoMetrics,
    Map<String, PhotoPixelSignals>? pixelSignalsByPhotoId,
    required bool useCanonicalPhotoSelection,
  }) {
    final candidates = <TravelBookPhotoRelevanceCandidate>[];
    final seenPhotoIds = <String>{};
    for (final step in editorState.steps.where((step) => step.included)) {
      final memory = memoryById[step.memoryId];
      if (memory == null) continue;
      for (final photoId in _selectedPhotoIds(
        step,
        useCanonicalPhotoSelection: useCanonicalPhotoSelection,
      )) {
        if (!seenPhotoIds.add(photoId)) continue;
        final photo = photoById[photoId];
        final metrics = photoMetrics[photoId];
        if (photo == null || metrics == null) continue;
        candidates.add(
          TravelBookPhotoRelevanceCandidate(
            photo: photo,
            memory: memory,
            metrics: metrics,
            chapterKey: _chapterKeyForMemory(memory),
          ),
        );
      }
    }
    if (candidates.isEmpty) return const <String, PhotoRelevanceMetrics>{};
    return _photoRelevance.scorePhotos(
      candidates: candidates,
      pixelSignalsByPhotoId: pixelSignalsByPhotoId,
    );
  }

  String _chapterKeyForMemory(SourceMemory memory) {
    final country = memory.countryId?.trim();
    if (country != null && country.isNotEmpty) return 'country:$country';
    final place = memory.placeId?.trim();
    if (place != null && place.isNotEmpty) return 'place:$place';
    final name = memory.placeName?.trim().toLowerCase();
    if (name != null && name.isNotEmpty) return 'placeName:$name';
    return 'memory:${memory.id}';
  }

  _StepPhotoSelection _selectPhotosForStory(
    List<String> orderedPhotoIds, {
    required Map<String, PhotoMetrics> photoMetrics,
    required Map<String, PhotoRelevanceMetrics> photoRelevance,
  }) {
    if (orderedPhotoIds.isEmpty) {
      return const _StepPhotoSelection(
        heroPhotoId: null,
        supportingPhotoId: null,
      );
    }
    final scored = <_ScoredPhoto>[
      for (var index = 0; index < orderedPhotoIds.length; index++)
        _ScoredPhoto(
          photoId: orderedPhotoIds[index],
          heroScore: _heroScore(
            photoMetrics[orderedPhotoIds[index]],
            index: index,
            relevance: photoRelevance[orderedPhotoIds[index]],
          ),
          supportScore: _supportScore(
            photoMetrics[orderedPhotoIds[index]],
            index: index,
            relevance: photoRelevance[orderedPhotoIds[index]],
          ),
        ),
    ];
    scored.sort((a, b) => b.heroScore.compareTo(a.heroScore));
    final hero = scored.first.photoId;
    final supportCandidates = [
      for (final candidate in scored)
        if (candidate.photoId != hero) candidate,
    ]..sort((a, b) => b.supportScore.compareTo(a.supportScore));
    return _StepPhotoSelection(
      heroPhotoId: hero,
      supportingPhotoId: supportCandidates.isEmpty
          ? null
          : supportCandidates.first.photoId,
    );
  }

  double _heroScore(
    PhotoMetrics? metrics, {
    required int index,
    PhotoRelevanceMetrics? relevance,
  }) {
    final orientationBonus = switch (metrics?.orientation) {
      PhotoOrientation.panorama => 18.0,
      PhotoOrientation.landscape => 14.0,
      PhotoOrientation.square => 8.0,
      PhotoOrientation.portrait => 6.0,
      null => 10.0,
    };
    return _relevanceAdjustedScore(
      orientationBonus + (10 / (index + 1)),
      relevance,
      hero: true,
    );
  }

  double _supportScore(
    PhotoMetrics? metrics, {
    required int index,
    PhotoRelevanceMetrics? relevance,
  }) {
    final orientationBonus = switch (metrics?.orientation) {
      PhotoOrientation.portrait => 14.0,
      PhotoOrientation.square => 12.0,
      PhotoOrientation.landscape => 8.0,
      PhotoOrientation.panorama => 6.0,
      null => 10.0,
    };
    return _relevanceAdjustedScore(
      orientationBonus + (8 / (index + 1)),
      relevance,
      hero: false,
    );
  }

  double _relevanceAdjustedScore(
    double baseScore,
    PhotoRelevanceMetrics? relevance, {
    required bool hero,
  }) {
    if (relevance == null) return baseScore;
    final qualityBoost = (relevance.finalScore - 50) * (hero ? 0.45 : 0.28);
    final screenshotPenalty = relevance.isLikelyScreenshot
        ? (hero ? 70.0 : 34.0)
        : (relevance.screenshotPenalty * (hero ? 1.7 : 0.9));
    final documentPenalty = relevance.isLikelyDocument
        ? (hero ? 78.0 : 38.0)
        : (relevance.documentPenalty * (hero ? 1.8 : 1.0));
    final naturalBoost = relevance.naturalPhotoBoost * (hero ? 0.5 : 0.25);
    return baseScore +
        qualityBoost +
        naturalBoost -
        screenshotPenalty -
        documentPenalty;
  }

  _SummaryDataset _buildSummaryDataset({
    required TravelBookEditorState editorState,
    required Map<String, SourceMemory> memoryById,
    required List<_OrderedStop> mappedStops,
    required TravelBookEditorialCopySet copy,
    required bool useCanonicalPhotoSelection,
  }) {
    final includedSteps = editorState.steps
        .where((step) => step.included)
        .toList(growable: false);
    final includedPairs = <_TravelBookStepMemoryPair>[];
    for (final step in includedSteps) {
      final memory = memoryById[step.memoryId];
      if (memory == null) continue;
      includedPairs.add(_TravelBookStepMemoryPair(step: step, memory: memory));
    }

    final countryEntries = <({String name, String? countryId})>[];
    final seenCountries = <String>{};
    final seenPlaces = <String>{};
    DateTime? firstDate;
    DateTime? lastDate;

    for (final pair in includedPairs) {
      final country = pair.memory.countryName?.trim();
      if (country != null &&
          country.isNotEmpty &&
          seenCountries.add(country.toLowerCase())) {
        countryEntries.add((
          name: country,
          countryId: pair.memory.countryId?.trim().isEmpty == true
              ? null
              : pair.memory.countryId?.trim().toUpperCase(),
        ));
      }

      final placeKey = _placeSummaryKey(pair);
      if (placeKey != null) {
        seenPlaces.add(placeKey);
      }

      final date = pair.memory.date;
      if (firstDate == null || date.isBefore(firstDate)) {
        firstDate = date;
      }
      if (lastDate == null || date.isAfter(lastDate)) {
        lastDate = date;
      }
    }

    final visibleCountries = countryEntries
        .take(_SummaryDataset.countryLimit)
        .map((entry) => entry.name)
        .toList(growable: false);
    final visibleCountryIds = countryEntries
        .take(_SummaryDataset.countryLimit)
        .map((entry) => entry.countryId)
        .toList(growable: false);
    final overflowCountryCount = math.max(
      countryEntries.length - visibleCountries.length,
      0,
    );
    final dayCount = firstDate == null || lastDate == null
        ? 0
        : lastDate.difference(firstDate).inDays + 1;
    var totalKilometers = 0.0;
    double? longestSegmentKilometers;
    String? longestSegmentLabel;
    final distancePairs = [
      for (final pair in includedPairs)
        if (pair.memory.hasCoordinates) pair,
    ];
    for (var index = 1; index < distancePairs.length; index++) {
      final previous = distancePairs[index - 1];
      final current = distancePairs[index];
      final segmentKilometers = _distanceKm(
        previous.memory.poiLat!,
        previous.memory.poiLon!,
        current.memory.poiLat!,
        current.memory.poiLon!,
      );
      totalKilometers += segmentKilometers;
      if (longestSegmentKilometers == null ||
          segmentKilometers > longestSegmentKilometers) {
        longestSegmentKilometers = segmentKilometers;
        longestSegmentLabel =
            '${_stopLabel(previous.memory, previous.step, copy)} → '
            '${_stopLabel(current.memory, current.step, copy)}';
      }
    }
    final longestStay = _computeLongestStay(includedPairs);

    return _SummaryDataset(
      visibleCountries: visibleCountries,
      visibleCountryIds: visibleCountryIds,
      overflowCountryCount: overflowCountryCount,
      dayCount: dayCount,
      memoryCount: includedPairs.length,
      photoCount: includedPairs.fold<int>(
        0,
        (total, pair) =>
            total +
            _selectedPhotoIds(
              pair.step,
              useCanonicalPhotoSelection: useCanonicalPhotoSelection,
            ).length,
      ),
      placeCount: seenPlaces.length,
      startLabel: mappedStops.isEmpty
          ? copy.startLabel
          : mappedStops.first.label,
      endLabel: mappedStops.isEmpty ? copy.finishLabel : mappedStops.last.label,
      fallbackStartLabel: copy.startLabel,
      fallbackFinishLabel: copy.finishLabel,
      totalKilometers: totalKilometers,
      firstDate: firstDate,
      lastDate: lastDate,
      totalCountryCount: countryEntries.length,
      longestSegmentKilometers: longestSegmentKilometers,
      longestSegmentLabel: longestSegmentLabel,
      longestStayDays: longestStay?.days,
      longestStayLabel: longestStay?.label,
    );
  }

  ({int days, String label})? _computeLongestStay(
    List<_TravelBookStepMemoryPair> pairs,
  ) {
    if (pairs.length < 2) return null;
    final ordered = List<_TravelBookStepMemoryPair>.from(pairs)
      ..sort((a, b) => a.memory.date.compareTo(b.memory.date));
    ({String key, String label, DateTime first, DateTime last})? current;
    ({int days, String label})? best;

    void closeCurrent() {
      final group = current;
      if (group == null) return;
      final days = group.last.difference(group.first).inDays + 1;
      if (days < 2) return;
      if (best == null || days > best!.days) {
        best = (days: days, label: group.label);
      }
    }

    for (final pair in ordered) {
      final key = _placeSummaryKey(pair);
      final label = pair.memory.placeName?.trim().isNotEmpty == true
          ? pair.memory.placeName!.trim()
          : pair.memory.countryName?.trim();
      if (key == null || label == null || label.isEmpty) {
        closeCurrent();
        current = null;
        continue;
      }
      if (current == null || current.key != key) {
        closeCurrent();
        current = (
          key: key,
          label: label,
          first: pair.memory.date,
          last: pair.memory.date,
        );
      } else {
        current = (
          key: current.key,
          label: current.label,
          first: current.first,
          last: pair.memory.date,
        );
      }
    }
    closeCurrent();
    return best;
  }

  List<String> _selectedPhotoIds(
    TravelBookEditorStepState step, {
    required bool useCanonicalPhotoSelection,
    bool legacyFallbackToAllPhotoIds = false,
  }) {
    if (useCanonicalPhotoSelection) {
      return resolveTravelBookSelectedPhotoIds(step);
    }
    // Baseline V3 must retain its historical semantics exactly. Summary
    // preview selection used all source photos as a fallback while the rest
    // of the legacy paginator treated persisted page groups as authoritative.
    // Adaptive V4 opts into one canonical policy instead.
    if (legacyFallbackToAllPhotoIds && step.includedPhotoIds.isEmpty) {
      return step.allPhotoIds;
    }
    return step.includedPhotoIds;
  }

  List<_OrderedStop> _buildOrderedStops(
    TravelBookEditorState editorState,
    Map<String, SourceMemory> memoryById,
    TravelBookEditorialCopySet copy,
  ) {
    final stops = <_OrderedStop>[];
    for (final step in editorState.steps.where((step) => step.included)) {
      final memory = memoryById[step.memoryId];
      if (memory == null || !memory.hasCoordinates) continue;
      final label = _stopLabel(memory, step, copy);
      final clusterKey =
          _placeClusterKey(
            placeId: memory.placeId,
            placeName: memory.placeName,
            poiName: memory.poiName,
            fallbackTitle: step.title,
            countryName: memory.countryName,
            countryId: memory.countryId,
            lat: memory.poiLat,
            lon: memory.poiLon,
          ) ??
          'coord:${(memory.poiLat! * 100).round()}:${(memory.poiLon! * 100).round()}';
      final stop = _OrderedStop(
        memoryId: memory.id,
        lat: memory.poiLat!,
        lon: memory.poiLon!,
        label: label,
        dateLabel: step.dateLabel,
        countryName: memory.countryName?.trim(),
        countryId: memory.countryId?.trim().toUpperCase(),
        clusterKey: clusterKey,
      );
      if (stops.isNotEmpty && stops.last.isSameRouteCluster(stop)) {
        stops[stops.length - 1] = stops.last.mergeConsecutive(stop);
        continue;
      }
      stops.add(stop);
    }
    return stops;
  }

  String _stopLabel(
    SourceMemory memory,
    TravelBookEditorStepState step,
    TravelBookEditorialCopySet copy,
  ) {
    final place = memory.placeName?.trim();
    if (place != null && place.isNotEmpty) return place;
    final poi = memory.poiName?.trim();
    if (poi != null && poi.isNotEmpty) return poi;
    return step.title.trim().isEmpty
        ? copy.unknownStopLabel
        : step.title.trim();
  }

  String? _placeSummaryKey(_TravelBookStepMemoryPair pair) {
    return _placeClusterKey(
      placeId: pair.memory.placeId,
      placeName: pair.memory.placeName,
      poiName: pair.memory.poiName,
      fallbackTitle: pair.step.title,
      countryName: pair.memory.countryName,
      countryId: pair.memory.countryId,
      lat: pair.memory.poiLat,
      lon: pair.memory.poiLon,
    );
  }

  String? _placeClusterKey({
    required String? placeId,
    required String? placeName,
    required String? poiName,
    required String fallbackTitle,
    required String? countryName,
    required String? countryId,
    required double? lat,
    required double? lon,
  }) {
    final normalizedPlaceId = _normalizeKeyPart(placeId);
    if (normalizedPlaceId != null) return 'place:$normalizedPlaceId';

    final countryPart =
        _normalizeKeyPart(countryId) ?? _normalizeKeyPart(countryName) ?? '';
    final normalizedPlaceName = _normalizeKeyPart(placeName);
    if (normalizedPlaceName != null) {
      return 'placeName:$countryPart:$normalizedPlaceName';
    }
    final normalizedPoiName = _normalizeKeyPart(poiName);
    if (normalizedPoiName != null) {
      return 'poi:$countryPart:$normalizedPoiName';
    }
    if (lat != null && lon != null && lat.isFinite && lon.isFinite) {
      // Roughly 1.1 km latitude buckets. This is only a final fallback for
      // memories without a persisted place id/name; named places above remain
      // the source of truth.
      final latBucket = (lat * 100).round();
      final lonBucket = (lon * 100).round();
      return 'coord:$latBucket:$lonBucket';
    }
    final normalizedTitle = _normalizeKeyPart(fallbackTitle);
    return normalizedTitle == null
        ? null
        : 'title:$countryPart:$normalizedTitle';
  }

  String? _normalizeKeyPart(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _formatCount(int value, String localeTag) =>
      NumberFormat.decimalPattern(localeTag).format(value);

  String _formatDistance(double kilometers, String localeTag) {
    return '${_formatCount(kilometers.round(), localeTag)} KM';
  }

  String? _formatDateRange(
    DateTime? firstDate,
    DateTime? lastDate,
    String localeTag,
  ) {
    if (firstDate == null && lastDate == null) return null;
    final first = firstDate ?? lastDate!;
    final last = lastDate ?? firstDate!;
    final formatter = DateFormat.yMMMMd(localeTag);
    if (_isSameDay(first, last)) return formatter.format(first);
    return '${formatter.format(first)} – ${formatter.format(last)}';
  }

  String? _formatCompactDateRange(
    DateTime? firstDate,
    DateTime? lastDate,
    String localeTag,
  ) {
    if (firstDate == null && lastDate == null) return null;
    final first = firstDate ?? lastDate!;
    final last = lastDate ?? firstDate!;
    final formatter = DateFormat.yMMMd(localeTag);
    if (_isSameDay(first, last)) return formatter.format(first);
    return '${formatter.format(first)} – ${formatter.format(last)}';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _degToRad(double degrees) => degrees * math.pi / 180.0;

  int _measureLineCount(String text, {required double maxWidth}) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _narrativeStyle),
      textDirection: TextDirection.ltr,
      maxLines: null,
    )..layout(maxWidth: maxWidth);
    return painter.computeLineMetrics().length;
  }

  List<String> _splitMeasuredText(String text, int lineBudget) {
    final normalized = text
        .split(RegExp(r'\n{2,}'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (normalized.isEmpty) return [text];

    final pages = <String>[];
    var current = <String>[];
    var currentLines = 0;

    for (final paragraph in normalized) {
      final paragraphLines = _measureLineCount(
        paragraph,
        maxWidth: _textOnlyWidth,
      );
      if (paragraphLines > lineBudget) {
        if (current.isNotEmpty) {
          pages.add(current.join('\n\n'));
          current = <String>[];
          currentLines = 0;
        }
        pages.addAll(_splitOversizedParagraph(paragraph, lineBudget));
        continue;
      }

      if (currentLines + paragraphLines > lineBudget && current.isNotEmpty) {
        pages.add(current.join('\n\n'));
        current = <String>[paragraph];
        currentLines = paragraphLines;
      } else {
        current.add(paragraph);
        currentLines += paragraphLines;
      }
    }

    if (current.isNotEmpty) {
      pages.add(current.join('\n\n'));
    }
    return pages;
  }

  List<String> _splitOversizedParagraph(String paragraph, int lineBudget) {
    final words = paragraph
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final pages = <String>[];
    var currentWords = <String>[];
    for (final word in words) {
      final candidate = [...currentWords, word].join(' ');
      final lines = _measureLineCount(candidate, maxWidth: _textOnlyWidth);
      if (lines > lineBudget && currentWords.isNotEmpty) {
        if (currentWords.length == 1 && pages.isNotEmpty) {
          final previous = pages.removeLast();
          pages.add('$previous ${currentWords.single}');
          currentWords = [word];
          continue;
        }
        pages.add(currentWords.join(' '));
        currentWords = [word];
      } else {
        currentWords.add(word);
      }
    }
    if (currentWords.isNotEmpty) {
      if (currentWords.length == 1 && pages.isNotEmpty) {
        final previous = pages.removeLast();
        pages.add('$previous ${currentWords.single}');
      } else {
        pages.add(currentWords.join(' '));
      }
    }
    return pages;
  }
}

class _TravelBookStepMemoryPair {
  final TravelBookEditorStepState step;
  final SourceMemory memory;

  const _TravelBookStepMemoryPair({required this.step, required this.memory});
}

class _OrderedStop {
  final String memoryId;
  final double lat;
  final double lon;
  final String label;
  final String dateLabel;
  final String? countryName;
  final String? countryId;
  final String clusterKey;
  final int visitCount;

  const _OrderedStop({
    required this.memoryId,
    required this.lat,
    required this.lon,
    required this.label,
    required this.dateLabel,
    required this.clusterKey,
    this.countryName,
    this.countryId,
    this.visitCount = 1,
  });

  bool isSameRouteCluster(_OrderedStop other) {
    return clusterKey == other.clusterKey || _isNearlySameCoordinate(other);
  }

  bool _isNearlySameCoordinate(_OrderedStop other) {
    return (lat - other.lat).abs() <= 0.01 &&
        (lon - other.lon).abs() <= 0.01 &&
        label.trim().toLowerCase() == other.label.trim().toLowerCase();
  }

  _OrderedStop mergeConsecutive(_OrderedStop other) {
    return _OrderedStop(
      memoryId: memoryId,
      lat: lat,
      lon: lon,
      label: label,
      dateLabel: dateLabel,
      countryName: countryName ?? other.countryName,
      countryId: countryId ?? other.countryId,
      clusterKey: clusterKey,
      visitCount: visitCount + other.visitCount,
    );
  }
}

class _SummaryDataset {
  static const int countryLimit = 16;

  final List<String> visibleCountries;
  final List<String?> visibleCountryIds;
  final int overflowCountryCount;
  final int totalCountryCount;
  final int dayCount;
  final int memoryCount;
  final int photoCount;
  final int placeCount;
  final String startLabel;
  final String endLabel;
  final String fallbackStartLabel;
  final String fallbackFinishLabel;
  final double totalKilometers;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final double? longestSegmentKilometers;
  final String? longestSegmentLabel;
  final int? longestStayDays;
  final String? longestStayLabel;

  bool get hasReliableRouteLabels =>
      startLabel != fallbackStartLabel &&
      endLabel != fallbackFinishLabel &&
      startLabel != endLabel;

  const _SummaryDataset({
    required this.visibleCountries,
    required this.visibleCountryIds,
    required this.overflowCountryCount,
    required this.totalCountryCount,
    required this.dayCount,
    required this.memoryCount,
    required this.photoCount,
    required this.placeCount,
    required this.startLabel,
    required this.endLabel,
    required this.fallbackStartLabel,
    required this.fallbackFinishLabel,
    required this.totalKilometers,
    this.firstDate,
    this.lastDate,
    this.longestSegmentKilometers,
    this.longestSegmentLabel,
    this.longestStayDays,
    this.longestStayLabel,
  });
}

class _StepPhotoSelection {
  final String? heroPhotoId;
  final String? supportingPhotoId;

  const _StepPhotoSelection({
    required this.heroPhotoId,
    required this.supportingPhotoId,
  });
}

String _localizedClosingTitle(String value, TravelBookEditorialCopySet copy) {
  final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (normalized.isEmpty ||
      normalized == TravelBookEditorialCopy.defaultClosingPageTitle) {
    return copy.defaultClosingPageTitle;
  }
  return normalized;
}

String _localizedClosingReflection(
  String value,
  TravelBookEditorialCopySet copy,
) {
  final normalized = value
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .join('\n')
      .trim();
  if (normalized.isEmpty ||
      normalized == TravelBookEditorialCopy.defaultClosingReflectionText) {
    return copy.defaultClosingReflectionText;
  }
  return normalized;
}

class _ScoredPhoto {
  final String photoId;
  final double heroScore;
  final double supportScore;

  const _ScoredPhoto({
    required this.photoId,
    required this.heroScore,
    required this.supportScore,
  });
}
