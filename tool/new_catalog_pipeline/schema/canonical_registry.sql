-- canonical_registry.sqlite — V3 build-side identity memory. Never ship to a device.
PRAGMA application_id = 1296912967;
PRAGMA user_version = 3;
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

CREATE TABLE registry_builds (
  build_id TEXT PRIMARY KEY,
  source_manifest_hash TEXT NOT NULL CHECK(length(source_manifest_hash)=64),
  config_hash TEXT NOT NULL CHECK(length(config_hash)=64),
  build_environment_hash TEXT NOT NULL CHECK(length(build_environment_hash)=64),
  builder_image_digest TEXT NOT NULL CHECK(builder_image_digest GLOB 'sha256:*' AND length(builder_image_digest)=71),
  allocation_ledger_hash TEXT NOT NULL CHECK(length(allocation_ledger_hash)=64),
  source_date_epoch INTEGER NOT NULL CHECK(source_date_epoch >= 0),
  created_at_utc TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN ('started','validated','published','rejected'))
) WITHOUT ROWID;

CREATE TABLE id_allocation_ledger (
  allocation_key_hash TEXT PRIMARY KEY CHECK(length(allocation_key_hash)=64),
  entity_kind TEXT NOT NULL CHECK(entity_kind IN ('destination','poi')),
  canonical_id TEXT NOT NULL UNIQUE,
  random_bytes_sha256 TEXT NOT NULL CHECK(length(random_bytes_sha256)=64),
  allocated_at_build TEXT NOT NULL REFERENCES registry_builds(build_id),
  allocated_at_utc TEXT NOT NULL,
  allocation_state TEXT NOT NULL CHECK(allocation_state IN ('reserved','assigned','retired')),
  CHECK(
    (entity_kind='poi' AND canonical_id GLOB 'mm_p_[0-7]*' AND length(canonical_id)=31
      AND substr(canonical_id,6) NOT GLOB '*[^0123456789abcdefghjkmnpqrstvwxyz]*') OR
    (entity_kind='destination' AND canonical_id GLOB 'mm_d_[0-7]*' AND length(canonical_id)=31
      AND substr(canonical_id,6) NOT GLOB '*[^0123456789abcdefghjkmnpqrstvwxyz]*')
  )
) WITHOUT ROWID;

CREATE TABLE canonical_entities (
  canonical_id TEXT PRIMARY KEY REFERENCES id_allocation_ledger(canonical_id),
  entity_kind TEXT NOT NULL CHECK(entity_kind IN ('destination','poi')),
  allocation_key_hash TEXT NOT NULL UNIQUE REFERENCES id_allocation_ledger(allocation_key_hash),
  lifecycle_state TEXT NOT NULL CHECK(lifecycle_state IN ('active','merged','split_retired','tombstoned','historical')),
  first_seen_build TEXT NOT NULL REFERENCES registry_builds(build_id),
  last_seen_build TEXT NOT NULL REFERENCES registry_builds(build_id),
  continuity_parent_id TEXT REFERENCES canonical_entities(canonical_id),
  created_reason TEXT NOT NULL,
  manual_lock INTEGER NOT NULL DEFAULT 0 CHECK(manual_lock IN (0,1)),
  CHECK(continuity_parent_id IS NULL OR continuity_parent_id <> canonical_id)
) WITHOUT ROWID;

CREATE TABLE canonical_redirects (
  old_id TEXT PRIMARY KEY REFERENCES canonical_entities(canonical_id),
  current_id TEXT REFERENCES canonical_entities(canonical_id),
  resolution TEXT NOT NULL CHECK(resolution IN ('redirect','historical_snapshot','removed')),
  build_id TEXT NOT NULL REFERENCES registry_builds(build_id),
  reason_code TEXT NOT NULL,
  CHECK(old_id <> current_id),
  CHECK((resolution='redirect' AND current_id IS NOT NULL) OR (resolution<>'redirect' AND current_id IS NULL))
) WITHOUT ROWID;

CREATE TABLE split_events (
  split_event_id TEXT PRIMARY KEY,
  build_id TEXT NOT NULL REFERENCES registry_builds(build_id),
  original_id TEXT NOT NULL REFERENCES canonical_entities(canonical_id),
  continuity_winner_id TEXT REFERENCES canonical_entities(canonical_id),
  continuity_method TEXT NOT NULL CHECK(continuity_method IN ('manual_lock','unique_anchor','score_threshold','ambiguous_none')),
  winner_score_bp INTEGER CHECK(winner_score_bp BETWEEN 0 AND 10000),
  runner_up_score_bp INTEGER CHECK(runner_up_score_bp BETWEEN 0 AND 10000),
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','finalized')),
  reason_code TEXT NOT NULL,
  CHECK((continuity_method='ambiguous_none' AND continuity_winner_id IS NULL) OR
        (continuity_method<>'ambiguous_none' AND continuity_winner_id IS NOT NULL)),
  CHECK(continuity_method<>'score_threshold' OR
        (winner_score_bp >= 8000 AND winner_score_bp - COALESCE(runner_up_score_bp,0) >= 1500))
) WITHOUT ROWID;

