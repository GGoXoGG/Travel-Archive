"""Auditable, fail-closed Foursquare category intake policy."""

from __future__ import annotations

from collections import Counter
from datetime import datetime, timezone
from hashlib import sha256
import json
from pathlib import Path
from typing import Literal


Decision = Literal["hard_include", "conditional_include", "review", "exclude"]

# This policy deliberately uses exact *leaf* category names, rather than
# substring matching.  A term such as "fort" otherwise admits "Comfort Food
# Restaurant", and "beach" admits "Beach Bar".  The names are auditable
# against the frozen categories_os snapshot; an unrecognised future category
# fails closed to review.
HARD_INCLUDE_NAMES = frozenset(
    {
        "Amphitheater",
        "Aquarium",
        "Archaeological Site",
        "Art Gallery",
        "Art Museum",
        "Beach",
        "Castle",
        "Cave",
        "Concert Hall",
        "Fort",
        "Historic and Protected Site",
        "History Museum",
        "Monument",
        "Museum",
        "Observatory",
        "Opera House",
        "Palace",
        "Planetarium",
        "Public Art",
        "Ruin",
        "Scenic Lookout",
        "Science Museum",
        "Street Art",
        "Theater",
        "Waterfall",
        "Zoo",
    }
)
CONDITIONAL_INCLUDE_NAMES = frozenset(
    {
        "Botanical Garden",
        "Bridge",
        "Buddhist Temple",
        "Church",
        "Community Garden",
        "Confucian Temple",
        "Cultural Center",
        "Fountain",
        "Garden",
        "Hiking Trail",
        "Hindu Temple",
        "Island",
        "Lake",
        "Landmark Building",
        "Library",
        "Memorial Site",
        "Monastery",
        "Mosque",
        "Mountain",
        "National Park",
        "Natural Park",
        "Nature Preserve",
        "Nature Trail",
        "Park",
        "Pedestrian Plaza",
        "Performing Arts Venue",
        "Plaza",
        "Sculpture Garden",
        "Shrine",
        "Sikh Temple",
        "State or Provincial Park",
        "Synagogue",
        "Temple",
        "Urban Park",
    }
)
EXCLUDE_TERMS = (
    "apartment", "bank", "barbershop", "beauty", "clinic", "coworking",
    "dentist", "doctor", "office", "parking", "pharmacy", "school",
    "service", "storage", "warehouse", "intersection", "bus line",
    "taxi", "atm", "laundromat", "car wash", "car repair",
)
REVIEW_TERMS = (
    "airport", "bar", "cafe", "cinema", "coffee", "entertainment", "hotel",
    "mall", "market", "nightlife", "restaurant", "retail", "shopping", "stadium",
    "station", "terminal", "transport", "venue",
)


def classify_category(label: str) -> tuple[Decision, str]:
    """Classify with explicit reasons; unknown taxonomy is always review."""
    normalized = " ".join(label.casefold().split())
    if label in HARD_INCLUDE_NAMES:
        return "hard_include", "exact_tourism_core_leaf_category"
    if label in CONDITIONAL_INCLUDE_NAMES:
        return "conditional_include", "exact_leaf_category_requires_rescue_evidence"
    for term in EXCLUDE_TERMS:
        if term in normalized:
            return "exclude", f"exclude_term:{term}"
    for term in REVIEW_TERMS:
        if term in normalized:
            return "review", f"conditional_term:{term}"
    return "review", "unclassified_requires_human_review"


def write_category_policy_audit(category_source: Path, workspace: Path) -> Path:
    """Write one immutable policy decision for every category ID in a snapshot."""
    metadata_path = category_source.with_suffix(".source.acquisition.json")
    metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    try:
        import duckdb
    except ModuleNotFoundError as exc:
        raise RuntimeError("DuckDB is required to audit the local category Parquet") from exc
    connection = duckdb.connect(":memory:")
    try:
        columns = (
            "category_id, category_level, category_name, category_label, "
            "level1_category_id, level1_category_name, level2_category_id, level2_category_name, "
            "level3_category_id, level3_category_name, level4_category_id, level4_category_name, "
            "level5_category_id, level5_category_name, level6_category_id, level6_category_name"
        )
        rows = connection.execute(
            "SELECT " + columns + " FROM read_parquet(?) ORDER BY category_id", [str(category_source)]
        ).fetchall()
    finally:
        connection.close()
    decisions = []
    for row in rows:
        category_name = str(row[2] or "")
        category_label = str(row[3] or category_name)
        decision, reason = classify_category(category_name)
        decisions.append(
            {
                "category_id": str(row[0]),
                "category_level": int(row[1]),
                "category_name": category_name,
                "category_label": category_label,
                "level1_category_id": str(row[4]),
                "level1_category_name": str(row[5]),
                "decision": decision,
                "reason_code": reason,
            }
        )
    counts = Counter(item["decision"] for item in decisions)
    payload = {
        "format": "memory-map-foursquare-category-policy-audit-v4",
        "policy_status": "proposed_review_required",
        "source_dataset_id": metadata["dataset_id"],
        "source_snapshot_id": metadata["snapshot_id"],
        "source_sha256": metadata["actual_sha256"],
        "source_schema_sha256": metadata["schema_sha256"],
        "policy_terms": {
            "hard_include_exact_leaf_names": sorted(HARD_INCLUDE_NAMES),
            "conditional_include_exact_leaf_names": sorted(CONDITIONAL_INCLUDE_NAMES),
            "review": list(REVIEW_TERMS),
            "exclude": list(EXCLUDE_TERMS),
        },
        "decisions": decisions,
        "summary": {
            "category_count": len(decisions),
            "hard_include_count": counts["hard_include"],
            "conditional_include_count": counts["conditional_include"],
            "review_count": counts["review"],
            "exclude_count": counts["exclude"],
            "ordering": "category_id_ascending",
        },
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    canonical = json.dumps(payload, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    policy_hash = sha256(canonical.encode("utf-8")).hexdigest()
    payload["policy_sha256"] = policy_hash
    rendered = json.dumps(payload, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    target = workspace.resolve() / "review" / f"fsq_category_policy_{metadata['snapshot_id']}_v4.json"
    if target.exists():
        if target.read_text(encoding="utf-8") != rendered:
            raise RuntimeError("refusing to overwrite a changed category policy audit")
        return target
    temporary = target.with_suffix(target.suffix + ".tmp")
    temporary.write_text(rendered, encoding="utf-8")
    temporary.replace(target)
    return target
