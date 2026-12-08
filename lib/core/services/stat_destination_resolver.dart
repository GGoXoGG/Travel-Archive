class StatDestination {
  final String route;
  final Map<String, String> filters;

  const StatDestination(this.route, {this.filters = const {}});

  String get location => filters.isEmpty
      ? route
      : Uri(path: route, queryParameters: filters).toString();
}

enum StatType {
  homeVisitedCountries,
  homeVisitedDestinations,
  homeTotalMemories,
  homePlannedCountries,
  progressVisitedDestinations,
  progressPlannedCountries,
  progressMemories,
  statsMemories,
  statsTrips,
  statsPhotos,
  statsPlaces,
  statsDestinations,
  statsCountries,
  coverageVisitedCountries,
  coveragePlannedCountries,
  coverageWishlistCountries,
}

class StatDestinationResolver {
  static const countriesModeVisited = 'visited';
  static const countriesModePlanned = 'planned';
  static const countriesModeWishlist = 'wishlist';
  static const countriesModeMemory = 'memory';

  static const destinationsModeVisited = 'visited';
  static const destinationsModeMemory = 'memory';

  static const placesModeVisited = 'visited';
  static const placesModePlanned = 'planned';
  static const placesModeWishlist = 'wishlist';

  const StatDestinationResolver._();

  static StatDestination resolve(StatType statType) {
    switch (statType) {
      case StatType.homeVisitedCountries:
      case StatType.coverageVisitedCountries:
        return const StatDestination(
          '/countries',
          filters: {'mode': countriesModeVisited},
        );
      case StatType.homePlannedCountries:
      case StatType.progressPlannedCountries:
      case StatType.coveragePlannedCountries:
        return const StatDestination(
          '/countries',
          filters: {'mode': countriesModePlanned},
        );
      case StatType.coverageWishlistCountries:
        return const StatDestination(
          '/countries',
          filters: {'mode': countriesModeWishlist},
        );
      case StatType.homeVisitedDestinations:
      case StatType.progressVisitedDestinations:
        return const StatDestination(
          '/destinations',
          filters: {'mode': destinationsModeVisited},
        );
      case StatType.homeTotalMemories:
      case StatType.progressMemories:
      case StatType.statsMemories:
        return const StatDestination('/feed');
      case StatType.statsTrips:
        return const StatDestination('/trips');
      case StatType.statsPhotos:
        return const StatDestination('/photos');
      case StatType.statsPlaces:
        return const StatDestination(
          '/places',
          filters: {'mode': placesModeVisited},
        );
      case StatType.statsDestinations:
        return const StatDestination(
          '/destinations',
          filters: {'mode': destinationsModeVisited},
        );
      case StatType.statsCountries:
        return const StatDestination(
          '/countries',
          filters: {'mode': countriesModeVisited},
        );
    }
  }
}
