#!/usr/bin/env bash
# Time folders with many generated entries on a private X server. Pass more
# than one executable to compare builds under the same conditions.
set -euo pipefail
cd "$(dirname "$0")"
binaries=("$@")
[[ $# -gt 0 ]] || binaries=(./RattleFiles)
for tool in xvfb-run xdotool python3; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
temp=$(mktemp -d "${TMPDIR:-/tmp}/rattle-latency.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
export HOME="$temp" XDG_DATA_HOME="$temp/share" XDG_CONFIG_HOME="$temp/config"
export XDG_CACHE_HOME="$temp/cache" XDG_RUNTIME_DIR="$temp/run"
export GDK_BACKEND=x11 GTK_THEME=Adwaita GDK_SCALE=1 GSETTINGS_BACKEND=memory
export GIO_USE_VFS=local NO_AT_BRIDGE=1 LANG=C.UTF-8
mkdir -p "$temp"/{config,empty}
mkdir -m 700 "$temp/run"
python3 - "$temp" <<'MAKE'
import os, sys
kinds = ['txt', 'jpg.txt', 'log', 'pdf', 'rs', 'zip', 'md', 'csv']
for count in (10000, 100000):
    folder = os.path.join(sys.argv[1], f'n{count}')
    os.mkdir(folder)
    for i in range(count):
        path = os.path.join(folder, f'ملف {i:06}.{kinds[i % 8]}' if i % 10 == 0 else f'entry-{i * 7919 % count:06}.{kinds[i % 8]}')
        if i % 50 == 0:
            os.mkdir(path)
        else:
            os.close(os.open(path, os.O_CREAT | os.O_WRONLY))
            os.utime(path, (1700000000 + i * 37 % 9999999,) * 2)
MAKE
for binary in "${binaries[@]}"; do
    echo "$(basename "$binary")"
    xvfb-run -a -s '-screen 0 1440x960x24 -nolisten tcp' \
        python3 tests/latency.py "$(realpath "$binary")" "$temp/empty" "$temp/n10000" "$temp/n100000"
done
