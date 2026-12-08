import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/content_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/services/localized_content_service.dart';
import '../../../core/services/gallery_service.dart';
import '../../travel_book_v2/application/travel_book_photo_metrics_service.dart';

class GalleryPhotoSection {
  final DateTime month;
  final List<GalleryPhoto> photos;

  const GalleryPhotoSection({required this.month, required this.photos});

  GalleryPhotoSection copyWith({DateTime? month, List<GalleryPhoto>? photos}) {
    return GalleryPhotoSection(
      month: month ?? this.month,
      photos: photos ?? this.photos,
    );
  }
}

class GalleryPaginationState {
  final GalleryFilterState filter;
  final List<GalleryPhoto> photos;
  final List<GalleryPhotoSection> sections;
  final bool isInitialLoading;
  final bool isLoadingMore;
  final bool hasMore;

  /// Presentation-safe failure state. Technical exceptions are intentionally
  /// not retained because the UI only needs to decide whether to show its
  /// localized error surface.
  final bool hasError;

  const GalleryPaginationState({
    required this.filter,
    required this.photos,
    required this.sections,
    required this.isInitialLoading,
    required this.isLoadingMore,
    required this.hasMore,
    required this.hasError,
  });

  factory GalleryPaginationState.initial({required GalleryFilterState filter}) {
    return GalleryPaginationState(
      filter: filter,
      photos: const <GalleryPhoto>[],
      sections: const <GalleryPhotoSection>[],
      isInitialLoading: false,
      isLoadingMore: false,
      hasMore: true,
      hasError: false,
    );
  }

  GalleryPaginationState copyWith({
    GalleryFilterState? filter,
    List<GalleryPhoto>? photos,
    List<GalleryPhotoSection>? sections,
    bool? isInitialLoading,
    bool? isLoadingMore,
    bool? hasMore,
    bool? hasError,
    bool clearError = false,
  }) {
    return GalleryPaginationState(
      filter: filter ?? this.filter,
      photos: photos ?? this.photos,
      sections: sections ?? this.sections,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      hasError: clearError ? false : hasError ?? this.hasError,
    );
  }
}

class GalleryFilterNotifier extends Notifier<GalleryFilterState> {
  @override
  GalleryFilterState build() => const GalleryFilterState.all();

  void clear() {
    state = const GalleryFilterState.all();
  }

  void syncRouteFilter(GalleryFilterState next) {
    if (state == next) return;
    state = next;
  }

  void setCountry(String id) {
    state = GalleryFilterState(countryId: id);
  }

  void setPlace(String id) {
    state = GalleryFilterState(placeId: id);
  }

  void setPoi(String id) {
    state = GalleryFilterState(poiId: id);
  }

  void setTrip(String id) {
    state = GalleryFilterState(tripId: id);
  }
}

final galleryFilterProvider =
    NotifierProvider<GalleryFilterNotifier, GalleryFilterState>(
      GalleryFilterNotifier.new,
    );

/// Joined gallery rows are not represented by a single Drift DAO stream.
/// Expose one narrow change signal so every gallery surface can refresh from
/// the same committed database change without rebuilding [AppDatabase].
final galleryProjectionUpdatesProvider = StreamProvider.autoDispose<void>((
  ref,
) {
  ref.watch(userGeoRevisionProvider);
  return ref.watch(galleryServiceProvider).watchProjectionChanges();
});

class GalleryViewerLinkState {
  final bool isOpen;
  final String? activePhotoId;
  final String? sourceReadyPhotoId;

  const GalleryViewerLinkState({
    required this.isOpen,
    required this.activePhotoId,
    required this.sourceReadyPhotoId,
  });

  const GalleryViewerLinkState.idle()
    : isOpen = false,
      activePhotoId = null,
      sourceReadyPhotoId = null;
}

class GalleryViewerLinkNotifier extends Notifier<GalleryViewerLinkState> {
  @override
  GalleryViewerLinkState build() => const GalleryViewerLinkState.idle();

  void open(String photoId) {
    final normalized = photoId.trim();
    if (normalized.isEmpty) return;
    state = GalleryViewerLinkState(
      isOpen: true,
      activePhotoId: normalized,
      sourceReadyPhotoId: null,
    );
  }

  void select(String photoId) {
    final normalized = photoId.trim();
    if (normalized.isEmpty || state.activePhotoId == normalized) return;
    state = GalleryViewerLinkState(
      isOpen: true,
      activePhotoId: normalized,
      sourceReadyPhotoId: null,
    );
  }

