#!/usr/bin/env bash
# Compress, browse, unlock and extract through the real dialogs.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$temp/Work/data/صور"; echo one >"$temp/Work/data/one.txt"; echo صورة >"$temp/Work/data/صور/ص.txt"
LIMIT=120 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window root "$SHOTS/$1.png"; }
# Open the context menu of a row and take the entry after some Down presses.
menu() { click 400 "$1" 3; sleep .2; shot "menu-$1"; for ((i = 0; i < $2; i++)); do xdotool key Down; done; xdotool key Return; sleep .4; }
focus() { d=$(dialog "$1"); xdotool windowfocus --sync "$d"; sleep .2; }
back() { sleep .5; xdotool windowfocus "$win"; sleep .2; }
start "$HOME/Work"
menu 188 9; focus Compress; shot compress
xdotool key ctrl+a; xdotool type --delay 10 locked
xdotool key Tab Tab Tab; xdotool type --delay 10 secret; xdotool key Tab; xdotool type --delay 10 different; xdotool key Return; sleep .4; shot different
[[ ! -e Work/locked.zip ]]
xdotool key ctrl+a; xdotool type --delay 10 secret; xdotool key Return; back
until_true test -s Work/locked.zip; sleep .5
! grep -qa 'one.txt.*one$' Work/locked.zip
passed 'Compress with a password'
menu 236 2; focus 'Archive password'; xdotool type wrong; xdotool key Return; sleep .8
focus 'Archive password'; shot wrong; xdotool type secret; xdotool key Return; back
until_true test -f Work/locked/data/صور/ص.txt; cmp Work/data/one.txt Work/locked/data/one.txt; sleep .4
passed 'Unlock after a wrong password'
key ctrl+z; until_true missing Work/locked; sleep .4
menu 236 4; focus 'Archive contents'; sleep .8
shot browse
# Take one entry. Its password is asked for afterwards.
at 330 240; xdotool click 1; sleep .2; at 824 610; xdotool click 1; sleep .6
focus 'Archive password'; xdotool type secret; xdotool key Return; back
until_true test -f Work/locked/data/one.txt; missing Work/locked/data/صور
stop
passed 'Browse and extract one entry'
TEST
