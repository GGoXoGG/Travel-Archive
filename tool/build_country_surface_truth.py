from __future__ import annotations

import csv
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ADMIN1_LABELS_PATH = ROOT / "assets" / "country_admin1_labels.tsv"
OUTPUT_PATH = ROOT / "tool" / "data" / "country_surface_truth.tsv"


def _display_name(official_name: str) -> str:
    trimmed = official_name.strip()
    if trimmed.lower().endswith(" province"):
        return trimmed[: -len(" Province")].strip()
    return trimmed


def load_tr_admin1_rows() -> list[tuple[str, str, str, str, str, str]]:
    rows: list[tuple[str, str, str, str, str, str]] = []
    with ADMIN1_LABELS_PATH.open("r", encoding="utf-8", newline="") as handle:
        reader = csv.DictReader(handle, delimiter="\t")
        for row in reader:
            if row["country_code"].strip().upper() != "TR":
                continue
            rows.append(
                (
                    "TR",
                    _display_name(row["official_name"]),
                    "region",
                    "show",
                    "official_admin1",
                    f"admin1_code={row['admin1_code'].strip()}",
                )
            )
    rows.sort(key=lambda row: row[1])
    return rows


def manual_rows() -> list[tuple[str, str, str, str, str, str]]:
    return [
        ("TR", "Antakya", "city", "hide", "manual", "capital city must not replace Hatay region"),
        ("TR", "\u0130zmit", "city", "hide", "manual", "capital city must not replace Kocaeli region"),
        ("TR", "Izmit", "city", "hide", "manual", "ascii hide variant for Kocaeli region leak"),
        ("TR", "Adapazar\u0131", "city", "hide", "manual", "capital city must not replace Sakarya region"),
        ("TR", "Adapazari", "city", "hide", "manual", "ascii hide variant for Sakarya region leak"),
        ("US", "New York City", "city", "show", "manual", "major destination city"),
        ("US", "Los Angeles", "city", "show", "manual", "major destination city"),
        ("US", "Chicago", "city", "show", "manual", "major destination city"),
        ("US", "San Francisco", "city", "show", "manual", "major destination city"),
        ("US", "Miami", "city", "show", "manual", "major destination city"),
        ("US", "Seattle", "city", "show", "manual", "major destination city"),
        ("US", "Brooklyn", "city", "hide", "manual", "borough must not leak into country surface"),
        ("US", "Queens", "city", "hide", "manual", "borough must not leak into country surface"),
        ("US", "Manhattan", "city", "hide", "manual", "borough must not leak into country surface"),
        ("US", "The Bronx", "city", "hide", "manual", "borough must not leak into country surface"),
        ("CA", "Toronto", "city", "show", "manual", "major destination city"),
        ("CA", "Vancouver", "city", "show", "manual", "major destination city"),
        ("CA", "Montreal", "city", "show", "manual", "major destination city"),
        ("CA", "Quebec City", "city", "show", "manual", "major destination city"),
        ("CA", "Ottawa", "city", "show", "manual", "major destination city"),
        ("CA", "Calgary", "city", "show", "manual", "major destination city"),
        ("FR", "Paris", "city", "show", "manual", "major destination city"),
        ("FR", "Marseille", "city", "show", "manual", "major destination city"),
        ("FR", "Lyon", "city", "show", "manual", "major destination city"),
        ("FR", "Nice", "city", "show", "manual", "major destination city"),
        ("FR", "Bordeaux", "city", "show", "manual", "major destination city"),
        ("FR", "Toulouse", "city", "show", "manual", "major destination city"),
        ("ES", "Madrid", "city", "show", "manual", "major destination city"),
        ("ES", "Barcelona", "city", "show", "manual", "major destination city"),
        ("ES", "Seville", "city", "show", "manual", "major destination city"),
        ("ES", "Valencia", "city", "show", "manual", "major destination city"),
        ("ES", "Granada", "city", "show", "manual", "major destination city"),
        ("ES", "M\u00e1laga", "city", "show", "manual", "major destination city"),
        ("ES", "Mallorca", "city", "hide", "manual", "island label should not appear as city"),
        ("DE", "Berlin", "city", "show", "manual", "major destination city"),
        ("DE", "Hamburg", "city", "show", "manual", "major destination city"),
        ("DE", "Munich", "city", "show", "manual", "major destination city"),
        ("DE", "Cologne", "city", "show", "manual", "major destination city"),
        ("DE", "Frankfurt", "city", "show", "manual", "major destination city"),
        ("DE", "Stuttgart", "city", "show", "manual", "major destination city"),
        ("GB", "London", "city", "show", "manual", "major destination city"),
        ("GB", "Manchester", "city", "show", "manual", "major destination city"),
        ("GB", "Edinburgh", "city", "show", "manual", "major destination city"),
        ("GB", "Glasgow", "city", "show", "manual", "major destination city"),
        ("GB", "Liverpool", "city", "show", "manual", "major destination city"),
        ("GB", "Brent", "city", "hide", "manual", "borough must not leak into country surface"),
        ("GB", "Islington", "city", "hide", "manual", "borough must not leak into country surface"),
        ("PL", "Warsaw", "city", "show", "manual", "major destination city"),
        ("PL", "Krak\u00f3w", "city", "show", "manual", "major destination city"),
        ("PL", "Wroc\u0142aw", "city", "show", "manual", "major destination city"),
        ("PL", "Gda\u0144sk", "city", "show", "manual", "major destination city"),
        ("PL", "Pozna\u0144", "city", "show", "manual", "major destination city"),
        ("RU", "Moscow", "city", "show", "manual", "major destination city"),
        ("RU", "Saint Petersburg", "city", "show", "manual", "major destination city"),
        ("RU", "Kazan", "city", "show", "manual", "major destination city"),
        ("RU", "Sochi", "city", "show", "manual", "major destination city"),
        ("RU", "Kaliningrad", "city", "show", "manual", "major destination city"),
        ("CN", "Beijing", "city", "show", "manual", "major destination city"),
        ("CN", "Shanghai", "city", "show", "manual", "major destination city"),
        ("CN", "Shenzhen", "city", "show", "manual", "major destination city"),
        ("CN", "Guangzhou", "city", "show", "manual", "major destination city"),
        ("CN", "Chengdu", "city", "show", "manual", "major destination city"),
        ("CN", "Xi'an", "city", "show", "manual", "major destination city"),
    ]


def main() -> int:
    rows = [*manual_rows(), *load_tr_admin1_rows()]
    rows.sort(key=lambda row: (row[0], row[2], row[1]))

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT_PATH.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, delimiter="\t", lineterminator="\n")
        writer.writerow(
            ["country_code", "label", "kind", "expected_action", "basis", "notes"]
        )
        writer.writerows(rows)

    print(f"Wrote {len(rows)} truth rows to {OUTPUT_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
