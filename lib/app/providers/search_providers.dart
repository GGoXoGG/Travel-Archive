import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/geography/vnext/geo_models.dart';
import '../../core/services/canonical_search_merger.dart';
import '../../core/utils/search_normalizer.dart';
import '../../features/search/domain/search_suggestion_engine.dart';
import 'database_providers.dart';
import 'entity_providers.dart';
import 'geographic_providers.dart';
import 'settings_providers.dart';

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void update(String query) => state = query;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

@immutable
class SearchRequestTicket {
  const SearchRequestTicket({
    required this.revision,
    required this.normalizedQuery,
    required this.localeTag,
    required this.databaseGeneration,
  });
  final int revision;
  final String normalizedQuery;
  final String localeTag;
  final int databaseGeneration;
}

@visibleForTesting
class SearchRequestGate {
  int _revision = 0;
  bool _disposed = false;
  SearchRequestTicket begin({
    required String normalizedQuery,
    required String localeTag,
    required int databaseGeneration,
  }) {
    if (_disposed) throw StateError('Search request gate is disposed.');
    return SearchRequestTicket(
      revision: ++_revision,
      normalizedQuery: normalizedQuery,
      localeTag: localeTag,
      databaseGeneration: databaseGeneration,
    );
  }

  bool isCurrent(SearchRequestTicket ticket) =>
      !_disposed && ticket.revision == _revision;
  void dispose() {
    _disposed = true;
    _revision += 1;
  }
}

final _searchRequestGateProvider = Provider.autoDispose<SearchRequestGate>((
  ref,
) {
  final gate = SearchRequestGate();
  ref.onDispose(gate.dispose);
  return gate;
});

/// Catalog identities stay stable; display strings come from the active locale
/// worker, just like ordinary destination search results.
final popularSearchDestinationsProvider =
    FutureProvider.autoDispose<List<GeoDestination>>((ref) async {
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      const ids = [
        'fr:paris',
        'jp:tokyo',
        'it:rome',
        'tr:istanbul',
        'es:barcelona',
        'jp:kyoto',
      ];
      final rows = await repository.immutableDestinationsByIds(ids);
      final byId = {for (final row in rows) row.stableId: row};
      return [
        for (final id in ids)
          if (byId[id] != null) byId[id]!,
      ];
    });

final searchQuickSuggestionsProvider = Provider.autoDispose
    .family<List<SearchSuggestion>, ({int rotation, Locale locale})>((
      ref,
      args,
    ) {
      final countries =
          ref.watch(allCountriesProvider).asData?.value ?? const <Country>[];
      final places =
          ref.watch(searchSuggestionDestinationsProvider).asData?.value ??
          const <TravelDestination>[];
      List<SearchSuggestion> placeCandidates(
        String status,
        SearchSuggestionSource source,
      ) => [
        for (final place in places)
          if (place.status == status)
            SearchSuggestion(query: place.name, source: source),
      ];
      List<SearchSuggestion> countryCandidates(
        String status,
        SearchSuggestionSource source,
      ) => [
        for (final country in countries)
          if (country.status == status)
            SearchSuggestion(query: country.name, source: source),
      ];
      final popular =
          ref.watch(popularSearchDestinationsProvider).asData?.value ??
          const <GeoDestination>[];
      return SearchSuggestionEngine.build(
        visited: [
          ...placeCandidates('visited', SearchSuggestionSource.visited),
          ...countryCandidates('visited', SearchSuggestionSource.visited),
        ],
        planned: [
          ...placeCandidates('planned', SearchSuggestionSource.planned),
          ...countryCandidates('planned', SearchSuggestionSource.planned),
        ],
        wishlist: [
          ...placeCandidates('wishlist', SearchSuggestionSource.wishlist),
          ...countryCandidates('wishlist', SearchSuggestionSource.wishlist),
        ],
        popular: [
          for (final destination in popular)
            SearchSuggestion(
              query: destination.name,
              source: SearchSuggestionSource.popular,
            ),
        ],
        rotation: args.rotation,
      );
    });

