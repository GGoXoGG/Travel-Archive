#!/usr/bin/env bash
set -euo pipefail

artifact=${1:?usage: tool/check_release_size.sh <release-aab> [report-path]}
report=${2:-package-size.txt}
baseline_file=${PATCH5_SIZE_BASELINE_FILE:-.ci/release_size_baseline_bytes}
threshold_percent=${PATCH5_SIZE_REGRESSION_PERCENT:-5}

if [[ ! -f "$artifact" ]]; then
  echo "release artifact not found: $artifact" >&2
  exit 2
fi

if [[ ! "$threshold_percent" =~ ^[0-9]+$ ]]; then
  echo "release size threshold must be a non-negative integer: $threshold_percent" >&2
  exit 2
fi

bytes=$(stat --format='%s' "$artifact")
{
  echo "release_artifact=$artifact"
  echo "release_aab_bytes=$bytes"
  echo "threshold_percent=$threshold_percent"
  echo "largest_aab_entries:"
  unzip -l "$artifact" | awk 'NR > 3 && NF >= 4 && $4 !~ /^-+$/ { print $1 " " $4 }' | sort -nr | head -30
} > "$report"

if [[ ! -f "$baseline_file" ]]; then
  echo "baseline=missing ($baseline_file; release comparison cannot be skipped)" >> "$report"
  echo "release size baseline is missing: $baseline_file" >&2
  exit 1
fi

baseline=$(tr -d '[:space:]' < "$baseline_file")
if [[ ! "$baseline" =~ ^[0-9]+$ ]] || [[ "$baseline" -eq 0 ]]; then
  echo "baseline=invalid ($baseline_file; release comparison cannot be skipped)" >> "$report"
  echo "release size baseline is invalid: $baseline_file" >&2
  exit 1
fi

limit=$((baseline + (baseline * threshold_percent / 100)))
echo "baseline_bytes=$baseline" >> "$report"
echo "allowed_bytes=$limit" >> "$report"
if (( bytes > limit )); then
  echo "release AAB grew from $baseline to $bytes bytes (limit $limit)" >&2
  exit 1
fi