  void markSourceReady(String photoId) {
    final normalized = photoId.trim();
    if (!state.isOpen || state.activePhotoId != normalized) return;
    if (state.sourceReadyPhotoId == normalized) return;
    state = GalleryViewerLinkState(
      isOpen: true,
      activePhotoId: normalized,
      sourceReadyPhotoId: normalized,
    );
  }

  void close() {
    if (!state.isOpen && state.activePhotoId == null) return;
    state = const GalleryViewerLinkState.idle();
  }
}

final galleryViewerLinkProvider =
    NotifierProvider<GalleryViewerLinkNotifier, GalleryViewerLinkState>(
      GalleryViewerLinkNotifier.new,
    );

class GalleryPaginationNotifier extends Notifier<GalleryPaginationState> {
  static const _pageSize = 96;

  late final GalleryService _galleryService;
  late final TravelBookPhotoMetricsService _photoMetricsService;
  bool _didScheduleInitialLoad = false;
  int _requestToken = 0;
  Timer? _databaseRefreshDebounce;

  @override
  GalleryPaginationState build() {
    _galleryService = ref.read(galleryServiceProvider);
    _photoMetricsService = ref.read(travelBookPhotoMetricsServiceProvider);

    ref.listen<GalleryFilterState>(galleryFilterProvider, (previous, next) {
      if (previous == next) return;
      unawaited(refresh(filterOverride: next));
    });
    ref.listen<AsyncValue<void>>(galleryProjectionUpdatesProvider, (
      previous,
      next,
    ) {
      if (!next.hasValue) return;
      _scheduleDatabaseRefresh();
    });
    ref.onDispose(() => _databaseRefreshDebounce?.cancel());

    final initialFilter = ref.read(galleryFilterProvider);
    if (!_didScheduleInitialLoad) {
      _didScheduleInitialLoad = true;
      Future.microtask(() => refresh(filterOverride: initialFilter));
    }

    return GalleryPaginationState.initial(filter: initialFilter);
  }

  void _scheduleDatabaseRefresh() {
    _databaseRefreshDebounce?.cancel();
    _databaseRefreshDebounce = Timer(const Duration(milliseconds: 80), () {
      _databaseRefreshDebounce = null;
      unawaited(refresh());
    });
  }

  Future<void> refresh({GalleryFilterState? filterOverride}) async {
    final GalleryFilterState filter =
        filterOverride ?? ref.read(galleryFilterProvider);
    final token = ++_requestToken;
    final staleState = state;
    state = staleState.photos.isEmpty
        ? GalleryPaginationState.initial(
            filter: filter,
          ).copyWith(isInitialLoading: true)
        : staleState.copyWith(
            filter: filter,
            isInitialLoading: true,
            isLoadingMore: false,
            clearError: true,
          );

    try {
      final rawPage = await _galleryService.getPhotos(
        filter: filter,
        limit: _pageSize,
      );
      final page = GalleryPhotoPage(
        photos: await _ensureDimensions(rawPage.photos),
        hasMore: rawPage.hasMore,
        nextCursor: rawPage.nextCursor,
      );
      if (token != _requestToken) return;
      final deduped = _dedupeByPhotoId(page.photos);
      state = GalleryPaginationState(
        filter: filter,
        photos: deduped,
        sections: _buildSections(const <GalleryPhotoSection>[], deduped),
        isInitialLoading: false,
        isLoadingMore: false,
        hasMore: page.hasMore,
        hasError: false,
      );
    } catch (_) {
      if (token != _requestToken) return;
      state = staleState.photos.isEmpty
          ? GalleryPaginationState.initial(
              filter: filter,
            ).copyWith(isInitialLoading: false, hasMore: false, hasError: true)
          : staleState.copyWith(
              filter: filter,
              isInitialLoading: false,
              isLoadingMore: false,
              hasMore: false,
              hasError: true,
            );
    }
  }

