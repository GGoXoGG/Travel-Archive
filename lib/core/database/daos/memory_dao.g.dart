// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_dao.dart';

// ignore_for_file: type=lint
mixin _$MemoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $CountriesTable get countries => attachedDatabase.countries;
  $TravelPlacesTable get travelPlaces => attachedDatabase.travelPlaces;
  $PoisTable get pois => attachedDatabase.pois;
  $TripsTable get trips => attachedDatabase.trips;
  $MemoryEntriesTable get memoryEntries => attachedDatabase.memoryEntries;
  $PhotosTable get photos => attachedDatabase.photos;
  MemoryDaoManager get managers => MemoryDaoManager(this);
}

class MemoryDaoManager {
  final _$MemoryDaoMixin _db;
  MemoryDaoManager(this._db);
  $$CountriesTableTableManager get countries =>
      $$CountriesTableTableManager(_db.attachedDatabase, _db.countries);
  $$TravelPlacesTableTableManager get travelPlaces =>
      $$TravelPlacesTableTableManager(_db.attachedDatabase, _db.travelPlaces);
  $$PoisTableTableManager get pois =>
      $$PoisTableTableManager(_db.attachedDatabase, _db.pois);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db.attachedDatabase, _db.trips);
  $$MemoryEntriesTableTableManager get memoryEntries =>
      $$MemoryEntriesTableTableManager(_db.attachedDatabase, _db.memoryEntries);
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db.attachedDatabase, _db.photos);
}
