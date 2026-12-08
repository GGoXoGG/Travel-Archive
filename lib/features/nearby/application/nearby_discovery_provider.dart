import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/database_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../core/database/daos/memory_dao.dart';
import '../../../core/geography/vnext/geo_entity_repository.dart';
import '../../../core/geography/vnext/geo_models.dart';
import '../../../core/geography/vnext/user_geo_store.dart';
import '../../../core/performance/performance_diagnostics.dart';

abstract final class NearbyProductContract {
  static const double maxRadiusMeters = GeoNearbyContract.maxRadiusMeters;
  static const int resultLimit = 100;
}

/// Nearby is fully local in VNext. A result is either immutable catalog truth
/// or a user-owned custom place; there is no remote/provider-only state.
enum NearbyPoiItemSource { reference, user }

@immutable
class NearbyPoiItem {
  final String key;
  final String? localPoiId;
  final String name;
  final String? displayName;
  final String type;
  final String kinds;
  final int rate;
  final double lat;
  final double lng;
  final String status;
  final bool isWishlisted;
  final String destinationStableId;
  final int memoryCount;
  final NearbyPoiItemSource source;

  const NearbyPoiItem({
    required this.key,
    required this.localPoiId,
    required this.name,
    this.displayName,
    required this.type,
    required this.kinds,
    required this.rate,
    required this.lat,
    required this.lng,
    required this.status,
    this.isWishlisted = false,
    required this.destinationStableId,
    required this.memoryCount,
    required this.source,
  });

  bool get isLocal => localPoiId != null;
  bool get isSaved => localPoiId != null;
  bool get isUserCreated => source == NearbyPoiItemSource.user;
  bool get hasMemory => memoryCount > 0;
  String get resolvedName =>
      displayName?.trim().isNotEmpty == true ? displayName!.trim() : name;

  NearbyPoiItem withDisplayName(String nextDisplayName) => NearbyPoiItem(
    key: key,
    localPoiId: localPoiId,
    name: name,
    displayName: nextDisplayName,
    type: type,
    kinds: kinds,
    rate: rate,
    lat: lat,
    lng: lng,
    status: status,
    isWishlisted: isWishlisted,
    destinationStableId: destinationStableId,
    memoryCount: memoryCount,
    source: source,
  );
}

@immutable
class NearbyDiscoveryRequest {
  final double lat;
  final double lon;
  final int refreshTick;
  final String languageCode;
  final double radiusMeters;

  const NearbyDiscoveryRequest({
    required this.lat,
    required this.lon,
    required this.refreshTick,
    required this.languageCode,
    this.radiusMeters = NearbyProductContract.maxRadiusMeters,
  });

  factory NearbyDiscoveryRequest.fromPosition({
    required double lat,
    required double lon,
    required int refreshTick,
    required String languageCode,
  }) => NearbyDiscoveryRequest(
    lat: lat,
    lon: lon,
    refreshTick: refreshTick,
    languageCode: _normalizeLanguage(languageCode),
  );

  @override
  bool operator ==(Object other) =>
      other is NearbyDiscoveryRequest &&
      other.lat == lat &&
      other.lon == lon &&
      other.refreshTick == refreshTick &&
      other.languageCode == languageCode &&
      other.radiusMeters == radiusMeters;

  @override
  int get hashCode =>
      Object.hash(lat, lon, refreshTick, languageCode, radiusMeters);

  static String _normalizeLanguage(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.isEmpty ? 'en' : normalized;
  }
}

class NearbyDiscoveryRepository {
  const NearbyDiscoveryRepository();

