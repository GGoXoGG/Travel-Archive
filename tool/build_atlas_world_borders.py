#!/usr/bin/env python3
"""Build a deterministic, shared-edge-deduplicated Atlas border asset."""

from __future__ import annotations

import argparse
import json
from collections import defaultdict
from pathlib import Path


Coordinate = tuple[float, float]
Edge = tuple[Coordinate, Coordinate]


def normalize_coordinate(raw: list[float]) -> Coordinate:
    return (round(float(raw[0]), 7), round(float(raw[1]), 7))


def edge_key(a: Coordinate, b: Coordinate) -> Edge:
    return (a, b) if a <= b else (b, a)


def polygon_rings(geometry: dict) -> list[list[list[float]]]:
    geometry_type = geometry.get("type")
    coordinates = geometry.get("coordinates") or []
    if geometry_type == "Polygon":
        return coordinates
    if geometry_type == "MultiPolygon":
        return [ring for polygon in coordinates for ring in polygon]
    return []


def unique_edges(source: dict) -> set[Edge]:
    edges: set[Edge] = set()
    for feature in source.get("features", []):
        for ring in polygon_rings(feature.get("geometry") or {}):
            points = [normalize_coordinate(point) for point in ring]
            for index in range(len(points) - 1):
                a, b = points[index], points[index + 1]
                if a != b:
                    edges.add(edge_key(a, b))
    return edges


def merge_edges(edges: set[Edge]) -> list[list[Coordinate]]:
    adjacency: dict[Coordinate, set[Coordinate]] = defaultdict(set)
    for a, b in edges:
        adjacency[a].add(b)
        adjacency[b].add(a)

    remaining = set(edges)
    paths: list[list[Coordinate]] = []

    def consume(start: Coordinate, neighbor: Coordinate) -> list[Coordinate]:
        path = [start, neighbor]
        remaining.discard(edge_key(start, neighbor))
        previous, current = start, neighbor
        while len(adjacency[current]) == 2:
            candidates = sorted(adjacency[current] - {previous})
            if not candidates:
                break
            next_point = candidates[0]
            key = edge_key(current, next_point)
            if key not in remaining:
                break
            path.append(next_point)
            remaining.remove(key)
            previous, current = current, next_point
        return path

    junctions = sorted(point for point, neighbors in adjacency.items() if len(neighbors) != 2)
    for start in junctions:
        for neighbor in sorted(adjacency[start]):
            if edge_key(start, neighbor) in remaining:
                paths.append(consume(start, neighbor))

    while remaining:
        start, neighbor = min(remaining)
        path = consume(start, neighbor)
        if path[-1] != path[0] and edge_key(path[-1], path[0]) in remaining:
            path.append(path[0])
            remaining.remove(edge_key(path[-2], path[-1]))
        paths.append(path)

    return paths


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()

    source = json.loads(args.source.read_text(encoding="utf-8"))
    edges = unique_edges(source)
    paths = merge_edges(edges)
    feature_collection = {
        "type": "FeatureCollection",
        "atlasVNext": {
            "sourceFeatureCount": len(source.get("features", [])),
            "uniqueEdgeCount": len(edges),
            "pathCount": len(paths),
            "coordinatePrecision": 7,
        },
        "features": [
            {
                "type": "Feature",
                "properties": {"kind": "world-border", "index": index},
                "geometry": {
                    "type": "LineString",
                    "coordinates": [[lng, lat] for lng, lat in path],
                },
            }
            for index, path in enumerate(paths)
        ],
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(feature_collection, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
