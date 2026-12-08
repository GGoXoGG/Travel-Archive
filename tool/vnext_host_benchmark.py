#!/usr/bin/env python3
"""Synthetic host benchmark for VNext hot SQL. Not an Android/device benchmark."""
from __future__ import annotations
import math, sqlite3, statistics, tempfile, time
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SCHEMA=ROOT/'assets/geodb_vnext/schema'
DESTINATIONS=3000
POIS=100_000

def create(path: Path, schema: str):
    with sqlite3.connect(path) as db:
        db.executescript((SCHEMA/schema).read_text())

def populate(core: Path, en: Path):
    with sqlite3.connect(core) as db:
        db.execute('PRAGMA synchronous=OFF'); db.execute('PRAGMA journal_mode=MEMORY')
        db.executemany('INSERT INTO geo_meta VALUES (?,?)',[('catalog_revision','bench-r1'),('build_id','bench-b1'),('core_revision','bench-r1')])
        db.execute("INSERT INTO countries VALUES(1,'country:TR','TR','TUR',39,35,1)")
        db.execute("INSERT INTO categories VALUES(1,'landmark',NULL,1)")
        dest=[(i,f'destination:{i}',1,None,1,36+(i%300)/100,26+(i%400)/100,i) for i in range(1,DESTINATIONS+1)]
        db.executemany('INSERT INTO destinations VALUES(?,?,?,?,?,?,?,?)',dest)
        db.executemany('INSERT INTO destination_surface_facts VALUES(?,?,?,?,?,?,?,?,?,?)',[(i,1000+i,1,'PPL',0,34,None,None,0,0.0) for i in range(1,DESTINATIONS+1)])
        rows=[]
        for i in range(1,POIS+1):
            d=((i-1)%DESTINATIONS)+1
            # dense but deterministic distribution; ~33 POIs / destination
            lat=39.90+((i%1000)-500)*0.00002
            lon=32.85+(((i//1000)%100)-50)*0.00004
            rows.append((i,f'poi:{i}',d,lat,lon,1,1,i%1000,None))
        db.executemany('INSERT INTO pois VALUES(?,?,?,?,?,?,?,?,?)',rows)
        db.executescript((SCHEMA/'08_optional_nearby_rtree.sql').read_text())
        db.execute('INSERT INTO poi_spatial_rtree(poi_id,min_lat,max_lat,min_lon,max_lon) SELECT id,lat,lat,lon,lon FROM pois')
        db.commit(); db.execute('ANALYZE')
    with sqlite3.connect(en) as db:
        db.executemany('INSERT INTO locale_meta VALUES(?,?)',[('catalog_revision','bench-r1'),('build_id','bench-b1'),('core_revision','bench-r1'),('locale','en')])
        db.execute("INSERT INTO country_names VALUES(1,'Türkiye','turkiye')")
        db.executemany('INSERT INTO destination_names VALUES(?,?,?)',[(i,f'Destination {i}',f'destination {i}') for i in range(1,DESTINATIONS+1)])
        db.executemany('INSERT INTO poi_names VALUES(?,?,?,0)',[(i,f'POI {i}',f'poi {i}') for i in range(1,POIS+1)])
        db.commit(); db.execute('ANALYZE')

def conn(core: Path,en: Path):
    db=sqlite3.connect(core); db.execute('ATTACH DATABASE ? AS en',(str(en),)); return db

def ms_samples(fn,n=100):
    out=[]
    for _ in range(n):
        t=time.perf_counter_ns(); fn(); out.append((time.perf_counter_ns()-t)/1e6)
    return out

def stats(label, samples):
    ordered=sorted(samples); p95=ordered[max(0,math.ceil(len(ordered)*.95)-1)]
    print(f'{label}: median={statistics.median(samples):.3f} ms p95={p95:.3f} ms n={len(samples)}')

with tempfile.TemporaryDirectory(prefix='memory_map_vnext_bench_') as td:
    td=Path(td); core=td/'geo_core.db'; en=td/'geo_locale_en.db'
    create(core,'04_geo_core_runtime.sql'); create(en,'05_geo_locale_pack.sql'); populate(core,en)
    db=conn(core,en)
    city_sql='''SELECT p.stable_id,p.lat,p.lon,p.render_class,p.display_rank,n.name FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN en.poi_names n ON n.poi_id=p.id WHERE d.stable_id=? ORDER BY p.display_rank,p.id LIMIT 500'''
    nearby_sql='''SELECT p.id,p.lat,p.lon FROM pois p WHERE p.lat BETWEEN ? AND ? AND p.lon BETWEEN ? AND ?'''
    nearby_rtree_sql='''SELECT p.id,p.lat,p.lon FROM poi_spatial_rtree r JOIN pois p ON p.id=r.poi_id WHERE r.min_lat<=? AND r.max_lat>=? AND r.min_lon<=? AND r.max_lon>=?'''
    exact_sql='''SELECT p.stable_id,n.name FROM en.poi_names n JOIN pois p ON p.id=n.poi_id WHERE n.search_key=? ORDER BY p.display_rank,p.id LIMIT 40'''
    prefix_sql='''SELECT p.stable_id,n.name FROM en.poi_names n JOIN pois p ON p.id=n.poi_id WHERE n.search_key GLOB ? ORDER BY p.display_rank,p.id LIMIT 40'''
    detail_sql='''SELECT p.stable_id,d.stable_id,n.name,p.lat,p.lon,p.wikidata_qid FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN en.poi_names n ON n.poi_id=p.id WHERE p.stable_id=? LIMIT 1'''
    # warm caches before sampling
    for _ in range(10):
        db.execute(city_sql,('destination:1',)).fetchall(); db.execute(nearby_sql,(39.895,39.905,32.845,32.855)).fetchall(); db.execute(nearby_rtree_sql,(39.905,39.895,32.855,32.845)).fetchall()
    stats('city_bounded',ms_samples(lambda: db.execute(city_sql,('destination:1',)).fetchall()))
    stats('nearby_bbox_btree',ms_samples(lambda: db.execute(nearby_sql,(39.895,39.905,32.845,32.855)).fetchall()))
    stats('nearby_bbox_rtree',ms_samples(lambda: db.execute(nearby_rtree_sql,(39.905,39.895,32.855,32.845)).fetchall()))
    stats('search_exact',ms_samples(lambda: db.execute(exact_sql,('poi 50000',)).fetchall()))
    stats('search_prefix',ms_samples(lambda: db.execute(prefix_sql,('poi 5000*',)).fetchall()))
    stats('poi_base_detail',ms_samples(lambda: db.execute(detail_sql,('poi:50000',)).fetchall()))
    print('query_plans:')
    for label,sql,args in [('city',city_sql,('destination:1',)),('nearby_btree',nearby_sql,(39.895,39.905,32.845,32.855)),('nearby_rtree',nearby_rtree_sql,(39.905,39.895,32.855,32.845)),('exact',exact_sql,('poi 50000',)),('prefix',prefix_sql,('poi 5000*',)),('detail',detail_sql,('poi:50000',))]:
        plans=' | '.join(r[3] for r in db.execute('EXPLAIN QUERY PLAN '+sql,args))
        print(label+': '+plans)
    db.close()
