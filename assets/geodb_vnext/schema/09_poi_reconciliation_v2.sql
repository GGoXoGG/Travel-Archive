PRAGMA foreign_keys = ON;
PRAGMA user_version = 4;

CREATE TABLE build_meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE source_pois (
  catalog_row_id INTEGER PRIMARY KEY,
  old_stable_id TEXT NOT NULL,
  destination_key TEXT NOT NULL,
  country_iso2 TEXT NOT NULL,
  destination_status TEXT NOT NULL,
  canonical_name TEXT NOT NULL,
  category_key TEXT NOT NULL,
  original_lat REAL NOT NULL,
  original_lon REAL NOT NULL,
  display_rank INTEGER NOT NULL,
  current_qid TEXT,
  canonical_osm_id TEXT,
  overture_id TEXT
);

CREATE TABLE destination_decisions (
  destination_key TEXT PRIMARY KEY,
  release_state TEXT NOT NULL,
  decision_kind TEXT NOT NULL,
  evidence_hash TEXT NOT NULL REFERENCES evidence(evidence_hash)
) WITHOUT ROWID;

CREATE TABLE evidence (
  evidence_hash TEXT PRIMARY KEY,
  provider_key TEXT NOT NULL,
  source_record_id TEXT,
  source_url TEXT,
  payload_json TEXT NOT NULL,
  observed_at_utc TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE external_id_observations (
  catalog_row_id INTEGER NOT NULL REFERENCES source_pois(catalog_row_id),
  provider_key TEXT NOT NULL,
  external_id TEXT NOT NULL,
  semantic_role TEXT NOT NULL,
  evidence_hash TEXT NOT NULL REFERENCES evidence(evidence_hash),
  PRIMARY KEY(catalog_row_id, provider_key, external_id, semantic_role)
) WITHOUT ROWID;

CREATE TABLE qid_candidates (
  catalog_row_id INTEGER NOT NULL REFERENCES source_pois(catalog_row_id),
  qid TEXT NOT NULL,
  method TEXT NOT NULL,
  score REAL NOT NULL,
  distance_m REAL,
  type_compatible INTEGER,
  country_compatible INTEGER,
  evidence_hash TEXT NOT NULL REFERENCES evidence(evidence_hash),
  PRIMARY KEY(catalog_row_id, qid, method)
) WITHOUT ROWID;

CREATE TABLE qid_decisions (
  catalog_row_id INTEGER PRIMARY KEY REFERENCES source_pois(catalog_row_id),
  state TEXT NOT NULL CHECK(state IN ('accepted','review','quarantined','unresolved')),
  selected_qid TEXT,
  reason_code TEXT NOT NULL,
  score REAL,
  evidence_hash TEXT REFERENCES evidence(evidence_hash)
) WITHOUT ROWID;

CREATE TABLE coordinate_observations (
  catalog_row_id INTEGER NOT NULL REFERENCES source_pois(catalog_row_id),
  provider_key TEXT NOT NULL,
  source_record_id TEXT NOT NULL,
  lat REAL NOT NULL CHECK(lat BETWEEN -90 AND 90),
  lon REAL NOT NULL CHECK(lon BETWEEN -180 AND 180),
  geometry_type TEXT NOT NULL,
  method TEXT NOT NULL,
  evidence_hash TEXT NOT NULL REFERENCES evidence(evidence_hash),
  PRIMARY KEY(catalog_row_id, provider_key, source_record_id)
) WITHOUT ROWID;

CREATE TABLE coordinate_resolutions (
  catalog_row_id INTEGER PRIMARY KEY REFERENCES source_pois(catalog_row_id),
  final_lat REAL,
  final_lon REAL,
  state TEXT NOT NULL CHECK(state IN ('accepted','review','quarantined')),
  resolution_rule TEXT NOT NULL,
  max_disagreement_m REAL,
  selected_provider TEXT,
  evidence_hash TEXT REFERENCES evidence(evidence_hash)
) WITHOUT ROWID;

CREATE TABLE physical_pois (
  stable_id TEXT PRIMARY KEY,
  canonical_catalog_row_id INTEGER NOT NULL REFERENCES source_pois(catalog_row_id),
  canonical_name TEXT NOT NULL,
  category_key TEXT NOT NULL,
  final_lat REAL,
  final_lon REAL,
  selected_qid TEXT,
  canonical_osm_id TEXT,
  overture_id TEXT,
  active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1))
) WITHOUT ROWID;

CREATE TABLE poi_destination_memberships (
  stable_id TEXT NOT NULL REFERENCES physical_pois(stable_id),
  destination_key TEXT NOT NULL,
  source_catalog_row_id INTEGER NOT NULL REFERENCES source_pois(catalog_row_id),
  display_rank INTEGER NOT NULL,
  release_state TEXT NOT NULL,
  PRIMARY KEY(stable_id, destination_key, source_catalog_row_id)
) WITHOUT ROWID;

CREATE TABLE stable_id_redirects (
  old_stable_id TEXT PRIMARY KEY,
  new_stable_id TEXT NOT NULL REFERENCES physical_pois(stable_id),
  reason_code TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE localized_names (
  stable_id TEXT NOT NULL REFERENCES physical_pois(stable_id),
  locale TEXT NOT NULL,
  name TEXT NOT NULL,
  decision_kind TEXT NOT NULL,
  source_provider TEXT NOT NULL,
  source_record_id TEXT,
  is_target_locale_attested INTEGER NOT NULL CHECK(is_target_locale_attested IN (0,1)),
  evidence_hash TEXT NOT NULL REFERENCES evidence(evidence_hash),
  PRIMARY KEY(stable_id, locale)
) WITHOUT ROWID;

CREATE TABLE locale_passes (
  locale TEXT PRIMARY KEY,
  total_items INTEGER NOT NULL,
  target_attested INTEGER NOT NULL,
  proper_name_fallback INTEGER NOT NULL,
  rejected_false_attestation INTEGER NOT NULL,
  universe_sha256 TEXT NOT NULL,
  state TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE qa_findings (
  finding_id INTEGER PRIMARY KEY,
  catalog_row_id INTEGER REFERENCES source_pois(catalog_row_id),
  stable_id TEXT,
  severity TEXT NOT NULL,
  reason_code TEXT NOT NULL,
  details_json TEXT NOT NULL,
  UNIQUE(catalog_row_id, reason_code)
);

CREATE INDEX idx_external_reverse ON external_id_observations(provider_key, external_id, semantic_role);
CREATE INDEX idx_qid_reverse ON qid_candidates(qid, catalog_row_id);
CREATE INDEX idx_membership_destination ON poi_destination_memberships(destination_key, display_rank);
CREATE INDEX idx_findings_reason ON qa_findings(reason_code, severity);
