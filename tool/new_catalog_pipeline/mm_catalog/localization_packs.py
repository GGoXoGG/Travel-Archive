"""Materialize only source-backed locale labels; never machine-translate names."""
from __future__ import annotations

import json
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

from .editorial_selection import LOCALES
from .wikidata_editorial_discovery import EditorialDiscoveryError


def materialize_locale_packs(selection_path: Path, output_path: Path) -> Path:
    if output_path.exists():
        raise EditorialDiscoveryError(f"refusing to overwrite locale-pack output: {output_path}")
    selection = json.loads(selection_path.read_text(encoding="utf-8"))
    if selection.get("format") != "memory-map-editorial-final-selection-v1":
        raise EditorialDiscoveryError("locale packs require a final editorial selection")
    rows: list[dict] = []
    exact_counts: Counter[str] = Counter()
    fallback_counts: Counter[str] = Counter()
    for candidate in selection["selected"]:
        source_labels = candidate["localized_labels"]
        if not source_labels.get("tr") and not source_labels.get("en"):
            raise EditorialDiscoveryError(f"no trusted fallback label for {candidate['wikidata_qid']}")
        labels: dict[str, dict] = {}
        for locale in LOCALES:
            if source_labels.get(locale):
                labels[locale] = {"value": source_labels[locale], "source_locale": locale, "state": "source_backed_exact"}
                exact_counts[locale] += 1
            else:
                fallback_locale = "tr" if source_labels.get("tr") else "en"
                labels[locale] = {"value": source_labels[fallback_locale], "source_locale": fallback_locale, "state": "trusted_fallback_no_machine_translation"}
                fallback_counts[locale] += 1
        rows.append({"wikidata_qid": candidate["wikidata_qid"], "labels": labels})
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps({
        "format": "memory-map-poi-locale-packs-v1",
        "destination_id": selection["destination_id"],
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "locale_order": list(LOCALES),
        "policy": "source-backed labels only; direct source labels win; trusted Turkish local label then English fallback; no machine translation",
        "exact_label_counts": dict(exact_counts),
        "fallback_label_counts": dict(fallback_counts),
        "rows": rows,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
