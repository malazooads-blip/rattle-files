#!/usr/bin/env bash
# Time nested name search and local copy / rename with temporary files.
set -euo pipefail
cd "$(dirname "$0")"
scratch=$(mktemp -d "${TMPDIR:-.}/rattle-bench.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
scratch=$(realpath "$scratch")
ENTRY=measure OUTPUT="$scratch/measure" ./build.sh
export RATTLE_TEST_DIR="$scratch/data" XDG_DATA_HOME="$scratch/share"
"$scratch/measure"
cmp "$RATTLE_TEST_DIR/sample.bin" "$RATTLE_TEST_DIR/dest/moved.bin"
echo 'Source and copy matched byte for byte.'
