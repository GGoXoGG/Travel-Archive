#!/usr/bin/env python3
"""Static release gate for country/destination localization data paths.

No Flutter/Dart SDK is required. The gate validates packaged geo locale parity
and non-visual service/provider contracts. Presentation/layout behavior is
intentionally outside this patch and is left to the dedicated UI patch.
"""
from __future__ import annotations

import re
import hashlib
import json
import sqlite3
from contextlib import closing
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCALES = ('en', 'tr', 'de', 'fr', 'es', 'pt', 'it', 'ru', 'ja', 'zh', 'ko')
CORE = ROOT / 'android/geo_seed/src/main/assets/geo_core.db'
COUNTRY_DART = ROOT / 'lib/core/data/country_display_names.dart'


def locale_db(locale: str) -> Path:
    if locale == 'en':
        return ROOT / 'android/geo_seed/src/main/assets/geo_locale_en.db'
    return ROOT / f'android/geo_locale_{locale}/src/main/assets/geo_locale_{locale}.db'


def fail(message: str) -> None:
    raise SystemExit(f'FAIL: {message}')


def fetch_ids(db: sqlite3.Connection, table: str, column: str) -> set[int]:
    return {row[0] for row in db.execute(f'SELECT {column} FROM {table}')}


def validate_catalog_rows(country_rows, destination_rows) -> None:
    for kind, rows in (("country", country_rows), ("destination", destination_rows)):
        ids = [row[0] for row in rows]
        identities = [row[1] for row in rows]
        if not rows or len(set(ids)) != len(ids) or len(set(identities)) != len(identities):
            fail(f'{kind}: empty or duplicate runtime identities')
        if any(not isinstance(value, str) or not value.strip() for value in identities):
            fail(f'{kind}: blank runtime identity')
    if any(re.fullmatch(r'[A-Z]{2}', iso2) is None for _, iso2 in country_rows):
        fail('country: invalid ISO2 identity')


def validate_localized_rows(rows, expected_ids, label):
    names = dict(rows)
    if len(names) != len(rows) or set(names) != expected_ids:
        fail(f'{label}: localization identity coverage mismatch or duplicate')
    if any(not isinstance(value, str) or not value.strip() for value in names.values()):
        fail(f'{label}: blank localized name')
    return names


def validate_packaged_file(path, metadata):
    if path.stat().st_size != metadata['bytes'] or hashlib.sha256(path.read_bytes()).hexdigest() != metadata['sha256']:
        fail(f'{path.name}: shipped artifact differs from release manifest')


