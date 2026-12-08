import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/geographic_providers.dart';
import '../../../core/geography/vnext/geo_models.dart';
import '../../../core/map_engine/style/city_disclosure_scale.dart';
import '../../../core/services/localized_content_service.dart';
import '../../../core/utils/city_surface_v2_debug.dart';
import '../domain/place_map_view_state.dart';
import '../domain/poi_display.dart';
import '../domain/poi_surface_policy.dart';
import 'poi_display_name_resolver.dart';

class PlaceMapViewStateArgs {
  final String countryId;
  final String placeId;
  final String? admin1Code;
  final String routeInstanceId;
  final String languageCode;
  const PlaceMapViewStateArgs({
    required this.countryId,
    required this.placeId,
    this.admin1Code,
    required this.routeInstanceId,
    required this.languageCode,
  });

  @override
  bool operator ==(Object other) {
    return other is PlaceMapViewStateArgs &&
        other.countryId == countryId &&
        other.placeId == placeId &&
        other.admin1Code == admin1Code &&
        other.routeInstanceId == routeInstanceId &&
        other.languageCode == languageCode;
  }

  @override
  int get hashCode => Object.hash(
    countryId,
    placeId,
    admin1Code,
    routeInstanceId,
    languageCode,
  );
}

final poiSurfacePolicyProvider = Provider<PoiSurfacePolicy>((ref) {
  return const PoiSurfacePolicy();
});

class ActivePlaceMapRoute {
  final String countryId;
  final String placeId;
  final String routeInstanceId;

  const ActivePlaceMapRoute({
    required this.countryId,
    required this.placeId,
    required this.routeInstanceId,
  });

  bool matches(PlaceMapViewStateArgs args) {
    return countryId == args.countryId &&
        placeId == args.placeId &&
        routeInstanceId == args.routeInstanceId;
  }

  @override
  bool operator ==(Object other) {
    return other is ActivePlaceMapRoute &&
        other.countryId == countryId &&
        other.placeId == placeId &&
        other.routeInstanceId == routeInstanceId;
  }

  @override
  int get hashCode => Object.hash(countryId, placeId, routeInstanceId);
}

class ActivePlaceMapRouteNotifier extends Notifier<ActivePlaceMapRoute?> {
  @override
  ActivePlaceMapRoute? build() => null;

  void setActive(ActivePlaceMapRoute route) {
    if (state == route) return;
    state = route;
  }

  void clearIfActive(ActivePlaceMapRoute route) {
    if (state == route) state = null;
  }
}

final activePlaceMapRouteProvider =
    NotifierProvider<ActivePlaceMapRouteNotifier, ActivePlaceMapRoute?>(
      ActivePlaceMapRouteNotifier.new,
    );

class DisposedPlaceMapRouteRegistry {
  final int maxEntries;
  final Duration ttl;
  final DateTime Function() _clock;
  final LinkedHashMap<String, DateTime> _entries =
      LinkedHashMap<String, DateTime>();

  DisposedPlaceMapRouteRegistry({
    this.maxEntries = 256,
    this.ttl = const Duration(minutes: 20),
    DateTime Function()? clock,
  }) : assert(maxEntries > 0),
       _clock = clock ?? DateTime.now;

  int get length {
    _prune();
    return _entries.length;
  }

  void markDisposed(String routeInstanceId) {
    _prune();
    _entries.remove(routeInstanceId);
    _entries[routeInstanceId] = _clock();
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  bool contains(String routeInstanceId) {
    _prune();
    return _entries.containsKey(routeInstanceId);
  }

  void _prune() {
    final cutoff = _clock().subtract(ttl);
    final expired = _entries.entries
        .where((entry) => entry.value.isBefore(cutoff))
        .map((entry) => entry.key)
        .toList(growable: false);
    for (final key in expired) {
      _entries.remove(key);
    }
  }
}

final disposedPlaceMapRoutes = DisposedPlaceMapRouteRegistry();

class _PlaceMapCoreDataset {
  final GeoDestination? destination;
  final List<GeoPoiMapItem> pois;

