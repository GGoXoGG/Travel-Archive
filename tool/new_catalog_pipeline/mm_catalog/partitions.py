"""Resumable, fail-closed partition checkpoint records."""

from __future__ import annotations

from dataclasses import dataclass
import json
from pathlib import Path
from typing import Literal

from .workspace import LowDiskProfile, WorkspaceError, inspect_workspace


PartitionState = Literal[
    "planned",
    "acquiring",
    "acquired",
    "normalizing",
    "validated",
    "published",
    "stopped_low_disk",
    "rejected",
]

_TRANSITIONS: dict[PartitionState, set[PartitionState]] = {
    "planned": {"acquiring", "rejected"},
    "acquiring": {"acquired", "stopped_low_disk", "rejected"},
    "acquired": {"normalizing", "stopped_low_disk", "rejected"},
    "normalizing": {"validated", "stopped_low_disk", "rejected"},
    "validated": {"published", "rejected"},
    "published": set(),
    "stopped_low_disk": {"acquiring", "normalizing", "rejected"},
    "rejected": set(),
}


@dataclass(frozen=True)
class PartitionCheckpoint:
    partition_id: str
    state: PartitionState
    expected_max_bytes: int
    source_dataset_ids: tuple[str, ...]
    checkpoint_reason: str | None = None

    @classmethod
    def from_json(cls, value: dict[str, object]) -> "PartitionCheckpoint":
        partition_id = value.get("partition_id")
        state = value.get("state")
        expected_max_bytes = value.get("expected_max_bytes")
        source_dataset_ids = value.get("source_dataset_ids")
        checkpoint_reason = value.get("checkpoint_reason")
        if not isinstance(partition_id, str) or not partition_id:
            raise WorkspaceError("partition_id must be a non-empty string")
        if state not in _TRANSITIONS:
            raise WorkspaceError(f"unsupported partition state: {state}")
        if not isinstance(expected_max_bytes, int) or expected_max_bytes <= 0:
            raise WorkspaceError("expected_max_bytes must be a positive integer")
        if not isinstance(source_dataset_ids, list) or not all(isinstance(item, str) and item for item in source_dataset_ids):
            raise WorkspaceError("source_dataset_ids must be a non-empty string list")
        if checkpoint_reason is not None and not isinstance(checkpoint_reason, str):
            raise WorkspaceError("checkpoint_reason must be null or a string")
        return cls(
            partition_id=partition_id,
            state=state,
            expected_max_bytes=expected_max_bytes,
            source_dataset_ids=tuple(source_dataset_ids),
            checkpoint_reason=checkpoint_reason,
        )

    def to_json(self) -> dict[str, object]:
        return {
            "format": "memory-map-partition-checkpoint-v1",
            "partition_id": self.partition_id,
            "state": self.state,
            "expected_max_bytes": self.expected_max_bytes,
            "source_dataset_ids": list(self.source_dataset_ids),
            "checkpoint_reason": self.checkpoint_reason,
        }


def begin_partition(
    workspace: Path,
    profile: LowDiskProfile,
    *,
    partition_id: str,
    source_dataset_ids: list[str],
) -> PartitionCheckpoint:
    if not partition_id or any(character not in "abcdefghijklmnopqrstuvwxyz0123456789-_" for character in partition_id):
        raise WorkspaceError("partition_id must use lowercase ASCII letters, numbers, hyphen or underscore")
    checkpoint_path = _checkpoint_path(workspace, partition_id)
    if checkpoint_path.exists():
        raise WorkspaceError(f"checkpoint already exists: {partition_id}")
    checkpoint = PartitionCheckpoint(
        partition_id=partition_id,
        state="planned",
        expected_max_bytes=profile.single_partition_target_gb * 1024**3,
        source_dataset_ids=tuple(source_dataset_ids),
    )
    _ensure_capacity(workspace, profile, checkpoint.expected_max_bytes)
    _write_checkpoint(checkpoint_path, checkpoint)
    return checkpoint


def transition_partition(
    workspace: Path,
    profile: LowDiskProfile,
    *,
    partition_id: str,
    next_state: PartitionState,
    reason: str | None = None,
) -> PartitionCheckpoint:
    checkpoint_path = _checkpoint_path(workspace, partition_id)
    if not checkpoint_path.exists():
        raise WorkspaceError(f"checkpoint does not exist: {partition_id}")
    current = PartitionCheckpoint.from_json(json.loads(checkpoint_path.read_text(encoding="utf-8")))
    if next_state not in _TRANSITIONS[current.state]:
        raise WorkspaceError(f"invalid transition: {current.state} -> {next_state}")
    if next_state in {"acquiring", "normalizing"}:
        try:
            _ensure_capacity(workspace, profile, current.expected_max_bytes)
        except WorkspaceError as exc:
            stopped = PartitionCheckpoint(
                partition_id=current.partition_id,
                state="stopped_low_disk",
                expected_max_bytes=current.expected_max_bytes,
                source_dataset_ids=current.source_dataset_ids,
                checkpoint_reason=str(exc),
            )
            _write_checkpoint(checkpoint_path, stopped)
            return stopped
    next_checkpoint = PartitionCheckpoint(
        partition_id=current.partition_id,
        state=next_state,
        expected_max_bytes=current.expected_max_bytes,
        source_dataset_ids=current.source_dataset_ids,
        checkpoint_reason=reason,
    )
    _write_checkpoint(checkpoint_path, next_checkpoint)
    return next_checkpoint


def _ensure_capacity(workspace: Path, profile: LowDiskProfile, required_bytes: int) -> None:
    status = inspect_workspace(workspace, profile)
    if not status["workspace_within_limit"]:
        raise WorkspaceError(f"workspace exceeds its {profile.workspace_hard_limit_gb} GiB limit")
    if not status["host_above_free_floor"]:
        raise WorkspaceError(f"host free space is below the {profile.stop_if_free_below_gb} GiB floor")
    if int(status["workspace_bytes"]) + required_bytes > int(status["workspace_limit_bytes"]):
        raise WorkspaceError(
            f"starting this partition would exceed the {profile.workspace_hard_limit_gb} GiB workspace limit"
        )
    if int(status["free_bytes"]) - required_bytes < int(status["free_floor_bytes"]):
        raise WorkspaceError(
            f"starting this partition would cross the {profile.stop_if_free_below_gb} GiB host free-space floor"
        )


def _checkpoint_path(workspace: Path, partition_id: str) -> Path:
    return workspace.resolve() / "checkpoints" / f"{partition_id}.json"


def _write_checkpoint(path: Path, checkpoint: PartitionCheckpoint) -> None:
    temporary = path.with_suffix(".json.tmp")
    temporary.write_text(
        json.dumps(checkpoint.to_json(), ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    temporary.replace(path)
