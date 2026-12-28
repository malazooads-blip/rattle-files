#!/usr/bin/env bash
# Recent lists what was moved or copied last, in every window and after a restart.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$HOME/Work/Box" "$HOME/Out"
for n in a b c; do echo "$n" >"$HOME/Work/$n.txt"; done
LIMIT=100 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window "$win" "$SHOTS/$1.png"; }
log() { tr '\0' '\n' <"$XDG_DATA_HOME/rattle-files/recent" | cut -d' ' -f2-; }
is() { [[ $(log | tr '\n' ' ') == "$1 " ]]; }
recent() { click 90 128; in_folder Recent; at 800 620; sleep .3; }
start "$HOME/Work"
recent; shot empty; key ctrl+Tab
# Copy a.txt, then move the folder Box, then move c.txt: Box a b c in Work.
go "$HOME/Work"; click 400 236; key ctrl+c; go "$HOME/Out"; key ctrl+v; until_true is "$HOME/Out/a.txt"; sleep 1.1
go "$HOME/Work"; click 400 188; key ctrl+x; go "$HOME/Out"; key ctrl+v; until_true is "$HOME/Out/Box $HOME/Out/a.txt"; sleep 1.1
go "$HOME/Work"; click 400 284; key ctrl+x; go "$HOME/Out"; key ctrl+v; until_true is "$HOME/Out/c.txt $HOME/Out/Box $HOME/Out/a.txt"
[[ $(stat -c %a "$XDG_DATA_HOME/rattle-files/recent") == 600 ]]
passed 'Remembering moves and copies'
recent; shot list
# Newest first, folders among the files: the second row is the folder Box.
double 400 236; in_folder Box; key alt+Left; in_folder Recent
click 400 188; shot chosen; click 400 188 3; key Home Down Return; in_folder Out; shot shown
passed 'Opening and showing in folder'
# The order of ordinary folders is left alone, and a new name is followed.
go "$HOME/Out"; click 400 284; rename_to new.txt
until_true is "$HOME/Out/new.txt $HOME/Out/Box $HOME/Out/a.txt"
grep -q '^sort=0' "$XDG_CONFIG_HOME/rattle-files/appearance.conf"
recent; [[ $(pixel 240 284) != "$(pixel 240 420)" ]]; key ctrl+a; shot all
# Moving an entry on keeps one line for it.
go "$HOME/Out"; click 400 236; key ctrl+x; go "$HOME/Documents"; key ctrl+v; until_true is "$HOME/Documents/a.txt $HOME/Out/new.txt $HOME/Out/Box"
passed 'Order and new names'
stop; start "$HOME/Work"
recent; double 400 284; in_folder Box; key alt+Left; in_folder Recent
passed 'Kept after a restart'
key Escape; click 800 560 3; shot menu; key Home Return; until_true eval '[[ ! -s $XDG_DATA_HOME/rattle-files/recent ]]'
sleep .4; shot cleared
[[ -f $HOME/Out/new.txt && -d $HOME/Out/Box && -f $HOME/Documents/a.txt ]]
passed 'Clearing the list keeps the files'
stop
TEST
