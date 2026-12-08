import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../core/database/app_database.dart';
import '../core/utils/id_generator.dart';

/// Seed famous POIs (predefined tourist attractions)
/// Only inserts POIs whose parent TravelPlace exists in DB
Future<void> seedPois(AppDatabase db) async {
  // First get all existing TravelPlace IDs to avoid FK violations
  final existingPlaces = await db.select(db.travelPlaces).get();
  final existingPlaceIds = existingPlaces.map((p) => p.id).toSet();
  debugPrint('📍 Seed POIs: ${existingPlaceIds.length} travel places exist');

  final pois = <PoisCompanion>[];
  for (final p in _poiData) {
    final placeId = IdGenerator.destinationId(
      p['countryIso'] as String,
      p['destinationName'] as String,
      p['cityLat'] as double,
      p['cityLon'] as double,
      null,
    );

    // Skip if parent TravelPlace doesn't exist
    if (!existingPlaceIds.contains(placeId)) {
      debugPrint('⏭️ Skipping POI "${p['name']}" — parent place not found');
      continue;
    }

    final id = IdGenerator.poiId(
      placeId,
      p['name'] as String,
      p['lat'] as double,
      p['lon'] as double,
    );
    pois.add(
      PoisCompanion(
        id: Value(id),
        travelPlaceId: Value(placeId),
        name: Value(p['name'] as String),
        type: Value(p['type'] as String),
        lat: Value(p['lat'] as double),
        lon: Value(p['lon'] as double),
        isPredefined: const Value(true),
        isUserCreated: const Value(false),
      ),
    );
  }

  if (pois.isEmpty) {
    debugPrint('📍 No POIs to seed (no matching travel places)');
    return;
  }

  await db.batch((batch) {
    batch.insertAll(db.pois, pois, mode: InsertMode.insertOrIgnore);
  });
  debugPrint('✅ Seeded ${pois.length} POIs');
}

