#!/usr/bin/env python3
"""Build the tiny immutable VNext package used by Flutter tests."""
from __future__ import annotations
import hashlib, json, shutil, sqlite3
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SCHEMA=ROOT/'assets'/'geodb_vnext'/'schema'
OUT=ROOT/'test'/'fixtures'/'geodb_vnext'

def create(path:Path, sql:str):
    if path.exists(): path.unlink()
    with sqlite3.connect(path) as db:
        db.executescript((SCHEMA/sql).read_text())

def fill_locale(path:Path, locale:str, translated:bool=False):
    with sqlite3.connect(path) as db:
        meta=[('catalog_revision','fixture-r1'),('build_id','fixture-b1'),('core_revision','fixture-r1'),('locale',locale)]
        db.executemany('INSERT INTO locale_meta(key,value) VALUES (?,?)',meta)
        countries=[(1,'Türkiye' if translated else 'Turkey','turkiye' if translated else 'turkey'),(2,'Germany','germany'),(3,'United States','united states')]
        admins=[(1,'Istanbul Province','istanbul province')]
        destinations=[
            (1,'İstanbul' if translated else 'Istanbul','istanbul'),
            (2,'Ankara','ankara'),
            (3,'Berlin','berlin'),
            (4,'New York','new york'),
        ]
        pois=[
            (1,'Ayasofya' if translated else 'Hagia Sophia','ayasofya' if translated else 'hagia sophia',0),
            (2,'Blue Museum','blue museum',0),
            (3,'Galata Tower','galata tower',0),
            (4,'Anitkabir','anitkabir',0),
            (5,'Brandenburg Gate','brandenburg gate',0),
            (6,'Museum','museum',0),
        ]
        db.executemany('INSERT INTO country_names VALUES (?,?,?)',countries)
        db.executemany('INSERT INTO admin_region_names VALUES (?,?,?)',admins)
        db.executemany('INSERT INTO destination_names VALUES (?,?,?)',destinations)
        db.executemany('INSERT INTO poi_names VALUES (?,?,?,?)',pois)
        aliases=[(1,1,1,'Türkiye','turkiye'),(2,3,1,'Ayasofya','ayasofya')]
        if translated: aliases=[(1,1,1,'Turkey','turkey'),(2,3,1,'Hagia Sophia','hagia sophia')]
        db.executemany('INSERT INTO entity_aliases VALUES (?,?,?,?,?)',aliases)
        db.executemany('INSERT INTO wikipedia_pages VALUES (?,?,?)',[(1,10 if translated else 1,'Ayasofya' if translated else 'Hagia Sophia')])
        for table, rows in [('country_search_fts',countries),('destination_search_fts',destinations),('poi_search_fts',pois)]:
            for row in rows:
                db.execute(f'INSERT INTO {table}(rowid,search_text) VALUES (?,?)',(row[0],row[2]))



def file_proof(path:Path):
    digest=hashlib.sha256(path.read_bytes()).hexdigest()
    return {'bytes':path.stat().st_size,'sha256':digest}

def write_manifests(core:Path,en:Path,tr:Path):
    seed={
        'package_contract_version':3,
        'schema_revision':'memory-map-geodb-vnext-final-v3',
        'catalog_revision':'fixture-r1',
        'build_id':'fixture-b1',
        'core_revision':'fixture-r1',
        'files':{core.name:file_proof(core),en.name:file_proof(en)},
    }
    locale={
        'package_contract_version':3,
        'schema_revision':'memory-map-geodb-vnext-final-v3',
        'catalog_revision':'fixture-r1',
        'build_id':'fixture-b1',
        'core_revision':'fixture-r1',
        'locale':'tr',
        'files':{tr.name:file_proof(tr)},
    }
    (OUT/'geo_seed_manifest.json').write_text(json.dumps(seed,indent=2)+'\n')
    (OUT/'geo_locale_tr_manifest.json').write_text(json.dumps(locale,indent=2)+'\n')

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    core=OUT/'geo_core.db'; en=OUT/'geo_locale_en.db'; tr=OUT/'geo_locale_tr.db'
    create(core,'04_geo_core_runtime.sql'); create(en,'05_geo_locale_pack.sql'); create(tr,'05_geo_locale_pack.sql')
    with sqlite3.connect(core) as db:
        db.execute('PRAGMA foreign_keys=ON')
        db.executemany('INSERT INTO geo_meta(key,value) VALUES (?,?)',[('catalog_revision','fixture-r1'),('build_id','fixture-b1'),('core_revision','fixture-r1')])
        db.executemany('INSERT INTO countries VALUES (?,?,?,?,?,?,?)',[
            (1,'country:TR','TR','TUR',39.0,35.0,1),(2,'country:DE','DE','DEU',51.0,10.0,2),(3,'country:US','US','USA',39.8,-98.5,3)])
        db.execute("INSERT INTO admin_regions VALUES (1,'admin1:TR-34',1,NULL,1,'34',41,29)")
        db.executemany('INSERT INTO destinations VALUES (?,?,?,?,?,?,?,?)',[
            (1,'istanbul',1,1,1,41.0082,28.9784,1),(2,'ankara',1,None,1,39.9334,32.8597,2),
            (3,'berlin',2,None,1,52.52,13.405,1),(4,'new-york',3,None,1,40.7128,-74.006,1)])
        db.executemany('INSERT INTO destination_surface_facts VALUES (?,?,?,?,?,?,?,?,?,?)',[
            (1,15655924,1,'PPLA',0,3,1,None,1,0.0),(2,5803482,1,'PPLC',1,1,None,None,0,0.0),
            (3,3600000,1,'PPLC',1,1,None,None,0,0.0),(4,8300000,1,'PPLA',0,1,None,None,0,0.0)])
        db.executemany('INSERT INTO categories VALUES (?,?,?,?)',[(1,'museum',None,1),(2,'historic',None,1)])
        db.executemany('INSERT INTO pois VALUES (?,?,?,?,?,?,?,?,?)',[
            (1,'poi-1',1,41.0086,28.9802,2,1,1,'Q12506'),
            (2,'blue-museum',1,41.01,29.01,1,1,2,None),
            (3,'poi-galata',1,41.0256,28.9744,2,1,3,'Q193061'),
            (4,'poi-ankara',2,39.925,32.8369,2,1,1,None),
            (5,'poi-berlin',3,52.5163,13.3777,2,1,1,None),
            (6,'poi-city',1,41.01,29.01,1,1,4,None)])
        db.executemany('INSERT INTO poi_commons_hints VALUES (?,?,?)',[(1,0,123),(1,1,124)])
    fill_locale(en,'en'); fill_locale(tr,'tr',translated=True)
    write_manifests(core,en,tr)
    print(OUT)
if __name__=='__main__': main()
