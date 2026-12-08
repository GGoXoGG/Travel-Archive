// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'travel_place_dao.dart';

// ignore_for_file: type=lint
mixin _$TravelPlaceDaoMixin on DatabaseAccessor<AppDatabase> {
  $CountriesTable get countries => attachedDatabase.countries;
  $TravelPlacesTable get travelPlaces => attachedDatabase.travelPlaces;
  $TravelPlaceLocalizedNamesTable get travelPlaceLocalizedNames =>
      attachedDatabase.travelPlaceLocalizedNames;
  TravelPlaceDaoManager get managers => TravelPlaceDaoManager(this);
}

class TravelPlaceDaoManager {
  final _$TravelPlaceDaoMixin _db;
  TravelPlaceDaoManager(this._db);
  $$CountriesTableTableManager get countries =>
      $$CountriesTableTableManager(_db.attachedDatabase, _db.countries);
  $$TravelPlacesTableTableManager get travelPlaces =>
      $$TravelPlacesTableTableManager(_db.attachedDatabase, _db.travelPlaces);
  $$TravelPlaceLocalizedNamesTableTableManager get travelPlaceLocalizedNames =>
      $$TravelPlaceLocalizedNamesTableTableManager(
        _db.attachedDatabase,
        _db.travelPlaceLocalizedNames,
      );
}
