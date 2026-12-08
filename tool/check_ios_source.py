#!/usr/bin/env python3
"""Read-only iOS source/package checks. Never a substitute for an Xcode build."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import sqlite3

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    checks = []

    def check(name, action):
        try:
            detail = action()
            checks.append({'id': name, 'status': 'PASS', 'detail': detail})
        except Exception as error:
            checks.append({'id': name, 'status': 'FAIL', 'detail': str(error)})

    project = (ROOT / 'ios/Runner.xcodeproj/project.pbxproj').read_text()
    info = plistlib.loads((ROOT / 'ios/Runner/Info.plist').read_bytes())
    podfile = ROOT / 'ios/Podfile'

    def identifiers():
        found = re.findall(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);', project)
        expected = ['app.travelarchive.ios'] * 3 + ['app.travelarchive.ios.RunnerTests'] * 3
        assert sorted(found) == sorted(expected), found
        return found
    check('bundle_identifiers', identifiers)

    def deployment():
        versions = re.findall(r'IPHONEOS_DEPLOYMENT_TARGET = ([^;]+);', project)
        families = re.findall(r'TARGETED_DEVICE_FAMILY = ([^;]+);', project)
        assert versions == ['15.0'] * 3, versions
        assert families == ['1'] * 3, families
        assert "platform :ios, '15.0'" in podfile.read_text()
        return 'iOS 15.0 minimum, iPhone target'
    check('deployment', deployment)

    def permissions():
        keys = ['NSCameraUsageDescription', 'NSLocationWhenInUseUsageDescription',
                'NSPhotoLibraryUsageDescription', 'NSPhotoLibraryAddUsageDescription']
        assert info['CFBundleDisplayName'] == 'Travel Archive'
        assert all(info.get(key) for key in keys)
        files = list((ROOT / 'ios/Runner').glob('*.lproj/InfoPlist.strings'))
        assert len(files) == 11, len(files)
        for path in files:
            text = path.read_text()
            assert all(key in text for key in keys), path.name
            assert 'Memory Map' not in text and 'MemoryMap' not in text, path.name
            assert f'path = {path.parent.name}/InfoPlist.strings;' in project, path.parent.name + ' not in Xcode'
        assert 'InfoPlist.strings in Resources' in project
        return '4 permission keys; 11 localized permission files registered in Xcode resources'
    check('permissions_and_brand', permissions)
    check('privacy_plist', lambda: plistlib.loads((ROOT / 'ios/Runner/PrivacyInfo.xcprivacy').read_bytes()))

    def fonts():
        assert project.count('ASSET_TAGS') == 3
        for locale in ['ja', 'ko', 'zh']:
            assert f'ASSET_TAGS = (cjk_font_{locale}, );' in project
        assert 'ON_DEMAND_RESOURCES_INITIAL_INSTALL_TAGS' not in project
        native = (ROOT / 'ios/Runner/AppDelegate.swift').read_text()
        assert 'NSBundleResourceRequest(tags:' in native
        assert 'request.beginAccessingResources' in native
        assert project.count('ENABLE_ON_DEMAND_RESOURCES = YES;') == 3
        resources = ['noto-sans-jp-variable.ttf', 'noto-sans-kr-variable.ttf', 'noto-sans-sc-variable.ttf']
        size = 0
        for locale, name in zip(['ja', 'ko', 'zh'], resources):
            file = ROOT / f'android/cjk_font_{locale}/src/main/assets/{name}'
            assert file.is_file(), str(file)
            assert f'{name} in Resources' in project
            size += file.stat().st_size
        return {'on_demand_font_bytes': size, 'fonts': 3, 'initial_install': False}
    check('on_demand_cjk_fonts', fonts)

    def pods():
        for variant in ['Debug', 'Release']:
            text = (ROOT / f'ios/Flutter/{variant}.xcconfig').read_text()
            assert f'Pods-Runner.{variant.lower()}.xcconfig' in text
            assert 'Generated.xcconfig' in text
        assert 'BYPASS_PERMISSION_LOCATION_ALWAYS=1' in podfile.read_text()
        assert 'enable-swift-package-manager: false' in (ROOT / 'pubspec.yaml').read_text()
        lockfile = (ROOT / 'ios/Podfile.lock').read_text()
        checksum = hashlib.sha1(podfile.read_bytes()).hexdigest()
        assert re.search(rf'^PODFILE CHECKSUM: {checksum}$', lockfile, re.MULTILINE), (
            'Podfile.lock checksum does not match Podfile'
        )
        return 'CocoaPods lockfile matches Podfile and foreground-only location is configured'
    check('pods_configuration', pods)

    catalog = ROOT / 'ios/Runner/GeoVNext'
    def databases():
        files = list(catalog.glob('*.db'))
        assert len(files) == 12, len(files)
        for path in files:
            with sqlite3.connect(path.as_uri() + '?mode=ro', uri=True) as db:
                assert db.execute('PRAGMA quick_check').fetchall() == [('ok',)], path.name
        return '12/12 SQLite quick_check'
    check('database_integrity', databases)

    def manifests():
        count = 0
        for path in catalog.glob('*manifest.json'):
            for name, expected in json.loads(path.read_text())['files'].items():
                file = catalog / name
                assert file.stat().st_size == expected['bytes'], name + ' byte size'
                assert hashlib.sha256(file.read_bytes()).hexdigest() == expected['sha256'], name + ' hash'
                count += 1
        assert count == 12, count
        return f'{count}/12 file sizes and SHA-256 hashes'
    check('catalog_manifest_integrity', manifests)

    def webkit():
        source = (ROOT / 'lib/features/globe/presentation/globe3d_screen.dart').read_text()
        native = (ROOT / 'ios/Runner/AppDelegate.swift').read_text()
        assert 'onWebContentProcessDidTerminate:' in source
        assert 'allowingReadAccessTo: WebUri(readAccess)' in source
        assert 'getAtlasAssetLocation' in source and 'getAtlasAssetLocation' in native
        return 'Explicit local asset read scope and iOS termination callback present; runtime unverified'
    check('webkit_source_contract', webkit)

    result = {'scope': 'source-only; no Xcode, simulator, signing or device proof', 'checks': checks}
    print(json.dumps(result, indent=2, ensure_ascii=False))
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(result, indent=2, ensure_ascii=False) + '\n')
    return int(any(item['status'] == 'FAIL' for item in checks))


if __name__ == '__main__':
    raise SystemExit(main())
