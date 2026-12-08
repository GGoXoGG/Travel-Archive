import 'country_surface_models.dart';

enum CountrySurfaceProfile { cityFirst, federalLarge, hybridDense }

enum CountryCountryViewMode { surfaceCities, admin1Regions }

class CountrySurfacePolicy {
  final CountrySurfaceProfile profile;
  final CountrySurfaceType defaultSurfaceType;
  final bool supportsRegions;
  final bool supportsDestinations;
  final bool showSurfaceToggle;
  final bool showRegionFilters;
  final int clusterAtZoomBelow;
  final int overviewHeroLimit;
  final int regionalHeroLimit;
  final int cityHeroLimit;
  final int overviewClusterLimit;
  final int regionalClusterLimit;
  final int cityClusterLimit;
  final int overviewLabelLimit;
  final int regionalLabelLimit;
  final int cityLabelLimit;
  final double overviewClusterRadiusPx;
  final double regionalClusterRadiusPx;
  final double cityClusterRadiusPx;
  final double localClusterRadiusPx;
  final bool aggregateAdmin1ChildrenOnSurface;

  const CountrySurfacePolicy({
    required this.profile,
    required this.defaultSurfaceType,
    required this.supportsRegions,
    required this.supportsDestinations,
    required this.showSurfaceToggle,
    required this.showRegionFilters,
    required this.clusterAtZoomBelow,
    this.overviewHeroLimit = 10,
    this.regionalHeroLimit = 14,
    this.cityHeroLimit = 22,
    this.overviewClusterLimit = 4,
    this.regionalClusterLimit = 5,
    this.cityClusterLimit = 8,
    this.overviewLabelLimit = 7,
    this.regionalLabelLimit = 10,
    this.cityLabelLimit = 14,
    this.overviewClusterRadiusPx = 110,
    this.regionalClusterRadiusPx = 92,
    this.cityClusterRadiusPx = 70,
    this.localClusterRadiusPx = 44,
    this.aggregateAdmin1ChildrenOnSurface = false,
  });

  CountryCountryViewMode get countryViewMode =>
      defaultSurfaceType == CountrySurfaceType.regions
      ? CountryCountryViewMode.admin1Regions
      : CountryCountryViewMode.surfaceCities;

  CountrySurfacePolicy copyWith({
    CountrySurfaceProfile? profile,
    CountrySurfaceType? defaultSurfaceType,
    bool? supportsRegions,
    bool? supportsDestinations,
    bool? showSurfaceToggle,
    bool? showRegionFilters,
    int? clusterAtZoomBelow,
    int? overviewHeroLimit,
    int? regionalHeroLimit,
    int? cityHeroLimit,
    int? overviewClusterLimit,
    int? regionalClusterLimit,
    int? cityClusterLimit,
    int? overviewLabelLimit,
    int? regionalLabelLimit,
    int? cityLabelLimit,
    double? overviewClusterRadiusPx,
    double? regionalClusterRadiusPx,
    double? cityClusterRadiusPx,
    double? localClusterRadiusPx,
    bool? aggregateAdmin1ChildrenOnSurface,
  }) {
    return CountrySurfacePolicy(
      profile: profile ?? this.profile,
      defaultSurfaceType: defaultSurfaceType ?? this.defaultSurfaceType,
      supportsRegions: supportsRegions ?? this.supportsRegions,
      supportsDestinations: supportsDestinations ?? this.supportsDestinations,
      showSurfaceToggle: showSurfaceToggle ?? this.showSurfaceToggle,
      showRegionFilters: showRegionFilters ?? this.showRegionFilters,
      clusterAtZoomBelow: clusterAtZoomBelow ?? this.clusterAtZoomBelow,
      overviewHeroLimit: overviewHeroLimit ?? this.overviewHeroLimit,
      regionalHeroLimit: regionalHeroLimit ?? this.regionalHeroLimit,
      cityHeroLimit: cityHeroLimit ?? this.cityHeroLimit,
      overviewClusterLimit: overviewClusterLimit ?? this.overviewClusterLimit,
      regionalClusterLimit: regionalClusterLimit ?? this.regionalClusterLimit,
      cityClusterLimit: cityClusterLimit ?? this.cityClusterLimit,
      overviewLabelLimit: overviewLabelLimit ?? this.overviewLabelLimit,
      regionalLabelLimit: regionalLabelLimit ?? this.regionalLabelLimit,
      cityLabelLimit: cityLabelLimit ?? this.cityLabelLimit,
      overviewClusterRadiusPx:
          overviewClusterRadiusPx ?? this.overviewClusterRadiusPx,
      regionalClusterRadiusPx:
          regionalClusterRadiusPx ?? this.regionalClusterRadiusPx,
      cityClusterRadiusPx: cityClusterRadiusPx ?? this.cityClusterRadiusPx,
      localClusterRadiusPx: localClusterRadiusPx ?? this.localClusterRadiusPx,
      aggregateAdmin1ChildrenOnSurface:
          aggregateAdmin1ChildrenOnSurface ??
          this.aggregateAdmin1ChildrenOnSurface,
    );
  }

