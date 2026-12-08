#!/usr/bin/env python3
"""Synthetic host benchmark for mutable V1 aggregate/user-overlay SQL.

Measures SQLite/Python-host SQL only, not Drift/isolate/device latency.
"""
from __future__ import annotations

import datetime as dt
import math
import random
import sqlite3
import statistics
import time

N_MEMORIES = 20_000
N_POIS = 500
ITERATIONS = 120


def samples(fn, n=ITERATIONS):
    out = []
    for _ in range(n):
        start = time.perf_counter_ns()
        fn()
        out.append((time.perf_counter_ns() - start) / 1e6)
    return out


def stats(values):
    ordered = sorted(values)
    return {
        'median_ms': statistics.median(values),
        'p95_ms': ordered[max(0, math.ceil(len(ordered) * .95) - 1)],
        'iterations': len(values),
    }


def build_db():
    db = sqlite3.connect(':memory:')
    db.executescript('''
      CREATE TABLE trips(id TEXT PRIMARY KEY);
      CREATE TABLE memory_entries(id TEXT PRIMARY KEY,entry_date_time INTEGER NOT NULL);
      CREATE INDEX idx_memory_entry_date ON memory_entries(entry_date_time DESC);
      CREATE TABLE memory_geo_links(
        memory_id TEXT PRIMARY KEY,reference_poi_stable_id TEXT,user_poi_id TEXT,
        destination_stable_id TEXT NOT NULL,country_iso2 TEXT NOT NULL);
      CREATE INDEX idx_memory_geo_reference ON memory_geo_links(reference_poi_stable_id);
      CREATE INDEX idx_memory_geo_user_poi ON memory_geo_links(user_poi_id);
      CREATE INDEX idx_memory_geo_destination ON memory_geo_links(destination_stable_id);
      CREATE INDEX idx_memory_geo_country ON memory_geo_links(country_iso2);
      CREATE TABLE geo_entity_user_relations(
        subject_kind TEXT NOT NULL,subject_id TEXT NOT NULL,is_favorite INTEGER NOT NULL,
        is_planned INTEGER NOT NULL,updated_at INTEGER NOT NULL,
        PRIMARY KEY(subject_kind,subject_id)) WITHOUT ROWID;
      CREATE INDEX idx_geo_rel_status ON geo_entity_user_relations(subject_kind,is_planned,is_favorite,subject_id);
      CREATE TABLE patch5_visit_records(
        id TEXT PRIMARY KEY,subject_kind TEXT NOT NULL,subject_id TEXT NOT NULL,
        source TEXT NOT NULL,visited_at INTEGER NOT NULL,created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,deleted_at INTEGER);
      CREATE INDEX idx_visit_subject ON patch5_visit_records(subject_kind,subject_id,deleted_at,visited_at DESC);
    ''')
    now = int(time.time() * 1000)
    day = 86_400_000
    rng = random.Random(7)
    memories = []
    links = []
    for i in range(N_MEMORIES):
        ts = now - rng.randrange(0, 900) * day
        memories.append((f'm{i}', ts))
        links.append((f'm{i}', f'poi:{i % N_POIS}', None, f'dest:{i % 180}', f'C{i % 55:02d}'))
    db.executemany('INSERT INTO memory_entries VALUES(?,?)', memories)
    db.executemany('INSERT INTO memory_geo_links VALUES(?,?,?,?,?)', links)
    db.executemany('INSERT INTO trips VALUES(?)', [(f't{i}',) for i in range(250)])
    relations = []
    for i in range(100):
        relations.append(('country', f'country:C{i % 70:02d}', int(i % 3 == 0), int(i % 4 == 0), now))
    for i in range(N_POIS):
        if i % 3 == 0 or i % 5 == 0:
            relations.append(('reference_poi', f'poi:{i}', int(i % 3 == 0), int(i % 5 == 0), now))
    # PRIMARY KEY requires unique IDs per subject kind; keep latest deterministic row.
    unique = {(r[0], r[1]): r for r in relations}
    db.executemany('INSERT INTO geo_entity_user_relations VALUES(?,?,?,?,?)', unique.values())
    visits = []
    for i in range(120):
        kind = 'poi' if i < 80 else ('place' if i < 105 else 'country')
        sid = f'poi:{i}' if kind == 'poi' else (f'dest:{i % 180}' if kind == 'place' else f'country:C{i % 55:02d}')
        visits.append((f'v{i}', kind, sid, 'manual', now - i * day, now, now, None))
    db.executemany('INSERT INTO patch5_visit_records VALUES(?,?,?,?,?,?,?,?)', visits)
    db.commit()
    db.execute('ANALYZE')
    return db, now


