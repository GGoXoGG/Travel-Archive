#!/usr/bin/env python3
"""Real-catalog Nearby spatial benchmark for VNext.

Uses the shipped geo_core.db coordinates. Measures host SQLite candidate retrieval
plus Python Haversine rejection; it is not a Flutter/device timing claim.
"""
from __future__ import annotations

import math
import sqlite3
import statistics
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / 'android' / 'geo_seed' / 'src' / 'main' / 'assets' / 'geo_core.db'
EARTH_R = 6_371_008.8
ITERATIONS = 120
CASES = (
    ('dense', 'lv:riga'),
    ('sparse', 'gm:serekunda'),
)
RADII = (500.0, 1000.0, 2000.0, 3000.0)


def bounds(lat: float, lon: float, radius: float):
    angular = min(math.pi, max(0.0, radius) / EARTH_R)
    lat_delta = math.degrees(angular)
    min_lat, max_lat = max(-90.0, lat - lat_delta), min(90.0, lat + lat_delta)
    lon_delta = 180.0
    if min_lat > -90.0 and max_lat < 90.0:
        cos_lat = abs(math.cos(math.radians(lat)))
        if cos_lat > 1e-15:
            ratio = abs(math.sin(angular) / cos_lat)
            lon_delta = 180.0 if ratio >= 1.0 else math.degrees(math.asin(ratio))
    return min_lat, max_lat, lon - lon_delta, lon + lon_delta


def distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(((lon2 - lon1 + 540.0) % 360.0) - 180.0)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return EARTH_R * 2 * math.atan2(math.sqrt(a), math.sqrt(max(0.0, 1.0 - a)))


def percentile(values, p: float):
    ordered = sorted(values)
    return ordered[max(0, math.ceil(len(ordered) * p) - 1)]


def measure(fn):
    first_start = time.perf_counter_ns()
    first = fn()
    first_ms = (time.perf_counter_ns() - first_start) / 1e6
    for _ in range(8):
        fn()
    values = []
    last = first
    for _ in range(ITERATIONS):
        start = time.perf_counter_ns()
        last = fn()
        values.append((time.perf_counter_ns() - start) / 1e6)
    return first_ms, statistics.median(values), percentile(values, .95), last


def main():
    db = sqlite3.connect(f'file:{CORE}?mode=ro', uri=True)
    db.execute('PRAGMA temp_store=MEMORY')
    # Alternative index orders and RTree use the exact shipped coordinates but
    # live in TEMP so production geo_core remains immutable.
    db.execute('CREATE TEMP TABLE poi_coords(id INTEGER PRIMARY KEY,lat REAL NOT NULL,lon REAL NOT NULL)')
    db.execute('INSERT INTO poi_coords SELECT id,lat,lon FROM main.pois')
    db.execute('CREATE INDEX temp.idx_tmp_lat_lon ON poi_coords(lat,lon,id)')
    db.execute('CREATE INDEX temp.idx_tmp_lon_lat ON poi_coords(lon,lat,id)')
    db.execute('CREATE VIRTUAL TABLE temp.poi_rtree USING rtree(poi_id,min_lat,max_lat,min_lon,max_lon)')
    db.execute('INSERT INTO poi_rtree SELECT id,lat,lat,lon,lon FROM main.pois')

    destinations = {
        sid: db.execute(
            'SELECT center_lat,center_lon FROM main.destinations WHERE stable_id=?', (sid,)
        ).fetchone()
        for _, sid in CASES
    }

    print(f'catalog_pois={db.execute("SELECT COUNT(*) FROM main.pois").fetchone()[0]} iterations={ITERATIONS}')
    for density, sid in CASES:
        lat, lon = destinations[sid]
        print(f'case={density} destination={sid} lat={lat:.6f} lon={lon:.6f}')
        for radius in RADII:
            min_lat, max_lat, min_lon, max_lon = bounds(lat, lon, radius)
            if min_lon < -180 or max_lon > 180:
                raise RuntimeError('benchmark fixtures unexpectedly cross antimeridian')
            args = (min_lat, max_lat, min_lon, max_lon)
            queries = {
                'production_lat_lon': (
                    'SELECT id,lat,lon FROM main.pois INDEXED BY idx_poi_lat_lon '
                    'WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?', args),
                'temp_lat_lon': (
                    'SELECT id,lat,lon FROM temp.poi_coords INDEXED BY idx_tmp_lat_lon '
                    'WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?', args),
                'temp_lon_lat': (
                    'SELECT id,lat,lon FROM temp.poi_coords INDEXED BY idx_tmp_lon_lat '
                    'WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?', args),
                'temp_rtree': (
                    'SELECT p.id,p.lat,p.lon FROM temp.poi_rtree r '
                    'JOIN main.pois p ON p.id=r.poi_id '
                    'WHERE r.min_lat<=? AND r.max_lat>=? AND r.min_lon<=? AND r.max_lon>=?',
                    (max_lat, min_lat, max_lon, min_lon)),
            }
            baseline_ids = None
            for name, (sql, params) in queries.items():
                def run(sql=sql, params=params):
                    rows = db.execute(sql, params).fetchall()
                    exact = [row[0] for row in rows if distance(lat, lon, row[1], row[2]) <= radius]
                    return len(rows), tuple(exact)
                first, med, p95, result = measure(run)
                candidates, exact_ids = result
                if baseline_ids is None:
                    baseline_ids = set(exact_ids)
                elif set(exact_ids) != baseline_ids:
                    raise AssertionError(f'{name} exact result differs at {sid}/{radius}')
                plan = ' | '.join(row[3] for row in db.execute('EXPLAIN QUERY PLAN ' + sql, params))
                print(
                    f'  radius_m={int(radius)} strategy={name} candidates={candidates} exact={len(exact_ids)} '
                    f'first_ms={first:.4f} median_ms={med:.4f} p95_ms={p95:.4f} plan={plan}'
                )
    db.close()


if __name__ == '__main__':
    main()
