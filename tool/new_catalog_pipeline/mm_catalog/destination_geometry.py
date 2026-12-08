"""Staging-only canonical Destination geometry artifacts.

Final release geometry must be rebuilt in the exact V3 OCI image.  This module
creates a hash-pinned evidence artifact, never a published catalog polygon.
"""

from __future__ import annotations

from decimal import Decimal, ROUND_HALF_EVEN
from hashlib import sha256
import json
from pathlib import Path
from typing import Any


class DestinationGeometryError(ValueError):
    """The supplied boundary cannot be made a V3-compatible geometry."""


_QUANTUM = Decimal("0.0000001")


def freeze_geojson_geometry(
    source_geojson: Path, output_directory: Path, *, candidate_key: str, source_descriptor: dict[str, Any]
) -> Path:
    """Write immutable canonical-WKB staging evidence from one GeoJSON feature."""
    try:
        payload = json.loads(source_geojson.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise DestinationGeometryError("source GeoJSON is unreadable") from exc
    geometry = _single_geometry(payload)
    canonical_geojson = _canonical_multipolygon_geojson(geometry)
    try:
        from shapely import from_geojson, to_wkb
    except ModuleNotFoundError as exc:
        raise DestinationGeometryError("Shapely is required for geometry validation") from exc
    shape = from_geojson(json.dumps(canonical_geojson, separators=(",", ":")))
    if shape.is_empty or not shape.is_valid or shape.geom_type != "MultiPolygon":
        raise DestinationGeometryError("canonical geometry is empty, invalid, or not a MultiPolygon")
    wkb = to_wkb(shape, output_dimension=2, byte_order=1, include_srid=False, flavor="extended")
    wkb_hash = sha256(wkb).hexdigest()
    source_bytes = source_geojson.read_bytes()
    vertices = sum(len(ring) for polygon in canonical_geojson["coordinates"] for ring in polygon)
    min_lon, min_lat, max_lon, max_lat = shape.bounds
    target_dir = output_directory.resolve() / "geometry"
    target_dir.mkdir(parents=True, exist_ok=True)
    stem = candidate_key.replace(":", "-") + "-" + wkb_hash
    wkb_path = target_dir / f"{stem}.wkb"
    metadata_path = target_dir / f"{stem}.json"
    metadata = {
        "format": "memory-map-destination-geometry-evidence-v1",
        "candidate_key": candidate_key,
        "status": "staging_evidence_not_published_geometry",
        "encoding": "EPSG:4326 OGC WKB 2D little-endian without embedded SRID",
        "coordinate_quantum_degrees": "0.0000001",
        "rounding": "ROUND_HALF_EVEN",
        "geometry_type": "MultiPolygon",
        "source_geojson_sha256": sha256(source_bytes).hexdigest(),
        "wkb_sha256": wkb_hash,
        "vertex_count": vertices,
        "bounds": {"min_lat": min_lat, "max_lat": max_lat, "min_lon": min_lon, "max_lon": max_lon},
        "source": source_descriptor,
    }
    rendered = json.dumps(metadata, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    if wkb_path.exists() or metadata_path.exists():
        if not (wkb_path.exists() and metadata_path.exists() and wkb_path.read_bytes() == wkb and metadata_path.read_text(encoding="utf-8") == rendered):
            raise DestinationGeometryError("refusing to overwrite changed geometry evidence")
        return metadata_path
    temporary_wkb = wkb_path.with_suffix(".wkb.tmp")
    temporary_metadata = metadata_path.with_suffix(".json.tmp")
    temporary_wkb.write_bytes(wkb)
    temporary_metadata.write_text(rendered, encoding="utf-8")
    temporary_wkb.replace(wkb_path)
    temporary_metadata.replace(metadata_path)
    return metadata_path


def validate_geometry_benchmark(wkb_path: Path, benchmark_path: Path, output_directory: Path) -> Path:
    """Persist a deterministic covers(point) benchmark report for one WKB artifact."""
    try:
        benchmark = json.loads(benchmark_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise DestinationGeometryError("benchmark is unreadable") from exc
    points = benchmark.get("points")
    if benchmark.get("format") != "memory-map-destination-benchmark-v1" or not isinstance(points, list) or not points:
        raise DestinationGeometryError("benchmark format or point list is invalid")
    try:
        from shapely import from_wkb
        from shapely.geometry import Point
    except ModuleNotFoundError as exc:
        raise DestinationGeometryError("Shapely is required for benchmark validation") from exc
    shape = from_wkb(wkb_path.read_bytes())
    results = []
    for point in points:
        for key in ("name", "lat", "lon", "expected_inside"):
            if key not in point:
                raise DestinationGeometryError(f"benchmark point lacks {key}")
        actual = bool(shape.covers(Point(float(point["lon"]), float(point["lat"]))))
        results.append({"name": point["name"], "expected_inside": bool(point["expected_inside"]), "actual_inside": actual, "pass": actual == bool(point["expected_inside"])})
    report = {
        "format": "memory-map-destination-geometry-benchmark-report-v1",
        "candidate_key": benchmark.get("candidate_key"),
        "wkb_sha256": sha256(wkb_path.read_bytes()).hexdigest(),
        "geometry_valid": bool(shape.is_valid),
        "geometry_empty": bool(shape.is_empty),
        "geometry_type": shape.geom_type,
        "point_count": len(results),
        "passed": bool(shape.is_valid) and not shape.is_empty and all(result["pass"] for result in results),
        "results": results,
    }
    target_dir = output_directory.resolve() / "review"
    target_dir.mkdir(parents=True, exist_ok=True)
    target = target_dir / f"{benchmark['candidate_key'].replace(':', '-')}-{report['wkb_sha256']}-benchmark.json"
    rendered = json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    if target.exists():
        if target.read_text(encoding="utf-8") != rendered:
            raise DestinationGeometryError("refusing to overwrite changed benchmark report")
        return target
    temporary = target.with_suffix(".json.tmp")
    temporary.write_text(rendered, encoding="utf-8")
    temporary.replace(target)
    return target


def _single_geometry(payload: dict[str, Any]) -> dict[str, Any]:
    if payload.get("type") == "Feature":
        geometry = payload.get("geometry")
    elif payload.get("type") == "FeatureCollection":
        features = payload.get("features")
        if not isinstance(features, list) or len(features) != 1:
            raise DestinationGeometryError("source must contain exactly one feature")
        geometry = features[0].get("geometry")
    else:
        geometry = payload
    if not isinstance(geometry, dict) or geometry.get("type") not in {"Polygon", "MultiPolygon"}:
        raise DestinationGeometryError("source must be Polygon or MultiPolygon GeoJSON")
    return geometry


def _canonical_multipolygon_geojson(geometry: dict[str, Any]) -> dict[str, Any]:
    raw_polygons = [geometry["coordinates"]] if geometry["type"] == "Polygon" else geometry["coordinates"]
    polygons = []
    for raw_polygon in raw_polygons:
        if not raw_polygon:
            raise DestinationGeometryError("polygon lacks an exterior ring")
        exterior = _canonical_ring(raw_polygon[0], counter_clockwise=True)
        interiors = [_canonical_ring(ring, counter_clockwise=False) for ring in raw_polygon[1:]]
        polygons.append([exterior, *sorted(interiors)])
    polygons.sort(key=lambda polygon: (_bbox_key(polygon[0]), json.dumps(polygon, separators=(",", ":"))))
    return {"type": "MultiPolygon", "coordinates": polygons}


def _canonical_ring(raw_ring: list[list[float]], *, counter_clockwise: bool) -> list[list[float]]:
    points = [_quantize_point(point) for point in raw_ring]
    if points and points[0] == points[-1]:
        points.pop()
    collapsed: list[tuple[float, float]] = []
    for point in points:
        if not collapsed or point != collapsed[-1]:
            collapsed.append(point)
    if len(collapsed) < 3:
        raise DestinationGeometryError("ring has fewer than three unique quantized vertices")
    signed_area2 = sum(
        collapsed[index][0] * collapsed[(index + 1) % len(collapsed)][1]
        - collapsed[(index + 1) % len(collapsed)][0] * collapsed[index][1]
        for index in range(len(collapsed))
    )
    if signed_area2 == 0:
        raise DestinationGeometryError("ring has zero area")
    if (signed_area2 > 0) != counter_clockwise:
        collapsed.reverse()
    rotations = [collapsed[index:] + collapsed[:index] for index, point in enumerate(collapsed) if point == min(collapsed)]
    ordered = min(rotations)
    return [[lon, lat] for lon, lat in [*ordered, ordered[0]]]


def _quantize_point(point: list[float]) -> tuple[float, float]:
    if not isinstance(point, list) or len(point) < 2:
        raise DestinationGeometryError("coordinate must contain longitude and latitude")
    lon = float(Decimal(str(point[0])).quantize(_QUANTUM, rounding=ROUND_HALF_EVEN))
    lat = float(Decimal(str(point[1])).quantize(_QUANTUM, rounding=ROUND_HALF_EVEN))
    if not -180 <= lon <= 180 or not -90 <= lat <= 90:
        raise DestinationGeometryError("coordinate outside EPSG:4326 world range")
    return lon, lat


def _bbox_key(ring: list[list[float]]) -> tuple[float, float, float, float]:
    longitudes = [point[0] for point in ring]
    latitudes = [point[1] for point in ring]
    return min(longitudes), min(latitudes), max(longitudes), max(latitudes)