HOME_AGGREGATE = '''SELECT
  (SELECT COUNT(*) FROM memory_entries),
  (SELECT COUNT(*) FROM memory_entries WHERE entry_date_time >= ?1),
  (SELECT COUNT(*) FROM trips),
  (SELECT STRFTIME('%Y-%m',entry_date_time/1000,'unixepoch','localtime') FROM memory_entries
     GROUP BY 1 ORDER BY COUNT(*) DESC,1 DESC LIMIT 1),
  (SELECT COUNT(DISTINCT DATE(entry_date_time/1000,'unixepoch','localtime')) FROM memory_entries WHERE entry_date_time >= ?2),
  (SELECT g.country_iso2 FROM memory_geo_links g JOIN memory_entries m ON m.id=g.memory_id
     GROUP BY g.country_iso2 ORDER BY COUNT(*) DESC,g.country_iso2 ASC LIMIT 1)'''


def benchmark_recovery_probe():
    db = sqlite3.connect(':memory:')
    db.executescript("""
      CREATE TABLE patch5_operation_journal(
        id TEXT NOT NULL PRIMARY KEY,
        kind TEXT NOT NULL,
        state TEXT NOT NULL,
        idempotency_key TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        inverse_json TEXT,
        error_code TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        completed_at INTEGER
      );
    """)
    now = int(time.time() * 1000)
    rows = [
        (f'op:{i}', 'fixture', 'completed', f'key:{i}', '{}', now, now)
        for i in range(100_000)
    ]
    rows.append(('op:pending', 'fixture', 'prepared', 'key:pending', '{}', now, now))
    db.executemany(
        'INSERT INTO patch5_operation_journal(id,kind,state,idempotency_key,payload_json,created_at,updated_at) VALUES(?,?,?,?,?,?,?)',
        rows,
    )
    db.commit()
    active_states = "'created','prepared','executing','filesStaged','databaseCommitted','committed','undoPending','undoing','recoveryRequired'"
    probe = f"SELECT 1 FROM patch5_operation_journal WHERE state IN ({active_states}) LIMIT 1"

    for _ in range(8):
        db.execute(probe).fetchone()
    before = stats(samples(lambda: db.execute(probe).fetchone()))
    before_plan = [row[3] for row in db.execute('EXPLAIN QUERY PLAN ' + probe)]

    db.execute(
        "CREATE INDEX idx_patch5_operation_recovery_state "
        "ON patch5_operation_journal(state) "
        f"WHERE state IN ({active_states})"
    )
    db.execute('ANALYZE')
    for _ in range(8):
        db.execute(probe).fetchone()
    after = stats(samples(lambda: db.execute(probe).fetchone()))
    after_plan = [row[3] for row in db.execute('EXPLAIN QUERY PLAN ' + probe)]
    db.close()
    return before, after, before_plan, after_plan

