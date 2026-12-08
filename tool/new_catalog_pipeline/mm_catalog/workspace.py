"""Low-disk workspace controls for the V3 catalog builder.

The controls here intentionally fail closed.  They do not acquire data and
they never delete a path merely to recover space.
"""

from __future__ import annotations

from dataclasses import dataclass
import json
from pathlib import Path
import shutil
from typing import Any


GIB = 1024**3
STATE_FILE = ".memory-map-catalog-workspace.json"
LAYOUT = (
    "checkpoints",
    "manifests",
    "raw",
    "staging",
    "outputs",
    "reports",
    "registry",
    "review",
)


class WorkspaceError(RuntimeError):
    """Raised when a workspace cannot safely be used."""


@dataclass(frozen=True)
class LowDiskProfile:
    workspace_hard_limit_gb: int
    stop_if_free_below_gb: int
    single_partition_target_gb: int
    duckdb_temp_max_gb: int
    outputs_and_reports_reserve_gb: int
    max_concurrent_partitions: int

    @classmethod
    def from_json(cls, value: dict[str, Any]) -> "LowDiskProfile":
        workspace = value.get("workspace")
        processing = value.get("processing")
        if not isinstance(workspace, dict) or not isinstance(processing, dict):
            raise WorkspaceError("profile must contain workspace and processing objects")
        profile = cls(
            workspace_hard_limit_gb=_positive_int(workspace, "hard_limit_gb"),
            stop_if_free_below_gb=_positive_int(workspace, "stop_if_free_below_gb"),
            single_partition_target_gb=_positive_int(workspace, "single_partition_target_gb"),
            duckdb_temp_max_gb=_positive_int(workspace, "duckdb_temp_max_gb"),
            outputs_and_reports_reserve_gb=_positive_int(workspace, "outputs_and_reports_reserve_gb"),
            max_concurrent_partitions=_positive_int(processing, "max_concurrent_partitions"),
        )
        if profile.workspace_hard_limit_gb != 10:
            raise WorkspaceError("V3 requires a 10 GB active workspace hard limit")
        if profile.stop_if_free_below_gb != 1:
            raise WorkspaceError("the approved pilot profile requires a 1 GB host free-space safety stop")
        if profile.max_concurrent_partitions != 1:
            raise WorkspaceError("V3 low-disk mode permits exactly one active partition")
        if profile.single_partition_target_gb > profile.workspace_hard_limit_gb:
            raise WorkspaceError("partition target cannot exceed the workspace limit")
        return profile


