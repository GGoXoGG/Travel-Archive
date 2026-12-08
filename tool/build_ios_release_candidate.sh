#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
defines=${1:-"$root/tool/release_defines.production.json"}
if [[ $# -gt 0 ]]; then shift; fi
python3 "$root/tool/check_release_defines.py" "$defines"
cd "$root"
exec flutter build ipa --release --dart-define-from-file="$defines" "$@"