def verify_relation_merge_latest_wins():
    db = sqlite3.connect(':memory:')
    db.execute('''CREATE TABLE geo_entity_user_relations(
      subject_kind TEXT NOT NULL,subject_id TEXT NOT NULL,
      is_favorite INTEGER NOT NULL,is_planned INTEGER NOT NULL,updated_at INTEGER NOT NULL,
      PRIMARY KEY(subject_kind,subject_id)) WITHOUT ROWID''')
    sql = """INSERT INTO geo_entity_user_relations
      (subject_kind,subject_id,is_favorite,is_planned,updated_at)
      VALUES(?,?,?,?,?)
      ON CONFLICT(subject_kind,subject_id) DO UPDATE SET
        is_favorite=CASE WHEN excluded.updated_at>=updated_at
                         THEN excluded.is_favorite ELSE is_favorite END,
        is_planned=CASE WHEN excluded.updated_at>=updated_at
                        THEN excluded.is_planned ELSE is_planned END,
        updated_at=MAX(updated_at,excluded.updated_at)"""
    db.execute(sql,('reference_poi','poi:test',1,1,100))
    db.execute(sql,('reference_poi','poi:test',0,0,200))
    row=db.execute('SELECT is_favorite,is_planned,updated_at FROM geo_entity_user_relations').fetchone()
    assert row==(0,0,200), row
    db.execute(sql,('reference_poi','poi:test',1,1,150))
    row2=db.execute('SELECT is_favorite,is_planned,updated_at FROM geo_entity_user_relations').fetchone()
    assert row2==(0,0,200), row2
    print('relation_merge_latest_wins: PASS newer false overrides stale true; older import cannot resurrect state')
    db.close()


