"""Cache and deterministically materialize a narrow Wikidata editorial seed set.

This is not bulk POI ingestion.  The only result universe is a declared cultural
taxonomy and each record has an exact QID, coordinate, provenance and evidence
reason.  It deliberately cannot inspect OSM or Foursquare data.
"""
from __future__ import annotations

import hashlib
import json
import re
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen

from .mandatory_benchmark import load_ledger

USER_AGENT = "MemoryMapCatalogBuilder/1.0 research-first editorial discovery"
WDQS = "https://query.wikidata.org/sparql"
WIKIDATA_API = "https://www.wikidata.org/w/api.php"
POINT = re.compile(r"^Point\(([-0-9.]+) ([-0-9.]+)\)$")
CLASS_PRIORITY = {
    "Q16560": 9800, "Q23413": 9600, "Q839954": 9500, "Q57821": 9400,
    "Q207694": 9000, "Q33506": 8700, "Q330284": 8600, "Q12518": 8500,
    "Q24354": 8300, "Q22698": 8100, "Q32815": 7900, "Q16970": 7900,
    "Q12280": 7600, "Q174782": 7400, "Q4989906": 7000,
}
MAX_RESEARCH_SEEDS = 250


class EditorialDiscoveryError(ValueError):
    pass


def _download_json(url: str, params: dict[str, str]) -> dict:
    request = Request(
        f"{url}?{urlencode(params)}",
        headers={"Accept": "application/sparql-results+json, application/json", "User-Agent": USER_AGENT},
    )
    with urlopen(request, timeout=90) as response:
        return json.loads(response.read())


def cache_discovery_response(query_path: Path, workspace: Path) -> Path:
    target = workspace / "raw" / "wikidata" / "istanbul-editorial-query-v1.json"
    if target.exists():
        return target
    query = query_path.read_text(encoding="utf-8")
    target.parent.mkdir(parents=True, exist_ok=True)
    response = _download_json(WDQS, {"format": "json", "query": query})
    payload = {
        "format": "memory-map-wikidata-editorial-query-cache-v1",
        "retrieved_at_utc": datetime.now(timezone.utc).isoformat(),
        "query_sha256": hashlib.sha256(query.encode("utf-8")).hexdigest(),
        "query_source": str(query_path),
        "response": response,
    }
    temporary = target.with_suffix(".tmp")
    temporary.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    temporary.replace(target)
    return target


def cache_mandatory_entities(ledger_path: Path, workspace: Path) -> Path:
    target = workspace / "raw" / "wikidata" / "istanbul-mandatory-entities-v1.json"
    if target.exists():
        return target
    ledger = load_ledger(ledger_path)
    qids = sorted({qid for record in ledger["records"] for qid in record["wikidata_qids"]})
    response = _download_json(
        WIKIDATA_API,
        {"action": "wbgetentities", "ids": "|".join(qids), "props": "labels|descriptions|claims|sitelinks", "languages": "tr|en", "format": "json"},
    )
    target.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "format": "memory-map-wikidata-mandatory-entity-cache-v1",
        "retrieved_at_utc": datetime.now(timezone.utc).isoformat(),
        "requested_qids": qids,
        "response": response,
    }
    temporary = target.with_suffix(".tmp")
    temporary.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    temporary.replace(target)
    return target


def _qid(binding: dict) -> str:
    value = binding["item"]["value"]
    return value.rsplit("/", 1)[-1]


def _point(value: str) -> dict[str, float]:
    match = POINT.fullmatch(value)
    if not match:
        raise EditorialDiscoveryError(f"unexpected WKT coordinate: {value}")
    return {"longitude": float(match.group(1)), "latitude": float(match.group(2))}


def _claim_coordinate(entity: dict) -> dict[str, float]:
    claims = entity.get("claims", {}).get("P625", [])
    if not claims:
        raise EditorialDiscoveryError("mandatory identity lacks a coordinate; geometry resolution is required")
    value = claims[0].get("mainsnak", {}).get("datavalue", {}).get("value")
    if not isinstance(value, dict) or "latitude" not in value or "longitude" not in value:
        raise EditorialDiscoveryError("mandatory identity has invalid coordinate claim")
    return {"latitude": value["latitude"], "longitude": value["longitude"]}


