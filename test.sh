#!/usr/bin/env bash
# Exercise only generated files and the test user's isolated desktop Trash.
set -euo pipefail
cd "$(dirname "$0")"
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
mkdir -p "$temp/home/.local/share"
ENTRY=check OUTPUT="$temp/check" ./build.sh
export HOME="$temp/home" XDG_DATA_HOME="$temp/home/.local/share"
export XDG_CONFIG_HOME="$temp/home/.config" XDG_CACHE_HOME="$temp/home/.cache"
export RATTLE_TEST_DIR="$temp/home/files"
export GIO_USE_VFS=local
"$temp/check"
test -s "$XDG_DATA_HOME/Trash/files/صور جميلة.txt"
echo "Trash recovery file located in the isolated test directory."
