#!/usr/bin/env bash
# The list of waiting transfers, the signs on tabs and leaving the address field.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$HOME/Src/Many" "$HOME/Work" "$HOME/Out" "$HOME/Downloads/Show"
( cd "$HOME/Src/Many"; for i in {1..300}; do mkdir "$i"; touch "$i"/{1..900}; done )
for n in a b c d e f g h; do head -c 3000 /dev/zero >"$HOME/Work/$n.bin"; done
LIMIT=150 session <<'TEST'
shot() { [[ -z ${SHOTS:-} ]] || import -window "$win" "$SHOTS/$1.png"; }
start "$HOME/Work"
# Address field: a press anywhere else closes it.
look() { import -window "$win" -crop 420x40+200+10 rgba:- | md5sum; }
at 700 640; sleep .3; closed=$(look)
key ctrl+l; at 700 640; sleep .2; [[ $(look) != "$closed" ]]; shot address
click 700 640; [[ $(look) == "$closed" ]]
key ctrl+l; click 90 640; at 700 640; sleep .2; [[ $(look) == "$closed" ]]
# A press inside the field keeps it, and it still works.
key ctrl+l; click 420 29; [[ $(look) != "$closed" ]]; key ctrl+a; typed "$HOME/Src"; key Return; in_folder Src
passed 'Leaving the address field'

# One long copy, paused, and six behind it.
key ctrl+a ctrl+c; go "$HOME/Out"; key ctrl+v; sleep 1; click 1045 598; shot one
copied() { find "$HOME/Out" -type f | wc -l; }
n=$(copied); sleep .4; [[ $(copied) == "$n" ]]
for row in 0 1 2 3 4 5; do go "$HOME/Work"; click 400 $((188+48*row)); key ctrl+c; go "$HOME/Out"; key ctrl+v; done
sleep .4; shot closed
ls "$HOME/Out"; missing "$HOME/Out/a.bin"
passed 'Waiting behind a paused transfer'
# Open the list: a b c d e f. Drop b, hold a, and put f first.
click 1062 598; sleep .5; shot open
click 1090 518; click 1046 498; click 1002 610; shot ordered
# Without the long copy, f goes first and a keeps waiting.
click 958 414
for n in f c d e; do until_true test -f "$HOME/Out/$n.bin"; done
[[ $(stat -c %z "$HOME/Out/f.bin") < $(stat -c %z "$HOME/Out/c.bin") ]]
sleep .5; missing "$HOME/Out/a.bin"; missing "$HOME/Out/b.bin"; missing "$HOME/Out/Many"
shot held; click 1046 593; until_true test -f "$HOME/Out/a.bin"
passed 'Reordering, holding and cancelling waiting transfers'

go "$HOME/Src"; key ctrl+a ctrl+c; go "$HOME/Out"; key ctrl+v; sleep 1; click 1045 598
for row in 6 7; do go "$HOME/Work"; click 400 $((188+48*row)); key ctrl+c; go "$HOME/Out"; key ctrl+v; done
sleep .3; click 1062 598; sleep .5; click 1044 547; sleep .8; click 1084 598; sleep .8
missing "$HOME/Out/g.bin"; missing "$HOME/Out/h.bin"; missing "$HOME/Out/Many"; missing "$(echo "$HOME"/Out/.rattle-files-*)"
passed 'Cancelling everything that waits'

# Signs on tabs: a folder in Downloads, Home, an ordinary folder.
go "$HOME/Downloads/Show"; key ctrl+t; go "$HOME"; key ctrl+t; go "$HOME/Work"; sleep .3; shot tabs
sign() { import -window "$win" -crop "18x20+$1+134" rgba:- | md5sum; }
[[ $(sign 216) != $(sign 356) && $(sign 356) != $(sign 496) ]]
passed 'Signs on tabs'
stop
TEST
