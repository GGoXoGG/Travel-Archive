#!/usr/bin/env python3
"""Stage a verified geography catalog for both Android and iOS."""

from __future__ import annotations

import argparse
import os
import shutil
import sqlite3
import tempfile
from pathlib import Path

from prepare_vnext_release_catalog import LOCALES, sha256, validate_catalog

ROOT = Path(__file__).resolve().parents[1]
SEED_FILES = ("geo_core.db", "geo_locale_en.db")
SEED_MANIFEST = "geo_seed_manifest.json"


def staging_paths(source: Path) -> dict[Path, Path]:
    android = ROOT / "android"
    ios = ROOT / "ios" / "Runner" / "GeoVNext"
    seed = android / "geo_seed" / "src" / "main" / "assets"
    destinations = {source / name: seed / name for name in (*SEED_FILES, SEED_MANIFEST)}
    for locale in LOCALES:
        if locale == "en":
            continue
        pack = android / f"geo_locale_{locale}" / "src" / "main" / "assets"
        for name in (f"geo_locale_{locale}.db", f"geo_locale_{locale}_manifest.json"):
            destinations[source / name] = pack / name

    return {
        **{ios / path.name: path for path in destinations},
        **{destination: path for path, destination in destinations.items()},
    }


def copy_atomically(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as temporary:
        staging = Path(temporary.name)
    try:
        shutil.copy2(source, staging)
        os.replace(staging, destination)
    finally:
        staging.unlink(missing_ok=True)


def stage(source: Path, *, replace: bool) -> None:
    manifest = validate_catalog(source)
    placements = staging_paths(source)
    updates = {
        destination: item
        for destination, item in placements.items()
        if not destination.is_file() or sha256(destination) != sha256(item)
    }
    conflicts = [destination for destination in updates if destination.exists()]
    if conflicts and not replace:
        raise RuntimeError("a different catalog is already staged. Use --replace to switch catalogs.")

    # Stage data before publishing its replacement manifests. An interrupted
    # copy can be repaired by running the same command with --replace.
    for destination, item in sorted(updates.items(), key=lambda pair: pair[0].suffix == ".json"):
        copy_atomically(item, destination)
    print(f"Staged {manifest['catalog_revision']} for Android and iOS ({len(LOCALES)} locales).")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--catalog", required=True, type=Path, help="stage a complete local catalog directory")
    parser.add_argument("--replace", action="store_true", help="replace an existing different catalog")
    args = parser.parse_args()
    try:
        stage(args.catalog.resolve(), replace=args.replace)
    except (OSError, RuntimeError, ValueError, sqlite3.Error) as error:
        parser.exit(1, f"Catalog staging failed: {error}\n")


if __name__ == "__main__":
    main()
