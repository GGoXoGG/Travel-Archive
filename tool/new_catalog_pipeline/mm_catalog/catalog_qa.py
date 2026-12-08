"""Fail-closed QA for a research-first catalog review dossier."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path

from .editorial_selection import LOCALES
from .identity import validate_canonical_id
from .mandatory_benchmark import expected_qids, load_ledger
from .wikidata_editorial_discovery import EditorialDiscoveryError


def audit_review_catalog(ledger_path: Path, review_path: Path, output_path: Path) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite catalog QA report: {output_path}")
    ledger = load_ledger(ledger_path)
    review = json.loads(review_path.read_text(encoding="utf-8"))
    if review.get("format") != "memory-map-research-catalog-review-v1":
        raise EditorialDiscoveryError("unexpected catalog review format")
    entities = review["entities"]
    anchors = {qid for entity in entities for qid in entity["identity_anchor_qids"]}
    missing = sorted(expected_qids(ledger) - anchors)
    supporting_only = {qid for record in ledger["records"] for qid in record.get("supporting_organisation_qids", [])}
    forbidden_anchors = sorted(anchors.intersection(supporting_only))
    invalid_ids = sorted(entity["canonical_id"] for entity in entities if not validate_canonical_id("poi", entity["canonical_id"]))
    duplicate_ids = sorted({entity["canonical_id"] for entity in entities if sum(other["canonical_id"] == entity["canonical_id"] for other in entities) != 1})
    missing_locales = {
        entity["canonical_id"]: sorted(set(LOCALES) - set(entity["locale_pack"]))
        for entity in entities
        if set(LOCALES) - set(entity["locale_pack"])
    }
    issues = {
        "missing_mandatory_qids": missing,
        "supporting_organisation_in_visitor_entities": forbidden_anchors,
        "invalid_canonical_ids": invalid_ids,
        "duplicate_canonical_ids": duplicate_ids,
        "missing_locale_pack_entries": missing_locales,
    }
    if any(issues.values()):
        raise EditorialDiscoveryError("catalog review QA failed: " + json.dumps(issues, ensure_ascii=False, sort_keys=True))
    geometry_blockers = [entity for entity in entities if entity["geometry_gate"] not in {"point_coordinate_ready", "exact_source_geometry_ready"}]
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps({
        "format": "memory-map-research-catalog-qa-v1",
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "status": "pass_release_intentionally_blocked_on_geometry" if geometry_blockers else "pass_review_ready",
        "entity_count": len(entities),
        "mandatory_qid_count": len(expected_qids(ledger)),
        "all_mandatory_qids_represented": True,
        "locale_pack_complete": True,
        "forbidden_discovery_sources_used": review["forbidden_discovery_sources_used"],
        "geometry_release_blockers": [{"canonical_id": entity["canonical_id"], "gate": entity["geometry_gate"]} for entity in geometry_blockers],
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
