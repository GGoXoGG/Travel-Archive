#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
defines=${1:-"$root/tool/release_defines.production.json"}

python3 "$root/tool/check_release_defines.py" "$defines"
[[ -f "$root/android/key.properties" ]] || {
  echo "android/key.properties with the production upload key is required." >&2
  exit 2
}

cd "$root"
# Store bundles MUST be multi-ABI. Do not add --target-platform (or
# --analyze-size, which forces a single target platform): with a single
# Flutter target some plugins still ship armeabi-v7a/x86_64 .so files, Play
# then serves those splits without libflutter.so/libapp.so and the app crashes
# on launch for those devices (flutter/flutter#192530).
flutter build appbundle \
  --release \
  --dart-define-from-file="$defines"

python3 "$root/tool/verify_aab_abis.py" \
  "$root/build/app/outputs/bundle/release/app-release.aab"
