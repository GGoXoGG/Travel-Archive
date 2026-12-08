import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geography/vnext/geo_models.dart';
import '../../features/country/application/country_boundary_viewport_resolver.dart';
import '../../features/country/application/country_surface_models.dart';
import '../../features/country/application/country_surface_policy_registry.dart';
import '../../features/country/application/destination_cluster_service.dart';
import '../../features/country/data/destination_cluster.dart';
import 'geographic_providers.dart';

final countrySurfacePolicyRegistryProvider =
    Provider<CountrySurfacePolicyRegistry>(
      (ref) => const CountrySurfacePolicyRegistry(),
    );

final destinationClusterServiceProvider = Provider<DestinationClusterService>(
  (ref) => DestinationClusterService(),
);

final countryBoundaryViewportProvider =
    FutureProvider.family<SurfaceBounds?, String>((ref, countryCode) {
      return CountryBoundaryViewportResolver.boundsFor(countryCode);
    });

class SelectedCountrySurfaceTypeNotifier extends Notifier<CountrySurfaceType> {
  SelectedCountrySurfaceTypeNotifier(this.countryCode);
  final String countryCode;

  @override
  CountrySurfaceType build() => ref
      .read(countrySurfacePolicyRegistryProvider)
      .policyFor(countryCode)
      .defaultSurfaceType;

  void select(CountrySurfaceType surfaceType) {
    state = ref
        .read(countrySurfacePolicyRegistryProvider)
        .policyFor(countryCode)
        .resolveSurfaceType(surfaceType);
  }
}

final selectedCountrySurfaceTypeProvider =
    NotifierProvider.family<
      SelectedCountrySurfaceTypeNotifier,
      CountrySurfaceType,
      String
    >(SelectedCountrySurfaceTypeNotifier.new);

final _countryCoreDestinationsProvider =
    FutureProvider.family<List<GeoDestination>, String>((ref, countryId) async {
      final repository = await ref.watch(geoEntityRepositoryProvider.future);
      return repository.immutableCountryDestinations(countryId);
    });

final countryDestinationSurfaceProvider =
    FutureProvider.family<
      CountrySurfaceResult,
      ({String countryId, String? selectedAdmin1Code, String? languageCode})
    >((ref, args) async {
      final policyRegistry = ref.watch(countrySurfacePolicyRegistryProvider);
      final destinations = await ref.watch(
        _countryCoreDestinationsProvider(args.countryId).future,
      );
      final policy = policyRegistry.policyFor(args.countryId);

      final selected = args.selectedAdmin1Code?.trim();
      final eligible = destinations
          .where((destination) {
            if (!_countrySurfaceEligible(destination)) return false;
            if (selected != null && selected.isNotEmpty) {
              return destination.admin1StableId == selected;
            }
            return true;
          })
          .toList(growable: false);

      // Entity eligibility belongs to VNext. Label-density policy is applied
      // later by the disclosure engine and must never truncate the dataset.
      final chosen = eligible;
      final seen = <String>{};
      final destinationNodes = <SurfaceNode>[
        for (final destination in chosen)
          if (seen.add(destination.stableId)) _destinationNode(destination),
      ];
      final regionNodes = _regionNodes(destinations, args.countryId);
      return CountrySurfaceResult.destinations(
        destinationNodes: destinationNodes,
        regionFilterNodes: policy.showRegionFilters
            ? regionNodes
            : const <SurfaceNode>[],
        destinationBounds: _bounds(destinationNodes),
        selectedAdmin1Code: selected,
      );
    });

final countryAdmin1SurfaceProvider =
    FutureProvider.family<
      List<SurfaceNode>,
      ({String countryId, String? languageCode})
    >((ref, args) async {
      final destinations = await ref.watch(
        _countryCoreDestinationsProvider(args.countryId).future,
      );
      return _regionNodes(destinations, args.countryId)
          .map(
            (node) => SurfaceNode(
              id: node.id,
              kind: SurfaceNodeKind.admin1Region,
              label: node.label,
              lat: node.lat,
              lon: node.lon,
              bounds: node.bounds,
              countryCode: node.countryCode,
              admin1Code: node.admin1Code,
              admin1Name: node.admin1Name,
              geonameId: null,
              population: node.population,
              poiCount: node.poiCount,
              adminLevel: 1,
              isCapital: false,
              score: node.score,
              isNavigable: false,
              filterLabel: node.filterLabel,
              visibility: SurfaceVisibility.surface,
            ),
          )
          .toList(growable: false);
    });

