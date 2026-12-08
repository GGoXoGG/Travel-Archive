"""Use Wikivoyage See/Do listings as an explicit visitor-interest evidence layer."""
from __future__ import annotations

import hashlib
import json
import re
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.error import HTTPError

from .editorial_selection import _load_entities
from .mandatory_benchmark import load_ledger
from .wikidata_editorial_discovery import EditorialDiscoveryError, _claim_coordinate, _download_json, _label

WIKIVOYAGE_API = "https://en.wikivoyage.org/w/api.php"
QID = re.compile(r"(?:^|\|)\s*wikidata\s*=\s*(Q\d+)\s*(?:\||$)", re.IGNORECASE)
NAME = re.compile(r"(?:^|\|)\s*name\s*=\s*([^\n|]+)", re.IGNORECASE)


def cache_pages(policy_path: Path, workspace: Path) -> list[Path]:
    policy = json.loads(policy_path.read_text(encoding="utf-8"))
    if policy.get("format") != "memory-map-wikivoyage-destination-pages-v1":
        raise EditorialDiscoveryError("unexpected Wikivoyage page policy")
    root = workspace / "raw" / "wikivoyage" / "istanbul-v1"
    root.mkdir(parents=True, exist_ok=True)
    paths: list[Path] = []
    for index, page in enumerate(policy["pages"]):
        target = root / f"page-{index:02d}.json"
        paths.append(target)
        if target.exists():
            continue
        for attempt in range(3):
            try:
                response = _download_json(WIKIVOYAGE_API, {"action": "parse", "page": page, "prop": "wikitext", "format": "json"})
                break
            except HTTPError as exc:
                if exc.code != 429 or attempt == 2:
                    raise EditorialDiscoveryError(f"Wikivoyage request failed for {page}: HTTP {exc.code}") from exc
                time.sleep(5 * (attempt + 1))
        else:  # defensive; the loop always either breaks or raises
            raise EditorialDiscoveryError(f"Wikivoyage retry exhausted for {page}")
        if "error" in response:
            raise EditorialDiscoveryError(f"Wikivoyage page unavailable: {page}: {response['error']}")
        payload = {"format": "memory-map-wikivoyage-page-cache-v1", "page": page, "retrieved_at_utc": datetime.now(timezone.utc).isoformat(), "response": response}
        temporary = target.with_suffix(".tmp")
        temporary.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        temporary.replace(target)
        time.sleep(1)
    return paths


def _templates(text: str):
    start = 0
    while True:
        opening = text.find("{{", start)
        if opening < 0:
            return
        depth, index = 1, opening + 2
        while index < len(text) and depth:
            if text.startswith("{{", index):
                depth += 1
                index += 2
            elif text.startswith("}}", index):
                depth -= 1
                index += 2
            else:
                index += 1
        if depth:
            return
        yield text[opening + 2 : index - 2]
        start = index


