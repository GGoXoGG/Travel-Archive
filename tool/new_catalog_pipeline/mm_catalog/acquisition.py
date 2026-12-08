"""Bounded, resumable HTTPS acquisition for one V3 source partition."""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timezone
from hashlib import md5, sha256
import json
from contextlib import contextmanager
import fcntl
from pathlib import Path
import re
from typing import Any
from urllib.parse import urlparse
from urllib.request import Request, urlopen

from .partitions import PartitionCheckpoint
from .workspace import LowDiskProfile, WorkspaceError, inspect_workspace, record_network_acquisition_started


CHUNK_BYTES = 1024 * 1024
MAX_RESUME_RESPONSES = 256


class AcquisitionError(RuntimeError):
    """Raised when an input cannot safely become a frozen raw partition."""


@dataclass(frozen=True)
class SourceDescriptor:
    dataset_id: str
    name: str
    version: str
    url: str
    license_id: str
    role: str
    accepted_for_shipping: bool
    top_level_dataset: str
    upstream_provider: str
    lineage_group: str
    expected_sha256: str | None = None
    expected_md5: str | None = None

    @classmethod
    def from_json(cls, value: dict[str, Any]) -> "SourceDescriptor":
        fields = (
            "dataset_id", "name", "version", "url", "license_id", "role",
            "accepted_for_shipping", "top_level_dataset", "upstream_provider", "lineage_group",
        )
        if any(not isinstance(value.get(field), str) or not value[field] for field in fields if field != "accepted_for_shipping"):
            raise AcquisitionError("source descriptor has a missing required string field")
        if not isinstance(value.get("accepted_for_shipping"), bool):
            raise AcquisitionError("accepted_for_shipping must be boolean")
        descriptor = cls(
            **{field: value[field] for field in fields},
            expected_sha256=value.get("expected_sha256"),
            expected_md5=value.get("expected_md5"),
        )
        parsed = urlparse(descriptor.url)
        if parsed.scheme != "https" or not parsed.netloc:
            raise AcquisitionError("V3 source acquisition requires an absolute HTTPS URL")
        if descriptor.expected_sha256 is not None and not re.fullmatch(r"[a-f0-9]{64}", descriptor.expected_sha256):
            raise AcquisitionError("expected_sha256 must be lowercase SHA-256 hex or null")
        if descriptor.expected_md5 is not None and not re.fullmatch(r"[a-f0-9]{32}", descriptor.expected_md5):
            raise AcquisitionError("expected_md5 must be lowercase MD5 hex or null")
        if descriptor.expected_sha256 is None and descriptor.expected_md5 is None:
            raise AcquisitionError("source descriptor requires an official SHA-256 or MD5 checksum")
        if not re.fullmatch(r"[a-z0-9][a-z0-9._-]*", descriptor.dataset_id):
            raise AcquisitionError("dataset_id must be a safe lowercase path component")
        return descriptor

    def as_manifest_source(self, *, retrieved_at_utc: str, content_sha256: str) -> dict[str, Any]:
        return {
            "dataset_id": self.dataset_id,
            "name": self.name,
            "version": self.version,
            "retrieved_at_utc": retrieved_at_utc,
            "sha256": content_sha256,
            "license_id": self.license_id,
            "role": self.role,
            "accepted_for_shipping": self.accepted_for_shipping,
            "top_level_dataset": self.top_level_dataset,
            "upstream_provider": self.upstream_provider,
            "lineage_group": self.lineage_group,
        }


def load_source_descriptor(path: Path) -> SourceDescriptor:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise AcquisitionError(f"source descriptor does not exist: {path}") from exc
    except json.JSONDecodeError as exc:
        raise AcquisitionError(f"invalid source descriptor JSON: {exc.msg}") from exc
    if not isinstance(value, dict):
        raise AcquisitionError("source descriptor root must be an object")
    return SourceDescriptor.from_json(value)


def acquire_source(
    workspace: Path,
    profile: LowDiskProfile,
    checkpoint: PartitionCheckpoint,
    descriptor: SourceDescriptor,
) -> Path:
    """Download exactly one expected-hash input into an acquiring partition.

    Existing `.part` data is retained for a resumable Range request.  A server
    that ignores Range is rejected rather than risking duplicated content.
    No successful or failed raw input is deleted by this function.
    """
    lock_dir = workspace.resolve() / "raw" / checkpoint.partition_id
    lock_dir.mkdir(parents=True, exist_ok=True)
    with _exclusive_acquisition_lock(lock_dir / f"{descriptor.dataset_id}.acquire.lock"):
        return _acquire_source_locked(workspace, profile, checkpoint, descriptor)


