#!/usr/bin/env bash
# The filter dialog, saved searches, more than 2,000 hits and skipped places.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$temp"/Work/{sub/.deep,many,sealed}; cd "$temp/Work"
touch top.mp4 sub/movie.mp4 sub/movie.mp4.bak sub/.deep/clip.mp4
(cd many; seq -f 'x%05.0f.dat' 5000 | xargs touch); chmod 000 sealed
LIMIT=120 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window root "$SHOTS/$1.png"; }
focus() { d=$(dialog "$1"); xdotool windowfocus --sync "$d"; sleep .2; }
back() { sleep "${1:-.8}"; xdotool windowfocus "$win"; sleep .2; }
copied() { key ctrl+a ctrl+c; }
start "$HOME/Work"
key ctrl+alt+f; focus 'Search filters'; shot dialog
# Name, match, case, extensions.
xdotool key Tab Tab Tab; xdotool type mp4; xdotool key Tab Tab Tab Tab Tab Tab Tab; xdotool type Movies; shot filled; xdotool key Return; back; shot hits
[[ $(cut -f1,5 "$XDG_CONFIG_HOME/rattle-files/searches") == $'Movies\tmp4' ]]
# Exactly the three files are selected: move them and look.
mkdir Out; key Return; copied; go "$HOME/Out"; key ctrl+v; sleep 1; shot pasted
[[ $(ls -A Out) == $'clip.mp4\nmovie.mp4\ntop.mp4' ]]
passed 'Exact extension with subfolders, saved'
go "$HOME/Work"; key ctrl+f; typed .dat; sleep 1; shot many
key Return; copied; go "$HOME/Out"; key ctrl+v; until_true test -f Out/x05000.dat; sleep .5
[[ $(ls Out/*.dat | wc -l) == 5000 ]]
passed 'More than 2,000 hits'
go "$HOME/Work"; key ctrl+alt+f; focus 'Search filters'
xdotool key shift+Tab; xdotool key Down; sleep .2; shot saved; xdotool key Escape; back .3
stop
TEST
chmod 755 "$temp/Work/sealed"