def main() -> None:
    if not CORE.exists():
        fail(f'missing geo core: {CORE}')
    manifest = json.loads((CORE.parent / 'geo_seed_manifest.json').read_text())
    validate_packaged_file(CORE, manifest['files']['geo_core.db'])
    with closing(sqlite3.connect(f'file:{CORE}?mode=ro', uri=True)) as core:
        country_rows = core.execute('SELECT id, iso2 FROM countries ORDER BY iso2').fetchall()
        destination_rows = core.execute('SELECT id, stable_id FROM destinations ORDER BY id').fetchall()
    country_ids = {row[0] for row in country_rows}
    destination_ids = {row[0] for row in destination_rows}
    # The runtime catalog includes countries AND territories. Localization
    # covers precisely that shipped universe, not a political country count.
    validate_catalog_rows(country_rows, destination_rows)

    names_by_locale: dict[str, tuple[dict[int, str], dict[int, str]]] = {}
    for locale in LOCALES:
        path = locale_db(locale)
        if not path.exists():
            fail(f'missing locale DB for {locale}: {path}')
        with closing(sqlite3.connect(f'file:{path}?mode=ro', uri=True)) as db:
            country_names = validate_localized_rows(
                db.execute('SELECT country_id, name FROM country_names').fetchall(), country_ids, f'{locale} countries')
            destination_names = validate_localized_rows(
                db.execute('SELECT destination_id, name FROM destination_names').fetchall(), destination_ids, f'{locale} destinations')
        names_by_locale[locale] = (country_names, destination_names)

    # Strong regression probes for the exact class of leakage reported in UI.
    iso_to_id = {iso2: cid for cid, iso2 in country_rows}
    stable_to_id = {stable: did for did, stable in destination_rows}
    probes = {
        'zh': ('土耳其', '安卡拉', '伊斯坦堡'),
        'ja': ('トルコ', 'アンカラ', 'イスタンブール'),
        'ko': ('터키', '앙카라', '이스탄불'),
        'ru': ('Турция', 'Анкара', 'Стамбул'),
        'tr': ('Türkiye', 'Ankara', 'İstanbul'),
    }
    for locale, expected in probes.items():
        countries, destinations = names_by_locale[locale]
        actual = (
            countries[iso_to_id['TR']],
            destinations[stable_to_id['tr:ankara']],
            destinations[stable_to_id['tr:istanbul']],
        )
        if actual != expected:
            fail(f'{locale}: regression probe mismatch: {actual!r} != {expected!r}')

    text = COUNTRY_DART.read_text(encoding='utf-8')
    dart_locales = re.findall(r"^  '([a-z]+)': <String, String>\{", text, re.M)
    if tuple(dart_locales) != LOCALES:
        fail(f'country fallback locales mismatch: {dart_locales}')
    for locale in LOCALES:
        match = re.search(
            rf"  '{locale}': <String, String>\{{(.*?)\n  \}},",
            text,
            re.S,
        )
        if match is None:
            fail(f'country fallback map missing: {locale}')
        encoded_entries = dict(
            re.findall(r"^    '([A-Z]{2})': '((?:\\.|[^'])*)',", match.group(1), re.M)
        )
        entries = {
            iso2: value.replace("\\'", "'").replace('\\\\', '\\')
            for iso2, value in encoded_entries.items()
        }
        if set(entries) != {iso2 for _, iso2 in country_rows}:
            fail(f'{locale}: country fallback ISO2 universe differs from runtime catalog')
        countries, _ = names_by_locale[locale]
        expected_entries = {
            iso2: countries[country_id].strip()
            for country_id, iso2 in country_rows
        }
        if entries != expected_entries:
            mismatches = [
                iso2
                for iso2 in expected_entries
                if entries.get(iso2) != expected_entries[iso2]
            ]
            fail(f'{locale}: country fallback diverges from geo DB: {mismatches[:8]}')

    localized_service = (ROOT / 'lib/core/services/localized_content_service.dart').read_text(encoding='utf-8')
    for required in (
        'String countryDisplayName(Country country, Locale locale) => country.name;',
        'Future<String> resolvePoiDisplayName(Poi poi, Locale locale) async =>',
        'return _nonEmpty(place?.name) ?? _nonEmpty(fallbackName) ?? placeId;',
        'countryDisplayNameByCode(',
    ):
        if required not in localized_service:
            fail(f'LocalizedContentService contract missing: {required}')

    search = (ROOT / 'lib/app/providers/search_providers.dart').read_text(encoding='utf-8')
    forbidden_search_literals = (
        "SearchSuggestion(query: 'Paris'",
        "SearchSuggestion(query: 'Tokyo'",
        "SearchSuggestion(query: 'Istanbul'",
        "SearchSuggestion(query: 'Rome'",
    )
    for literal in forbidden_search_literals:
        if literal in search:
            fail(f'hardcoded localized search suggestion remains: {literal}')
    for stable_id in ('fr:paris', 'jp:tokyo', 'tr:istanbul'):
        if stable_id not in search:
            fail(f'localized popular destination stable-id missing: {stable_id}')

    # Validate current ownership boundaries, not retired service implementations.
    # Historical snapshot names belong to user data; active catalog names come
    # from the worker and synchronous ISO2 fallback comes from the parity-checked
    # table above. The previous feed/gallery/dashboard source snippets no longer
    # exist in VNext and cannot establish the localization contract.
    geography = (ROOT / 'lib/app/providers/geographic_providers.dart').read_text(encoding='utf-8')
    for required in ('ref.watch(resolvedAppLocaleProvider).languageCode',
                     'ref.watch(geoPackageManagerProvider).activate(locale)',
                     'activation: await ref.watch(geoActivationProvider.future)'):
        if required not in geography:
            fail(f'active locale-to-worker ownership missing: {required}')
    for required in ('ref.watch(popularSearchDestinationsProvider)',
                     'repository.immutableDestinationsByIds('):
        if required not in search:
            fail(f'catalog-backed popular suggestion contract missing: {required}')

    if re.search(r'SearchSuggestion\(\s*query:\s*destination\.name', search) is None:
        fail('popular search suggestions bypass localized catalog names')

    travel_source = (ROOT / 'lib/features/travel_book_v2/application/travel_book_source_service.dart').read_text(encoding='utf-8')
    travel_country = (ROOT / 'lib/features/travel_book_v2/domain/travel_book_country_localization.dart').read_text(encoding='utf-8')
    if 'TravelBookCountryLocalization.countryDisplayName(' not in travel_source:
        fail('Travel Book country labels bypass the content-locale resolver')
    for required in ('required String localeTag', '_languageFallback(localeTag)',
                     'localizedCountryDisplayNames[languageCode]?[normalizedCode]'):
        if required not in travel_country:
            fail(f'Travel Book content-locale fallback contract missing: {required}')

    # Canonical country/destination display names must not be baked into the
    # non-visual provider/service layer. Presentation is intentionally excluded
    # from this infrastructure-only patch.
    forbidden_display_literals = re.compile(
        r"(['\"])(Turkey|Ankara|Istanbul|İstanbul|Paris|Tokyo|Rome|Barcelona|Kyoto|Munich|Germany|France|Spain|Italy|Russia|Japan|China)\1"
    )
    scan_roots = (ROOT / 'lib/app/providers', ROOT / 'lib/core/services')
    offenders: list[str] = []
    for scan_root in scan_roots:
        for path in scan_root.rglob('*.dart'):
            text = path.read_text(encoding='utf-8')
            source = '\n'.join(line.split('//', 1)[0] for line in text.splitlines())
            if forbidden_display_literals.search(source):
                offenders.append(str(path.relative_to(ROOT)))
    if offenders:
        fail(f'hardcoded country/destination display literals remain in data paths: {offenders[:8]}')

    print(
        'PASS: geo localization data contracts '
        f'({len(LOCALES)} locales, {len(country_ids)} countries, '
        f'{len(destination_ids)} destinations; no blanks/parity gaps)'
    )


if __name__ == '__main__':
    main()
