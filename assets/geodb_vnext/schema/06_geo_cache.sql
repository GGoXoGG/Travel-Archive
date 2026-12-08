-- Disposable runtime cache. Never backup as user truth.
PRAGMA user_version = 3;
PRAGMA auto_vacuum = INCREMENTAL;

CREATE TABLE cache_meta (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL
) WITHOUT ROWID;

-- Positive TTL target: 30 days. Negative/failure retry default: 24 hours.
-- Logical aggregate text budget: 16 MiB, enforced by repository LRU.
CREATE TABLE poi_text_cache (
  poi_stable_id TEXT NOT NULL,
  requested_locale TEXT NOT NULL,
  resolved_locale TEXT NOT NULL,
  source_kind INTEGER NOT NULL,      -- 1 Wikipedia summary, 2 Wikidata description
  title TEXT,
  body TEXT,
  source_url TEXT,
  fetched_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  last_accessed_at INTEGER NOT NULL,
  byte_length INTEGER NOT NULL DEFAULT 0,
  failure_code TEXT,
  retry_at INTEGER,
  PRIMARY KEY(poi_stable_id, requested_locale)
) WITHOUT ROWID;

CREATE INDEX idx_text_cache_lru
  ON poi_text_cache(last_accessed_at, poi_stable_id);

CREATE INDEX idx_text_cache_expiry
  ON poi_text_cache(expires_at, poi_stable_id);

-- Used only if the immutable locale route becomes stale/missing.
CREATE TABLE wikipedia_route_overrides (
  poi_stable_id TEXT NOT NULL,
  locale TEXT NOT NULL,
  page_id INTEGER,
  title TEXT,
  fetched_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  failure_code TEXT,
  retry_at INTEGER,
  PRIMARY KEY(poi_stable_id, locale)
) WITHOUT ROWID;

-- Used only if immutable Commons hints are stale/missing.
CREATE TABLE poi_media_route_overrides (
  poi_stable_id TEXT NOT NULL,
  position INTEGER NOT NULL CHECK(position BETWEEN 0 AND 4),
  commons_page_id INTEGER NOT NULL CHECK(commons_page_id > 0),
  fetched_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  PRIMARY KEY(poi_stable_id, position),
  UNIQUE(poi_stable_id, commons_page_id)
) WITHOUT ROWID;

-- Runtime attribution/source metadata obtained from Commons imageinfo.
CREATE TABLE commons_asset_cache (
  commons_page_id INTEGER NOT NULL PRIMARY KEY,
  file_title TEXT NOT NULL,
  thumbnail_url TEXT NOT NULL,
  original_url TEXT NOT NULL,
  source_page_url TEXT NOT NULL,
  mime_type TEXT NOT NULL,
  width INTEGER NOT NULL,
  height INTEGER NOT NULL,
  sha1 TEXT,
  author TEXT,
  credit TEXT,
  description TEXT,
  license_name TEXT,
  license_url TEXT,
  attribution_required INTEGER NOT NULL DEFAULT 1 CHECK(attribution_required IN (0,1)),
  fetched_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  last_accessed_at INTEGER NOT NULL
);

CREATE INDEX idx_commons_cache_lru
  ON commons_asset_cache(last_accessed_at, commons_page_id);

-- 960px thumbnail file cache. Carousel and fullscreen share this exact file.
-- 30-day TTL + 64 MiB aggregate hard budget enforced by repository LRU.
CREATE TABLE media_file_cache (
  commons_page_id INTEGER NOT NULL PRIMARY KEY,
  local_path TEXT NOT NULL,
  byte_length INTEGER NOT NULL,
  sha1 TEXT,
  cached_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  last_accessed_at INTEGER NOT NULL,
  etag TEXT,
  last_modified TEXT
);

CREATE INDEX idx_media_file_lru
  ON media_file_cache(last_accessed_at, commons_page_id);

CREATE TABLE provider_host_backoff (
  provider_key TEXT NOT NULL,
  host TEXT NOT NULL,
  failure_count INTEGER NOT NULL,
  retry_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY(provider_key, host)
) WITHOUT ROWID;
