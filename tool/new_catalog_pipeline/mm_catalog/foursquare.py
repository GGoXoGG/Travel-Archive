"""Builder-only Foursquare OS Places credential and Iceberg contract.

The endpoint and DuckDB flow were verified from the Foursquare Places Portal
client sample.  Credentials remain process-local and are never serialized.
"""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timezone
from hashlib import sha256
import json
import os
from pathlib import Path
import re
from typing import Mapping

from .acquisition import AcquisitionError, _exclusive_acquisition_lock, _guard_capacity
from .partitions import PartitionCheckpoint
from .workspace import LowDiskProfile, record_network_acquisition_started


FSQ_PORTAL_TOKEN_ENV = "MM_FSQ_PORTAL_TOKEN"
FSQ_OS_PLACES_ICEBERG_ENDPOINT = "https://catalog.h3-hub.foursquare.com/iceberg"
FSQ_OS_PLACES_DATASET_ID = "fsq-os-places-portal-release"
FSQ_OS_PLACES_TABLE = "places.datasets.places_os"
FSQ_OS_CATEGORIES_DATASET_ID = "fsq-os-categories-portal-release"
FSQ_OS_CATEGORIES_TABLE = "places.datasets.categories_os"
TURKEY_BBOX = {"min_lon": 25.5, "max_lon": 44.9, "min_lat": 35.7, "max_lat": 42.2}


class FoursquareCredentialError(RuntimeError):
    """Raised when the builder-only Foursquare token is unavailable."""


@dataclass(frozen=True, repr=False)
class FoursquarePortalAccess:
    """An in-memory credential; its value is never serialized or represented."""

    token: str

    @classmethod
    def from_environment(
        cls, environment: Mapping[str, str] | None = None
    ) -> "FoursquarePortalAccess":
        value = (environment or os.environ).get(FSQ_PORTAL_TOKEN_ENV, "").strip()
        if not value:
            raise FoursquareCredentialError(
                f"{FSQ_PORTAL_TOKEN_ENV} must be set only for the builder process"
            )
        return cls(token=value)

    def status(self) -> dict[str, bool]:
        """Safe diagnostic output that cannot reveal credential material."""
        return {"builder_token_configured": True}


def duckdb_iceberg_statements(*, warehouse: str, catalog_alias: str) -> tuple[str, ...]:
    """Return only non-secret SQL from Foursquare's documented Portal flow.

    The token is supplied separately to DuckDB's in-memory ``TYPE ICEBERG``
    secret by the locked builder environment. ``warehouse`` is obtained from
    the selected OS Places dataset in the authenticated Portal session.
    """
    if not _is_safe_identifier(warehouse) or not _is_safe_identifier(catalog_alias):
        raise FoursquareCredentialError("warehouse and catalog alias must be safe SQL identifiers")
    return (
        "INSTALL iceberg;",
        "INSTALL httpfs;",
        "LOAD httpfs;",
        "ATTACH '" + warehouse + "' AS " + catalog_alias + " ("
        "TYPE iceberg, SECRET mm_fsq_iceberg, ENDPOINT '"
        + FSQ_OS_PLACES_ICEBERG_ENDPOINT
        + "');",
    )


def _is_safe_identifier(value: str) -> bool:
    return bool(value) and value.replace("_", "").isalnum() and value[0].isalpha()


def load_portal_access_file(path: Path) -> FoursquarePortalAccess:
    """Read precisely one builder credential from a user-private file."""
    try:
        mode = path.stat().st_mode & 0o777
        line = path.read_text(encoding="utf-8").strip()
    except FileNotFoundError as exc:
        raise FoursquareCredentialError("Foursquare credential file does not exist") from exc
    if mode & 0o077:
        raise FoursquareCredentialError("Foursquare credential file must not be group/world readable")
    key, separator, token = line.partition("=")
    if key != FSQ_PORTAL_TOKEN_ENV or not separator or not token or "\n" in token:
        raise FoursquareCredentialError("credential file must contain exactly one portal token assignment")
    return FoursquarePortalAccess(token=token)


