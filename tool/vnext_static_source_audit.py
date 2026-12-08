#!/usr/bin/env python3
"""Static source guardrails for the VNext runtime cutover.

This is deliberately host-only and does not claim Dart/Flutter compilation. It
checks architecture contracts that are easy to regress by text/source edits.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / "lib"


def dart_sources() -> list[Path]:
    return sorted(LIB.rglob("*.dart"))


def strip_comments_and_strings(text: str, *, keep_strings: bool = False) -> tuple[str, str]:
    out: list[str] = []
    i = 0
    state = "code"
    quote = ""
    triple = False
    while i < len(text):
        c = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if state == "code":
            if c == "/" and nxt == "/":
                state = "line"
                out.extend("  ")
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "block"
                out.extend("  ")
                i += 2
                continue
            if c in "'\"":
                quote = c
                triple = text[i : i + 3] == c * 3
                state = "string"
                width = 3 if triple else 1
                out.extend(text[i:i + width] if keep_strings else " " * width)
                i += width
                continue
            out.append(c)
            i += 1
            continue
        if state == "line":
            if c == "\n":
                state = "code"
                out.append("\n")
            else:
                out.append(" ")
            i += 1
            continue
        if state == "block":
            if c == "*" and nxt == "/":
                state = "code"
                out.extend("  ")
                i += 2
            else:
                out.append("\n" if c == "\n" else " ")
                i += 1
            continue
        if c == "\\":
            out.extend(text[i:i + 2] if keep_strings else ("  " if i + 1 < len(text) else " "))
            i += 2
            continue
        if triple and text[i : i + 3] == quote * 3:
            out.extend(quote * 3 if keep_strings else "   ")
            i += 3
            state = "code"
            continue
        if not triple and c == quote:
            out.append(c if keep_strings else " ")
            i += 1
            state = "code"
            continue
        out.append(c if keep_strings else ("\n" if c == "\n" else " "))
        i += 1
    return "".join(out), state


def assert_balanced_dart() -> None:
    pairs = {")": "(", "]": "[", "}": "{"}
    for path in dart_sources():
        clean, state = strip_comments_and_strings(path.read_text(encoding="utf-8", errors="ignore"))
        stack: list[tuple[str, int]] = []
        line = 1
        for ch in clean:
            if ch == "\n":
                line += 1
                continue
            if ch in "([{":
                stack.append((ch, line))
            elif ch in ")]}":
                assert stack and stack[-1][0] == pairs[ch], f"{path}:{line}: delimiter mismatch"
                stack.pop()
        assert state in {"code", "line"}, f"{path}: unterminated {state}"
        assert not stack, f"{path}:{stack[-1][1]}: unclosed {stack[-1][0]}"


def source(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def assert_no_legacy_runtime(text: str) -> None:
    code, _ = strip_comments_and_strings(text, keep_strings=True)
    for token in (".take(20)", "maxInitialCities", "RefDbService", "ref_places", "ref_pois"):
        assert token not in code, f"legacy runtime token: {token}"
    # Provider metadata/compatibility IDs remain valid historical values.
    assert "OpenTripMap" not in code and "GeoNames" not in code, "legacy provider runtime symbol"
    assert re.search(r"opentripmap\.(?:com|io)|geonames\.org", code, re.IGNORECASE) is None, "legacy provider endpoint"


def main() -> None:
    live_runtime_sources = [
        path for path in dart_sources()
        if path.relative_to(ROOT).as_posix() not in {
            "lib/core/database/app_database.g.dart",
            "lib/core/database/tables/tables.dart",
        }
    ]
    # Each Dart file is a separate lexical unit; do not carry comment/string
    # state from one file into another.
    for path in live_runtime_sources:
        assert_no_legacy_runtime(path.read_text(encoding="utf-8", errors="ignore"))

    nearby = source("lib/features/nearby/application/nearby_discovery_provider.dart")
    models = source("lib/core/geography/vnext/geo_models.dart")
    repository = source("lib/core/geography/vnext/geo_entity_repository.dart")
    assert "maxRadiusMeters = 3000.0" in models
    assert "GeoNearbyContract.maxRadiusMeters" in nearby
    assert "GeoNearbyContract.maxRadiusMeters" in repository

    status = source("lib/core/services/status_propagation_service.dart")
    assert "required String countryStableId" in status
    assert "required String countryIso2" in status
    assert re.search(r"kind:\s*'country',\s*id:\s*countryStableId\b", status)

    search = source("lib/core/geography/vnext/geo_db_worker.dart")
    assert "if (localeSchema != 'en') addPrimaryForSchema('en', 25);" in search
    assert "if (localeSchema != 'en') addAliases('en', 875);" in search
    assert "'match_kind': matchKind" in search
    assert "ORDER BY search_key,entity_id,entity_type" in search

    direct_worker = []
    for path in dart_sources():
        if path.name in {"geo_db_worker.dart", "geo_entity_repository.dart", "geo_package_manager.dart"}:
            continue
        text = path.read_text(encoding="utf-8", errors="ignore")
        if ".worker." in text or "GeoDbWorker" in text:
            direct_worker.append(path.relative_to(ROOT).as_posix())
    assert direct_worker == ["lib/core/services/database_diagnostics_service.dart"], direct_worker

    user_store = source("lib/core/geography/vnext/user_geo_store.dart")
    assert "Future<void> setRelation(" not in user_store

    backup_merge = source("lib/core/services/backup_merge_service.dart")
    assert "excluded.updated_at>=updated_at" in backup_merge
    assert "is_favorite=MAX(is_favorite,excluded.is_favorite)" not in backup_merge
    assert "is_planned=MAX(is_planned,excluded.is_planned)" not in backup_merge

    app_db = source("lib/core/database/app_database.dart")
    generated = source("lib/core/database/app_database.g.dart")
    schema_list = generated[generated.index("List<DatabaseSchemaEntity> get allSchemaEntities") :]
    schema_list = schema_list[: schema_list.index("];", schema_list.index("=> [")) + 2]
    assert "nearbyCache" not in schema_list
    assert "patch5_operation_recovery_state" in app_db

    # Legacy generated ABI may still contain old type declarations until a
    # Flutter-capable checkout regenerates Drift. They must not be live schema.
    assert "class $NearbyCacheTable" in generated

    print(f"VNext static source audit PASS ({len(dart_sources())} runtime Dart files scanned)")


if __name__ == "__main__":
    main()
