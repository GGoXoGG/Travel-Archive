PRAGMA foreign_keys = ON;
PRAGMA user_version = 3;

CREATE TABLE geo_meta (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE countries (
  id INTEGER PRIMARY KEY,
  stable_id TEXT NOT NULL UNIQUE,
  iso2 TEXT NOT NULL UNIQUE,
  iso3 TEXT,
  center_lat REAL NOT NULL CHECK(center_lat BETWEEN -90.0 AND 90.0),
  center_lon REAL NOT NULL CHECK(center_lon BETWEEN -180.0 AND 180.0),
  display_rank INTEGER NOT NULL DEFAULT 0 CHECK(display_rank >= 0)
);

-- User-visible Country region/filter hierarchy. Provider IDs are intentionally absent.
CREATE TABLE admin_regions (
  id INTEGER PRIMARY KEY,
  stable_id TEXT NOT NULL UNIQUE,
  country_id INTEGER NOT NULL REFERENCES countries(id),
  parent_region_id INTEGER REFERENCES admin_regions(id),
  admin_level INTEGER NOT NULL,
  region_code TEXT NOT NULL,
  center_lat REAL,
  center_lon REAL,
  UNIQUE(country_id, admin_level, region_code)
);

CREATE INDEX idx_admin_region_country_level
  ON admin_regions(country_id, admin_level, id);

CREATE TABLE destinations (
  id INTEGER PRIMARY KEY,
  stable_id TEXT NOT NULL UNIQUE,
  country_id INTEGER NOT NULL REFERENCES countries(id),
  parent_destination_id INTEGER REFERENCES destinations(id),
  destination_kind INTEGER NOT NULL,
  center_lat REAL NOT NULL CHECK(center_lat BETWEEN -90.0 AND 90.0),
  center_lon REAL NOT NULL CHECK(center_lon BETWEEN -180.0 AND 180.0),
  display_rank INTEGER NOT NULL DEFAULT 0 CHECK(display_rank >= 0)
);

CREATE INDEX idx_destination_country_rank
  ON destinations(country_id, display_rank, id);

-- Preserves current Country-surface semantics without separate TSV/GeoNames runtime data.
-- override_action: 0 none, 1 force_surface, 2 force_search_only, 3 force_hidden.
CREATE TABLE destination_surface_facts (
  destination_id INTEGER NOT NULL PRIMARY KEY REFERENCES destinations(id),
  population INTEGER NOT NULL DEFAULT 0 CHECK(population >= 0),
  admin_level INTEGER NOT NULL DEFAULT 0,
  feature_code TEXT NOT NULL DEFAULT '',
  is_capital INTEGER NOT NULL DEFAULT 0 CHECK(is_capital IN (0,1)),
  reference_poi_count INTEGER NOT NULL DEFAULT 0 CHECK(reference_poi_count >= 0),
  admin1_region_id INTEGER REFERENCES admin_regions(id),
  admin2_region_id INTEGER REFERENCES admin_regions(id),
  override_action INTEGER NOT NULL DEFAULT 0 CHECK(override_action BETWEEN 0 AND 3),
  score_delta REAL NOT NULL DEFAULT 0
);

CREATE INDEX idx_surface_admin1
  ON destination_surface_facts(admin1_region_id, destination_id);

CREATE TABLE categories (
  id INTEGER PRIMARY KEY,
  stable_key TEXT NOT NULL UNIQUE,
  parent_id INTEGER REFERENCES categories(id),
  default_render_class INTEGER NOT NULL
);

CREATE TABLE pois (
  id INTEGER PRIMARY KEY,
  stable_id TEXT NOT NULL UNIQUE,
  destination_id INTEGER NOT NULL REFERENCES destinations(id),
  lat REAL NOT NULL CHECK(lat BETWEEN -90.0 AND 90.0),
  lon REAL NOT NULL CHECK(lon BETWEEN -180.0 AND 180.0),
  category_id INTEGER NOT NULL REFERENCES categories(id),
  render_class INTEGER NOT NULL,
  display_rank INTEGER NOT NULL DEFAULT 0 CHECK(display_rank >= 0),
  wikidata_qid TEXT
);

CREATE INDEX idx_poi_destination_rank
  ON pois(destination_id, display_rank, id);

-- Default Nearby candidate accelerator. Exact Haversine/geodesic filtering follows.
CREATE INDEX idx_poi_lat_lon
  ON pois(lat, lon, id);

-- Build-selected Wikimedia Commons routes.
-- The runtime stores neither URLs nor attribution blobs here.
CREATE TABLE poi_commons_hints (
  poi_id INTEGER NOT NULL REFERENCES pois(id),
  position INTEGER NOT NULL CHECK(position BETWEEN 0 AND 4),
  commons_page_id INTEGER NOT NULL CHECK(commons_page_id > 0),
  PRIMARY KEY(poi_id, position),
  UNIQUE(poi_id, commons_page_id)
) WITHOUT ROWID;

-- Antimeridian-safe camera/offline/download bounds.
CREATE TABLE entity_bounds_parts (
  entity_type INTEGER NOT NULL,      -- 1 country, 2 admin region, 3 destination
  entity_id INTEGER NOT NULL,
  part_index INTEGER NOT NULL,
  min_lat REAL NOT NULL CHECK(min_lat BETWEEN -90.0 AND 90.0),
  min_lon REAL NOT NULL CHECK(min_lon BETWEEN -180.0 AND 180.0),
  max_lat REAL NOT NULL CHECK(max_lat BETWEEN -90.0 AND 90.0),
  max_lon REAL NOT NULL CHECK(max_lon BETWEEN -180.0 AND 180.0),
  PRIMARY KEY(entity_type, entity_id, part_index),
  CHECK(min_lat <= max_lat),
  CHECK(min_lon <= max_lon)
) WITHOUT ROWID;

CREATE TABLE entity_redirects (
  entity_type INTEGER NOT NULL,
  old_stable_id TEXT NOT NULL,
  new_stable_id TEXT NOT NULL,
  reason_code INTEGER NOT NULL,
  PRIMARY KEY(entity_type, old_stable_id)
) WITHOUT ROWID;
