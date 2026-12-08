import contextlib
import io
import json
import shutil
import hashlib
import importlib.util
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('geo_contract', ROOT / 'tool/check_geo_ui_localization_contracts.py')
geo = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(geo)


class ReleaseLocalizationContractTest(unittest.TestCase):
    def test_country_territory_universe_is_not_a_political_magic_number(self):
        geo.validate_catalog_rows([(1, 'TR'), (2, 'GL')], [(1, 'tr:ankara')])

    def test_empty_duplicate_or_malformed_catalog_fails(self):
        for countries in [[], [(1, 'TR'), (1, 'GL')], [(1, 'TR'), (2, 'TR')], [(1, '')], [(1, 'Turkey')]]:
            with self.subTest(countries=countries), self.assertRaises(SystemExit):
                geo.validate_catalog_rows(countries, [(1, 'tr:ankara')])

    def test_coverage_rejects_missing_extra_duplicate_and_blank_localized_rows(self):
        for rows in [[(1, 'Türkiye')], [(1, 'Türkiye'), (2, 'Grönland'), (3, 'extra')],
                     [(1, 'Türkiye'), (1, 'duplicate'), (2, 'Grönland')],
                     [(1, 'Türkiye'), (2, ' ')]]:
            with self.subTest(rows=rows), self.assertRaises(SystemExit):
                geo.validate_localized_rows(rows, {1, 2}, 'tr')
        self.assertEqual(geo.validate_localized_rows([(1, 'Türkiye'), (2, 'Grönland')], {1, 2}, 'tr')[2], 'Grönland')

    def test_manifest_rejects_truncated_or_changed_artifact(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'geo_core.db'
            path.write_bytes(b'catalog')
            metadata = {'bytes': 7, 'sha256': hashlib.sha256(b'catalog').hexdigest()}
            geo.validate_packaged_file(path, metadata)
            for bad in [b'c', b'changed']:
                path.write_bytes(bad)
                with self.assertRaises(SystemExit):
                    geo.validate_packaged_file(path, metadata)

    def test_shipped_eleven_locale_packs_and_sync_fallback_match(self):
        geo.main()


class TranslationQualityRegressionTest(unittest.TestCase):
    def test_reviewed_native_copy_passes_but_english_and_new_unreviewed_variants_fail(self):
        spec = importlib.util.spec_from_file_location('quality', ROOT / 'tool/check_ui_translation_quality.py')
        quality = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(quality)
        quality.main()
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory)
            for source in (ROOT / 'lib/l10n').glob('app_*.arb'):
                shutil.copy2(source, target / source.name)
            quality.L10N = target
            for locale, key, value in [
                ('ja', 'travelBookPreviewTitle', 'Travel book'),
                ('ja', 'commonCancel', '旅行ブック'),
                ('de', 'travelBookFieldQuote', 'Zitat'),
                ('tr', 'aboutPoweredByFlutter', ''),
            ]:
                file = target / f'app_{locale}.arb'
                original = file.read_text()
                data = json.loads(original)
                data[key] = value
                file.write_text(json.dumps(data, ensure_ascii=False))
                with self.subTest(locale=locale, key=key), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
                    quality.main()
                file.write_text(original)


if __name__ == '__main__':
    unittest.main()
