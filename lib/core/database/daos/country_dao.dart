import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/tables.dart';
import '../../models/geography_metadata.dart';

part 'country_dao.g.dart';

@DriftAccessor(tables: [Countries, TravelPlaces])
class CountryDao extends DatabaseAccessor<AppDatabase> with _$CountryDaoMixin {
  CountryDao(super.db);

  // --- Queries ---
  Future<List<Country>> getAllCountries() => select(countries).get();

  Stream<List<Country>> watchAllCountries() => select(countries).watch();

  Future<Country?> getCountry(String id) =>
      (select(countries)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<List<Country>> getCountriesByIds(Iterable<String> ids) {
    final values = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (values.isEmpty) return Future.value(const <Country>[]);
    return (select(countries)..where((c) => c.id.isIn(values))).get();
  }

  Stream<Country?> watchCountry(String id) =>
      (select(countries)..where((c) => c.id.equals(id))).watchSingleOrNull();

  Future<List<Country>> getCountriesByStatus(String status) =>
      (select(countries)..where((c) => c.status.equals(status))).get();

  Stream<List<Country>> watchVisitedCountries() =>
      (select(countries)..where((c) => c.status.equals('visited'))).watch();

  Future<List<Country>> searchCountries(String query) => (select(
    countries,
  )..where((c) => c.name.lower().like('%${query.toLowerCase()}%'))).get();

  // --- Mutations ---
  Future<void> insertCountry(CountriesCompanion country) =>
      into(countries).insert(
        country,
        onConflict: DoUpdate(
          (old) => CountriesCompanion(
            name: country.name,
            lat: country.lat,
            lon: country.lon,
          ),
        ),
      );

  Future<void> upsertCountries(List<CountriesCompanion> countryList) async {
    await batch((batch) {
      batch.insertAll(countries, countryList, mode: InsertMode.insertOrIgnore);
    });
  }

  Future<bool> isPlaceHydrationFresh(
    String countryId, {
    required int maxAgeMs,
  }) async {
    final country = await getCountry(countryId);
    if (country == null) return false;

    final hydratedAt = country.placesHydratedAt;
    if (hydratedAt == null) return false;
    if (country.placeHydrationState == GeographyHydrationState.none) {
      return false;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    return (now - hydratedAt) < maxAgeMs;
  }

  Future<void> updatePlaceHydration(
    String countryId, {
    required String state,
    int? hydratedAt,
  }) async {
    await (update(countries)..where((c) => c.id.equals(countryId))).write(
      CountriesCompanion(
        placeHydrationState: Value(state),
        placesHydratedAt: Value(hydratedAt),
      ),
    );
  }

  Future<void> updateCountryStatus(String id, String status) async {
    final visitedAt = status == 'visited'
        ? DateTime.now().millisecondsSinceEpoch
        : null;
    await (update(countries)..where((c) => c.id.equals(id))).write(
      CountriesCompanion(status: Value(status), visitedAt: Value(visitedAt)),
    );
  }

  /// Recalculate country status from its travel places' max status
  Future<void> recalculateCountryStatus(String countryId) async {
    final placeList = await (select(
      travelPlaces,
    )..where((t) => t.countryId.equals(countryId))).get();

    if (placeList.isEmpty) return;

    const priorityOrder = ['default', 'wishlist', 'planned', 'visited'];
    String maxStatus = 'default';

    for (final place in placeList) {
      if (priorityOrder.indexOf(place.status) >
          priorityOrder.indexOf(maxStatus)) {
        maxStatus = place.status;
      }
    }

    await updateCountryStatus(countryId, maxStatus);
  }

  /// Find the nearest country to given coordinates.
  Future<Country?> findNearestCountry(double lat, double lon) async {
    final all = await getAllCountries();
    if (all.isEmpty) return null;

    Country? closest;
    double minDist = double.infinity;
    for (final c in all) {
      final d = (c.lat - lat) * (c.lat - lat) + (c.lon - lon) * (c.lon - lon);
      if (d < minDist) {
        minDist = d;
        closest = c;
      }
    }
    return closest;
  }
}
