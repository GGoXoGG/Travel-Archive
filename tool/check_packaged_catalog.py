#!/usr/bin/env python3
"""Verify the catalog files inside a standalone APK or an iOS app bundle."""

import argparse
from collections import Counter
import csv
from hashlib import file_digest
import json
from pathlib import Path
from zipfile import BadZipFile, ZipFile


INVENTORY = Path(__file__).resolve().parents[1] / 'docs/catalog/catalog-files.tsv'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('package', type=Path)
    args = parser.parse_args()

    try:
        with INVENTORY.open(encoding='utf-8', newline='') as inventory:
            rows = list(csv.DictReader(inventory, delimiter='\t'))
        counts = Counter(row['type'] for row in rows)
        if counts != {'database': 12, 'runtime_manifest': 11}:
            raise ValueError('Catalog inventory must contain 12 databases and 11 manifests')
        files = {row['file'] for row in rows}
        if len(files) != len(rows) or any(Path(name).name != name for name in files):
            raise ValueError('Catalog inventory contains duplicate or invalid file names')

        package = args.package
        if package.suffix == '.apk':
            with ZipFile(package) as apk:
                members = Counter(apk.namelist())
                for row in rows:
                    member = f'assets/{row["file"]}'
                    if members[member] != 1:
                        raise ValueError(f'Expected exactly one APK entry at {member}')
                    with apk.open(member) as data:
                        verify_file(row, apk.getinfo(member).file_size, data)
        elif package.suffix == '.app' and package.is_dir():
            for row in rows:
                path = package / 'GeoVNext' / row['file']
                with path.open('rb') as data:
                    verify_file(row, path.stat().st_size, data)
        else:
            raise ValueError('Pass a standalone .apk or an iOS .app directory')
    except (BadZipFile, KeyError, OSError, ValueError) as error:
        parser.exit(1, f'Packaged catalog verification failed: {error}\n')

    print(json.dumps({'package': str(package), 'verified_sha256': len(rows), **counts}, indent=2))


def verify_file(row, size, data):
    if size != int(row['bytes']) or file_digest(data, 'sha256').hexdigest() != row['sha256']:
        raise ValueError(f'Catalog inventory mismatch for {row["file"]}')


if __name__ == '__main__':
    main()