CREATE TABLE split_event_children (
  split_event_id TEXT NOT NULL REFERENCES split_events(split_event_id) ON DELETE CASCADE,
  child_id TEXT NOT NULL REFERENCES canonical_entities(canonical_id),
  is_continuity_winner INTEGER NOT NULL CHECK(is_continuity_winner IN (0,1)),
  continuity_score_bp INTEGER NOT NULL CHECK(continuity_score_bp BETWEEN 0 AND 10000),
  anchor_kind TEXT CHECK(anchor_kind IN ('manual_lock','wikidata_qid','exact_osm_element','foursquare_canonical_id','verified_official_domain_and_phone','none')),
  PRIMARY KEY(split_event_id,child_id)
) WITHOUT ROWID;
CREATE UNIQUE INDEX split_one_winner_idx ON split_event_children(split_event_id) WHERE is_continuity_winner=1;

CREATE TRIGGER entity_matches_allocation_ledger
BEFORE INSERT ON canonical_entities
BEGIN
  SELECT CASE WHEN (SELECT entity_kind FROM id_allocation_ledger WHERE allocation_key_hash=NEW.allocation_key_hash) <> NEW.entity_kind
    OR (SELECT canonical_id FROM id_allocation_ledger WHERE allocation_key_hash=NEW.allocation_key_hash) <> NEW.canonical_id
    THEN RAISE(ABORT,'allocation ledger mismatch') END;
END;

CREATE TRIGGER continuity_parent_same_kind_and_acyclic
BEFORE INSERT ON canonical_entities WHEN NEW.continuity_parent_id IS NOT NULL
BEGIN
  SELECT CASE WHEN (SELECT entity_kind FROM canonical_entities WHERE canonical_id=NEW.continuity_parent_id) <> NEW.entity_kind
    THEN RAISE(ABORT,'continuity parent entity kind mismatch') END;
END;

CREATE TRIGGER redirect_same_kind_and_acyclic
BEFORE INSERT ON canonical_redirects WHEN NEW.resolution='redirect'
BEGIN
  SELECT CASE WHEN (SELECT entity_kind FROM canonical_entities WHERE canonical_id=NEW.old_id) <>
                   (SELECT entity_kind FROM canonical_entities WHERE canonical_id=NEW.current_id)
    THEN RAISE(ABORT,'redirect entity kind mismatch') END;
  SELECT CASE WHEN EXISTS(
    WITH RECURSIVE targets(id) AS (
      SELECT NEW.current_id
      UNION ALL
      SELECT r.current_id FROM canonical_redirects r JOIN targets t ON r.old_id=t.id
        WHERE r.resolution='redirect'
    ) SELECT 1 FROM targets WHERE id=NEW.old_id
  ) THEN RAISE(ABORT,'redirect cycle') END;
END;

CREATE TRIGGER split_child_same_kind
BEFORE INSERT ON split_event_children
BEGIN
  SELECT CASE WHEN (SELECT entity_kind FROM canonical_entities WHERE canonical_id=NEW.child_id) <>
    (SELECT e.entity_kind FROM split_events s JOIN canonical_entities e ON e.canonical_id=s.original_id
      WHERE s.split_event_id=NEW.split_event_id)
    THEN RAISE(ABORT,'split entity kind mismatch') END;
  SELECT CASE WHEN NEW.is_continuity_winner=1 AND NEW.child_id <>
    (SELECT continuity_winner_id FROM split_events WHERE split_event_id=NEW.split_event_id)
    THEN RAISE(ABORT,'split winner mismatch') END;
END;

CREATE TRIGGER split_finalization_requires_exact_outcome
BEFORE UPDATE OF status ON split_events WHEN NEW.status='finalized'
BEGIN
  SELECT CASE WHEN NEW.continuity_method='ambiguous_none' AND EXISTS(
    SELECT 1 FROM split_event_children WHERE split_event_id=NEW.split_event_id AND is_continuity_winner=1
  ) THEN RAISE(ABORT,'ambiguous split cannot have a winner') END;
  SELECT CASE WHEN NEW.continuity_method<>'ambiguous_none' AND
    (SELECT COUNT(*) FROM split_event_children WHERE split_event_id=NEW.split_event_id AND is_continuity_winner=1) <> 1
    THEN RAISE(ABORT,'split requires exactly one winner before finalization') END;
  SELECT CASE WHEN NEW.continuity_method<>'ambiguous_none' AND NOT EXISTS(
    SELECT 1 FROM split_event_children WHERE split_event_id=NEW.split_event_id
      AND child_id=NEW.continuity_winner_id AND is_continuity_winner=1
  ) THEN RAISE(ABORT,'split event winner must match child winner') END;
END;
