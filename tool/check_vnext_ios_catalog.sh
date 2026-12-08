#!/bin/sh
set -eu

configuration=${1:-Release}
catalog_dir=${2:-}

case "$configuration" in
  Release|Profile) ;;
  *) exit 0 ;;
esac

if [ -z "$catalog_dir" ] || [ ! -d "$catalog_dir" ]; then
  echo "VNext iOS catalog directory is missing: $catalog_dir" >&2
  exit 1
fi

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 "$project_dir/tool/prepare_vnext_release_catalog.py" "$catalog_dir"
