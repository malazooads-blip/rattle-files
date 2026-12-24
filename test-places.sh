#!/bin/bash
set -eu
b=$(realpath "${1:-$(dirname "$0")/RattleFiles}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
export HOME="$t" XDG_CONFIG_HOME="$t/config" XDG_DATA_HOME="$t/data" XDG_CACHE_HOME="$t/cache" XDG_RUNTIME_DIR="$t/run" GDK_BACKEND=x11 GTK_THEME=Adwaita GDK_SCALE=1 G_DEBUG=fatal-criticals GSETTINGS_BACKEND=memory GIO_USE_VFS=local NO_AT_BRIDGE=1 LANG=C.UTF-8
mkdir -p "$t"/{Desktop,Documents,Music,Downloads,Pictures,Videos,Sample/Archive,Sample/.hidden/ignored,config,run}
chmod 700 "$t/run"
touch "$t/Sample/.hidden/ignored/Needle.txt" "$t/Sample/.topsecret" "$t/Sample/Test.txt"
echo ignored >"$t/Sample/.gitignore"
timeout 35 xvfb-run -a -s '-screen 0 1440x960x24 -nolisten tcp' bash -se -- "$b" <<'RUN'
set -eu
start() {
 "$1" "$HOME/Sample" &
 app=$!
 win=$(xdotool search --sync --onlyvisible --pid "$app" --name "Rattle Files"|head -1)
 xdotool windowfocus "$win"
 sleep .55
}
start "$1"
xdotool mousemove --window "$win" 310 188 click 1 key ctrl+d
sleep .45
f="$XDG_CONFIG_HOME/rattle-files/places"
grep -aq 'Sample/Archive' "$f"
xdotool mousemove --window "$win" 310 236 click 1 key ctrl+d
sleep .4
grep -aq 'Sample/Test.txt' "$f"
echo 'Pinned file and folder'
xdotool key ctrl+q
wait "$app"
start "$1"
xdotool mousemove --window "$win" 75 422 click 1
sleep .5
xdotool getwindowname "$win"|grep Archive
xdotool key alt+Left
sleep .4
xdotool mousemove --window "$win" 75 422 click 3
sleep .35
# Open in new tab and Open in new window come first, then Move up.
xdotool key Home Down Down Return
sleep .35
test "$(tr '\0' '\n' <"$f" |tail -3 |head -1)" = "$HOME/Sample/Archive"
xdotool mousemove --window "$win" 75 463 click 3
sleep .35
xdotool key End Return
sleep .4
if grep -aq 'Sample/Test.txt' "$f"; then exit 1; fi
test -f "$HOME/Sample/Test.txt"
echo 'Reorder and remove passed'
xdotool key ctrl+f
sleep .2
xdotool type topsecret
sleep .6
xdotool key ctrl+Return
sleep .5
xdotool key ctrl+d
sleep .4
grep -aq 'Sample/.topsecret' "$f"
echo 'Hidden file in current folder passed'
xdotool key ctrl+h
sleep .3
xdotool key ctrl+f
sleep .2
xdotool type needle
sleep .7
xdotool key ctrl+Return
sleep .5
xdotool getwindowname "$win"|grep ignored
echo 'Hidden and ignored search passed'
xdotool key ctrl+q
wait "$app"
RUN
