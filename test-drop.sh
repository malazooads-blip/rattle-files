#!/bin/bash
# Cut files look lighter, a drop asks whether to move or copy, and holding a
# drag over a folder opens it. Uses a private home and display.
source "$(dirname "$0")/tests/gui.sh" "${1:-./RattleFiles}"
LIMIT=80 session <<'TEST'
mkdir -p "$HOME/Work/Box/Inner"
for n in a b c d; do echo "$n" >"$HOME/Work/$n.txt"; done
start "$HOME/Work"
# Rows: Box, then a, b, c, d.
ink() { import -window "$win" -crop 26x34+222+219 png:- | magick - -colorspace Gray -format "%[fx:int(1000*minima)]" info:; }
click 400 236; at 800 600; sleep .3; plain=$(ink); key ctrl+x; sleep .3
(( $(ink) > plain + 20 )) || { echo "Not lighter: $plain $(ink)" >&2; exit 1; }
key Escape; key Escape
click 400 236; at 800 600; sleep .3; [[ $(ink) == "$plain" ]]
passed 'Cut looks lighter until it is let go'
[[ -f $HOME/Work/a.txt ]]
drag 400 236 330 188; sleep .4
[[ -f $HOME/Work/a.txt ]]; missing "$HOME/Work/Box/a.txt"
key Return
until_true test -f "$HOME/Work/Box/a.txt"; until_true missing "$HOME/Work/a.txt"
passed 'Drop, then move'
drag 400 236 330 188; sleep .4; key Tab; key Return
until_true test -f "$HOME/Work/Box/b.txt"; [[ -f $HOME/Work/b.txt ]]
passed 'Drop, then copy'
drag 400 284 330 188; sleep .4; key Escape; sleep .5
missing "$HOME/Work/Box/c.txt"; [[ -f $HOME/Work/c.txt ]]
passed 'Drop, then cancel'
# The first row of the opened folder is drawn: its icon has dark enough pixels.
listed() { (( $(import -window "$win" -crop 34x34+218+171 png:- | magick - -format '%[fx:int(100*(maxima.g-minima.r))]' info:) > 30 )); }
# Hold c.txt over Box until it opens, then over Inner, then drop there.
xdotool mousemove --window "$win" 400 284 mousedown 1; sleep .1
for i in {1..12}; do xdotool mousemove --window "$win" "$((400-70*i/12))" "$((284-96*i/12))"; sleep .03; done
sleep 3; in_folder Work
sleep 2.8; in_folder Box
xdotool mousemove --window "$win" 340 190; sleep .3; xdotool mousemove --window "$win" 344 188
sleep .4; until_true listed
xdotool mouseup 1; sleep .5; key Return
until_true test -f "$HOME/Work/Box/Inner/c.txt"; until_true missing "$HOME/Work/c.txt"
passed 'Holding a drag opens the folder'
stop
TEST