  Future<List<NearbyPoiItem>> load(
    NearbyDiscoveryRequest request, {
    required GeoEntityRepository geoRepository,
    required UserGeoStore userStore,
    required MemoryDao memoryDao,
  }) => PerformanceDiagnostics.traceAsync<List<NearbyPoiItem>>(
    'screen_data',
    'nearby_discovery',
    () async {
      final totalWatch = Stopwatch()..start();
      final candidateWatch = Stopwatch()..start();
      int? immutableReadyMs;
      int? userReadyMs;
      final radius = request.radiusMeters
          .clamp(0.0, NearbyProductContract.maxRadiusMeters)
          .toDouble();
      final referenceFuture = geoRepository
          .immutableNearby(
            lat: request.lat,
            lon: request.lon,
            radiusMeters: radius,
            limit: NearbyProductContract.resultLimit,
          )
          .then((value) {
            immutableReadyMs = candidateWatch.elapsedMilliseconds;
            return value;
          });
      final userFuture = userStore
          .nearbyUserPoiCandidates(
            lat: request.lat,
            lon: request.lon,
            radiusMeters: radius,
            limit: NearbyProductContract.resultLimit,
          )
          .then((value) {
            userReadyMs = candidateWatch.elapsedMilliseconds;
            return value;
          });
      final reference = await referenceFuture;
      final user = await userFuture;
      candidateWatch.stop();
      if (kDebugMode || kProfileMode) {
        debugPrint(
          '[NearbyPerf] local_candidates immutableMs=${immutableReadyMs ?? -1} '
          'userMs=${userReadyMs ?? -1} combinedMs=${candidateWatch.elapsedMilliseconds} '
          'immutableCount=${reference.length} userCount=${user.length}',
        );
      }
      PerformanceDiagnostics.instant(
        'screen_data',
        'nearby_candidates_ready',
        fields: <String, Object?>{
          'immutableReadyMs': immutableReadyMs,
          'userReadyMs': userReadyMs,
          'combinedMs': candidateWatch.elapsedMilliseconds,
          'immutableCount': reference.length,
          'userCount': user.length,
        },
      );

      final overlayWatch = Stopwatch()..start();
      final referenceIds = reference
          .map((item) => item.stableId)
          .toList(growable: false);
      final userIds = user.map((item) => item.poi.id).toList(growable: false);
      final referenceIdentitySets = await geoRepository.poiIdentitySets(
        referenceIds,
      );
      final memorySubjectIds = <String>{
        for (final identities in referenceIdentitySets.values) ...identities,
        ...userIds,
      };
      final stateAndCount = await Future.wait<Object>(<Future<Object>>[
        geoRepository.referencePoiStates(referenceIds),
        userStore.statesFor('user_poi', userIds),
        memoryDao.getMemoryCountsByPoiIds(memorySubjectIds),
      ]);
      final refStates = stateAndCount[0] as Map<String, GeoUserState>;
      final userStates = stateAndCount[1] as Map<String, GeoUserState>;
      final rawCounts = stateAndCount[2] as Map<String, int>;
      final referenceCounts = <String, int>{
        for (final id in referenceIds)
          id: (referenceIdentitySets[id] ?? <String>{id}).fold<int>(
            0,
            (total, identity) => total + (rawCounts[identity] ?? 0),
          ),
      };

      final ranked = <({NearbyPoiItem item, double distanceMeters})>[
        for (final poi in reference)
          (
            item: NearbyPoiItem(
              key: poi.stableId,
              localPoiId: poi.stableId,
              name: poi.name,
              displayName: poi.name,
              type: poi.categoryKey,
              kinds: poi.categoryKey,
              rate: 0,
              lat: poi.lat,
              lng: poi.lon,
              status: _status(refStates[poi.stableId] ?? const GeoUserState()),
              isWishlisted: refStates[poi.stableId]?.isFavorite ?? false,
              destinationStableId: poi.destinationStableId,
              memoryCount: referenceCounts[poi.stableId] ?? 0,
              source: NearbyPoiItemSource.reference,
            ),
            distanceMeters: poi.distanceMeters,
          ),
        for (final candidate in user)
          (
            item: NearbyPoiItem(
              key: candidate.poi.id,
              localPoiId: candidate.poi.id,
              name: candidate.poi.name,
              displayName: candidate.poi.name,
              type: candidate.poi.categoryKey,
              kinds: candidate.poi.categoryKey,
              rate: 0,
              lat: candidate.poi.lat,
              lng: candidate.poi.lon,
              status: _status(
                userStates[candidate.poi.id] ?? const GeoUserState(),
              ),
              isWishlisted: userStates[candidate.poi.id]?.isFavorite ?? false,
              destinationStableId: candidate.poi.destinationStableId,
              memoryCount: rawCounts[candidate.poi.id] ?? 0,
              source: NearbyPoiItemSource.user,
            ),
            distanceMeters: candidate.distanceMeters,
          ),
      ];
      ranked.sort((left, right) {
        final distance = left.distanceMeters.compareTo(right.distanceMeters);
        return distance != 0
            ? distance
            : left.item.key.compareTo(right.item.key);
      });
      final result = ranked
          .take(NearbyProductContract.resultLimit)
          .map((entry) => entry.item)
          .toList(growable: false);
      overlayWatch.stop();
      totalWatch.stop();
      if (kDebugMode || kProfileMode) {
        debugPrint(
          '[NearbyPerf] overlay_and_rank durationMs=${overlayWatch.elapsedMilliseconds} '
          'resultCount=${result.length} totalMs=${totalWatch.elapsedMilliseconds}',
        );
      }
      PerformanceDiagnostics.instant(
        'screen_data',
        'nearby_overlay_ready',
        fields: <String, Object?>{
          'overlayMs': overlayWatch.elapsedMilliseconds,
          'totalMs': totalWatch.elapsedMilliseconds,
          'resultCount': result.length,
        },
      );
      return result;
    },
    resultFields: (items) => <String, Object?>{'resultCount': items.length},
  );

  static String _status(GeoUserState state) => state.visitedAt != null
      ? 'visited'
      : state.isPlanned
      ? 'planned'
      : state.isFavorite
      ? 'wishlist'
      : 'default';
}

final nearbyDiscoveryRepositoryProvider = Provider<NearbyDiscoveryRepository>(
  (ref) => const NearbyDiscoveryRepository(),
);

final nearbyDiscoveryProvider = StreamProvider.autoDispose
    .family<List<NearbyPoiItem>, NearbyDiscoveryRequest>((ref, request) async* {
      ref.watch(poiUserGeoRevisionProvider);
      final repository = ref.watch(nearbyDiscoveryRepositoryProvider);
      final userStore = ref.watch(userGeoStoreProvider);
      final memoryDao = ref.watch(memoryDaoProvider);
      final geoRepository = await ref.watch(geoEntityRepositoryProvider.future);
      yield await repository.load(
        request,
        geoRepository: geoRepository,
        userStore: userStore,
        memoryDao: memoryDao,
      );
    });
