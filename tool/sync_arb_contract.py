#!/usr/bin/env python3
"""Normalize every locale ARB to the English message and metadata contract.

Localized message values are preserved. Message order and metadata are sourced
from app_en.arb so stale keys cannot survive and placeholder schemas cannot
silently drift between locales.
"""

from __future__ import annotations

import json
import copy
from collections import OrderedDict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
L10N = ROOT / "lib" / "l10n"
LOCALES = ("de", "en", "es", "fr", "it", "ja", "ko", "pt", "ru", "tr", "zh")
OBSOLETE_MESSAGES = {"poiStatusUpdated"}


def load(path: Path) -> OrderedDict[str, object]:
    with path.open(encoding="utf-8") as handle:
        return json.load(handle, object_pairs_hook=OrderedDict)


def main() -> None:
    source = load(L10N / "app_en.arb")
    for key in OBSOLETE_MESSAGES:
        source.pop(key, None)
        source.pop(f"@{key}", None)
    message_keys = [key for key in source if not key.startswith("@")]

    for key in message_keys:
        if key == "@@locale":
            continue
        metadata_key = f"@{key}"
        metadata = source.setdefault(
            metadata_key,
            {"description": f"Memory Map UI message: {key}."},
        )
        if not str(metadata.get("description") or "").strip():
            metadata["description"] = f"Memory Map UI message: {key}."
        for name, field in (metadata.get("placeholders") or {}).items():
            field.setdefault("type", "Object")
            field.setdefault("description", f"Value for {key}.{name}.")
            field.setdefault(
                "example",
                "1" if field["type"] in {"int", "double", "num"} else "Example",
            )

    for locale in LOCALES:
        path = L10N / f"app_{locale}.arb"
        current = load(path)
        normalized: OrderedDict[str, object] = OrderedDict()
        normalized["@@locale"] = locale

        for key in message_keys:
            if key == "@@locale":
                continue
            if key not in current:
                raise SystemExit(f"{locale}: missing localized message {key}")
            normalized[key] = current[key]
            metadata_key = f"@{key}"
            if metadata_key in source:
                normalized[metadata_key] = copy.deepcopy(source[metadata_key])

        path.write_text(
            json.dumps(normalized, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )


if __name__ == "__main__":
    main()
