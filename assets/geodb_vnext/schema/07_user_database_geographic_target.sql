-- Geographic target slice for the existing mutable AppDatabase.
-- Integrate into the next Drift migration; do not replace unrelated user tables.
PRAGMA foreign_keys = ON;

-- Generic relation replaces patch5_poi_user_relations' FK to mutable reference POIs.
-- subject_kind: reference_poi / user_poi / destination / country
CREATE TABLE geo_entity_user_relations (
  subject_kind TEXT NOT NULL,
  subject_id TEXT NOT NULL,          -- stable catalog ID or user UUID
  is_favorite INTEGER NOT NULL DEFAULT 0 CHECK(is_favorite IN (0,1)),
  is_planned INTEGER NOT NULL DEFAULT 0 CHECK(is_planned IN (0,1)),
  updated_at INTEGER NOT NULL,
  PRIMARY KEY(subject_kind, subject_id)
) WITHOUT ROWID;

-- Long-press custom places only. No remote-discovered origin.
-- Optional OSM identity is tile-feature interaction context, not an API dependency.
CREATE TABLE user_pois (
  id TEXT NOT NULL PRIMARY KEY,
  stable_id TEXT NOT NULL UNIQUE,
  destination_stable_id TEXT NOT NULL,
  country_iso2 TEXT NOT NULL,
  name TEXT NOT NULL,
  lat REAL NOT NULL CHECK(lat BETWEEN -90.0 AND 90.0),
  lon REAL NOT NULL CHECK(lon BETWEEN -180.0 AND 180.0),
  category_key TEXT NOT NULL,
  description TEXT,
  osm_type TEXT CHECK(osm_type IS NULL OR osm_type IN ('node','way','relation')),
  osm_id INTEGER CHECK(osm_id IS NULL OR osm_id > 0),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  CHECK((osm_type IS NULL) = (osm_id IS NULL))
) WITHOUT ROWID;

CREATE INDEX idx_user_poi_destination
  ON user_pois(destination_stable_id, updated_at DESC);

CREATE INDEX idx_user_poi_lat_lon
  ON user_pois(lat, lon, id);

-- Cross-database foreign keys to immutable geo_core are impossible/undesirable.
-- Keep historical snapshots so memories survive catalog deletes/rekeys.
CREATE TABLE memory_geo_links (
  memory_id TEXT NOT NULL PRIMARY KEY,
  reference_poi_stable_id TEXT,
  user_poi_id TEXT REFERENCES user_pois(id) ON DELETE SET NULL,
  destination_stable_id TEXT NOT NULL,
  country_iso2 TEXT NOT NULL,
  snapshot_name TEXT,
  snapshot_lat REAL,
  snapshot_lon REAL,
  snapshot_category_key TEXT,
  CHECK(reference_poi_stable_id IS NULL OR user_poi_id IS NULL)
) WITHOUT ROWID;

CREATE INDEX idx_memory_geo_reference
  ON memory_geo_links(reference_poi_stable_id);

CREATE INDEX idx_memory_geo_user_poi
  ON memory_geo_links(user_poi_id);

CREATE INDEX idx_memory_geo_destination
  ON memory_geo_links(destination_stable_id);

CREATE INDEX idx_memory_geo_country
  ON memory_geo_links(country_iso2);

CREATE TABLE memory_draft_geo_links (
  draft_id TEXT NOT NULL PRIMARY KEY,
  reference_poi_stable_id TEXT,
  user_poi_id TEXT REFERENCES user_pois(id) ON DELETE SET NULL,
  destination_stable_id TEXT NOT NULL,
  country_iso2 TEXT NOT NULL,
  snapshot_name TEXT,
  snapshot_lat REAL,
  snapshot_lon REAL,
  snapshot_category_key TEXT,
  CHECK(reference_poi_stable_id IS NULL OR user_poi_id IS NULL)
) WITHOUT ROWID;

-- VNext target for application metadata only; MapLibre Native still owns tile/style bytes.
CREATE TABLE offline_city_regions_vnext (
  logical_region_id TEXT NOT NULL PRIMARY KEY,
  destination_stable_id TEXT NOT NULL,
  city_name_snapshot TEXT NOT NULL,
  bounds_json TEXT NOT NULL,
  bounds_hash TEXT NOT NULL,
  min_zoom REAL NOT NULL,
  max_zoom REAL NOT NULL,
  light_native_region_id INTEGER,
  dark_native_region_id INTEGER,
  state TEXT NOT NULL,
  estimated_min_bytes INTEGER NOT NULL,
  estimated_max_bytes INTEGER NOT NULL,
  actual_bytes INTEGER NOT NULL DEFAULT 0,
  tile_count INTEGER NOT NULL,
  provider TEXT NOT NULL,
  provider_version TEXT NOT NULL,
  light_style_version TEXT NOT NULL,
  dark_style_version TEXT NOT NULL,
  catalog_revision TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  completed_at INTEGER,
  last_validated_at INTEGER,
  failure_code TEXT,
  active_theme TEXT NOT NULL DEFAULT '',
  theme_selection TEXT NOT NULL DEFAULT 'both',
  include_ideographs INTEGER NOT NULL DEFAULT 0 CHECK(include_ideographs IN (0,1))
) WITHOUT ROWID;

-- Existing patch5_visit_records remains structurally useful.
-- Migration rule: remap `subject_id` to stable catalog IDs/user_pois IDs;
-- never retain revision-local geo_core integer IDs.
