#!/usr/bin/env python3
"""Fail-closed validation for Travel Archive production release defines."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from urllib.parse import urlparse


REQUIRED_KEYS = {
    "TRAVEL_ARCHIVE_VERSION_NAME",
    "TRAVEL_ARCHIVE_BUILD_NUMBER",
    "TRAVEL_ARCHIVE_WEBSITE_URL",
    "TRAVEL_ARCHIVE_PRIVACY_EMAIL",
    "TRAVEL_ARCHIVE_SUPPORT_EMAIL",
}


def _website_url(value: str) -> bool:
    parsed = urlparse(value)
    return (parsed.scheme == "https" and parsed.netloc == "travelarchive.app"
            and parsed.path in ("", "/") and not parsed.query and not parsed.fragment)


def validate(values: object) -> list[str]:
    if not isinstance(values, dict):
        return ["release define root must be a JSON object"]
    missing = sorted(REQUIRED_KEYS.difference(values))
    errors = [f"missing key: {key}" for key in missing]
    if missing:
        return errors

    strings = {key: values[key] for key in REQUIRED_KEYS}
    for key, value in strings.items():
        if not isinstance(value, str):
            errors.append(f"{key} must be a string")

    if errors:
        return errors

    version = strings["TRAVEL_ARCHIVE_VERSION_NAME"].strip()
    build = strings["TRAVEL_ARCHIVE_BUILD_NUMBER"].strip()
    website = strings["TRAVEL_ARCHIVE_WEBSITE_URL"].strip()
    privacy_email = strings["TRAVEL_ARCHIVE_PRIVACY_EMAIL"].strip()
    support_email = strings["TRAVEL_ARCHIVE_SUPPORT_EMAIL"].strip()

    if re.fullmatch(r"\d+\.\d+\.\d+", version) is None:
        errors.append("TRAVEL_ARCHIVE_VERSION_NAME must use semantic x.y.z form")
    if re.fullmatch(r"[1-9]\d*", build) is None:
        errors.append("TRAVEL_ARCHIVE_BUILD_NUMBER must be a positive integer")
    if not _website_url(website):
        errors.append("TRAVEL_ARCHIVE_WEBSITE_URL must be https://travelarchive.app")
    if privacy_email != "privacy@travelarchive.app":
        errors.append("TRAVEL_ARCHIVE_PRIVACY_EMAIL must be privacy@travelarchive.app")
    if support_email != "support@travelarchive.app":
        errors.append("TRAVEL_ARCHIVE_SUPPORT_EMAIL must be support@travelarchive.app")
    return errors


def _self_test() -> int:
    valid = {
        "TRAVEL_ARCHIVE_VERSION_NAME": "1.0.0",
        "TRAVEL_ARCHIVE_BUILD_NUMBER": "1",
        "TRAVEL_ARCHIVE_WEBSITE_URL": "https://travelarchive.app/",
        "TRAVEL_ARCHIVE_PRIVACY_EMAIL": "privacy@travelarchive.app",
        "TRAVEL_ARCHIVE_SUPPORT_EMAIL": "support@travelarchive.app",
    }
    if validate(valid):
        print("release define validator rejected its valid fixture", file=sys.stderr)
        return 1
    invalid = dict(valid)
    invalid["TRAVEL_ARCHIVE_WEBSITE_URL"] = "http://localhost:4321"
    invalid["TRAVEL_ARCHIVE_PRIVACY_EMAIL"] = ""
    invalid["TRAVEL_ARCHIVE_SUPPORT_EMAIL"] = ""
    if len(validate(invalid)) < 2:
        print("release define validator did not fail closed", file=sys.stderr)
        return 1
    print("Release define validator self-test PASS")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("path", nargs="?", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        return _self_test()
    if args.path is None or not args.path.is_file():
        print("production release define JSON file is required", file=sys.stderr)
        return 2
    try:
        values = json.loads(args.path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        print(f"invalid release define JSON: {error}", file=sys.stderr)
        return 2
    errors = validate(values)
    pubspec_path = Path(__file__).resolve().parents[1] / "pubspec.yaml"
    pubspec = pubspec_path.read_text(encoding="utf-8")
    version_match = re.search(r"(?m)^version:\s*([^+\s]+)\+(\d+)\s*$", pubspec)
    if version_match is None:
        errors.append("pubspec.yaml version must use x.y.z+build form")
    elif isinstance(values, dict):
        if values.get("TRAVEL_ARCHIVE_VERSION_NAME") != version_match.group(1):
            errors.append("TRAVEL_ARCHIVE_VERSION_NAME must match pubspec.yaml")
        if values.get("TRAVEL_ARCHIVE_BUILD_NUMBER") != version_match.group(2):
            errors.append("TRAVEL_ARCHIVE_BUILD_NUMBER must match pubspec.yaml")
    if errors:
        for error in errors:
            print(f"release define error: {error}", file=sys.stderr)
        return 1
    print("Production release defines PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