final countrySurfaceProvider =
    FutureProvider.family<
      CountrySurfaceResult,
      ({
        String countryId,
        CountrySurfaceType surfaceType,
        String? selectedAdmin1Code,
        String? languageCode,
      })
    >((ref, args) async {
      final policy = ref
          .read(countrySurfacePolicyRegistryProvider)
          .policyFor(args.countryId);
      final resolved = policy.resolveSurfaceType(args.surfaceType);
      if (resolved == CountrySurfaceType.regions) {
        final regions = await ref.watch(
          countryAdmin1SurfaceProvider((
            countryId: args.countryId,
            languageCode: args.languageCode,
          )).future,
        );
        return CountrySurfaceResult.regions(
          regionNodes: regions,
          regionBounds: _bounds(regions),
        );
      }
      return ref.watch(
        countryDestinationSurfaceProvider((
          countryId: args.countryId,
          selectedAdmin1Code: args.selectedAdmin1Code,
          languageCode: args.languageCode,
        )).future,
      );
    });

final countryVisibleSurfaceProvider =
    StreamProvider.family<
      CountrySurfaceResult,
      ({
        String countryId,
        CountrySurfaceType surfaceType,
        String? selectedAdmin1Code,
        String? languageCode,
      })
    >((ref, args) async* {
      yield await ref.watch(countrySurfaceProvider(args).future);
    });

final destinationClustersByCountryProvider =
    FutureProvider.family<List<DestinationCluster>, String>((
      ref,
      countryCode,
    ) async {
      return ref
          .read(destinationClusterServiceProvider)
          .clustersForCountry(countryCode);
    });

bool _countrySurfaceEligible(GeoDestination destination) =>
    destination.overrideAction != 2 && destination.overrideAction != 3;

SurfaceNode _destinationNode(GeoDestination d) => SurfaceNode(
  id: d.stableId,
  kind: SurfaceNodeKind.destination,
  label: d.name,
  lat: d.lat,
  lon: d.lon,
  bounds: null,
  countryCode: d.countryIso2,
  admin1Code: d.admin1StableId,
  admin1Name: d.admin1Name,
  geonameId: null,
  population: d.population,
  poiCount: d.referencePoiCount,
  adminLevel: d.adminLevel,
  isCapital: d.isCapital,
  score: 1000000 - d.displayRank + d.scoreDelta,
  isNavigable: true,
  filterLabel: d.admin1Name,
  visibility: SurfaceVisibility.surface,
);

List<SurfaceNode> _regionNodes(
  List<GeoDestination> destinations,
  String countryId,
) {
  final grouped = <String, List<GeoDestination>>{};
  for (final d in destinations) {
    if (!_countrySurfaceEligible(d)) continue;
    final id = d.admin1StableId;
    if (id == null || id.isEmpty) continue;
    grouped.putIfAbsent(id, () => <GeoDestination>[]).add(d);
  }
  final nodes = <SurfaceNode>[];
  for (final entry in grouped.entries) {
    final rows = entry.value;
    final lat = rows.fold<double>(0, (sum, d) => sum + d.lat) / rows.length;
    final lon = rows.fold<double>(0, (sum, d) => sum + d.lon) / rows.length;
    final name =
        rows.map((d) => d.admin1Name).whereType<String>().firstOrNull ??
        entry.key;
    final children = rows.map(_destinationNode).toList(growable: false);
    nodes.add(
      SurfaceNode(
        id: entry.key,
        kind: SurfaceNodeKind.regionFilter,
        label: name,
        lat: lat,
        lon: lon,
        bounds: _bounds(children),
        countryCode: countryId.toUpperCase(),
        admin1Code: entry.key,
        admin1Name: name,
        geonameId: null,
        population: rows.fold<int>(0, (sum, d) => sum + d.population),
        poiCount: rows.fold<int>(0, (sum, d) => sum + d.referencePoiCount),
        adminLevel: 1,
        isCapital: false,
        score: rows.fold<double>(0, (score, d) => score + d.scoreDelta),
        isNavigable: false,
        filterLabel: name,
        visibility: SurfaceVisibility.surface,
      ),
    );
  }
  nodes.sort((a, b) => a.label.compareTo(b.label));
  return nodes;
}

SurfaceBounds? _bounds(Iterable<SurfaceNode> nodes) {
  final rows = nodes.toList(growable: false);
  if (rows.isEmpty) return null;
  var minLat = rows.first.lat;
  var maxLat = rows.first.lat;
  var minLon = rows.first.lon;
  var maxLon = rows.first.lon;
  for (final node in rows.skip(1)) {
    if (node.lat < minLat) minLat = node.lat;
    if (node.lat > maxLat) maxLat = node.lat;
    if (node.lon < minLon) minLon = node.lon;
    if (node.lon > maxLon) maxLon = node.lon;
  }
  return SurfaceBounds(
    minLat: minLat,
    minLon: minLon,
    maxLat: maxLat,
    maxLon: maxLon,
  );
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