def _acquire_source_locked(
    workspace: Path,
    profile: LowDiskProfile,
    checkpoint: PartitionCheckpoint,
    descriptor: SourceDescriptor,
) -> Path:
    if checkpoint.state != "acquiring":
        raise AcquisitionError("a source may be acquired only by an acquiring partition")
    if descriptor.dataset_id not in checkpoint.source_dataset_ids:
        raise AcquisitionError("source descriptor is not declared by this partition checkpoint")

    record_network_acquisition_started(workspace)

    raw_dir = workspace.resolve() / "raw" / checkpoint.partition_id
    raw_dir.mkdir(parents=True, exist_ok=True)
    complete_path = raw_dir / f"{descriptor.dataset_id}.source"
    partial_path = raw_dir / f"{descriptor.dataset_id}.part"
    if complete_path.exists():
        actual = _verify_hashes(complete_path, descriptor)
        _write_acquisition_metadata(complete_path, descriptor, actual)
        return complete_path

    _guard_capacity(workspace, profile, checkpoint.expected_max_bytes, checkpoint.partition_id)
    expected_total: int | None = None
    for response_attempt in range(MAX_RESUME_RESPONSES):
        existing_bytes = partial_path.stat().st_size if partial_path.exists() else 0
        if expected_total is not None and existing_bytes == expected_total:
            break
        headers = {"User-Agent": "MemoryMapCatalogBuilder/0.1 (+source-manifest-required)"}
        if existing_bytes:
            headers["Range"] = f"bytes={existing_bytes}-"
        request = Request(descriptor.url, headers=headers, method="GET")
        try:
            response = urlopen(request, timeout=60)
        except Exception as exc:  # urllib has several platform-specific error classes.
            raise AcquisitionError(f"source request failed for {descriptor.dataset_id}: {exc}") from exc

        with response:
            status = getattr(response, "status", None)
            if status is None:
                status = response.getcode()
            if existing_bytes and status != 206:
                raise AcquisitionError("server did not honor Range for resumable source acquisition")
            if not existing_bytes and status not in (200, 206):
                raise AcquisitionError(f"unexpected HTTP status: {status}")
            remaining = _content_length(response)
            response_total = _response_total(response, existing_bytes, remaining)
            if response_total is not None:
                if response_total > checkpoint.expected_max_bytes:
                    raise AcquisitionError("declared source size exceeds the partition target budget")
                if expected_total is not None and expected_total != response_total:
                    raise AcquisitionError("source total changed while resuming")
                expected_total = response_total
                _guard_capacity(
                    workspace,
                    profile,
                    checkpoint.expected_max_bytes,
                    checkpoint.partition_id,
                    incoming_bytes=response_total - existing_bytes,
                )
            with partial_path.open("ab") as output:
                while chunk := response.read(CHUNK_BYTES):
                    _guard_capacity(
                        workspace,
                        profile,
                        checkpoint.expected_max_bytes,
                        checkpoint.partition_id,
                        incoming_bytes=len(chunk),
                    )
                    if output.tell() + len(chunk) > checkpoint.expected_max_bytes:
                        raise AcquisitionError("source exceeds the partition target budget while streaming")
                    output.write(chunk)
        if expected_total is None or partial_path.stat().st_size == expected_total:
            break
    else:
        raise AcquisitionError("source did not complete within the bounded resume response limit")

    if expected_total is not None and partial_path.stat().st_size != expected_total:
        raise AcquisitionError("source ended before its declared total length")

    actual = _verify_hashes(partial_path, descriptor)
    partial_path.replace(complete_path)
    _write_acquisition_metadata(complete_path, descriptor, actual)
    return complete_path


def _content_length(response: Any) -> int | None:
    value = response.headers.get("Content-Length")
    if value is None:
        return None
    try:
        length = int(value)
    except ValueError as exc:
        raise AcquisitionError("invalid Content-Length header") from exc
    if length < 0:
        raise AcquisitionError("negative Content-Length header")
    return length


