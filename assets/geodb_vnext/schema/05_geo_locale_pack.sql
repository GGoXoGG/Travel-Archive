-- Template: geo_locale_<locale>.db
PRAGMA user_version = 3;

CREATE TABLE locale_meta (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL
) WITHOUT ROWID;

-- search_key is a build-time normalized/compact key for exact/prefix ranking.
CREATE TABLE country_names (
  country_id INTEGER NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  search_key TEXT NOT NULL
);

CREATE INDEX idx_country_names_search
  ON country_names(search_key, country_id);

CREATE TABLE admin_region_names (
  admin_region_id INTEGER NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  search_key TEXT NOT NULL
);

CREATE TABLE destination_names (
  destination_id INTEGER NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  search_key TEXT NOT NULL
);

CREATE INDEX idx_destination_names_search
  ON destination_names(search_key, destination_id);

-- Sparse in non-English packs.
-- English pack is the baseline and MUST contain one display row per POI.
-- name_origin: 0 exact locale, 1 approved canonical fallback.
CREATE TABLE poi_names (
  poi_id INTEGER NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  search_key TEXT NOT NULL,
  name_origin INTEGER NOT NULL DEFAULT 0 CHECK(name_origin IN (0,1))
);

CREATE INDEX idx_poi_names_search
  ON poi_names(search_key, poi_id);

-- Aliases relevant to this locale. entity_type: 1 country, 2 destination, 3 POI.
CREATE TABLE entity_aliases (
  row_id INTEGER PRIMARY KEY,
  entity_type INTEGER NOT NULL,
  entity_id INTEGER NOT NULL,
  alias TEXT NOT NULL,
  search_key TEXT NOT NULL,
  UNIQUE(entity_type, entity_id, search_key)
);

CREATE INDEX idx_alias_exact_prefix
  ON entity_aliases(search_key, entity_id, entity_type);

-- Sparse. Title is the normal one-request routing key; page_id is durable repair identity.
CREATE TABLE wikipedia_pages (
  poi_id INTEGER NOT NULL PRIMARY KEY,
  page_id INTEGER NOT NULL CHECK(page_id > 0),
  title TEXT NOT NULL
);

-- Candidate retrieval. Builder inserts one compact document per entity containing
-- its primary display name plus accepted aliases. rowid == runtime entity integer id.
CREATE VIRTUAL TABLE country_search_fts USING fts5(
  search_text,
  content = '',
  tokenize = 'trigram',
  detail = 'none',
  columnsize = 0
);

CREATE VIRTUAL TABLE destination_search_fts USING fts5(
  search_text,
  content = '',
  tokenize = 'trigram',
  detail = 'none',
  columnsize = 0
);

CREATE VIRTUAL TABLE poi_search_fts USING fts5(
  search_text,
  content = '',
  tokenize = 'trigram',
  detail = 'none',
  columnsize = 0
);
