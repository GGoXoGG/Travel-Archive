#!/usr/bin/env python3
"""Generate a small, reproducible CycloneDX SBOM from checked-in manifests."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path


PACKAGE_START = re.compile(r"^  ([A-Za-z0-9_.+-]+):$")
VERSION = re.compile(r"^    version: \"?([^\"\n]+)\"?$")
GRADLE_PLUGIN = re.compile(r"id\(\"([^\"]+)\"\) version \"([^\"]+)\"")


def dart_components(lock_path: Path) -> list[dict[str, object]]:
    components: list[dict[str, object]] = []
    current_name: str | None = None
    current_version: str | None = None

    for line in lock_path.read_text(encoding="utf-8").splitlines():
        start = PACKAGE_START.match(line)
        if start:
            if current_name and current_version:
                components.append(component("dart", current_name, current_version))
            current_name = start.group(1)
            current_version = None
            continue
        version = VERSION.match(line)
        if version and current_name:
            current_version = version.group(1)

    if current_name and current_version:
        components.append(component("dart", current_name, current_version))
    return components


def component(ecosystem: str, name: str, version: str) -> dict[str, object]:
    return {
        "type": "library",
        "bom-ref": f"pkg:{ecosystem}/{name}@{version}",
        "name": name,
        "version": version,
        "purl": f"pkg:{ecosystem}/{name}@{version}",
    }


def gradle_components(settings_path: Path) -> list[dict[str, object]]:
    return [
        component("maven", match.group(1), match.group(2))
        for match in GRADLE_PLUGIN.finditer(settings_path.read_text(encoding="utf-8"))
    ]


def vendored_components(manifest_path: Path) -> list[dict[str, object]]:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    components: list[dict[str, object]] = []
    for library in manifest["libraries"]:
        name = library["name"]
        version = library["version"]
        components.append(
            {
                "type": "library",
                "bom-ref": f"file:{library['file']}#{library['sha256']}",
                "name": name,
                "version": version,
                "hashes": [{"alg": "SHA-256", "content": library["sha256"]}],
                "licenses": [{"license": {"id": library["license"]}}],
            }
        )
    return components


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path("."))
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root = args.root.resolve()

    components = (
        dart_components(root / "pubspec.lock")
        + gradle_components(root / "android/settings.gradle.kts")
        + vendored_components(root / "assets/globe/vendor/manifest.json")
    )
    components.sort(key=lambda item: str(item["bom-ref"]))
    document = {
        "bomFormat": "CycloneDX",
        "specVersion": "1.5",
        "serialNumber": "urn:uuid:memory-map-patch6-reproducible",
        "version": 1,
        "metadata": {
            "component": {
                "type": "application",
                "name": "Memory Map",
                "version": "1.0.0",
            }
        },
        "components": components,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(document, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
