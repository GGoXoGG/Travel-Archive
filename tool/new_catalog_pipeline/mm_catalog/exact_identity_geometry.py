"""Resolve exact OSM geometry only after a QID has been accepted editorially."""
from __future__ import annotations

import json
import hashlib
from pathlib import Path

import osmium
from shapely import from_wkb

from .wikidata_editorial_discovery import EditorialDiscoveryError


class _RelationCollector(osmium.SimpleHandler):
    def __init__(self, relation_id: int, expected_qid: str) -> None:
        super().__init__()
        self.relation_id = relation_id
        self.expected_qid = expected_qid
        self.tags: dict[str, str] | None = None
        self.wkb_hex: str | None = None
        self.factory = osmium.geom.WKBFactory()

    def relation(self, relation) -> None:
        if relation.id == self.relation_id:
            self.tags = dict(relation.tags)

    def area(self, area) -> None:
        if area.from_way() or area.orig_id() != self.relation_id:
            return
        self.wkb_hex = self.factory.create_multipolygon(area)


def resolve_exact_relation_geometry(source_path: Path, relation_id: int, expected_qid: str, output_wkb: Path, output_report: Path) -> tuple[Path, Path]:
    if output_wkb.exists() or output_report.exists():
        raise EditorialDiscoveryError("refusing to overwrite exact relation geometry artifacts")
    collector = _RelationCollector(relation_id, expected_qid)
    collector.apply_file(str(source_path), locations=True)
    if collector.tags is None:
        raise EditorialDiscoveryError(f"exact OSM relation not present: {relation_id}")
    if collector.tags.get("wikidata") != expected_qid:
        raise EditorialDiscoveryError("OSM relation Wikidata tag does not match accepted exact identity")
    if not collector.wkb_hex:
        raise EditorialDiscoveryError("OSM relation could not be assembled as an exact multipolygon")
    geometry = from_wkb(bytes.fromhex(collector.wkb_hex))
    if geometry.is_empty or not geometry.is_valid:
        raise EditorialDiscoveryError("assembled exact OSM relation geometry is invalid")
    output_wkb.parent.mkdir(parents=True, exist_ok=True)
    output_wkb.write_bytes(bytes.fromhex(collector.wkb_hex))
    output_report.write_text(json.dumps({
        "format": "memory-map-exact-identity-osm-geometry-v1",
        "accepted_wikidata_qid": expected_qid,
        "osm_relation_id": relation_id,
        "geometry_wkb_path": str(output_wkb),
        "geometry_wkb_sha256": hashlib.sha256(output_wkb.read_bytes()).hexdigest(),
        "geometry_type": geometry.geom_type,
        "bounds": [round(value, 7) for value in geometry.bounds],
        "geometry_validation": "valid",
        "policy": "OSM was used only to resolve geometry for a pre-accepted exact QID; it did not produce a candidate",
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_wkb, output_report
