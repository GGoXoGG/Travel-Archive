#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

# Check the Dart source and test files tracked by the checkout.
mapfile -d '' -t dart_files < <(
  git ls-files -z -- '*.dart' | while IFS= read -r -d '' path; do
    case "$path" in
      lib/*|test/*|integration_test/*|tool/*)
        [[ -f "$path" ]] && printf '%s\0' "$path"
        ;;
    esac
  done
)

if (( ${#dart_files[@]} == 0 )); then
  echo "No tracked Dart files found on the production/test delivery surface." >&2
  exit 2
fi

dart format --output=none --set-exit-if-changed "${dart_files[@]}"
