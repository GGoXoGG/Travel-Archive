import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/geography/vnext/geo_models.dart';
import 'database_providers.dart';
import 'geographic_providers.dart';

/// Immutable geographic truth comes from the VNext package worker. Existing
/// screens use Country/TravelDestination/Poi projections, but those DTOs are
/// never inserted into the mutable user database.
final allCountriesProvider = FutureProvider<List<Country>>((ref) async {
  ref.watch(countryUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  return repository.countries();
});

/// Country rows used by Atlas. For older or partial geographic packages this
/// can include fallback route targets absent from the core catalog.
final atlasCountriesProvider = FutureProvider<List<Country>>((ref) async {
  ref.watch(countryUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  return repository.atlasCountries();
});

final visitedCountriesProvider = FutureProvider<List<Country>>((ref) async {
  final rows = await ref.watch(allCountriesProvider.future);
  return rows.where((row) => row.status == 'visited').toList(growable: false);
});

final searchSuggestionDestinationsProvider =
    FutureProvider<List<TravelDestination>>((ref) async {
      ref.watch(destinationUserGeoRevisionProvider);
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      return repository.destinationSuggestions();
    });

final countryProvider = FutureProvider.family<Country?, String>((
  ref,
  id,
) async {
  ref.watch(countryUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  return repository.country(id);
});

final destinationsByCountryProvider =
    FutureProvider.family<List<TravelDestination>, String>((
      ref,
      countryId,
    ) async {
      ref.watch(destinationUserGeoRevisionProvider);
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      return repository.destinations(countryId);
    });

final admin1DestinationsProvider =
    FutureProvider.family<List<TravelDestination>, String>((
      ref,
      countryId,
    ) async {
      final destinations = await ref.watch(
        destinationsByCountryProvider(countryId).future,
      );
      return destinations
          .where((destination) => destination.adminLevel == 1)
          .toList(growable: false);
    });

final destinationProvider = FutureProvider.family<TravelDestination?, String>((
  ref,
  id,
) async {
  ref.watch(destinationUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  return repository.destination(id);
});

final geoEntityMetricsProvider =
    FutureProvider.family<GeoEntityMetrics, ({GeoEntityKind kind, String id})>((
      ref,
      args,
    ) async {
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      return repository.immutableEntityMetrics(args.kind, args.id);
    });

final poisByDestinationProvider = FutureProvider.family<List<Poi>, String>((
  ref,
  destinationId,
) async {
  ref.watch(poiUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  return repository.poisForDestination(destinationId);
});

final poisByCountryProvider = FutureProvider.family<List<Poi>, String>((
  ref,
  countryId,
) async {
  ref.watch(poiUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  return repository.poisForCountry(countryId);
});

/// Local availability check used by Quick Memory while a destination projection
/// is loading. Locale remains in the key so locale switches invalidate stale work.
final quickMemoryPoiAvailabilityProvider = FutureProvider.autoDispose
    .family<int, ({String placeId, String languageCode})>((ref, args) async {
      // Custom-POI membership is mutable, but favorite/visited/planned state is
      // irrelevant to simple availability. Avoid hydrating the full City user
      // overlay merely to answer whether there is anything to pick.
      ref.watch(customPoiRevisionProvider);
      final userStore = ref.watch(userGeoStoreProvider);
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      final referenceFuture = repository.immutableDestinationMapSet(
        args.placeId,
        limit: 500,
      );
      final identityFuture = repository.destinationIdentitySet(args.placeId);
      final identities = await identityFuture;
      final userFuture = userStore.userPoisForDestinations(identities);
      final reference = await referenceFuture;
      final users = await userFuture;
      return reference.length + users.length;
    });

final poiProvider = FutureProvider.family<Poi, String>((ref, id) async {
  ref.watch(poiUserGeoRevisionProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  final poi = await repository.poi(id);
  if (poi == null) throw StateError('Unknown POI stable id: $id');
  return poi;
});

final memoriesByPoiProvider = StreamProvider.family<List<MemoryEntry>, String>((
  ref,
  poiId,
) async* {
  // memory_geo_links is raw V1 SQL and is not a generated Drift table.
  // Re-subscribe after a geo-evidence commit so relink/restore operations
  // are visible even when the memory_entries row itself did not change.
  // Resolve redirect aliases once through the activation-scoped immutable
  // redirect index so historical links survive catalog rekeys.
  ref.watch(poiUserGeoRevisionProvider);
  final memoryDao = ref.watch(memoryDaoProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  final identities = await repository.poiIdentitySet(poiId);
  yield* memoryDao.watchMemoriesByPoiIds(identities);
});

final photosByMemoryProvider = StreamProvider.family<List<Photo>, String>(
  (ref, memoryId) => ref.watch(memoryDaoProvider).watchPhotosByMemory(memoryId),
);