  const _PlaceMapCoreDataset(this.destination, this.pois);
}

final _placeMapCoreDatasetProvider = FutureProvider.autoDispose
    .family<_PlaceMapCoreDataset, String>((ref, destinationId) async {
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      final destinationFuture = repository.immutableDestination(destinationId);
      final poisFuture = repository.immutableDestinationMapSet(
        destinationId,
        limit: CityDisclosureScale.referenceSourceCap,
      );
      final destination = await destinationFuture;
      final pois = await poisFuture;
      return _PlaceMapCoreDataset(destination, pois);
    });

final placeMapViewStateProvider = StreamProvider.autoDispose
    .family<PlaceMapViewState, PlaceMapViewStateArgs>((ref, args) async* {
      if (disposedPlaceMapRoutes.contains(args.routeInstanceId)) return;

      var cancelled = false;
      ref.onDispose(() {
        cancelled = true;
        citySurfaceV2Log(
          'viewState disposed place=${args.placeId} '
          'instance=${args.routeInstanceId}',
        );
      });

      final activeRoute = ref.watch(activePlaceMapRouteProvider);
      if (activeRoute == null) {
        yield PlaceMapViewState(
          place: null,
          pois: const <PoiDisplay>[],
          surfacePois: const <PoiDisplay>[],
          filteredPois: const <PoiDisplay>[],
          visiblePois: const <PoiDisplay>[],
          localizedNames: const <String, String>{},
          filter: const PlaceMapFilterState(),
          isLoading: true,
        );
        return;
      }
      if (!activeRoute.matches(args)) return;

      // Subscribe before the first async gap. A user-state commit during
      // immutable City preparation restarts only this overlay projection; the
      // core request itself is in-flight de-duplicated by the repository.
      ref.watch(destinationUserGeoRevisionProvider);
      ref.watch(poiUserGeoRevisionProvider);
      final coreFuture = ref.watch(
        _placeMapCoreDatasetProvider(args.placeId).future,
      );
      final repositoryFuture = ref.watch(geoEntityRepositoryProvider.future);
      final core = await coreFuture;
      final repository = await repositoryFuture;
      if (cancelled) return;
      final destination = core.destination;
      if (destination == null) {
        yield PlaceMapViewState.notFound(filter: const PlaceMapFilterState());
        return;
      }
      final placeFuture = repository.projectDestination(destination);
      final poisFuture = repository.projectDestinationPois(
        args.placeId,
        core.pois,
      );
      final place = await placeFuture;
      final pois = await poisFuture;
      if (cancelled) return;
      final resolver = ref.read(poiDisplayNameResolverProvider);
      final policy = ref.read(poiSurfacePolicyProvider);
      const filter = PlaceMapFilterState();
      final displays = resolver.resolvePois(
        pois,
        languageCode: args.languageCode,
        editorialRanks: <String, int>{
          for (final poi in core.pois) poi.stableId: poi.displayRank,
        },
      );
      final surfacePois = policy.surfacePois(place: place, pois: displays);
      final state = PlaceMapViewState(
        place: place,
        pois: displays,
        surfacePois: surfacePois,
        filteredPois: surfacePois,
        visiblePois: surfacePois,
        localizedNames: {for (final poi in displays) poi.id: poi.displayName},
        filter: filter,
      );
      citySurfaceV2LogThrottled(
        'viewState:${place.id}:${args.languageCode}:${pois.length}:vnext',
        () =>
            'viewState place=${place.id} locale=${args.languageCode} '
            'rows=${pois.length} surface=${surfacePois.length} source=vnext',
      );
      yield state;
    });

PlaceMapViewState derivePlaceMapViewState({
  required PlaceMapViewState canonical,
  required PlaceMapFilterState filter,
  required PoiSurfacePolicy policy,
  required LocalizedContentService localizedContent,
}) {
  if (canonical.isNotFound || canonical.isLoading) {
    return canonical.copyWith(filter: filter);
  }
  final filtered = policy.applyFilter(
    pois: canonical.surfacePois,
    filter: filter,
    localizedContent: localizedContent,
  );
  return canonical.copyWith(
    filter: filter,
    filteredPois: filtered,
    visiblePois: filtered,
  );
}
