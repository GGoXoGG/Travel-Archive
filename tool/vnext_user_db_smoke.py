#!/usr/bin/env python3
"""Host-side syntax/constraint smoke for the raw clean-V1 user geography schema."""
from pathlib import Path
import re
import sqlite3

source = Path('lib/core/database/app_database.dart').read_text()

def body(name: str, next_name: str) -> str:
    start = source.index(f'Future<void> {name}')
    end = source.index(f'Future<void> {next_name}', start)
    return source[start:end]

def sql_statements(section: str):
    # AppDatabase uses only literal CREATE statements in these raw-schema blocks.
    pattern = re.compile(
        r"customStatement\(\s*(?:'''(.*?)'''|'([^']*)')\s*,?\s*\)",
        re.S,
    )
    for match in pattern.finditer(section):
        yield match.group(1) if match.group(1) is not None else match.group(2)

conn = sqlite3.connect(':memory:')
conn.execute('PRAGMA foreign_keys=ON')
# Minimal generated-table anchors required by the V1 raw schema.
conn.execute('CREATE TABLE memory_entries(id TEXT PRIMARY KEY)')
conn.execute('CREATE TABLE memory_drafts(id TEXT PRIMARY KEY)')

for sql in sql_statements(body('_createUserGeographyTables()', '_createOperationTables()')):
    conn.execute(sql)
for sql in sql_statements(body('_createOperationTables()', '_createUserIndexes()')):
    conn.execute(sql)

# Exercise the stable relationship model and its key constraints.
conn.execute("INSERT INTO memory_entries(id) VALUES('m1')")
conn.execute("INSERT INTO user_pois VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)", (
    'user:1','user:1','dest:ankara','TR','Custom place',39.93,32.86,'museum',None,
    'node',123,1,1,
))
conn.execute("INSERT INTO memory_geo_links VALUES(?,?,?,?,?,?,?,?,?)", (
    'm1','poi:anitkabir',None,'dest:ankara','TR','Anıtkabir',39.925,32.837,'monument',
))
conn.execute("INSERT INTO geo_entity_user_relations VALUES('reference_poi','poi:anitkabir',1,1,1)")

legacy = {'countries','travel_places','pois','nearby_cache','poi_localized_names','travel_place_localized_names'}
tables = {r[0] for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table'")}
assert not (legacy & tables), legacy & tables
assert not list(conn.execute('PRAGMA foreign_key_check'))
print('Clean AppDatabase V1 raw geography schema smoke PASS')
print('tables:', ', '.join(sorted(tables)))
