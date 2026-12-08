#!/usr/bin/env python3
"""Create the compact Atlas polygon asset from Natural Earth map units."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

# The 1:110m source omits these two islands. Keep the small 1:50m geometry
# so the Atlas can still highlight them.
DETAILED_UNITS = {"BMU", "MLT"}


def country_code(properties: dict) -> str:
    if properties["ADM0_A3"] == "KOS":
        return "CS-KM"  # Preserve the Kosovo identifier understood by the Atlas.
    return next(
        properties[field]
        for field in ("ISO_A3", "ISO_A3_EH", "GU_A3", "ADM0_A3")
        if properties[field] != "-99"
    )


def country_shapes(source: dict, detailed: dict) -> list[dict]:
    features: dict[str, list[dict]] = {}
    for feature in source["features"]:
        code = country_code(feature["properties"])
        features.setdefault(code, []).append(feature)

    for feature in detailed["features"]:
        code = country_code(feature["properties"])
        if code in DETAILED_UNITS:
            features.setdefault(code, [feature])
    if not DETAILED_UNITS.issubset(features):
        raise ValueError("the detailed data must contain Bermuda and Malta")

    result = []
    for code, units in sorted(features.items()):
        properties = units[0]["properties"]
        if len(units) == 1:
            name = properties["NAME"]
            geometry = units[0]["geometry"]
        else:
            # The map-units table splits some countries into multiple units.
            # Keep each component so a single ISO ID highlights the whole area.
            name = properties["ADMIN"]
            coordinates = []
            for unit in units:
                shape = unit["geometry"]
                if shape["type"] == "Polygon":
                    coordinates.append(shape["coordinates"])
                elif shape["type"] == "MultiPolygon":
                    coordinates.extend(shape["coordinates"])
                else:
                    raise ValueError(f"unexpected map geometry: {shape['type']}")
            geometry = {"type": "MultiPolygon", "coordinates": coordinates}
        result.append({
            "type": "Feature",
            "id": code,
            "properties": {"name": name},
            "geometry": geometry,
        })
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("map_units", type=Path, help="Natural Earth 1:110m map units")
    parser.add_argument("detailed_map_units", type=Path, help="Natural Earth 1:50m map units")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    document = {
        "type": "FeatureCollection",
        "features": country_shapes(
            json.loads(args.map_units.read_text(encoding="utf-8")),
            json.loads(args.detailed_map_units.read_text(encoding="utf-8")),
        ),
    }
    args.output.write_text(
        json.dumps(document, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