def _response_total(response: Any, existing_bytes: int, content_length: int | None) -> int | None:
    content_range = response.headers.get("Content-Range")
    if content_range:
        try:
            unit_and_range, total_text = content_range.split("/", 1)
            unit, byte_range = unit_and_range.split(" ", 1)
            start_text, end_text = byte_range.split("-", 1)
            total = int(total_text)
            start = int(start_text)
            end = int(end_text)
        except ValueError as exc:
            raise AcquisitionError("invalid Content-Range header") from exc
        if unit != "bytes" or total <= 0 or start != existing_bytes or end < start or end >= total:
            raise AcquisitionError("inconsistent Content-Range header")
        if content_length is not None and content_length != end - start + 1:
            raise AcquisitionError("Content-Length conflicts with Content-Range")
        return total
    if content_length is None:
        return None
    return existing_bytes + content_length


def _guard_capacity(
    workspace: Path,
    profile: LowDiskProfile,
    partition_limit: int,
    partition_id: str,
    *,
    incoming_bytes: int = 0,
) -> None:
    status = inspect_workspace(workspace, profile)
    if not status["workspace_within_limit"]:
        raise AcquisitionError("workspace exceeds the V3 10 GB hard limit")
    if not status["host_above_free_floor"]:
        raise AcquisitionError("host free space reached the V3 2 GB safety floor")
    if int(status["workspace_bytes"]) + incoming_bytes > int(status["workspace_limit_bytes"]):
        raise AcquisitionError("incoming source data would exceed the V3 workspace limit")
    if int(status["free_bytes"]) - incoming_bytes < int(status["free_floor_bytes"]):
        raise AcquisitionError("incoming source data would cross the V3 2 GB free-space safety floor")
    partition_path = workspace.resolve() / "raw" / partition_id
    partition_bytes = _tree_size(partition_path)
    if partition_bytes + incoming_bytes > partition_limit:
        raise AcquisitionError("current partition acquisition exceeds its target budget")


def _verify_hashes(path: Path, descriptor: SourceDescriptor) -> str:
    sha_digest = sha256()
    md5_digest = md5() if descriptor.expected_md5 is not None else None
    with path.open("rb") as source:
        while chunk := source.read(CHUNK_BYTES):
            sha_digest.update(chunk)
            if md5_digest is not None:
                md5_digest.update(chunk)
    actual_sha256 = sha_digest.hexdigest()
    if descriptor.expected_sha256 is not None and actual_sha256 != descriptor.expected_sha256:
        raise AcquisitionError(
            f"source SHA-256 mismatch for {descriptor.dataset_id}; raw input is retained for investigation"
        )
    if md5_digest is not None and md5_digest.hexdigest() != descriptor.expected_md5:
        raise AcquisitionError(
            f"source MD5 mismatch for {descriptor.dataset_id}; raw input is retained for investigation"
        )
    return actual_sha256


def _write_acquisition_metadata(
    complete_path: Path,
    descriptor: SourceDescriptor,
    actual_sha256: str,
) -> None:
    metadata_path = complete_path.with_suffix(".source.acquisition.json")
    payload = {
        "format": "memory-map-source-acquisition-v1",
        "dataset_id": descriptor.dataset_id,
        "url": descriptor.url,
        "version": descriptor.version,
        "actual_sha256": actual_sha256,
        "expected_sha256": descriptor.expected_sha256,
        "expected_md5": descriptor.expected_md5,
        "completed_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    temporary = metadata_path.with_suffix(metadata_path.suffix + ".tmp")
    temporary.write_text(json.dumps(payload, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    temporary.replace(metadata_path)


def _tree_size(path: Path) -> int:
    if not path.exists():
        return 0
    return sum(
        item.stat().st_size
        for item in path.rglob("*")
        if item.is_file() and not item.is_symlink()
    )


@contextmanager
def _exclusive_acquisition_lock(path: Path):
    """Reject concurrent writers to a resumable `.part` file."""
    with path.open("a+", encoding="utf-8") as lock:
        try:
            fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as exc:
            raise AcquisitionError(
                "another acquisition process already owns this source partition"
            ) from exc
        try:
            yield
        finally:
            fcntl.flock(lock.fileno(), fcntl.LOCK_UN)
