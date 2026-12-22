# Shared helpers for the GUI tests. Source this file, create fixtures inside
# $HOME, then call `session` with a heredoc. Everything lives in a disposable
# home on a private X server. Set KEEP=1 to keep the folder for inspection.
set -euo pipefail
binary=$(realpath "${1:-$(dirname "$0")/RattleFiles}")
[[ -x $binary ]] || { echo 'Build the application first.' >&2; exit 1; }
for tool in xvfb-run xdotool timeout import magick; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
export LIB=$(realpath "${BASH_SOURCE[0]}")
temp=$(mktemp -d "${TMPDIR:-/tmp}/rattle-gui.XXXXXXXX")
[[ -n ${KEEP:-} ]] && echo "Keeping $temp" || trap 'rm -rf -- "$temp"' EXIT
export HOME="$temp" XDG_DATA_HOME="$temp/share" XDG_CONFIG_HOME="$temp/config"
export XDG_CACHE_HOME="$temp/cache" XDG_RUNTIME_DIR="$temp/run" TMPDIR="$temp"
export GDK_BACKEND=x11 GTK_THEME=Adwaita GDK_SCALE=1 G_DEBUG=fatal-criticals
export GSETTINGS_BACKEND=memory GIO_USE_VFS=local NO_AT_BRIDGE=1 LANG=C.UTF-8
mkdir -p "$temp"/{Desktop,Documents,Music,Downloads,Pictures,Videos,config}
mkdir -m 700 "$temp/run"
mkdir -p "$temp/config/rattle-files"
printf 'sort=0\ndescending=0\n' >"$temp/config/rattle-files/appearance.conf"

session() {
    { sed -n '/^# --- inside ---$/,$p' "$LIB"; cat; } >"$temp/session.sh"
    timeout "${LIMIT:-90}" xvfb-run -a -s '-screen 0 1440x960x24 -nolisten tcp' bash "$temp/session.sh" "$binary"
}
return 0
# --- inside ---
set -euo pipefail
binary=$1
cd "$HOME"
set -E
trap 'code=$?; trap - ERR; echo "Failed: $BASH_COMMAND (lines $LINENO ${BASH_LINENO[*]} of the session)" >&2; [[ -n ${SHOT:-} ]] && import -window root "$SHOT"; exit $code' ERR
trap 'kill ${app:-} 2>/dev/null || true' EXIT
start() {
    "$binary" "$@" &
    app=$!
    win=$(xdotool search --onlyvisible --sync --pid "$app" --name 'Rattle Files' | head -1)
    xdotool windowfocus --sync "$win"
    sleep .6
}
stop() { key ctrl+q; wait "$app"; app=; }
# xdotool holds Alt for the function keys. Their X keycodes avoid that.
key() {
    local keys=() k
    for k in "$@"; do
        if [[ $k =~ ^(.*\+)?F([0-9]+)$ ]]; then k=${BASH_REMATCH[1]}$((BASH_REMATCH[2] + (BASH_REMATCH[2] > 10 ? 84 : 66))); fi
        keys+=("$k")
    done
    xdotool key "${keys[@]}"; sleep "${PAUSE:-.25}"
}
typed() { xdotool type --delay 15 "$1"; sleep .3; }
at() { xdotool mousemove --window "$win" "$1" "$2"; }
click() { at "$1" "$2"; xdotool click "${3:-1}"; sleep .3; }
double() { at "$1" "$2"; xdotool click --repeat 2 --delay 80 1; sleep .5; }
title() { xdotool getwindowname "$win"; }
in_folder() {
    for _ in {1..40}; do kill -0 "$app" || return 1; [[ $(title) == "$1 — Rattle Files" ]] && return 0; sleep .1; done
    echo "Expected the folder $1, found: $(title)" >&2; return 1
}
go() { key ctrl+l; typed "$1"; key Return; sleep .35; }
until_true() {
    for _ in {1..100}; do if "$@" 2>/dev/null; then return 0; fi; sleep .1; done
    echo "Timed out: $*" >&2; return 1
}
missing() { [[ ! -e $1 && ! -L $1 ]]; }
dialog() { timeout 8 xdotool search --onlyvisible --sync --name "^$1\$" | head -1; }
answer() { local d; d=$(dialog "$1"); xdotool windowfocus --sync "$d"; sleep .15; xdotool key "${2:-Return}"; sleep .5; xdotool windowfocus "$win"; sleep .15; }
drag() {
    at "$1" "$2"; xdotool mousedown 1; sleep .12
    for i in {1..12}; do at "$(($1+($3-$1)*i/12))" "$(($2+($4-$2)*i/12))"; [[ ${5:-} == ctrl && $i == 6 ]] && xdotool keydown ctrl; sleep .03; done
    sleep .15; xdotool mouseup 1; sleep .15
    [[ ${5:-} == ctrl ]] && xdotool keyup ctrl
    sleep .4
}
rename_to() {
    key F2; local d; d=$(dialog Rename); xdotool windowfocus --sync "$d"; sleep .15
    xdotool key ctrl+a; xdotool type --delay 10 "$1"; xdotool key Return; sleep .5; xdotool windowfocus "$win"; sleep .1
}
pixel() { import -window "$win" png:- | magick - -format "%[hex:p{$1,$2}]" info:; }
passed() { echo "$1 passed"; }
