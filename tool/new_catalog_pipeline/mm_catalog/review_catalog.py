"""Create a non-shipping, source-backed Istanbul catalog review dossier.

This materializes persistent opaque IDs and provenance but intentionally never
marks a release as published.  Geometry-gated editorial areas remain blocked.
"""
from __future__ import annotations

import hashlib
import json
import sqlite3
import time
from datetime import datetime, timezone
from pathlib import Path

from .identity import initialize_registry, register_entity
from .provenance import append_source, create_manifest, sha256_file, write_manifest
from .wikidata_editorial_discovery import EditorialDiscoveryError
from .editorial_selection import LOCALES


def _sha256_text(value: str) -> str:
    return hashlib.sha256(value.encode("utf-8")).hexdigest()


def _allocation_ledger_hash(connection: sqlite3.Connection) -> str:
    rows = connection.execute(
        "SELECT allocation_key_hash,entity_kind,canonical_id,random_bytes_sha256,allocated_at_build,allocated_at_utc,allocation_state FROM id_allocation_ledger ORDER BY allocation_key_hash"
    ).fetchall()
    return _sha256_text(json.dumps(rows, separators=(",", ":"), ensure_ascii=False))


def _source_manifest(workspace: Path, build_id: str, selection_path: Path, locale_packs_path: Path, ledger_path: Path, geometry_report_paths: list[Path]) -> tuple[Path, str]:
    manifest_path = workspace / "manifests" / f"{build_id}-source-manifest.json"
    if manifest_path.exists():
        return manifest_path, sha256_file(manifest_path)
    config_paths = {"selection": selection_path, "locale_packs": locale_packs_path, "mandatory_ledger": ledger_path}
    manifest = create_manifest(
        build_id=build_id,
        build_environment_sha256=_sha256_text("memory-map-local-review-builder-not-a-release"),
        config_hashes={name: sha256_file(path) for name, path in config_paths.items()},
    )
    source_files = [
        ("wikidata-editorial-query-cache", workspace / "raw" / "wikidata" / "istanbul-editorial-query-v1.json", "Wikidata", "CC0-1.0", "identity_discovery", True, "wikidata"),
        ("wikidata-mandatory-entities-cache", workspace / "raw" / "wikidata" / "istanbul-mandatory-entities-v1.json", "Wikidata", "CC0-1.0", "mandatory_identity_evidence", True, "wikidata"),
        ("wikivoyage-see-do-evidence", workspace / "review" / "tr-istanbul-research-v1" / "wikivoyage-see-do-evidence-v1.json", "Wikivoyage", "CC-BY-SA-4.0", "visitor_interest_evidence_not_shipped", False, "wikivoyage"),
    ]
    for dataset_id, path, provider, license_id, role, accepted, group in source_files:
        if not path.exists():
            raise EditorialDiscoveryError(f"manifest source missing: {path}")
        append_source(manifest, {
            "dataset_id": dataset_id, "name": dataset_id, "version": "v1",
            "retrieved_at_utc": datetime.fromtimestamp(path.stat().st_mtime, timezone.utc).isoformat(),
            "sha256": sha256_file(path), "license_id": license_id, "role": role,
            "accepted_for_shipping": accepted, "top_level_dataset": dataset_id,
            "upstream_provider": provider, "lineage_group": group,
        })
    for report_path in geometry_report_paths:
        report = json.loads(report_path.read_text(encoding="utf-8"))
        append_source(manifest, {
            "dataset_id": f"exact-osm-geometry-{report['accepted_wikidata_qid']}", "name": "exact accepted identity geometry", "version": "v1",
            "retrieved_at_utc": datetime.fromtimestamp(report_path.stat().st_mtime, timezone.utc).isoformat(),
            "sha256": sha256_file(report_path), "license_id": "ODbL-1.0", "role": "exact_geometry_resolution_after_identity_acceptance",
            "accepted_for_shipping": True, "top_level_dataset": "OpenStreetMap exact entity geometry",
            "upstream_provider": "OpenStreetMap", "lineage_group": "osm_exact_geometry_only",
        })
    write_manifest(manifest_path, manifest)
    return manifest_path, sha256_file(manifest_path)