def acquire_categories_snapshot(
    workspace: Path,
    profile: LowDiskProfile,
    checkpoint: PartitionCheckpoint,
    access: FoursquarePortalAccess,
) -> Path:
    """Acquire the small OS Categories table in deterministic ID order."""
    if checkpoint.state != "acquiring":
        raise AcquisitionError("Foursquare category acquisition requires an acquiring partition")
    if FSQ_OS_CATEGORIES_DATASET_ID not in checkpoint.source_dataset_ids:
        raise AcquisitionError("Foursquare categories source is not declared by this partition")
    record_network_acquisition_started(workspace)
    raw_dir = workspace.resolve() / "raw" / checkpoint.partition_id
    raw_dir.mkdir(parents=True, exist_ok=True)
    complete_path = raw_dir / f"{FSQ_OS_CATEGORIES_DATASET_ID}.source"
    partial_path = raw_dir / f"{FSQ_OS_CATEGORIES_DATASET_ID}.part"
    with _exclusive_acquisition_lock(raw_dir / f"{FSQ_OS_CATEGORIES_DATASET_ID}.acquire.lock"):
        if complete_path.exists():
            return complete_path
        _guard_capacity(workspace, profile, checkpoint.expected_max_bytes, checkpoint.partition_id)
        connection = _open_catalog(access)
        try:
            snapshot_id, snapshot_timestamp, manifest_list = connection.execute(
                "SELECT snapshot_id, timestamp_ms, manifest_list "
                "FROM iceberg_snapshots('places.datasets.categories_os') "
                "ORDER BY timestamp_ms DESC LIMIT 1"
            ).fetchone()
            schema = [
                {"name": row[0], "type": row[1], "nullable": row[2]}
                for row in connection.execute(
                    f"DESCRIBE SELECT * FROM {FSQ_OS_CATEGORIES_TABLE} "
                    f"AT (VERSION => {int(snapshot_id)}) LIMIT 0"
                ).fetchall()
            ]
            connection.execute(
                f"COPY (SELECT * FROM {FSQ_OS_CATEGORIES_TABLE} "
                f"AT (VERSION => {int(snapshot_id)}) ORDER BY category_id) "
                f"TO '{_quote_sql_string(str(partial_path))}' (FORMAT PARQUET, COMPRESSION ZSTD)"
            )
        finally:
            connection.close()
        _guard_capacity(workspace, profile, checkpoint.expected_max_bytes, checkpoint.partition_id)
        actual_sha256 = _sha256_file(partial_path)
        partial_path.replace(complete_path)
        schema_payload = json.dumps(schema, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
        metadata = {
            "format": "memory-map-foursquare-categories-acquisition-v1",
            "dataset_id": FSQ_OS_CATEGORIES_DATASET_ID,
            "table": FSQ_OS_CATEGORIES_TABLE,
            "snapshot_id": str(snapshot_id),
            "snapshot_timestamp_utc": str(snapshot_timestamp),
            "manifest_list": str(manifest_list),
            "actual_sha256": actual_sha256,
            "schema_sha256": sha256(schema_payload.encode("utf-8")).hexdigest(),
            "completed_at_utc": datetime.now(timezone.utc).isoformat(),
        }
        metadata_path = complete_path.with_suffix(".source.acquisition.json")
        temporary = metadata_path.with_suffix(metadata_path.suffix + ".tmp")
        temporary.write_text(json.dumps(metadata, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        temporary.replace(metadata_path)
        return complete_path


def freeze_os_places_snapshot_metadata(
    workspace: Path,
    access: FoursquarePortalAccess,
) -> Path:
    """Freeze the current OS Places snapshot's file-level intake manifest.

    No POI rows or Parquet file bodies are downloaded here. The resulting
    manifest is the deterministic worklist for resumable country/Destination
    ingest and is intentionally immutable once written.
    """
    record_network_acquisition_started(workspace)
    connection = _open_catalog(access)
    try:
        snapshot_id, snapshot_timestamp, manifest_list = connection.execute(
            "SELECT snapshot_id, timestamp_ms, manifest_list "
            "FROM iceberg_snapshots('places.datasets.places_os') "
            "ORDER BY timestamp_ms DESC LIMIT 1"
        ).fetchone()
        snapshot_id = int(snapshot_id)
        schema = [
            {"name": row[0], "type": row[1], "nullable": row[2]}
            for row in connection.execute(
                f"DESCRIBE SELECT * FROM {FSQ_OS_PLACES_TABLE} "
                f"AT (VERSION => {snapshot_id}) LIMIT 0"
            ).fetchall()
        ]
        entry_summary = [
            {"status": str(row[0]), "content": str(row[1]), "file_count": int(row[2]), "record_count": int(row[3])}
            for row in connection.execute(
                "SELECT status, manifest_content, COUNT(*), SUM(record_count) "
                "FROM iceberg_metadata('places.datasets.places_os', "
                f"snapshot_from_id={snapshot_id}) "
                "GROUP BY status, manifest_content ORDER BY status, manifest_content"
            ).fetchall()
        ]
        files = {
            row[0]: {"path": row[0], "record_count": int(row[1]), "column_stats": {}}
            for row in connection.execute(
                "SELECT file_path, record_count "
                "FROM iceberg_metadata('places.datasets.places_os', "
                f"snapshot_from_id={snapshot_id}) "
                "WHERE manifest_content='DATA' AND status='ADDED' ORDER BY file_path"
            ).fetchall()
        }
        stats = connection.execute(
            "SELECT file_path, column_name, column_type, hex(lower_bound), hex(upper_bound), "
            "value_count, null_value_count "
            "FROM iceberg_column_stats('places.datasets.places_os', "
            f"snapshot_from_id={snapshot_id}) "
            "WHERE column_name IN ('country', 'latitude', 'longitude') "
            "ORDER BY file_path, column_name"
        ).fetchall()
        for path, name, column_type, lower, upper, value_count, null_count in stats:
            if path not in files:
                # Iceberg exposes stats for deleted entries too. They remain
                # in entry_summary for audit, but never enter this snapshot's
                # active acquisition worklist.
                continue
            normalized = {
                "type": str(column_type),
                "lower_bound_hex": str(lower),
                "upper_bound_hex": str(upper),
                "value_count": int(value_count),
                "null_value_count": int(null_count),
            }
            if name == "country":
                normalized["lower_bound_country"] = _decode_utf8_hex(str(lower))
                normalized["upper_bound_country"] = _decode_utf8_hex(str(upper))
            elif name in {"latitude", "longitude"}:
                normalized["lower_bound_number"] = _decode_number_hex(str(lower))
                normalized["upper_bound_number"] = _decode_number_hex(str(upper))
            files[path]["column_stats"][str(name)] = normalized
        metadata_location = connection.execute(
            "SELECT metadata_location FROM iceberg_load_table_response("
            "'places.datasets.places_os')"
        ).fetchone()[0]
    finally:
        connection.close()

    ordered_files = [files[path] for path in sorted(files)]
    for item in ordered_files:
        country = item["column_stats"].get("country", {})
        lower = country.get("lower_bound_country")
        upper = country.get("upper_bound_country")
        item["may_contain_TR"] = isinstance(lower, str) and isinstance(upper, str) and lower <= "TR" <= upper
        latitude = item["column_stats"].get("latitude", {})
        longitude = item["column_stats"].get("longitude", {})
        item["may_overlap_TR_bbox"] = (
            item["may_contain_TR"]
            and _ranges_overlap(latitude.get("lower_bound_number"), latitude.get("upper_bound_number"), TURKEY_BBOX["min_lat"], TURKEY_BBOX["max_lat"])
            and _ranges_overlap(longitude.get("lower_bound_number"), longitude.get("upper_bound_number"), TURKEY_BBOX["min_lon"], TURKEY_BBOX["max_lon"])
        )
        item["acquisition_state"] = "planned"
        item["content_sha256"] = None
        item["retry_count"] = 0
        item["failure_reason"] = None
    schema_payload = json.dumps(schema, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    manifest = {
        "format": "memory-map-foursquare-iceberg-intake-v3",
        "dataset_id": FSQ_OS_PLACES_DATASET_ID,
        "table": FSQ_OS_PLACES_TABLE,
        "iceberg_endpoint": FSQ_OS_PLACES_ICEBERG_ENDPOINT,
        "snapshot_id": str(snapshot_id),
        "snapshot_timestamp_utc": str(snapshot_timestamp),
        "iceberg_metadata_location": str(metadata_location),
        "iceberg_manifest_list": str(manifest_list),
        "schema": schema,
        "schema_sha256": sha256(schema_payload.encode("utf-8")).hexdigest(),
        "snapshot_entry_summary": entry_summary,
        "files": ordered_files,
        "completeness": {
            "data_file_count": len(ordered_files),
            "total_record_count": sum(item["record_count"] for item in ordered_files),
            "tr_candidate_file_count": sum(1 for item in ordered_files if item["may_contain_TR"]),
            "tr_spatial_candidate_file_count": sum(1 for item in ordered_files if item["may_overlap_TR_bbox"]),
            "ordering": "file_path_ascending",
            "hashes_complete": False,
        },
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    target = workspace.resolve() / "manifests" / f"fsq_os_places_snapshot_{snapshot_id}_v3.json"
    payload = json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    if target.exists():
        if target.read_text(encoding="utf-8") != payload:
            raise FoursquareCredentialError("refusing to overwrite a changed frozen Foursquare intake manifest")
        return target
    temporary = target.with_suffix(target.suffix + ".tmp")
    temporary.write_text(payload, encoding="utf-8")
    temporary.replace(target)
    return target


def _open_catalog(access: FoursquarePortalAccess):
    try:
        import duckdb
    except ModuleNotFoundError as exc:
        raise FoursquareCredentialError("DuckDB with iceberg/httpfs extensions is required") from exc
    connection = duckdb.connect(":memory:")
    connection.execute("LOAD iceberg")
    connection.execute("LOAD httpfs")
    # Some proxy/S3 combinations leave pooled connections in CLOSE-WAIT.
    # Disabling keep-alive and bounding individual HTTP operations makes this
    # pilot probe fail/retry rather than silently waiting indefinitely.
    connection.execute("SET http_keep_alive=false")
    connection.execute("SET http_timeout=30")
    connection.execute("SET http_retries=1")
    connection.execute(
        "CREATE SECRET mm_fsq_iceberg (TYPE iceberg, TOKEN '"
        + _quote_sql_string(access.token)
        + "')"
    )
    connection.execute(
        "ATTACH 'places' AS places (TYPE iceberg, SECRET mm_fsq_iceberg, ENDPOINT '"
        + FSQ_OS_PLACES_ICEBERG_ENDPOINT
        + "')"
    )
    return connection


def _quote_sql_string(value: str) -> str:
    return value.replace("'", "''")


def _sha256_file(path: Path) -> str:
    digest = sha256()
    with path.open("rb") as source:
        while chunk := source.read(1024 * 1024):
            digest.update(chunk)
    return digest.hexdigest()


def _decode_utf8_hex(value: str) -> str | None:
    try:
        return bytes.fromhex(value).decode("utf-8")
    except (UnicodeDecodeError, ValueError):
        return None


def _decode_number_hex(value: str) -> float | None:
    try:
        return float(bytes.fromhex(value).decode("ascii"))
    except (UnicodeDecodeError, ValueError):
        return None


def _ranges_overlap(
    lower: float | None, upper: float | None, expected_lower: float, expected_upper: float
) -> bool:
    return (
        isinstance(lower, float)
        and isinstance(upper, float)
        and lower <= expected_upper
        and upper >= expected_lower
    )
