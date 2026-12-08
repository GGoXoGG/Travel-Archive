// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip_dao.dart';

// ignore_for_file: type=lint
mixin _$TripDaoMixin on DatabaseAccessor<AppDatabase> {
  $TripsTable get trips => attachedDatabase.trips;
  $CountriesTable get countries => attachedDatabase.countries;
  $TravelPlacesTable get travelPlaces => attachedDatabase.travelPlaces;
  $PoisTable get pois => attachedDatabase.pois;
  $MemoryEntriesTable get memoryEntries => attachedDatabase.memoryEntries;
  $PhotosTable get photos => attachedDatabase.photos;
  TripDaoManager get managers => TripDaoManager(this);
}

class TripDaoManager {
  final _$TripDaoMixin _db;
  TripDaoManager(this._db);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db.attachedDatabase, _db.trips);
  $$CountriesTableTableManager get countries =>
      $$CountriesTableTableManager(_db.attachedDatabase, _db.countries);
  $$TravelPlacesTableTableManager get travelPlaces =>
      $$TravelPlacesTableTableManager(_db.attachedDatabase, _db.travelPlaces);
  $$PoisTableTableManager get pois =>
      $$PoisTableTableManager(_db.attachedDatabase, _db.pois);
  $$MemoryEntriesTableTableManager get memoryEntries =>
      $$MemoryEntriesTableTableManager(_db.attachedDatabase, _db.memoryEntries);
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db.attachedDatabase, _db.photos);
}
