import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/geography/vnext/user_geo_store.dart';
import '../../../core/services/osm_identity_resolver.dart';
import '../../../core/services/status_propagation_service.dart';

final placeMapActionsControllerProvider = Provider<PlaceMapActionsController>((
  ref,
) {
  return PlaceMapActionsController(
    userStore: ref.watch(userGeoStoreProvider),
    statusPropagation: ref.watch(statusPropagationProvider),
  );
});

enum PlaceMapPoiCreateAction { saveOnly, addMemory, wishlist, visited }

class PlaceMapActionsController {
  final UserGeoStore _userStore;
  final StatusPropagationService _statusPropagation;

  const PlaceMapActionsController({
    required UserGeoStore userStore,
    required StatusPropagationService statusPropagation,
  }) : _userStore = userStore,
       _statusPropagation = statusPropagation;

  Future<String> createUserPoi({
    required TravelDestination place,
    required String name,
    required String type,
    required double lat,
    required double lon,
    required PlaceMapPoiCreateAction action,
    OsmIdentity? tileOsmIdentity,
  }) async {
    final record = await _userStore.createUserPoi(
      destinationStableId: place.id,
      countryIso2: place.countryId,
      name: name,
      lat: lat,
      lon: lon,
      categoryKey: type,
      osmType: tileOsmIdentity?.osmType.name,
      osmId: tileOsmIdentity?.osmId,
    );
    switch (action) {
      case PlaceMapPoiCreateAction.wishlist:
        await _statusPropagation.onPoiStatusChanged(
          poiId: record.id,
          newStatus: 'wishlist',
        );
        break;
      case PlaceMapPoiCreateAction.visited:
        await _statusPropagation.onPoiStatusChanged(
          poiId: record.id,
          newStatus: 'visited',
        );
        break;
      case PlaceMapPoiCreateAction.saveOnly:
      case PlaceMapPoiCreateAction.addMemory:
        break;
    }
    return record.id;
  }
}