const List<Map<String, dynamic>> _poiData = [
  // Istanbul
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Kız Kulesi',
    'type': 'monument',
    'lat': 41.0211,
    'lon': 29.0041,
  },
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Ayasofya',
    'type': 'monument',
    'lat': 41.0086,
    'lon': 28.9802,
  },
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Sultanahmet Camii',
    'type': 'monument',
    'lat': 41.0054,
    'lon': 28.9768,
  },
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Topkapı Sarayı',
    'type': 'museum',
    'lat': 41.0115,
    'lon': 28.9833,
  },
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Galata Kulesi',
    'type': 'monument',
    'lat': 41.0256,
    'lon': 28.9741,
  },
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Kapalıçarşı',
    'type': 'monument',
    'lat': 41.0108,
    'lon': 28.9680,
  },
  {
    'countryIso': 'TR',
    'destinationName': 'Istanbul',
    'cityLat': 41.0082,
    'cityLon': 28.9784,
    'name': 'Yerebatan Sarnıcı',
    'type': 'monument',
    'lat': 41.0084,
    'lon': 28.9779,
  },
  // Ankara
  {
    'countryIso': 'TR',
    'destinationName': 'Ankara',
    'cityLat': 39.9334,
    'cityLon': 32.8597,
    'name': 'Anıtkabir',
    'type': 'monument',
    'lat': 39.9254,
    'lon': 32.8369,
  },
  // Paris
  {
    'countryIso': 'FR',
    'destinationName': 'Paris',
    'cityLat': 48.8566,
    'cityLon': 2.3522,
    'name': 'Eiffel Tower',
    'type': 'monument',
    'lat': 48.8584,
    'lon': 2.2945,
  },
  {
    'countryIso': 'FR',
    'destinationName': 'Paris',
    'cityLat': 48.8566,
    'cityLon': 2.3522,
    'name': 'Louvre Museum',
    'type': 'museum',
    'lat': 48.8606,
    'lon': 2.3376,
  },
  {
    'countryIso': 'FR',
    'destinationName': 'Paris',
    'cityLat': 48.8566,
    'cityLon': 2.3522,
    'name': 'Notre-Dame',
    'type': 'monument',
    'lat': 48.8530,
    'lon': 2.3499,
  },
  // Rome
  {
    'countryIso': 'IT',
    'destinationName': 'Rome',
    'cityLat': 41.9028,
    'cityLon': 12.4964,
    'name': 'Colosseum',
    'type': 'monument',
    'lat': 41.8902,
    'lon': 12.4922,
  },
  {
    'countryIso': 'IT',
    'destinationName': 'Rome',
    'cityLat': 41.9028,
    'cityLon': 12.4964,
    'name': 'Vatican Museum',
    'type': 'museum',
    'lat': 41.9065,
    'lon': 12.4536,
  },
  {
    'countryIso': 'IT',
    'destinationName': 'Rome',
    'cityLat': 41.9028,
    'cityLon': 12.4964,
    'name': 'Trevi Fountain',
    'type': 'monument',
    'lat': 41.9009,
    'lon': 12.4833,
  },
  // London
  {
    'countryIso': 'GB',
    'destinationName': 'London',
    'cityLat': 51.5074,
    'cityLon': -0.1278,
    'name': 'Big Ben',
    'type': 'monument',
    'lat': 51.5007,
    'lon': -0.1246,
  },
  {
    'countryIso': 'GB',
    'destinationName': 'London',
    'cityLat': 51.5074,
    'cityLon': -0.1278,
    'name': 'Tower of London',
    'type': 'monument',
    'lat': 51.5081,
    'lon': -0.0759,
  },
  {
    'countryIso': 'GB',
    'destinationName': 'London',
    'cityLat': 51.5074,
    'cityLon': -0.1278,
    'name': 'British Museum',
    'type': 'museum',
    'lat': 51.5194,
    'lon': -0.1270,
  },
  // New York
  {
    'countryIso': 'US',
    'destinationName': 'New York',
    'cityLat': 40.7128,
    'cityLon': -74.0060,
    'name': 'Statue of Liberty',
    'type': 'monument',
    'lat': 40.6892,
    'lon': -74.0445,
  },
  {
    'countryIso': 'US',
    'destinationName': 'New York',
    'cityLat': 40.7128,
    'cityLon': -74.0060,
    'name': 'Times Square',
    'type': 'monument',
    'lat': 40.7580,
    'lon': -73.9855,
  },
  {
    'countryIso': 'US',
    'destinationName': 'New York',
    'cityLat': 40.7128,
    'cityLon': -74.0060,
    'name': 'Central Park',
    'type': 'park',
    'lat': 40.7829,
    'lon': -73.9654,
  },
  // Tokyo
  {
    'countryIso': 'JP',
    'destinationName': 'Tokyo',
    'cityLat': 35.6762,
    'cityLon': 139.6503,
    'name': 'Senso-ji Temple',
    'type': 'monument',
    'lat': 35.7148,
    'lon': 139.7967,
  },
  {
    'countryIso': 'JP',
    'destinationName': 'Tokyo',
    'cityLat': 35.6762,
    'cityLon': 139.6503,
    'name': 'Tokyo Tower',
    'type': 'monument',
    'lat': 35.6586,
    'lon': 139.7454,
  },
  // Cairo
  {
    'countryIso': 'EG',
    'destinationName': 'Cairo',
    'cityLat': 30.0444,
    'cityLon': 31.2357,
    'name': 'Pyramids of Giza',
    'type': 'monument',
    'lat': 29.9792,
    'lon': 31.1342,
  },
  {
    'countryIso': 'EG',
    'destinationName': 'Cairo',
    'cityLat': 30.0444,
    'cityLon': 31.2357,
    'name': 'Egyptian Museum',
    'type': 'museum',
    'lat': 30.0478,
    'lon': 31.2336,
  },
  // Barcelona
  {
    'countryIso': 'ES',
    'destinationName': 'Barcelona',
    'cityLat': 41.3874,
    'cityLon': 2.1686,
    'name': 'Sagrada Familia',
    'type': 'monument',
    'lat': 41.4036,
    'lon': 2.1744,
  },
  {
    'countryIso': 'ES',
    'destinationName': 'Barcelona',
    'cityLat': 41.3874,
    'cityLon': 2.1686,
    'name': 'Park Güell',
    'type': 'park',
    'lat': 41.4145,
    'lon': 2.1527,
  },
  // Dubai
  {
    'countryIso': 'AE',
    'destinationName': 'Dubai',
    'cityLat': 25.2048,
    'cityLon': 55.2708,
    'name': 'Burj Khalifa',
    'type': 'monument',
    'lat': 25.1972,
    'lon': 55.2744,
  },
  // Berlin
  {
    'countryIso': 'DE',
    'destinationName': 'Berlin',
    'cityLat': 52.5200,
    'cityLon': 13.4050,
    'name': 'Brandenburg Gate',
    'type': 'monument',
    'lat': 52.5163,
    'lon': 13.3777,
  },
  // Madrid
  {
    'countryIso': 'ES',
    'destinationName': 'Madrid',
    'cityLat': 40.4168,
    'cityLon': -3.7038,
    'name': 'Prado Museum',
    'type': 'museum',
    'lat': 40.4138,
    'lon': -3.6921,
  },
];
