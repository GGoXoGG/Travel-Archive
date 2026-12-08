#!/usr/bin/env bash
set -euo pipefail

# Scan only the production delivery surface. Historical investigations and
# generated workspaces intentionally remain outside this gate, but are still
# covered by the full repository audit process.
root=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/memory_map_patch6_secret_stage.XXXXXX")
report=${1:-"$root/patch6_secret_scan.json"}
trap 'rm -rf "$stage"' EXIT

mkdir -p "$stage/docs/audit/tools" "$stage/assets"
cp -a "$root/lib" "$root/android" "$root/ios" "$stage/"
cp -a "$root/assets/globe" "$stage/assets/"
cp -a "$root/pubspec.yaml" "$root/pubspec.lock" "$stage/"
cp -a "$root/docs/audit/tools/secret_pattern_scan.py" "$stage/docs/audit/tools/"
# This snapshot has no test fixtures. Reject any credential-shaped input
# without applying the full source tree's test fixture allowlist.
printf '%s\n' '{"version":1,"entries":[]}' > "$stage/docs/audit/tools/secret_scan_allowlist.json"

# Prove the scanner fails closed and never echoes a matched credential before
# trusting it as a release gate.
self_test="$stage/.scanner-self-test"
mkdir -p "$self_test"
printf '%s\n' 'const scannerFixture = "AIza0123456789abcdefghijklmnopqrstuv";' > "$self_test/fixture.dart"
set +e
python3 "$stage/docs/audit/tools/secret_pattern_scan.py" \
  "$self_test" \
  --allowlist "$stage/docs/audit/tools/secret_scan_allowlist.json" \
  > "$stage/self-test.json"
self_test_exit=$?
set -e
if [ "$self_test_exit" -ne 1 ]; then
  echo "Secret scanner self-test did not fail closed." >&2
  exit 1
fi
python3 - "$stage/self-test.json" <<'PY_SELF_TEST'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as source:
    report = json.load(source)
if (
    report.get("status") != "UNAPPROVED_FINDINGS"
    or report.get("counts", {}).get("unapproved") != 1
):
    raise SystemExit("Secret scanner self-test did not detect the fixture.")
serialized = json.dumps(report)
if "AIza012345" in serialized:
    raise SystemExit("Secret scanner self-test leaked the matched value.")
PY_SELF_TEST
rm -rf "$self_test" "$stage/self-test.json"

python3 "$stage/docs/audit/tools/secret_pattern_scan.py" \
  "$stage" \
  --allowlist "$stage/docs/audit/tools/secret_scan_allowlist.json" \
  > "$report"

python3 - "$report" <<'PY_REPORT'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as source:
    report = json.load(source)

if report.get("status") != "CLEAN":
    print("Patch 6 production-surface credential gate failed.", file=sys.stderr)
    for finding in report.get("findings", []):
        if finding.get("status") == "UNAPPROVED":
            print(
                "unapproved: {path}:{line} {pattern} {fingerprint}".format(
                    path=finding.get("path", "<unknown>"),
                    line=finding.get("line", "?"),
                    pattern=finding.get("pattern", "<unknown>"),
                    fingerprint=finding.get("sha256_prefix", "<redacted>"),
                ),
                file=sys.stderr,
            )
    sys.exit(1)

print("Patch 6 production-surface credential gate passed.")
PY_REPORT
