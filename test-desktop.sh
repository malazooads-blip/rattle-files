#!/usr/bin/env bash
# Exercise native GTK drag gestures, private Trash, path completion, mounted
# shares and nested search in a disposable home on a private X server.
set -euo pipefail
binary=$(realpath "${1:-$(dirname "$0")/RattleFiles}")
[[ -x $binary ]] || { echo 'Build the application first.' >&2; exit 1; }
for tool in xvfb-run xdotool timeout; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
export HOME="$temp" XDG_DATA_HOME="$temp/share" XDG_CONFIG_HOME="$temp/config"
export XDG_CACHE_HOME="$temp/cache" XDG_RUNTIME_DIR="$temp/run"
export GDK_BACKEND=x11 GTK_THEME=Adwaita GDK_SCALE=1 G_DEBUG=fatal-criticals
export GSETTINGS_BACKEND=memory GIO_USE_VFS=local NO_AT_BRIDGE=1 LANG=C.UTF-8
mkdir -p "$temp"/{Desktop,Documents,Music,Downloads,Pictures,Videos,Incoming,Sample/Archive,Sample/Basket}
mkdir -m 700 "$temp/run" "$temp/config"
mkdir -p "$XDG_CONFIG_HOME/rattle-files"; printf 'sort=0\ndescending=0\n' >"$XDG_CONFIG_HOME/rattle-files/appearance.conf"  # rows are clicked by position
mkdir -p "$temp/run/gvfs/smb-share:server=demo,share=Photos"
printf 'XDG_DESKTOP_DIR="$HOME/Desktop"\n' >"$temp/config/user-dirs.dirs"
printf 'first' >"$temp/Sample/One.txt"
printf 'second' >"$temp/Sample/Two.txt"
printf 'third' >"$temp/Sample/صورة ١.txt"
timeout 90s xvfb-run -a -s '-screen 0 1440x960x24 -nolisten tcp' bash -se -- "$binary" <<'TEST'
set -euo pipefail
cd "$HOME/Sample"
"$1" "$PWD" &
app=$!
trap 'kill "$app" 2>/dev/null || true' EXIT
win=$(xdotool search --onlyvisible --sync --pid "$app" --name 'Rattle Files' |head -1)
xdotool windowfocus --sync "$win"
sleep .65
drag() {
    local sx=$1 sy=$2 ex=$3 ey=$4 mode=${5:-move}
    xdotool mousemove --window "$win" "$sx" "$sy" mousedown 1
    sleep .12
    for i in {1..12}; do
        xdotool mousemove --window "$win" "$((sx+(ex-sx)*i/12))" "$((sy+(ey-sy)*i/12))"
        if [[ $mode == copy && $i == 6 ]]; then xdotool keydown ctrl; fi
        if [[ $mode == move && $i == 6 ]]; then xdotool keydown shift; fi
        sleep .04
    done
    sleep .12
    if [[ $mode == cancel ]]; then xdotool key Escape; sleep .15; fi
    xdotool mouseup 1
    sleep .16
    if [[ $mode == copy ]]; then xdotool keyup ctrl; fi
    if [[ $mode == move ]]; then xdotool keyup shift; fi
    sleep .44
}
click_file() { xdotool mousemove --window "$win" "$1" "$2" click 1; sleep .35; }
drag 322 282 315 189 cancel
test -f One.txt
test ! -f Archive/One.txt
drag 322 282 315 189 copy
cmp One.txt Archive/One.txt
drag 312 325 315 510
test "$(find . -maxdepth 1 -type f |wc -l)" -eq 3
click_file 320 282
xdotool keydown ctrl mousemove --window "$win" 320 378 click 1 keyup ctrl
sleep .16
drag 320 282 314 235
test -f Basket/One.txt
test -f "Basket/صورة ١.txt"
test ! -f One.txt
xdotool key ctrl+2
sleep .4
drag 603 186 285 190
test -f Archive/Two.txt
test ! -f Two.txt
xdotool key ctrl+1
sleep .35
drag 277 186 83 168
test -f "$HOME/Desktop/Archive/Two.txt"
echo 'List, grid, multiple files, Ctrl, Escape and Desktop passed'
drag 310 186 84 543
dialog=$(xdotool search --onlyvisible --sync --name '^Move to Trash$' |head -1)
xdotool windowfocus "$dialog" key Return
sleep .68
test ! -d Basket
test -f "$XDG_DATA_HOME"/rattle-files/Trash/item-*/files/Basket/One.txt
xdotool windowfocus "$win"
click_file 86 542
xdotool key ctrl+a
sleep .3
click_file 800 94
sleep .48
test -f "Basket/صورة ١.txt"
test ! -d "$XDG_DATA_HOME/Trash"
echo 'Private Trash and restore passed'
click_file 86 501
sleep .65
# Other mounted shares may precede the fixture.
xdotool key ctrl+f
sleep .2
xdotool type --delay 20 "server=demo,share=Photos"
sleep .4
xdotool mousemove --window "$win" 320 188 click --repeat 2 --delay 90 1
sleep .45
xdotool getwindowname "$win" |grep -q 'Photos'
echo 'Mounted share navigation passed'
xdotool key ctrl+l
sleep .18
xdotool type --delay 25 "$HOME/Sam"
sleep .4
xdotool key Tab
sleep .22
xdotool key Return
sleep .6
xdotool getwindowname "$win" |grep -q 'Sample'
xdotool key ctrl+shift+f
sleep .2
xdotool type --delay 30 'One.txt'
sleep .7
xdotool key ctrl+Return
sleep .5
xdotool getwindowname "$win" |grep -q 'Basket'
echo 'Path completion, nested search and reveal passed'
xdotool key ctrl+q
wait "$app"
trap - EXIT
TEST
