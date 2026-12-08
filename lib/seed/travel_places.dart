import 'package:drift/drift.dart';
import '../core/database/app_database.dart';
import '../core/utils/id_generator.dart';

/// Seed popular travel places for major countries (demo/fallback data)
Future<void> seedTravelPlaces(AppDatabase db) async {
  final places = _placeData.map((c) {
    final id = IdGenerator.destinationId(
      c['countryIso'] as String,
      c['name'] as String,
      c['lat'] as double,
      c['lon'] as double,
      null,
    );
    return TravelPlacesCompanion(
      id: Value(id),
      countryId: Value(c['countryIso'] as String),
      name: Value(c['name'] as String),
      lat: Value(c['lat'] as double),
      lon: Value(c['lon'] as double),
      featureCode: Value(c['featureCode'] as String? ?? 'PPLA'),
      adminLevel: Value(c['adminLevel'] as int? ?? 1),
      population: Value(c['population'] as int? ?? 0),
      isCapital: Value(c['isCapital'] as bool? ?? false),
      status: const Value('default'),
    );
  }).toList();

  await db.batch((batch) {
    batch.insertAll(db.travelPlaces, places, mode: InsertMode.insertOrIgnore);
  });
}

const List<Map<String, dynamic>> _placeData = [
  // Turkey
  {
    'countryIso': 'TR',
    'name': 'Istanbul',
    'lat': 41.0082,
    'lon': 28.9784,
    'population': 15460000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  {
    'countryIso': 'TR',
    'name': 'Ankara',
    'lat': 39.9334,
    'lon': 32.8597,
    'population': 5663000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  {
    'countryIso': 'TR',
    'name': 'Izmir',
    'lat': 38.4237,
    'lon': 27.1428,
    'population': 4394000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  {
    'countryIso': 'TR',
    'name': 'Antalya',
    'lat': 36.8969,
    'lon': 30.7133,
    'population': 2548000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  {
    'countryIso': 'TR',
    'name': 'Bursa',
    'lat': 40.1827,
    'lon': 29.0665,
    'population': 3101000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  // USA
  {
    'countryIso': 'US',
    'name': 'New York',
    'lat': 40.7128,
    'lon': -74.0060,
    'population': 8336000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  {
    'countryIso': 'US',
    'name': 'Los Angeles',
    'lat': 34.0522,
    'lon': -118.2437,
    'population': 3979000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  {
    'countryIso': 'US',
    'name': 'Washington',
    'lat': 38.9072,
    'lon': -77.0369,
    'population': 689545,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  // UK
  {
    'countryIso': 'GB',
    'name': 'London',
    'lat': 51.5074,
    'lon': -0.1278,
    'population': 8982000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  {
    'countryIso': 'GB',
    'name': 'Edinburgh',
    'lat': 55.9533,
    'lon': -3.1883,
    'population': 524930,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  // France
  {
    'countryIso': 'FR',
    'name': 'Paris',
    'lat': 48.8566,
    'lon': 2.3522,
    'population': 2161000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  // Italy
  {
    'countryIso': 'IT',
    'name': 'Rome',
    'lat': 41.9028,
    'lon': 12.4964,
    'population': 2873000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  {
    'countryIso': 'IT',
    'name': 'Venice',
    'lat': 45.4408,
    'lon': 12.3155,
    'population': 261905,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  // Japan
  {
    'countryIso': 'JP',
    'name': 'Tokyo',
    'lat': 35.6762,
    'lon': 139.6503,
    'population': 13960000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  {
    'countryIso': 'JP',
    'name': 'Kyoto',
    'lat': 35.0116,
    'lon': 135.7681,
    'population': 1475000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  // Germany
  {
    'countryIso': 'DE',
    'name': 'Berlin',
    'lat': 52.5200,
    'lon': 13.4050,
    'population': 3645000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  // Spain
  {
    'countryIso': 'ES',
    'name': 'Barcelona',
    'lat': 41.3874,
    'lon': 2.1686,
    'population': 1621000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
  {
    'countryIso': 'ES',
    'name': 'Madrid',
    'lat': 40.4168,
    'lon': -3.7038,
    'population': 3223000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  // Egypt
  {
    'countryIso': 'EG',
    'name': 'Cairo',
    'lat': 30.0444,
    'lon': 31.2357,
    'population': 9540000,
    'isCapital': true,
    'featureCode': 'PPLC',
    'adminLevel': 1,
  },
  // UAE
  {
    'countryIso': 'AE',
    'name': 'Dubai',
    'lat': 25.2048,
    'lon': 55.2708,
    'population': 3331000,
    'featureCode': 'PPLA',
    'adminLevel': 1,
  },
];