def extract_see_do_qids(page_paths: list[Path], output_path: Path) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite Wikivoyage evidence: {output_path}")
    records: dict[str, dict] = {}
    for path in page_paths:
        payload = json.loads(path.read_text(encoding="utf-8"))
        text = payload["response"]["parse"]["wikitext"]["*"]
        for template in _templates(text):
            kind = template.split("|", 1)[0].strip().lower()
            if kind not in {"see", "do"}:
                continue
            qid_match = QID.search(template)
            if not qid_match:
                continue
            qid = qid_match.group(1)
            name_match = NAME.search(template)
            record = records.setdefault(qid, {"wikidata_qid": qid, "source_pages": [], "listing_names": []})
            record["source_pages"].append(payload["page"])
            if name_match:
                record["listing_names"].append(name_match.group(1).strip())
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps({
        "format": "memory-map-wikivoyage-see-do-evidence-v1",
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "candidate_count": len(records),
        "records": [{**record, "source_pages": sorted(set(record["source_pages"])), "listing_names": sorted(set(record["listing_names"]))} for _, record in sorted(records.items())],
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path


NON_POI_INSTANCE_OF = {"Q17051044", "Q2460358", "Q123705", "Q44301618", "Q32178211"}


def materialize_wikivoyage_augmented_seeds(base_seed_path: Path, ledger_path: Path, wikivoyage_evidence_path: Path, entity_cache_paths: list[Path], output_path: Path) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite augmented seed output: {output_path}")
    base = json.loads(base_seed_path.read_text(encoding="utf-8"))
    ledger = load_ledger(ledger_path)
    evidence = json.loads(wikivoyage_evidence_path.read_text(encoding="utf-8"))
    entities = _load_entities(entity_cache_paths)
    candidates = {candidate["wikidata_qid"]: candidate for candidate in base["candidates"]}
    supporting_only_qids = {
        qid for record in ledger["records"] for qid in record.get("supporting_organisation_qids", [])
    }
    excluded_non_poi: list[dict] = []
    for record in evidence["records"]:
        qid = record["wikidata_qid"]
        if qid in supporting_only_qids:
            excluded_non_poi.append({"wikidata_qid": qid, "reason": "supporting_organisation_identity_not_a_visitor_poi"})
            continue
        if qid in candidates:
            candidates[qid]["source_evidence"] = sorted(set(candidates[qid]["source_evidence"] + ["wikivoyage_see_or_do_exact_identity"]))
            candidates[qid]["wikivoyage_source_pages"] = record["source_pages"]
            continue
        entity = entities.get(qid)
        if not entity or entity.get("missing"):
            continue
        instance_of = {
            claim.get("mainsnak", {}).get("datavalue", {}).get("value", {}).get("id")
            for claim in entity.get("claims", {}).get("P31", [])
        }
        if instance_of.intersection(NON_POI_INSTANCE_OF):
            excluded_non_poi.append({"wikidata_qid": qid, "reason": "administrative_or_organisation_identity_not_a_visitor_poi"})
            continue
        try:
            coordinate = _claim_coordinate(entity)
        except EditorialDiscoveryError:
            continue
        candidates[qid] = {
            "wikidata_qid": qid,
            "name": {"tr": _label(entity, "tr"), "en": _label(entity, "en")},
            "coordinate": coordinate,
            "matched_classes": [],
            "source_evidence": ["wikivoyage_see_or_do_exact_identity", "wikidata_exact_entity"],
            "mandatory_benchmark_keys": [],
            "selection_score_bp": 9500,
            "entity_model": "poi",
            "wikipedia": {"tr": entity.get("sitelinks", {}).get("trwiki", {}).get("title"), "en": entity.get("sitelinks", {}).get("enwiki", {}).get("title")},
            "wikivoyage_source_pages": record["source_pages"],
            "wikivoyage_listing_names": record["listing_names"],
        }
    ordered = sorted(candidates.values(), key=lambda item: (-item["selection_score_bp"], item["wikidata_qid"]))
    if len(ordered) > 250:
        mandatory = [item for item in ordered if item["mandatory_benchmark_keys"]]
        regular = [item for item in ordered if not item["mandatory_benchmark_keys"]]
        ordered = mandatory + regular[: 250 - len(mandatory)]
        ordered.sort(key=lambda item: (-item["selection_score_bp"], item["wikidata_qid"]))
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps({
        "format": "memory-map-research-first-seeds-v2",
        "destination_id": base["destination_id"],
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "candidate_count": len(ordered),
        "candidate_limit": 250,
        "candidate_discovery": "narrow_wikidata_taxonomy_plus_wikivoyage_see_do_exact_identity",
        "forbidden_sources_used": base["forbidden_sources_used"],
        "excluded_wikivoyage_non_poi_identities": sorted(excluded_non_poi, key=lambda item: item["wikidata_qid"]),
        "candidates": ordered,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
