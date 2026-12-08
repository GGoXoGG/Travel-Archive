import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/geography/vnext/geo_entity_repository.dart';
import '../../core/geography/vnext/geo_package_locator.dart';
import '../../core/geography/vnext/geo_package_manager.dart';
import '../../core/geography/vnext/user_geo_store.dart';
import '../../core/database/app_database.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

final geoPackageLocatorProvider = Provider<GeoPackageLocator>(
  (ref) => const PlatformGeoPackageLocator(),
);
final geoPackageManagerProvider = Provider<GeoPackageManager>((ref) {
  final m = GeoPackageManager(
    locator: ref.watch(geoPackageLocatorProvider),
    preferences: ref.watch(sharedPreferencesProvider),
  );
  ref.onDispose(() => unawaited(m.close()));
  return m;
});
final geoActivationProvider = FutureProvider<GeoPackageActivation>((ref) async {
  final locale = ref.watch(resolvedAppLocaleProvider).languageCode;
  return ref.watch(geoPackageManagerProvider).activate(locale);
});
final userGeoStoreProvider = Provider<UserGeoStore>(
  (ref) => UserGeoStore(ref.watch(databaseProvider)),
);
final geoEntityRepositoryProvider = FutureProvider<GeoEntityRepository>(
  (ref) async => GeoEntityRepository(
    activation: await ref.watch(geoActivationProvider.future),
    userStore: ref.watch(userGeoStoreProvider),
  ),
);

final userGeoRevisionProvider = StreamProvider<int>((ref) {
  return ref
      .watch(databaseProvider)
      .watchUserGeographyRevision(
        scopes:
            UserGeographyChangeScope.memoryEvidence |
            UserGeographyChangeScope.customPoi |
            UserGeographyChangeScope.hierarchy,
      );
});

final countryUserGeoRevisionProvider = StreamProvider<int>((ref) {
  return ref
      .watch(databaseProvider)
      .watchUserGeographyRevision(
        scopes:
            UserGeographyChangeScope.country |
            UserGeographyChangeScope.hierarchy,
      );
});

final destinationUserGeoRevisionProvider = StreamProvider<int>((ref) {
  return ref
      .watch(databaseProvider)
      .watchUserGeographyRevision(
        scopes:
            UserGeographyChangeScope.destination |
            UserGeographyChangeScope.hierarchy,
      );
});

final poiUserGeoRevisionProvider = StreamProvider<int>((ref) {
  return ref
      .watch(databaseProvider)
      .watchUserGeographyRevision(
        scopes:
            UserGeographyChangeScope.poi | UserGeographyChangeScope.customPoi,
      );
});

final homeUserGeoRevisionProvider = StreamProvider<int>((ref) {
  return ref
      .watch(databaseProvider)
      .watchUserGeographyRevision(
        scopes:
            UserGeographyChangeScope.country |
            UserGeographyChangeScope.destination |
            UserGeographyChangeScope.hierarchy,
      );
});

final customPoiRevisionProvider = StreamProvider<int>((ref) {
  return ref
      .watch(databaseProvider)
      .watchUserGeographyRevision(scopes: UserGeographyChangeScope.customPoi);
});

final manualCountryVisitIso2sProvider = FutureProvider<Set<String>>((
  ref,
) async {
  ref.watch(countryUserGeoRevisionProvider);
  final userStore = ref.watch(userGeoStoreProvider);
  final repository = await ref.watch(geoEntityRepositoryProvider.future);
  final stableIds = await userStore.manualVisitIds('country');
  if (stableIds.isEmpty) return const <String>{};
  final countries = await Future.wait(
    stableIds.map(repository.immutableCountry),
  );
  return <String>{
    for (final country in countries)
      if (country != null) country.iso2,
  };
});