  Future<void> loadMore() async {
    if (state.isInitialLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }

    final token = ++_requestToken;
    final current = state;
    state = current.copyWith(isLoadingMore: true, clearError: true);

    try {
      final rawPage = await _galleryService.getPhotos(
        filter: current.filter,
        limit: _pageSize,
        cursor: current.photos.isEmpty
            ? null
            : GalleryCursor.after(current.photos.last),
      );
      final page = GalleryPhotoPage(
        photos: await _ensureDimensions(rawPage.photos),
        hasMore: rawPage.hasMore,
        nextCursor: rawPage.nextCursor,
      );
      if (token != _requestToken) return;

      final uniqueNewPhotos = _uniqueNewPhotos(current.photos, page.photos);
      final mergedPhotos = <GalleryPhoto>[
        ...current.photos,
        ...uniqueNewPhotos,
      ];
      state = current.copyWith(
        photos: mergedPhotos,
        sections: _buildSections(current.sections, uniqueNewPhotos),
        isLoadingMore: false,
        hasMore: page.hasMore,
        clearError: true,
      );
    } catch (_) {
      if (token != _requestToken) return;
      state = current.copyWith(isLoadingMore: false, hasError: true);
    }
  }

  void preloadAround(int index) {
    if (!state.hasMore) return;
    if (index < state.photos.length - 10) return;
    unawaited(loadMore());
  }

  Future<List<GalleryPhoto>> _ensureDimensions(
    List<GalleryPhoto> photos,
  ) async {
    final missing = photos.where((photo) => !photo.hasDimensions).toList();
    if (missing.isEmpty) return photos;

    final metrics = await _photoMetricsService.ensureMetrics(
      missing
          .map(
            (photo) => (
              photoId: photo.photoId,
              localPath: photo.localPath,
              thumbnailPath: photo.thumbnailPath,
            ),
          )
          .toList(growable: false),
    );
    return photos
        .map((photo) {
          if (photo.hasDimensions) return photo;
          final metric = metrics[photo.photoId];
          if (metric == null || metric.width <= 0 || metric.height <= 0) {
            return photo;
          }
          return photo.copyWithDimensions(
            width: metric.width,
            height: metric.height,
          );
        })
        .toList(growable: false);
  }

  List<GalleryPhoto> _uniqueNewPhotos(
    List<GalleryPhoto> currentPhotos,
    List<GalleryPhoto> incomingPhotos,
  ) {
    final uniquePhotos = <GalleryPhoto>[];
    final seenIds = currentPhotos.map((photo) => photo.photoId).toSet();
    for (final photo in incomingPhotos) {
      if (seenIds.add(photo.photoId)) {
        uniquePhotos.add(photo);
      }
    }
    return uniquePhotos;
  }

  List<GalleryPhoto> _dedupeByPhotoId(List<GalleryPhoto> photos) {
    final uniquePhotos = <GalleryPhoto>[];
    final seenIds = <String>{};
    for (final photo in photos) {
      if (seenIds.add(photo.photoId)) {
        uniquePhotos.add(photo);
      }
    }
    return uniquePhotos;
  }

  List<GalleryPhotoSection> _buildSections(
    List<GalleryPhotoSection> currentSections,
    List<GalleryPhoto> incomingPhotos,
  ) {
    if (incomingPhotos.isEmpty) {
      return currentSections;
    }

    final sections = currentSections
        .map(
          (section) => GalleryPhotoSection(
            month: section.month,
            photos: List<GalleryPhoto>.from(section.photos),
          ),
        )
        .toList(growable: true);

    for (final photo in incomingPhotos) {
      final month = DateTime(photo.memoryDate.year, photo.memoryDate.month);
      if (sections.isNotEmpty && _isSameMonth(sections.last.month, month)) {
        sections.last.photos.add(photo);
      } else {
        sections.add(
          GalleryPhotoSection(month: month, photos: <GalleryPhoto>[photo]),
        );
      }
    }

    return sections
        .map(
          (section) => GalleryPhotoSection(
            month: section.month,
            photos: List<GalleryPhoto>.unmodifiable(section.photos),
          ),
        )
        .toList(growable: false);
  }

  bool _isSameMonth(DateTime left, DateTime right) {
    return left.year == right.year && left.month == right.month;
  }
}

final galleryPaginationProvider =
    NotifierProvider<GalleryPaginationNotifier, GalleryPaginationState>(
      GalleryPaginationNotifier.new,
    );

final galleryPhotosProvider = Provider<List<GalleryPhoto>>((ref) {
  return ref.watch(galleryPaginationProvider).photos;
});

final gallerySectionsProvider = Provider<List<GalleryPhotoSection>>((ref) {
  return ref.watch(galleryPaginationProvider).sections;
});

