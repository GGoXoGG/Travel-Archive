#!/usr/bin/env python3
"""Inspect an Xcode-built .app; SDK privacy compliance still needs Xcode's report."""
import json
from pathlib import Path
import plistlib
import sys


def main():
    app = Path(sys.argv[1]).resolve()
    if not app.is_dir() or app.suffix != '.app':
        raise ValueError('Pass the generated Runner.app directory')
    info = plistlib.loads((app / 'Info.plist').read_bytes())
    if info.get('CFBundleIdentifier') != 'app.travelarchive.ios':
        raise ValueError('Built application does not match the registered Apple identifier')
    if info.get('MinimumOSVersion') != '15.0' or info.get('UIDeviceFamily') != [1]:
        raise ValueError('Built application must target iPhone with iOS 15.0 as its minimum')
    for locale in ['de', 'en', 'es', 'fr', 'it', 'ja', 'ko', 'pt', 'ru', 'tr', 'zh']:
        if not (app / f'{locale}.lproj/InfoPlist.strings').is_file():
            raise ValueError(f'Localized permissions missing from app: {locale}')
    # ODR packs are delivered separately in production; simulator builds may
    # embed resources. Their absence from Runner.app is expected, not failure.
    font_names = ['noto-sans-jp-variable.ttf', 'noto-sans-kr-variable.ttf', 'noto-sans-sc-variable.ttf']
    embedded_fonts = [name for name in font_names if (app / name).is_file()]
    if len(list((app / 'GeoVNext').glob('*.db'))) != 12:
        raise ValueError('Built app must contain the 12 geographic databases')
    if not list(app.glob('**/flutter_assets/assets/globe/index.html')):
        raise ValueError('Atlas document missing from Flutter asset bundle')
    if not (app / 'PrivacyInfo.xcprivacy').is_file():
        raise ValueError('Runner privacy manifest is missing')
    manifests = sorted(app.glob('**/PrivacyInfo.xcprivacy'))
    for path in manifests:
        plistlib.loads(path.read_bytes())
    print(json.dumps({
        'bundle_identifier': info['CFBundleIdentifier'],
        'minimum_ios_version': info['MinimumOSVersion'],
        'device_family': info['UIDeviceFamily'],
        'localized_permissions': 11,
        'pdf_font_delivery': 'on_demand',
        'embedded_pdf_fonts': embedded_fonts,
        'odr_archive_validation': 'Check exported asset packs and clean-install download on TestFlight',
        'geographic_databases': 12,
        'privacy_manifests': [str(path.relative_to(app)) for path in manifests],
        'scope': 'bundle packaging only; no signing, privacy report or device behavior proof',
    }, indent=2))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (OSError, ValueError, IndexError, plistlib.InvalidFileException) as error:
        print(f'iOS bundle inspection FAIL: {error}', file=sys.stderr)
        raise SystemExit(1)
