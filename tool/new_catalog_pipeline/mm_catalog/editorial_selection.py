"""Exact-QID enrichment and bounded editorial selection for a Destination."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path

from .mandatory_benchmark import assert_complete_representation, load_ledger
from .wikidata_editorial_discovery import EditorialDiscoveryError, _download_json

LOCALES = ("tr", "en", "de", "es", "fr", "it", "ru", "ja", "zh-hans", "ko", "pt-br")
ENTITY_BATCH_SIZE = 40


def _claim_values(entity: dict, property_id: str) -> list:
    values = []
    for claim in entity.get("claims", {}).get(property_id, []):
        value = claim.get("mainsnak", {}).get("datavalue", {}).get("value")
        if value is not None:
            values.append(value)
    return values


def cache_qid_entities(qids: list[str], workspace: Path, cache_name: str) -> list[Path]:
    qids = sorted(set(qids))
    root = workspace / "raw" / "wikidata" / cache_name
    root.mkdir(parents=True, exist_ok=True)
    paths: list[Path] = []
    for offset in range(0, len(qids), ENTITY_BATCH_SIZE):
        batch = qids[offset : offset + ENTITY_BATCH_SIZE]
        target = root / f"entities-{offset // ENTITY_BATCH_SIZE:03d}.json"
        paths.append(target)
        if target.exists():
            continue
        response = _download_json(
            "https://www.wikidata.org/w/api.php",
            {
                "action": "wbgetentities",
                "ids": "|".join(batch),
                "props": "labels|descriptions|claims|sitelinks",
                "languages": "|".join(LOCALES),
                "format": "json",
            },
        )
        payload = {
            "format": "memory-map-wikidata-seed-enrichment-cache-v1",
            "requested_qids": batch,
            "response": response,
        }
        temporary = target.with_suffix(".tmp")
        temporary.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        temporary.replace(target)
    return paths


def cache_seed_entities(seed_path: Path, workspace: Path) -> list[Path]:
    qids = [candidate["wikidata_qid"] for candidate in json.loads(seed_path.read_text(encoding="utf-8"))["candidates"]]
    return cache_qid_entities(qids, workspace, "istanbul-seed-entities-v1")


def _load_entities(paths: list[Path]) -> dict[str, dict]:
    entities: dict[str, dict] = {}
    for path in paths:
        payload = json.loads(path.read_text(encoding="utf-8"))
        for qid, entity in payload["response"]["entities"].items():
            if entity.get("missing"):
                raise EditorialDiscoveryError(f"selected candidate disappeared from Wikidata: {qid}")
            entities[qid] = entity
    return entities


def _bucket(candidate: dict, policy: dict) -> str:
    classes = set(candidate["matched_classes"])
    for bucket, ordered_classes in policy["bucket_class_order"].items():
        if classes.intersection(ordered_classes):
            return bucket
    if "wikivoyage_see_or_do_exact_identity" in candidate["source_evidence"]:
        return "wikivoyage"
    return "unclassified"


def _localized_labels(entity: dict) -> dict[str, str]:
    return {
        locale: entity["labels"][locale]["value"]
        for locale in LOCALES
        if locale in entity.get("labels", {})
    }


def _evidence_score(candidate: dict, entity: dict) -> tuple[int, list[str]]:
    score = candidate["selection_score_bp"]
    evidence = list(candidate["source_evidence"])
    sitelinks = entity.get("sitelinks", {})
    if "trwiki" in sitelinks:
        score += 150
        evidence.append("tr_wikipedia_exact_entity")
    if "enwiki" in sitelinks:
        score += 100
        evidence.append("en_wikipedia_exact_entity")
    if _claim_values(entity, "P1435"):
        score += 150
        evidence.append("heritage_designation")
    if _claim_values(entity, "P856"):
        score += 120
        evidence.append("official_website")
    if _claim_values(entity, "P18"):
        score += 40
        evidence.append("wikimedia_image")
    score += min(80, len(sitelinks))
    return score, sorted(set(evidence))


def materialize_final_selection(
    seed_path: Path,
    ledger_path: Path,
    policy_path: Path,
    entity_cache_paths: list[Path],
    output_path: Path,
) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite final selection: {output_path}")
    seeds = json.loads(seed_path.read_text(encoding="utf-8"))
    ledger = load_ledger(ledger_path)
    policy = json.loads(policy_path.read_text(encoding="utf-8"))
    if policy.get("format") != "memory-map-editorial-selection-policy-v1":
        raise EditorialDiscoveryError("unexpected editorial selection policy format")
    entities = _load_entities(entity_cache_paths)
    mandatory_label_overrides = {
        qid: record.get("trusted_label_overrides", {})
        for record in ledger["records"]
        for qid in record["wikidata_qids"]
    }
    canonical_identity_groups = {
        qid: {
            "canonical_entity_key": record.get("canonical_entity_key", f"wikidata:{qid}"),
            "identity_anchor_qids": record["wikidata_qids"],
            "canonical_entity_label_overrides": record.get("canonical_entity_label_overrides", {}),
        }
        for record in ledger["records"]
        for qid in record["wikidata_qids"]
    }
    prepared: list[dict] = []
    rejected: list[dict] = []
    for candidate in seeds["candidates"]:
        qid = candidate["wikidata_qid"]
        entity = entities.get(qid)
        if entity is None:
            raise EditorialDiscoveryError(f"missing enrichment cache for {qid}")
        score, evidence = _evidence_score(candidate, entity)
        mandatory = bool(candidate["mandatory_benchmark_keys"])
        if not mandatory and not {"official_website", "wikivoyage_see_or_do_exact_identity"}.intersection(evidence):
            rejected.append({"wikidata_qid": qid, "reason": "requires_wikivoyage_or_official_operator_evidence"})
            continue
        labels = _localized_labels(entity)
        labels.update(mandatory_label_overrides.get(qid, {}))
        if not labels.get("tr") and not labels.get("en"):
            rejected.append({"wikidata_qid": qid, "reason": "no_trusted_label"})
            continue
        prepared.append({
            **candidate,
            "localized_labels": labels,
            "editorial_selection_score_bp": score,
            "evidence": evidence,
            "wikidata_sitelink_count": len(entity.get("sitelinks", {})),
            "official_websites": _claim_values(entity, "P856"),
            "heritage_designations": _claim_values(entity, "P1435"),
            "bucket": _bucket(candidate, policy),
            **canonical_identity_groups.get(qid, {
                "canonical_entity_key": f"wikidata:{qid}",
                "identity_anchor_qids": [qid],
                "canonical_entity_label_overrides": {},
            }),
        })
    selected: list[dict] = []
    selected_qids: set[str] = set()
    counts = {bucket: 0 for bucket in policy["bucket_limits"]}
    for candidate in sorted(prepared, key=lambda item: (-item["editorial_selection_score_bp"], item["wikidata_qid"])):
        mandatory = bool(candidate["mandatory_benchmark_keys"])
        bucket = candidate["bucket"]
        if not mandatory and bucket in counts and counts[bucket] >= policy["bucket_limits"][bucket]:
            rejected.append({"wikidata_qid": candidate["wikidata_qid"], "reason": f"bucket_limit:{bucket}"})
            continue
        if not mandatory and len(selected) >= policy["final_candidate_limit"]:
            rejected.append({"wikidata_qid": candidate["wikidata_qid"], "reason": "final_candidate_limit"})
            continue
        selected.append(candidate)
        selected_qids.add(candidate["wikidata_qid"])
        if bucket in counts:
            counts[bucket] += 1
    assert_complete_representation(ledger, selected_qids)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "format": "memory-map-editorial-final-selection-v1",
        "destination_id": seeds["destination_id"],
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "selected_count": len(selected),
        "selection_limit": policy["final_candidate_limit"],
        "bucket_counts": counts,
        "mandatory_benchmark_status": "all_exact_qids_represented",
        "selection_model": "exact_qid_research_first_with_bounded_editorial_quotas",
        "forbidden_sources_used": seeds["forbidden_sources_used"],
        "selected": selected,
        "rejected": sorted(rejected, key=lambda item: (item["reason"], item["wikidata_qid"])),
    }
    output_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
