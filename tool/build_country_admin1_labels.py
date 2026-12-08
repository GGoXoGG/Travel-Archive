from __future__ import annotations

import csv
import sys
import urllib.request
from pathlib import Path


SOURCE_URL = "https://download.geonames.org/export/dump/admin1CodesASCII.txt"
ROOT = Path(__file__).resolve().parents[1]
OUTPUT_PATH = ROOT / "assets" / "country_admin1_labels.tsv"
_MOJIBAKE_CHARS = ("Ã", "Â", "â", "ý", "þ", "ð", "Ý", "Þ", "Ð", "?")


def fetch_source() -> str:
    with urllib.request.urlopen(SOURCE_URL, timeout=30) as response:
        return response.read().decode("utf-8")


def repair_text(value: str) -> str:
    value = value.strip()
    candidates = [value]
    for source_encoding, target_encoding in (
        ("latin-1", "utf-8"),
        ("latin-1", "cp1254"),
        ("cp1252", "utf-8"),
    ):
        try:
            repaired = value.encode(source_encoding).decode(target_encoding)
        except (UnicodeEncodeError, UnicodeDecodeError):
            continue
        candidates.append(repaired)

    def score(candidate: str) -> tuple[int, int]:
        suspicious = sum(candidate.count(char) for char in _MOJIBAKE_CHARS)
        return (suspicious, len(candidate))

    return min(candidates, key=score)


def normalize_rows(raw: str) -> list[tuple[str, str, str, str, str, str]]:
    rows: list[tuple[str, str, str, str, str, str]] = []
    for line in raw.splitlines():
        line = line.strip()
        if not line:
            continue
        parts = line.split("\t")
        if len(parts) < 4:
          continue
        code = parts[0].strip()
        if "." not in code:
            continue
        country_code, admin1_code = code.split(".", 1)
        official_name = repair_text(parts[1])
        ascii_name = repair_text(parts[2])
        geoname_id = parts[3].strip()
        rows.append(
            (
                country_code.upper(),
                admin1_code,
                official_name,
                ascii_name,
                "geonames_admin1CodesASCII",
                geoname_id,
            )
        )
    rows.sort(key=lambda row: (row[0], row[1]))
    return rows


def write_output(rows: list[tuple[str, str, str, str, str, str]]) -> None:
    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT_PATH.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, delimiter="\t", lineterminator="\n")
        writer.writerow(
            [
                "country_code",
                "admin1_code",
                "official_name",
                "ascii_name",
                "source",
                "admin1_geoname_id",
            ]
        )
        writer.writerows(rows)


def main() -> int:
    raw = fetch_source()
    rows = normalize_rows(raw)
    write_output(rows)
    print(f"Wrote {len(rows)} admin1 label rows to {OUTPUT_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
