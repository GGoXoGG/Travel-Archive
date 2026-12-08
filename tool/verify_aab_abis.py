#!/usr/bin/env python3
"""Release gate: every ABI present in an AAB must carry the Flutter runtime.

Google Play generates an ABI split for every ``base/lib/<abi>/`` directory it
finds. If a plugin contributes native libraries for an ABI that Flutter itself
was not built for, Play will serve that split to matching devices and the app
crashes at launch because ``libflutter.so``/``libapp.so`` are missing
(flutter/flutter#192530). This script fails the build in that situation.
"""

from __future__ import annotations

import sys
import zipfile
from collections import defaultdict

REQUIRED = ("libflutter.so", "libapp.so")
REQUIRED_ABIS = ("arm64-v8a",)


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: verify_aab_abis.py <app-release.aab>", file=sys.stderr)
        return 2
    libs: dict[str, set[str]] = defaultdict(set)
    with zipfile.ZipFile(sys.argv[1]) as aab:
        bad = aab.testzip()
        if bad is not None:
            print(f"Corrupt entry in AAB: {bad}", file=sys.stderr)
            return 1
        for name in aab.namelist():
            parts = name.split("/")
            if len(parts) == 4 and parts[1] == "lib" and parts[3].endswith(".so"):
                libs[parts[2]].add(parts[3])

    ok = True
    for abi in REQUIRED_ABIS:
        if abi not in libs:
            print(f"FAIL {abi}: ABI missing from bundle", file=sys.stderr)
            ok = False
    for abi in sorted(libs):
        missing = [lib for lib in REQUIRED if lib not in libs[abi]]
        status = "OK  " if not missing else "FAIL"
        print(f"{status} {abi}: {len(libs[abi])} libs"
              + (f", missing {', '.join(missing)}" if missing else ""))
        ok = ok and not missing
    if not ok:
        print("AAB ABI gate failed: do not upload this bundle.", file=sys.stderr)
        return 1
    print("AAB ABI gate passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
