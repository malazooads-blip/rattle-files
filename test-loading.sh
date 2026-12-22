#!/usr/bin/env bash
# Leave, sort, refresh and close folders while their contents still arrive.
source "$(dirname "$0")/tests/gui.sh"
python3 - "$temp" <<'MAKE'
import os, sys
big = os.path.join(sys.argv[1], 'Big')
os.mkdir(big)
for i in range(60000):
    path = os.path.join(big, f'item-{i * 7919 % 60000:05}.txt')
    os.close(os.open(path, os.O_CREAT | os.O_WRONLY))
    os.utime(path, (1700000000 + i * 7919 % 60000,) * 2)
os.utime(os.path.join(big, 'item-31234.txt'), (1800000000,) * 2)
MAKE
mkdir "$temp/Small"; touch "$temp/Small"/{one,two,three}.txt
session <<'TEST'
start "$HOME/Small"
# The second address wins although the first folder is still being read.
xdotool key ctrl+l; xdotool type --delay 1 "$HOME/Big"; xdotool key Return
sleep .08
xdotool key alt+Left
in_folder Small
sleep .6
key ctrl+a Delete; answer 'Move to Trash'
until_true missing Small/one.txt
[[ $(ls Small | wc -l) == 0 && $(ls Big | wc -l) == 60000 ]]
passed 'Leaving a folder while it loads'
# Clicking a heading during the load gives the newest file once complete.
xdotool key ctrl+l; xdotool type --delay 1 "$HOME/Big"; xdotool key Return
sleep .12
at 985 146; xdotool click 1
in_folder Big
sleep 1.8
click 400 190
rename_to newest.txt
[[ -f Big/newest.txt && ! -e Big/item-31234.txt ]]
passed 'Changing the order while loading'
# The selected row follows its file when others appear above it.
click 330 146; sleep .8
click 400 236; key Home; click 400 236
touch Big/{000,001,002,003}-new.txt
sleep 2.6
rename_to followed.txt; sleep 1; ${SHOT:+import -window root $SHOT}
[[ -f Big/followed.txt && ! -e Big/item-00001.txt && -f Big/000-new.txt ]]
passed 'Selection by file identity'
# Typing must reach the filter while entries are still being added.
key ctrl+shift+t
xdotool key ctrl+t; sleep .3
xdotool key ctrl+l; xdotool type --delay 1 "$HOME/Big"; xdotool key Return
sleep .05
xdotool key ctrl+w
in_folder Big
key ctrl+t; go "$HOME/Small"; in_folder Small
stop
passed 'Closing a tab while it loads'
TEST
