#!/usr/bin/env python3
"""Validate a finalized VNext geography catalog before release staging."""

from __future__ import annotations

import argparse
import hashlib
import json
import sqlite3
from pathlib import Path

LOCALES = ("en", "de", "es", "fr", "it", "ja", "ko", "pt", "ru", "tr", "zh")
CATALOG_ID_FIELDS = ("catalog_revision", "build_id", "core_revision")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def validate_manifest(path: Path, expected_files: tuple[str, ...]) -> dict:
    if not path.is_file():
        raise RuntimeError(f"missing manifest: {path}")
    manifest = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(manifest, dict) or manifest.get("package_contract_version") != 3:
        raise RuntimeError(f"unsupported package contract: {path}")
    for key in CATALOG_ID_FIELDS:
        if not isinstance(manifest.get(key), str) or not manifest[key].strip():
            raise RuntimeError(f"missing catalog identity field {key}: {path}")
    declared = manifest.get("files")
    if not isinstance(declared, dict) or set(declared) != set(expected_files):
        raise RuntimeError(f"unexpected manifest files: {path}")
    for name in expected_files:
        artifact = path.parent / name
        if not artifact.is_file():
            raise RuntimeError(f"missing artifact: {artifact}")
        metadata = declared[name]
        if (
            not isinstance(metadata, dict)
            or artifact.stat().st_size != metadata.get("bytes")
            or sha256(artifact) != metadata.get("sha256")
        ):
            raise RuntimeError(f"artifact hash/size mismatch: {artifact}")
    return manifest


def validate_database(path: Path, manifest: dict, *, locale: str | None = None) -> None:
    db = sqlite3.connect(path.resolve().as_uri() + "?mode=ro", uri=True)
    try:
        if db.execute("PRAGMA quick_check").fetchone()[0] != "ok":
            raise RuntimeError(f"SQLite quick_check failed: {path}")
        if db.execute("PRAGMA foreign_key_check").fetchone() is not None:
            raise RuntimeError(f"SQLite foreign-key check failed: {path}")
        if db.execute("PRAGMA user_version").fetchone()[0] != 3:
            raise RuntimeError(f"SQLite schema version mismatch: {path}")
        if locale is None:
            metadata = dict(db.execute("SELECT key,value FROM geo_meta"))
            required_tables = {
                "countries", "destinations", "pois",
                "entity_wikidata_ids", "poi_destination_memberships",
            }
        else:
            metadata = dict(db.execute("SELECT key,value FROM locale_meta"))
            if metadata.get("locale") != locale:
                raise RuntimeError(f"SQLite locale mismatch ({locale}): {path}")
            required_tables = {
                "country_names", "destination_names", "poi_names",
                "country_wikipedia_pages", "destination_wikipedia_pages",
            }
        for key in CATALOG_ID_FIELDS:
            if metadata.get(key) != manifest[key]:
                raise RuntimeError(f"SQLite catalog identity mismatch ({key}): {path}")
        tables = {
            name for name, in db.execute("SELECT name FROM sqlite_master WHERE type='table'")
        }
        missing = sorted(required_tables - tables)
        if missing:
            raise RuntimeError(f"missing runtime tables in {path}: {', '.join(missing)}")
    finally:
        db.close()


def validate_catalog(root: Path) -> dict:
    seed = validate_manifest(root / "geo_seed_manifest.json", ("geo_core.db", "geo_locale_en.db"))
    validate_database(root / "geo_core.db", seed)
    validate_database(root / "geo_locale_en.db", seed, locale="en")
    for locale in LOCALES:
        if locale == "en":
            continue
        name = f"geo_locale_{locale}.db"
        manifest = validate_manifest(root / f"geo_locale_{locale}_manifest.json", (name,))
        for key in CATALOG_ID_FIELDS:
            if manifest.get(key) != seed.get(key):
                raise RuntimeError(f"locale metadata mismatch ({locale}, {key})")
        if manifest.get("locale") != locale:
            raise RuntimeError(f"locale identity mismatch: {locale}")
        validate_database(root / name, manifest, locale=locale)
    return seed


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("catalog_dir", type=Path)
    args = parser.parse_args()
    root = args.catalog_dir.resolve()
    seed = validate_catalog(root)
    print(json.dumps({"status": "PASS", "catalog_dir": str(root), "catalog_revision": seed["catalog_revision"], "locales": list(LOCALES)}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
