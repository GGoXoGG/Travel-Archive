#!/usr/bin/env python3
"""Validate Android asset-pack manifests and their iOS catalog mirror."""

from __future__ import annotations

import json
from pathlib import Path

from prepare_vnext_release_catalog import (
    LOCALES,
    sha256,
    validate_database,
    validate_manifest,
)


ROOT = Path(__file__).resolve().parents[1]


def verify_unique_asset_paths(pack_dirs: list[Path]) -> None:
    owners: dict[Path, Path] = {}
    for pack_dir in pack_dirs:
        for asset in pack_dir.rglob("*"):
            if not asset.is_file():
                continue
            relative_path = asset.relative_to(pack_dir)
            previous = owners.get(relative_path)
            if previous is not None:
                raise RuntimeError(
                    f"duplicate asset-pack path {relative_path}: {previous} and {asset}"
                )
            owners[relative_path] = asset


def main() -> int:
    seed_dir = ROOT / "android" / "geo_seed" / "src" / "main" / "assets"
    locale_dirs = [
        ROOT / "android" / f"geo_locale_{locale}" / "src" / "main" / "assets"
        for locale in LOCALES
        if locale != "en"
    ]
    verify_unique_asset_paths([seed_dir, *locale_dirs])
    seed = validate_manifest(
        seed_dir / "geo_seed_manifest.json",
        ("geo_core.db", "geo_locale_en.db"),
    )
    canonical_files = {
        "geo_core.db": seed_dir / "geo_core.db",
        "geo_locale_en.db": seed_dir / "geo_locale_en.db",
        "geo_seed_manifest.json": seed_dir / "geo_seed_manifest.json",
    }
    validate_database(canonical_files["geo_core.db"], seed)
    validate_database(canonical_files["geo_locale_en.db"], seed, locale="en")

    for locale in LOCALES:
        if locale == "en":
            continue
        locale_dir = (
            ROOT
            / "android"
            / f"geo_locale_{locale}"
            / "src"
            / "main"
            / "assets"
        )
        database_name = f"geo_locale_{locale}.db"
        manifest_name = f"geo_locale_{locale}_manifest.json"
        manifest = validate_manifest(
            locale_dir / manifest_name,
            (database_name,),
        )
        for key in ("catalog_revision", "build_id", "core_revision"):
            if manifest.get(key) != seed.get(key):
                raise RuntimeError(
                    f"Android locale metadata mismatch ({locale}, {key})"
                )
        if manifest.get("locale") != locale:
            raise RuntimeError(f"Android locale identity mismatch: {locale}")
        canonical_files[database_name] = locale_dir / database_name
        canonical_files[manifest_name] = locale_dir / manifest_name
        validate_database(canonical_files[database_name], manifest, locale=locale)

    ios_dir = ROOT / "ios" / "Runner" / "GeoVNext"
    for name, canonical in sorted(canonical_files.items()):
        mirrored = ios_dir / name
        if not mirrored.is_file():
            raise RuntimeError(f"missing iOS catalog mirror: {mirrored}")
        if mirrored.stat().st_size != canonical.stat().st_size:
            raise RuntimeError(f"iOS catalog size mismatch: {name}")
        if sha256(mirrored) != sha256(canonical):
            raise RuntimeError(f"iOS catalog hash mismatch: {name}")

    print(
        json.dumps(
            {
                "status": "PASS",
                "catalog_revision": seed["catalog_revision"],
                "build_id": seed["build_id"],
                "locales": list(LOCALES),
                "android_files": len(canonical_files),
                "ios_mirror": "PASS",
            },
            indent=2,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
