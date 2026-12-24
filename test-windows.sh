#!/usr/bin/env bash
# "Open in new window" and "Open in new tab" from folders and the sidebar.
source "$(dirname "$0")/tests/gui.sh"
mkdir -p "$HOME/Sample/Inner"
session <<'TEST'
# A window that shows this folder, other than the first one.
opened() { [[ -n $(xdotool search --onlyvisible --name "^$1 — Rattle Files\$" | grep -vx "$win") ]]; }
close_others() { pkill -P "$app" || true; sleep .5; xdotool windowfocus --sync "$win"; sleep .3; }
start "$HOME/Sample"

click 310 188 3; key Home Down Down Down Return
until_true opened Inner
in_folder Sample
close_others
passed 'Folder in a new window'

click 90 251 3; key Home Down Return
until_true opened Documents
in_folder Sample
close_others
passed 'Place in a new window'

click 90 251 3; key Home Return
in_folder Sample
key ctrl+Tab
in_folder Documents
passed 'Place in a new tab'

# A fixed entry offers only the two ways of opening it.
click 90 541 3; key End Return
until_true opened Trash
close_others
passed 'Trash in a new window'
stop
TEST
