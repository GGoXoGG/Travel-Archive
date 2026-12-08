#!/usr/bin/env bash
set -euo pipefail

usage='usage: tool/inspect_patch6_release_artifacts.sh <signed-apk> <aab|--apk-only> [report]'
apk=${1:?$usage}
aab=${2:?$usage}
report=${3:-patch6_release_artifact_inspection.txt}
artifacts=("$apk")
if [[ "$aab" != --apk-only ]]; then
  artifacts+=("$aab")
fi

for artifact in "${artifacts[@]}"; do
  [[ -f "$artifact" ]] || { echo "missing artifact: $artifact" >&2; exit 2; }
  unzip -tqq "$artifact"
done

build_tools=${ANDROID_HOME:-"${ANDROID_SDK_ROOT:-}"}/build-tools
apksigner=$(find "$build_tools" -type f -name apksigner -perm -111 2>/dev/null | sort -V | tail -1)
zipalign=$(find "$build_tools" -type f -name zipalign -perm -111 2>/dev/null | sort -V | tail -1)
aapt=$(find "$build_tools" -type f -name aapt -perm -111 2>/dev/null | sort -V | tail -1)
readelf=${READELF:-}
if [[ -z "$readelf" ]]; then
  readelf=$(command -v llvm-readelf || command -v readelf || true)
fi

[[ -n "$apksigner" && -n "$zipalign" && -n "$aapt" && -n "$readelf" ]] || {
  echo "Android build-tools (apksigner, zipalign, aapt) and readelf are required." >&2
  exit 2
}

native_tmp=$(mktemp -d)
trap 'rm -rf "$native_tmp"' EXIT
native_libraries_checked=0

verify_native_elf_page_alignment() {
  local artifact=$1
  local index=0
  local entry
  local extracted
  local alignment
  local found_load_segment
  local native_entries=()

  while IFS= read -r entry; do
    [[ -n "$entry" ]] && native_entries+=("$entry")
  done < <(unzip -Z1 "$artifact" | grep -E '(^|/)lib/[^/]+/[^/]+\.so$' || true)

  for entry in "${native_entries[@]}"; do
    # Google Play's 16 KiB compatibility requirement applies to 64-bit
    # devices. A 32-bit armeabi-v7a compatibility slice may legitimately use
    # 4 KiB LOAD alignment and must not create a false release-gate failure.
    case "$entry" in
      */lib/arm64-v8a/*|*/lib/x86_64/*|lib/arm64-v8a/*|lib/x86_64/*) ;;
      *) continue ;;
    esac
    extracted="$native_tmp/${index}.so"
    unzip -p "$artifact" "$entry" > "$extracted"
    found_load_segment=false
    while IFS= read -r alignment; do
      [[ -n "$alignment" ]] || continue
      found_load_segment=true
      if (( alignment < 0x4000 )); then
        echo "16 KiB incompatible ELF LOAD alignment $alignment in $artifact:$entry" >&2
        exit 1
      fi
    done < <("$readelf" -lW "$extracted" | awk '/^[[:space:]]*LOAD[[:space:]]/ {print $NF}')
    if [[ "$found_load_segment" != true ]]; then
      echo "could not inspect ELF LOAD segments in $artifact:$entry" >&2
      exit 1
    fi
    native_libraries_checked=$((native_libraries_checked + 1))
    index=$((index + 1))
  done
}

"$apksigner" verify --verbose "$apk"
"$zipalign" -c -P 16 4 "$apk"

for artifact in "${artifacts[@]}"; do
  checked_before=$native_libraries_checked
  verify_native_elf_page_alignment "$artifact"
  if (( native_libraries_checked == checked_before )); then
    echo "no 64-bit native library found in $artifact" >&2
    exit 1
  fi
  entries=$(unzip -Z1 "$artifact")
  if grep -Eqi '(^|/)(integration_test|test\.dart|vmservice|observatory)(/|$)' <<<"$entries"; then
    echo "debug or integration-test content found in $artifact" >&2
    exit 1
  fi
  if unzip -p "$artifact" | strings -a | grep -Ei \
    'AIza[0-9A-Za-z_-]{30,}|AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----[[:space:]]+[A-Za-z0-9+/]{32,}' \
    > /dev/null; then
    echo "high-confidence private credential shape found in $artifact" >&2
    exit 1
  fi
done

manifest=$({ "$aapt" dump xmltree "$apk" AndroidManifest.xml; } || true)
if grep -Eqi 'debuggable.*(0xffffffff|true)' <<<"$manifest"; then
  echo "release APK is debuggable" >&2
  exit 1
fi
for required in 'allowBackup' 'usesCleartextTraffic' 'dataExtractionRules' 'networkSecurityConfig'; do
  grep -q "$required" <<<"$manifest" || {
    echo "release manifest lacks $required" >&2
    exit 1
  }
done

{
  echo "apk=$apk"
  echo "apk_sha256=$(sha256sum "$apk" | awk '{print $1}')"
  echo "apk_size_bytes=$(stat --format='%s' "$apk")"
  if [[ "$aab" != --apk-only ]]; then
    echo "aab=$aab"
    echo "aab_sha256=$(sha256sum "$aab" | awk '{print $1}')"
    echo "aab_size_bytes=$(stat --format='%s' "$aab")"
  fi
  echo "native_64_bit_libraries_16k_elf_checked=$native_libraries_checked"
  echo "permissions:"
  "$aapt" dump permissions "$apk"
} > "$report"

echo "Patch 6 release artifact inspection passed: $report"
