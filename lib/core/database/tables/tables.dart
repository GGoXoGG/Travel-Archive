import 'package:drift/drift.dart';

class Countries extends Table {
  TextColumn get id => text()(); // ISO code: 'TR'
  TextColumn get name => text()();
  TextColumn get status => text().withDefault(const Constant('default'))();
  IntColumn get visitedAt => integer().nullable()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  TextColumn get placeHydrationState =>
      text().withDefault(const Constant('none'))();
  IntColumn get placesHydratedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Legacy geographic place table for administrative areas and settlements.
/// Hierarchy: Country(0) → Admin1(1) → Admin2(2) → Settlement(3) → POI
class TravelPlaces extends Table {
  TextColumn get id => text()();
  TextColumn get countryId =>
      text().references(Countries, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get source => text().withDefault(const Constant('unknown'))();
  TextColumn get hydrationState => text().withDefault(const Constant('stub'))();
  TextColumn get status => text().withDefault(const Constant('default'))();
  IntColumn get visitedAt => integer().nullable()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();

  // GeoNames identity — UNIQUE for idempotent ingestion
  TextColumn get geonameId => text().nullable().unique()();
  TextColumn get featureCode => text().withDefault(const Constant('PPL'))();
  IntColumn get adminLevel => integer().withDefault(const Constant(1))();
  TextColumn get parentId => text().nullable()(); // parent TravelPlace id

  // Scoring + filtering
  IntColumn get population => integer().withDefault(const Constant(0))();
  RealColumn get importanceScore => real().withDefault(const Constant(0))();

  // Lazy loading + cache
  BoolColumn get isLoaded => boolean().withDefault(const Constant(false))();
  IntColumn get lastSeededAt => integer().nullable()();
  TextColumn get poiHydrationState =>
      text().withDefault(const Constant('none'))();
  IntColumn get poisHydratedAt => integer().nullable()();
  BoolColumn get isCapital => boolean().withDefault(const Constant(false))();
  BoolColumn get userPromoted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class TravelPlaceLocalizedNames extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get travelPlaceId =>
      text().references(TravelPlaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get locale => text()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text().withDefault(const Constant(''))();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
  TextColumn get source => text().withDefault(const Constant('unknown'))();
  IntColumn get fetchedAt => integer()();
}

class Pois extends Table {
  TextColumn get id => text()();
  TextColumn get travelPlaceId =>
      text().references(TravelPlaces, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get source => text().withDefault(const Constant('unknown'))();
  TextColumn get hydrationState => text().withDefault(const Constant('stub'))();
  TextColumn get type => text().withDefault(const Constant('other'))();
  TextColumn get status => text().withDefault(const Constant('default'))();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  BoolColumn get isPredefined => boolean().withDefault(const Constant(false))();
  BoolColumn get isUserCreated =>
      boolean().withDefault(const Constant(false))();

  // OpenTripMap enrichment
  TextColumn get otmXid => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  IntColumn get detailsHydratedAt => integer().nullable()();
  TextColumn get wikidataId => text().nullable()();

  /// Epoch ms of last deterministic localization failure.
  /// Set only when SPARQL + Overpass + NameSearch all return 0 results
  /// (NOT set for network/timeout/rate-limit failures).
  /// Retry after 7 days.
  IntColumn get lastLocalizationFailedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class PoiLocalizedNames extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get poiId =>
      text().references(Pois, #id, onDelete: KeyAction.cascade)();
  TextColumn get locale => text()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text().withDefault(const Constant(''))();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
  TextColumn get source => text().withDefault(const Constant('unknown'))();
  IntColumn get fetchedAt => integer()();
}

class PoiLocalizedContents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get poiId =>
      text().references(Pois, #id, onDelete: KeyAction.cascade)();
  TextColumn get locale => text()();
  TextColumn get contentType =>
      text().withDefault(const Constant('description'))();
  TextColumn get title => text().nullable()();
  TextColumn get body => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('unknown'))();
  IntColumn get fetchedAt => integer()();
}

/// Trip = User-created travel grouping (e.g. "2024 Ekim Avrupa")
class Trips extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get title => text()();
  TextColumn get coverPhotoPath => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class MemoryEntries extends Table {
  TextColumn get id => text()(); // UUID
  /// Deprecated presentation compatibility field. Stable geography lives in
  /// `memory_geo_links`; this column deliberately has no reference-table FK.
  TextColumn get poiId => text().nullable()();

  /// A memory is allowed to be POI-less, but it must retain its city/place
  /// context whenever that context was known at creation time.  This keeps a
  /// user unlinking an incorrect POI from silently removing the memory from
  /// its city, statistics and city-scoped lists.
  /// Deprecated presentation compatibility field. Persistent identity lives in
  /// `memory_geo_links.destination_stable_id`.
  TextColumn get travelPlaceId => text().nullable()();
  TextColumn get tripId =>
      text().nullable().references(Trips, #id, onDelete: KeyAction.setNull)();
  TextColumn get title => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get entryDateTime => integer()();
  IntColumn get rating => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Photos extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get memoryEntryId =>
      text().references(MemoryEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get localPath => text()();
  TextColumn get thumbnailPath => text().nullable()();
  IntColumn get createdAt => integer()();
  TextColumn get exifData => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Nearby POI cache — grid-snapped coordinates prevent GPS jitter cache misses.
/// Cache key: latGrid + lonGrid + radiusM
/// TTL: 24 hours
class NearbyCache extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get latGrid => real()(); // snapped: (lat * 100).round() / 100
  RealColumn get lonGrid => real()(); // snapped: (lon * 100).round() / 100
  IntColumn get radiusM => integer().withDefault(const Constant(5000))();
  TextColumn get locale => text().withDefault(const Constant('en'))();
  TextColumn get responseJson => text()(); // JSON array of TripPoi
  IntColumn get fetchedAt => integer()(); // epoch millis
}

/// Application-owned metadata for one logical city download.
///
/// Tile and style binaries deliberately remain in MapLibre Native's own shared
/// offline database. This table only reconciles stable app intent with the
/// two native (light/dark) region identifiers after restart or restore.
class OfflineCityRegions extends Table {
  TextColumn get logicalRegionId => text()();
  TextColumn get destinationId => text()();
  TextColumn get destinationName => text()();
  // Kept for compatibility with the first offline-city metadata release.
  // The canonical bounded rectangle is stored in [boundsJson]. Defaults let
  // the newer raw repository write the canonical form without maintaining a
  // second representation.
  RealColumn get south => real().withDefault(const Constant(0))();
  RealColumn get west => real().withDefault(const Constant(0))();
  RealColumn get north => real().withDefault(const Constant(0))();
  RealColumn get east => real().withDefault(const Constant(0))();
  TextColumn get boundsJson => text().withDefault(const Constant('{}'))();
  TextColumn get boundsHash => text()();
  RealColumn get minZoom => real()();
  RealColumn get maxZoom => real()();
  IntColumn get lightNativeRegionId => integer().nullable()();
  IntColumn get darkNativeRegionId => integer().nullable()();
  TextColumn get state => text().withDefault(const Constant('notDownloaded'))();
  IntColumn get estimatedMinBytes => integer()();
  IntColumn get estimatedMaxBytes => integer()();
  IntColumn get actualBytes => integer().withDefault(const Constant(0))();
  IntColumn get tileCount => integer()();
  TextColumn get provider => text()();
  TextColumn get providerVersion => text()();
  TextColumn get lightStyleVersion => text()();
  TextColumn get darkStyleVersion => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get completedAt => integer().nullable()();
  IntColumn get lastValidatedAt => integer().nullable()();
  TextColumn get failureCode => text().nullable()();
  TextColumn get activeTheme => text().withDefault(const Constant(''))();
  TextColumn get themeSelection => text().withDefault(const Constant('both'))();
  BoolColumn get includeIdeographs =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {logicalRegionId};
}

/// Autosaved memory drafts that can be resumed later.
/// Single-row table (key = "draft") — stores in-progress memory.
class MemoryDrafts extends Table {
  TextColumn get id => text()(); // always "draft"
  TextColumn get poiId => text().nullable()();
  TextColumn get placeId => text().nullable()();
  TextColumn get countryId => text().nullable()();
  TextColumn get tripId => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get entryDateTime => integer().nullable()();
  IntColumn get rating => integer().nullable()();
  TextColumn get photoTempPathsJson => text().nullable()(); // JSON array
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

// =============================================================================
// Travel Book V2 tables
// =============================================================================

/// A Travel Book draft project. A source trip is useful provenance, not
/// ownership: deleting a trip must leave the generated book accessible as a
/// standalone book with its frozen source snapshot.
class TravelBookProjects extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get sourceTripId =>
      text().nullable().references(Trips, #id, onDelete: KeyAction.setNull)();
  TextColumn get sourceState => text().withDefault(const Constant('linked'))();
  TextColumn get sourceSnapshotJson => text().nullable()();
  TextColumn get title => text()();
  TextColumn get subtitle => text().nullable()();
  TextColumn get themeId => text()();
  TextColumn get formatId =>
      text().withDefault(const Constant('polarstepsLandscape297x210'))();
  TextColumn get themeColorId =>
      text().withDefault(const Constant('oceanBlue'))();
  TextColumn get coverPhotoId => text().nullable()();
  TextColumn get coverStyle => text().withDefault(const Constant('hero'))();
  TextColumn get titleAlignment => text().withDefault(const Constant('left'))();
  TextColumn get coverTitlePosition =>
      text().withDefault(const Constant('centerBottom'))();
  TextColumn get bookAuthor => text().nullable()();
  TextColumn get titlePagePhotoId => text().nullable()();
  TextColumn get localeTag => text()();
  BoolColumn get mapPagesEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showStepText => boolean().withDefault(const Constant(true))();
  TextColumn get editorStateJson => text().nullable()();
  IntColumn get editorStateVersion =>
      integer().withDefault(const Constant(0))();
  IntColumn get generatorVersion => integer().withDefault(const Constant(1))();
  IntColumn get layoutEngineVersion =>
      integer().withDefault(const Constant(1))();
  IntColumn get draftRevision => integer().withDefault(const Constant(0))();
  IntColumn get generatedRevision => integer().withDefault(const Constant(0))();
  IntColumn get exportedRevision => integer().withDefault(const Constant(0))();
  TextColumn get lastGeneratedSpecJsonHash => text().nullable()();
  TextColumn get previewState => text().withDefault(const Constant('empty'))();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get lastGeneratedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Which memories from the source trip are included in the book.
class TravelBookMemorySelections extends Table {
  TextColumn get projectId =>
      text().references(TravelBookProjects, #id, onDelete: KeyAction.cascade)();
  TextColumn get memoryId => text().references(MemoryEntries, #id)();
  IntColumn get sortOrder => integer()();
  BoolColumn get isIncluded => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {projectId, memoryId};
}

/// Persisted page of a book project. Layout is stored as canonical spec JSON.
class TravelBookPages extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get projectId =>
      text().references(TravelBookProjects, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageNumber => integer()();
  TextColumn get pageKind => text()();
  TextColumn get templateId => text()();
  TextColumn get memoryId => text().nullable().references(MemoryEntries, #id)();
  BoolColumn get isManual => boolean().withDefault(const Constant(false))();
  TextColumn get specJson => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached photo dimensions to avoid re-probing disk on every generation.
class TravelBookPhotoMetrics extends Table {
  TextColumn get photoId =>
      text().references(Photos, #id, onDelete: KeyAction.cascade)();
  IntColumn get width => integer()();
  IntColumn get height => integer()();
  TextColumn get orientation => text()();
  TextColumn get dominantColorHex => text().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {photoId};
}
