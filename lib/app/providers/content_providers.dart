import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/geographic_content/geographic_content_repository.dart';
import '../../core/geography/vnext/geo_models.dart';
import '../../core/poi_content/poi_content_repository.dart';
import '../../core/poi_content/poi_content_store.dart';
import '../../core/poi_content/poi_media_disk_cache.dart';
import '../../core/poi_content/wikimedia_commons_service.dart';
import '../../core/services/localized_content_service.dart';
import '../../core/services/poi_description_service.dart';
import '../../core/services/poi_match_service.dart';
import 'geographic_providers.dart';

final poiMatchServiceProvider = Provider<PoiMatchService>((ref) {
  return PoiMatchService(
    repositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
    userStore: ref.watch(userGeoStoreProvider),
  );
});

final poiDescriptionServiceProvider = Provider<PoiDescriptionService>((ref) {
  return PoiDescriptionService(
    detailLoader: (stableId) async => (await ref.read(
      geoEntityRepositoryProvider.future,
    )).immutablePoiDetail(stableId),
    activeLocaleLoader: () async =>
        (await ref.read(geoEntityRepositoryProvider.future)).activation.locale,
    userStore: ref.watch(userGeoStoreProvider),
  );
});

final poiContentStoreProvider = Provider<PoiContentStore>((ref) {
  final store = PoiContentStore();
  ref.onDispose(store.close);
  return store;
});

final wikimediaCommonsServiceProvider = Provider<WikimediaCommonsService>((
  ref,
) {
  final service = WikimediaCommonsService();
  ref.onDispose(service.dispose);
  return service;
});

final poiMediaDiskCacheProvider = Provider<PoiMediaDiskCache>((ref) {
  final cache = PoiMediaDiskCache(ref.watch(poiContentStoreProvider));
  ref.onDispose(cache.dispose);
  return cache;
});

final poiContentRepositoryProvider = Provider<PoiContentRepository>((ref) {
  return PoiContentRepository(
    store: ref.watch(poiContentStoreProvider),
    commons: ref.watch(wikimediaCommonsServiceProvider),
    detailLoader: (stableId) async => (await ref.read(
      geoEntityRepositoryProvider.future,
    )).immutablePoiDetail(stableId),
  );
});

final geographicContentRepositoryProvider =
    Provider<GeographicContentRepository>((ref) {
      return GeographicContentRepository(
        store: ref.watch(poiContentStoreProvider),
        commons: ref.watch(wikimediaCommonsServiceProvider),
        detailLoader: (kind, stableId) async => (await ref.read(
          geoEntityRepositoryProvider.future,
        )).immutableEntityDetail(kind, stableId),
      );
    });

final geographicContentProvider = StreamProvider.autoDispose
    .family<
      GeographicContentBundle,
      ({GeoEntityKind kind, String id, String languageCode})
    >((ref, args) async* {
      final repository = ref.watch(geographicContentRepositoryProvider);
      final locale = Locale(args.languageCode);
      final cached = await repository.readCached(
        kind: args.kind,
        id: args.id,
        locale: locale,
      );
      if (cached != null) yield cached;
      yield await repository.load(kind: args.kind, id: args.id, locale: locale);
    });

final localizedContentServiceProvider = Provider<LocalizedContentService>((
  ref,
) {
  return LocalizedContentService(
    poiDescriptionService: ref.watch(poiDescriptionServiceProvider),
    geoRepositoryLoader: () => ref.read(geoEntityRepositoryProvider.future),
  );
});

final localizedPlaceNameProvider =
    StreamProvider.family<
      String,
      ({TravelDestination place, String languageCode})
    >((ref, args) async* {
      // VNext repository projections are already current-locale -> English.
      yield args.place.name;
    });

final localizedPlaceNameByIdProvider =
    StreamProvider.family<
      String,
      ({String placeId, String fallbackName, String languageCode})
    >((ref, args) async* {
      final repo = await ref.watch(geoEntityRepositoryProvider.future);
      final place = await repo.immutableDestination(args.placeId);
      final name = place?.name.trim();
      yield name?.isNotEmpty == true
          ? name!
          : args.fallbackName.trim().isNotEmpty
          ? args.fallbackName.trim()
          : args.placeId;
    });

final localizedPoiNameProvider =
    StreamProvider.family<String, ({Poi poi, String languageCode})>((
      ref,
      args,
    ) async* {
      yield args.poi.name;
    });

final localizedPoiNameByIdProvider =
    StreamProvider.family<
      String,
      ({String poiId, String fallbackName, String languageCode})
    >((ref, args) async* {
      final repo = await ref.watch(geoEntityRepositoryProvider.future);
      final poi = await repo.immutablePoiDetail(args.poiId);
      final name = poi?.poi.name.trim();
      yield name?.isNotEmpty == true
          ? name!
          : args.fallbackName.trim().isNotEmpty
          ? args.fallbackName.trim()
          : args.poiId;
    });

final localizedPoiNamesForPlaceProvider =
    StreamProvider.family<
      Map<String, String>,
      ({String placeId, String languageCode})
    >((ref, args) async* {
      // Names are immutable for the active locale generation. Avoid hydrating
      // favorite/planned/visited state just to paint a filter/list label, while
      // still including mutable custom-POI membership and names.
      ref.watch(customPoiRevisionProvider);
      final userStore = ref.watch(userGeoStoreProvider);
      final repo = await ref.watch(geoEntityRepositoryProvider.future);
      final referenceFuture = repo.immutableDestinationMapSet(
        args.placeId,
        limit: 500,
      );
      final identities = await repo.destinationIdentitySet(args.placeId);
      final userFuture = userStore.userPoisForDestinations(identities);
      final reference = await referenceFuture;
      final users = await userFuture;
      yield <String, String>{
        for (final poi in reference) poi.stableId: poi.name,
        for (final poi in users) poi.id: poi.name,
      };
    });

final localizedPoiProvider =
    StreamProvider.family<Poi, ({String poiId, String languageCode})>((
      ref,
      args,
    ) async* {
      ref.watch(poiUserGeoRevisionProvider);
      final repo = await ref.watch(geoEntityRepositoryProvider.future);
      final poi = await repo.poi(args.poiId);
      if (poi == null) throw StateError('POI not found: ${args.poiId}');
      yield poi;
    });