/// Fully local unified search. Geographic candidate generation, locale
/// fallback, aliases and trigram FTS run inside the geographic DB isolate.
/// User POIs, memories and trips remain in the mutable user database.
final searchResultsProvider =
    FutureProvider.autoDispose<Map<String, List<dynamic>>>((ref) async {
      final query = ref.watch(searchQueryProvider).trim();
      if (query.length < 2) return const <String, List<dynamic>>{};

      // Search candidates are immutable/cached, but their status/custom-place
      // overlay is user truth. Keep an open results screen coherent after a
      // favorite/visit/memory/custom-POI commit without refetching geo_core.
      ref.watch(userGeoRevisionProvider);
      final locale = ref.watch(resolvedAppLocaleProvider);
      final generation = ref.watch(databaseGenerationProvider);
      final gate = ref.watch(_searchRequestGateProvider);
      final ticket = gate.begin(
        normalizedQuery: SearchNormalizer.normalize(query),
        localeTag: locale.toLanguageTag(),
        databaseGeneration: generation,
      );
      bool current() => gate.isCurrent(ticket);

      final repositoryFuture = ref.watch(geoEntityRepositoryProvider.future);
      final userPoiFuture = ref
          .read(userGeoStoreProvider)
          .searchUserPois(query);
      final memoryFuture = ref
          .read(memoryDaoProvider)
          .searchMemories(query, limit: 20);
      final tripFuture = ref
          .read(tripDaoProvider)
          .searchTrips(query, limit: 20);
      final repository = await repositoryFuture;
      final geoFuture = repository.immutableSearch(query, limit: 60);
      final geoHits = await geoFuture;
      final userPois = await userPoiFuture;
      final memories = await memoryFuture;
      final trips = await tripFuture;
      if (!current()) return const <String, List<dynamic>>{};

      final projection = await repository.projectSearchHits(
        geoHits,
        userPois: userPois,
      );
      if (!current()) return const <String, List<dynamic>>{};
      final countries = <Country>[];
      final places = <UnifiedSearchResult>[];
      final pois = <UnifiedSearchResult>[];

      // Worker candidate generation plus batched user-state projection keeps
      // the whole request bounded; no per-result geographic SQL follows.
      for (final hit in geoHits) {
        switch (hit.entityType) {
          case 'country':
            final country = projection.countries[hit.stableId];
            if (country != null) countries.add(country);
            break;
          case 'destination':
            final place = projection.destinations[hit.stableId];
            if (place != null) places.add(_unifiedPlace(query, place, hit));
            break;
          case 'poi':
            final poi = projection.pois[hit.stableId];
            if (poi != null) pois.add(_unifiedPoi(query, poi, hit));
            break;
        }
      }
      for (final user in userPois) {
        final poi = projection.pois[user.id];
        if (poi == null) continue;
        pois.add(
          _unifiedPoi(
            query,
            poi,
            GeoSearchHit(
              entityType: 'poi',
              stableId: user.id,
              name: user.name,
              score: 950,
              parentStableId: user.destinationStableId,
              countryIso2: user.countryIso2,
              categoryKey: user.categoryKey,
              lat: user.lat,
              lon: user.lon,
            ),
          ),
        );
      }

      places.sort((a, b) => a.rankKey.compareTo(b.rankKey));
      pois.sort((a, b) => a.rankKey.compareTo(b.rankKey));
      return <String, List<dynamic>>{
        'countries': countries,
        'merged_places': places,
        'merged_pois': pois,
        'memories': memories,
        'trips': trips,
      };
    });

UnifiedSearchResult _unifiedPlace(
  String query,
  TravelDestination place,
  GeoSearchHit hit,
) => _unified(
  query: query,
  stableId: place.id,
  displayName: place.name,
  subtitle: place.countryId,
  type: SearchEntityType.destination,
  item: place,
  status: place.status,
  score: hit.score,
  matchKind: hit.matchKind,
);

UnifiedSearchResult _unifiedPoi(String query, Poi poi, GeoSearchHit hit) =>
    _unified(
      query: query,
      stableId: poi.id,
      displayName: poi.name,
      subtitle: hit.countryIso2 ?? '',
      type: SearchEntityType.poi,
      item: poi,
      status: poi.status,
      score: hit.score,
      matchKind: hit.matchKind,
    );

UnifiedSearchResult _unified({
  required String query,
  required String stableId,
  required String displayName,
  required SearchEntityType type,
  required Object item,
  required String subtitle,
  required String status,
  required int score,
  required String matchKind,
}) {
  final normalizedQuery = SearchNormalizer.normalize(query);
  var match = SearchNormalizer.bestMatch(query, <String>[displayName]);
  // The geographic worker knows whether the SQL evidence was exact/prefix or
  // trigram fuzzy. Preserve that signal when the current-locale display name
  // differs from the English/alias text that matched the query. User POIs use
  // their display-name match because their synthetic hit defaults to fuzzy.
  if (matchKind == 'exact') {
    match = SearchTextMatch(
      tier: SearchMatchTier.exact,
      matchedValue: normalizedQuery,
    );
  } else if (matchKind == 'prefix' &&
      (!match.isMatch || match.tier.index > SearchMatchTier.prefix.index)) {
    match = SearchTextMatch(
      tier: SearchMatchTier.prefix,
      matchedValue: normalizedQuery,
    );
  } else if (!match.isMatch) {
    match = SearchTextMatch(
      tier: SearchMatchTier.fuzzy,
      editDistance: 3,
      matchedValue: SearchNormalizer.normalize(displayName),
    );
  }
  final statusPenalty = switch (status) {
    'visited' => 0,
    'planned' => 1,
    'wishlist' => 2,
    _ => 3,
  };
  final prominencePenalty = score >= 950
      ? 0
      : score >= 800
      ? 1
      : score >= 600
      ? 2
      : 4;
  return UnifiedSearchResult(
    canonicalKey: '${type.name}:$stableId',
    displayName: displayName,
    subtitle: subtitle,
    entityType: type,
    evidence: <SearchEvidence>[
      SearchEvidence(
        source: SearchSource.localDb,
        item: item,
        sourceId: stableId,
      ),
    ],
    textMatch: match,
    rankKey: SearchRankKey(
      textMatch: match,
      localPenalty: 0,
      statusPenalty: statusPenalty,
      proximityPenalty: 0,
      prominencePenalty: prominencePenalty,
      stableKey: stableId,
    ),
  );
}

/// Compatibility helper retained for tests/callers. VNext has one canonical
/// stable identity per destination, so reference/local de-duplication is no
/// longer a runtime concern.
@visibleForTesting
List<T> deduplicateRefPlaceSearchHits<T>({
  required Iterable<T> refPlaces,
  required Iterable<TravelDestination> localPlaces,
}) => refPlaces.toList(growable: false);
