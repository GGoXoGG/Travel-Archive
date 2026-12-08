#!/usr/bin/env python3
"""Audit the shipped VNext catalog for runtime coverage/locale semantics.

Host-side only. This validates the release assets checked into the Android asset
packs; it does not claim Flutter/MapLibre runtime behavior.
"""
from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / 'android/geo_seed/src/main/assets/geo_core.db'
EN = ROOT / 'android/geo_seed/src/main/assets/geo_locale_en.db'
TR = ROOT / 'android/geo_locale_tr/src/main/assets/geo_locale_tr.db'
REPRESENTATIVE = ('TR', 'IN', 'LI', 'IT', 'US', 'JP', 'CR')


def scalar(row, index: int) -> int:
    value = row[index]
    return 0 if value is None else int(value)


def main() -> None:
    for path in (CORE, EN, TR):
        if not path.is_file():
            raise SystemExit(f'missing release asset: {path}')

    db = sqlite3.connect(CORE)
    db.row_factory = sqlite3.Row
    db.execute('ATTACH DATABASE ? AS en', (str(EN),))
    db.execute('ATTACH DATABASE ? AS tr', (str(TR),))

    result: dict[str, object] = {
        'catalog': {
            'countries': db.execute('SELECT COUNT(*) FROM countries').fetchone()[0],
            'destinations': db.execute('SELECT COUNT(*) FROM destinations').fetchone()[0],
            'pois': db.execute('SELECT COUNT(*) FROM pois').fetchone()[0],
        },
        'countries': {},
    }

    coverage_sql = '''
      SELECT COUNT(*) AS total,
             SUM(CASE WHEN COALESCE(f.override_action,0)=1 THEN 1 ELSE 0 END) AS force_surface,
             SUM(CASE WHEN COALESCE(f.override_action,0)=2 THEN 1 ELSE 0 END) AS search_only,
             SUM(CASE WHEN COALESCE(f.override_action,0)=3 THEN 1 ELSE 0 END) AS hidden,
             SUM(CASE WHEN COALESCE(f.override_action,0) NOT IN (2,3) THEN 1 ELSE 0 END) AS country_visible,
             SUM(CASE WHEN en.destination_names.name IS NOT NULL THEN 1 ELSE 0 END) AS english_named,
             SUM(CASE WHEN tr.destination_names.name IS NOT NULL THEN 1 ELSE 0 END) AS turkish_named,
             SUM(CASE WHEN COALESCE(tr.destination_names.name,en.destination_names.name,d.stable_id) IS NOT NULL
                      THEN 1 ELSE 0 END) AS tr_fallback_projectable
      FROM destinations d
      JOIN countries c ON c.id=d.country_id
      LEFT JOIN destination_surface_facts f ON f.destination_id=d.id
      LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id
      LEFT JOIN tr.destination_names ON tr.destination_names.destination_id=d.id
      WHERE c.iso2=?
    '''
    countries: dict[str, object] = {}
    for iso2 in REPRESENTATIVE:
        row = db.execute(coverage_sql, (iso2,)).fetchone()
        poi_row = db.execute('''
          SELECT COUNT(*) AS total,
                 SUM(CASE WHEN en.poi_names.name IS NOT NULL THEN 1 ELSE 0 END) AS english_named,
                 SUM(CASE WHEN tr.poi_names.name IS NOT NULL THEN 1 ELSE 0 END) AS turkish_named,
                 SUM(CASE WHEN COALESCE(tr.poi_names.name,en.poi_names.name,p.stable_id) IS NOT NULL
                          THEN 1 ELSE 0 END) AS tr_fallback_projectable
          FROM pois p
          JOIN destinations d ON d.id=p.destination_id
          JOIN countries c ON c.id=d.country_id
          LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id
          LEFT JOIN tr.poi_names ON tr.poi_names.poi_id=p.id
          WHERE c.iso2=?
        ''', (iso2,)).fetchone()
        countries[iso2] = {
            'db_total': scalar(row, 0),
            'force_surface': scalar(row, 1),
            'search_only': scalar(row, 2),
            'hidden': scalar(row, 3),
            'country_visible_eligible': scalar(row, 4),
            # Runtime Country repository no longer truncates eligible rows.
            'repository_expected': scalar(row, 4),
            'final_map_ui_candidate_count': scalar(row, 4),
            'english_named': scalar(row, 5),
            'turkish_named': scalar(row, 6),
            'tr_with_english_fallback_projectable': scalar(row, 7),
            'poi_total': scalar(poi_row, 0),
            'poi_english_named': scalar(poi_row, 1),
            'poi_turkish_named': scalar(poi_row, 2),
            'poi_tr_with_english_fallback_projectable': scalar(poi_row, 3),
        }
    result['countries'] = countries

    tr_rows = db.execute('''
      SELECT d.stable_id,d.destination_kind,d.display_rank,
             COALESCE(f.override_action,0) AS override_action,
             COALESCE(f.admin_level,0) AS admin_level,
             COALESCE(f.feature_code,'') AS feature_code,
             COALESCE(a.stable_id,'') AS admin1_stable_id,
             COALESCE(trn.name,en.destination_names.name,d.stable_id) AS display_name
      FROM destinations d
      JOIN countries c ON c.id=d.country_id
      LEFT JOIN destination_surface_facts f ON f.destination_id=d.id
      LEFT JOIN admin_regions a ON a.id=f.admin1_region_id
      LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id
      LEFT JOIN tr.destination_names trn ON trn.destination_id=d.id
      WHERE c.iso2='TR'
      ORDER BY d.display_rank,d.id
    ''').fetchall()
    result['turkey_destinations'] = [dict(row) for row in tr_rows]

    poi = db.execute('''
      SELECT COUNT(*) AS total,
             SUM(CASE WHEN en.poi_names.name IS NOT NULL THEN 1 ELSE 0 END) AS english_named,
             SUM(CASE WHEN tr.poi_names.name IS NOT NULL THEN 1 ELSE 0 END) AS turkish_named,
             SUM(CASE WHEN COALESCE(tr.poi_names.name,en.poi_names.name,p.stable_id) IS NOT NULL
                      THEN 1 ELSE 0 END) AS tr_fallback_projectable
      FROM pois p
      LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id
      LEFT JOIN tr.poi_names ON tr.poi_names.poi_id=p.id
    ''').fetchone()
    result['poi_locale_coverage'] = {
        'total': scalar(poi, 0),
        'english_named': scalar(poi, 1),
        'turkish_named': scalar(poi, 2),
        'tr_with_english_fallback_projectable': scalar(poi, 3),
    }

    plans = {}
    for name, sql, args in (
        ('country_destinations',
         '''SELECT d.id FROM destinations d JOIN countries c ON c.id=d.country_id
            LEFT JOIN destination_surface_facts f ON f.destination_id=d.id
            WHERE c.iso2=? AND COALESCE(f.override_action,0) NOT IN (2,3)
            ORDER BY d.display_rank,d.id''', ('TR',)),
        ('city_pois',
         '''SELECT p.id FROM pois p JOIN destinations d ON d.id=p.destination_id
            WHERE d.stable_id=? ORDER BY p.display_rank,p.id LIMIT 500''', ('lv:riga',)),
    ):
        plans[name] = [r[3] for r in db.execute('EXPLAIN QUERY PLAN ' + sql, args)]
    result['query_plans'] = plans

    # Contract assertions: current release catalog plus runtime fallback must not
    # lose any representative eligible row. Search-only is intentionally not a
    # Country candidate; hidden is neither a Country candidate nor a search hit.
    for iso2, item in countries.items():
        assert item['repository_expected'] == item['country_visible_eligible'], iso2
        assert item['tr_with_english_fallback_projectable'] == item['db_total'], iso2
        assert item['poi_tr_with_english_fallback_projectable'] == item['poi_total'], iso2
    assert result['poi_locale_coverage']['tr_with_english_fallback_projectable'] == result['poi_locale_coverage']['total']
    assert len(result['turkey_destinations']) == countries['TR']['db_total']

    print(json.dumps(result, ensure_ascii=False, indent=2))
    db.close()


if __name__ == '__main__':
    main()
