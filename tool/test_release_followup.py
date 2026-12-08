"""Negative regression tests for the updated pre-release source gates."""
import base64
import unittest
import check_ios_release_defines as ios
import check_travel_book_patch1_static_contracts as book
from vnext_static_source_audit import assert_no_legacy_runtime


class ReleaseFollowupTest(unittest.TestCase):
    def test_debug_does_not_require_production_metadata(self):
        self.assertEqual(ios.release_errors({'CONFIGURATION': 'Debug'}, ''), [])

    def test_release_and_archive_fail_closed(self):
        for env in [{'CONFIGURATION': 'Release'}, {'ACTION': 'install'},
                    {'CONFIGURATION': 'Release-prod'}, {'FLUTTER_BUILD_MODE': 'release'}]:
            with self.subTest(env=env):
                self.assertTrue(ios.release_errors(env, 'version: 1.0.0+1'))

    def test_valid_actual_defines_and_version_mismatch(self):
        values = {'TRAVEL_ARCHIVE_VERSION_NAME': '1.0.0', 'TRAVEL_ARCHIVE_BUILD_NUMBER': '1',
                  'TRAVEL_ARCHIVE_WEBSITE_URL': 'https://travelarchive.app/',
                  'TRAVEL_ARCHIVE_PRIVACY_EMAIL': 'privacy@travelarchive.app',
                  'TRAVEL_ARCHIVE_SUPPORT_EMAIL': 'support@travelarchive.app'}
        encoded = ','.join(base64.b64encode(f'{k}={v}'.encode()).decode() for k,v in values.items())
        env = {'CONFIGURATION': 'Release', 'DART_DEFINES': encoded}
        self.assertEqual(ios.release_errors(env, 'version: 1.0.0+1'), [])
        self.assertTrue(ios.release_errors(env, 'version: 1.0.1+1'))
        self.assertTrue(ios.release_errors({**env, 'FLUTTER_BUILD_NUMBER': '2'}, 'version: 1.0.0+1'))
        self.assertTrue(ios.release_errors({**env, 'DART_DEFINES': encoded + ',' + encoded.split(',')[0]}, 'version: 1.0.0+1'))
        self.assertTrue(ios.release_errors({**env, 'DART_DEFINES': '!!!'}, 'version: 1.0.0+1'))

    def test_geo_comments_and_compatibility_metadata_are_allowed(self):
        assert_no_legacy_runtime("// OpenTripMap\nconst oldProvider = 'opentripmap';")

    def test_geo_actual_provider_regression_is_rejected(self):
        for code in ["final service = OpenTripMap();", "const host='https://api.opentripmap.com';", 'items.take(20)']:
            with self.subTest(code=code), self.assertRaises(AssertionError):
                assert_no_legacy_runtime(code)

    def test_current_book_contracts_pass(self):
        self.assertFalse([c.name for c in book.collect_checks() if not c.ok])

    def test_book_regressions_are_rejected(self):
        for needle in ['_invariants.validate(', 'firstUsablePath([photo.thumbnailPath, photo.localPath])',
                       'photoDecodeWidth.clamp(1, 4096)', 'if (requireResolvedMedia)']:
            with self.subTest(needle=needle):
                changed = []
                def mutated(path):
                    source = book.read(path)
                    if needle in source:
                        changed.append(path)
                    return source.replace(needle, 'REMOVED_CONTRACT')
                checks = book.collect_checks(mutated)
                self.assertTrue(changed)
                self.assertTrue(any(not c.ok for c in checks))


if __name__ == '__main__':
    unittest.main()