  CountrySurfaceType resolveSurfaceType(
    CountrySurfaceType requestedSurfaceType,
  ) {
    return switch (requestedSurfaceType) {
      CountrySurfaceType.regions when supportsRegions =>
        CountrySurfaceType.regions,
      CountrySurfaceType.destinations when supportsDestinations =>
        CountrySurfaceType.destinations,
      _ when supportsDestinations => CountrySurfaceType.destinations,
      _ => CountrySurfaceType.regions,
    };
  }
}

/// Navigation target must never be an administrative centroid.
/// Regions are organizational filters only; cities or bounds of cities are
/// the only valid navigation targets.
class CountrySurfacePolicyRegistry {
  static const _profileDefaults = <CountrySurfaceProfile, CountrySurfacePolicy>{
    CountrySurfaceProfile.cityFirst: CountrySurfacePolicy(
      profile: CountrySurfaceProfile.cityFirst,
      defaultSurfaceType: CountrySurfaceType.destinations,
      supportsRegions: false,
      supportsDestinations: true,
      showSurfaceToggle: false,
      showRegionFilters: false,
      clusterAtZoomBelow: 4,
    ),
    CountrySurfaceProfile.federalLarge: CountrySurfacePolicy(
      profile: CountrySurfaceProfile.federalLarge,
      defaultSurfaceType: CountrySurfaceType.destinations,
      supportsRegions: false,
      supportsDestinations: true,
      showSurfaceToggle: false,
      showRegionFilters: true,
      clusterAtZoomBelow: 3,
    ),
    CountrySurfaceProfile.hybridDense: CountrySurfacePolicy(
      profile: CountrySurfaceProfile.hybridDense,
      defaultSurfaceType: CountrySurfaceType.destinations,
      supportsRegions: false,
      supportsDestinations: true,
      showSurfaceToggle: false,
      showRegionFilters: true,
      clusterAtZoomBelow: 4,
    ),
  };

  static const _profileByCountry = <String, CountrySurfaceProfile>{
    'FR': CountrySurfaceProfile.cityFirst,
    'IT': CountrySurfaceProfile.cityFirst,
    'JP': CountrySurfaceProfile.cityFirst,
    'US': CountrySurfaceProfile.federalLarge,
    'CA': CountrySurfaceProfile.federalLarge,
    'AU': CountrySurfaceProfile.federalLarge,
    'DE': CountrySurfaceProfile.hybridDense,
    'GB': CountrySurfaceProfile.hybridDense,
    'IN': CountrySurfaceProfile.hybridDense,
    'CN': CountrySurfaceProfile.hybridDense,
  };

  static final _tuningOverrideByCountry = <String, CountrySurfacePolicy>{
    'GB': _profileDefaults[CountrySurfaceProfile.hybridDense]!.copyWith(),
    'DE': _profileDefaults[CountrySurfaceProfile.hybridDense]!.copyWith(),
    'IN': _profileDefaults[CountrySurfaceProfile.hybridDense]!.copyWith(),
    'CN': _profileDefaults[CountrySurfaceProfile.hybridDense]!.copyWith(),
    // Turkey is a destination-selection surface. Aggregating every city into
    // an administrative anchor made the first map show province-like labels
    // (and could hide Ankara/Istanbul) instead of actual destinations.
    'TR': _profileDefaults[CountrySurfaceProfile.cityFirst]!.copyWith(
      // Türkiye opens at a country-wide band. Ten to twelve named major
      // destinations keep the surface useful for discovery without turning
      // into a dense all-city label cloud.
      overviewHeroLimit: 12,
      regionalHeroLimit: 14,
      overviewLabelLimit: 10,
      regionalLabelLimit: 12,
    ),
  };

  const CountrySurfacePolicyRegistry();

  CountrySurfacePolicy policyFor(String countryCode) {
    final normalized = countryCode.trim().toUpperCase();
    final profile =
        _profileByCountry[normalized] ?? CountrySurfaceProfile.cityFirst;
    var policy = _profileDefaults[profile]!;

    final tuningOverride = _tuningOverrideByCountry[normalized];
    if (tuningOverride != null) {
      policy = policy.copyWith(
        showRegionFilters: tuningOverride.showRegionFilters,
        clusterAtZoomBelow: tuningOverride.clusterAtZoomBelow,
        overviewHeroLimit: tuningOverride.overviewHeroLimit,
        regionalHeroLimit: tuningOverride.regionalHeroLimit,
        cityHeroLimit: tuningOverride.cityHeroLimit,
        overviewClusterLimit: tuningOverride.overviewClusterLimit,
        regionalClusterLimit: tuningOverride.regionalClusterLimit,
        cityClusterLimit: tuningOverride.cityClusterLimit,
        overviewLabelLimit: tuningOverride.overviewLabelLimit,
        regionalLabelLimit: tuningOverride.regionalLabelLimit,
        cityLabelLimit: tuningOverride.cityLabelLimit,
        overviewClusterRadiusPx: tuningOverride.overviewClusterRadiusPx,
        regionalClusterRadiusPx: tuningOverride.regionalClusterRadiusPx,
        cityClusterRadiusPx: tuningOverride.cityClusterRadiusPx,
        localClusterRadiusPx: tuningOverride.localClusterRadiusPx,
        aggregateAdmin1ChildrenOnSurface:
            tuningOverride.aggregateAdmin1ChildrenOnSurface,
      );
    }
    return policy;
  }
}