def load_profile(profile_path: Path) -> LowDiskProfile:
    try:
        data = json.loads(profile_path.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise WorkspaceError(f"profile does not exist: {profile_path}") from exc
    except json.JSONDecodeError as exc:
        raise WorkspaceError(f"invalid JSON profile: {profile_path}: {exc.msg}") from exc
    if not isinstance(data, dict):
        raise WorkspaceError("profile root must be an object")
    return LowDiskProfile.from_json(data)


def inspect_workspace(workspace: Path, profile: LowDiskProfile) -> dict[str, int | bool | str]:
    workspace = workspace.resolve()
    parent = workspace if workspace.exists() else workspace.parent.resolve()
    usage = shutil.disk_usage(parent)
    workspace_bytes = _tree_size(workspace) if workspace.exists() else 0
    free_floor = profile.stop_if_free_below_gb * GIB
    hard_limit = profile.workspace_hard_limit_gb * GIB
    return {
        "workspace": str(workspace),
        "workspace_bytes": workspace_bytes,
        "workspace_limit_bytes": hard_limit,
        "free_bytes": usage.free,
        "free_floor_bytes": free_floor,
        "workspace_within_limit": workspace_bytes <= hard_limit,
        "host_above_free_floor": usage.free >= free_floor,
        "safe_to_start_partition": workspace_bytes <= hard_limit
        and usage.free >= free_floor,
    }


def initialize_workspace(workspace: Path, profile: LowDiskProfile, pilot: dict[str, Any]) -> Path:
    workspace = workspace.resolve()
    _reject_unsafe_workspace(workspace)
    status = inspect_workspace(workspace, profile)
    if not status["safe_to_start_partition"]:
        raise WorkspaceError(
            "workspace is not safe to initialize: "
            f"used={status['workspace_bytes']} free={status['free_bytes']}"
        )

    state_file = workspace / STATE_FILE
    if workspace.exists() and any(workspace.iterdir()) and not state_file.exists():
        raise WorkspaceError(
            "refusing to initialize a non-empty directory without a Memory Map state file"
        )
    workspace.mkdir(parents=True, exist_ok=True)
    for relative in LAYOUT:
        (workspace / relative).mkdir(exist_ok=True)

    state = {
        "format": "memory-map-catalog-workspace-v1",
        "profile": {
            "workspace_hard_limit_gb": profile.workspace_hard_limit_gb,
            "stop_if_free_below_gb": profile.stop_if_free_below_gb,
            "single_partition_target_gb": profile.single_partition_target_gb,
            "duckdb_temp_max_gb": profile.duckdb_temp_max_gb,
            "outputs_and_reports_reserve_gb": profile.outputs_and_reports_reserve_gb,
            "max_concurrent_partitions": profile.max_concurrent_partitions,
        },
        "pilot_id": pilot["pilot_id"],
        "network_acquisition_started": False,
        "canonical_id_allocation_started": False,
    }
    _atomic_write_json(state_file, state)
    _atomic_write_json(workspace / "manifests" / "pilot_scope.json", pilot)
    return state_file


def record_network_acquisition_started(workspace: Path) -> None:
    """Persist the irreversible boundary before making an upstream request."""
    state_path = workspace.resolve() / STATE_FILE
    try:
        state = json.loads(state_path.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise WorkspaceError("workspace is not initialized") from exc
    if not isinstance(state, dict) or state.get("format") != "memory-map-catalog-workspace-v1":
        raise WorkspaceError("workspace state file is invalid")
    if not state.get("network_acquisition_started"):
        state["network_acquisition_started"] = True
        _atomic_write_json(state_path, state)


def load_pilot(pilot_path: Path) -> dict[str, Any]:
    try:
        pilot = json.loads(pilot_path.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise WorkspaceError(f"pilot file does not exist: {pilot_path}") from exc
    except json.JSONDecodeError as exc:
        raise WorkspaceError(f"invalid pilot JSON: {pilot_path}: {exc.msg}") from exc
    if not isinstance(pilot, dict) or pilot.get("pilot_id") != "tr-plus-9-v1":
        raise WorkspaceError("pilot must use the tr-plus-9-v1 scope contract")
    challenges = pilot.get("challenge_destinations")
    if not isinstance(challenges, list) or len(challenges) != 9:
        raise WorkspaceError("pilot must contain exactly nine challenge destinations")
    if any(not isinstance(item, dict) or not item.get("candidate_key") for item in challenges):
        raise WorkspaceError("each pilot challenge destination requires candidate_key")
    return pilot


def _positive_int(mapping: dict[str, Any], key: str) -> int:
    value = mapping.get(key)
    if not isinstance(value, int) or value <= 0:
        raise WorkspaceError(f"{key} must be a positive integer")
    return value


def _reject_unsafe_workspace(workspace: Path) -> None:
    if workspace == Path("/") or workspace == Path.cwd().resolve():
        raise WorkspaceError("workspace must be an explicit directory outside the repository")
    if workspace == workspace.parent:
        raise WorkspaceError("workspace cannot be a filesystem root")


def _tree_size(path: Path) -> int:
    if not path.exists():
        return 0
    total = 0
    for entry in path.rglob("*"):
        if entry.is_file() and not entry.is_symlink():
            total += entry.stat().st_size
    return total


def _atomic_write_json(path: Path, value: dict[str, Any]) -> None:
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(
        json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    temporary.replace(path)
