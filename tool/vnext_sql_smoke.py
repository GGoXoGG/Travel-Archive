#!/usr/bin/env python3
"""Host-side SQL smoke/query-plan harness for Geographic DB VNext.

This does not replace Flutter/Android profiling. It validates the supplied V3
schemas, locale fallback joins, exact/prefix/alias/trigram search structures,
City bounded-query indexes and Nearby bbox/index semantics using Python's
SQLite build.
"""
from __future__ import annotations

import math
import sqlite3
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCHEMA = ROOT / "assets" / "geodb_vnext" / "schema"


def _create(path: Path, sql_name: str) -> None:
    with sqlite3.connect(path) as db:
        db.executescript((SCHEMA / sql_name).read_text(encoding="utf-8"))


def _populate(core: Path, en: Path, loc: Path) -> None:
    with sqlite3.connect(core) as db:
        db.execute("PRAGMA foreign_keys=ON")
        db.executemany(
            "INSERT INTO geo_meta(key,value) VALUES (?,?)",
            [("catalog_revision", "fixture-r1"), ("build_id", "fixture-b1")],
        )
        db.executemany(
            "INSERT INTO countries VALUES (?,?,?,?,?,?,?)",
            [
                (1, "country:TR", "TR", "TUR", 39.0, 35.0, 1),
                (2, "country:FJ", "FJ", "FJI", -17.7, 178.0, 2),
                (3, "country:US", "US", "USA", 39.8, -98.5, 3),
            ],
        )
        db.execute(
            "INSERT INTO admin_regions VALUES (1,'admin1:TR-34',1,NULL,1,'34',41,29)"
        )
        db.executemany(
            "INSERT INTO destinations VALUES (?,?,?,?,?,?,?,?)",
            [
                (1, "destination:istanbul", 1, None, 1, 41.0082, 28.9784, 1),
                (2, "destination:ankara", 1, None, 1, 39.9334, 32.8597, 2),
                (3, "destination:dateline-east", 2, None, 1, -17.7, 179.7, 1),
                (4, "destination:dateline-west", 2, None, 1, -17.7, -179.7, 2),
                (5, "destination:polar", 3, None, 1, 89.8, 90.0, 1),
                (6, "destination:search-only", 1, None, 1, 38.0, 33.0, 90),
                (7, "destination:hidden", 1, None, 1, 37.0, 34.0, 91),
            ],
        )
        db.executemany(
            "INSERT INTO destination_surface_facts VALUES (?,?,?,?,?,?,?,?,?,?)",
            [
                (1, 15_655_924, 1, "PPLA", 0, 3, 1, None, 1, 0.0),
                (2, 5_803_482, 1, "PPLC", 1, 1, None, None, 0, 0.0),
                (3, 1000, 1, "PPL", 0, 1, None, None, 0, 0.0),
                (4, 1000, 1, "PPL", 0, 1, None, None, 0, 0.0),
                (5, 1000, 1, "PPL", 0, 1, None, None, 0, 0.0),
                (6, 1000, 1, "PPL", 0, 1, None, None, 2, 0.0),
                (7, 1000, 1, "PPL", 0, 1, None, None, 3, 0.0),
            ],
        )
        db.execute("INSERT INTO categories VALUES (1,'historic',NULL,1)")
        db.executemany(
            "INSERT INTO pois VALUES (?,?,?,?,?,?,?,?,?)",
            [
                (1, "poi:hagia", 1, 41.0086, 28.9802, 1, 1, 1, "Q12506"),
                (2, "poi:blue", 1, 41.0054, 28.9768, 1, 1, 2, "Q6458"),
                (3, "poi:galata", 1, 41.0256, 28.9741, 1, 1, 3, "Q193061"),
                (4, "poi:date-east", 3, -17.7, 179.95, 1, 1, 1, None),
                (5, "poi:date-west", 4, -17.7, -179.95, 1, 1, 1, None),
                (6, "poi:polar", 5, 89.8, 90.0, 1, 1, 1, None),
            ],
        )
        db.executemany(
            "INSERT INTO poi_commons_hints VALUES (?,?,?)", [(1, 0, 123), (1, 1, 124)]
        )
        db.execute(
            "INSERT INTO entity_redirects VALUES (4,'poi:old-hagia','poi:hagia',1)"
        )

    def fill(path: Path, language: str) -> None:
        with sqlite3.connect(path) as db:
            db.executemany(
                "INSERT INTO locale_meta(key,value) VALUES (?,?)",
                [
                    ("catalog_revision", "fixture-r1"),
                    ("build_id", "fixture-b1"),
                    ("locale", language),
                ],
            )
            if language == "en":
                countries = [(1, "Turkey", "turkey"), (2, "Fiji", "fiji"), (3, "United States", "united states")]
                destinations = [(1, "Istanbul", "istanbul"), (2, "Ankara", "ankara"), (3, "Dateline East", "dateline east"), (4, "Dateline West", "dateline west"), (5, "Polar", "polar"), (6, "Search Only", "search only"), (7, "Hidden Place", "hidden place")]
                pois = [(1, "Hagia Sophia", "hagia sophia", 0), (2, "Blue Mosque", "blue mosque", 0), (3, "Galata Tower", "galata tower", 0), (4, "East Marker", "east marker", 0), (5, "West Marker", "west marker", 0), (6, "Polar Marker", "polar marker", 0)]
                aliases = [(1, 1, 1, "Türkiye", "turkiye"), (2, 3, 1, "Ayasofya", "ayasofya")]
                wiki = [(1, 1, "Hagia Sophia")]
            else:
                countries = [(1, "Türkiye", "turkiye")]
                destinations = [(1, "İstanbul", "istanbul"), (2, "Ankara", "ankara"), (6, "Arama Özel", "arama ozel"), (7, "Gizli Yer", "gizli yer")]
                pois = [(1, "Ayasofya", "ayasofya", 0), (2, "Sultanahmet Camii", "sultanahmet camii", 0)]
                aliases = [(1, 1, 1, "Turkey", "turkey"), (2, 3, 1, "Hagia Sophia", "hagia sophia")]
                wiki = [(1, 10, "Ayasofya")]
            db.executemany("INSERT INTO country_names VALUES (?,?,?)", countries)
            db.executemany("INSERT INTO destination_names VALUES (?,?,?)", destinations)
            db.executemany("INSERT INTO poi_names VALUES (?,?,?,?)", pois)
            db.executemany("INSERT INTO entity_aliases VALUES (?,?,?,?,?)", aliases)
            db.executemany("INSERT INTO wikipedia_pages VALUES (?,?,?)", wiki)
            for table, rows in (("country_search_fts", countries), ("destination_search_fts", destinations), ("poi_search_fts", pois)):
                for row in rows:
                    db.execute(f"INSERT INTO {table}(rowid,search_text) VALUES (?,?)", (row[0], row[2]))

    fill(en, "en")
    fill(loc, "tr")


