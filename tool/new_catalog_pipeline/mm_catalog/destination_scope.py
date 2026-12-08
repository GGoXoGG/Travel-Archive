"""Fail-closed validation for Destination scope decisions before geometry intake."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any


class DestinationScopeError(ValueError):
    """A Destination scope ledger violates the pre-acquisition contract."""


_REQUIRED_DESTINATION_FIELDS = frozenset(
    {
        "candidate_key",
        "destination_id",
        "geometry_version",
        "geometry_type",
        "official_or_editorial",
        "source",
        "source_date",
        "included_places",
        "explicitly_excluded_places",
        "core_polygons",
        "satellite_polygons",
        "area_km2",
        "geometry_hash",
        "expected_landmark_list",
        "boundary_reason",
        "reviewer",
        "approval_status",
    }
)
_APPROVED_GEOMETRY_STATUS = "geometry_approved"
_CANDIDATE_SCAN_GEOMETRY_STATUS = "candidate_scan_geometry_approved_pending_registry"


def load_destination_scope_ledger(path: Path) -> dict[str, Any]:
    """Load an auditable ledger without treating a scope decision as geometry.

    A semantic scope may be owner-approved while its source artifact is still
    pending.  Only a fully approved geometry can unlock a POI candidate scan.
    """
    try:
        ledger = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise DestinationScopeError("destination scope ledger is unreadable") from exc
    if ledger.get("format") != "memory-map-destination-scope-ledger-v1":
        raise DestinationScopeError("unexpected destination scope ledger format")
    entries = ledger.get("destinations")
    if not isinstance(entries, list) or not entries:
        raise DestinationScopeError("ledger must contain at least one Destination")
    keys: set[str] = set()
    for entry in entries:
        if not isinstance(entry, dict):
            raise DestinationScopeError("Destination entry must be an object")
        missing = _REQUIRED_DESTINATION_FIELDS - entry.keys()
        if missing:
            raise DestinationScopeError("Destination entry is missing: " + ", ".join(sorted(missing)))
        key = entry["candidate_key"]
        if not isinstance(key, str) or not key or key in keys:
            raise DestinationScopeError("candidate_key must be unique and non-empty")
        keys.add(key)
        if entry["geometry_type"] != "MultiPolygon":
            raise DestinationScopeError("Destination geometry must be MultiPolygon")
        if not isinstance(entry["included_places"], list) or not entry["included_places"]:
            raise DestinationScopeError("included_places must be a non-empty list")
        if not isinstance(entry["expected_landmark_list"], list) or not entry["expected_landmark_list"]:
            raise DestinationScopeError("expected_landmark_list must be a non-empty list")
        complete = entry["approval_status"] in {_APPROVED_GEOMETRY_STATUS, _CANDIDATE_SCAN_GEOMETRY_STATUS}
        geometry_fields = ("geometry_version", "source", "source_date", "area_km2", "geometry_hash")
        if entry["approval_status"] == _APPROVED_GEOMETRY_STATUS:
            geometry_fields = ("destination_id", *geometry_fields)
        if complete and any(entry[field] in (None, "") for field in geometry_fields):
            raise DestinationScopeError("approved geometry requires frozen source, hash, area and canonical ID")
        if not complete and any(entry[field] not in (None, "") for field in ("geometry_hash", "area_km2")):
            raise DestinationScopeError("unapproved geometry must not carry a publishable hash or area")
    return ledger


def candidate_scan_is_permitted(entry: dict[str, Any]) -> bool:
    """Return true only for a geometry whose artifact is fully approved."""
    return entry.get("approval_status") in {_APPROVED_GEOMETRY_STATUS, _CANDIDATE_SCAN_GEOMETRY_STATUS}
