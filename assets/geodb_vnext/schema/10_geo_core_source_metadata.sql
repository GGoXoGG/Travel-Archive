-- Source links used by catalog materialization and country or city details.
CREATE TABLE entity_wikidata_ids (
  entity_type INTEGER NOT NULL CHECK(entity_type IN (1, 3, 4)),
  entity_id INTEGER NOT NULL,
  qid TEXT NOT NULL,
  role INTEGER NOT NULL CHECK(role BETWEEN 0 AND 3),
  PRIMARY KEY(entity_type, entity_id, qid)
) WITHOUT ROWID;

CREATE TABLE poi_destination_memberships (
  poi_id INTEGER NOT NULL REFERENCES pois(id),
  destination_id INTEGER NOT NULL REFERENCES destinations(id),
  display_rank INTEGER NOT NULL,
  release_state TEXT NOT NULL,
  source_catalog_row_id INTEGER NOT NULL,
  PRIMARY KEY(poi_id, destination_id, source_catalog_row_id)
) WITHOUT ROWID;
