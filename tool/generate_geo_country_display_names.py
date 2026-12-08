#!/usr/bin/env python3
"""Generate the synchronous ISO2 -> localized country-name fallback table.

The runtime VNext geo package is authoritative. This generator mirrors the
country_names tables for all packaged UI locales so synchronous presentation
paths never need to fall back to an English snapshot while the geo repository
is still resolving.
"""
from __future__ import annotations

import sqlite3
from contextlib import closing
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / 'android/geo_seed/src/main/assets/geo_core.db'
OUTPUT = ROOT / 'lib/core/data/country_display_names.dart'
LOCALES = ('en', 'tr', 'de', 'fr', 'es', 'pt', 'it', 'ru', 'ja', 'zh', 'ko')


def locale_db(locale: str) -> Path:
    if locale == 'en':
        return ROOT / 'android/geo_seed/src/main/assets/geo_locale_en.db'
    return ROOT / f'android/geo_locale_{locale}/src/main/assets/geo_locale_{locale}.db'


def dart_string(value: str) -> str:
    return value.replace('\\', '\\\\').replace("'", "\\'")


def main() -> None:
    with closing(sqlite3.connect(f'file:{CORE}?mode=ro', uri=True)) as core:
        countries = core.execute(
            'SELECT id, iso2 FROM countries ORDER BY iso2'
        ).fetchall()
    ids_by_iso2 = {iso2: country_id for country_id, iso2 in countries}
    lines = [
        '// Generated from the packaged VNext geo locale databases.',
        '// Runtime geo projections remain authoritative; this table exists for',
        '// synchronous ISO2-only UI paths and must stay in locale-pack parity.',
        'const localizedCountryDisplayNames = <String, Map<String, String>>{',
    ]
    for locale in LOCALES:
        path = locale_db(locale)
        if not path.exists():
            raise SystemExit(f'Missing locale DB: {path}')
        with closing(sqlite3.connect(f'file:{path}?mode=ro', uri=True)) as db:
            names = dict(db.execute('SELECT country_id, name FROM country_names'))
        if set(names) != set(ids_by_iso2.values()):
            missing = sorted(set(ids_by_iso2.values()) - set(names))
            extra = sorted(set(names) - set(ids_by_iso2.values()))
            raise SystemExit(
                f'{locale}: country-name parity failed; missing={missing[:5]} extra={extra[:5]}'
            )
        lines.append(f"  '{locale}': <String, String>{{")
        for iso2, country_id in sorted(ids_by_iso2.items()):
            name = names[country_id].strip()
            if not name:
                raise SystemExit(f'{locale}: blank country name for {iso2}')
            lines.append(f"    '{iso2}': '{dart_string(name)}',")
        lines.append('  },')
    lines.append('};')
    OUTPUT.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(f'Wrote {OUTPUT} ({len(ids_by_iso2)} countries x {len(LOCALES)} locales)')


if __name__ == '__main__':
    main()