def materialize_review_catalog(
    workspace: Path,
    selection_path: Path,
    locale_packs_path: Path,
    ledger_path: Path,
    registry_schema_path: Path,
    output_path: Path,
    build_id: str = "tr-istanbul-research-review-v1",
    geometry_report_paths: list[Path] | None = None,
) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite review catalog: {output_path}")
    selection = json.loads(selection_path.read_text(encoding="utf-8"))
    locale_rows = {row["wikidata_qid"]: row["labels"] for row in json.loads(locale_packs_path.read_text(encoding="utf-8"))["rows"]}
    geometry_report_paths = geometry_report_paths or []
    geometry_evidence = {
        json.loads(path.read_text(encoding="utf-8"))["accepted_wikidata_qid"]: json.loads(path.read_text(encoding="utf-8"))
        for path in geometry_report_paths
    }
    manifest_path, manifest_hash = _source_manifest(workspace, build_id, selection_path, locale_packs_path, ledger_path, geometry_report_paths)
    config_hash = _sha256_text("".join(sorted([sha256_file(selection_path), sha256_file(locale_packs_path), sha256_file(ledger_path)])))
    environment_hash = _sha256_text("memory-map-local-review-builder-not-a-release")
    registry_path = workspace / "state" / "canonical_registry.sqlite"
    initialize_registry(registry_path, registry_schema_path)
    timestamp = datetime.now(timezone.utc).isoformat()
    groups: dict[str, list[dict]] = {}
    for candidate in selection["selected"]:
        groups.setdefault(candidate["canonical_entity_key"], []).append(candidate)
    with sqlite3.connect(registry_path) as connection:
        existing = connection.execute("SELECT build_id FROM registry_builds WHERE build_id=?", (build_id,)).fetchone()
        if existing is None:
            connection.execute(
                "INSERT INTO registry_builds VALUES(?,?,?,?,?,?,?,?,?)",
                (build_id, manifest_hash, config_hash, environment_hash, "sha256:" + environment_hash, "0" * 64, int(time.time()), timestamp, "started"),
            )
        destination_id = register_entity(
            connection, allocation_key_hash=_sha256_text("destination:dst:tr:istanbul"), entity_kind="destination",
            build_id=build_id, allocated_at_utc=timestamp, created_reason="research_first_editorial_destination",
        )
        materialized: list[dict] = []
        for key, components in sorted(groups.items()):
            anchors = sorted({qid for component in components for qid in component["identity_anchor_qids"]})
            labels = dict(components[0]["localized_labels"])
            overrides = components[0].get("canonical_entity_label_overrides", {})
            labels.update(overrides)
            locale_labels = {}
            for locale in locale_rows[components[0]["wikidata_qid"]]:
                locale_labels[locale] = locale_rows[components[0]["wikidata_qid"]][locale]
            for locale, value in overrides.items():
                locale_labels[locale] = {"value": value, "source_locale": locale, "state": "editorial_exact_identity_override"}
            models = {component["entity_model"] for component in components}
            entity_model = next(iter(models)) if len(models) == 1 else "composite"
            if entity_model == "editorial_multi_area":
                trusted_local_name = overrides.get("tr") or labels.get("tr")
                if not trusted_local_name:
                    raise EditorialDiscoveryError(f"composite entity lacks trusted local label: {key}")
                labels = dict(overrides)
                for locale in LOCALES:
                    if locale not in overrides:
                        locale_labels[locale] = {"value": trusted_local_name, "source_locale": "tr", "state": "trusted_fallback_no_machine_translation"}
            canonical_id = register_entity(
                connection, allocation_key_hash=_sha256_text("accepted:" + key), entity_kind="poi",
                build_id=build_id, allocated_at_utc=timestamp, created_reason="research_first_exact_identity_acceptance",
            )
            geometry_gate = "point_coordinate_ready"
            if entity_model == "linear_or_area_feature":
                geometry_gate = "exact_source_geometry_ready" if all(anchor in geometry_evidence for anchor in anchors) else "blocked_requires_exact_linear_or_area_geometry"
            elif entity_model == "editorial_multi_area":
                geometry_gate = "blocked_requires_validated_editorial_multipolygon"
            materialized.append({
                "canonical_id": canonical_id,
                "canonical_entity_key": key,
                "identity_anchor_qids": anchors,
                "entity_model": entity_model,
                "geometry_gate": geometry_gate,
                "coordinate": components[0]["coordinate"] if geometry_gate == "point_coordinate_ready" else None,
                "exact_geometry_evidence": [geometry_evidence[anchor] for anchor in anchors if anchor in geometry_evidence],
                "localized_labels": labels,
                "locale_pack": locale_labels,
                "editorial_selection_score_bp": max(component["editorial_selection_score_bp"] for component in components),
                "source_evidence": sorted({evidence for component in components for evidence in component["evidence"]}),
                "official_websites": sorted({site for component in components for site in component["official_websites"]}),
                "wikivoyage_source_pages": sorted({page for component in components for page in component.get("wikivoyage_source_pages", [])}),
            })
        ledger_hash = _allocation_ledger_hash(connection)
        connection.execute("UPDATE registry_builds SET allocation_ledger_hash=?,status='validated' WHERE build_id=?", (ledger_hash, build_id))
        connection.commit()
    blockers = sorted(record["canonical_id"] for record in materialized if record["geometry_gate"] not in {"point_coordinate_ready", "exact_source_geometry_ready"})
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps({
        "format": "memory-map-research-catalog-review-v1",
        "build_id": build_id,
        "destination_id": destination_id,
        "source_manifest": str(manifest_path),
        "source_manifest_sha256": manifest_hash,
        "catalog_entity_count": len(materialized),
        "release_status": "blocked_geometry_gate" if blockers else "review_ready_not_release",
        "release_blocking_canonical_ids": blockers,
        "forbidden_discovery_sources_used": {"bulk_osm_poi_ingestion": False, "bulk_foursquare_poi_ingestion": False},
        "entities": materialized,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