final gallerySelectedFilterOptionProvider =
    StreamProvider.autoDispose<GalleryFilterOption?>((ref) async* {
      final filter = ref.watch(galleryFilterProvider);
      final service = ref.watch(galleryServiceProvider);
      yield await service.resolveSelectedFilter(filter);
      await for (final _ in service.watchProjectionChanges()) {
        yield await service.resolveSelectedFilter(filter);
      }
    });

final galleryLocalizedSelectedFilterOptionProvider = StreamProvider.autoDispose
    .family<GalleryFilterOption?, Locale>((ref, locale) async* {
      final filter = ref.watch(galleryFilterProvider);
      final service = ref.watch(galleryServiceProvider);
      final localized = ref.watch(localizedContentServiceProvider);

      Future<GalleryFilterOption?> load() async {
        final option = await service.resolveSelectedFilter(filter);
        if (option == null) return null;
        return _localizeGalleryFilterOption(
          option,
          type: filter.activeType,
          locale: locale,
          localized: localized,
        );
      }

      yield await load();
      await for (final _ in service.watchProjectionChanges()) {
        yield await load();
      }
    });

final galleryFilterOptionsProvider = StreamProvider.autoDispose
    .family<List<GalleryFilterOption>, GalleryFilterType>((ref, type) async* {
      final service = ref.watch(galleryServiceProvider);
      yield await service.getFilterOptions(type);
      await for (final _ in service.watchProjectionChanges()) {
        yield await service.getFilterOptions(type);
      }
    });

class GalleryLocalizedFilterOptionsRequest {
  final GalleryFilterType type;
  final Locale locale;

  const GalleryLocalizedFilterOptionsRequest({
    required this.type,
    required this.locale,
  });

  @override
  bool operator ==(Object other) {
    return other is GalleryLocalizedFilterOptionsRequest &&
        other.type == type &&
        other.locale == locale;
  }

  @override
  int get hashCode => Object.hash(type, locale);
}

final galleryLocalizedFilterOptionsProvider = StreamProvider.autoDispose
    .family<List<GalleryFilterOption>, GalleryLocalizedFilterOptionsRequest>((
      ref,
      request,
    ) async* {
      final service = ref.watch(galleryServiceProvider);
      final localized = ref.watch(localizedContentServiceProvider);

      Future<List<GalleryFilterOption>> load() async {
        final options = await service.getFilterOptions(request.type);
        return Future.wait(
          options.map(
            (option) => _localizeGalleryFilterOption(
              option,
              type: request.type,
              locale: request.locale,
              localized: localized,
            ),
          ),
        );
      }

      yield await load();
      await for (final _ in service.watchProjectionChanges()) {
        yield await load();
      }
    });

Future<GalleryFilterOption> _localizeGalleryFilterOption(
  GalleryFilterOption option, {
  required GalleryFilterType? type,
  required Locale locale,
  required LocalizedContentService localized,
}) async {
  if (type == null) return option;

  final localizedCountry = option.countryId == null
      ? null
      : localized.countryDisplayNameByCode(
          option.countryId!,
          locale,
          fallbackName: option.subtitle,
        );

  return switch (type) {
    GalleryFilterType.country => option.copyWith(
      title: localized.countryDisplayNameByCode(
        option.id,
        locale,
        fallbackName: option.title,
      ),
    ),
    GalleryFilterType.place => option.copyWith(
      title: await localized.resolvePlaceDisplayNameById(
        option.id,
        locale,
        fallbackName: option.title,
      ),
      subtitle: localizedCountry ?? option.subtitle,
    ),
    GalleryFilterType.poi => option.copyWith(
      title: await localized.resolvePoiDisplayNameById(
        option.id,
        locale,
        fallbackName: option.title,
      ),
      subtitle: await _localizedPoiSubtitle(
        option,
        locale: locale,
        localized: localized,
        localizedCountry: localizedCountry,
        fallbackSubtitle: option.subtitle,
      ),
    ),
    GalleryFilterType.trip => option,
  };
}

Future<String?> _localizedPoiSubtitle(
  GalleryFilterOption option, {
  required Locale locale,
  required LocalizedContentService localized,
  required String? localizedCountry,
  required String? fallbackSubtitle,
}) async {
  final place = option.placeId == null
      ? null
      : await localized.resolvePlaceDisplayNameById(option.placeId!, locale);
  final parts = [place, localizedCountry]
      .whereType<String>()
      .where((part) => part.trim().isNotEmpty)
      .toList(growable: false);
  return parts.isEmpty ? fallbackSubtitle : parts.join(' • ');
}
