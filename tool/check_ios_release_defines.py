#!/usr/bin/env python3
"""Validate the actual Flutter defines consumed by an iOS release/archive."""
from __future__ import annotations

import base64
import binascii
import os
from pathlib import Path
import re
import sys

from check_release_defines import validate

ROOT = Path(__file__).resolve().parents[1]


def requires_validation(environment: dict[str, str]) -> bool:
    configuration = environment.get('CONFIGURATION', '').lower()
    return (configuration == 'release' or configuration.startswith('release-')
            or environment.get('FLUTTER_BUILD_MODE', '').lower() == 'release'
            or environment.get('ACTION', '').lower() == 'install')


def release_errors(environment: dict[str, str], pubspec: str) -> list[str]:
    if not requires_validation(environment):
        return []
    encoded = environment.get('DART_DEFINES', '').strip()
    if not encoded:
        return ['release/archive requires production DART_DEFINES']
    values: dict[str, str] = {}
    try:
        for token in encoded.split(','):
            entry = base64.b64decode(token, validate=True).decode('utf-8')
            key, separator, value = entry.partition('=')
            if not separator or not key or key in values:
                return ['malformed or duplicate DART_DEFINES entry']
            values[key] = value
    except (binascii.Error, UnicodeDecodeError, ValueError):
        return ['DART_DEFINES must be valid base64 UTF-8 key=value entries']
    errors = validate(values)
    version = re.search(r'(?m)^version:\s*([^+\s]+)\+(\d+)\s*$', pubspec)
    if version is None:
        errors.append('pubspec.yaml version must use x.y.z+build form')
    else:
        for key, expected in [('TRAVEL_ARCHIVE_VERSION_NAME', version.group(1)),
                              ('TRAVEL_ARCHIVE_BUILD_NUMBER', version.group(2))]:
            if values.get(key) != expected:
                errors.append(f'{key} must match pubspec.yaml')
        for setting, key in [('FLUTTER_BUILD_NAME', 'TRAVEL_ARCHIVE_VERSION_NAME'),
                             ('FLUTTER_BUILD_NUMBER', 'TRAVEL_ARCHIVE_BUILD_NUMBER')]:
            if environment.get(setting) and environment[setting] != values.get(key):
                errors.append(f'{setting} must match {key}')
    return errors


def main() -> int:
    environment = dict(os.environ)
    if not requires_validation(environment):
        print('iOS production define gate: non-release build, skipped.')
        return 0
    errors = release_errors(environment, (ROOT / 'pubspec.yaml').read_text())
    if errors:
        # Never print the encoded payload, values, tokens, or private URLs.
        for error in errors:
            print(f'iOS release define error: {error}', file=sys.stderr)
        return 1
    print('iOS production release defines PASS')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
