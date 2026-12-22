#!/usr/bin/env bash
# Copy, move, conflict and undo rules between disposable filesystems. The
# filesystems are private tmpfs mounts in an unprivileged user namespace.
set -euo pipefail
cd "$(dirname "$0")"
command -v unshare >/dev/null || { echo 'Missing unshare' >&2; exit 1; }
temp=$(mktemp -d "${TMPDIR:-/tmp}/rattle-transfer.XXXXXXXX")
trap 'chmod -R u+rwX "$temp" 2>/dev/null; rm -rf -- "$temp"' EXIT
mkdir -p "$temp"/{home,disk,full}
ENTRY=check_transfer OUTPUT="$temp/check" ./build.sh >/dev/null
unshare -Urm --propagation private bash -se -- "$temp" "$(id -u)" "$(id -g)" <<'TEST'
set -euo pipefail
temp=$1; uid=$2; gid=$3
mount -t tmpfs -o size=700m tmpfs "$temp/home"
mount -t tmpfs -o size=700m tmpfs "$temp/disk"
mount -t tmpfs -o size=4m tmpfs "$temp/full"
export HOME="$temp/home" XDG_DATA_HOME="$temp/home/share" GIO_USE_VFS=local TZ=UTC LANG=C.UTF-8
mkdir "$temp/home/share" "$temp/home/files"
export RATTLE_TEST_DIR="$temp/home/files" RATTLE_TEST_DISK="$temp/disk" RATTLE_TEST_FULL="$temp/full"
# A nested namespace drops the capabilities that would bypass permissions.
as_user() { unshare -U --map-user="$uid" --map-group="$gid" "$@"; }
timeout 120 bash -c "$(declare -f as_user); uid=$uid; gid=$gid; as_user '$temp/check'"
[[ -z $(find "$temp/disk" "$temp/full" -name '.rattle-files-[0-9]*') ]]
head -c 200000000 /dev/urandom >"$temp/home/files/crash.bin"
sum=$(sha256sum <"$temp/home/files/crash.bin")
coproc app { RATTLE_TEST_CRASH="$temp/home/files/crash.bin" exec stdbuf -oL "$temp/check"; }
read -r line <&"${app[0]}"; [[ $line == moving ]]
kill -9 "$app_PID"; wait "$app_PID" 2>/dev/null || true
[[ $(sha256sum <"$temp/home/files/crash.bin") == "$sum" && ! -e $temp/disk/crash.bin ]]
echo 'Interruption during a move passed'
TEST
