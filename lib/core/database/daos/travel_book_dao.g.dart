// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'travel_book_dao.dart';

// ignore_for_file: type=lint
mixin _$TravelBookDaoMixin on DatabaseAccessor<AppDatabase> {
  $TripsTable get trips => attachedDatabase.trips;
  $TravelBookProjectsTable get travelBookProjects =>
      attachedDatabase.travelBookProjects;
  $CountriesTable get countries => attachedDatabase.countries;
  $TravelPlacesTable get travelPlaces => attachedDatabase.travelPlaces;
  $PoisTable get pois => attachedDatabase.pois;
  $MemoryEntriesTable get memoryEntries => attachedDatabase.memoryEntries;
  $TravelBookMemorySelectionsTable get travelBookMemorySelections =>
      attachedDatabase.travelBookMemorySelections;
  $TravelBookPagesTable get travelBookPages => attachedDatabase.travelBookPages;
  $PhotosTable get photos => attachedDatabase.photos;
  $TravelBookPhotoMetricsTable get travelBookPhotoMetrics =>
      attachedDatabase.travelBookPhotoMetrics;
  TravelBookDaoManager get managers => TravelBookDaoManager(this);
}

class TravelBookDaoManager {
  final _$TravelBookDaoMixin _db;
  TravelBookDaoManager(this._db);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db.attachedDatabase, _db.trips);
  $$TravelBookProjectsTableTableManager get travelBookProjects =>
      $$TravelBookProjectsTableTableManager(
        _db.attachedDatabase,
        _db.travelBookProjects,
      );
  $$CountriesTableTableManager get countries =>
      $$CountriesTableTableManager(_db.attachedDatabase, _db.countries);
  $$TravelPlacesTableTableManager get travelPlaces =>
      $$TravelPlacesTableTableManager(_db.attachedDatabase, _db.travelPlaces);
  $$PoisTableTableManager get pois =>
      $$PoisTableTableManager(_db.attachedDatabase, _db.pois);
  $$MemoryEntriesTableTableManager get memoryEntries =>
      $$MemoryEntriesTableTableManager(_db.attachedDatabase, _db.memoryEntries);
  $$TravelBookMemorySelectionsTableTableManager
  get travelBookMemorySelections =>
      $$TravelBookMemorySelectionsTableTableManager(
        _db.attachedDatabase,
        _db.travelBookMemorySelections,
      );
  $$TravelBookPagesTableTableManager get travelBookPages =>
      $$TravelBookPagesTableTableManager(
        _db.attachedDatabase,
        _db.travelBookPages,
      );
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db.attachedDatabase, _db.photos);
  $$TravelBookPhotoMetricsTableTableManager get travelBookPhotoMetrics =>
      $$TravelBookPhotoMetricsTableTableManager(
        _db.attachedDatabase,
        _db.travelBookPhotoMetrics,
      );
}