def _haversine(a_lat: float, a_lon: float, b_lat: float, b_lon: float) -> float:
    r = 6_371_008.8
    p1, p2 = math.radians(a_lat), math.radians(b_lat)
    dp = math.radians(b_lat - a_lat)
    dl = math.radians(((b_lon - a_lon + 540.0) % 360.0) - 180.0)
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(min(1.0, math.sqrt(h)))


def _nearby(db: sqlite3.Connection, lat: float, lon: float, radius: float) -> list[str]:
    angular = min(math.pi, max(0.0, radius) / 6_371_008.8)
    lat_delta = math.degrees(angular)
    min_lat, max_lat = max(-90.0, lat - lat_delta), min(90.0, lat + lat_delta)
    lon_delta = 180.0
    if min_lat > -90.0 and max_lat < 90.0:
        cos_lat = abs(math.cos(math.radians(lat)))
        if cos_lat > 1e-15:
            ratio = abs(math.sin(angular) / cos_lat)
            lon_delta = 180.0 if ratio >= 1.0 else math.degrees(math.asin(ratio))
    min_lon, max_lon = lon - lon_delta, lon + lon_delta
    params: list[float] = [min_lat, max_lat]
    if min_lon < -180:
        lon_sql = "(lon>=? OR lon<=?)"
        params.extend([min_lon + 360, max_lon])
    elif max_lon > 180:
        lon_sql = "(lon>=? OR lon<=?)"
        params.extend([min_lon, max_lon - 360])
    else:
        lon_sql = "lon BETWEEN ? AND ?"
        params.extend([min_lon, max_lon])
    rows = db.execute(
        f"SELECT stable_id,lat,lon FROM pois WHERE lat BETWEEN ? AND ? AND {lon_sql}",
        params,
    ).fetchall()
    return [row[0] for row in rows if _haversine(lat, lon, row[1], row[2]) <= radius]


