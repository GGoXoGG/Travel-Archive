import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../domain/poi_display.dart';

/// VNext geographic queries already resolve current-locale display names with
/// mandatory English fallback inside the geographic worker. The map resolver
/// therefore performs no secondary SQLite/ref-db localization lookups.
final poiDisplayNameResolverProvider = Provider<PoiDisplayNameResolver>(
  (ref) => const PoiDisplayNameResolver(),
);

class PoiDisplayNameResolver {
  const PoiDisplayNameResolver();

  List<PoiDisplay> resolvePois(
    Iterable<Poi> pois, {
    required String languageCode,
    Map<String, int> editorialRanks = const <String, int>{},
  }) {
    return pois
        .map(
          (poi) => PoiDisplay.fromPoi(
            poi: poi,
            displayName: poi.name.trim().isEmpty ? poi.id : poi.name.trim(),
            nameSource: poi.isUserCreated
                ? PoiDisplayNameSource.user
                : PoiDisplayNameSource.runtimeLocalized,
            editorialRank: editorialRanks[poi.id] ?? 9999,
          ),
        )
        .toList(growable: false);
  }
}