def _label(entity: dict, language: str) -> str | None:
    return entity.get("labels", {}).get(language, {}).get("value")


def materialize_seeds(ledger_path: Path, query_cache_path: Path, mandatory_cache_path: Path, output_path: Path) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite research seed output: {output_path}")
    ledger = load_ledger(ledger_path)
    mandatory = json.loads(mandatory_cache_path.read_text(encoding="utf-8"))["response"]["entities"]
    query = json.loads(query_cache_path.read_text(encoding="utf-8"))["response"]
    candidates: dict[str, dict] = {}
    for record in ledger["records"]:
        for qid in record["wikidata_qids"]:
            entity = mandatory.get(qid)
            if not entity or entity.get("missing"):
                raise EditorialDiscoveryError(f"mandatory Wikidata entity unavailable: {qid}")
            candidates[qid] = {
                "wikidata_qid": qid,
                "name": {"tr": _label(entity, "tr"), "en": _label(entity, "en")},
                "coordinate": _claim_coordinate(entity),
                "matched_classes": [],
                "source_evidence": ["mandatory_exact_identity", "wikidata_exact_entity"],
                "mandatory_benchmark_keys": [record["benchmark_key"]],
                "selection_score_bp": 10000,
                "entity_model": record["entity_model"],
                "wikipedia": {"tr": entity.get("sitelinks", {}).get("trwiki", {}).get("title"), "en": entity.get("sitelinks", {}).get("enwiki", {}).get("title")},
            }
    grouped: dict[str, dict] = defaultdict(lambda: {"classes": set(), "coordinates": set(), "articles": set(), "heritage": False, "labels": set()})
    for binding in query.get("results", {}).get("bindings", []):
        qid = _qid(binding)
        row = grouped[qid]
        row["classes"].add(binding["class"]["value"].rsplit("/", 1)[-1])
        row["coordinates"].add(binding["coord"]["value"])
        if "article" in binding:
            row["articles"].add(binding["article"]["value"])
        if "heritage" in binding:
            row["heritage"] = True
        if "itemLabel" in binding:
            row["labels"].add(binding["itemLabel"]["value"])
    discovered: list[dict] = []
    for qid, row in grouped.items():
        if not row["articles"] and not row["heritage"]:
            continue
        matched = sorted(row["classes"])
        score = max(CLASS_PRIORITY[klass] for klass in matched)
        if row["articles"]:
            score += 100
        if row["heritage"]:
            score += 100
        discovered.append({
            "wikidata_qid": qid,
            "name": {"tr": sorted(row["labels"])[0] if row["labels"] else None, "en": None},
            "coordinate": _point(sorted(row["coordinates"])[0]),
            "matched_classes": matched,
            "source_evidence": (["tr_wikipedia_exact_entity"] if row["articles"] else []) + (["heritage_designation"] if row["heritage"] else []) + ["wikidata_exact_entity"],
            "mandatory_benchmark_keys": [],
            "selection_score_bp": score,
            "entity_model": "poi",
            "wikipedia": {"tr": sorted(row["articles"])[0] if row["articles"] else None, "en": None},
        })
    for candidate in sorted(discovered, key=lambda item: (-item["selection_score_bp"], item["wikidata_qid"])):
        candidates.setdefault(candidate["wikidata_qid"], candidate)
    ordered = sorted(candidates.values(), key=lambda item: (-item["selection_score_bp"], item["wikidata_qid"]))
    if len(ordered) > MAX_RESEARCH_SEEDS:
        ordered = ordered[:MAX_RESEARCH_SEEDS]
    output_path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "format": "memory-map-research-first-seeds-v1",
        "destination_id": ledger["destination_id"],
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "mandatory_benchmark_coverage": sorted(
            key for candidate in ordered for key in candidate["mandatory_benchmark_keys"]
        ),
        "candidate_count": len(ordered),
        "candidate_limit": MAX_RESEARCH_SEEDS,
        "candidate_discovery": "narrow_wikidata_editorial_taxonomy_with_exact_qid_wikipedia_or_heritage_evidence",
        "forbidden_sources_used": {"bulk_osm_poi_ingestion": False, "bulk_foursquare_poi_ingestion": False},
        "candidates": ordered,
    }
    output_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
