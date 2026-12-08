#!/usr/bin/env python3
from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BANNED_NAMES = {
    "local.properties",
    "key.properties",
    ".env",
}
BANNED_SUFFIXES = {
    ".jks",
    ".keystore",
    ".p12",
    ".pfx",
    ".db-wal",
    ".db-shm",
}
BANNED_DIRS = {".git", ".dart_tool", "build", ".gradle"}


def candidate_paths() -> list[Path]:
    """Inspect the delivery surface, not ignored developer-local files."""
    if (ROOT / ".git").exists():
        result = subprocess.run(
            ["git", "-C", str(ROOT), "ls-files", "-z"],
            check=True,
            capture_output=True,
        )
        return [
            ROOT / raw.decode("utf-8")
            for raw in result.stdout.split(b"\0")
            if raw
        ]

    paths: list[Path] = []
    for current, dirs, files in os.walk(ROOT):
        dirs[:] = [directory for directory in dirs if directory not in BANNED_DIRS]
        paths.extend(Path(current) / name for name in files)
    return paths


problems: list[str] = []
for path in candidate_paths():
    # A tracked file deleted in the current release candidate remains in the
    # index until the deletion is committed. Treat the working tree as the
    # delivery surface so the gate can verify that staged cleanup itself.
    if not path.exists():
        continue
    name = path.name
    rel = path.relative_to(ROOT).as_posix()
    if name in BANNED_NAMES or any(name.endswith(suffix) for suffix in BANNED_SUFFIXES):
        if rel == "android/key.properties.example":
            continue
        problems.append(rel)

if problems:
    print("Source package contains machine-local or volatile files:", file=sys.stderr)
    for problem in sorted(problems):
        print(f" - {problem}", file=sys.stderr)
    raise SystemExit(1)
print("Source package hygiene gate passed.")