def _plan(db: sqlite3.Connection, sql: str, params: tuple[object, ...]) -> str:
    return " | ".join(row[3] for row in db.execute("EXPLAIN QUERY PLAN " + sql, params))


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="memory_map_vnext_sql_") as tmp:
        directory = Path(tmp)
        core, en, loc = (directory / "geo_core.db", directory / "geo_locale_en.db", directory / "geo_locale_tr.db")
        _create(core, "04_geo_core_runtime.sql")
        _create(en, "05_geo_locale_pack.sql")
        _create(loc, "05_geo_locale_pack.sql")
        _populate(core, en, loc)

        db = sqlite3.connect(core)
        db.execute("ATTACH DATABASE ? AS en", (str(en),))
        db.execute("ATTACH DATABASE ? AS loc", (str(loc),))

        city = db.execute(
            "SELECT p.stable_id,COALESCE(loc.poi_names.name,en.poi_names.name) "
            "FROM pois p JOIN destinations d ON d.id=p.destination_id "
            "JOIN en.poi_names ON en.poi_names.poi_id=p.id "
            "LEFT JOIN loc.poi_names ON loc.poi_names.poi_id=p.id "
            "WHERE d.stable_id=? ORDER BY p.display_rank,p.id LIMIT 500",
            ("destination:istanbul",),
        ).fetchall()
        assert [row[0] for row in city] == ["poi:hagia", "poi:blue", "poi:galata"]
        assert city[0][1] == "Ayasofya" and city[2][1] == "Galata Tower"

        redirect = db.execute(
            "SELECT new_stable_id FROM entity_redirects WHERE entity_type=? AND old_stable_id=?",
            (4, "poi:old-hagia"),
        ).fetchone()
        assert redirect == ("poi:hagia",)

        # Stable-ID redirect must preserve hierarchy parent resolution: an old
        # POI visit still bubbles to the canonical destination/country.
        canonical_poi = redirect[0]
        parent = db.execute(
            "SELECT d.stable_id,c.iso2 FROM pois p "
            "JOIN destinations d ON d.id=p.destination_id "
            "JOIN countries c ON c.id=d.country_id WHERE p.stable_id=?",
            (canonical_poi,),
        ).fetchone()
        assert parent == ("destination:istanbul", "TR")

        exact = db.execute("SELECT poi_id FROM loc.poi_names WHERE search_key=?", ("ayasofya",)).fetchall()
        prefix = db.execute("SELECT destination_id FROM loc.destination_names WHERE search_key GLOB ?", ("ist*",)).fetchall()
        alias = db.execute("SELECT entity_id FROM loc.entity_aliases WHERE search_key=?", ("hagia sophia",)).fetchall()
        fuzzy = db.execute("SELECT rowid FROM en.poi_search_fts WHERE poi_search_fts MATCH ?", ("hag OR agi OR gia",)).fetchall()
        assert exact == [(1,)] and prefix == [(1,)] and alias == [(1,)] and (1,) in fuzzy

        # Locale-fallback starvation regression. Galata Tower intentionally has
        # no Turkish primary-name row. Add >40 unrelated Turkish POIs whose
        # keys share the same prefix; a worker that applies the global limit
        # before collecting English exact candidates would hide poi:galata.
        filler_core = [
            (100 + i, f"poi:tr-prefix-{i}", 2, 39.93, 32.85 + i * 1e-5, 1, 1, 100 + i, None)
            for i in range(45)
        ]
        db.executemany("INSERT INTO pois VALUES (?,?,?,?,?,?,?,?,?)", filler_core)
        db.executemany(
            "INSERT INTO loc.poi_names VALUES (?,?,?,?)",
            [
                (100 + i, f"Galata Tower filler {i}", f"galata tower filler {i}", 0)
                for i in range(45)
            ],
        )
        localized_prefix = db.execute(
            "SELECT p.stable_id FROM pois p JOIN loc.poi_names s ON s.poi_id=p.id "
            "WHERE s.search_key GLOB ? ORDER BY p.display_rank,p.id LIMIT 40",
            ("galata tower*",),
        ).fetchall()
        english_exact = db.execute(
            "SELECT p.stable_id FROM pois p JOIN en.poi_names s ON s.poi_id=p.id "
            "WHERE s.search_key=? ORDER BY p.display_rank,p.id LIMIT 40",
            ("galata tower",),
        ).fetchall()
        assert len(localized_prefix) == 40
        assert ("poi:galata",) not in localized_prefix
        assert english_exact == [("poi:galata",)]
        worker_source = (ROOT / "lib" / "core" / "geography" / "vnext" / "geo_db_worker.dart").read_text(encoding="utf-8")
        assert "if (localeSchema != 'en') addPrimaryForSchema('en', 25);" in worker_source
        assert "if (localeSchema != 'en') addAliases('en', 875);" in worker_source
        assert "if (out.length >= limit) return;" not in worker_source[worker_source.index("void addRows"):worker_source.index("void addPrimaryForSchema")]

        # VNext surface/search semantics are deliberately different. Search-only
        # destinations remain searchable but are not Country-surface candidates;
        # force-hidden destinations must not leak through exact/prefix/FTS paths.
        country_visible = db.execute(
            "SELECT d.stable_id FROM destinations d LEFT JOIN destination_surface_facts f ON f.destination_id=d.id "
            "WHERE d.country_id=1 AND COALESCE(f.override_action,0) NOT IN (2,3) ORDER BY d.display_rank,d.id"
        ).fetchall()
        assert "destination:search-only" not in {row[0] for row in country_visible}
        assert "destination:hidden" not in {row[0] for row in country_visible}

        def destination_search_exact(schema: str, key: str) -> set[str]:
            rows = db.execute(
                f"SELECT d.stable_id FROM destinations d "
                "LEFT JOIN destination_surface_facts f ON f.destination_id=d.id "
                f"JOIN {schema}.destination_names s ON s.destination_id=d.id "
                "WHERE COALESCE(f.override_action,0)<>3 AND s.search_key=?",
                (key,),
            ).fetchall()
            return {row[0] for row in rows}

        assert "destination:search-only" in destination_search_exact("en", "search only")
        assert "destination:hidden" not in destination_search_exact("en", "hidden place")
        hidden_fts = [row[0] for row in db.execute(
            "SELECT rowid FROM en.destination_search_fts WHERE destination_search_fts MATCH ?",
            ("hid OR idd OR dde OR den",),
        ).fetchall()]
        if hidden_fts:
            marks = ','.join('?' for _ in hidden_fts)
            projected = db.execute(
                f"SELECT d.stable_id FROM destinations d LEFT JOIN destination_surface_facts f ON f.destination_id=d.id "
                f"WHERE COALESCE(f.override_action,0)<>3 AND d.id IN ({marks})",
                hidden_fts,
            ).fetchall()
            assert "destination:hidden" not in {row[0] for row in projected}

        assert {"poi:date-east", "poi:date-west"}.issubset(set(_nearby(db, -17.7, 179.99, 50_000)))
        assert "poi:polar" in _nearby(db, 89.8, 0.0, 40_000)

        # Exact-radius inclusion and identical-coordinate behavior. The point is
        # constructed on the same meridian so the Haversine distance is known
        # without relying on an approximate latitude-degree constant.
        anchor_lat, anchor_lon = 39.9334, 32.8597
        boundary_lat = anchor_lat + math.degrees(3000.0 / 6_371_008.8)
        db.executemany(
            "INSERT INTO pois VALUES (?,?,?,?,?,?,?,?,?)",
            [
                (7, "poi:nearby-boundary", 2, boundary_lat, anchor_lon, 1, 1, 99, None),
                (8, "poi:nearby-identical", 2, anchor_lat, anchor_lon, 1, 1, 100, None),
            ],
        )
        boundary_distance = _haversine(anchor_lat, anchor_lon, boundary_lat, anchor_lon)
        inclusive = set(_nearby(db, anchor_lat, anchor_lon, boundary_distance))
        exclusive = set(_nearby(db, anchor_lat, anchor_lon, boundary_distance - 0.01))
        assert "poi:nearby-boundary" in inclusive
        assert "poi:nearby-boundary" not in exclusive
        assert "poi:nearby-identical" in _nearby(db, anchor_lat, anchor_lon, 0.0)

        plans = {
            "destination": _plan(db, "SELECT id FROM destinations WHERE country_id=? ORDER BY display_rank,id LIMIT 500", (1,)),
            "city": _plan(db, "SELECT id FROM pois WHERE destination_id=? ORDER BY display_rank,id LIMIT 500", (1,)),
            "nearby": _plan(db, "SELECT id FROM pois WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?", (40.0, 42.0, 28.0, 30.0)),
            "prefix": _plan(db, "SELECT destination_id FROM loc.destination_names WHERE search_key GLOB ?", ("ist*",)),
            "alias_exact": _plan(
                db,
                "SELECT entity_type,entity_id FROM loc.entity_aliases WHERE search_key=? ORDER BY entity_id,entity_type LIMIT ?",
                ("hagia sophia", 80),
            ),
            "alias_prefix": _plan(
                db,
                "SELECT entity_type,entity_id FROM loc.entity_aliases WHERE search_key GLOB ? AND search_key<>? ORDER BY search_key,entity_id,entity_type LIMIT ?",
                ("hagia sophia*", "hagia sophia", 80),
            ),
        }
        assert "idx_destination_country_rank" in plans["destination"]
        assert "idx_poi_destination_rank" in plans["city"]
        assert "idx_poi_lat_lon" in plans["nearby"]
        assert "idx_destination_names_search" in plans["prefix"]
        assert "idx_alias_exact_prefix" in plans["alias_exact"]
        assert "idx_alias_exact_prefix" in plans["alias_prefix"]
        assert "TEMP B-TREE" not in plans["alias_exact"]
        assert "TEMP B-TREE" not in plans["alias_prefix"]

        nearby_source = (ROOT / "lib" / "features" / "nearby" / "application" / "nearby_discovery_provider.dart").read_text(encoding="utf-8")
        geo_models_source = (ROOT / "lib" / "core" / "geography" / "vnext" / "geo_models.dart").read_text(encoding="utf-8")
        geo_repository_source = (ROOT / "lib" / "core" / "geography" / "vnext" / "geo_entity_repository.dart").read_text(encoding="utf-8")
        user_geo_source = (ROOT / "lib" / "core" / "geography" / "vnext" / "user_geo_store.dart").read_text(encoding="utf-8")
        assert "maxRadiusMeters = 3000.0" in geo_models_source
        assert "maxRadiusMeters = GeoNearbyContract.maxRadiusMeters" in nearby_source
        assert "radiusMeters = NearbyProductContract.maxRadiusMeters" in nearby_source
        assert "GeoNearbyContract.maxRadiusMeters" in geo_repository_source
        assert "GeoNearbyContract.maxRadiusMeters" in user_geo_source

        print(f"SQLite {sqlite3.sqlite_version}: VNext schema/search/nearby smoke PASS")
        for name, plan in plans.items():
            print(f"{name}: {plan}")


if __name__ == "__main__":
    main()
