#!/usr/bin/env bash
# Run from any directory. Optional argument: a booted iOS simulator UDID.
# No phone installation, signing, Archive or upload is performed here.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
if [[ $(uname -s) != Darwin ]]; then
  echo 'This verification requires macOS and Xcode.' >&2
  exit 2
fi
cd "$root"
logdir="$root/build/ios-audit/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$logdir"
failures=0
run_step() {
  local name=$1
  shift
  echo "Running $name"
  "$@" > "$logdir/$name.log" 2>&1
  local result=$?
  echo "$name exit=$result" | tee -a "$logdir/summary.txt"
  if [[ $result != 0 ]]; then
    failures=$((failures + 1))
    tail -n 30 "$logdir/$name.log"
  fi
  return "$result"
}
run_step xcode_version xcodebuild -version || true
run_step xcode_sdks xcodebuild -showsdks || true
run_step store_toolchain python3 -c 'import re, subprocess; version = subprocess.check_output(["xcodebuild", "-version"], text=True); sdk = subprocess.check_output(["xcrun", "--sdk", "iphoneos", "--show-sdk-version"], text=True).strip(); assert int(re.search(r"Xcode (\d+)", version).group(1)) >= 26, "Xcode 26+ required"; assert int(sdk.split(".")[0]) >= 26, "iOS 26 SDK+ required"; print("App Store toolchain version requirements PASS")' || true
run_step flutter_version flutter --version || true
run_step flutter_doctor flutter doctor -v || true
run_step devices flutter devices || true
# Fail closed instead of silently resolving newer dependency versions on Mac.
if ! run_step pub_get flutter pub get --enforce-lockfile; then
  echo "Dependency setup failed. See $logdir"
  exit 1
fi
run_step source python3 tool/check_ios_source.py --output "$logdir/source.json" || true
run_step analyze flutter analyze --no-pub || true
run_step tests flutter test --no-pub --reporter expanded || true
if run_step simulator_build flutter build ios --simulator --debug --no-pub; then
  run_step simulator_bundle python3 tool/check_ios_app_bundle.py build/ios/iphonesimulator/Runner.app || true
fi
# Compile production Swift/plugins separately from the simulator configuration.
# Release defines are consumed by the project's existing fail-closed Xcode gate.
defines="$root/tool/release_defines.production.json"
if [[ -f $defines ]]; then
  if run_step release_defines python3 tool/check_release_defines.py "$defines"; then
    if run_step release_build flutter build ios --release --no-codesign --no-pub --dart-define-from-file="$defines"; then
      run_step release_bundle python3 tool/check_ios_app_bundle.py build/ios/iphoneos/Runner.app || true
    fi
  fi
else
  echo 'Release compilation NOT VERIFIED: tool/release_defines.production.json is missing.' | tee -a "$logdir/summary.txt"
  failures=$((failures + 1))
fi
if [[ -n ${1:-} ]]; then
  run_step integration_launch flutter test integration_test/release_launch_smoke_test.dart -d "$1" --no-pub || true
  run_step integration_city flutter test integration_test/city_poi_discovery_native_test.dart -d "$1" --no-pub || true
else
  echo 'Simulator integration NOT VERIFIED: pass its UDID as the first argument.' | tee -a "$logdir/summary.txt"
fi
echo "Logs: $logdir; failed checks: $failures"
echo 'Signed archive, privacy report, TestFlight and physical iPhone checks remain required.'
[[ $failures == 0 ]]
