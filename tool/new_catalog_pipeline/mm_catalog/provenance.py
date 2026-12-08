"""Immutable source-manifest utilities for V3 acquisition.

Network adapters will call this module only after a partition has been saved
locally.  The module records hashes and licensing facts; it does not fetch,
transform, or discard source data.
"""

from __future__ import annotations

from hashlib import sha256
import json
from pathlib import Path
from typing import Any


class ProvenanceError(RuntimeError):
    """Raised when a source fact cannot enter a frozen manifest."""


REQUIRED_SOURCE_FIELDS = frozenset(
    {
        "dataset_id",
        "name",
        "version",
        "retrieved_at_utc",
        "sha256",
        "license_id",
        "role",
        "accepted_for_shipping",
        "top_level_dataset",
        "upstream_provider",
        "lineage_group",
    }
)


def sha256_file(path: Path) -> str:
    digest = sha256()
    with path.open("rb") as source:
        while chunk := source.read(1024 * 1024):
            digest.update(chunk)
    return digest.hexdigest()


def create_manifest(*, build_id: str, build_environment_sha256: str, config_hashes: dict[str, str]) -> dict[str, Any]:
    _require_sha256(build_environment_sha256, "build_environment_sha256")
    for name, digest in config_hashes.items():
        if not name:
            raise ProvenanceError("config hash name cannot be empty")
        _require_sha256(digest, f"config hash {name}")
    return {
        "format": "memory-map-source-manifest-v2",
        "build_id": build_id,
        "build_environment_sha256": build_environment_sha256,
        "config_hashes": dict(sorted(config_hashes.items())),
        "sources": [],
    }


def append_source(manifest: dict[str, Any], source: dict[str, Any]) -> dict[str, Any]:
    missing = REQUIRED_SOURCE_FIELDS.difference(source)
    if missing:
        raise ProvenanceError(f"source is missing required fields: {', '.join(sorted(missing))}")
    if not isinstance(source["accepted_for_shipping"], bool):
        raise ProvenanceError("accepted_for_shipping must be boolean")
    _require_sha256(str(source["sha256"]), "source sha256")
    dataset_id = str(source["dataset_id"])
    if not dataset_id:
        raise ProvenanceError("dataset_id cannot be empty")
    sources = manifest.get("sources")
    if not isinstance(sources, list):
        raise ProvenanceError("manifest sources must be a list")
    if any(item.get("dataset_id") == dataset_id for item in sources if isinstance(item, dict)):
        raise ProvenanceError(f"dataset_id already exists: {dataset_id}")
    normalized = dict(source)
    normalized.setdefault("derived_from_dataset_ids", [])
    normalized.setdefault("rejection_reason", None)
    if normalized["accepted_for_shipping"] and normalized["rejection_reason"] is not None:
        raise ProvenanceError("accepted source cannot carry a rejection reason")
    sources.append(normalized)
    sources.sort(key=lambda item: str(item["dataset_id"]))
    return manifest


def write_manifest(path: Path, manifest: dict[str, Any]) -> str:
    if path.exists():
        raise ProvenanceError(f"refusing to overwrite frozen source manifest: {path}")
    payload = json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(payload, encoding="utf-8")
    return sha256(payload.encode("utf-8")).hexdigest()


def _require_sha256(value: str, field: str) -> None:
    if len(value) != 64 or any(character not in "0123456789abcdef" for character in value):
        raise ProvenanceError(f"{field} must be a lowercase SHA-256 hex digest")