def main():
    verify_relation_merge_latest_wins()
    db, now = build_db()
    now_dt = dt.datetime.fromtimestamp(now / 1000)
    month_start = int(dt.datetime(now_dt.year, now_dt.month, 1).timestamp() * 1000)
    thirty_days = now - 29 * 86_400_000

    separate = [
        ('SELECT COUNT(*) FROM memory_entries', ()),
        ('SELECT COUNT(*) FROM memory_entries WHERE entry_date_time>=?', (month_start,)),
        ('SELECT COUNT(*) FROM trips', ()),
        ('''SELECT STRFTIME('%Y-%m',entry_date_time/1000,'unixepoch','localtime') FROM memory_entries GROUP BY 1 ORDER BY COUNT(*) DESC,1 DESC LIMIT 1''', ()),
        ('''SELECT COUNT(DISTINCT DATE(entry_date_time/1000,'unixepoch','localtime')) FROM memory_entries WHERE entry_date_time>=?''', (thirty_days,)),
        ('''SELECT g.country_iso2 FROM memory_geo_links g JOIN memory_entries m ON m.id=g.memory_id GROUP BY g.country_iso2 ORDER BY COUNT(*) DESC,g.country_iso2 ASC LIMIT 1''', ()),
    ]

    def run_separate():
        return [db.execute(sql, args).fetchone() for sql, args in separate]

    def run_aggregate():
        return db.execute(HOME_AGGREGATE, (month_start, thirty_days)).fetchone()

    # Warm before measuring.
    for _ in range(8):
        run_separate(); run_aggregate()

    home_old = stats(samples(run_separate))
    home_new = stats(samples(run_aggregate))

    def benchmark_overlay(id_count: int):
        ids = [f'poi:{i}' for i in range(id_count)]
        marks = ','.join('?' for _ in ids)
        relation_sql = f"""SELECT subject_id,is_favorite,is_planned FROM geo_entity_user_relations
          WHERE subject_kind='reference_poi' AND subject_id IN ({marks})"""
        visit_sql = f"""SELECT subject_id,MAX(visited_at) FROM patch5_visit_records
          WHERE subject_kind='poi' AND subject_id IN ({marks}) AND deleted_at IS NULL GROUP BY subject_id"""
        memory_sql = f"""SELECT g.reference_poi_stable_id,MAX(m.entry_date_time) FROM memory_geo_links g
          JOIN memory_entries m ON m.id=g.memory_id WHERE g.reference_poi_stable_id IN ({marks}) GROUP BY g.reference_poi_stable_id"""

        numbered = ','.join(f'(?{i+2})' for i in range(len(ids)))
        visit_param = f'?{len(ids)+2}'
        correlated_sql = f"""WITH wanted(subject_id) AS (VALUES {numbered})
          SELECT w.subject_id,
                 COALESCE(r.is_favorite,0) AS is_favorite,
                 COALESCE(r.is_planned,0) AS is_planned,
                 COALESCE(r.updated_at,0) AS relation_updated_at,
                 NULLIF(MAX(
                   COALESCE((SELECT MAX(v.visited_at) FROM patch5_visit_records v
                             WHERE v.subject_kind={visit_param}
                               AND v.subject_id=w.subject_id
                               AND v.deleted_at IS NULL),0),
                   COALESCE((SELECT MAX(m.entry_date_time)
                             FROM memory_geo_links g
                             JOIN memory_entries m ON m.id=g.memory_id
                             WHERE g.reference_poi_stable_id=w.subject_id),0)
                 ),0) AS visited_at
          FROM wanted w
          LEFT JOIN geo_entity_user_relations r
            ON r.subject_kind=?1 AND r.subject_id=w.subject_id"""

        def run_overlay_separate():
            db.execute(relation_sql, ids).fetchall()
            db.execute(visit_sql, ids).fetchall()
            db.execute(memory_sql, ids).fetchall()

        correlated_args = ['reference_poi', *ids, 'poi']

        def run_overlay_correlated():
            db.execute(correlated_sql, correlated_args).fetchall()

        for _ in range(8):
            run_overlay_separate(); run_overlay_correlated()
        return (
            stats(samples(run_overlay_separate)),
            stats(samples(run_overlay_correlated)),
            correlated_sql,
            correlated_args,
        )

    def fmt(name, data):
        print(f"{name}: median={data['median_ms']:.3f} ms p95={data['p95_ms']:.3f} ms n={data['iterations']}")

    print(f'home_invocations: production_snapshot_separate={len(separate)} aggregate=1 pre_refactor_dashboard=10 rows={N_MEMORIES}')
    fmt('home_separate', home_old)
    fmt('home_aggregate', home_new)
    last_sql = None
    last_args = None
    for id_count in (170, N_POIS):
        overlay_old, overlay_new, overlay_sql, overlay_args = benchmark_overlay(id_count)
        print(f'overlay_invocations: separate=3 joined=1 ids={id_count}')
        fmt(f'overlay_separate_{id_count}', overlay_old)
        fmt(f'overlay_joined_{id_count}', overlay_new)
        last_sql, last_args = overlay_sql, overlay_args
    print('overlay_query_plan_500:')
    for row in db.execute('EXPLAIN QUERY PLAN ' + last_sql, last_args):
        print('  ' + row[3])

    country_sql = '''WITH wanted(subject_id,memory_country_iso2) AS (VALUES (?2,?3))
      SELECT w.subject_id,COALESCE(r.is_favorite,0),COALESCE(r.is_planned,0),
             COALESCE(r.updated_at,0),
             NULLIF(MAX(
               COALESCE((SELECT MAX(v.visited_at) FROM patch5_visit_records v
                         WHERE v.subject_kind=?4 AND v.subject_id=w.subject_id
                           AND v.deleted_at IS NULL),0),
               COALESCE((SELECT MAX(m.entry_date_time) FROM memory_geo_links g
                         JOIN memory_entries m ON m.id=g.memory_id
                         WHERE g.country_iso2=w.memory_country_iso2),0)
             ),0)
      FROM wanted w LEFT JOIN geo_entity_user_relations r
        ON r.subject_kind=?1 AND r.subject_id=w.subject_id'''
    country_args = ['country', 'country:C00', 'C00', 'country']
    country_row = db.execute(country_sql, country_args).fetchone()
    print(f'country_identity_overlay: subject={country_row[0]} favorite={country_row[1]} planned={country_row[2]} visited_at={country_row[4]} memory_key=C00')

    # Country-only memories intentionally use a non-destination anchor in the
    # destination column while Country visited evidence remains keyed by ISO2.
    # They must color the Country but never inflate visited-City counts.
    anchor_ts = now + 1234
    db.execute('INSERT INTO memory_entries VALUES(?,?)', ('country-anchor', anchor_ts))
    db.execute(
        'INSERT INTO memory_geo_links VALUES(?,?,?,?,?)',
        ('country-anchor', None, None, 'country:C99', 'C99'),
    )
    destination_ids = {
        row[0]
        for row in db.execute(
            "SELECT DISTINCT destination_stable_id FROM memory_geo_links "
            "WHERE destination_stable_id NOT LIKE 'country:%'"
        )
    }
    assert 'country:C99' not in destination_ids
    anchor_row = db.execute(
        country_sql,
        ['country', 'country:C99', 'C99', 'country'],
    ).fetchone()
    assert anchor_row[4] == anchor_ts
    print('country_memory_anchor: country:C99 excluded_from_destination_set=true country_visited=true')
    print('country_identity_query_plan:')
    for row in db.execute('EXPLAIN QUERY PLAN ' + country_sql, country_args):
        print('  ' + row[3])

    # Historical reference-POI links remain on old stable IDs across a catalog
    # redirect. Runtime resolves the canonical+alias identity set and must query
    # all of those IDs in one indexed read instead of rewriting user history.
    redirect_memory_ts = now + 2345
    db.execute('INSERT INTO memory_entries VALUES(?,?)', ('poi-redirect-memory', redirect_memory_ts))
    db.execute(
        'INSERT INTO memory_geo_links VALUES(?,?,?,?,?)',
        ('poi-redirect-memory', 'poi:old', None, 'dest:1', 'C01'),
    )
    poi_alias_ids = ['poi:new', 'poi:old']
    poi_marks = ','.join('?' for _ in poi_alias_ids)
    poi_memory_list_sql = f'''SELECT m.id FROM memory_entries m WHERE m.id IN (
      SELECT memory_id FROM memory_geo_links INDEXED BY idx_memory_geo_reference
       WHERE reference_poi_stable_id IN ({poi_marks})
      UNION
      SELECT memory_id FROM memory_geo_links INDEXED BY idx_memory_geo_user_poi
       WHERE user_poi_id IN ({poi_marks})
    ) ORDER BY m.entry_date_time DESC'''
    poi_memory_args = [*poi_alias_ids, *poi_alias_ids]
    poi_memory_ids = [row[0] for row in db.execute(poi_memory_list_sql, poi_memory_args)]
    assert 'poi-redirect-memory' in poi_memory_ids
    poi_count_sql = f'''SELECT subject_id,COUNT(*) AS cnt FROM (
      SELECT reference_poi_stable_id AS subject_id FROM memory_geo_links
       WHERE reference_poi_stable_id IN ({poi_marks})
      UNION ALL
      SELECT user_poi_id AS subject_id FROM memory_geo_links
       WHERE user_poi_id IN ({poi_marks})
    ) WHERE subject_id IS NOT NULL GROUP BY subject_id'''
    poi_count_args = [*poi_alias_ids, *poi_alias_ids]
    raw_redirect_counts = dict(db.execute(poi_count_sql, poi_count_args).fetchall())
    canonical_redirect_count = sum(raw_redirect_counts.get(identity, 0) for identity in poi_alias_ids)
    assert canonical_redirect_count >= 1
    print(f'poi_redirect_memory: canonical=poi:new aliases=2 list_found=true merged_count={canonical_redirect_count}')
    print('poi_redirect_memory_list_plan:')
    for row in db.execute('EXPLAIN QUERY PLAN ' + poi_memory_list_sql, poi_memory_args):
        print('  ' + row[3])
    print('poi_redirect_memory_count_plan:')
    for row in db.execute('EXPLAIN QUERY PLAN ' + poi_count_sql, poi_count_args):
        print('  ' + row[3])

    recovery_before, recovery_after, recovery_before_plan, recovery_after_plan = benchmark_recovery_probe()
    print('startup_recovery_probe: rows=100001 pending=1')
    fmt('startup_recovery_before_index', recovery_before)
    fmt('startup_recovery_after_index', recovery_after)
    print('startup_recovery_plan_before:')
    for line in recovery_before_plan:
        print('  ' + line)
    print('startup_recovery_plan_after:')
    for line in recovery_after_plan:
        print('  ' + line)
    db.close()


if __name__ == '__main__':
    main()
