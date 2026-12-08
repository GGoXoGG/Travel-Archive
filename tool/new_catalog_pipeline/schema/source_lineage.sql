-- source_lineage.sqlite — build-side evidence graph. Never ship this DB to a device.
PRAGMA application_id = 1296915020;
PRAGMA user_version = 1;
PRAGMA foreign_keys = ON;

CREATE TABLE source_snapshots (
  dataset_id TEXT PRIMARY KEY,
  top_level_dataset TEXT NOT NULL,
  dataset_version TEXT NOT NULL,
  upstream_provider TEXT NOT NULL,
  license_id TEXT NOT NULL,
  content_sha256 TEXT NOT NULL CHECK(length(content_sha256)=64),
  retrieved_at_utc TEXT NOT NULL,
  accepted_for_shipping INTEGER NOT NULL CHECK(accepted_for_shipping IN (0,1))
) WITHOUT ROWID;

CREATE TABLE source_lineage_edges (
  parent_dataset_id TEXT NOT NULL REFERENCES source_snapshots(dataset_id),
  child_dataset_id TEXT NOT NULL REFERENCES source_snapshots(dataset_id),
  relation_type TEXT NOT NULL CHECK(relation_type IN ('copy','subset','transform','enrich','conflate')),
  evidence_domains_json TEXT NOT NULL,
  confidence_bp INTEGER NOT NULL CHECK(confidence_bp BETWEEN 0 AND 10000),
  PRIMARY KEY(parent_dataset_id,child_dataset_id,relation_type),
  CHECK(parent_dataset_id <> child_dataset_id)
) WITHOUT ROWID;

CREATE TABLE field_observations (
  observation_id TEXT PRIMARY KEY,
  candidate_key_hash TEXT NOT NULL CHECK(length(candidate_key_hash)=64),
  field_name TEXT NOT NULL,
  value_hash TEXT NOT NULL CHECK(length(value_hash)=64),
  top_level_dataset_id TEXT NOT NULL REFERENCES source_snapshots(dataset_id),
  upstream_provider TEXT NOT NULL,
  lineage_group TEXT NOT NULL,
  independence_group TEXT NOT NULL,
  derivation_kind TEXT NOT NULL CHECK(derivation_kind IN ('independent','copied','subset','transformed','enriched','conflated')),
  evidence_domain TEXT NOT NULL CHECK(evidence_domain IN ('entity_existence','name','geometry','category','operating_status','destination_membership','content_identity','tourism_significance','digital_visibility')),
  source_entity_id TEXT NOT NULL,
  confidence_bp INTEGER NOT NULL CHECK(confidence_bp BETWEEN 0 AND 10000),
  observed_in_build TEXT NOT NULL
) WITHOUT ROWID;
CREATE INDEX field_observations_candidate_idx ON field_observations(candidate_key_hash,field_name,evidence_domain);
CREATE INDEX field_observations_independence_idx ON field_observations(evidence_domain,independence_group,lineage_group);

CREATE TABLE evidence_aggregates (
  candidate_key_hash TEXT NOT NULL,
  field_name TEXT NOT NULL,
  evidence_domain TEXT NOT NULL,
  observed_dataset_count INTEGER NOT NULL CHECK(observed_dataset_count >= 1),
  independent_group_count INTEGER NOT NULL CHECK(independent_group_count >= 1),
  exact_copy_additional_count INTEGER NOT NULL DEFAULT 0 CHECK(exact_copy_additional_count >= 0),
  transformed_additional_count INTEGER NOT NULL DEFAULT 0 CHECK(transformed_additional_count >= 0),
  replication_bonus_bp INTEGER NOT NULL CHECK(replication_bonus_bp BETWEEN 0 AND 300),
  PRIMARY KEY(candidate_key_hash,field_name,evidence_domain),
  CHECK(independent_group_count <= observed_dataset_count),
  CHECK(replication_bonus_bp <= MIN(300, MIN(100, exact_copy_additional_count*25) + MIN(200, transformed_additional_count*50)))
) WITHOUT ROWID;

CREATE TRIGGER source_lineage_no_cycle_insert
BEFORE INSERT ON source_lineage_edges
BEGIN
  SELECT CASE WHEN EXISTS(
    WITH RECURSIVE descendants(id) AS (
      SELECT NEW.child_dataset_id
      UNION ALL
      SELECT edge.child_dataset_id FROM source_lineage_edges edge
      JOIN descendants node ON edge.parent_dataset_id=node.id
    ) SELECT 1 FROM descendants WHERE id=NEW.parent_dataset_id
  ) THEN RAISE(ABORT,'source lineage cycle') END;
END;

CREATE TRIGGER source_lineage_no_cycle_update
BEFORE UPDATE OF parent_dataset_id, child_dataset_id ON source_lineage_edges
BEGIN
  SELECT CASE WHEN EXISTS(
    WITH RECURSIVE descendants(id) AS (
      SELECT NEW.child_dataset_id
      UNION ALL
      SELECT edge.child_dataset_id FROM source_lineage_edges edge
      JOIN descendants node ON edge.parent_dataset_id=node.id
      WHERE NOT (edge.parent_dataset_id=OLD.parent_dataset_id
                 AND edge.child_dataset_id=OLD.child_dataset_id
                 AND edge.relation_type=OLD.relation_type)
    ) SELECT 1 FROM descendants WHERE id=NEW.parent_dataset_id
  ) THEN RAISE(ABORT,'source lineage cycle') END;
END;
